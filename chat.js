// The chat app (chat.html on the website): everything that happens is kept as events, and the app asks for the new ones.
// It uses the Prompty password. Events live in memory only; the app keeps its own copy.
const crypto = require("crypto");

const boot = crypto.randomUUID().slice(0, 8); // tells the app that the server restarted and the numbers begin again
const events = [];
const pictures = new Map();
const waiters = new Set();
let nextId = 1;
let chat = "other"; // the app's chat that is being worked on. "plugin" when the message came from the plugin
let lastLook = 0;

function emit(kind, data = {}) {
  const event = { id: nextId++, kind, chat, at: Date.now(), ...data };
  events.push(event);
  if (events.length > 600) events.shift();
  for (const wake of [...waiters]) wake();
  return event;
}
// Will the app show it? Replies are kept, so it also counts when the app is in the background
const reaches = () => !["other", "plugin"].includes(chat) || waiters.size > 0 || Date.now() - lastLook < 600000;

// What a tool call looks like in the chat
const last = (path) => String(path || "").split("/").filter(Boolean).pop();
const LABELS = {
  read_explorer: (a) => `Reading ${last(a.path) || "your game"}`, read_properties: (a) => `Checking ${last(a.path) || "an object"}`,
  search_scripts: (a) => `Searching for "${String(a.query || "").slice(0, 40)}"`, read_output: () => "Reading the Output",
  run_script: () => "Running a script", save_script: (a) => `Writing ${a.name}`, create_script: (a) => `Writing ${a.name}`,
  undo_save: () => "Undoing the last change", see_game: () => "Taking a picture", get_references: () => "Looking at your pictures",
  get_vault: (a) => (a.folder ? `Looking at ${last(a.folder)}` : "Checking your style packs"), read_vault_file: (a) => `Reading ${last(a.path) || "a style pack"}`,
  read_rules_before_building: () => "Reading your rules", preview_blender: () => "Previewing the model", run_blender: (a) => `Making ${a.name || "a model"}`,
  preview_art: () => "Drawing", upload_art: (a) => `Uploading ${a.name || "a picture"}`, make_pet: (a) => `Making ${a.name || "a pet"}`, ask_gemini: () => "Asking Gemini",
};
const QUIET = ["send_reply", "check_messages", "wait_for_message"];
const SHOW = ["see_game", "preview_blender", "run_blender", "preview_art"];
const BAD = /^(Script error|Error|Timed out|The loader script is not connected|The user pressed Stop|Blender error|Tool failed)/;

// Wraps every tool of a server, so its calls show up as steps
function follow(server, who) {
  const add = server.tool.bind(server);
  server.tool = (...parts) => {
    const run = parts.pop();
    const name = parts[0];
    if (QUIET.includes(name)) return add(...parts, run);
    return add(...parts, async (args, ...rest) => {
      const a = args || {};
      const label = (LABELS[name] || (() => { const words = name.replace(/_/g, " "); return words[0].toUpperCase() + words.slice(1); }))(a);
      const code = typeof a.code === "string" ? a.code.slice(0, 6000) : undefined;
      const step = emit("step", { who: who(), label, code });
      const at = step.chat;
      try {
        const result = await run(args, ...rest);
        const content = (result && result.content) || [];
        const text = (content.find((c) => c.type === "text") || {}).text || "";
        const bad = Boolean(result && result.isError) || (BAD.test(text) && !text.startsWith("Script error: INFO"));
        emit("end", { chat: at, step: step.id, bad, note: bad ? text.slice(0, 300) : undefined });
        if (SHOW.includes(name)) {
          for (const image of content.filter((c) => c.type === "image").slice(0, 2)) {
            const id = crypto.randomUUID();
            pictures.set(id, { type: image.mimeType, data: Buffer.from(image.data, "base64") });
            if (pictures.size > 12) pictures.delete(pictures.keys().next().value);
            emit("picture", { chat: at, picture: id });
          }
        }
        return result;
      } catch (e) {
        emit("end", { chat: at, step: step.id, bad: true, note: String(e.message).slice(0, 300) });
        throw e;
      }
    });
  };
}

// Everything that is said in the plugin's chat box also goes to the app
function said(text, who) {
  if (text === "[done]") emit("done");
  else if (text.startsWith("[status]")) emit("status", { text: text.slice(8) });
  else emit("ai", { text, who });
}
// A message from the user. key: the app's own number for it, so it isn't shown twice
function asked(text, where, key) {
  chat = where;
  emit("me", { text: text.split("\n\n[Selected in the game.")[0], key });
}

function routes(app, take, playing) {
  const guard = app.passwordGuard;
  app.get("/api/chat", guard(async (req, res) => {
    const after = req.query.boot === boot ? Number(req.query.after) || 0 : 0;
    const fresh = () => events.filter((e) => e.id > after);
    lastLook = Date.now();
    if (!fresh().length && req.query.boot === boot) {
      await new Promise((resolve) => {
        const done = () => { clearTimeout(timer); waiters.delete(done); resolve(); };
        const timer = setTimeout(done, 25000);
        waiters.add(done);
        res.on("close", done);
      });
      lastLook = Date.now();
    }
    if (!res.writableEnded && !res.destroyed) res.json({ boot, last: nextId - 1, game: playing(), events: fresh() });
  }));
  app.post("/api/chat", guard(async (req, res) => {
    const { text, model, chat: where, key, history } = req.body || {};
    if (typeof text !== "string" || !text.trim() || text.length > 12000) return res.status(400).json({ error: "Type a message first (up to 12000 characters)" });
    if (!/^[\w-]{1,60}$/.test(String(where || ""))) return res.status(400).json({ error: "Reload the app and try again" });
    take({ text, model: model === "gemini" ? "gemini" : "opus", chat: where, history }, { where, key: String(key || "").slice(0, 60) });
    res.json({ ok: true });
  }));
  app.get("/api/chat/picture/:id", guard(async (req, res) => {
    const picture = pictures.get(req.params.id);
    if (!picture) return res.status(404).json({ error: "That picture is gone" });
    res.type(picture.type).send(picture.data);
  }));
}

module.exports = { emit, follow, said, asked, reaches, routes };
