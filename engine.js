// Translate + export endpoints, and engine MCP tools
const crypto = require("crypto");
const express = require("express");
const { z } = require("zod");
const { db } = require("./bootstrap");
const translate = require("./translate");

const PROJECT = process.env.PROJECT_ID; // project the MCP tools work on
const sha = (s) => crypto.createHash("sha256").update(s).digest("hex");
const enc = encodeURIComponent;
const insert = (table, row, conflict) =>
  db(table + (conflict ? `?on_conflict=${conflict}` : ""), {
    method: "POST",
    headers: conflict ? { Prefer: "resolution=merge-duplicates" } : {},
    body: JSON.stringify(row),
  });

async function auth(req) {
  const projectId = String(req.query.project_id || "");
  if (!/^[0-9a-f-]{36}$/i.test(projectId) || !req.get("x-api-key")) return null;
  const [key] = await db(`api_keys?key_hash=eq.${sha(req.get("x-api-key"))}&select=user_id`);
  if (!key) return null;
  const [p] = await db(`projects?id=eq.${projectId}&owner_id=eq.${key.user_id}&select=id`);
  return p ? projectId : null;
}

const route = (fn) => async (req, res) => {
  try {
    const projectId = await auth(req);
    if (!projectId) return res.status(401).json({ error: "Bad key or project" });
    await fn(req, res, projectId);
  } catch (e) {
    console.error(e.message);
    res.status(500).json({ error: "Failed, check Render logs" });
  }
};

module.exports = (app) => {
  app.use("/api", (req, res, next) => { // lets the website call these
    res.set({ "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "content-type, x-api-key" });
    if (req.method === "OPTIONS") return res.sendStatus(204);
    next();
  });

  app.post("/api/translate-plugin", express.json({ limit: "2mb" }), route(async (req, res, project_id) => {
    const { filename, content } = req.body || {};
    if (typeof filename !== "string" || typeof content !== "string") return res.status(400).json({ error: "Send filename and content" });
    const file_hash = sha(filename.split(".").pop().toLowerCase() + "\0" + content);
    const [hit] = await db(`file_hash_cache?project_id=eq.${project_id}&file_hash=eq.${file_hash}&select=result`);
    if (hit) return res.json(hit.result);
    const result = translate(filename, content);
    if (result.status === "ok") await insert("file_hash_cache", { project_id, file_hash, result }, "project_id,file_hash");
    res.json(result);
  }));

  app.get("/api/export", route(async (req, res, project_id) => {
    const rows = await db(`user_installed_plugins?project_id=eq.${project_id}&enabled=is.true&select=plugins(name,version,data,is_official)`);
    const xml = (s) => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    const list = rows.map((r) => r.plugins).filter((p) => p && p.is_official && p.data.code);
    const items = list.map((p, i) =>
      `<Item class="LocalScript" referent="R${i}"><Properties><string name="Name">${xml(p.name)}</string><ProtectedString name="Source">${xml(p.data.code)}</ProtectedString></Properties></Item>`);
    res.json({
      rbxmx: `<roblox version="4">${items.join("")}</roblox>`,
      changelog: list.map((p) => `- ${p.name} v${p.version}`).join("\n"),
    });
  }));
};

const attempts = new Map(); // error signature -> tries since last restart

module.exports.tools = (server) => {
  const tool = (name, about, shape, fn) =>
    server.tool(name, about, shape, async (args) => {
      let text;
      try { text = PROJECT ? await fn(args) : "Set PROJECT_ID in Render first"; }
      catch (e) { text = "Error: " + e.message; }
      return { content: [{ type: "text", text: typeof text === "string" ? text : JSON.stringify(text) }] };
    });
  const signature = (error) => error.replace(/\d+/g, "#").trim().slice(0, 200);

  tool("report_error", "Self-heal step 1: check known fixes and snapshot code before patching",
    { error: z.string(), target: z.string(), current_code: z.string() },
    async ({ error, target, current_code }) => {
      const sig = signature(error);
      const tries = (attempts.get(sig) || 0) + 1;
      if (tries > 3) return "Retry limit reached. Stop patching and ask the user.";
      attempts.set(sig, tries);
      await insert("snapshots", { project_id: PROJECT, target, content: current_code });
      const [known] = await db(`lessons_learned?project_id=eq.${PROJECT}&error_signature=eq.${enc(sig)}&select=fix`);
      return { attempt: tries, known_fix: known ? known.fix : null };
    });

  tool("save_fix", "Self-heal step 2: save a fix only after it worked", { error: z.string(), fix: z.string() },
    async ({ error, fix }) => {
      const sig = signature(error);
      await insert("lessons_learned", { project_id: PROJECT, error_signature: sig, fix }, "project_id,error_signature");
      attempts.delete(sig);
      return "Saved";
    });

  tool("save_preset", "Save a new version of a memory preset", { name: z.string(), data: z.string().describe("JSON") },
    async ({ name, data }) => {
      const [last] = await db(`memory_presets?project_id=eq.${PROJECT}&name=eq.${enc(name)}&select=version&order=version.desc&limit=1`);
      const version = last ? last.version + 1 : 1;
      await insert("memory_presets", { project_id: PROJECT, name, version, data: JSON.parse(data) });
      return `Saved ${name} v${version}`;
    });

  tool("get_memory", "Read presets and known fixes", {}, async () => ({
    presets: await db(`memory_presets?project_id=eq.${PROJECT}&select=name,version,data&order=created_at.desc&limit=20`),
    lessons: await db(`lessons_learned?project_id=eq.${PROJECT}&select=error_signature,fix&limit=30`),
  }));

  tool("register_asset", "Register a Blender mesh or a sound (kind sfx: ui_click, equip, error, reward)",
    { name: z.string(), kind: z.enum(["model", "mesh", "sfx"]), asset_id: z.string(), category: z.string().optional(), scale: z.number().optional() },
    async (a) => { await insert("asset_registry", { project_id: PROJECT, ...a }, "project_id,name"); return "Registered " + a.name; });

  tool("list_assets", "List registered meshes and sounds", {}, () =>
    db(`asset_registry?project_id=eq.${PROJECT}&select=name,kind,asset_id,category,scale`));
};
