-- Folk Toybox: HUD rail runtime. Put inside StarterGui.HUD. Hover/press springs, scales the rail with the screen,
-- hides it while a 3D window is open (ScreenMotion sets PlayerGui attribute MenuOpen).
local S = require(game:GetService("ReplicatedStorage"):WaitForChild("ScreenMotion"))
local gui = script.Parent
local pg = gui.Parent
local cam = workspace.CurrentCamera
local squares = {}
local rail = gui:WaitForChild("Rail")
for _, b in rail:GetChildren() do if b:IsA("GuiButton") and b.Name:match("^Open") then table.insert(squares, b) end end
local function fit()
	local k = math.clamp(cam.ViewportSize.Y / 1080, 0.55, 1) -- phones: keep taps >= 44 px (104 x 0.55 = 57)
	rail.Fit.Scale = k
end
cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit); fit()
for _, b in squares do S.press(b, nil, 1.08) end -- screen clients connect Activated themselves
local function vis() local on = not pg:GetAttribute("MenuOpen"); rail.Visible = on end
pg:GetAttributeChangedSignal("MenuOpen"):Connect(vis); vis()
S.flat3d(gui) -- same Lighting colour grade as the 3D windows
