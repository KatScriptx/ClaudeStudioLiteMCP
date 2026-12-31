// The health check in the chat app's settings, and the tool check_health: what works, and what to do about what doesn't.
// ok: true = works, false = broken, null = only off or asleep. Nothing here uses up a limit.
const version = (process.env.RENDER_GIT_COMMIT || "").slice(0, 7);
const started = Date.now();
const ago = (ms) => (ms < 90000 ? "just now" : ms < 5400000 ? `${Math.round(ms / 60000)} minutes ago` : ms < 172800000 ? `${Math.round(ms / 3600000)} hours ago` : `${Math.round(ms / 86400000)} days ago`);

async function github(name, setting, token, path) {
  if (!token) return { ok: false, text: `${setting} is not set in Render.` };
  try {
    const res = await fetch(`https://api.github.com/repos/${path}`, { headers: { Authorization: `Bearer ${token}`, Accept: "application/vnd.github+json", "User-Agent": "claude-lite" }, signal: AbortSignal.timeout(10000) });
    if (res.status === 401) return { ok: false, text: `${setting} is wrong or ran out. Make a new token on GitHub and put it in Render.` };
    if (!res.ok) return { ok: false, text: `${setting} can't reach ${name} (GitHub said ${res.status}).` };
    const end = Date.parse(String(res.headers.get("github-authentication-token-expiration") || "").replace(" UTC", "Z").replace(" ", "T"));
    const days = Math.floor((end - Date.now()) / 86400000);
    return { ok: true, days: Number.isFinite(days) ? days : null };
  } catch { return { ok: null, text: "GitHub didn't answer. Try again in a minute." }; }
}
const lasts = (r) => (r.days === null ? "" : r.days < 14 ? ` Its token runs out in ${r.days} day${r.days === 1 ? "" : "s"}, so make a new one soon.` : ` Its token is good for ${r.days} more days.`);

module.exports = ({ playing, lastSeen, codex, saving, chats, devices }) => {
  let cache = null;
  async function check() {
    const pr = /^([\w.-]+\/[\w.-]+)#(\d+)$/.exec((process.env.INBOX_PR || "").trim());
    const key = process.env.GEMINI_API_KEY;
    const [claude, wake, gemini] = await Promise.all([
      pr ? github("the doorbell", "INBOX_TOKEN", (process.env.INBOX_TOKEN || "").trim(), pr[1]) : { ok: false, text: "INBOX_PR is not set in Render." },
      github("your claude-ipad repo", "WAKE_TOKEN", (process.env.WAKE_TOKEN || "").trim(), `${process.env.WAKE_REPO || "KatScriptx/claude-ipad"}/actions/workflows/wake.yml`),
      !key ? { ok: false, text: "GEMINI_API_KEY is not set in Render." } : fetch("https://generativelanguage.googleapis.com/v1beta/models?pageSize=1", { headers: { "x-goog-api-key": key }, signal: AbortSignal.timeout(10000) })
        .then((r) => (r.ok ? { ok: true, text: "The key works. Its free limit can still run out for the day." } : { ok: false, text: r.status === 429 ? "The free limit is used up for now." : `Google refused the key (${r.status}). Check GEMINI_API_KEY in Render.` }), () => ({ ok: null, text: "Google didn't answer. Try again in a minute." })),
    ]);
    const codexNow = codex.state();
    return [
      { name: "Server", ok: true, text: `Running, started ${ago(Date.now() - started)}${version ? `, version ${version}` : ""}.` },
      { name: "Saved chats", ok: saving.on && !saving.error, text: saving.on ? (saving.error ? `Saving had a problem: ${saving.error}` : `On, ${chats()} saved${saving.savedAt ? `, last one ${ago(Date.now() - saving.savedAt)}` : ""}.`) : `Off, chats are only on your devices. ${saving.error || ""}`.trim() },
      { name: "RuStudio", ok: playing() || null, text: playing() ? "Connected." : lastSeen() ? `Closed. Last seen ${ago(Date.now() - lastSeen())}.` : "Closed. Open RuStudio with the plugin to connect it." },
      { name: "Claude", ok: claude.ok, text: claude.ok ? `The doorbell can wake up Claude.${lasts(claude)}` : claude.text },
      { name: "Codex", ok: wake.ok === false ? false : codexNow === "ready" || null, text: wake.ok === false ? wake.text : ({ ready: "Awake and ready.", waking: "Waking up, about a minute.", asleep: "Asleep. It wakes up when you pick it." }[codexNow] + (wake.ok ? lasts(wake) : "")) },
      { name: "Gemini", ...gemini },
      { name: "Notifications", ok: devices() > 0 || null, text: devices() ? `On for ${devices()} device${devices() === 1 ? "" : "s"}.` : "Not turned on for any device yet." },
    ];
  }
  // At most one real look every 20 seconds
  return () => { if (!cache || Date.now() - cache.at > 20000) cache = { at: Date.now(), result: check() }; return cache.result; };
};
