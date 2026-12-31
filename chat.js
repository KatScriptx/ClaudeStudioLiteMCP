// The chat app (chat.html on the website): everything that happens is kept as events, and the app asks for the new ones.
// It uses the Prompty password. saved.js keeps the chats, so they survive a restart and show up on every device.
const crypto = require("crypto");
const express = require("express");
const push = require("./push");
const saved = require("./saved");
const imagety = require("./imagety");

let boot = crypto.randomUUID().slice(0, 8); // stays the same when the chats are saved. Otherwise it tells the app that the server restarted and the numbers begin again
const events = [];
let forgotten = 0; // events up to this number are only in the saved chats
const pictures = new Map();
const waiters = new Set();
let lastId = 0;
const newId = () => (lastId = Math.max(lastId + 1, Date.now())); // keeps going up after a restart
const gone = new Set(); // chats that were deleted
const towards = new Map(); // chat -> who the message is for
let chat = "other"; // the app's chat that is being worked on. "plugin" when the message came from the plugin
let lastLook = 0;

let refuse = null; // team mode: the checker may only look
let listener = null; // team mode hears everything, and may hold back a "done"
function emit(kind, data = {}) {
  const event = { id: newId(), kind, chat, at: Date.now(), ...data };
  const job = jobs.get(event.chat);
  if (job) { job.at = event.at; if (kind === "ai") job.words = event.text; }
  if (kind === "status" && event.chat === "plugin" && drawing.has("plugin")) desk.status = event.text;
  if (listener && listener(event)) return event;
  const art = event.who === "Codex" || !event.who ? drawing.get(event.chat) : null;
  if (art && event.chat === "plugin") { if (kind === "ai") desk.words = event.text; if (kind === "done") Object.assign(desk, { busy: false, problem: art.count ? "" : desk.words || "No picture came out. Check your ChatGPT limit." }); }
  if (art && kind === "ai") art.said = true;
  if (art && kind === "done") {
    drawing.delete(event.chat);
    if (event.who && !art.count) emit("ai", { chat: event.chat, who: "Codex", text: art.said ? "No picture came out this time. Try again, or check your ChatGPT limit under Settings, Usage." : "I couldn't draw that. Check your ChatGPT limit under Settings, Usage." });
  }
  if (gone.has(event.chat) && kind !== "gone") return event; // a late answer in a chat that was deleted
  if (kind === "done" && job) {
    jobs.delete(event.chat);
    // For the Undo button: when this job changed things. Clocks can differ a little
    if (job.to) event.undo = { from: Math.floor(job.from / 1000) - 4, to: Math.ceil(job.to / 1000) + 4, blender: job.blender };
    if (event.who) notify(event, job.words, job.name);
  }
  saved.add(event);
  events.push(event);
  if (events.length > 600) forgotten = events.shift().id;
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
  return true;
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
  check_health: () => "Checking what works", undo_save: () => "Undoing the last change", see_game: () => "Taking a picture", start_play: () => "Pressing Play", stop_play: () => "Stopping Play", play_steps: () => "Playing your game", watch_motion: (a) => `Watching ${last(a.target) || "how it moves"}`, get_references: () => "Looking at your pictures",
  get_vault: (a) => (a.folder ? `Looking at ${last(a.folder)}` : "Checking your style packs"), read_vault_file: (a) => `Reading ${last(a.path) || "a style pack"}`,
  read_rules_before_building: () => "Reading your rules", preview_blender: () => "Previewing the model", run_blender: (a) => `Making ${a.name || "a model"}`,
  preview_art: () => "Drawing", upload_art: (a) => `Uploading ${a.name || "a picture"}`, make_pet: (a) => `Making ${a.name || "a pet"}`, ask_gemini: () => "Asking Gemini",
};
const QUIET = ["send_reply", "check_messages", "wait_for_message"];
const SHOW = ["play_steps", "see_game", "watch_motion", "preview_blender", "run_blender", "preview_art"];
const BAD = /^(Script error|Error|Timed out|The loader script is not connected|The user pressed Stop|Blender error|Tool failed)/;

const keepNewest = () => { while (pictures.size > 30) pictures.delete(pictures.keys().next().value); };

