-- phone_check: runs tools/ui_layout_check.luau over every folk-pet-sim-ui screen at phone and desktop sizes, in EDIT mode.
-- Setup once: make ServerStorage._LayoutCheck (ModuleScript) and paste ui_layout_check.luau into its Source.
-- Then run this file with the Studio MCP execute_luau (Edit). It changes nothing it doesn't put back:
-- it applies each client's own fit formula for the size (keep FITS in step with the clients), shows one window at a
-- time, checks, then restores every Visible / UIScale it touched. Delete _LayoutCheck when done.
local SG = game:GetService("StarterGui")
local check = game:GetService("ServerStorage"):WaitForChild("_LayoutCheck").Source
local E, M, H = SG:FindFirstChild("EggShop"), SG:FindFirstChild("Menus"), SG:FindFirstChild("ClickHUD")
local SIZES = { Vector2.new(844, 390), Vector2.new(667, 375), Vector2.new(1280, 720), Vector2.new(1920, 1080) }
local DETAIL = false -- true = list every problem, false = one summary line per screen and size

local function hudFit(vp) return math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.6, 1.2) end -- ClickHUDClient, open buttons
local FITS = { -- same formulas as the clients' refit()
	Menus = function(vp) return math.min(vp.X / 740, vp.Y / 640) * 0.94 end, -- MenusClient
	EggShop = function(vp) return math.min(vp.X / 1090, vp.Y / 650) * 0.94 end, -- EggShopClient
}

local saved, made = {}, {}
local function keep(o, p) table.insert(saved, { o, p, o[p] }) end
local function fitOf(btn) -- the clients create the buttons' Fit at runtime; make a temporary one if missing
	local f = btn:FindFirstChild("Fit")
	if not f then
		f = Instance.new("UIScale")
		f.Name = "Fit"
		f.Parent = btn
		table.insert(made, f)
	end
	return f
end
for _, g in { E, M, H } do
	for _, d in g:GetDescendants() do
		if d:IsA("UIScale") then keep(d, "Scale") end
		if d:IsA("GuiObject") and d.Parent == g then keep(d, "Visible") end
	end
end
local function isWin(c) return c.Name == "Window" or c.Name:sub(1, 7) == "Window_" end

local out = {}
local ok, err = pcall(function()
	for _, vp in SIZES do
		H.Root.Fit.Scale = hudFit(vp)
		for _, c in M:GetChildren() do
			if c.Name:sub(1, 7) == "Window_" then c.Fit.Scale = FITS.Menus(vp) end
			if c.Name:sub(1, 5) == "Open_" then fitOf(c).Scale = hudFit(vp) end
		end
		E.Window.Fit.Scale = FITS.EggShop(vp)
		fitOf(E.OpenButton).Scale = hudFit(vp)
		for _, g in { E, M } do
			for _, u in g:GetDescendants() do if u:IsA("UIScale") and u.Name == "Pop" then u.Scale = 1 end end
			for _, c in g:GetChildren() do if c:IsA("GuiObject") then c.Visible = not (c.Name == "Dim" or isWin(c)) end end
		end
		local function run(g, tag)
			local r = loadstring(check)(g, vp)
			if DETAIL then table.insert(out, ("%dx%d %s %s"):format(vp.X, vp.Y, tag, r)) return end
			local kinds = {}
			for id in r:gmatch("\n(%u[%u_]+)") do kinds[id] = (kinds[id] or 0) + 1 end
			local ks = {}
			for id, c in kinds do table.insert(ks, id .. " " .. c) end
			table.insert(out, ("%dx%d %-16s %s  %s"):format(vp.X, vp.Y, tag, r:match("^%S+"), table.concat(ks, ", ")))
		end
		run(H, "ClickHUD")
		run(M, "MenusHUD")
		run(E, "ShopButton")
		local wins = { { E, E.Window } }
		for _, c in M:GetChildren() do if c.Name:sub(1, 7) == "Window_" then table.insert(wins, { M, c }) end end
		for _, w in wins do -- one window alone; in game the Dim covers the HUD behind it
			for _, c in w[1]:GetChildren() do if c:IsA("GuiObject") then c.Visible = c == w[2] end end
			run(w[1], w[2].Name)
			w[2].Visible = false
		end
	end
end)
for i = #saved, 1, -1 do local s = saved[i] s[1][s[2]] = s[3] end
for _, f in made do f:Destroy() end
if not ok then table.insert(out, "ERROR " .. tostring(err)) end
return table.concat(out, "\n")
