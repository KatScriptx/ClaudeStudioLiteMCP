// Keeps the chat app's chats and pictures in a private Supabase Storage bucket, so a restart or a new device doesn't lose them.
// Everything is locked with a key made from SECRET before it leaves this server. A new SECRET starts an empty place.
// While Render swaps an old server for a new one both run for a moment, so each writes its own file per chat, and reading joins them.
const crypto = require("crypto");
const zlib = require("zlib");

const BASE = `${process.env.SUPABASE_URL || "https://fcvgrodswolfjzwnkgkz.supabase.co"}/storage/v1`;
const API = process.env.SUPABASE_SECRET_KEY;
const BUCKET = "chat-app";
const secret = String(process.env.SECRET);
const ROOT = crypto.createHmac("sha256", secret).update("chat app folder").digest("hex").slice(0, 20);
const lockKey = crypto.createHmac("sha256", secret).update("chat app lock").digest();
const ME = crypto.randomBytes(4).toString("hex");
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const MAX_CHATS = 60, MAX_EVENTS = 400, MAX_PICTURES = 500;

function lock(data) {
  const iv = crypto.randomBytes(12);
  const c = crypto.createCipheriv("aes-256-gcm", lockKey, iv);
  const body = Buffer.concat([c.update(data), c.final()]);
  return Buffer.concat([iv, c.getAuthTag(), body]);
}
function unlock(data) {
  const d = crypto.createDecipheriv("aes-256-gcm", lockKey, data.subarray(0, 12));
  d.setAuthTag(data.subarray(12, 28));
  return Buffer.concat([d.update(data.subarray(28)), d.final()]);
}

async function call(method, path, body, headers = {}) {
  const auth = { apikey: API, ...(API.startsWith("eyJ") && { Authorization: `Bearer ${API}` }) };
  const json = body && !Buffer.isBuffer(body);
  const res = await fetch(BASE + path, { method, headers: { ...auth, ...(json && { "Content-Type": "application/json" }), ...headers }, body: json ? JSON.stringify(body) : body, signal: AbortSignal.timeout(15000) });
  if (res.ok) return res;
  const why = await res.text().catch(() => "");
  throw Object.assign(new Error(`Storage ${res.status}: ${why.slice(0, 150)}`), { missing: res.status === 404 || /"404"|not.?found/i.test(why), exists: res.status === 409 || /"409"|already exists|Duplicate/i.test(why) });
}
async function again(work, tries = 3) {
  for (let i = 1; ; i++) { try { return await work(); } catch (e) { if (i >= tries || e.missing || e.exists) throw e; await wait(400 * i); } }
}
const put = (name, data) => again(() => call("POST", `/object/${BUCKET}/${ROOT}/${name}`, lock(data), { "Content-Type": "application/octet-stream", "x-upsert": "true" }));
async function get(name) {
  try { return unlock(Buffer.from(await (await again(() => call("GET", `/object/authenticated/${BUCKET}/${ROOT}/${name}`))).arrayBuffer())); }
  catch (e) { if (e.missing) return null; throw e; }
}
const list = async (folder, order = "desc") => (await again(() => call("POST", `/object/list/${BUCKET}`, { prefix: `${ROOT}/${folder}`, limit: 1000, sortBy: { column: "updated_at", order } }))).json();
const drop = (names) => (names.length ? again(() => call("DELETE", `/object/${BUCKET}`, { prefixes: names.map((n) => `${ROOT}/${n}`) })) : null);
const pack = (value) => zlib.gzipSync(JSON.stringify(value));
const unpack = (data) => JSON.parse(zlib.gunzipSync(data));

const state = { on: false, boot: null, error: API ? null : "SUPABASE_SECRET_KEY is not set in Render", savedAt: 0 };
const chats = new Map(); // id -> { title, events, files: [names], mine, dirty, timer, writing }
const deleted = new Set(); // so other devices know that a chat was deleted, and isn't just missing here
const putDeleted = () => put("deleted", pack([...deleted].slice(-500)));
const known = (chat) => (chat.known = chat.known || new Set(chat.events.map((e) => e.id)));

