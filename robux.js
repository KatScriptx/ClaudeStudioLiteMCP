// Game passes and developer products: looks at what the Roblox key may do, and makes them for the user
const fs = require("fs");
const path = require("path");
const { z } = require("zod");

const KEY = process.env.ROBLOX_API_KEY;
const API = "https://apis.roblox.com/";
const reply = (text) => ({ content: [{ type: "text", text }] });
const fail = (text) => ({ ...reply(text), isError: true });
const KINDS = {
  pass: { url: "game-passes/v1/universes/U/game-passes", list: "gamePasses", id: "gamePassId", scope: "game-pass", label: "Game Passes" },
  product: { url: "developer-products/v2/universes/U/developer-products", list: "developerProducts", id: "productId", scope: "developer-product", label: "Developer Products" },
};

async function roblox(url, options = {}) {
  const res = await fetch(API + url, { ...options, headers: { "x-api-key": KEY, ...options.headers }, signal: AbortSignal.timeout(20000) });
  const text = await res.text();
  if (!res.ok) throw Object.assign(new Error(`Roblox returned ${res.status}: ${text.slice(0, 300).split(KEY).join("[key]")}`), { status: res.status });
  return text ? JSON.parse(text) : {};
}

async function universeOf(placeId) {
  const id = (await roblox(`universes/v1/places/${placeId}/universe`)).universeId;
  if (!id) throw new Error("This place has no game on Roblox yet. Publish it first");
  return id;
}

async function listAll(kind, universe) {
  const k = KINDS[kind], all = [];
  let token = "";
  for (let page = 0; page < 10; page++) {
    const data = await roblox(`${k.url.replace("U", universe)}/creator?pageSize=50${token ? "&pageToken=" + encodeURIComponent(token) : ""}`);
    all.push(...(data[k.list] || []));
    token = data.nextPageToken;
    if (!token) break;
  }
  return all;
}
const show = (kind, i) => `${i.name}: ${kind} id ${i[KINDS[kind].id]}, ${i.priceInformation?.defaultPriceInRobux ?? "no price"} Robux, ${i.isForSale ? "for sale" : "not for sale"}`;

// Never gives back the key itself, only what it may do
async function checkKey(placeId) {
  const info = await roblox("api-keys/v1/introspect", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ apiKey: KEY }) });
  const lines = [`Key: ${info.enabled ? "on" : "OFF"}${info.expired ? ", EXPIRED" : ""}`];
  for (const s of info.scopes || []) lines.push(`- ${s.name}: ${(s.operations || []).join(", ")}`);
  const universe = await universeOf(placeId);
  for (const [kind, k] of Object.entries(KINDS)) {
    const ops = (info.scopes || []).filter((s) => s.name === k.scope).flatMap((s) => s.operations || []);
    const missing = ["read", "write"].filter((o) => !ops.includes(o));
    if (missing.length) { lines.push(`${k.label}: MISSING ${missing.join(" and ")}`); continue; }
    try {
      const items = await listAll(kind, universe);
      lines.push(`${k.label}: OK for this game, ${items.length} made so far`, ...items.map((i) => "  " + show(kind, i)));
    } catch (e) {
      lines.push(`${k.label}: has the permission, but not for this game (${e.message})`);
    }
  }
  return reply(lines.join("\n"));
}

function picturePart(picture) {
  const root = path.join(__dirname, "vault");
  const file = path.resolve(__dirname, picture);
  if (!file.startsWith(root + path.sep) || !/\.png$/i.test(file)) throw new Error("The picture has to be a PNG in vault/");
  if (fs.statSync(file).size > 5e6) throw new Error("That picture is over 5 MB");
  return new Blob([fs.readFileSync(file)], { type: "image/png" });
}

async function make({ placeId, kind, name, description, price, forSale, picture }) {
  const k = KINDS[kind], universe = await universeOf(placeId);
  const old = (await listAll(kind, universe)).find((i) => i.name === name);
  if (old) return reply("Already there, nothing new was made. " + show(kind, old));
  const form = new FormData();
  form.append("name", name);
  form.append("description", description);
  form.append("isForSale", String(forSale));
  form.append("price", String(price));
  if (picture) form.append("imageFile", picturePart(picture), "icon.png");
  const made = await roblox(k.url.replace("U", universe), { method: "POST", body: form });
  // Roblox can say yes without doing it when a permission is missing, so look again
  const now = made[k.id] && (await listAll(kind, universe)).find((i) => i[k.id] === made[k.id]);
  if (!now) return fail(`Roblox said yes, but the ${kind} isn't in the list yet. Check again with check_robux_key before you try again`);
  return reply("Made. " + show(kind, now));
}

const guard = async (fn) => {
  if (!KEY) return fail("Set ROBLOX_API_KEY in Render first");
  try { return await fn(); } catch (e) { return fail("Robux items: " + e.message); }
};
const place = z.string().regex(/^\d{1,20}$/).describe("game.PlaceId of the published game");

module.exports = (server) => {
  server.tool("check_robux_key", "See what the user's Roblox API key may do (never the key itself), and which game passes and developer products a game already has. Changes nothing",
    { placeId: place }, ({ placeId }) => guard(() => checkKey(placeId)));
  server.tool("make_robux_item", "Make ONE game pass (bought once) or developer product (can be bought again) in the user's game. It costs players real Robux, so only use it when the user asked for exactly this item and price. " +
    "An item with the same name is never made twice. Returns its id",
    { placeId: place, kind: z.enum(["pass", "product"]), name: z.string().min(1).max(50), description: z.string().max(1000).default(""), price: z.number().int().min(1).max(100000),
      forSale: z.boolean().default(true), picture: z.string().max(300).optional().describe("A PNG in the user's vault, like vault/Studded/UI/toybox-ui/assets/icons/cash.png") },
    (args) => guard(() => make(args)));
};
module.exports.test = { checkKey, make };
