// Claude draws SVG, this turns it into a transparent PNG and uploads it to Roblox
const { z } = require("zod");
const { Resvg } = require("@resvg/resvg-js");

const KEY = process.env.ROBLOX_API_KEY;
const USER = process.env.ROBLOX_USER_ID;
const API = "https://apis.roblox.com/assets/v1/";
const reply = (text) => ({ content: [{ type: "text", text }] });
const fail = (text) => ({ ...reply(text), isError: true });

function render(svg) {
  if (/<\s*image\b|<!ENTITY/i.test(svg)) throw new Error("Draw with shapes only, no <image> tags");
  return new Resvg(svg, { fitTo: { mode: "width", value: 512 }, font: { loadSystemFonts: false } }).render().asPng();
}

async function roblox(path, options = {}) {
  const res = await fetch(API + path, { ...options, headers: { "x-api-key": KEY }, signal: AbortSignal.timeout(20000) });
  const text = await res.text();
  if (!res.ok) throw new Error(`Roblox returned ${res.status}: ${text.slice(0, 400)}`);
  return JSON.parse(text);
}

async function waitFor(operationId) {
  for (let i = 0; i < 15; i++) {
    const op = await roblox("operations/" + encodeURIComponent(operationId));
    if (op.done) {
      if (op.error) throw new Error(op.error.message || JSON.stringify(op.error));
      const state = op.response.moderationResult?.moderationState || "unknown";
      return reply(`Uploaded: rbxassetid://${op.response.assetId} (moderation: ${state})`);
    }
    await new Promise((r) => setTimeout(r, 2000));
  }
  return reply(`Still processing. Call check_art_upload with operationId ${operationId}`);
}

async function upload(name, png) {
  const form = new FormData();
  form.append("request", JSON.stringify({
    assetType: "Image", displayName: name, description: "UI art",
    creationContext: { creator: { userId: USER } },
  }));
  form.append("fileContent", new Blob([png], { type: "image/png" }), "art.png");
  const op = await roblox("assets", { method: "POST", body: form });
  return waitFor(op.path.split("/").pop());
}

const guard = async (fn) => {
  try { return await fn(); } catch (e) { return fail("Art error: " + String(e.message)); }
};
const svgArg = z.string().max(40000).describe("Full <svg> with a viewBox. Shapes and gradients only, no text");

module.exports = (server) => {
  server.tool("preview_art", "Render an SVG drawing to PNG so you can check how it looks before uploading", { svg: svgArg },
    ({ svg }) => guard(() => ({ content: [{ type: "image", data: render(svg).toString("base64"), mimeType: "image/png" }] })));

  server.tool("upload_art", "Upload an SVG drawing to Roblox as an image. Returns its asset id. Preview it first",
    { name: z.string().regex(/^[\w ]{1,50}$/), svg: svgArg },
    ({ name, svg }) => guard(() => {
      if (!KEY || !/^\d+$/.test(USER || "")) return fail("Set ROBLOX_API_KEY and ROBLOX_USER_ID in Render first");
      return upload(name, render(svg));
    }));

  server.tool("check_art_upload", "Check an upload that was still processing", { operationId: z.string().max(100) },
    ({ operationId }) => guard(() => waitFor(operationId)));
};

// Used by upload_vault_image: same Roblox upload, for a PNG that already exists
module.exports.uploadPng = (name, png) => guard(() => {
  if (!KEY || !/^\d+$/.test(USER || "")) return fail("Set ROBLOX_API_KEY and ROBLOX_USER_ID in Render first");
  return upload(name, png);
});
