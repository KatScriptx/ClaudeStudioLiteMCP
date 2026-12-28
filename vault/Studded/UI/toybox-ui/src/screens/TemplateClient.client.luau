-- Folk Toybox: blank screen client. Put inside StarterGui.Template. Opens on gui attribute Open (or the HUD square OpenTemplate).
local S = require(game:GetService("ReplicatedStorage"):WaitForChild("ScreenMotion"))
local gui = script.Parent
local P = gui:WaitForChild("Window"):WaitForChild("Pop")
S.window(gui, Vector2.new(820, 580), function() -- design size + margin; runs on every open
	S.cascade({P.Card, P.Action}, 0.05)
end)
S.press(P.Action, function()
	-- ponytail: client-only mock; ask the server (RemoteFunction) before granting anything real
	S.burst(P, P.Action.Position); S.sweep(P.Action)
end, 1.06)
local hudBtn = S.hudBtn(gui.Parent, "HUD", "OpenTemplate") -- your rail ScreenGui + square names
if hudBtn then S.hud(hudBtn, gui) end
