// The chat app (chat.html on the website): everything that happens is kept as events, and the app asks for the new ones.
// It uses the Prompty password. Events live in memory only; the app keeps its own copy.
const crypto = require("crypto");
const push = require("./push");

const boot = crypto.randomUUID().slice(0, 8); // tells the app that the server restarted and the numbers begin again
const events = [];
const pictures = new Map();
const waiters = new Set();
let nextId = 1;
let chat = "other"; // the app's chat that is being worked on. "plugin" when the message came from the plugin
let lastLook = 0;

let refuse = null; // team mode: the checker may only look
let listener = null; // team mode hears everything, and may hold back a "done"
function emit(kind, data = {}) {
  const event = { id: nextId++, kind, chat, at: Date.now(), ...data };
  const job = jobs.get(event.chat);
  if (job) { job.at = event.at; if (kind === "ai") job.words = event.text; }
  if (listener && listener(event)) return event;
  if (kind === "done" && job) {
    jobs.delete(event.chat);
    // For the Undo button: when this job changed things. Clocks can differ a little
    if (job.to) event.undo = { from: Math.floor(job.from / 1000) - 4, to: Math.ceil(job.to / 1000) + 4, blender: job.blender };
    if (event.who) notify(event, job.words, job.name);
  }
  events.push(event);
  if (events.length > 600) events.shift();
  for (const wake of [...waiters]) wake();
  return event;
}
// What each chat is working on now: { from, to } is when it changed the game
const jobs = new Map();
const changed = (where) => Boolean(jobs.get(where) && (jobs.get(where).to || jobs.get(where).blender));
function track(where, name, from, text) {
  const job = jobs.get(where);
  if (!job) return;
  if (name === "run_blender" && !BAD.test(text)) job.blender = true;
  if (!["run_script", "save_script", "create_script"].includes(name) || !/^(Script ran|Script error: (?!INFO))/.test(text)) return;
  job.from = job.from || from;
  job.to = Date.now();
}
// Tells the user's devices, unless the app is open and already showed it
function notify(event, words, name) {
  setTimeout(() => {
    if (waiters.size || lastLook > event.at) return;
    push.send({ title: `${name || event.who} is done`, body: String(words || "Open the app to see it.").replace(/\s+/g, " ").slice(0, 140), chat: event.chat }).catch(() => {});
  }, 2500).unref();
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
function follow(server, connection) {
  const add = server.tool.bind(server);
  server.tool = (...parts) => {
    const run = parts.pop();
    const name = parts[0];
    if (QUIET.includes(name)) return connection.chat ? undefined : add(...parts, run); // the bridge sends what Codex says by itself
    return add(...parts, async (args, ...rest) => {
      const a = args || {};
      const label = (LABELS[name] || (() => { const words = name.replace(/_/g, " "); return words[0].toUpperCase() + words.slice(1); }))(a);
      const code = typeof a.code === "string" ? a.code.slice(0, 6000) : undefined;
      const step = emit("step", { who: connection.who, label, code, ...(connection.chat && { chat: connection.chat }) });
      const at = step.chat;
      const no = refuse && refuse(at, connection.who, name);
      if (no) { emit("end", { chat: at, who: connection.who, step: step.id, bad: true, note: "Not allowed while checking" }); return { content: [{ type: "text", text: no }] }; }
      try {
        const result = await run(args, ...rest);
        const content = (result && result.content) || [];
        const text = (content.find((c) => c.type === "text") || {}).text || "";
        const bad = Boolean(result && result.isError) || (BAD.test(text) && !text.startsWith("Script error: INFO"));
        track(at, name, step.at, text);
        emit("end", { chat: at, who: connection.who, step: step.id, bad, note: bad ? text.slice(0, 300) : undefined });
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
        emit("end", { chat: at, who: connection.who, step: step.id, bad: true, note: String(e.message).slice(0, 300) });
        throw e;
      }
    });
  };
}

// Everything that is said in the plugin's chat box also goes to the app
function said(text, who) {
  if (text === "[done]") emit("done", { who });
  else if (text.startsWith("[status]")) emit("status", { text: text.slice(8) });
  else emit("ai", { text, who });
}
// A message from the user. key: the app's own number for it, so it isn't shown twice
function asked(text, where, key, name) {
  chat = where;
  if (!["plugin", "other"].includes(where)) jobs.set(where, { words: "", name, at: Date.now() });
  emit("me", { text: text.split(/\n\n\[(?:Selected in the game\.|The user pressed Undo)/)[0], key });
}

// The Gemini models this key can use, newest first
let gemini = { at: 0, list: [] };
async function geminiModels() {
  const key = process.env.GEMINI_API_KEY;
  const usual = process.env.GEMINI_MODEL || "gemini-3.8-flash";
  if (key && Date.now() - gemini.at > 3600000) {
    try {
      const res = await fetch("https://generativelanguage.googleapis.com/v1beta/models?pageSize=1000", { headers: { "x-goog-api-key": key }, signal: AbortSignal.timeout(10000) });
      const list = ((await res.json()).models || [])
        .filter((m) => (m.supportedGenerationMethods || []).includes("generateContent") && /^models\/gemini-\d/.test(m.name))
        .map((m) => ({ id: m.name.slice(7), name: String(m.displayName || m.name.slice(7)).slice(0, 40) }))
        .filter((m) => !/image|tts|audio|live|embed|robotics|computer|-\d{3}$|\d{2}-\d{2,4}$|customtools/i.test(m.id));
      const version = (m) => parseFloat(m.id.slice(7)) || 0;
      if (list.length) gemini = { at: Date.now(), list: list.sort((a, b) => version(b) - version(a) || a.id.localeCompare(b.id)).slice(0, 10) };
    } catch (e) { console.error("Gemini models:", e.message); }
  }
  const list = gemini.list.some((m) => m.id === usual) ? gemini.list : [{ id: usual, name: usual }, ...gemini.list];
  return { list, usual };
}

function routes(app, take, playing, codex, team, undo) {
  const guard = app.passwordGuard;
  app.post("/api/chat/push", guard(async (req, res) => {
    const { sub, off } = req.body || {};
    if (off) { push.remove(String(off)); return res.json({ ok: true }); }
    if (!push.add(sub || {})) return res.status(400).json({ error: "This device can't get notifications" });
    const sent = await push.send({ title: "Notifications are on", body: "I'll tell you when a job is done and the app is closed.", chat: "" }, sub.endpoint);
    if (!sent) return res.status(502).json({ error: "The test notification didn't go out. Try again later" });
    res.json({ ok: true });
  }));
  let undoing = false;
  app.post("/api/chat/undo", guard(async (req, res) => {
    const { from, to } = req.body || {};
    if (![from, to].every(Number.isSafeInteger) || from < 1e9 || to < from || to - from > 86400) return res.status(400).json({ error: "This job can't be undone" });
    if (undoing || [...jobs.values()].some((j) => Date.now() - j.at < 600000)) return res.status(409).json({ error: "Wait until the job that is running now is done" });
    undoing = true;
    try { res.json(await undo(from, to)); } finally { undoing = false; }
  }));
  app.get("/api/chat/models", guard(async (req, res) => {
    const { list, usual } = await geminiModels();
    res.json({ gemini: list, geminiUsual: usual, codex: codex.models(), codexState: codex.state(), pushKey: push.publicKey });
  }));
  app.post("/api/chat/wake", guard(async (req, res) => {
    const problem = codex.state() === "ready" ? undefined : await codex.wake();
    res.json({ state: codex.state(), problem });
  }));
  app.get("/api/chat", guard(async (req, res) => {
    const after = req.query.boot === boot ? Number(req.query.after) || 0 : 0;
    const fresh = () => events.filter((e) => e.id > after);
    lastLook = Date.now();
    if (!fresh().length && req.query.boot === boot && !req.query.now) { // now: the app was just opened
      await new Promise((resolve) => {
        const done = () => { clearTimeout(timer); waiters.delete(done); resolve(); };
        const timer = setTimeout(done, 25000);
        waiters.add(done);
        res.on("close", done);
      });
      lastLook = Date.now();
    }
    if (!res.writableEnded && !res.destroyed) res.json({ boot, last: nextId - 1, game: playing(), codex: codex.state(), events: fresh() });
  }));
  app.post("/api/chat", guard(async (req, res) => {
    const { text: typed, undone, sub, model, modelId, effort, chat: where, key, history } = req.body || {};
    const text = undone === true && typeof typed === "string" ? `${typed}\n\n[The user pressed Undo on your last job, so those scripts and changes are gone from the game.]` : typed;
    if (sub) push.add(sub);
    if (typeof text !== "string" || !text.trim() || text.length > 12000) return res.status(400).json({ error: "Type a message first (up to 12000 characters)" });
    if (!/^[\w-]{1,60}$/.test(String(where || ""))) return res.status(400).json({ error: "Reload the app and try again" });
    const own = String(key || "").slice(0, 60);
    if (model === "team") {
      if (text.trim().toLowerCase() === "stop") { team.stop(where); emit("done", { chat: where }); }
      else team.message(req.body, where, own).catch((e) => console.error("Team:", e.message));
    } else if (model === "codex") {
      if (text.trim().toLowerCase() === "stop") codex.stop(where);
      else codex.message({ text, chat: where, key: own, model: modelId, effort, history }).catch((e) => console.error("Codex:", e.message));
    } else take({ text, model: model === "gemini" ? "gemini" : "opus", modelId, chat: where, history }, { where, key: own });
    res.json({ ok: true });
  }));
  app.get("/api/chat/picture/:id", guard(async (req, res) => {
    const picture = pictures.get(req.params.id);
    if (!picture) return res.status(404).json({ error: "That picture is gone" });
    res.type(picture.type).send(picture.data);
  }));
}

module.exports = { listen: (heard, no) => { listener = heard; refuse = no; }, changed, emit, follow, said, asked, reaches, routes };
