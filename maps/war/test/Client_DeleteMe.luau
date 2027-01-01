local pl = game:GetService("Players").LocalPlayer
local g = Instance.new("ScreenGui") g.DisplayOrder = 900 g.ResetOnSpawn = false g.Parent = pl:WaitForChild("PlayerGui")
local l = Instance.new("TextLabel") l.Size = UDim2.fromOffset(330, 200) l.TextWrapped = true l.Position = UDim2.fromOffset(0, 230) l.TextSize = 11 l.Font = Enum.Font.Code l.BackgroundTransparency = 0.4 l.BackgroundColor3 = Color3.new() l.TextColor3 = Color3.new(1, 1, 1) l.TextXAlignment = Enum.TextXAlignment.Left l.TextYAlignment = Enum.TextYAlignment.Top l.Parent = g
local n, fps, err = 0, 0, ""
game:GetService("RunService").RenderStepped:Connect(function() n += 1 end)
game:GetService("LogService").MessageOut:Connect(function(t, k) if k == Enum.MessageType.MessageError and not t:find("DnsResolve") and not t:find("HttpError") then err = t:sub(1, 120) end end)
task.spawn(function() while true do n = 0 task.wait(1) fps = n end end)
local log = ""
task.spawn(function() -- shoots with the real rifle at whoever can be seen
	local War = game:GetService("ReplicatedStorage"):WaitForChild("War")
	War.Hit.OnClientEvent:Connect(function(k, down, d) log = log .. k .. (down and " KILL" or "") .. " " .. d .. "; " end)
	task.wait(14)
	local MID = Vector3.new(-500, 0, 1150)
	for _, at in {{60, -10}, {112, -4}, {20, 4}, {-10, -6}, {24, -30}, {-30, 8}, {60, -8}, {-70, -10}, {150, -9}, {6, 30}, {84, -12}} do
		local root = pl.Character.HumanoidRootPart
		local ray = RaycastParams.new() ray.FilterDescendantsInstances = {pl.Character, workspace.Trench.Pass}
		local hit = workspace:Raycast(MID + Vector3.new(at[1], 17, at[2]), Vector3.new(0, -20, 0), ray)
		if hit then root.CFrame = CFrame.new(hit.Position + Vector3.new(0, 3, 0)) end
		local till = os.clock() + 9
		while os.clock() < till do
			task.wait(1.15)
			local from = root.Position + Vector3.new(0, 1.5, 0)
			for _, m in workspace:WaitForChild("Enemies"):GetChildren() do
				local head = m:FindFirstChild("HeadHit")
				if head and not m:GetAttribute("Dead") and head.Position.Z > 700 then
					local r = workspace:Raycast(from, (head.Position - from).Unit * 300, ray)
					if r and r.Instance:IsDescendantOf(m) then War.Shoot:FireServer(from, head.Position - from) War.Act:FireServer("reload") break end
				end
			end
		end
	end
	log = log .. "END"
end)
while true do task.wait(0.3) l.Text = fps .. " fps " .. err .. "\n" .. log:sub(-150) .. "\n" .. tostring(workspace:GetAttribute("TestText")) end
