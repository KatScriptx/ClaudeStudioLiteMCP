// Read and write Obsidian notes kept in a private GitHub repo
const { z } = require("zod");
const REPO = process.env.OBSIDIAN_REPO; // like name/vault
const TOKEN = process.env.OBSIDIAN_TOKEN;
const BRANCH = process.env.OBSIDIAN_BRANCH || "main";
// Optional: keep the vault in one folder of the repo, like "vault". The tools can't touch anything outside it
const ROOT = (process.env.OBSIDIAN_FOLDER || "").replace(/^\/+|\/+$/g, "");
const PREFIX = ROOT ? ROOT + "/" : "";

const IMAGE = /\.(png|jpe?g|webp|gif)$/i;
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
const url = (path) => "contents/" + (PREFIX + path).split("/").map(encodeURIComponent).join("/");
// The repo's files that are inside the vault, with paths relative to it
const inVault = (tree) => tree.tree.filter((t) => t.path.startsWith(PREFIX)).map((t) => ({ ...t, path: t.path.slice(PREFIX.length) }));
const read = (file) => Buffer.from(file.content, "base64").toString("utf8");
const safe = (fn) => async (args) => {
 try { return reply(await fn(args)); } catch (e) { return reply("Failed: " + e.message); }
};

module.exports = (server) => {
 server.tool("list_notes", "List the notes in the user's Obsidian vault", {}, safe(async () => {
 const tree = await github(`git/trees/${encodeURIComponent(BRANCH)}?recursive=1`);
 if (!tree) throw new Error("Repo or branch not found");
 const notes = inVault(tree).map((t) => t.path).filter((p) => p.endsWith(".md") && !p.startsWith("."));
 return notes.slice(0, 500).join("\n") || "No notes yet";
 }));

 server.tool("get_vault",
 "Get a style folder from the user's vault: its notes and pictures. Call with no folder to see the folders. " +
 "Call before making models or UI in one of their styles",
 { folder: z.string().optional(), limit: z.number().int().min(1).max(6).default(4).describe("Pictures per call"),
 offset: z.number().int().min(0).default(0).describe("Skip this many pictures to see more") },
 async ({ folder, limit = 4, offset = 0 }) => {
 try {
 const tree = await github(`git/trees/${encodeURIComponent(BRANCH)}?recursive=1`);
 if (!tree) throw new Error("Repo or branch not found");
 const files = inVault(tree).filter((t) => t.type === "blob" && !t.path.split("/").some((p) => p.startsWith(".")) &&
 (t.path.endsWith(".md") || IMAGE.test(t.path)));
 // Every folder, including ones that only hold other folders
 const folders = [...new Set(files.flatMap((f) => {
 const parts = f.path.split("/").slice(0, -1);
 return parts.map((_, i) => parts.slice(0, i + 1).join("/"));
 }))].sort();
 const wanted = (folder || "").trim().replace(/^\/+|\/+$/g, "").toLowerCase();
 // Match the full path first, then just the folder's own name
 const match = wanted && (folders.find((f) => f.toLowerCase() === wanted)
 || folders.find((f) => f.toLowerCase().split("/").pop() === wanted));
 if (!match) {
 const count = (f, test) => files.filter((t) => t.path.startsWith(f + "/") && test(t.path)).length;
 // Only three levels deep, so a big vault still fits in one reply
 const list = folders.filter((f) => f.split("/").length <= 3).map((f) => `${f} (${count(f, (p) => IMAGE.test(p))} pictures, ${count(f, (p) => p.endsWith(".md"))} notes)`);
 return reply((wanted ? `No folder called "${folder}".\n` : "") + (list.join("\n") || "The vault has no folders yet"));
 }
 const inside = files.filter((t) => t.path.startsWith(match + "/"));
 const blob = async (file) => {
 const data = await github(`git/blobs/${file.sha}`);
 if (!data) throw new Error("Couldn't read " + file.path);
 return data.content.replace(/\s/g, "");
 };
 let text = `Folder: ${match}`;
 if (offset === 0) {
 for (const note of inside.filter((t) => t.path.endsWith(".md"))) {
 if (text.length > 8000) { text += "\n\n(More notes: use read_note)"; break; }
 text += `\n\n## ${note.path}\n` + Buffer.from(await blob(note), "base64").toString("utf8").slice(0, 3000);
 }
 }
 const content = [{ type: "text", text }];
 const pictures = inside.filter((t) => IMAGE.test(t.path));
 for (const picture of pictures.slice(offset, offset + limit)) {
 if (picture.size > 3 * 1024 * 1024) {
 content.push({ type: "text", text: `${picture.path} skipped: over 3 MB` });
 continue;
 }
 const ext = picture.path.split(".").pop().toLowerCase();
 content.push({ type: "text", text: picture.path });
 content.push({ type: "image", data: await blob(picture), mimeType: `image/${ext === "jpg" ? "jpeg" : ext}` });
 }
 if (offset + limit < pictures.length) {
 content.push({ type: "text", text: `${pictures.length - offset - limit} more pictures: use offset ${offset + limit}` });
 }
 return { content };
 } catch (e) {
 return { content: [{ type: "text", text: "Failed: " + e.message }], isError: true };
 }
 });

 server.tool("upload_vault_image",
 "Upload a PNG from the user's vault to Roblox unchanged and get its asset id, to use in the game instead of drawing new art. " +
 "Give the full path as get_vault shows it, or just words from the file name to search for it first",
 { picture: z.string().min(2).max(300) },
 async ({ picture }) => {
 const say = (text) => ({ content: [{ type: "text", text }] });
 try {
 const tree = await github(`git/trees/${encodeURIComponent(BRANCH)}?recursive=1`);
 if (!tree) throw new Error("Repo or branch not found");
 const pngs = inVault(tree).filter((t) => t.type === "blob" && /\.png$/i.test(t.path));
 const file = pngs.find((t) => t.path === picture.trim());
 if (!file) {
 const words = picture.toLowerCase().split(/[^a-z0-9]+/).filter((w) => w && w !== "png");
 const found = pngs.filter((t) => words.length && words.every((w) => t.path.toLowerCase().includes(w)));
 if (!found.length) return say(`No PNG matches "${picture}". Try fewer words`);
 const list = found.slice(0, 30).map((t) => t.path).join("\n");
 return say(`Nothing uploaded yet. ${found.length} matching pictures, call again with one full path:\n${list}`);
 }
 const data = await github(`git/blobs/${file.sha}`);
 if (!data) throw new Error("Couldn't read that picture");
 const name = file.path.split("/").pop().replace(/\.png$/i, "").replace(/[^A-Za-z0-9_ ]+/g, " ").trim().slice(0, 50);
 return await require("./art").uploadPng(name || "Vault picture", Buffer.from(data.content, "base64"));
 } catch (e) {
 return { content: [{ type: "text", text: "Failed: " + e.message }], isError: true };
 }
 });

 server.tool("read_note", "Read an Obsidian note", { path: z.string() }, safe(async ({ path }) => {
 const file = await github(`${url(notePath(path))}?ref=${encodeURIComponent(BRANCH)}`);
 return file ? read(file).slice(0, 30000) : "No note with that name";
 }));

 server.tool("read_vault_file",
 "Read code from a style pack in the vault (builders, kits, examples). Give a folder to list its files, or a file's full path to read it",
 { path: z.string().max(300), offset: z.number().int().min(0).default(0).describe("Character to continue from") },
 safe(async ({ path, offset = 0 }) => {
 const clean = path.trim().replace(/^\/+|\/+$/g, "");
 if (clean.split("/").some((p) => p.startsWith("."))) throw new Error("That path isn't allowed");
 const tree = await github(`git/trees/${encodeURIComponent(BRANCH)}?recursive=1`);
 if (!tree) throw new Error("Repo or branch not found");
 const code = inVault(tree).filter((t) => t.type === "blob" && /\.(luau|lua|py|json|md)$/i.test(t.path) &&
 !t.path.split("/").some((p) => p.startsWith(".")));
 const file = code.find((t) => t.path === clean);
 if (!file) {
 const inside = code.filter((t) => !clean || t.path.startsWith(clean + "/"));
 if (!inside.length) return "No code files there. Use a path as get_vault shows it";
 return inside.slice(0, 200).map((t) => `${t.path} (${t.size} bytes)`).join("\n");
 }
 const data = await github(`git/blobs/${file.sha}`);
 if (!data) throw new Error("Couldn't read that file");
 const text = read(data);
 const end = offset + 15000;
 return text.slice(offset, end) + (end < text.length ? `\n[CUT OFF: read again with offset ${end}. ${text.length} characters in total]` : "");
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
