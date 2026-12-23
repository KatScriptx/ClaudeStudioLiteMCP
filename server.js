const express = require("express");
const { z } = require("zod");
const { McpServer } = require("@modelcontextprotocol/sdk/server/mcp.js");
const { StreamableHTTPServerTransport } = require("@modelcontextprotocol/sdk/server/streamableHttp.js");

const SECRET = process.env.SECRET;
if (!SECRET || SECRET.length < 16) throw new Error("Set SECRET (16+ letters and numbers)");

const queue = [];
const waiting = new Map();
let nextId = 1;
let lastSeen = 0;

// Queue a command and wait for the Roblox script to answer
function send(command, name) {
  const reply = (text) => ({ content: [{ type: "text", text }] });
  if (Date.now() - lastSeen > 10000) return reply("The loader script is not connected.");
  const id = nextId++;
  queue.push({ id, command, name });
  return new Promise((resolve) => {
    const timer = setTimeout(() => {
      waiting.delete(id);
      const i = queue.findIndex((c) => c.id === id);
      if (i >= 0) queue.splice(i, 1);
      resolve(reply("Timed out waiting for the loader."));
    }, 20000);
    waiting.set(id, (text) => {
      clearTimeout(timer);
      resolve(reply(text));
    });
  });
}

function buildServer() {
  const server = new McpServer({ name: "roblox-loader", version: "1.0.0" });
  server.tool("list_files", "List model files the loader can see", {}, () => send("list"));
  server.tool("load_model", "Load a model file (name from list_files)", { name: z.string() },
    ({ name }) => send("load", name));
  server.tool("unload_all", "Remove everything the loader loaded", {}, () => send("unload"));
  return server;
}

const app = express();
app.use(express.json());

app.post(`/mcp/${SECRET}`, async (req, res) => {
  const server = buildServer();
  const transport = new StreamableHTTPServerTransport({ sessionIdGenerator: undefined });
  res.on("close", () => { transport.close(); server.close(); });
  await server.connect(transport);
  await transport.handleRequest(req, res, req.body);
});
app.get(`/mcp/${SECRET}`, (req, res) => res.sendStatus(405));

app.get(`/poll/${SECRET}`, (req, res) => {
  lastSeen = Date.now();
  res.json(queue.shift() || {});
});

app.post(`/result/${SECRET}`, (req, res) => {
  const { id, text } = req.body;
  const done = waiting.get(id);
  if (done) { waiting.delete(id); done(String(text)); }
  res.sendStatus(200);
});

app.get("/", (req, res) => res.send("OK"));
app.listen(process.env.PORT || 3000, () => console.log("Running"));
