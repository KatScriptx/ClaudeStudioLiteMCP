local player = game:GetService("Players").LocalPlayer
local gui = Instance.new("ScreenGui") gui.ResetOnSpawn = false gui.DisplayOrder = 500 gui.Parent = player:WaitForChild("PlayerGui")
local l = Instance.new("TextLabel") l.Size = UDim2.fromOffset(170, 200) l.Position = UDim2.new(1, -170, 0, 60) l.BackgroundTransparency = 0.3 l.BackgroundColor3 = Color3.new() l.TextColor3 = Color3.new(1, 1, 1) l.TextWrapped = true l.TextSize = 10 l.Font = Enum.Font.Code l.TextXAlignment = Enum.TextXAlignment.Left l.TextYAlignment = Enum.TextYAlignment.Top l.Parent = gui
local logs = {}
local function log(t) table.insert(logs, t) l.Text = table.concat(logs, "\n") end
game:GetService("LogService").MessageOut:Connect(function(text, kind) if kind == Enum.MessageType.MessageError and not text:find("DnsResolve") and not text:find("HttpError") then log(text:sub(1, 200)) end end)
local RS = game:GetService("ReplicatedStorage")
local remote, hud = RS:WaitForChild("TrapEvent"), RS:WaitForChild("HudFunction")
local last, busy, started = nil, 0, os.clock()
local function music() local s = "" for _, o in ipairs(game.SoundService:WaitForChild("Music"):GetChildren()) do s ..= o.Name .. " " .. tostring(o.IsLoaded) .. " " .. math.floor(o.TimeLength) .. "s " .. tostring(o.IsPlaying) .. " v" .. math.floor(o.Volume * 100) / 100 .. "; " end return s end
remote.OnClientEvent:Connect(function(kind, data)
	if kind ~= "ui" then return end
	local hum = player.Character and player.Character:FindFirstChild("Humanoid")
	local t = data.tut
	local step = t and t.step or "none"
	if step ~= last then last = step log(math.floor(os.clock() - started) .. " " .. step .. " chased " .. tostring(data.chased)) if step == "run" then task.delay(2.5, function() log(music()) end) elseif step == "done" then task.delay(5, function() log(music()) hud:InvokeServer("daily") end) end end
	if not t or not hum or os.clock() - started < 10 then return end
	if step == "go" and t.at then hum:MoveTo(t.at) end
	if (step == "set" or step == "drop" and t.now or step == "calm") and os.clock() > busy then busy = os.clock() + (step == "set" and 1.5 or 0.5) if step == "set" then hum:MoveTo(player.Character.HumanoidRootPart.Position) task.wait(1) end remote:FireServer("main") end
	if step == "run" then hum:MoveTo(t.at + Vector3.new(0, 0, -10)) end
end)
task.wait(9) log(music())
