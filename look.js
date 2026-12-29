// see_game: a picture of the 3D view, in the editor or while playing.
// The plugin takes it with CaptureService and posts it here as raw RGB.
const express = require("express");
const zlib = require("zlib");

const MAX_SIDE = 2048;
let lastPlay = 0; // last time the plugin's Play copy asked for work
let waiting = null; // the see_game call that wants a picture

// (zlib.crc32 needs a newer Node than some hosts have)
const CRC = Array.from({ length: 256 }, (_, n) => {
  for (let i = 0; i < 8; i++) n = n & 1 ? (n >>> 1) ^ 0xedb88320 : n >>> 1;
  return n >>> 0;
});
const crc32 = (data) => (data.reduce((c, byte) => CRC[(c ^ byte) & 255] ^ (c >>> 8), 0xffffffff) ^ 0xffffffff) >>> 0;

function png(width, height, rgb) {
  const chunk = (type, data) => {
    const body = Buffer.concat([Buffer.from(type), data]);
    const out = Buffer.alloc(body.length + 8);
    out.writeUInt32BE(data.length, 0);
    body.copy(out, 4);
    out.writeUInt32BE(crc32(body), body.length + 4);
    return out;
  };
  const head = Buffer.alloc(13);
  head.writeUInt32BE(width, 0);
  head.writeUInt32BE(height, 4);
  head.set([8, 2], 8); // 8 bits, RGB
  const rows = Buffer.alloc((width * 3 + 1) * height); // each row starts with filter 0
  for (let y = 0; y < height; y++) rgb.copy(rows, y * (width * 3 + 1) + 1, y * width * 3, (y + 1) * width * 3);
  return Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    chunk("IHDR", head), chunk("IDAT", zlib.deflateSync(rows)), chunk("IEND", Buffer.alloc(0)),
  ]);
}

function finish(result) {
  if (!waiting) return;
  clearTimeout(waiting.timer);
  waiting.resolve(result);
  waiting = null;
}

exports.tool = (server, send) => {
  const text = (t) => ({ content: [{ type: "text", text: t }] });
  server.tool("see_game",
    "Take a picture of the user's 3D view, in the editor or while they are playing. Use it to check maps, models and UI after building them",
    {}, async () => {
      if (waiting) return text("Another picture is being taken, try again in a few seconds");
      const playing = Date.now() - lastPlay < 6000;
      const picture = new Promise((resolve) => {
        waiting = { resolve, timer: setTimeout(() => finish({ error: "No picture arrived. Is the 3D view on screen, and is the plugin up to date?" }), 25000) };
      });
      if (!playing) {
        // Not playing: the plugin's normal connection takes it
        const answer = (await send("look")).content[0].text;
        if (answer !== "OK") finish({ error: answer });
      }
      const result = await picture;
      if (result.error) return text(result.error);
      return { content: [
        { type: "text", text: `The 3D view ${playing ? "while playing" : "in the editor"}, ${result.width}x${result.height}` },
        { type: "image", data: png(result.width, result.height, result.rgb).toString("base64"), mimeType: "image/png" },
      ] };
    });
};

exports.routes = (app, SECRET) => {
  // The Play copy of the plugin asks this every 2 seconds
  app.get(`/play/${SECRET}`, (req, res) => {
    lastPlay = Date.now();
    res.json({ look: !!waiting });
  });
  app.post(`/look/${SECRET}`, express.raw({ type: "application/octet-stream", limit: "13mb" }), (req, res) => {
    const width = Number(req.query.w), height = Number(req.query.h);
    const good = [width, height].every((n) => Number.isInteger(n) && n > 0 && n <= MAX_SIDE)
      && Buffer.isBuffer(req.body) && req.body.length === width * height * 3;
    if (req.query.error) finish({ error: "Couldn't take the picture: " + String(req.query.error).slice(0, 300) });
    else if (good) finish({ width, height, rgb: req.body });
    else return res.sendStatus(400);
    res.sendStatus(200);
  });
};
