// Codex in the chat app. It runs in the user's Codespace, with their own ChatGPT login: bridge.mjs there asks for work
// here and sends back what Codex says. Its tool calls come through /mcp like everyone else's.
// Render setting: WAKE_TOKEN, a GitHub token that may only start the "Wake Paseo" workflow (Actions: read and write).
const REPO = process.env.WAKE_REPO || "KatScriptx/claude-ipad";
const TOKEN = (process.env.WAKE_TOKEN || "").trim();
// Shown until the bridge has sent the real list
const FALLBACK = [["gpt-6.3-astra", "GPT-6.3-Astra"], ["gpt-6.2-sol", "GPT-6.2-Sol"], ["gpt-6.2-astra", "GPT-6.2-Astra"], ["gpt-6.1-terra", "GPT-6.1 Terra"], ["gpt-6.1-sol", "GPT-6.1-Sol"], ["gpt-6-astra", "GPT-6-Astra"]]
  .map(([id, name]) => ({ id, name, efforts: ["low", "medium", "high", "xhigh"], effort: "low" }));

let models = FALLBACK;
let seen = 0; // when the bridge last asked for work
let woken = 0; // when we last asked GitHub to wake it
let draws = true; // false: the helper in the Codespace is from before Imagety
let running = null; // { job, cancel }
let nextId = Date.now(); // never a number from before a restart
const jobs = [];
const waiters = new Set();
const poke = () => { for (const go of [...waiters]) go(); };
const ready = () => Date.now() - seen < 45000;
const state = () => (ready() ? "ready" : Date.now() - woken < 240000 ? "waking" : "asleep");

