-- Cameras inside ViewportFrames are not copied from StarterGui into PlayerGui: rebuild them from the CamCF / CamFov attributes.
local function fix(v)
	if not v:IsA("ViewportFrame") then return nil end
	if v.CurrentCamera then return v.CurrentCamera end
	local cf = v:GetAttribute("CamCF")
	if not cf then return nil end
	local c = v:FindFirstChildOfClass("Camera") or Instance.new("Camera")
	c.CFrame = cf; c.FieldOfView = v:GetAttribute("CamFov") or 34; c.Parent = v
	v.CurrentCamera = c
	return c
end
return fix
