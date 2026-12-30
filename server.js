const express = require("express");
const { z } = require("zod");
const { McpServer } = require("@modelcontextprotocol/sdk/server/mcp.js");
const { StreamableHTTPServerTransport } = require("@modelcontextprotocol/sdk/server/streamableHttp.js");

const SECRET = process.env.SECRET;
if (!SECRET || SECRET.length < 8) throw new Error("Set SECRET (8+ letters and numbers)");
const BLENDER_URL = (process.env.BLENDER_URL || "").replace(/\/+$/, "");

const queue = [];
const waiting = new Map();
let nextId = 1;
let lastSeen = 0;
const inbox = []; // messages typed in the game
let lastListen = 0; // when a Claude chat last waited for a message

// Queue a command and wait for the Roblox script to answer
const reply = (text) => ({ content: [{ type: "text", text }] });

function send(command, name) {
  if (Date.now() - lastSeen > 10000) return reply("The loader script is not connected.");
  const id = nextId++;
  queue.push({ id, command, name });
  return new Promise((resolve) => {
    const timer = setTimeout(() => {
      waiting.delete(id);
      const i = queue.findIndex((c) => c.id === id);
      if (i >= 0) queue.splice(i, 1);
      resolve(reply("Timed out waiting for the loader."));
    }, 20000);
    waiting.set(id, (text) => {
      clearTimeout(timer);
      resolve(reply(text));
    });
  });
}

// Run Python on the Blender service, then send the OBJ into the game
// Sends the code to the Blender service: { obj, images } or { error }
async function askBlender(code) {
  if (!BLENDER_URL) return { error: "Set BLENDER_URL and BLENDER_SECRET in Render first" };
  try {
    const res = await fetch(`${BLENDER_URL}/run`, {
      method: "POST",
      headers: { "Content-Type": "application/json", "x-secret": process.env.BLENDER_SECRET || "" },
      body: JSON.stringify({ code }),
      signal: AbortSignal.timeout(120000),
    });
    if (!res.ok) return { error: `Blender service returned ${res.status}. Check BLENDER_URL and BLENDER_SECRET.` };
    const result = await res.json();
    return result.error ? { error: "Blender error:\n" + result.error } : result;
  } catch (e) {
    return { error: "Couldn't reach the Blender service (it may be waking up, try again): " + e.message };
  }
}

// The pictures of the model, so Claude can see what it made
function withPictures(text, images = []) {
  const note = images.length
    ? "\nPictures below: front-right and back-left views. Check the shape, and fix it if it looks wrong. Colors shown here are not kept in the game."
    : "\n(No preview picture this time)";
  return { content: [{ type: "text", text: text + note }, ...images.map((data) => ({ type: "image", data, mimeType: "image/png" }))] };
}

async function previewBlender({ code }) {
  const result = await askBlender(code);
  return result.error ? reply(result.error) : withPictures("Preview only, nothing was added to the game.", result.images);
}

async function runBlender({ name, code, upload }) {
  if (Date.now() - lastSeen > 10000) return reply("The loader script is not connected.");
  const result = await askBlender(code);
  if (result.error) return reply(result.error);
  const loaded = await send("obj", name.replace(/[\r\n]/g, " ") + "\n" + result.obj);
  let text = loaded.content[0].text;
  if (upload !== false) text += "\n" + await require("./meshupload").uploadModel(name, result.obj);
  return withPictures(text, result.images);
}

