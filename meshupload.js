// Turns the Blender OBJ into glTF and uploads it to Roblox as a Model
const KEY = process.env.ROBLOX_API_KEY;
const USER = process.env.ROBLOX_USER_ID;
const tile = require("./studtile");
const API = "https://apis.roblox.com/assets/v1/";

// Objects named like lion_48_56_140 get that color.
// With "stud" or "woodstud" in the name too, like rim_woodstud_134_82_48, they get studs from their UVs: 1 UV unit is 1 stud
function objToGltf(obj) {
  const verts = [], uvs = [], groups = new Map();
  let current = "mesh";
  for (const line of obj.split("\n")) {
    const [tag, ...p] = line.trim().split(/\s+/);
    if (tag === "v") verts.push(p.slice(0, 3).map(Number));
    else if (tag === "vt") uvs.push([Number(p[0]), 1 - Number(p[1])]);
    else if (tag === "o") current = p.join("_");
    else if (tag === "f") {
      const ids = p.map((s) => { const i = parseInt(s, 10); return i < 0 ? verts.length + i : i - 1; });
      const at = p.map((s) => { const i = parseInt(s.split("/")[1], 10); return Number.isNaN(i) ? null : i < 0 ? uvs.length + i : i - 1; });
      if (!groups.has(current)) groups.set(current, []);
      for (let i = 1; i < ids.length - 1; i++) groups.get(current).push(Object.assign([ids[0], ids[i], ids[i + 1]], { uv: [at[0], at[i], at[i + 1]] }));
    }
  }
  if (!groups.size) throw new Error("The model has no faces");
  const g = { asset: { version: "2.0" }, scene: 0, scenes: [{ nodes: [] }], nodes: [], meshes: [], materials: [], accessors: [], bufferViews: [] };
  const chunks = [];
  let offset = 0;
  const add = (floats, extra, size = 3) => {
    const b = Buffer.alloc(floats.length * 4);
    floats.forEach((f, i) => b.writeFloatLE(f, i * 4));
    g.bufferViews.push({ buffer: 0, byteOffset: offset, byteLength: b.length, target: 34962 });
    g.accessors.push({ bufferView: g.bufferViews.length - 1, componentType: 5126, count: floats.length / size, type: size === 2 ? "VEC2" : "VEC3", ...extra });
    chunks.push(b);
    offset += b.length;
    return g.accessors.length - 1;
  };
  for (const [name, tris] of groups) {
    if (tris.length > 20000) throw new Error(`${name} has ${tris.length} triangles; keep each object under 20000`);
    const pos = [], nor = [], tex = [], min = [Infinity, Infinity, Infinity], max = [-Infinity, -Infinity, -Infinity];
    for (const t of tris) {
      const [a, b, c] = t.map((i) => verts[i]);
      const u = b.map((v, i) => v - a[i]), w = c.map((v, i) => v - a[i]);
      const n = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]];
      const len = Math.hypot(...n) || 1;
      for (const i of t.uv) tex.push(...(uvs[i] || [0, 0]));
      for (const v of [a, b, c]) {
        pos.push(...v);
        nor.push(...(len > 0 ? n.map((x) => x / len) : [0, 1, 0]));
        v.forEach((x, i) => { min[i] = Math.min(min[i], Math.fround(x)); max[i] = Math.max(max[i], Math.fround(x)); });
      }
    }
    const rgb = name.match(/_(\d{1,3})_(\d{1,3})_(\d{1,3})/);
    const color = rgb ? rgb.slice(1, 4).map((c) => Math.pow(Math.min(c, 255) / 255, 2.2)) : [0.6, 0.6, 0.6];
    const studs = rgb && /stud/i.test(name) && tris.every((t) => t.uv.every((i) => uvs[i]));
    if (studs) {
      g.images = g.images || []; g.textures = g.textures || []; g.samplers = [{ wrapS: 10497, wrapT: 10497 }];
      g.images.push({ name: `tile_${g.images.length}`, mimeType: "image/png", uri: "data:image/png;base64," + tile(rgb.slice(1, 4).map((c) => Math.min(c, 255)), /woodstud/i.test(name)).toString("base64") });
      g.textures.push({ sampler: 0, source: g.images.length - 1 });
    }
    g.materials.push({ name, pbrMetallicRoughness: { ...(studs ? { baseColorTexture: { index: g.textures.length - 1 } } : { baseColorFactor: [...color, 1] }), metallicFactor: 0, roughnessFactor: 0.8 } });
    g.meshes.push({ name, primitives: [{ attributes: { POSITION: add(pos, { min, max }), NORMAL: add(nor), ...(studs && { TEXCOORD_0: add(tex, {}, 2) }) }, material: g.materials.length - 1 }] });
    g.nodes.push({ name, mesh: g.meshes.length - 1 });
    g.scenes[0].nodes.push(g.nodes.length - 1);
  }
  g.buffers = [{ byteLength: offset, uri: "data:application/octet-stream;base64," + Buffer.concat(chunks).toString("base64") }];
  return Buffer.from(JSON.stringify(g));
}

async function roblox(path, options = {}) {
  const res = await fetch(API + path, { ...options, headers: { "x-api-key": KEY }, signal: AbortSignal.timeout(20000) });
  const text = await res.text();
  if (!res.ok) throw new Error(`Roblox returned ${res.status}: ${text.slice(0, 300)}`);
  return JSON.parse(text);
}

async function uploadModel(name, obj) {
  if (!KEY || !/^\d+$/.test(USER || "")) return "Not uploaded: set ROBLOX_API_KEY and ROBLOX_USER_ID in Render";
  try {
    const form = new FormData();
    form.append("request", JSON.stringify({
      assetType: "Model", displayName: name.slice(0, 50), description: "Blender model",
      creationContext: { creator: { userId: USER } },
    }));
    form.append("fileContent", new Blob([objToGltf(obj)], { type: "model/gltf+json" }), "model.gltf");
    let op = await roblox("assets", { method: "POST", body: form });
    const id = op.path.split("/").pop();
    for (let i = 0; i < 15 && !op.done; i++) {
      await new Promise((r) => setTimeout(r, 2000));
      op = await roblox("operations/" + encodeURIComponent(id));
    }
    if (!op.done) return `Upload still processing (operationId ${id})`;
    if (op.error) throw new Error(op.error.message || JSON.stringify(op.error));
    return `Uploaded model: rbxassetid://${op.response.assetId} (moderation: ${op.response.moderationResult?.moderationState || "unknown"})`;
  } catch (e) {
    return "Upload failed: " + e.message;
  }
}

module.exports = { uploadModel, objToGltf };
