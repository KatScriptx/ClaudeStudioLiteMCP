// Returns the newest pictures in the public "refs" bucket, ready for OpenRouter
const BASE = `${process.env.SUPABASE_URL || "https://fcvgrodswolfjzwnkgkz.supabase.co"}/storage/v1/object`;

module.exports = async function refImages(limit = 4) {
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

  return (await res.json())
    .filter((f) => /\.(png|jpe?g|webp|gif)$/i.test(f.name))
    .map((f) => ({ type: "image_url", image_url: { url: `${BASE}/public/refs/${encodeURIComponent(f.name)}` } }));
};