function buildServer(connection = { open: true }) {
  const server = new McpServer({ name: "roblox-loader", version: "1.0.0" }, { instructions: require("./rules").text });
  server.tool("list_files", "List model files the loader can see", {}, () => send("list"));
  server.tool("load_model", "Load a model file (name from list_files)", { name: z.string() },
    ({ name }) => send("load", name));
  server.tool("unload_all", "Remove everything the loader loaded", {}, () => send("unload"));
  server.tool("check_messages", "Read new messages the user typed in the game chat box", {},
    () => reply(inbox.splice(0).join("\n") || "No new messages."));
  server.tool("wait_for_message", "Wait up to 3 minutes for a game chat message. It returns as soon as one arrives. To keep listening, call again", {},
    async () => {
      const end = Date.now() + 180000;
      while (Date.now() < end && !inbox.length && connection.open) {
        lastListen = Date.now();
        await new Promise((r) => setTimeout(r, 500));
      }
      if (!connection.open) { lastListen = 0; return reply("Disconnected"); } // leave the messages for the next listener
      lastListen = Date.now();
      return reply(inbox.splice(0).join("\n") || "No new messages.");
    });
  server.tool("send_reply", "Show a message in the game chat box. It also ends the game's Thinking animation",
    { text: z.string(), more: z.boolean().optional().describe("true if you are still working after this message") },
    async ({ text, more }) => {
      const shown = await send("say", text);
      if (!more) send("say", "[done]");
      return shown;
    });
  server.tool("run_script", "Run a Luau script in the game. It runs right away and returns the result, unless the user turned that off: then it says it is waiting, and they must tap Run", { code: z.string().max(20000) },
    ({ code }) => send("run", code));
  server.tool("preview_blender",
    "See what Blender Python (bpy) code looks like, as pictures, without adding it to the game. Same rules as run_blender. " +
    "Use this first and improve the model until it looks right, then call run_blender once.",
    { code: z.string().max(20000) }, previewBlender);
  server.tool("run_blender",
    "Run Blender Python (bpy) and insert the result into the game. The scene starts empty and bpy is already imported. " +
    "Just create meshes: export is automatic. 1 unit = 1 stud, Z is up. Colors and materials are not kept in the game. Returns pictures of the model.",
    { name: z.string(), code: z.string().max(20000), upload: z.boolean().optional().describe("Upload to Roblox as a Model, default true") }, runBlender);
  require("./look").tool(server, send);
  require("./engine").tools(server);
  require("./penpot")(server);
  require("./art")(server);
  require("./ipadblender")(server);
  server.tool("create_script",
    "Create or update a saved script in Studio Lite. Code must be Lua 5.1. Runs right away, unless it says it is waiting for the user to tap Run",
    {
      name: z.string().regex(/^[\w ]+$/),
      className: z.enum(["Script", "LocalScript", "ModuleScript"]),
      code: z.string().max(18000),
    },
    ({ name, className, code }) => {
      let eq = "=";
      while ((code + "]").includes(`]${eq}]`)) eq += "=";
      return send("run", `
local name, class = "${name}", "${className}"
local target, template
for _, d in ipairs(game:GetDescendants()) do
  if d.ClassName == class and d:FindFirstChild("SL_CodeTextBox") then
    template = template or d
    if d.Name == name then target = d end
  end
end
if not target then
  assert(template, "Insert one " .. class .. " with Studio Lite's button first")
  target = template:Clone()
  for _, c in ipairs(target:GetChildren()) do
    if c.Name ~= "SL_CodeTextBox" then c:Destroy() end
  end
  target.Name = name
  target.Parent = template.Parent
end
target.SL_CodeTextBox.Text = [${eq}[
${code}]${eq}]
`);
    });
      server.tool("read_explorer",
    "List the game tree, or read a folder or script by path like ServerScriptService/Main. Use offset if the result was cut off",
    { path: z.string().default(""), offset: z.number().int().positive().optional() },
    ({ path, offset }) => send("explore", `${path}\n${offset || 1}`));
  server.tool("read_output", "Read recent prints, warnings and errors from the Output", {}, () => send("output"));
  server.tool("read_properties", "Read an object's properties by path like Workspace/Baseplate",
    { path: z.string() }, ({ path }) => send("props", path));
  server.tool("search_scripts", "Find text in all scripts",
    { query: z.string().min(1).max(200) }, ({ query }) => send("search", query));
  server.tool("save_script",
    "Create or update a script. It saves right away, unless it says it is waiting for the user to tap Run. path is the parent, like StarterGui/Menu, and must already exist",
    {
      className: z.enum(["Script", "LocalScript", "ModuleScript"]),
      name: z.string().regex(/^[\w ]+$/),
      code: z.string().max(18000),
      path: z.string().regex(/^[^\r\n]*$/).default(""),
    },
    ({ className, name, code, path }) => send("save", `${className}\n${path}\n${name}\n${code}`));
  server.tool("undo_save", "Undo your last change (a saved script or a script you ran)", {}, () => send("undo"));
  require("./refs")(server);
  require("./obsidian")(server);
  require("./team")(server);
  require("./wiki_images")(server);
  require("./wiki_pages")(server);
  require("./rules")(server);
  return server;
}

