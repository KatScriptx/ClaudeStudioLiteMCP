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

// ---- Direct API: works without an open Penpot tab ----
const crypto = require("crypto");
const API_TOKEN = process.env.PENPOT_ACCESS_TOKEN;
const API_BASE = "https://design.penpot.app/api/main/methods/";
const ROOT = "00000000-0000-0000-0000-000000000000";

async function api(command, body) {
  const r = await fetch(API_BASE + command, {
    method: "POST",
    headers: { "Content-Type": "application/json", Accept: "application/json", Authorization: `Token ${API_TOKEN}` },
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(25000),
  });
  const text = await r.text();
  if (!r.ok) throw new Error(`${command} returned ${r.status}: ${text.slice(0, 500)}`);
  return text ? JSON.parse(text) : {};
}

function addChange(pageId, s) {
  const id = crypto.randomUUID();
  const { x, y, width, height } = s;
  const matrix = { a: 1, b: 0, c: 0, d: 1, e: 0, f: 0 };
  const radius = s.radius || 0;
  const obj = {
    id, type: s.type, name: s.name || s.type, x, y, width, height,
    selrect: { x, y, width, height, x1: x, y1: y, x2: x + width, y2: y + height },
    points: [{ x, y }, { x: x + width, y }, { x: x + width, y: y + height }, { x, y: y + height }],
    transform: matrix, transformInverse: matrix,
    parentId: ROOT, frameId: ROOT,
    fills: [{ fillColor: s.color || "#FFFFFF", fillOpacity: 1 }], strokes: [],
    r1: radius, r2: radius, r3: radius, r4: radius,
  };
  if (s.type === "frame") obj.shapes = [];
  return { type: "add-obj", id, pageId, frameId: ROOT, parentId: ROOT, obj };
}

const apiShapes = z.array(z.object({
  type: z.enum(["rect", "circle", "frame"]),
  name: z.string().optional(),
  x: z.number(), y: z.number(),
  width: z.number().positive(), height: z.number().positive(),
  color: z.string().regex(/^#[0-9a-fA-F]{6}$/).optional(),
  radius: z.number().min(0).optional(),
})).min(1).max(100);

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

  server.tool("penpot_api_add",
    "Add rectangles, circles or boards to a Penpot page through the API, no open tab needed. " +
    "fileId and pageId are the file-id and page-id in the Penpot workspace link",
    { fileId: z.string().uuid(), pageId: z.string().uuid(), shapes: apiShapes },
    async ({ fileId, pageId, shapes }) => {
      if (!API_TOKEN) return fail("Set PENPOT_ACCESS_TOKEN in Render first");
      try {
        const file = await api("get-file", { id: fileId });
        await api("update-file", {
          id: fileId, sessionId: crypto.randomUUID(), revn: file.revn, vern: file.vern || 0,
          features: file.features, changes: shapes.map((s) => addChange(pageId, s)),
        });
        return { content: [{ type: "text", text: `Added ${shapes.length} shapes` }] };
      } catch (e) {
        return fail("Penpot API error: " + String(e.message).split(API_TOKEN).join("[token]"));
      }
    });
};
