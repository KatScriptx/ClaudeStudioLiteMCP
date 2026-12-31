// Draws one small tile: a square Roblox-style stud on a plain color, as a PNG. wood: with soft grain lines that follow U
const zlib = require("zlib");
const N = 128;
function crc(buf) {
  let c = ~0;
  for (const b of buf) { c ^= b; for (let k = 0; k < 8; k++) c = (c >>> 1) ^ (0xedb88320 & -(c & 1)); }
  return ~c >>> 0;
}
function chunk(type, data) {
  const body = Buffer.concat([Buffer.from(type), data]);
  const out = Buffer.alloc(body.length + 8);
  out.writeUInt32BE(data.length, 0); body.copy(out, 4); out.writeUInt32BE(crc(body), body.length + 4);
  return out;
}
// How bright each pixel is, 1 = the color itself
function light(x, y, wood) {
  const a = 34, b = 93, edge = 7; // the stud is a bit under half of the tile
  let k = 1;
  if (wood) k += 0.045 * Math.sin((y / N) * Math.PI * 2 * 5 + 0.9 * Math.sin((x / N) * Math.PI * 2)) + 0.03 * Math.sin((y / N) * Math.PI * 2 * 11);
  const inside = x >= a && x <= b && y >= a && y <= b;
  if (inside) {
    const l = x - a, t = y - a, r = b - x, d = b - y, m = Math.min(l, t, r, d);
    if (m >= edge) return k * 1.07;
    return k * (m === t ? 1.24 : m === l ? 1.15 : m === d ? 0.72 : 0.82);
  }
  const s = Math.max(a - x, x - b - 5, a - y, y - b - 7, 0); // a soft shadow under the stud
  return s < 5 && (x > b || y > b) ? k * (0.8 + s * 0.04) : k;
}
module.exports = function tile([r, g, b], wood) {
  const raw = Buffer.alloc((N * 3 + 1) * N);
  for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
    const k = light(x, y, wood);
    [r, g, b].forEach((c, i) => { raw[y * (N * 3 + 1) + 1 + x * 3 + i] = Math.max(0, Math.min(255, Math.round(c * k))); });
  }
  const head = Buffer.alloc(13);
  head.writeUInt32BE(N, 0); head.writeUInt32BE(N, 4); head[8] = 8; head[9] = 2;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk("IHDR", head), chunk("IDAT", zlib.deflateSync(raw)), chunk("IEND", Buffer.alloc(0))]);
};