// Imagety: chat -> "idea" or "sheet", what Codex is drawing there now
const drawing = new Map();
// Some sheets have two pictures (31 December, before it was one again). They have the same id, only the last character is 1 or 2,
// so they find each other, also after a restart
const half = (id, n) => id.slice(0, -1) + n;
async function loadPicture(id) {
  if (!/^[0-9a-f-]{36}$/.test(String(id || ""))) return false;
  if (!pictures.has(id)) { const p = await saved.getPicture(id); if (!p) return false; pictures.set(id, p); keepNewest(); }
  return true;
}
async function wholeSheet(id) {
  const [a, b] = [half(id, 1), half(id, 2)];
  return (id === a || id === b) && await loadPicture(a) && await loadPicture(b) ? [a, b] : [id];
}
const wholeSheets = async (ids) => [...new Set((await Promise.all(ids.map(wholeSheet))).flat())].slice(0, 5);
function drawn(where, picture) {
  const job = drawing.get(where);
  const id = job && job.kind === "sheet" && job.count < 2 ? half(job.sheet, job.count + 1) : crypto.randomUUID();
  pictures.set(id, picture);
  if (drawing.has(where)) designs.add(id);
  saved.putPicture(id, picture);
  keepNewest();
  emit("picture", { chat: where, who: "Codex", picture: id, ...(drawing.has(where) && { design: drawing.get(where).kind }) });
  if (!drawing.has(where)) return;
  drawing.get(where).count++;
  // The plugin shows the newest drawings, also the ones from the chat app. A new idea replaces the old ones, a change or a sheet is added
  const art = drawing.get(where);
  if (art.fresh && art.count === 1) desk.pictures = [];
  desk.pictures.push({ id, kind: art.kind });
  if (desk.pictures.length > 6) desk.pictures.shift();
}