async function readChat(id, files) {
  const parts = (await Promise.all(files.map((f) => get(`chats/${f}`)))).filter(Boolean).map(unpack);
  const events = new Map();
  for (const part of parts) for (const e of part.events) events.set(e.id, e);
  return { title: (parts.find((p) => p.title) || {}).title || "", events: [...events.values()].sort((a, b) => a.id - b.id), files };
}
function group(files) {
  const found = new Map();
  for (const f of files) {
    const m = /^([\w-]{1,60})\.([0-9a-f]{8})$/.exec(f.name);
    if (m) found.set(m[1], [...(found.get(m[1]) || []), f.name]);
  }
  return found;
}
async function open() {
  try { await again(() => call("POST", "/bucket", { id: BUCKET, name: BUCKET, public: false })); } catch (e) { if (!e.exists) throw e; }
  let boot = await get("place");
  if (!boot) { boot = Buffer.from("s" + crypto.randomBytes(5).toString("hex")); await put("place", boot); }
  const newest = [...group(await list("chats"))].slice(0, MAX_CHATS);
  const read = new Map();
  const line = [...newest];
  await Promise.all([1, 2, 3, 4, 5, 6].map(async () => { while (line.length) { const [id, files] = line.shift(); read.set(id, await readChat(id, files)); } }));
  const devices = await get("devices").catch(() => null);
  const removed = await get("deleted");
  return { boot: boot.toString(), read, newest, removed: removed ? unpack(removed) : [], devices: devices ? unpack(devices) : [] };
}
// Runs once, when the first real request comes in. Without storage everything still works, only in memory
let starting = null;
const start = () => (starting = starting || (async () => {
  if (!API) return { devices: [] };
  let late = false;
  try {
    const found = await Promise.race([open(), wait(25000).then(() => { late = true; throw new Error("Storage took too long"); })]);
    if (late) return { devices: [] };
    for (const [id] of found.newest) { const chat = found.read.get(id); if (chat.events.length) chats.set(id, chat); }
    for (const id of found.removed) deleted.add(id);
    Object.assign(state, { on: true, boot: found.boot, error: null });
    setTimeout(tidyPictures, 60000).unref();
    return { devices: found.devices };
  } catch (e) { console.error("Saved chats:", e.message); state.error = e.message; return { devices: [] }; }
})());

function save(id, soon) {
  const chat = chats.get(id);
  if (!state.on || !chat) return;
  chat.dirty = true;
  if (chat.timer && !soon) return;
  clearTimeout(chat.timer);
  chat.timer = setTimeout(() => write(id), soon ? 700 : 4000);
}
async function write(id) {
  const chat = chats.get(id);
  if (!chat) return;
  clearTimeout(chat.timer);
  chat.timer = null;
  while (chat.writing) await chat.writing;
  if (!chat.dirty || chats.get(id) !== chat) return;
  chat.dirty = false;
  chat.writing = put(`chats/${id}.${ME}`, pack({ title: chat.title, events: chat.events }))
    .then(() => {
      chat.mine = true; state.savedAt = Date.now(); state.error = null;
      if ((state.settled || chat.replaced) && chat.files.length) { const old = chat.files.filter((f) => f !== `${id}.${ME}`); chat.files = []; return drop(old.map((f) => `chats/${f}`)); } // all of it is in the new file
    })
    .catch((e) => { console.error("Saving a chat:", e.message); state.error = e.message; chat.dirty = true; if (!chat.timer) chat.timer = setTimeout(() => write(id), 30000); });
  await chat.writing;
  chat.writing = null;
}
const flush = () => Promise.all([...chats.keys()].map(write));

