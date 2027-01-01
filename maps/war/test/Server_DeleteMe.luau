local Players = game:GetService("Players")
local MID = Vector3.new(-500, 0, 1150)
local errs = {}
game:GetService("LogService").MessageOut:Connect(function(t, k) if (k == Enum.MessageType.MessageError or t:find("Enemy:") or t:find("no window")) and not t:find("DnsResolve") and not t:find("HttpError") then table.insert(errs, t:sub(1, 160)) end end)
local hits, shots, start = 0, 0, os.clock()
Players.PlayerAdded:Connect(function(p) p.CharacterAdded:Connect(function(c)
	local h = c:WaitForChild("Humanoid") h.MaxHealth, h.Health = 1e6, 1e6
	local was = 1e6 h.HealthChanged:Connect(function(n) if n < was - 1 then hits += 1 end was = n end)
end) end)
local seen = {}
while true do
	task.wait(0.5)
	local l = {string.format("%ds hits %d shots %d", os.clock() - start, hits, shots)}
	local f = workspace:FindFirstChild("Enemies")
	for _, m in f and f:GetChildren() or {} do
		local r, h = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChildOfClass("Humanoid")
		local s = m:GetAttribute("LastShot")
		if s ~= seen[m] then seen[m] = s shots += 1 end
		if r and r.Position.Z > 700 then local p = r.Position - MID table.insert(l, string.format("%s %d,%d,%d %s%s %s", m.Name:sub(5), p.X, p.Y, p.Z, m:GetAttribute("Dead") and "DEAD" or m:GetAttribute("Doing") or "calm", m:GetAttribute("Aiming") and " aim" or "", s or "")) end
	end
	for i = math.max(1, #errs - 3), #errs do table.insert(l, errs[i]) end
	workspace:SetAttribute("TestText", table.concat(l, "\n"))
	if workspace:GetAttribute("KillAt") == nil then workspace:SetAttribute("KillAt", 9999) end
	if os.clock() - start > workspace:GetAttribute("KillAt") then
		for _, m in f:GetChildren() do local r = m:FindFirstChild("HumanoidRootPart") if r and r.Position.Z > 700 and not m:GetAttribute("Dead") then m:FindFirstChildOfClass("Humanoid").Health = 0 break end end
		task.wait(0.4)
	end
end
