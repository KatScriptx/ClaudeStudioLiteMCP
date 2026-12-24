// Passes Penpot's MCP tools through this server, so only one Claude connector is needed
const { z } = require("zod");
const { Client } = require("@modelcontextprotocol/sdk/client/index.js");
const { StreamableHTTPClientTransport } = require("@modelcontextprotocol/sdk/client/streamableHttp.js");

const URL_WITH_KEY = process.env.PENPOT_MCP_URL;
let connection; // shared, because Penpot keeps a session

function connect() {
  if (!connection) {
    connection = (async () => {
      const client = new Client({ name: "roblox-loader", version: "1.0.0" });
      await client.connect(new StreamableHTTPClientTransport(new URL(URL_WITH_KEY)));
      return client;
    })();
    connection.catch(() => { connection = undefined; });
  }
  return connection;
}

const fail = (text) => ({ content: [{ type: "text", text }], isError: true });

async function withPenpot(fn) {
  if (!URL_WITH_KEY) return fail("Set PENPOT_MCP_URL in Render first");
  try {
    return await fn(await connect());
  } catch (e) {
    connection = undefined; // reconnect next time
    const message = String(e.message).split(URL_WITH_KEY).join("[Penpot URL]").replace(/userToken=[^&\s"]+/g, "userToken=hidden");
    return fail("Penpot error: " + message.slice(0, 800));
  }
}

module.exports = (server) => {
  server.tool("penpot_tools", "List Penpot's tools and their arguments. Call this before penpot_call", {}, () =>
    withPenpot(async (client) => {
      const { tools } = await client.listTools();
      const list = tools.map((t) => ({ name: t.name, description: t.description, arguments: t.inputSchema }));
      return { content: [{ type: "text", text: JSON.stringify(list) }] };
    }));

  server.tool("penpot_call", "Run one Penpot tool (names and arguments come from penpot_tools)",
    { tool: z.string(), arguments: z.string().describe("JSON object, {} if none").default("{}") },
    ({ tool, arguments: args }) =>
      withPenpot((client) => client.callTool({ name: tool, arguments: JSON.parse(args) }, undefined, { timeout: 55000 })));
};
