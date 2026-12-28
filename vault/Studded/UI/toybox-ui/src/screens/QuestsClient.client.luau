local RS, Players = game:GetService("RunService"), game:GetService("Players")
local S = require(game:GetService("ReplicatedStorage"):WaitForChild("ScreenMotion"))
local gui = script.Parent
local P = gui:WaitForChild("Window").Pop
local player = Players.LocalPlayer
-- ponytail: progress + claims are client-side mocks (reset on rejoin; "run" = seconds spent moving); move to the server before shipping
local prog, claimed = {run = 0, buy = 0, play = 0}, {}
local joined = os.clock()
local owned0
local C = {
	go = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromHex("86DCFF")), ColorSequenceKeypoint.new(0.5, Color3.fromHex("3FA8F2")), ColorSequenceKeypoint.new(1, Color3.fromHex("2276D4"))}),
	ready = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromHex("C9FF92")), ColorSequenceKeypoint.new(0.5, Color3.fromHex("66E63C")), ColorSequenceKeypoint.new(1, Color3.fromHex("2FB21F"))}),
	done = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromHex("FFF08A")), ColorSequenceKeypoint.new(0.5, Color3.fromHex("FFC93A")), ColorSequenceKeypoint.new(1, Color3.fromHex("F59A12"))}),
}
local rows = {}
for _, r in P.List:GetChildren() do if r.Name:match("^Quest%d+$") then table.insert(rows, r) end end
table.sort(rows, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
local function fmt(v, unit) v = math.floor(v); if unit == "s" then return string.format("%d:%02d", v // 60, v % 60) end return tostring(v) end
local function stateOf(r)
	local id = r:GetAttribute("Quest")
	if claimed[id] then return "done" end
	return prog[r:GetAttribute("Kind")] >= r:GetAttribute("Goal") and "ready" or "go"
end
local shown = {}
local function paint()
	local ready = 0
	for _, r in rows do
		local goal, unit = r:GetAttribute("Goal"), r:GetAttribute("Unit")
		local v = math.min(prog[r:GetAttribute("Kind")], goal)
		r.Bar.Label.Text = fmt(v, unit) .. " / " .. fmt(goal, unit)
		local f = r.Bar.Fill
		f.AnchorPoint, f.Position = Vector2.new(0, 0.5), UDim2.fromScale(0, 0.5) -- grow from the left
		f.Visible = v > 0
		f.Size = UDim2.fromScale(math.min(v / goal, 1), 1)
		local st = stateOf(r)
		if st == "ready" then ready += 1 end
		if shown[r] ~= st then
			shown[r] = st
			r.Action.Label.Text = st == "go" and "GO" or st == "ready" and "Claim!" or "Done"
			r.Action:FindFirstChildOfClass("UIGradient").Color = C[st]
			if st == "ready" and not S.reduced() then local s = S.scaler(r); s.Scale = 1.06; S.tw(s, 0.4, {Scale = 1}, Enum.EasingStyle.Back) end
		end
	end
	gui:SetAttribute("Ready", ready)
end
for _, r in rows do
	S.press(r.Action, function()
		local id, st = r:GetAttribute("Quest"), stateOf(r)
		if st == "ready" then
			claimed[id] = true
			S.sweep(r.Action); S.burst(P.List, r.Position, 16)
			paint()
		elseif st == "go" then
			gui:SetAttribute("Open", false)
			if r:GetAttribute("Kind") == "buy" then local shop = gui.Parent:FindFirstChild("Shop"); if shop then shop:SetAttribute("Open", true) end end
		end
	end, 1.06)
end
local api = S.window(gui, Vector2.new(980, 646), function() paint(); P.List.CanvasPosition = Vector2.zero; S.cascade(rows, 0.06) end)
local hudBtn = S.hudBtn(gui.Parent, "HUD", "OpenQuests") -- your rail ScreenGui + square names
if hudBtn then S.hud(hudBtn, gui) end
local function ownedCount()
	local ok, t = pcall(game:GetService("HttpService").JSONDecode, game:GetService("HttpService"), player:GetAttribute("GymOwned") or "{}")
	local n = 0
	if ok then for _, k in t do if type(k) == "table" then for _, v in k do if v then n += 1 end end end end end
	return n
end
owned0 = ownedCount()
player:GetAttributeChangedSignal("GymOwned"):Connect(function() prog.buy = math.max(prog.buy, ownedCount() - owned0) end)
local acc, nextSweep = 0, 2
RS.RenderStepped:Connect(function(dt)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.MoveDirection.Magnitude > 0.1 then prog.run += dt end
	prog.play = os.clock() - joined
	acc += dt
	if acc >= 0.25 then
		acc = 0
		local s = 86400 - os.time() % 86400
		P.Reset.Text = string.format("Resets in %02d:%02d:%02d", s // 3600, s // 60 % 60, s % 60)
		paint()
	end
	if not api.open or S.reduced() then return end
	local t = os.clock()
	P.TitleIcon.Rotation = -6 + math.sin(t * 2.4) * 7
	P.Clock.Rotation = 8 + math.sin(t * 6) * 6
	for k, r in rows do r.Tile.Icon.Rotation = -6 + math.sin(t * 2 + k) * 6; r.RewardIcon.Rotation = 8 + math.sin(t * 3 + k) * 6 end
	nextSweep -= dt
	if nextSweep <= 0 then nextSweep = 2.4; for _, r in rows do if stateOf(r) == "ready" then S.sweep(r.Action) end end end
end)
