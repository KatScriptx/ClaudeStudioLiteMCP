local RS = game:GetService("RunService")
local S = require(game:GetService("ReplicatedStorage"):WaitForChild("ScreenMotion"))
local gui = script.Parent
local P = gui:WaitForChild("Window").Pop
-- ponytail: play time counts from this client's join and claims are local only; move both to the server (save + grant) before shipping
local joined = os.clock()
local claimed = {}
local C = {
	wait = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromHex("5A6680")), ColorSequenceKeypoint.new(0.5, Color3.fromHex("434E66")), ColorSequenceKeypoint.new(1, Color3.fromHex("323B50"))}),
	ready = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromHex("C9FF92")), ColorSequenceKeypoint.new(0.5, Color3.fromHex("66E63C")), ColorSequenceKeypoint.new(1, Color3.fromHex("2FB21F"))}),
	done = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromHex("FFF08A")), ColorSequenceKeypoint.new(0.5, Color3.fromHex("FFC93A")), ColorSequenceKeypoint.new(1, Color3.fromHex("F59A12"))}),
}
local gifts = {}
for _, c in P:GetChildren() do if c.Name:match("^Gift%d+$") then table.insert(gifts, c) end end
table.sort(gifts, function(a, b) return a:GetAttribute("Seconds") < b:GetAttribute("Seconds") end)
local function state(g)
	if claimed[g] then return "done" end
	return os.clock() - joined >= g:GetAttribute("Seconds") and "ready" or "wait"
end
local shown = {}
local function paint()
	local ready = 0
	for _, g in gifts do
		local st = state(g)
		local b = g.Claim
		if st == "ready" then ready += 1 end
		if st == "wait" then
			local left = math.max(0, math.ceil(g:GetAttribute("Seconds") - (os.clock() - joined)))
			b.Label.Text = string.format("%02d:%02d", left // 60, left % 60)
		else b.Label.Text = st == "ready" and "Claim!" or "Claimed" end
		if shown[g] ~= st then
			shown[g] = st
			b:FindFirstChildOfClass("UIGradient").Color = C[st]
			if st == "ready" and not S.reduced() then local s = S.scaler(g); s.Scale = 1.12; S.tw(s, 0.4, {Scale = 1}, Enum.EasingStyle.Back) end
		end
	end
	gui:SetAttribute("Ready", ready)
end
for _, g in gifts do
	S.press(g.Claim, function()
		if state(g) ~= "ready" then return end
		claimed[g] = true
		S.sweep(g.Claim)
		S.burst(P, g.Position, 18)
		paint()
	end, 1.06)
end
local api = S.window(gui, Vector2.new(980, 690), function() paint(); S.cascade(gifts, 0.05) end)
local hudBtn = S.hudBtn(gui.Parent, "HUD", "OpenRewards") -- your rail ScreenGui + square names
if hudBtn then S.hud(hudBtn, gui) end
local acc, nextSweep = 0, 2
RS.RenderStepped:Connect(function(dt)
	acc += dt
	if acc >= 0.25 then acc = 0; paint() end
	if not api.open or S.reduced() then return end
	local t = os.clock()
	P.TitleIcon.Rotation = -6 + math.sin(t * 2.4) * 7
	P.Clock.Rotation = 8 + math.sin(t * 6) * 6
	for k, g in gifts do
		
		g.Icon.Rotation = -6 + math.sin(t * 2 + k) * 6
	end
	nextSweep -= dt
	if nextSweep <= 0 then
		nextSweep = 2.6
		for _, g in gifts do if state(g) == "ready" then S.sweep(g.Claim) end end
	end
end)
