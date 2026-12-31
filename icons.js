// App search for the glass icon page (glass.html on the website): Apple's public App Store search, and the icon pictures.
// Open to anyone, so it only talks to Apple, remembers answers and has a limit.
const seen = new Map();
let calls = [];
const busy = (most) => { const now = Date.now(); calls = calls.filter((t) => now - t < 60000); if (calls.length >= most) return true; calls.push(now); return false; };
const keep = (key, value, most) => { seen.set(key, value); if (seen.size > most) seen.delete(seen.keys().next().value); return value; };

module.exports = (app) => {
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