// Starts a drawing. pics: numbers of pictures that are in memory
const desk = { busy: false, status: "", problem: "", pictures: [] }; // what the plugin's Imagety page shows
// mode: "draw" is one picture with every side and the details, "ideas" is two quick ones, "sheet" is "draw" for a picked idea
const designs = new Set(); // every picture that was drawn here
function draw(codex, { mode, text, note, pics, where, key, model, effort }) {
  towards.set(where, "Codex");
  asked(text || "(picture)", where, key, "Imagety", pics);
  const mine = pics.map((id) => ({ type: pictures.get(id).type, data: pictures.get(id).data.toString("base64") }));
  const sheet = mode === "sheet", change = mode !== "draw" ? 0 : pics.length > 1 && pics[0] === half(pics[0], 1) && pics[1] === half(pics[0], 2) ? 2 : designs.has(pics[0]) ? 1 : 0;
  const style = sheet || change ? [] : imagety.style(text);
  drawing.set(where, { kind: mode === "ideas" ? "idea" : "sheet", sheet: crypto.randomUUID(), count: 0, fresh: !sheet && !pics.some((id) => desk.pictures.some((p) => p.id === id)) });
  if (where === "plugin") Object.assign(desk, { busy: true, problem: "", words: "" });
  emit("status", { chat: where, text: mode === "ideas" ? "Drawing 2 ideas, a minute or two..." : "Drawing the full sheet, a minute or two..." });
  codex.message({ text: sheet ? imagety.prompts.sheet(String(note || "").slice(0, 2000)) : imagety.prompts[mode](text, mine.length, style.length, change), chat: where, model, effort, history: [], team: true, draw: [...mine, ...style] })
    .catch((e) => console.error("Imagety:", e.message));
}
// The plugin can't open a PNG, so it gets a small copy as plain red, green, blue
async function pixels(id, size) {
  const p = pictures.get(id) || await saved.getPicture(id);
  if (!p) return null;
  const { Resvg } = require("@resvg/resvg-js");
  const href = `data:${p.type};base64,${p.data.toString("base64")}`;
  const [w, h] = measure(p.data) || [3, 2];
  const k = size / Math.max(w, h), W = Math.max(1, Math.round(w * k)), H = Math.max(1, Math.round(h * k));
  const out = new Resvg(`<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="${W}" height="${H}"><rect width="100%" height="100%" fill="#fff"/><image width="${W}" height="${H}" preserveAspectRatio="none" xlink:href="${href}"/></svg>`).render();
  const rgb = Buffer.alloc(out.width * out.height * 3), from = out.pixels;
  for (let i = 0, j = 0; j < rgb.length; i += 4) { rgb[j++] = from[i]; rgb[j++] = from[i + 1]; rgb[j++] = from[i + 2]; }
  return `${out.width} ${out.height}\n${rgb.toString("base64")}`;
}
// Width and height of a PNG, JPEG or WebP
function measure(b) {
  if (b.subarray(0, 4).toString("hex") === "89504e47") return [b.readUInt32BE(16), b.readUInt32BE(20)];
  if (b[0] === 0xff && b[1] === 0xd8) {
    for (let i = 2; i + 9 < b.length;) {
      if (b[i] !== 0xff) { i++; continue; }
      const m = b[i + 1];
      if (m >= 0xc0 && m <= 0xcf && ![0xc4, 0xc8, 0xcc].includes(m)) return [b.readUInt16BE(i + 7), b.readUInt16BE(i + 5)];
      i += m === 0xff ? 1 : 2 + (m >= 0xd0 && m <= 0xd9 ? 0 : b.readUInt16BE(i + 2));
    }
  }
  if (b.subarray(12, 16).toString() === "VP8X") return [1 + b.readUIntLE(24, 3), 1 + b.readUIntLE(27, 3)];
  return null;
}
// Imagety in the plugin. It uses the SECRET link, like everything else there
function pluginDraw(app, SECRET, codex, take) {
  app.post(`/imagety/${SECRET}`, async (req, res) => {
    const { step, picture, model, wake } = req.body || {};
    const text = String((req.body || {}).text || "").trim().slice(0, 4000);
    if (step === "stop") { drawing.delete("plugin"); codex.stop("plugin"); desk.busy = false; return res.json({ ok: true }); }
    const has = await loadPicture(picture);
    const both = has ? await wholeSheets([picture]) : [];
    if (picture && !has) return res.json({ error: "That picture is gone. Draw a new one." });
    if (step === "build") {
      if (!has) return res.json({ error: "Pick a picture first" });
      const { images } = attach("plugin", both, model === "gemini" ? "gemini" : "claude");
      return res.json({ ok: true, answer: take({ text: "Build this design\n\n" + imagety.BUILD, model: model === "gemini" ? "gemini" : model === "opus" ? "opus" : "sonnet", wake, images }, { where: "plugin", pics: both }) });
    }
    if (desk.busy && drawing.has("plugin")) return res.json({ error: "Still drawing. Wait or tap Stop first." });
    if (step === "sheet" ? !has : !text) return res.json({ error: step === "sheet" ? "Pick a picture first" : "Type your idea first" });
    draw(codex, { mode: ["sheet", "ideas"].includes(step) ? step : "draw", text: step === "sheet" ? "Make the full sheet of this one" : text, note: step === "sheet" ? text : "", pics: both, where: "plugin" });
    res.json({ ok: true });
  });
  app.get(`/imagety/${SECRET}`, (req, res) => res.json({ busy: desk.busy && drawing.has("plugin"), status: desk.status, problem: desk.problem, words: desk.words || "", pictures: desk.pictures }));
  app.get(`/imagety/${SECRET}/:id`, async (req, res) => {
    try {
      const out = /^[0-9a-f-]{36}$/.test(req.params.id) && await pixels(req.params.id, 640);
      if (!out) return res.status(404).send("gone");
      res.type("text/plain").send(out);
    } catch (e) { console.error("Imagety picture:", e.message); res.status(500).send("broken"); }
  });
}

