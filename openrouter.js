// Plugin button on Opus: answered here through OpenRouter, using this server's own tools.
// Plugin button on Sonnet: left in the MCP inbox for the claude.ai chat.
const { Client } = require("@modelcontextprotocol/sdk/client/index.js");
const { InMemoryTransport } = require("@modelcontextprotocol/sdk/inMemory.js");

const KEY = process.env.OPENROUTER_API_KEY;
const OPUS = { name: "Opus", id: process.env.OPENROUTER_OPUS_MODEL || "anthropic/claude-opus-5.6" };
const BASE = process.env.OPENROUTER_BASE_URL || "https://openrouter.ai/api/v1";
// Plugin button on Gemini: Google's own API with your GEMINI_API_KEY, no OpenRouter credit
const GEMINI = { name: "Gemini", id: process.env.GEMINI_MODEL || "gemini-3.8-flash", google: true };
const GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/openai";

// Google rejects some schema fields and extra message fields
function forGoogle(value) {
  if (Array.isArray(value)) return value.map(forGoogle);
  if (!value || typeof value !== "object") return value;
  if (value.$ref) return { type: "string" };
  const skip = ["$schema", "additionalProperties", "exclusiveMinimum", "exclusiveMaximum", "default", "pattern"];
  return Object.fromEntries(Object.entries(value).filter(([k]) => !skip.includes(k)).map(([k, v]) => [k, forGoogle(v)]));
}
const plain = ({ role, content, tool_calls, tool_call_id }) =>
  ({ role, content: content || "", ...(tool_calls && { tool_calls }), ...(tool_call_id && { tool_call_id }) });

const HIDDEN = ["check_messages", "wait_for_message", "send_reply"]; // replies are sent automatically
const SCRIPT_RESULT = /^Script (ran|error|cancelled)/;
const MAX_STEPS = 12;
// Prompt caching: repeated input costs 10% of the normal price. 5 minutes by default, or set "1h".
const CACHE = { type: "ephemeral", ...(process.env.OPENROUTER_CACHE_TTL === "1h" && { ttl: "1h" }) };

const SYSTEM = `You are Claude, building a Roblox game with the user. They use RuStudio on an iPad and read your replies in a small in-game panel.
Reply in a few short sentences, plain text, no markdown. They type casually, so read for intent.
Scripts you send run right away, with no one checking them first, so change only what the user asked for and never delete their work without asking. You get "Script ran" or the error. Fix errors yourself.
Organize code like a developer: folders, RemoteEvents, ModuleScripts, server-side checks. Don't put everything in one script.
For models, call preview_blender first, look at the pictures and improve them before run_blender.
Make changes reversible and never delete the user's work without being asked. If you can't check something, say so.`;

// The plugin remembers 1500 bytes of each message, so a long reply is sent as several
function pieces(text) {
  const parts = [];
  let rest = text.trim();
  while (Buffer.byteLength(rest) > 1400) {
    let end = Math.min(rest.length, 1400);
    while (Buffer.byteLength(rest.slice(0, end)) > 1400) end -= 50;
    const head = rest.slice(0, end);
    const cut = [head.lastIndexOf("\n"), head.lastIndexOf(". ") + 1, head.lastIndexOf(" ")].find((i) => i > end / 2);
    if (cut) end = cut;
    else if (/[\uD800-\uDBFF]/.test(rest[end - 1])) end -= 1; // don't split an emoji
    parts.push(rest.slice(0, end).trim());
    rest = rest.slice(end).trim();
  }
  return rest ? [...parts, rest] : parts;
}

