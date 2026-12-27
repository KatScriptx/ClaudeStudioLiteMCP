// Read and write Obsidian notes kept in a private GitHub repo
const { z } = require("zod");
const REPO = process.env.OBSIDIAN_REPO; // like name/vault
const TOKEN = process.env.OBSIDIAN_TOKEN;
const BRANCH = process.env.OBSIDIAN_BRANCH || "main";

const reply = (text) => ({ content: [{ type: "text", text }] });

async function github(path, options = {}) {
  if (!REPO || !TOKEN) throw new Error("Set OBSIDIAN_REPO and OBSIDIAN_TOKEN in Render");
  const res = await fetch(`https://api.github.com/repos/${REPO}/${path}`, {
    ...options,
    headers: { Authorization: `Bearer ${TOKEN}`, Accept: "application/vnd.github+json", "User-Agent": "obsidian-tools" },
    signal: AbortSignal.timeout(15000),
  });
  if (res.status === 404) return null;
  if (!res.ok) throw new Error(`GitHub returned ${res.status}`);
  return res.json();
}

function notePath(path) {
  const clean = path.trim().replace(/^\/+/, "").replace(/(\.md)?$/i, ".md");
  if (clean.split("/").some((p) => !p || p.startsWith("."))) throw new Error("That note path isn't allowed");
  return clean;
}
const url = (path) => "contents/" + path.split("/").map(encodeURIComponent).join("/");
const read = (file) => Buffer.from(file.content, "base64").toString("utf8");
const safe = (fn) => async (args) => {
  try { return reply(await fn(args)); } catch (e) { return reply("Failed: " + e.message); }
};

module.exports = (server) => {
  server.tool("list_notes", "List the notes in the user's Obsidian vault", {}, safe(async () => {
    const tree = await github(`git/trees/${encodeURIComponent(BRANCH)}?recursive=1`);
    if (!tree) throw new Error("Repo or branch not found");
    const notes = tree.tree.map((t) => t.path).filter((p) => p.endsWith(".md") && !p.startsWith("."));
    return notes.slice(0, 500).join("\n") || "No notes yet";
  }));

  server.tool("read_note", "Read an Obsidian note", { path: z.string() }, safe(async ({ path }) => {
    const file = await github(`${url(notePath(path))}?ref=${encodeURIComponent(BRANCH)}`);
    return file ? read(file).slice(0, 30000) : "No note with that name";
  }));

  server.tool("write_note", "Add to an Obsidian note or create it. Only set replace when the user asks to overwrite",
    { path: z.string(), text: z.string().max(20000), replace: z.boolean().optional() },
    safe(async ({ path, text, replace }) => {
      const p = notePath(path);
      const file = await github(`${url(p)}?ref=${encodeURIComponent(BRANCH)}`);
      if (file && file.encoding !== "base64") throw new Error("That note is too large to edit");
      const body = file && !replace ? read(file).replace(/\n*$/, "\n\n") + text : text;
      const saved = await github(url(p), {
        method: "PUT",
        body: JSON.stringify({ message: "Update " + p, branch: BRANCH, sha: file?.sha, content: Buffer.from(body).toString("base64") }),
      });
      if (!saved) throw new Error("Repo not found or the token can't write to it");
      return (file ? "Updated " : "Created ") + p;
    }));
};
