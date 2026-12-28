local RS = game:GetService("RunService")
local S = require(game:GetService("ReplicatedStorage"):WaitForChild("ScreenMotion"))
local gui = script.Parent
local P = gui:WaitForChild("Window").Pop
-- ponytail: streak + claims live on this client only (reset on rejoin); move to the server (DataStore + grant) before shipping
local day, claimedToday = 1, false
local cards = {}
for k = 1, 7 do cards[k] = P["Day" .. k] end
local function untilMidnight() local t = os.time(); return 86400 - t % 86400 end
local function paint()
	P.Streak.Text = "Streak: " .. (day - 1 + (claimedToday and 1 or 0)) .. " days"
	for k, c in cards do
		local done, today = k < day or (k == day and claimedToday), k == day and not claimedToday
		c.Veil.Visible = not today
		c.Veil.Label.Text = done and "Claimed" or ""
		c.Veil.BackgroundTransparency = done and 0.4 or 0.62
		c.Claim.Visible = today
		if c:FindFirstChild("Claim_Shadow") then c.Claim_Shadow.Visible = today end
		if k < 7 then c.Amount.Visible = not today end
	end
	gui:SetAttribute("Ready", claimedToday and 0 or 1)
end
for k, c in cards do
	S.press(c.Claim, function()
		if k ~= day or claimedToday then return end
		claimedToday = true
		S.sweep(c.Claim); S.burst(P, c.Position, 20)
		local s = S.scaler(c); s.Scale = 1.15; S.tw(s, 0.45, {Scale = 1}, Enum.EasingStyle.Back)
		paint()
	end, 1.06)
end
local api = S.window(gui, Vector2.new(980, 628), function()
	paint()
	local list = {} for _, c in cards do table.insert(list, c) end
	S.cascade(list, 0.05)
end)
local hudBtn = S.hudBtn(gui.Parent, "HUD", "OpenDaily") -- your rail ScreenGui + square names
if hudBtn then S.hud(hudBtn, gui) end
paint()
local acc, nextSweep = 0, 2
RS.RenderStepped:Connect(function(dt)
	acc += dt
	if acc >= 0.5 then acc = 0; local s = untilMidnight(); P.Next.Text = string.format("Next in %02d:%02d:%02d", s // 3600, s // 60 % 60, s % 60) end
	if not api.open or S.reduced() then return end
	local t = os.clock()
	P.TitleIcon.Rotation = -6 + math.sin(t * 2.4) * 7
	for k, c in cards do
		
		c.Icon.Rotation = -6 + math.sin(t * 2 + k) * 6
	end
	local today = cards[day]
	if today and not claimedToday then
		local s = S.scaler(today); s.Scale = 1 + math.sin(t * 4) * 0.025
		nextSweep -= dt
		if nextSweep <= 0 then nextSweep = 2.4; S.sweep(today.Claim) end
	end
end)