module.exports = (buildServer, say, keepForClaudeApp) => {
  let turns = []; // past conversation, one array of messages per turn
  const pending = [];
  let working = false;
  let stopped = false;
  let scriptWaiter = null;
  let note = "";
  const writers = new WeakMap(); // which model wrote each reply
  const chats = new Map(); // chat id -> past turns
  const STATUS = {
    read_explorer: "Reading your game", read_properties: "Checking properties", search_scripts: "Searching scripts",
    read_output: "Reading the Output", run_script: "Writing a script", save_script: "Saving a script",
    get_references: "Looking at your pictures", run_blender: "Modelling in Blender",
    preview_blender: "Looking at the model",
  };

  async function connect() {
    const server = buildServer();
    const client = new Client({ name: "openrouter-agent", version: "1.0.0" });
    const [a, b] = InMemoryTransport.createLinkedPair();
    await server.connect(b);
    await client.connect(a);
    const tools = (await client.listTools()).tools
      .filter((t) => !HIDDEN.includes(t.name))
      .map((t) => ({ type: "function", function: { name: t.name, description: t.description, parameters: t.inputSchema } }));
    return { client, server, tools };
  }

  async function askGemini(model, history, tools) {
    if (!process.env.GEMINI_API_KEY) throw new Error("set GEMINI_API_KEY in Render");
    const res = await fetch(`${GEMINI_URL}/chat/completions`, {
      method: "POST",
      headers: { Authorization: `Bearer ${process.env.GEMINI_API_KEY}`, "Content-Type": "application/json" },
      body: JSON.stringify({
        model,
        messages: [{ role: "system", content: SYSTEM.replace("You are Claude", "You are Gemini") }, ...history.map(plain)],
        tools: tools.filter((t) => t.function.name !== "ask_gemini")
          .map((t) => ({ type: "function", function: { ...t.function, parameters: forGoogle(t.function.parameters) } })),
      }),
      signal: AbortSignal.timeout(180000),
    });
    const data = await res.json().catch(() => ({}));
    if (!res.ok || !data.choices) {
      const error = (Array.isArray(data) ? data[0] : data)?.error;
      throw new Error(res.status === 429 ? "Gemini's free limit is used up for now" : (error && error.message) || `HTTP ${res.status}`);
    }
    return data;
  }

  async function ask(model, messages, tools) {
    const res = await fetch(`${BASE}/chat/completions`, {
      method: "POST",
      headers: { Authorization: `Bearer ${KEY}`, "Content-Type": "application/json" },
      body: JSON.stringify({ model, messages, tools, max_tokens: 12000, cache_control: CACHE }),
      signal: AbortSignal.timeout(180000),
    });
    const data = await res.json().catch(() => ({}));
    if (!res.ok || !data.choices) {
      const why = res.status === 402 ? "no OpenRouter credit left" : res.status === 401 ? "bad OpenRouter key"
        : (data.error && data.error.message) || `HTTP ${res.status}`;
      throw new Error(why);
    }
    return data;
  }

  const waitForScript = () => new Promise((resolve) => {
    const timer = setTimeout(() => done("The user hasn't tapped Run yet."), 180000);
    const done = (text) => { clearTimeout(timer); scriptWaiter = null; resolve(text); };
    scriptWaiter = done;
  });

  async function runTool(client, call, images) {
    let result;
    try {
      const args = JSON.parse(call.function.arguments || "{}");
      result = await client.callTool({ name: call.function.name, arguments: args }, undefined, { timeout: 180000 });
    } catch (e) {
      return "Tool failed: " + e.message;
    }
    const out = [];
    for (const item of result.content || []) {
      if (item.type === "text") out.push(item.text);
      if (item.type === "image") {
        images.push({ type: "image_url", image_url: { url: `data:${item.mimeType};base64,${item.data}` } });
        out.push("(image attached below)");
      }
    }
    let text = out.join("\n").slice(0, 12000) || "Done";
    if (text.startsWith("Waiting for the user to tap Run")) {
      say("Tap Run to apply the change.");
      say("[status]Waiting for you to tap Run...");
      text = await waitForScript();
    }
    return text;
  }

  async function answer({ text, model, chat, history: seed, images: sent }) {
    stopped = false;
    // Reopened chat or restarted server: rebuild memory from what the plugin saved
    if (chat) {
      turns = chats.get(chat) || [];
      if (!turns.length && Array.isArray(seed)) {
        const past = seed.slice(-8)
          .filter((m) => m && (m.role === "user" || m.role === "assistant") && typeof m.content === "string")
          .map((m) => ({ role: m.role, content: m.content.slice(0, 1500) }));
        while (past.length && past[0].role !== "user") past.shift();
        if (past.length) turns = [past];
      }
    }
    const { client, server, tools } = await connect();
    const turn = [{ role: "user", content: note + text }];
    if (sent && sent.length) turn.push({ role: "user", content: sent.map((url) => ({ type: "image_url", image_url: { url } })) });
    note = "";
    let cost = 0;
    let cached = 0;
    try {
      say("[status]Thinking...");
      for (let step = 0; step < MAX_STEPS && !stopped; step++) {
        const past = model.google
          ? turns.flat().filter((m) => m.role !== "tool" && typeof m.content === "string" && m.content).map(({ role, content }) => ({ role, content }))
          : turns.flat();
        const history = [...past, ...turn].map((m) => {
          if (!writers.has(m) || writers.get(m) === model.id) return m;
          const { reasoning, reasoning_details, ...rest } = m;
          return rest;
        });
        const data = model.google ? await askGemini(model.id, history, tools)
          : await ask(model.id, [{ role: "system", content: [{ type: "text", text: SYSTEM, cache_control: CACHE }] }, ...history], tools);
        cost += (data.usage && data.usage.cost) || 0;
        const details = (data.usage && data.usage.prompt_tokens_details) || {};
        cached += details.cached_tokens || 0;
        const message = data.choices[0].message;
        writers.set(message, model.id);
        turn.push(message);
        const calls = message.tool_calls || [];
        if (message.content) for (const part of pieces(message.content)) say(part);
        if (!calls.length) break;
        const images = [];
        for (const call of calls) {
          if (!stopped) say(`[status]${STATUS[call.function.name] || "Working"}...`);
          const content = stopped ? "Stopped by the user" : await runTool(client, call, images);
          turn.push({ role: "tool", tool_call_id: call.id, content });
        }
        if (images.length) turn.push({ role: "user", content: images });
        if (step === MAX_STEPS - 1) say("I hit my step limit. Say 'continue' if it isn't finished.");
      }
      // Gemini's tool steps don't carry over to Opus, so keep only the words
      turns = [...turns, model.google ? turn.filter((m) => m.role !== "tool" && typeof m.content === "string" && m.content).map(({ role, content }) => ({ role, content })) : turn];
      if (turns.length > 6) turns = turns.slice(-3); // trim in batches so the cache keeps matching
      if (chat) {
        chats.delete(chat);
        chats.set(chat, turns);
        if (chats.size > 20) chats.delete(chats.keys().next().value);
      }
    } finally {
      await client.close().catch(() => {});
      await server.close().catch(() => {});
    }
  }

  async function work() {
    if (working) return;
    working = true;
    while (pending.length) {
      const job = pending.shift();
      try {
        await answer(job);
      } catch (e) {
        console.error("OpenRouter:", e.message);
        keepForClaudeApp(job.text); // MCP is the backup
        say(`${job.model.google ? "Gemini" : "OpenRouter"} failed (${e.message}). Your message is saved for claude.ai.`);
      }
    }
    working = false;
    say("[done]"); // the plugin stops its animation
  }

  return {
    // true = handled here, false = leave it for the MCP inbox
    take(text, choice, chat, history, modelId, images) {
      if (!KEY && !process.env.GEMINI_API_KEY && choice !== "gemini") return false;
      if (SCRIPT_RESULT.test(text)) {
        if (scriptWaiter) scriptWaiter(text);
        else if (!working) note = `(Since your last reply: ${text.slice(0, 300)})\n`;
        return working; // no paid call just because a script finished
      }
      const command = text.trim().toLowerCase();
      // Sonnet and Opus both go to claude.ai (pick the model there). Only Gemini answers from this server
      const picked = choice === "gemini" ? { ...GEMINI, ...(/^gemini-[\w.-]{1,50}$/.test(modelId || "") && { id: modelId }) } : null;
      if (!picked && !(working && command === "stop")) return false;
      if (command === "new chat") { turns = []; note = ""; say("Started a new chat."); if (!working) say("[done]"); return true; }
      if (command === "stop") {
        stopped = true;
        pending.length = 0;
        if (scriptWaiter) scriptWaiter("Stopped by the user");
        say("Stopping.");
        if (!working) say("[done]");
        return true;
      }
      pending.push({ text, model: picked, chat, history, images });
      work();
      return true;
    },
  };
};
