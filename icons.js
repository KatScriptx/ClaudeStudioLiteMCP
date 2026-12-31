// App search for the glass icon page (glass.html on the website): Apple's public App Store search, and the icon pictures.
// Open to anyone, so it only talks to Apple, remembers answers and has a limit.
const seen = new Map();
let calls = [];
const busy = (most) => { const now = Date.now(); calls = calls.filter((t) => now - t < 60000); if (calls.length >= most) return true; calls.push(now); return false; };
const keep = (key, value, most) => { seen.set(key, value); if (seen.size > most) seen.delete(seen.keys().next().value); return value; };

// The plain strings in a binary plist, which is what a shortcut is saved as
function strings(b) {
  if (b.subarray(0, 6).toString() !== "bplist" || b.length < 40) return [];
  const t = b.length - 32, size = b[t + 6], count = Number(b.readBigUInt64BE(t + 8)), table = Number(b.readBigUInt64BE(t + 24)), out = [];
  if (size < 1 || size > 6 || count > 20000 || table + count * size > b.length) return [];
  for (let i = 0; i < count; i++) {
    let at = b.readUIntBE(table + i * size, size);
    const kind = b[at] >> 4;
    let n = b[at++] & 15;
    if (kind !== 5) continue;
    if (n === 15) { const w = 1 << (b[at++] & 3); if (w > 4) continue; n = b.readUIntBE(at, w); at += w; }
    out.push(b.subarray(at, at + n).toString("latin1"));
  }
  return out;
}

module.exports = (app) => {
  // Which app a shared "Open App" shortcut opens: gives back its ID, like com.name.app
  app.get("/api/icons/shortcut", async (req, res) => {
    const id = (/^(?:https:\/\/www\.icloud\.com\/shortcuts\/)?([0-9a-f]{32})\/?$/i.exec(String(req.query.link || "").trim()) || [])[1];
    if (!id) return res.status(400).json({ error: "Paste a link that starts with https://www.icloud.com/shortcuts/" });
    if (busy(18)) return res.status(429).json({ error: "Too many tries. Wait a minute." });
    try {
      const r = await fetch(`https://www.icloud.com/shortcuts/api/records/${id}`, { signal: AbortSignal.timeout(12000) });
      if (!r.ok) return res.status(404).json({ error: "Apple can't find that shortcut. Copy its iCloud link again." });
      const { fields } = await r.json();
      const file = new URL(String(fields.shortcut.value.downloadURL).replace("${f}", "shortcut"));
      if (file.protocol !== "https:" || !file.hostname.endsWith(".icloud-content.com")) throw new Error("unexpected address");
      const p = await fetch(file, { signal: AbortSignal.timeout(12000) });
      if (!p.ok) throw new Error(`file ${p.status}`);
      const ids = [...new Set(strings(Buffer.from(await p.arrayBuffer())).filter((s) => /^[a-z][\w-]*(\.[\w-]+)+$/i.test(s) && !/^(is\.workflow|com\.apple)\./.test(s)))].slice(0, 5);
      if (!ids.length) return res.status(404).json({ error: "No app in that shortcut. It needs the Open App action." });
      res.json({ ids });
    } catch (e) { console.error("Shortcut:", e.message); res.status(502).json({ error: "Couldn't read that shortcut. Try again." }); }
  });
  app.get("/api/icons", async (req, res) => {
    const q = String(req.query.q || "").trim().toLowerCase().slice(0, 60);
    if (!q) return res.json({ apps: [] });
    if (seen.has(q)) return res.json({ apps: seen.get(q) });
    if (busy(18)) return res.status(429).json({ error: "Too many searches. Wait a minute." }); // Apple allows about 20 a minute
    try {
      const r = await fetch(`https://itunes.apple.com/search?${new URLSearchParams({ term: q, entity: "software", country: "us", limit: "24" })}`, { signal: AbortSignal.timeout(12000) });
      if (!r.ok) throw new Error(`Apple returned ${r.status}`);
      const apps = ((await r.json()).results || []).filter((a) => a.trackName && a.artworkUrl100)
        .map((a) => ({ name: String(a.trackName).slice(0, 80), by: String(a.sellerName || "").slice(0, 60), small: a.artworkUrl100, big: a.artworkUrl512 || a.artworkUrl100, page: a.trackViewUrl || "" }));
      res.json({ apps: keep(q, apps, 300) });
    } catch (e) { console.error("App search:", e.message); res.status(502).json({ error: "The App Store search didn't answer. Try again." }); }
  });
  // The page has to draw the picture on a canvas, and that needs it to come from here
  app.get("/api/icons/picture", async (req, res) => {
    let url;
    try { url = new URL(String(req.query.u)); } catch { return res.sendStatus(400); }
    if (url.protocol !== "https:" || !/^[\w-]+\.mzstatic\.com$/.test(url.hostname)) return res.sendStatus(400);
    try {
      const r = await fetch(url, { signal: AbortSignal.timeout(12000), redirect: "error" });
      const type = r.headers.get("content-type") || "";
      if (!r.ok || !/^image\/(png|jpeg|webp)/.test(type)) return res.sendStatus(404);
      const data = Buffer.from(await r.arrayBuffer());
      if (data.length > 3000000) return res.sendStatus(413);
      res.set({ "Content-Type": type, "Cache-Control": "public, max-age=604800" }).send(data);
    } catch { res.sendStatus(502); }
  });
};
