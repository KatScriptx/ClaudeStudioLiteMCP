// Deterministic translators (0 AI tokens)
const { XMLParser } = require("fast-xml-parser");
const luaparse = require("luaparse");

const q = (s) => JSON.stringify(String(s));
const lua = (v) => {
  if (v === null || v === undefined) return "nil";
  if (Array.isArray(v)) return `{${v.map(lua).join(", ")}}`;
  if (typeof v === "object") return `{${Object.entries(v).map(([k, x]) => `[${q(k)}] = ${lua(x)}`).join(", ")}}`;
  return typeof v === "string" ? q(v) : String(v);
};

// Penpot-style tokens: { colors: {name:"#hex"}, radius: {name:8} }
function tokens(data, warnings) {
  const out = ["local Theme = {colors = {}, radius = {}}"];
  for (const [n, hex] of Object.entries(data.colors || {})) {
    if (/^#?[0-9a-f]{6}$/i.test(hex)) out.push(`Theme.colors[${q(n)}] = Color3.fromHex(${q(hex)})`);
    else warnings.push(`Skipped color ${n}`);
  }
  for (const [n, r] of Object.entries(data.radius || {})) out.push(`Theme.radius[${q(n)}] = UDim.new(0, ${Number(r) || 0})`);
  const num = (x, d) => (Number.isFinite(Number(x)) ? Number(x) : d);
  const layouts = Object.entries(data.layouts || {}).map(([n, l]) =>
    `[${q(n)}] = {Enum.FillDirection.${l.direction === "horizontal" ? "Horizontal" : "Vertical"}, ${num(l.padding, 6)}}`);
  const sizes = Object.entries(data.constraints || {}).map(([n, c]) =>
    `[${q(n)}] = {Vector2.new(${num(c.minW, 0)}, ${num(c.minH, 0)}), Vector2.new(${num(c.maxW, 10000)}, ${num(c.maxH, 10000)})}`);
  out.push(`local layouts = {${layouts.join(", ")}}
local sizes = {${sizes.join(", ")}}
function Theme.layout(gui, name)
	local l = Instance.new("UIListLayout")
	l.FillDirection = layouts[name][1]
	l.Padding = UDim.new(0, layouts[name][2])
	l.Parent = gui
end
function Theme.constrain(gui, name)
	local c = Instance.new("UISizeConstraint")
	c.MinSize, c.MaxSize = sizes[name][1], sizes[name][2]
	c.Parent = gui
end`);
  out.push(`function Theme.corner(gui, name)
	local c = Instance.new("UICorner")
	c.CornerRadius = Theme.radius[name] or UDim.new(0, 8)
	c.Parent = gui
end
return Theme`);
  return out.join("\n");
}

const arr = (x) => (x === undefined ? [] : Array.isArray(x) ? x : [x]);
function value(type, p) {
  if (type === "string" || type === "ProtectedString") return q(p["#text"] ?? "");
  if (type === "bool") return String(p["#text"]);
  if (["float", "double", "int", "int64"].includes(type)) return String(Number(p["#text"]));
  if (type === "Vector3") return `Vector3.new(${p.X}, ${p.Y}, ${p.Z})`;
  if (type === "UDim2") return `UDim2.new(${p.XS}, ${p.XO}, ${p.YS}, ${p.YO})`;
  if (type === "Color3") return `Color3.new(${p.R}, ${p.G}, ${p.B})`;
  return null;
}
const ALLOWED = ["Name", "Text", "Size", "Position", "BackgroundColor3", "TextColor3", "BackgroundTransparency", "TextSize", "Anchored", "Transparency", "size"];

function rbxmx(text, warnings) {
  const xml = new XMLParser({ ignoreAttributes: false, parseTagValue: false }).parse(text);
  if (!xml.roblox) throw new Error("Not an rbxmx file");
  const out = ["local root = ... or workspace"];
  let n = 0;
  const walk = (item, parent) => {
    const cls = item["@_class"];
    if (!/^[A-Za-z0-9]+$/.test(cls) || /Script$/.test(cls)) return warnings.push(`Skipped ${cls} (review scripts by hand)`);
    const v = `o${++n}`;
    out.push(`local ${v} = Instance.new(${q(cls)})`);
    for (const [type, list] of Object.entries(item.Properties || {})) {
      for (const p of arr(list)) {
        const name = typeof p === "object" ? p["@_name"] : null;
        const val = ALLOWED.includes(name) ? value(type, p) : null;
        if (val) out.push(`${v}.${name === "size" ? "Size" : name} = ${val}`);
      }
    }
    for (const child of arr(item.Item)) walk(child, v);
    out.push(`${v}.Parent = ${parent}`);
  };
  for (const item of arr(xml.roblox.Item)) walk(item, "root");
  if (n > 180) warnings.push("Large model: may pass Luau's 200 local limit");
  return out.join("\n");
}

function csv(text) {
  const [head, ...rows] = text.trim().split(/\r?\n/).map((l) => l.split(",").map((c) => c.trim()));
  if (!head || rows.some((r) => r.length !== head.length)) throw new Error("Uneven CSV");
  return "return " + lua(rows.map((r) => Object.fromEntries(head.map((h, i) => [h, r[i]]))));
}

module.exports = function translate(filename, content) {
  const warnings = [];
  const ext = filename.toLowerCase().split(".").pop();
  const done = (method, luau_code, status = "ok") => ({ status, method, luau_code, warnings, tokens_used: 0 });
  try {
    if (ext === "lua" || ext === "luau") {
      try { luaparse.parse(content, { luaVersion: "5.2" }); }
      catch (e) { warnings.push(`Basic Lua check: ${e.message} (Luau-only syntax can trigger this)`); }
      return done("lua-check", content);
    }
    if (ext === "rbxmx") return done("rbxmx-parser", rbxmx(content, warnings));
    if (ext === "json") {
      const data = JSON.parse(content);
      if (data.colors || data.radius || data.layouts || data.constraints) return done("penpot-tokens", tokens(data, warnings));
      return done("json", "return " + lua(data));
    }
    if (ext === "csv") return done("csv", csv(content));
  } catch (e) {
    warnings.push(e.message);
    return done("none", "", "needs_ai");
  }
  warnings.push(ext === "rbxm" ? "Binary .rbxm isn't supported yet, export as .rbxmx" : "Unknown format");
  return done("none", "", "needs_ai");
};
