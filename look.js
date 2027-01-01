// see_game: a picture of the 3D view, in the editor or while playing.
// watch_motion: many small pictures in a row while playing, put together in one, to check how things move.
// The plugin takes it with CaptureService and posts it here as raw RGB.
const express = require("express");
const zlib = require("zlib");
const { z } = require("zod");

const MAX_SIDE = 2048;
let lastPlay = 0; // last time the plugin's Play copy asked for work
let canWatch = false; // the Play copy is new enough for watch_motion
let canPlay = false; // and for play_steps
let backup = ""; // why Play uses the backup part of the small plugin, empty if it doesn't
let stopAt = 0; // when stop_play was asked
let waiting = null; // the see_game or watch_motion call that wants pictures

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

// The pictures next to each other, with the number of each one in its corner
const DIGITS = [[7, 5, 5, 5, 7], [2, 6, 2, 2, 7], [7, 1, 7, 4, 7], [7, 1, 7, 1, 7], [5, 5, 7, 1, 1], [7, 4, 7, 1, 7], [7, 4, 7, 5, 7], [7, 1, 1, 1, 1], [7, 5, 7, 5, 7], [7, 5, 7, 1, 7]];
function together(frames) {
  const w = Math.max(...frames.map((f) => f.width)), h = Math.max(...frames.map((f) => f.height)), gap = 6;
  const across = frames.length <= 3 ? frames.length : frames.length <= 6 ? 3 : 4, down = Math.ceil(frames.length / across);
  const width = across * w + (across - 1) * gap, height = down * h + (down - 1) * gap, rgb = Buffer.alloc(width * height * 3, 255);
  frames.forEach((f, i) => {
    const left = (i % across) * (w + gap), top = Math.floor(i / across) * (h + gap);
    for (let y = 0; y < f.height; y++) f.rgb.copy(rgb, ((top + y) * width + left) * 3, y * f.width * 3, (y + 1) * f.width * 3);
    const name = String(i + 1), dot = 4, box = (x0, y0, bw, bh, color) => {
      for (let y = Math.max(0, y0); y < Math.min(height, y0 + bh); y++) for (let x = x0; x < Math.min(width, x0 + bw); x++) rgb.fill(color, (y * width + x) * 3, (y * width + x) * 3 + 3);
    };
    box(left, top, name.length * 4 * dot + dot, 7 * dot, 0);
    [...name].forEach((c, n) => DIGITS[c].forEach((row, y) => { for (let x = 0; x < 3; x++) if (row & (4 >> x)) box(left + dot + (n * 4 + x) * dot, top + dot + y * dot, dot, dot, 255); }));
  });
  return { width, height, data: png(width, height, rgb).toString("base64") };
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
  server.tool("watch_motion",
    "See how something moves while the user is playing: takes 4 to 12 pictures in a row and gives them back as one picture, numbered in order. Use it after making or changing an animation, a pet, a moving door, an effect or moving UI. With a target, the player's camera goes to it for those seconds and then goes back. The user must be in Play mode, so ask them to press Play first. For things that only happen now and then, use more seconds",
    {
      target: z.string().max(200).regex(/^[^\r\n]*$/).optional().describe("What to look at, like Workspace/Moonfire Kitsune. Leave it out to use what the player sees"),
      view: z.enum(["side", "front", "back", "corner"]).default("side").describe("side is best for walking"),
      seconds: z.number().min(1).max(30).default(4),
      pictures: z.number().int().min(4).max(12).default(8),
    }, async ({ target, view, seconds, pictures }) => {
      if (waiting) return text("Another picture is being taken, try again in a few seconds");
      if (Date.now() - lastPlay > 6000) return text("The game isn't playing. Ask the user to press Play in RuStudio, then try again.");
      if (!canWatch) return text("The user's plugin is too old for this. Ask them to load the newest Claude Lite plugin, then press Play again.");
      const result = await new Promise((resolve) => {
        const late = () => { const got = waiting.frames; finish(got.length ? { frames: got } : { error: "No pictures arrived. Is the game still playing, with the 3D view on screen?" }); };
        waiting = { resolve, late, frames: [], timer: setTimeout(late, seconds * 1000 + 25000), motion: { target: target || "", view, seconds, pictures } };
      });
      if (result.error) return text(result.error);
      const frames = result.frames.sort((a, b) => a.at - b.at), sheet = together(frames);
      const list = frames.map((f, i) => `${i + 1}: ${f.at.toFixed(2)} s${f.where ? `, at ${f.where}` : ""}`).join("\n");
      return { content: [
        { type: "text", text: `${frames.length} pictures while playing${target ? ` of ${target}, from the ${view}` : ""}, in order from left to right, top to bottom:\n${list}${frames.length < pictures ? `\n${pictures - frames.length} didn't arrive.` : ""}` },
        { type: "image", data: sheet.data, mimeType: "image/png" },
      ] };
    });
  const playing = () => Date.now() - lastPlay < 6000;
  server.tool("start_play", "Start Play mode in RuStudio, to test the game. Tell the user first. Then use play_steps, watch_motion or see_game, and stop_play at the end", {}, async () => {
    if (playing()) return text("The game is already playing");
    const answer = (await send("play")).content[0].text;
    if (answer !== "OK") return text(/^File not found/.test(answer) ? "The user's plugin is too old for this" : answer);
    for (let i = 0; i < 45; i++) {
      await new Promise((r) => setTimeout(r, 1000));
      if (playing()) return text("The game is playing" + (backup ? `. The plugin uses its backup part here, because: ${backup}` : ""));
    }
    return text("Play didn't start in 45 seconds. Ask the user what they see, or to press Play themselves");
  });
  server.tool("stop_play", "Stop Play mode in RuStudio, after a test", {}, async () => {
    if (!playing()) return text("The game isn't playing");
    stopAt = Date.now();
    for (let i = 0; i < 20; i++) {
      await new Promise((r) => setTimeout(r, 1000));
      if (Date.now() - lastPlay > 5000) { stopAt = 0; return text("Play stopped"); }
    }
    stopAt = 0;
    return text("Play is still on. Ask the user to press Stop in RuStudio");
  });
  server.tool("play_steps",
    "Play the user's game like a player, in Play mode: tap buttons with real taps, press keys, walk to places and take pictures. Gives back what happened at each step, with PROBLEM where something went wrong, and the pictures. It only touches the running test, nothing is saved. Begin with a buttons step to see what is on the screen. Buttons that cost real Robux are skipped. The user can press Stop",
    {
      steps: z.array(z.object({
        do: z.enum(["buttons", "tap", "key", "type", "walk", "wait", "look"]).describe("buttons: list what can be tapped. tap: target is the text or name of a button. key: target like E or Space, seconds to hold it. type: target is the text. walk: to target (like Workspace/Moonfire Kitsune) or x and z. look: take a picture, up to 6"),
        target: z.string().max(200).optional(), x: z.number().optional(), y: z.number().optional(), z: z.number().optional(),
        seconds: z.number().min(0).max(40).optional(), near: z.number().min(1).max(50).optional().describe("walk: how close is close enough"),
      })).min(1).max(25),
    }, async ({ steps }) => {
      if (waiting) return text("Another test or picture is still going, try again in a few seconds");
      if (!playing()) return text("The game isn't playing. Use start_play, or ask the user to press Play");
      if (!canPlay) return text("The user's plugin is too old for this. They have to close RuStudio and open it again");
      const result = await new Promise((resolve) => {
        const late = () => finish({ frames: waiting.frames, log: ["PROBLEM: the test never finished. Did the game stop?"] });
        waiting = { resolve, late, frames: [], steps, timer: setTimeout(late, 160000) };
      });
      const frames = result.frames.sort((a, b) => a.at - b.at);
      return { content: [
        { type: "text", text: result.log.join("\n") || "Nothing happened" },
        ...frames.map((f) => ({ type: "image", data: png(f.width, f.height, f.rgb).toString("base64"), mimeType: "image/png" })),
      ] };
    });
};

exports.routes = (app, SECRET) => {
  app.post(`/played/${SECRET}`, express.json({ limit: "200kb" }), (req, res) => {
    const log = Array.isArray((req.body || {}).log) ? req.body.log.slice(0, 40).map((t) => String(t).slice(0, 4000)) : [];
    lastPlay = Date.now(); // it can't ask for work while it plays the steps
    if (waiting && waiting.played) finish({ frames: waiting.frames, log });
    res.sendStatus(200);
  });
  // The Play copy of the plugin asks this every 2 seconds
  app.get(`/play/${SECRET}`, (req, res) => {
    if (req.query.side === "server") return res.json({ stop: Date.now() - stopAt < 20000 });
    lastPlay = Date.now();
    canWatch = Number(req.query.v) >= 2;
    backup = String(req.query.why || "").slice(0, 300);
    canPlay = Number(req.query.v) >= 3;
    if (waiting && waiting.steps) { const { steps } = waiting; waiting.steps = null; waiting.played = true; return res.json({ steps }); }
    const motion = waiting && waiting.motion;
    if (motion) waiting.motion = null; // only once
    res.json({ look: !!waiting && !waiting.frames, ...(motion && { motion }) });
  });
  app.post(`/look/${SECRET}`, express.raw({ type: "application/octet-stream", limit: "13mb" }), (req, res) => {
    const width = Number(req.query.w), height = Number(req.query.h);
    const good = [width, height].every((n) => Number.isInteger(n) && n > 0 && n <= MAX_SIDE)
      && Buffer.isBuffer(req.body) && req.body.length === width * height * 3;
    if (waiting && waiting.frames && (good || req.query.done || req.query.error)) {
      lastPlay = Date.now();
      const { frames, late } = waiting;
      if (good && frames.length < 12) frames.push({ width, height, rgb: req.body, at: Number(req.query.t) || 0, where: String(req.query.p || "").replace(/[^\d., -]/g, "").slice(0, 60) });
      if (waiting.played) return res.sendStatus(200); // play_steps ends by itself
      clearTimeout(waiting.timer);
      waiting.timer = setTimeout(late, 15000);
      if (req.query.error && !frames.length) finish({ error: "Couldn't take the pictures: " + String(req.query.error).slice(0, 300) });
      else if (req.query.done || req.query.error) late();
    } else if (req.query.error) finish({ error: "Couldn't take the picture: " + String(req.query.error).slice(0, 300) });
    else if (good) finish({ width, height, rgb: req.body });
    else return res.sendStatus(400);
    res.sendStatus(200);
  });
};
