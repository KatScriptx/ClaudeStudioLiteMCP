// Answers messages typed in the game with Claude through OpenRouter, using this server's own tools.
// Off unless OPENROUTER_API_KEY is set. Start a message with "mcp " to send it to claude.ai instead.
const { Client } = require("@modelcontextprotocol/sdk/client/index.js");
const { InMemoryTransport } = require("@modelcontextprotocol/sdk/inMemory.js");

const KEY = process.env.OPENROUTER_API_KEY;
// picked with the button in the plugin
const MODELS = {
  sonnet: { name: "Sonnet", id: process.env.OPENROUTER_MODEL || "~anthropic/claude-sonnet-latest" },
  opus: { name: "Opus", id: process.env.OPENROUTER_OPUS_MODEL || "anthropic/claude-opus-5.6" },
};
const BASE = process.env.OPENROUTER_BASE_URL || "https://openrouter.ai/api/v1";
const HIDDEN = ["check_messages", "wait_for_message", "send_reply"]; // replies are sent automatically
const SCRIPT_RESULT = /^Script (ran|error|cancelled)/;
const MAX_STEPS = 12;

const SYSTEM = `You are Claude, building a Roblox game with the user. They use RuStudio on an iPad and read your replies in a small in-game panel.
Reply in a few short sentences, plain text, no markdown. They type casually, so read for intent.
Scripts you send only run after the user taps Run; you then get "Script ran" or the error. Fix errors yourself.
Organize code like a developer: folders, RemoteEvents, ModuleScripts, server-side checks. Don't put everything in one script.
Make changes reversible and never delete the user's work without being asked. If you can't check something, say so.`;

module.exports = (buildServer, say, keepForClaudeApp) => {
  let turns = []; // past conversation, one array of messages per turn
  const pending = [];
  let working = false;
  let stopped = false;
  let scriptWaiter = null;
  let note = "";
  const writers = new WeakMap(); // which model wrote each reply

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

  async function ask(model, messages, tools) {
    const res = await fetch(`${BASE}/chat/completions`, {
      method: "POST",
      headers: { Authorization: `Bearer ${KEY}`, "Content-Type": "application/json" },
      body: JSON.stringify({ model, messages, tools, max_tokens: 12000 }),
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
      text = await waitForScript();
    }
    return text;
  }

  async function answer({ text, model }) {
    stopped = false;
    const { client, server, tools } = await connect();
    const turn = [{ role: "user", content: note + text }];
    note = "";
    let cost = 0;
    try {
      say(`${model.name} is thinking...`);
      for (let step = 0; step < MAX_STEPS && !stopped; step++) {
        const history = [...turns.flat(), ...turn].map((m) => {
          if (!writers.has(m) || writers.get(m) === model.id) return m;
          const { reasoning, reasoning_details, ...rest } = m;
          return rest;
        });
        const data = await ask(model.id, [{ role: "system", content: SYSTEM }, ...history], tools);
        cost += (data.usage && data.usage.cost) || 0;
        const message = data.choices[0].message;
        writers.set(message, model.id);
        turn.push(message);
        const calls = message.tool_calls || [];
        if (message.content) say(message.content.slice(0, 900));
        if (!calls.length) break;
        const images = [];
        for (const call of calls) {
          const content = stopped ? "Stopped by the user" : await runTool(client, call, images);
          turn.push({ role: "tool", tool_call_id: call.id, content });
        }
        if (images.length) turn.push({ role: "user", content: images });
        if (step === MAX_STEPS - 1) say("I hit my step limit. Say 'continue' if it isn't finished.");
      }
      turns = [...turns, turn].slice(-4); // short memory keeps the cost down
      if (cost) say(`(${model.name}, this cost $${cost.toFixed(3)})`);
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
        say(`OpenRouter failed (${e.message}). Your message is saved for claude.ai.`);
      }
    }
    working = false;
  }

  return {
    // true = handled here, false = leave it for the MCP inbox
    take(text, choice) {
      if (!KEY) return false;
      if (SCRIPT_RESULT.test(text)) {
        if (scriptWaiter) scriptWaiter(text);
        else if (!working) note = `(Since your last reply: ${text.slice(0, 300)})\n`;
        return working; // no paid call just because a script finished
      }
      const command = text.trim().toLowerCase();
      if (command.startsWith("mcp ")) return false;
      if (command === "new chat") { turns = []; note = ""; say("Started a new chat."); return true; }
      if (command === "stop") {
        stopped = true;
        pending.length = 0;
        if (scriptWaiter) scriptWaiter("Stopped by the user");
        say("Stopping.");
        return true;
      }
      pending.push({ text, model: choice === "opus" ? MODELS.opus : MODELS.sonnet });
      work();
      return true;
    },
  };
};
