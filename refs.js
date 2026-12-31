// MCP tool "get_references": returns the newest pictures in the public "refs" bucket
const BASE = `${process.env.SUPABASE_URL || "https://fcvgrodswolfjzwnkgkz.supabase.co"}/storage/v1/object`;

async function fetchPictures(limit) {
  const key = process.env.SUPABASE_SECRET_KEY;
  if (!key) throw new Error("SUPABASE_SECRET_KEY is not set");
  const headers = { apikey: key, "Content-Type": "application/json" };
  if (key.startsWith("eyJ")) headers.Authorization = `Bearer ${key}`; // old service_role key

  const res = await fetch(`${BASE}/list/refs`, {
    method: "POST",
    headers,
    body: JSON.stringify({ prefix: "", limit, sortBy: { column: "created_at", order: "desc" } }),
  });
  if (!res.ok) throw new Error(`Storage ${res.status}: ${await res.text()}`);

  const content = [];
  for (const file of await res.json()) {
    if (!/\.(png|jpe?g|webp|gif)$/i.test(file.name)) continue;
    const picture = await fetch(`${BASE}/public/refs/${encodeURIComponent(file.name)}`);
    if (!picture.ok) continue;
    const data = Buffer.from(await picture.arrayBuffer());
    if (data.length > 4 * 1024 * 1024) {
      content.push({ type: "text", text: `${file.name} skipped: over 4 MB` });
      continue;
    }
    content.push({ type: "text", text: file.name });
    content.push({ type: "image", data: data.toString("base64"), mimeType: picture.headers.get("content-type") });
  }
  return content.length ? content : [{ type: "text", text: "No pictures in the refs bucket" }];
}

// fromChat(): the pictures the user just sent in the chat app, or null
module.exports = (server, fromChat = () => null) => {
  const { z } = require("zod");
  server.tool("get_references", "Look at the pictures the user sent with their chat message, or at the newest reference pictures they uploaded. Call before making models or UI",
    { limit: z.number().int().min(1).max(6).default(3) },
    async ({ limit }) => {
      const sent = await fromChat();
      if (sent) return { content: sent };
      try {
        return { content: await fetchPictures(limit) };
      } catch (e) {
        return { content: [{ type: "text", text: "Error: " + e.message }], isError: true };
      }
    });
};
