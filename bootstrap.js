// GET /api/bootstrap?project_id=...  (header: x-api-key)
const crypto = require("crypto");
const fs = require("fs");
const path = require("path");

const DB = process.env.SUPABASE_URL || "https://fcvgrodswolfjzwnkgkz.supabase.co";
const KEY = process.env.SUPABASE_SECRET_KEY;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

async function db(query, options = {}) {
  const headers = { apikey: KEY, "Content-Type": "application/json", ...options.headers };
  if (KEY.startsWith("eyJ")) headers.Authorization = `Bearer ${KEY}`; // old service_role key
  const res = await fetch(`${DB}/rest/v1/${query}`, { ...options, headers });
  if (!res.ok) throw new Error(`Database ${res.status}: ${await res.text()}`);
  const text = await res.text();
  return text ? JSON.parse(text) : null;
}

module.exports = (app) => {
  app.get("/api/bootstrap", async (req, res) => {
    try {
      if (!KEY) return res.status(500).send("SUPABASE_SECRET_KEY is not set");
      const apiKey = req.get("x-api-key");
      const projectId = String(req.query.project_id || "");
      if (!apiKey || !UUID.test(projectId)) return res.status(401).send("Missing key or project");

      const hash = crypto.createHash("sha256").update(apiKey).digest("hex");
      const [key] = await db(`api_keys?key_hash=eq.${hash}&select=user_id`);
      if (!key) return res.status(401).send("Bad API key");
      const [project] = await db(`projects?id=eq.${projectId}&owner_id=eq.${key.user_id}&select=id`);
      if (!project) return res.status(403).send("Not your project");

      const loader = fs.readFileSync(path.join(__dirname, "loader.lua"), "utf8");
      const loaderHash = crypto.createHash("sha256").update(loader).digest("hex");
      const [cached] = await db(`bundle_cache?project_id=eq.${projectId}&select=luau_code,bundle_hash`);
      if (cached && cached.bundle_hash === loaderHash) return res.type("text/plain").send(cached.luau_code);

      const rows = await db(`user_installed_plugins?project_id=eq.${projectId}&enabled=is.true&select=plugins(name,data,is_official,status)`);
      // Only official, approved plugins may run code. Community plugins are data only.
      const features = rows
        .map((r) => r.plugins)
        .filter((p) => p && p.is_official && p.status === "approved" && typeof p.data.code === "string")
        .map((p) => `task.spawn(function()\n${p.data.code}\nend)`);

      const sounds = await db(`asset_registry?project_id=eq.${projectId}&kind=eq.sfx&select=name,asset_id`);
      if (sounds.length) {
        const map = sounds.map((s) => `[${JSON.stringify(s.name)}] = ${JSON.stringify(s.asset_id)}`).join(", ");
        features.unshift(`do
local ids = {${map}}
local env = (getgenv and getgenv()) or _G
env.SFX = {play = function(name)
	if not ids[name] then return end
	local s = Instance.new("Sound")
	s.SoundId = ids[name]
	s.Parent = game:GetService("SoundService")
	s.Ended:Connect(function() s:Destroy() end)
	s:Play()
end}
end`);
      }
      const code = [...features, loader].join("\n\n");

      // Save a copy for the website's Code screen (contains no keys)
      await db("bundle_cache?on_conflict=project_id", {
        method: "POST",
        headers: { Prefer: "resolution=merge-duplicates" },
        body: JSON.stringify({
          project_id: projectId,
          luau_code: code,
          bundle_hash: loaderHash, // row is deleted when features change
          built_at: new Date().toISOString(),
        }),
      });
      res.type("text/plain").send(code);
    } catch (err) {
      console.error(err.message);
      res.status(500).send("Bootstrap failed, check Render logs");
    }
  });
};
module.exports.db = db;