// Pictures the user sent: chat -> { ids, age: messages since then, looked: who -> how often }
const sent = new Map();
// For get_references. It takes turns: first these, then the saved reference pictures, then these again
async function sentPictures(connection) {
  const found = sent.get(connection.chat || chat);
  if (!found) return null;
  const times = found.looked[connection.who] || 0;
  found.looked[connection.who] = times + 1;
  if (times % 2) return null;
  const content = [{ type: "text", text: `The ${found.ids.length} picture(s) the user sent in the chat, in order. Call get_references again if you also want their saved reference pictures.` }];
  for (const id of found.ids) {
    const picture = pictures.get(id) || await saved.getPicture(id);
    content.push(picture ? { type: "image", data: picture.data.toString("base64"), mimeType: picture.type } : { type: "text", text: "This picture is gone from the server. Ask the user to send it again." });
  }
  return content;
}
// Remembers the pictures of a new message. Gives back what to tell the AI, and the pictures for the ones that get them directly
function attach(where, ids, model) {
  if (ids.length) {
    sent.delete(where);
    sent.set(where, { ids, age: 0, looked: {} });
    if (sent.size > 20) sent.delete(sent.keys().next().value);
  }
  const found = sent.get(where);
  if (!found || (!ids.length && (model === "claude" || ++found.age > 4))) return { note: "", images: [] }; // Claude remembers them
  const images = found.ids.map((id) => pictures.get(id)).filter(Boolean).map((p) => `data:${p.type};base64,${p.data.toString("base64")}`);
  if (!ids.length) found.looked = {};
  return { images, note: ids.length
    ? `\n\n[The user sent ${ids.length} picture(s) with this message. If you can't see them here, call get_references first to look at them.]`
    : "\n\n[The user sent pictures earlier in this chat. If you need them and can't see them here, call get_references.]" };
}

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
        const did = track(at, name, step.at, text);
        emit("end", { chat: at, who: connection.who, step: step.id, bad, ...(did && { did: step.at }), note: bad ? text.slice(0, 300) : undefined });
        if (SHOW.includes(name)) {
          for (const image of content.filter((c) => c.type === "image").slice(0, 2)) {
            const id = crypto.randomUUID();
            const picture = { type: image.mimeType, data: Buffer.from(image.data, "base64") };
            pictures.set(id, picture);
            saved.putPicture(id, picture);
            keepNewest();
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
function asked(text, where, key, name, pics) {
  chat = where;
  if (!["plugin", "other"].includes(where)) jobs.set(where, { words: "", name, at: Date.now() });
  emit("me", { to: towards.get(where) || "Claude", text: text.split(/\n\n\[(?:Selected in the game\.|The user pressed Undo|The user sent |Imagety:)/)[0], key, ...(pics && pics.length && { pics }) });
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

// Red errors from Play mode, for the Fix it button. The plugin sends them
let errorTimes = [];
let lastErrors = new Map();
function gameError({ start, text, side } = {}) {
  if (start === true) { lastErrors = new Map(); return emit("error", { chat: "other", start: true }); }
  if (typeof text !== "string" || !text.trim()) return;
  const now = Date.now();
  errorTimes = errorTimes.filter((t) => now - t < 60000);
  if (errorTimes.length >= 20 || now - (lastErrors.get(text) || 0) < 10000) return;
  errorTimes.push(now);
  lastErrors.set(text, now);
  emit("error", { chat: "other", text: text.slice(0, 600), side: side === "player" ? "player" : "server" });
}

function routes(app, take, playing, codex, team, undo, health) {
  const guard = app.passwordGuard;
  app.get("/api/chat/health", guard(async (req, res) => res.json({ list: await health() })));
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
    const { from, to, chat: where } = req.body || {};
    if (![from, to].every(Number.isSafeInteger) || from < 1e9 || to < from || to - from > 86400) return res.status(400).json({ error: "This job can't be undone" });
    if (undoing || [...jobs.values()].some((j) => Date.now() - j.at < 600000)) return res.status(409).json({ error: "Wait until the job that is running now is done" });
    undoing = true;
    try { const done = await undo(from, to); if (done.count && /^[\w-]{1,60}$/.test(where || "")) emit("undone", { chat: where, to }); res.json(done); } finally { undoing = false; }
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
    const after = req.query.boot === boot ? Number(req.query.after) || 0 : saved.state.on ? lastId : 0;
    const gap = () => saved.state.on && (req.query.boot !== boot || after < forgotten); // the app missed something, so it gets whole chats again
    const fresh = () => events.filter((e) => e.id > after);
    lastLook = Date.now();
    if (!fresh().length && !gap() && req.query.boot === boot && !req.query.now) { // now: the app was just opened
      await new Promise((resolve) => {
        const done = () => { clearTimeout(timer); waiters.delete(done); resolve(); };
        const timer = setTimeout(done, 25000);
        waiters.add(done);
        res.on("close", done);
      });
      lastLook = Date.now();
    }
    if (!res.writableEnded && !res.destroyed) res.json({ boot, last: lastId, game: playing(), codex: codex.state(), events: fresh(), gap: gap(), busy: [...jobs].filter(([, j]) => Date.now() - j.at < 1200000).map(([id]) => id) });
  }));
  app.post("/api/chat", guard(async (req, res) => {
    const { text: typed, undone, sub, model, modelId, effort, chat: where, key, history } = req.body || {};
    let pics = (Array.isArray((req.body || {}).pics) ? req.body.pics : []).slice(0, 4).filter((id) => pictures.has(id));
    if (model === "imagety" || (req.body || {}).design === "build") pics = await wholeSheets(pics); // both pictures of a sheet
    const words = undone === true && typeof typed === "string" ? `${typed}\n\n[The user pressed Undo on your last job, so those scripts and changes are gone from the game.]` : typed;
    if (sub) push.add(sub);
    if (typeof typed !== "string" || (!typed.trim() && !pics.length) || typed.length > 12000) return res.status(400).json({ error: "Type a message first (up to 12000 characters)" });
    if (!/^[\w-]{1,60}$/.test(String(where || ""))) return res.status(400).json({ error: "Reload the app and try again" });
    const stopping = typed.trim().toLowerCase() === "stop" && !pics.length;
    const { note, images } = stopping ? { note: "", images: [] } : attach(where, pics, ["team", "codex", "gemini"].includes(model) ? model : "claude");
    const text = words + (req.body.design === "build" ? "\n\n" + imagety.BUILD : note);
    const own = String(key || "").slice(0, 60);
    gone.delete(where);
    towards.set(where, model === "team" ? { codex: "Codex", gemini: "Gemini" }[(req.body.team || {}).builder] || "Claude" : { codex: "Codex", imagety: "Codex", gemini: "Gemini" }[model] || "Claude");
    if (model === "imagety") {
      if (stopping) { drawing.delete(where); codex.stop(where); return res.json({ ok: true }); }
      if (req.body.design === "sheet" && !pics.length) return res.status(400).json({ error: "Pick a picture first" });
      draw(codex, { mode: ["sheet", "ideas"].includes(req.body.design) ? req.body.design : "draw", text: typed, note: req.body.note, pics, where, key: own, model: modelId, effort });
      return res.json({ ok: true });
    }
    if (model === "team") {
      if (text.trim().toLowerCase() === "stop") { team.stop(where); emit("done", { chat: where }); }
      else team.message({ ...req.body, text, pics, images }, where, own).catch((e) => console.error("Team:", e.message));
    } else if (model === "codex") {
      if (text.trim().toLowerCase() === "stop") codex.stop(where);
      else codex.message({ text, pics, chat: where, key: own, model: modelId, effort, history }).catch((e) => console.error("Codex:", e.message));
    } else take({ text, model: model === "gemini" ? "gemini" : "opus", modelId, chat: where, history, images }, { where, key: own, pics });
    res.json({ ok: true });
  }));
  // The saved chats, for a device that doesn't have them yet
  const lastOf = (c) => (c.events.length ? c.events[c.events.length - 1].id : 0);
  app.get("/api/chat/chats", guard(async (req, res) => res.json({
    saved: saved.state.on, boot, last: lastId, chats: [...saved.chats].map(([id, c]) => ({ id, last: lastOf(c), count: c.events.length })).sort((a, b) => b.last - a.last).slice(0, 60), deleted: [...saved.deleted],
  })));
  app.get("/api/chat/chats/:id", guard(async (req, res) => {
    const c = saved.chats.get(req.params.id);
    if (!c) return res.status(404).json({ error: "That chat is gone" });
    res.json({ title: c.title, last: lastOf(c), events: c.events });
  }));
  app.post("/api/chat/chats/:id", guard(async (req, res) => {
    const { title, items, instead } = req.body || {};
    if (!saved.state.on) return res.status(503).json({ error: "Chats aren't being saved right now" });
    if (!/^[\w-]{1,60}$/.test(req.params.id) || !Array.isArray(items) || !items.length || items.length > 200 || !items.every((m) => m && ["me", "ai", "steps", "pic", "part", "undo"].includes(m.k))) return res.status(400).json({ error: "That chat can't be saved" });
    if (gone.has(req.params.id)) return res.json({ gone: true });
    res.json({ last: lastOf(saved.bring(req.params.id, String(title || "").slice(0, 60), items, newId, instead === true)) });
  }));
  app.post("/api/chat/chats/:id/delete", guard(async (req, res) => {
    const { id } = req.params;
    if (!/^[\w-]{1,60}$/.test(id)) return res.status(400).json({ error: "No such chat" });
    emit("gone", { chat: id });
    if (!["other", "plugin"].includes(id)) gone.add(id);
    jobs.delete(id);
    sent.delete(id);
    try { await saved.remove(id); } catch (e) { console.error("Deleting a chat:", e.message); return res.status(502).json({ error: "It wasn't deleted from the storage" }); }
    res.json({ ok: true });
  }));

  // A picture from the user. The app makes it a small JPEG first, and picks its number
  const body = express.raw({ type: "image/jpeg", limit: "3mb" });
  app.post("/api/chat/picture/:id", guard((req, res) => new Promise((resolve) => body(req, res, (problem) => {
    const { id } = req.params;
    if (problem || !Buffer.isBuffer(req.body) || req.body.subarray(0, 3).toString("hex") !== "ffd8ff") res.status(400).json({ error: "That picture didn't work. Try another one" });
    else if (!/^[0-9a-f-]{36}$/.test(id)) res.status(400).json({ error: "Reload the app and try again" });
    else { const picture = { type: "image/jpeg", data: req.body }; pictures.set(id, picture); saved.putPicture(id, picture); keepNewest(); res.json({ ok: true }); }
    resolve();
  }))));
  app.get("/api/chat/picture/:id", guard(async (req, res) => {
    const picture = pictures.get(req.params.id) || await saved.getPicture(req.params.id);
    if (!picture) return res.status(404).json({ error: "That picture is gone" });
    res.type(picture.type).send(picture.data);
  }));
}

// The first request after a restart: get the saved chats back, and carry on with the job Claude was doing
let ready = null;
const restart = () => (ready = ready || (async () => {
  const { devices } = await saved.start();
  push.restore(devices);
  for (const id of saved.deleted) if (!["other", "plugin"].includes(id)) gone.add(id);
  if (!saved.state.on) return;
  boot = saved.state.boot;
  const all = [...saved.chats].flatMap(([id, c]) => c.events.filter((e) => e.kind !== "item").map((e) => ({ ...e, chat: id }))).sort((a, b) => a.id - b.id);
  lastId = Math.max(lastId, ...[...saved.chats.values()].map((c) => (c.events.length ? c.events[c.events.length - 1].id : 0)));
  events.unshift(...all.slice(-600));
  for (const e of all) if (e.kind === "picture" && e.design) designs.add(e.picture);
  desk.pictures = all.filter((e) => e.kind === "picture" && e.design).slice(-2).map((e) => ({ id: e.picture, kind: e.design }));
  forgotten = all.length > 600 ? all[all.length - 601].id : 0;
  const open = [];
  for (const [id, c] of saved.chats) {
    const mine = c.events.slice(c.events.findLastIndex((e) => e.kind === "me"));
    const pics = c.events.filter((e) => e.kind === "me").slice(-4).reverse().findIndex((e) => e.pics);
    if (pics >= 0) sent.set(id, { ids: c.events.filter((e) => e.kind === "me").at(-1 - pics).pics, age: pics, looked: {} });
    if (["other", "plugin"].includes(id) || !mine.length || mine[0].kind !== "me" || mine.some((e) => e.kind === "done") || Date.now() - mine[0].at > 10800000) continue;
    const who = (mine.findLast((e) => e.kind === "part") || {}).who || mine[0].to || "Claude";
    const did = mine.filter((e) => e.did);
    jobs.set(id, { words: (mine.findLast((e) => e.kind === "ai") || {}).text || "", at: mine[mine.length - 1].at, ...(did.length && { from: did[0].did, to: did[did.length - 1].at }) });
    open.push({ id, who, at: mine[0].at });
  }
  const last = open.filter((o) => o.who !== "Codex").sort((a, b) => b.at - a.at)[0];
  if (last) chat = last.id;
  // The old server may have worked on for a minute. Then get what it wrote, and end the jobs that nobody is doing any more
  setTimeout(async () => {
    const ids = new Map();
    await saved.late((id, more) => { for (const { id: old, ...e } of more) if (e.kind !== "item") ids.set(old, emit(e.kind, { ...e, chat: id, ...(e.step && { step: ids.get(e.step) || e.step }) }).id); });
    for (const { id, who, at } of open) {
      const c = saved.chats.get(id);
      const mine = c ? c.events.slice(c.events.findLastIndex((e) => e.kind === "me")) : [];
      if (who === "Claude" || !mine.length || mine[0].at !== at || mine.some((e) => e.kind === "done")) continue;
      emit("ai", { chat: id, who, text: "My server restarted in the middle of this, so I stopped. Send your message again." });
      emit("done", { chat: id, who });
    }
  }, Number(process.env.LATE || 100000)).unref();
})());

module.exports = { ready: restart, flush: saved.flush, saving: saved.state, listen: (heard, no) => { listener = heard; refuse = no; }, changed, drawn, pluginDraw, gameError, sentPictures, emit, follow, said, asked, reaches, routes };
