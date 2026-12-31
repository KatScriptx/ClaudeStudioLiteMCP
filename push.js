// Notifications from the chat app: "Claude is done", when the app isn't open.
// The keys are made from SECRET, so there is nothing to set up. The devices are kept in memory: the app sends its own again with every message.
const crypto = require("crypto");
const webpush = require("web-push");

const ALLOWED = /(^|\.)(push\.apple\.com|fcm\.googleapis\.com|push\.services\.mozilla\.com|notify\.windows\.com)$/;
const ecdh = crypto.createECDH("prime256v1");
for (let i = 0; ; i++) { // practically always works the first time
  try { ecdh.setPrivateKey(crypto.createHmac("sha256", String(process.env.SECRET)).update(`chat app notifications ${i}`).digest()); break; } catch (e) { if (i > 5) throw e; }
}
const publicKey = ecdh.getPublicKey().toString("base64url");
const keys = { subject: process.env.SITE || "https://glite.lovable.app", publicKey, privateKey: ecdh.getPrivateKey().toString("base64url").padStart(43, "A") };
const devices = new Map();
const saved = require("./saved");
const keep = () => saved.putDevices([...devices.values()]);

function add(sub) {
  let host;
  try { const url = new URL(sub.endpoint); if (url.protocol === "https:") host = url.hostname; } catch {}
  if (!host || !ALLOWED.test(host) || !sub.keys || typeof sub.keys.p256dh !== "string" || typeof sub.keys.auth !== "string") return false;
  const had = devices.has(sub.endpoint);
  devices.delete(sub.endpoint);
  devices.set(sub.endpoint, { endpoint: sub.endpoint, keys: { p256dh: sub.keys.p256dh, auth: sub.keys.auth } });
  if (devices.size > 6) devices.delete(devices.keys().next().value);
  if (!had) keep();
  return true;
}
const remove = (endpoint) => { if (devices.delete(endpoint)) keep(); };
async function send(message, only) {
  let sent = 0;
  for (const device of [...devices.values()]) {
    if (only && device.endpoint !== only) continue;
    try { await webpush.sendNotification(device, JSON.stringify(message), { vapidDetails: keys, TTL: 3600, urgency: "high", timeout: 15000 }); sent++; }
    catch (e) {
      if (e.statusCode === 404 || e.statusCode === 410) remove(device.endpoint); // the app was deleted there
      else console.error("Notification:", e.statusCode || e.message, String(e.body || "").slice(0, 200));
    }
  }
  return sent;
}
module.exports = { publicKey, add, remove, send, restore: (list) => list.forEach((d) => devices.has(d.endpoint) || devices.set(d.endpoint, d)), count: () => devices.size };
