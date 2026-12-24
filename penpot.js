// Passes Penpot's MCP tools through this server, so only one Claude connector is needed
const crypto = require("crypto");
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

const reply = (text) => ({ content: [{ type: "text", text }] });
const fail = (text) => ({ ...reply(text), isError: true });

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

function fill(s) {
  if (!s.gradient) return { fillColor: s.color || "#FFFFFF", fillOpacity: s.opacity ?? 1 };
  const { from, to, direction } = s.gradient;
  const across = direction === "horizontal";
  return {
    fillColorGradient: {
      type: "linear", width: 1,
      startX: across ? 0 : 0.5, startY: across ? 0.5 : 0,
      endX: across ? 1 : 0.5, endY: across ? 0.5 : 1,
      stops: [{ color: from, opacity: 1, offset: 0 }, { color: to, opacity: 1, offset: 1 }],
    },
    fillOpacity: s.opacity ?? 1,
  };
}

const stroke = (s) => ({
  strokeColor: s.color, strokeWidth: s.width, strokeOpacity: 1,
  strokeStyle: "solid", strokeAlignment: "outer",
});

function textContent(s) {
  const font = {
    fontId: "gfont-fredoka", fontFamily: "Fredoka", fontVariantId: "700",
    fontWeight: "700", fontStyle: "normal", fontSize: String(s.fontSize || 24),
  };
  const fills = [fill(s)];
  return {
    type: "root", verticalAlign: "center",
    children: [{
      type: "paragraph-set",
      children: s.text.split("\n").map((line) => ({
        type: "paragraph", textAlign: s.align || "center", ...font, fills,
        children: [{ text: line, ...font, fills }],
      })),
    }],
  };
}

// x and y are measured from the parent board's top left corner
function addChanges(pageId, shapes) {
  const boards = new Map();
  return shapes.map((s) => {
    const id = crypto.randomUUID();
    const parent = s.parent ? boards.get(s.parent) : { id: ROOT, x: 0, y: 0 };
    if (!parent) throw new Error(`Parent board "${s.parent}" must come earlier in the list`);
    const x = parent.x + s.x;
    const y = parent.y + s.y;
    const { width, height } = s;
    const matrix = { a: 1, b: 0, c: 0, d: 1, e: 0, f: 0 };
    const radius = s.radius || 0;
    const obj = {
      id, type: s.type, name: s.name || s.type, x, y, width, height,
      selrect: { x, y, width, height, x1: x, y1: y, x2: x + width, y2: y + height },
      points: [{ x, y }, { x: x + width, y }, { x: x + width, y: y + height }, { x, y: y + height }],
      transform: matrix, transformInverse: matrix,
      parentId: parent.id, frameId: parent.id,
      strokes: s.stroke ? [stroke(s.stroke)] : [],
      r1: radius, r2: radius, r3: radius, r4: radius,
    };
    if (s.type === "text") {
      obj.content = textContent(s);
      obj.growType = "fixed";
    } else {
      obj.fills = [fill(s)];
    }
    if (s.type === "frame") {
      obj.shapes = [];
      boards.set(obj.name, { id, x, y });
    }
    return { type: "add-obj", id, pageId, frameId: parent.id, parentId: parent.id, obj };
  });
}

const hex = z.string().regex(/^#[0-9a-fA-F]{6}$/);
const apiShapes = z.array(z.object({
  type: z.enum(["rect", "circle", "frame", "text"]),
  name: z.string().optional(),
  parent: z.string().optional().describe("Name of a frame listed earlier in this call"),
  x: z.number(), y: z.number(),
  width: z.number().positive(), height: z.number().positive(),
  color: hex.optional().describe("Fill color, or text color"),
  opacity: z.number().min(0).max(1).optional(),
  gradient: z.object({ from: hex, to: hex, direction: z.enum(["vertical", "horizontal"]).default("vertical") }).optional(),
  stroke: z.object({ color: hex, width: z.number().positive() }).optional(),
  radius: z.number().min(0).optional(),
  text: z.string().optional(),
  fontSize: z.number().positive().optional(),
  align: z.enum(["left", "center", "right"]).optional(),
})).min(1).max(100);

module.exports = (server) => {
  server.tool("penpot_tools", "List Penpot's tools and their arguments. Call this before penpot_call", {}, () =>
    withPenpot(async (client) => {
      const { tools } = await client.listTools();
      const list = tools.map((t) => ({ name: t.name, description: t.description, arguments: t.inputSchema }));
      return reply(JSON.stringify(list));
    }));

  server.tool("penpot_call", "Run one Penpot tool (names and arguments come from penpot_tools)",
    { tool: z.string(), arguments: z.string().describe("JSON object, {} if none").default("{}") },
    ({ tool, arguments: args }) =>
      withPenpot((client) => client.callTool({ name: tool, arguments: JSON.parse(args) }, undefined, { timeout: 55000 })));

  server.tool("penpot_new_file",
    "Create a new Penpot design file through the API. Returns fileId and pageId for penpot_api_add, so no link is needed",
    { name: z.string().min(1).max(100) },
    async ({ name }) => {
      if (!API_TOKEN) return fail("Set PENPOT_ACCESS_TOKEN in Render first");
      try {
        const profile = await api("get-profile", {});
        const file = await api("create-file", { name, projectId: profile.defaultProjectId });
        const pageId = file.data?.pages?.[0] || (await api("get-file", { id: file.id })).data.pages[0];
        const link = `https://design.penpot.app/#/workspace?team-id=${profile.defaultTeamId}&file-id=${file.id}&page-id=${pageId}`;
        return reply(JSON.stringify({ fileId: file.id, pageId, link }));
      } catch (e) {
        return fail("Penpot API error: " + String(e.message).split(API_TOKEN).join("[token]"));
      }
    });

  server.tool("penpot_api_add",
    "Add rectangles, circles, boards and text to a Penpot page through the API, no open tab needed. " +
    "Supports gradients, strokes and nesting inside boards. " +
    "fileId and pageId are the file-id and page-id in the Penpot workspace link",
    { fileId: z.string().uuid(), pageId: z.string().uuid(), shapes: apiShapes },
    async ({ fileId, pageId, shapes }) => {
      if (!API_TOKEN) return fail("Set PENPOT_ACCESS_TOKEN in Render first");
      try {
        if (shapes.some((s) => s.type === "text" && !s.text)) throw new Error("Text shapes need text");
        const changes = addChanges(pageId, shapes);
        const file = await api("get-file", { id: fileId });
        await api("update-file", {
          id: fileId, sessionId: crypto.randomUUID(), revn: file.revn, vern: file.vern || 0,
          features: file.features, changes,
        });
        return reply(`Added ${shapes.length} shapes`);
      } catch (e) {
        return fail("Penpot API error: " + String(e.message).split(API_TOKEN).join("[token]"));
      }
    });
};