const app = express();
app.use((req, res, next) => (req.path === "/api/translate-plugin" ? next() : express.json()(req, res, next)));
require("./engine")(app);
require("./bootstrap")(app); // CLAUDE LITE loader endpoint
require("./prompty")(app, SECRET); // Prompty: the website tab and the plugin button

// Live status in the game panel while claude.ai works (Gemini sends its own)
const STATUS = {
  read_explorer: "Reading your game", read_properties: "Checking properties", search_scripts: "Searching scripts",
  read_output: "Reading the Output", run_script: "Running a script", save_script: "Saving a script",
  create_script: "Saving a script", get_references: "Looking at your pictures", get_vault: "Checking your style packs",
  read_vault_file: "Reading a style pack", see_game: "Looking at your game", preview_blender: "Looking at the model", run_blender: "Modelling in Blender",
};
function showStatus(body) {
  const name = body && body.method === "tools/call" && body.params && body.params.name;
  if (name && Object.hasOwn(STATUS, name)) send("say", `[status]${STATUS[name]}...`);
}

app.post(`/mcp/${SECRET}`, async (req, res) => {
  showStatus(req.body);
  const connection = { open: true };
  const server = buildServer(connection);
  const transport = new StreamableHTTPServerTransport({ sessionIdGenerator: undefined });
  // A small sign of life, so a long wait isn't cut off for being quiet
  const alive = setInterval(() => { if (res.headersSent && !res.writableEnded) res.write(": waiting\n\n"); }, 15000);
  res.on("close", () => { connection.open = false; clearInterval(alive); transport.close(); server.close(); });
  await server.connect(transport);
  await transport.handleRequest(req, res, req.body);
});
app.get(`/mcp/${SECRET}`, (req, res) => res.sendStatus(405));

app.get(`/poll/${SECRET}`, (req, res) => {
  lastSeen = Date.now();
  res.json(queue.shift() || {});
});

function keep(text) {
  inbox.push(text);
  if (inbox.length > 20) inbox.shift();
}
// Claude through OpenRouter answers first; the MCP inbox is the backup
const agent = require("./openrouter")(buildServer, (text) => send("say", text), keep);

// A chat that is already listening gets the message from the inbox. Otherwise ring the sleeping one
const doorbell = require("./doorbell");
async function deliver(text, model) {
  const typed = model && text.trim().toLowerCase() !== "stop"; // script results have no model
  if (!typed || !doorbell.ready || Date.now() - lastListen < 20000) return keep(text);
  try {
    await doorbell.ring(text);
    send("say", "[status]Waking up Claude...");
  } catch (e) {
    console.error("Doorbell:", e.message);
    keep(text);
    send("say", `Couldn't wake Claude up: ${e.message}. Your message is saved, so tell Claude "check messages".`);
    send("say", "[done]");
  }
}

app.post(`/message/${SECRET}`, (req, res) => {
  const text = String(req.body.text).slice(0, 12000);
  if (!agent.take(text, req.body.model, req.body.chat, req.body.history)) deliver(text, req.body.model);
  res.sendStatus(200);
});

app.post(`/result/${SECRET}`, (req, res) => {
  const { id, text } = req.body;
  const done = waiting.get(id);
  if (done) { waiting.delete(id); done(String(text)); }
  res.sendStatus(200);
});

require("./look").routes(app, SECRET); // pictures for see_game
require("./addon")(app, SECRET); // Add-ons converter
app.get("/", (req, res) => res.send("OK"));
app.listen(process.env.PORT || 3000, () => console.log("Running"));
