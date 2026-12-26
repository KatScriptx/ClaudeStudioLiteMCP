// Passes the iPad Blender bridge's tools through this server, so only one Claude connector is needed
const { z } = require("zod");
const { Client } = require("@modelcontextprotocol/sdk/client/index.js");
const { StreamableHTTPClientTransport } = require("@modelcontextprotocol/sdk/client/streamableHttp.js");

const URL_WITH_TOKEN = process.env.IPAD_BLENDER_URL; // https://.../mcp/YOUR_TOKEN

async function call(name, args) {
  const fail = (text) => ({ content: [{ type: "text", text }], isError: true });
  if (!URL_WITH_TOKEN) return fail("Set IPAD_BLENDER_URL in Render first");
  const client = new Client({ name: "roblox-loader", version: "1.0.0" });
  try {
    await client.connect(new StreamableHTTPClientTransport(new URL(URL_WITH_TOKEN)));
    return await client.callTool({ name, arguments: args }, undefined, { timeout: 120000 });
  } catch (e) {
    const message = String(e.message).split(URL_WITH_TOKEN).join("[iPad Blender URL]");
    return fail("Couldn't reach Blender on the iPad (are =S=, the bridge and the tunnel open?): " + message.slice(0, 300));
  } finally {
    await client.close().catch(() => {});
  }
}

module.exports = (server) => {
  server.tool("ipad_execute_blender_code", "Run Python (bpy) in Blender on the user's iPad and return what it prints",
    { code: z.string().max(20000) }, (args) => call("execute_blender_code", args));
  server.tool("ipad_get_scene_info", "List the objects in the iPad Blender scene", {},
    () => call("get_scene_info", {}));
  server.tool("ipad_get_object_info", "Details about one object in iPad Blender", { object_name: z.string() },
    (args) => call("get_object_info", args));
  server.tool("ipad_get_viewport_screenshot", "Picture of the iPad Blender viewport",
    { max_size: z.number().int().min(64).max(2000).optional() },
    (args) => call("get_viewport_screenshot", args));
};
