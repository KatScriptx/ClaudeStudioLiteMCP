-- Settings: ON/OFF rows. Values = LocalPlayer attributes "Set_<Key>" (true/false); other scripts read them.
local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local S = require(game:GetService("ReplicatedStorage"):WaitForChild("ScreenMotion"))
local K = require(game:GetService("ReplicatedStorage"):WaitForChild("ScreenKit"))
local gui = script.Parent
local P = gui:WaitForChild("Window"):WaitForChild("Pop")
local lp = Players.LocalPlayer
local rows = {}
for _, r in P:GetChildren() do if r:GetAttribute("Key") then table.insert(rows, r) end end
table.sort(rows, function(a, b) return a.Position.Y.Offset < b.Position.Y.Offset end)
local function paint(r)
	local on = lp:GetAttribute("Set_" .. r:GetAttribute("Key"))
	local t = r.Toggle
	K.grad(t, on and K.C.buy or K.C.close)
	t.Label.Text = on and "ON" or "OFF"
end
for _, r in rows do
	local key = "Set_" .. r:GetAttribute("Key")
	if lp:GetAttribute(key) == nil then lp:SetAttribute(key, r:GetAttribute("Default")) end
	paint(r)
	S.press(r.Toggle, function()
		lp:SetAttribute(key, not lp:GetAttribute(key)); paint(r); S.sweep(r.Toggle)
	end, 1.08)
end
local api = S.window(gui, Vector2.new(520, 680), function() S.cascade(rows, 0.04) end)
local hudBtn = S.hudBtn(gui.Parent, "HUD", "OpenSettings") -- your rail ScreenGui + square names
if hudBtn then S.hud(hudBtn, gui) end
RS.RenderStepped:Connect(function()
	if not api.open or S.reduced() then return end
	local t = os.clock()
	P.TitleIcon.Rotation = -6 + math.sin(t * 1.6) * 7
	for k, r in rows do r.Icon.Rotation = -6 + math.sin(t * 2 + k) * 4 end
end)