module.exports = (app, SECRET, chatApp, fresh) => {
  let shown = "asleep";
  const tell = () => { if (state() !== shown) { shown = state(); chatApp.emit("codex", { state: shown, chat: "other" }); } };
  const end = (job, text) => {
    if (text) chatApp.emit("ai", { text, who: "Codex", chat: job.chat });
    chatApp.emit("done", { chat: job.chat, who: "Codex" });
  };

  // Gives back a problem to show, or nothing
  async function wake() {
    if (Date.now() - woken < 90000) return;
    if (!TOKEN) return ready() ? undefined : "Codex is asleep. Set WAKE_TOKEN in Render so I can wake it up, or open your Codespace.";
    const before = woken;
    woken = Date.now();
    tell();
    try {
      const res = await fetch(`https://api.github.com/repos/${REPO}/actions/workflows/wake.yml/dispatches`, {
        method: "POST",
        headers: { Authorization: `Bearer ${TOKEN}`, Accept: "application/vnd.github+json", "User-Agent": "claude-lite", "Content-Type": "application/json" },
        body: JSON.stringify({ ref: "main" }), signal: AbortSignal.timeout(15000),
      });
      if (res.ok) return;
      throw new Error({ 401: "WAKE_TOKEN is wrong or expired", 403: "WAKE_TOKEN needs Actions: read and write", 404: "WAKE_TOKEN can't see your claude-ipad repo" }[res.status] || `GitHub returned ${res.status}`);
    } catch (e) {
      woken = before;
      tell();
      return `Couldn't wake up Codex: ${e.message}.`;
    }
  }

  async function message({ text, chat, key, model, effort, history, team, pics, draw }) {
    fresh();
    if (!team) chatApp.asked(text, chat, key, undefined, pics); // team mode already showed the message
    const pick = models.find((m) => m.id === model) || models[0];
    const job = {
      id: nextId++, chat, text, at: Date.now(), model: pick.id, effort: pick.efforts.includes(effort) ? effort : pick.effort,
      history: (Array.isArray(history) ? history : []).slice(-8).filter((m) => m && typeof m.content === "string").map((m) => ({ role: m.role === "user" ? "user" : "assistant", content: m.content.slice(0, 1500) })),
      ...(draw && { draw: true, pictures: draw }),
    };
    jobs.push(job);
    if (!ready()) chatApp.emit("status", { text: "Waking up Codex...", chat });
    poke();
    // Asking again now and then also keeps a Codespace that is in use from falling asleep
    if (!ready() || Date.now() - woken > 1200000) {
      const problem = await wake();
      if (problem && !ready()) { const i = jobs.indexOf(job); if (i >= 0) { jobs.splice(i, 1); end(job, problem); } }
    }
  }
  function stop(chat, quiet) {
    for (const job of jobs.filter((j) => j.chat === chat)) jobs.splice(jobs.indexOf(job), 1);
    if (running && running.job.chat === chat) { running.cancel = true; poke(); }
    if (!quiet) chatApp.emit("done", { chat });
  }

  setInterval(() => {
    tell();
    if (running && Date.now() - seen > 90000) { end(running.job, "I lost the connection to your Codespace. It may have fallen asleep. Send your message again."); running = null; }
    while (jobs[0] && !ready() && Date.now() - jobs[0].at > 300000) end(jobs.shift(), "Codex didn't wake up. Open your Codespace once, then try again.");
  }, 5000).unref();

  // The bridge asks here all the time. The answer waits up to 20 seconds for something to do
  app.post(`/agent/${SECRET}/next`, async (req, res) => {
    const { models: list, running: at, draws: can } = req.body || {};
    seen = Date.now();
    draws = can === true;
    if (Array.isArray(list)) {
      const good = list.filter((m) => m && /^[\w.-]{1,60}$/.test(m.id) && Array.isArray(m.efforts) && m.efforts.length)
        .map((m) => ({ id: m.id, name: String(m.name || m.id).slice(0, 40), efforts: m.efforts.map(String).slice(0, 6), effort: String(m.effort || m.efforts[0]) }));
      if (good.length) models = good;
    }
    tell();
    if (running && !at) { end(running.job, "Codex stopped before it finished. Send your message again."); running = null; } // the bridge restarted
    const work = () => (at ? (!running || running.job.id !== at ? { done: at } : running.cancel && { cancel: at }) : !running && jobs[0] && { job: jobs[0] });
    if (!work()) {
      await new Promise((resolve) => {
        const done = () => { clearTimeout(timer); waiters.delete(go); resolve(); };
        const go = () => { if (work()) done(); };
        const timer = setTimeout(done, 20000);
        waiters.add(go);
        res.on("close", done);
      });
    }
    seen = Date.now();
    if (res.destroyed) return;
    const found = work();
    if (found && found.job && found.job.draw && !draws) {
      end(jobs.shift(), "Your Codespace still has the old helper, and it can't draw yet. Stop the Codespace on github.com/codespaces, or wait until it falls asleep. Then try again, and it updates by itself.");
      return res.json({});
    }
    if (found && found.job) { running = { job: jobs.shift(), cancel: false }; chatApp.emit("status", { text: "Thinking...", chat: found.job.chat }); }
    res.json(found || {});
  });
  // A picture Codex drew
  const body = require("express").raw({ type: ["image/png", "image/jpeg", "image/webp"], limit: "12mb" });
  app.post(`/agent/${SECRET}/picture/:job`, body, (req, res) => {
    seen = Date.now();
    if (!running || running.job.id !== Number(req.params.job) || running.cancel) return res.json({ ok: false });
    if (!Buffer.isBuffer(req.body) || req.body.length < 100) return res.sendStatus(400);
    chatApp.drawn(running.job.chat, { type: req.get("content-type").split(";")[0], data: req.body });
    res.json({ ok: true });
  });
  app.post(`/agent/${SECRET}/event`, (req, res) => {
    const { job, kind, text } = req.body || {};
    seen = Date.now();
    if (running && running.job.id === job) {
      const quiet = running.cancel; // already shown as stopped
      if (kind === "say" && text && !quiet) chatApp.emit("ai", { text: String(text).slice(0, 12000), who: "Codex", chat: running.job.chat });
      if (kind === "end") { const was = running.job; running = null; if (!quiet) end(was, text && String(text).slice(0, 1000)); poke(); }
    }
    res.json({ ok: true });
  });

  return { message, stop, wake, state, models: () => models };
};