const KEEP = ["me", "ai", "part", "step", "end", "picture", "done", "undone"];
function add(event) {
  if (!state.on || !KEEP.includes(event.kind)) return;
  if (deleted.delete(event.chat)) putDeleted().catch(() => {});
  let chat = chats.get(event.chat);
  if (!chat) chats.set(event.chat, chat = { title: "", events: [], files: [] });
  const { chat: _, ...rest } = event;
  if (rest.code) rest.code = rest.code.slice(0, 2000);
  known(chat).add(rest.id);
  chat.events.push(rest);
  if (chat.events.length > MAX_EVENTS) chat.events.splice(0, chat.events.length - MAX_EVENTS);
  save(event.chat, ["me", "ai", "done", "undone"].includes(event.kind));
}
// Chats that a device had before saving existed. They go in front of what is here
function bring(id, title, items, nextId, instead) {
  const chat = chats.get(id) || { title: "", events: [], files: [] };
  const live = instead ? [] : chat.events.filter((e) => e.kind !== "item");
  items = items.filter((m) => !m.key || !live.some((e) => e.key === m.key));
  if (instead) { chat.events = []; chat.replaced = true; } // the device kept going while nothing could be saved, so it knows more
  else if (chat.events.length !== live.length && (live.length || items.length <= chat.events.length)) return chat;
  chat.title = title;
  const first = live.length ? live[0].id - items.length - 1 : null;
  chat.events = [...items.map((item, i) => ({ id: first ? first + i : nextId(), kind: "item", item, at: Date.now() })), ...live];
  chat.known = null;
  chats.set(id, chat);
  save(id, true);
  return chat;
}
const picturesOf = (events) => events.flatMap((e) => (e.kind === "picture" ? [e.picture] : e.kind === "me" ? e.pics || [] : e.kind === "item" ? (e.item.k === "pic" ? [e.item.id] : e.item.pics || []) : [])).filter((p) => /^[0-9a-f-]{36}$/.test(p));
async function remove(id) {
  const chat = chats.get(id);
  chats.delete(id);
  if (!state.on) return;
  deleted.add(id);
  await putDeleted();
  if (!chat) return;
  clearTimeout(chat.timer);
  while (chat.writing) await chat.writing;
  await drop([...new Set([...chat.files, `${id}.${ME}`])].map((f) => `chats/${f}`).concat(picturesOf(chat.events).map((p) => `pics/${p}`)));
}
// A while after the start: what the old server still wrote. found(id, events) gets the ones we didn't have
async function late(found) {
  if (!state.on) return;
  state.settled = true;
  try {
    for (const [id, files] of group(await list("chats"))) {
      const others = files.filter((f) => !f.endsWith("." + ME));
      const chat = chats.get(id);
      if (chat && chat.replaced) { if (chat.mine) await drop(others.map((f) => `chats/${f}`)); continue; }
      if (!others.length || !chat) continue;
      const more = (await readChat(id, others)).events.filter((e) => !known(chat).has(e.id) && e.id > (chat.events[0] || { id: 0 }).id);
      if (more.length) { more.forEach((e) => known(chat).add(e.id)); found(id, more); }
      if (chat.mine || more.length) { chat.dirty = true; await write(id); if (!chat.dirty) { await drop(others.map((f) => `chats/${f}`)); chat.files = []; } }
    }
  } catch (e) { console.error("Saved chats, late:", e.message); }
}
async function tidyPictures() {
  try { const all = await list("pics"); await drop(all.slice(MAX_PICTURES).map((f) => `pics/${f.name}`)); } catch (e) { console.error("Old pictures:", e.message); }
}
const putPicture = (id, p) => { if (state.on) put(`pics/${id}`, Buffer.concat([Buffer.from(p.type.padEnd(20)), p.data])).catch((e) => { state.error = e.message; console.error("Saving a picture:", e.message); }); };
async function getPicture(id) {
  if (!state.on || !/^[0-9a-f-]{36}$/.test(id)) return null;
  const data = await get(`pics/${id}`).catch(() => null);
  return data && { type: data.subarray(0, 20).toString().trim(), data: data.subarray(20) };
}
const putDevices = (devices) => { if (state.on) put("devices", pack(devices)).catch(() => {}); };

module.exports = { state, start, chats, deleted, add, bring, remove, late, flush, putPicture, getPicture, putDevices };
