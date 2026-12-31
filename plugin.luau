-- The Claude Lite plugin. The small loader (plugin-loader.luau) gets it from your server, or paste all of it by hand
-- RuStudio plugin 112751206604217 support (stands in for executor functions)
if not plugin then warn("Save this Script as a Local Plugin, don't run it") return end
-- see_game: sends pictures of the 3D view (small, raw RGB) to the server
local function postPicture(url, secret, query, body)
	return game:GetService("HttpService"):RequestAsync({
		Url = url .. "/look/" .. secret .. "?" .. query, Method = "POST",
		Headers = {["Content-Type"] = "application/octet-stream"}, Body = body,
	})
end
local function capture()
	local id
	game:GetService("CaptureService"):CaptureScreenshot(function(content) id = content end)
	local start = os.clock()
	while not id do
		assert(os.clock() - start < 10, "the 3D view isn't being drawn")
		task.wait()
	end
	return id
end
-- most: the longest side it may have
local function sendCapture(url, secret, id, most, query)
	local image
	local ok, err = pcall(function()
		image = game:GetService("AssetService"):CreateEditableImageAsync(Content.fromUri(id))
		assert(image, "not enough memory")
		local size = image.Size
		local pixels = image:ReadPixelsBuffer(Vector2.zero, size)
		local shrink = math.max(size.X, size.Y) / most
		if shrink < 1 then shrink = 1 end
		local w, h = math.floor(size.X / shrink), math.floor(size.Y / shrink)
		local out = buffer.create(w * h * 3)
		local at = 0
		for y = 0, h - 1 do
			local row = math.floor((y + 0.5) * shrink) * size.X
			for x = 0, w - 1 do
				local from = (row + math.floor((x + 0.5) * shrink)) * 4
				buffer.writeu8(out, at, buffer.readu8(pixels, from))
				buffer.writeu8(out, at + 1, buffer.readu8(pixels, from + 1))
				buffer.writeu8(out, at + 2, buffer.readu8(pixels, from + 2))
				at += 3
			end
		end
		local res = postPicture(url, secret, "w=" .. w .. "&h=" .. h .. query, buffer.tostring(out))
		assert(res.StatusCode == 200, "server returned " .. tostring(res.StatusCode))
	end)
	if image then image:Destroy() end
	return ok, err
end
local function sendPicture(url, secret)
	local ok, err = pcall(function() assert(sendCapture(url, secret, capture(), 900, "")) end)
	if not ok then pcall(postPicture, url, secret, "error=" .. game:GetService("HttpService"):UrlEncode(tostring(err)), "") end
	return ok
end
-- watch_motion, only in Play: pictures in a row. With a target the camera goes there and moves along, then it goes back
local function sendMotion(url, secret, want)
	local step, cam, kind, view
	local shots = {}
	local ok, err = pcall(function()
		local target
		if want.target ~= "" then
			target = game
			for name in want.target:gsub("^game[/.]", ""):gmatch("[^/]+") do
				target = target and (target:FindFirstChild(name) or (target == game and name:lower() == "workspace" and workspace))
			end
			assert(target and target:IsA("PVInstance"), "can't find " .. want.target .. " in the running game, or it is too far away to be loaded")
			local box, size
			if target:IsA("Model") then box, size = target:GetBoundingBox() else box, size = target.CFrame, target.Size end
			local pivot = target:GetPivot()
			local look = pivot.LookVector * Vector3.new(1, 0, 1)
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			local right = look:Cross(Vector3.yAxis)
			local from = ({front = look, back = -look, corner = look + right})[want.view] or right
			local middle = box.Position - pivot.Position
			local away = (from.Unit + Vector3.new(0, 0.25, 0)).Unit * math.max(6, size.Magnitude * 0.85)
			cam = workspace.CurrentCamera
			kind, view = cam.CameraType, cam.CFrame
			cam.CameraType = Enum.CameraType.Scriptable
			step = game:GetService("RunService").RenderStepped:Connect(function()
				local at = target:GetPivot().Position + middle
				cam.CFrame = CFrame.lookAt(at + away, at)
			end)
			task.wait(0.3)
		end
		local start = os.clock()
		for i = 1, want.pictures do
			local due = start + want.seconds * (i - 1) / (want.pictures - 1)
			while os.clock() < due do task.wait() end
			local query = string.format("&t=%.3f", os.clock() - start)
			if target then
				local p = target:GetPivot().Position
				query ..= string.format("&p=%.1f,%.1f,%.1f", p.X, p.Y, p.Z)
			end
			table.insert(shots, {capture(), query})
		end
	end)
	if step then step:Disconnect() end
	if cam then cam.CameraType = kind cam.CFrame = view end
	for _, shot in ipairs(shots) do -- the slow part comes after, so it doesn't disturb the timing
		local good, problem = sendCapture(url, secret, shot[1], 480, shot[2])
		if not good then ok, err = false, problem end
		task.wait()
	end
	pcall(postPicture, url, secret, ok and "done=1" or "error=" .. game:GetService("HttpService"):UrlEncode(tostring(err)), "")
end

-- play_steps, only in Play: does what a player does (taps, keys, walking) and tells what happened. It only touches the running game
local function playSteps(url, secret, steps)
	local http, UIS = game:GetService("HttpService"), game:GetService("UserInputService")
	local player = game:GetService("Players").LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local log, stopped, looks, start = {}, false, 0, os.clock()
	local function note(text) table.insert(log, text) end
	local bar = Instance.new("ScreenGui")
	bar.Name, bar.DisplayOrder = "ClaudeTesting", 1000
	local stop = Instance.new("TextButton")
	stop.Size, stop.Position, stop.AnchorPoint = UDim2.fromOffset(190, 34), UDim2.new(0.5, 0, 1, -8), Vector2.new(0.5, 1)
	stop.BackgroundColor3, stop.TextColor3, stop.TextSize, stop.Font = Color3.fromRGB(200, 60, 60), Color3.new(1, 1, 1), 15, Enum.Font.GothamBold
	stop.Text, stop.Parent = "Claude is testing. Stop", bar
	stop.Activated:Connect(function() stopped = true stop.Text = "Stopping..." end)
	pcall(function() bar.Parent = game:GetService("CoreGui") end)

	local function shown(o)
		if o.AbsoluteSize.X < 3 or o.AbsoluteSize.Y < 3 then return false end
		local at = o
		while at and at ~= playerGui do
			if at:IsA("GuiObject") and not at.Visible then return false end
			if at:IsA("LayerCollector") and not at.Enabled then return false end
			at = at.Parent
		end
		local middle, view = o.AbsolutePosition + o.AbsoluteSize / 2, workspace.CurrentCamera.ViewportSize
		return middle.X > 0 and middle.Y > -60 and middle.X < view.X and middle.Y < view.Y
	end
	local function label(b)
		if b:IsA("TextButton") and b.Text:match("%w") then return b.Text end
		for _, d in b:GetDescendants() do if d:IsA("TextLabel") and d.Text:match("%w") then return d.Text end end
		return b.Name
	end
	local function buttons()
		local out = {}
		for _, b in playerGui:GetDescendants() do if b:IsA("GuiButton") and shown(b) then table.insert(out, b) end end
		return out
	end
	local function find(name)
		name = name:lower()
		local all = buttons()
		for _, b in all do if label(b):lower() == name or b.Name:lower() == name or b:GetFullName():lower():gsub("^.-playergui%.", "") == name then return b end end
		for _, b in all do if label(b):lower():find(name, 1, true) or b.Name:lower():find(name, 1, true) then return b end end
	end
	local function covered(b)
		local middle = b.AbsolutePosition + b.AbsoluteSize / 2
		for _, o in playerGui:GetGuiObjectsAtPosition(middle.X, middle.Y) do
			if o == b or o:IsDescendantOf(b) then return nil end
			if (o:IsA("GuiButton") or o.Active) and not b:IsDescendantOf(o) then return o:GetFullName():gsub("^.-PlayerGui%.", "") end
		end
	end
	local function money(b)
		local words = (label(b) .. " " .. b:GetFullName()):lower()
		for _, w in {"robux", "r%$", "gamepass", "game pass", "devproduct", "premium", "donat", "\u{E002}"} do if words:find(w) then return true end end
	end
	local function place(step)
		if step.target then
			local at = game
			for name in step.target:gsub("^game[/.]", ""):gmatch("[^/]+") do at = at and (at:FindFirstChild(name) or (at == game and name:lower() == "workspace" and workspace)) end
			return at and at:IsA("PVInstance") and at:GetPivot().Position
		end
		return step.x and step.z and Vector3.new(step.x, step.y or 0, step.z)
	end

	local act = {}
	function act.buttons()
		local out = {}
		for _, b in buttons() do
			local over = covered(b)
			table.insert(out, label(b):sub(1, 40):gsub("\n", " ") .. " (" .. b.Name .. ")" .. (over and ", covered by " .. over or ""))
			if #out >= 60 then break end
		end
		return "buttons on the screen: " .. table.concat(out, " | ")
	end
	function act.tap(step)
		local b = find(tostring(step.target or ""))
		if not b then return "PROBLEM: no button called " .. tostring(step.target) .. " on the screen" end
		if money(b) then return "skipped " .. label(b) .. ", it costs real Robux" end
		local over = covered(b)
		local got = false
		local listen = b.Activated:Connect(function() got = true end)
		local felt = {} -- what the game noticed of the tap
		local hear = UIS.InputBegan:Connect(function(i) if #felt < 4 then table.insert(felt, i.UserInputType.Name .. " " .. math.floor(i.Position.X) .. "," .. math.floor(i.Position.Y)) end end)
		local input = UIS:CreateVirtualInput()
		local middle = b.AbsolutePosition + b.AbsoluteSize / 2
		local inset = game:GetService("GuiService"):GetGuiInset()
		local where
		for i, spot in {middle + inset, middle} do
			where = i
			input:SendMousePosition(spot)
			task.wait(0.05)
			input:SendMouseButton(spot, Enum.UserInputType.MouseButton1, true)
			task.wait(0.08)
			input:SendMouseButton(spot, Enum.UserInputType.MouseButton1, false)
			task.wait(0.25)
			if got or over then break end
		end
		local how = ""
		if not got and not over then
			-- on a touch screen the mouse does nothing, so choose the button and press Enter, like with a keyboard or controller
			local gui = game:GetService("GuiService")
			local was, could = gui.SelectedObject, b.Selectable
			b.Selectable = true
			gui.SelectedObject = b
			task.wait(0.15)
			input:SendKey(true, Enum.KeyCode.Return)
			task.wait(0.08)
			input:SendKey(false, Enum.KeyCode.Return)
			task.wait(0.25)
			how = got and " with Enter" or " (selected " .. tostring(gui.SelectedObject) .. ", felt " .. table.concat(felt, "; ") .. ")"
			pcall(function() b.Selectable = could gui.SelectedObject = was end)
		end
		listen:Disconnect()
		hear:Disconnect()
		return (got and "tapped " or "PROBLEM: the tap didn't reach ") .. label(b) .. how .. " at " .. math.floor(middle.X) .. "," .. math.floor(middle.Y) .. (over and ", it is covered by " .. over or "")
	end
	function act.key(step)
		local key = Enum.KeyCode[tostring(step.target)]
		local input = UIS:CreateVirtualInput()
		input:SendKey(true, key)
		task.wait(math.clamp(step.seconds or 0.1, 0.05, 5))
		input:SendKey(false, key)
		return "pressed " .. key.Name
	end
	function act.type(step)
		UIS:CreateVirtualInput():SendTextInput(tostring(step.target))
		return "typed " .. tostring(step.target)
	end
	function act.wait(step)
		task.wait(math.clamp(step.seconds or 1, 0, 15))
		return "waited"
	end
	function act.walk(step)
		local goal = place(step)
		if not goal then return "PROBLEM: can't find " .. tostring(step.target) .. " to walk to" end
		local body = player.Character
		local human, root = body and body:FindFirstChildOfClass("Humanoid"), body and body:FindFirstChild("HumanoidRootPart")
		if not (human and root) then return "PROBLEM: the player has no character" end
		local flat = Vector3.new(1, 0, 1)
		local from, last, moved, begun, near = root.Position, root.Position, os.clock(), os.clock(), step.near or 5
		local limit = math.clamp(step.seconds or 25, 1, 40)
		local why
		while not stopped do
			local left = ((goal - root.Position) * flat).Magnitude
			if left <= near then break end
			if human.Health <= 0 or not root.Parent then why = "the player died" break end
			if os.clock() - begun > limit then why = "it took too long" break end
			if ((root.Position - last) * flat).Magnitude > 1.5 then last, moved = root.Position, os.clock() end
			if os.clock() - moved > 1.2 then human.Jump = true end
			if os.clock() - moved > 4 then why = "it got stuck" break end
			human:MoveTo(goal)
			task.wait(0.15)
		end
		if root.Parent then human:MoveTo(root.Position) end
		local p = root.Position
		return string.format("%s %.0f studs in %.1f s, now at %.0f,%.0f,%.0f", why and "PROBLEM: " .. why .. " after" or "walked", ((p - from) * flat).Magnitude, os.clock() - begun, p.X, p.Y, p.Z)
	end
	function act.look()
		if looks >= 6 then return "no more pictures this time" end
		looks += 1
		task.wait(0.4)
		bar.Enabled = false
		task.wait()
		local id = capture()
		bar.Enabled = true
		assert(sendCapture(url, secret, id, 720, "&t=" .. looks))
		return "picture " .. looks
	end

	for i, step in steps do
		if stopped then note("The user pressed Stop") break end
		if os.clock() - start > 100 then note("PROBLEM: out of time, the other steps weren't done") break end
		local ok, text = pcall(act[step["do"]] or function() return "unknown step" end, step)
		note(i .. ". " .. (ok and tostring(text) or "PROBLEM: " .. step["do"] .. " failed: " .. tostring(text)))
	end
	bar:Destroy()
	http:RequestAsync({Url = url .. "/played/" .. secret, Method = "POST", Headers = {["Content-Type"] = "application/json"}, Body = http:JSONEncode({log = log})})
end

if game:GetService("RunService"):IsRunning() then
	-- Play starts more copies of this plugin: they send red errors to the chat app, and one takes pictures
	local secret = tostring(plugin:GetSetting("loader_secret.txt") or ""):gsub("%s", "")
	local url = SERVER or "https://claudestudiolitemcp.onrender.com"
	local server = game:GetService("RunService"):IsServer()
	local seen, count = {}, 0
	local function tell(data)
		if secret == "" then return end
		task.spawn(pcall, function()
			local http = game:GetService("HttpService")
			http:RequestAsync({Url = url .. "/error/" .. secret, Method = "POST", Headers = {["Content-Type"] = "application/json"}, Body = http:JSONEncode(data)})
		end)
	end
	if server then tell({start = true}) end
	pcall(function()
		game:GetService("LogService").MessageOut:Connect(function(message, kind)
			if kind ~= Enum.MessageType.MessageError or seen[message] or count >= 10 then return end
			-- only errors with a line number, and not the ones from plugins
			if not message:find(":%d+: ") or message:find("^cloud_") or message:find("^user_") or message:find("^builtin_") or message:find("^sabuiltin_") then return end
			seen[message] = true
			count += 1
			tell({text = message:sub(1, 600), side = server and "server" or "player"})
		end)
	end)
	if not game:GetService("RunService"):IsClient() then
		-- the server side of Play: ends it when stop_play asks for that
		while secret ~= "" do
			pcall(function()
				local http = game:GetService("HttpService")
				local res = http:RequestAsync({Url = url .. "/play/" .. secret .. "?side=server", Method = "GET"})
				if res.StatusCode == 200 and http:JSONDecode(res.Body).stop then game:GetService("StudioTestService"):EndTest("done") end
			end)
			task.wait(3)
		end
		return
	end
	while secret ~= "" do
		pcall(function()
			local http = game:GetService("HttpService")
			local res = http:RequestAsync({Url = url .. "/play/" .. secret .. "?v=3", Method = "GET"})
			if res.StatusCode ~= 200 then return end
			local want = http:JSONDecode(res.Body)
			if want.steps then playSteps(url, secret, want.steps) elseif want.motion then sendMotion(url, secret, want.motion) elseif want.look then sendPicture(url, secret) end
		end)
		task.wait(2)
	end
	return
end
local saved = {["loader_secret.txt"] = true, ["loader_features.json"] = true, ["penpot_sample.json"] = true, ["loader_model.txt"] = true, ["loader_chats.txt"] = true, ["loader_selected.txt"] = true, ["loader_addons.txt"] = true, ["loader_autorun.txt"] = true, ["loader_cursor.txt"] = true, ["loader_wake.txt"] = true}
local files = {}
for name in pairs(saved) do files[name] = plugin:GetSetting(name) end
local function isfile(name) return files[name] ~= nil end
local function readfile(name) return files[name] end
local function writefile(name, data)
	files[name] = data
	if saved[name] then plugin:SetSetting(name, data) end
end
local function isfolder() return false end
local function listfiles()
	local names = {}
	for name in pairs(files) do table.insert(names, name) end
	return names
end

local URL = SERVER or "https://claudestudiolitemcp.onrender.com" -- no slash at the end. The small loader plugin gives its own as SERVER
local SECRET = ""
if isfile and isfile("loader_secret.txt") then
	SECRET = readfile("loader_secret.txt"):gsub("%s", "")
end

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local playerGui = game:GetService("StarterGui")
local backpack = game:GetService("StarterPack")
local function httpRequest(options) return HttpService:RequestAsync(options) end

local env = (getgenv and getgenv()) or _G
local session = {}
env.FileLoaderSession = session -- stops the old copy if you run this again
if env.FileLoaderGui then env.FileLoaderGui:Destroy() end

local loaded = {}

local gui = Instance.new("ScreenGui")
gui.Name = "FileLoader"
gui.ResetOnSpawn = false
gui.Parent = game:GetService("CoreGui")
env.FileLoaderGui = gui
plugin.Unloading:Connect(function()
	env.FileLoaderSession = nil
	gui:Destroy()
end)

local function make(class, parent, props)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if class == "TextLabel" or class == "TextButton" or class == "TextBox" then
		if o.Font ~= Enum.Font.Code then o.Font = Enum.Font.FredokaOne end
		o.TextStrokeTransparency = 0.5
	end
	o.Parent = parent
	return o
end

local function button(parent, text, size, pos, color)
	local b = make("TextButton", parent, {
		Text = text, Size = size, Position = pos or UDim2.new(),
		BackgroundColor3 = color or Color3.fromRGB(48, 48, 48), AutoButtonColor = true,
		TextColor3 = Color3.new(1, 1, 1), TextSize = 16,
		Font = Enum.Font.GothamMedium, TextTruncate = Enum.TextTruncate.AtEnd,
	})
	make("UICorner", b, {CornerRadius = UDim.new(0, 10)})
	local scale = make("UIScale", b, {})
	local function press(size)
		game:GetService("TweenService"):Create(scale, TweenInfo.new(0.1), {Scale = size}):Play()
	end
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then press(0.94) end
	end)
	b.InputEnded:Connect(function() press(1) end)
	return b
end

local UIS = game:GetService("UserInputService")

local W, H = 390, 450
local BG, PANEL, LINE = Color3.fromRGB(24, 24, 24), Color3.fromRGB(44, 44, 44), Color3.fromRGB(60, 60, 60)
local TEXT, DIM, PURPLE = Color3.fromRGB(230, 230, 230), Color3.fromRGB(140, 140, 140), Color3.fromRGB(155, 120, 245)
local Tweens = game:GetService("TweenService")

local frame = make("Frame", gui, {
	Size = UDim2.fromOffset(W, H), Position = UDim2.new(0, 90, 0.12, 0),
	BackgroundColor3 = BG, ClipsDescendants = true, Active = true,
})
make("UICorner", frame, {CornerRadius = UDim.new(0, 12)})
make("UIStroke", frame, {Color = LINE, Thickness = 1})

local function plain(o, font)
	o.Font = font or Enum.Font.Gotham
	o.TextStrokeTransparency = 1
	return o
end

local function flat(parent, text, size, pos, color)
	local b = plain(button(parent, text, size, pos, color), Enum.Font.GothamMedium)
	b.TextSize = 13
	return b
end

-- Original pixel ghost mascot. It blinks, and bounces while working
local SHAPE = {"...XXXXX...", "..XXXXXXX..", ".XXXXXXXXX.", ".XXEEXEEXX.", ".XXEEXEEXX.", ".XXXXXXXXX.", ".XXXXXXXXX.", ".XXXXXXXXX.", ".X.XX.XX.X."}
local function ghost(parent, cell, position)
	local holder = make("Frame", parent, {Size = UDim2.fromOffset(cell * 11, cell * 9), Position = position, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1})
	local eyes = {}
	for y, line in ipairs(SHAPE) do
		for x = 1, #line do
			local c = line:sub(x, x)
			if c ~= "." then
				local p = make("Frame", holder, {Size = UDim2.fromOffset(cell, cell), Position = UDim2.fromOffset((x - 1) * cell, (y - 1) * cell), BorderSizePixel = 0, BackgroundColor3 = c == "E" and BG or PURPLE})
				if c == "E" then table.insert(eyes, {p, y}) end
			end
		end
	end
	task.spawn(function()
		while holder.Parent do
			task.wait(math.random(25, 50) / 10)
			for _, e in ipairs(eyes) do if e[2] == 4 then e[1].BackgroundColor3 = PURPLE end end
			task.wait(0.15)
			for _, e in ipairs(eyes) do e[1].BackgroundColor3 = BG end
		end
	end)
	return holder
end

-- Title bar
local bar = plain(make("TextLabel", frame, {
	Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Active = true,
	Text = "          CLAUDE LITE  v22", -- the version: raise it with every change TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = TEXT, TextSize = 13,
}), Enum.Font.GothamBold)
make("Frame", frame, {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromOffset(0, 40), BackgroundColor3 = LINE, BorderSizePixel = 0})
local titleGhost = ghost(bar, 2, UDim2.fromOffset(22, 20))

local minimize = flat(bar, "-", UDim2.fromOffset(28, 28), UDim2.new(1, -34, 0, 6), BG)
local newButton = flat(bar, "+", UDim2.fromOffset(28, 28), UDim2.new(1, -66, 0, 6), BG)
local historyButton = flat(bar, "Chats", UDim2.fromOffset(50, 28), UDim2.new(1, -120, 0, 6), BG)
local pluginTab = flat(bar, "Tools", UDim2.fromOffset(46, 28), UDim2.new(1, -170, 0, 6), BG)
local chatTab = flat(bar, "Chat", UDim2.fromOffset(42, 28), UDim2.new(1, -216, 0, 6), BG)

local body = make("Frame", frame, {Size = UDim2.new(1, 0, 1, -41), Position = UDim2.fromOffset(0, 41), BackgroundTransparency = 1})
local function page()
	return make("Frame", body, {Size = UDim2.new(1, -20, 1, -12), Position = UDim2.fromOffset(10, 6), BackgroundTransparency = 1})
end
local chatPage, pluginPage, filePage, featurePage, toolPage = page(), page(), page(), page(), page()
local historyPage = page()
local addonPage = page()
local promptPage, artPage = page(), page()

local function show(target)
	chatTab.TextColor3 = target == chatPage and PURPLE or DIM
	pluginTab.TextColor3 = target == pluginPage and PURPLE or DIM
	historyButton.TextColor3 = target == historyPage and PURPLE or DIM
	for _, p in ipairs({chatPage, pluginPage, filePage, featurePage, toolPage, historyPage, addonPage, promptPage, artPage}) do
		p.Visible = p == target
	end
end

local function scroller(parent, size)
	local s = make("ScrollingFrame", parent, {
		Size = size, BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	})
	make("UIListLayout", s, {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder})
	return s
end

-- Chat page: welcome screen, messages, status line, input box
local messages = scroller(chatPage, UDim2.new(1, 0, 1, -116))
local welcome = make("Frame", chatPage, {Size = UDim2.new(1, 0, 1, -116), BackgroundTransparency = 1})
ghost(welcome, 7, UDim2.new(0.5, 0, 0.4, 0))
plain(make("TextLabel", welcome, {Size = UDim2.new(1, -40, 0, 44), Position = UDim2.new(0, 20, 0.4, 46), BackgroundTransparency = 1, TextWrapped = true, TextColor3 = TEXT, TextSize = 14, Text = "What should we build first? Ask about your game or start writing scripts."}))

local statusLine = plain(make("TextLabel", chatPage, {Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 4, 1, -112), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = PURPLE, TextSize = 12, Text = ""}))

local composer = make("Frame", chatPage, {Size = UDim2.new(1, 0, 0, 90), Position = UDim2.new(0, 0, 1, -90), BackgroundColor3 = PANEL})
make("UICorner", composer, {CornerRadius = UDim.new(0, 10)})
make("UIStroke", composer, {Color = LINE, Thickness = 1})
local input = plain(make("TextBox", composer, {
	Size = UDim2.new(1, -20, 0, 48), Position = UDim2.fromOffset(10, 4), BackgroundTransparency = 1,
	TextColor3 = TEXT, PlaceholderText = "Ask Claude to build or edit...", Text = "", ClearTextOnFocus = false,
	TextWrapped = true, ClipsDescendants = true, TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
}))
local modelButton = flat(composer, "", UDim2.fromOffset(72, 26), UDim2.new(0, 8, 1, -32), LINE)
local sendButton = flat(composer, "↑", UDim2.fromOffset(30, 30), UDim2.new(1, -38, 1, -36), PURPLE)
sendButton.TextSize = 18

local promptButton = flat(composer, "Prompty", UDim2.fromOffset(66, 26), UDim2.new(0, 84, 1, -32), LINE)
local artButton = flat(composer, "Imagety", UDim2.fromOffset(66, 26), UDim2.new(0, 154, 1, -32), LINE)

-- Which model answers: tap to switch, remembered for next time
local savedModel = readfile("loader_model.txt")
local model = (savedModel == "opus" or savedModel == "gemini") and savedModel or "sonnet"
local function showModel()
	modelButton.Text = model == "opus" and "Opus" or model == "gemini" and "Gemini" or "Sonnet"
end
showModel()
modelButton.Activated:Connect(function()
	model = model == "sonnet" and "opus" or model == "opus" and "gemini" or "sonnet"
	writefile("loader_model.txt", model)
	showModel()
end)

-- Selected object: tap something in the game and your next message is about it
local selected = {}
local useSelected = true
local selectOn = readfile("loader_selected.txt") ~= "off" -- the on/off switch on the Tools page
local selectButton = flat(composer, "", UDim2.new(1, -274, 0, 26), UDim2.new(0, 226, 1, -32), PANEL)
selectButton.TextColor3 = DIM
selectButton.TextSize = 12

local function showSelected()
	local names = {}
	for _, obj in ipairs(selected) do table.insert(names, obj.Name) end
	selectButton.Visible = selectOn and #names > 0
	selectButton.Text = (useSelected and "Selected: " or "Not sending: ") .. table.concat(names, ", ")
	selectButton.TextColor3 = useSelected and PURPLE or DIM
end

local function readSelection()
	local ok, list = pcall(function() return game:GetService("Selection"):Get() end)
	if not ok then return false end
	local now = {}
	for _, obj in ipairs(list) do
		if obj ~= game and obj.Parent ~= game and #now < 3 then table.insert(now, obj) end
	end
	local changed = #now ~= #selected
	for i, obj in ipairs(now) do
		if selected[i] ~= obj then changed = true end
	end
	selected = now
	if changed then useSelected = true end
	showSelected()
	return true
end

selectButton.Activated:Connect(function()
	useSelected = not useSelected
	showSelected()
end)

showSelected()
task.spawn(function()
	while env.FileLoaderSession == session do
		if not readSelection() then
			selectButton.Visible = selectOn
			selectButton.Text = "Selecting isn't supported here"
			return
		end
		task.wait(0.5)
	end
end)

local function short(v)
	return tostring(math.floor(v * 10 + 0.5) / 10)
end
local function vec(v)
	return short(v.X) .. "," .. short(v.Y) .. "," .. short(v.Z)
end

-- What Claude needs to know about one object, so it doesn't have to search the game
local function describe(obj)
	local path, at = {}, obj
	while at and at ~= game do
		table.insert(path, 1, at.Name)
		at = at.Parent
	end
	local lines = {"Object: " .. table.concat(path, "/") .. " (" .. obj.ClassName .. ")"}
	local twins = 0
	for _, other in ipairs(obj.Parent and obj.Parent:GetChildren() or {}) do
		if other.Name == obj.Name then twins += 1 end
	end
	if twins > 1 then
		table.insert(lines, twins .. " objects share this name. Change only the selected one, found by its position.")
	end
	if obj:IsA("Model") then
		local cf, size = obj:GetBoundingBox()
		table.insert(lines, "Position " .. vec(cf.Position) .. " size " .. vec(size))
	end

	local all = obj:GetDescendants()
	table.insert(all, 1, obj)
	local parts, scripts, listed = 0, {}, {}
	for _, item in ipairs(all) do
		if item:IsA("BasePart") then
			parts += 1
			if #listed < 15 then
				local c = item.Color
				table.insert(listed, "- " .. item.Name .. " (" .. item.ClassName .. ") pos " .. vec(item.Position) .. " size " .. vec(item.Size)
					.. " rgb " .. math.floor(c.R * 255) .. "," .. math.floor(c.G * 255) .. "," .. math.floor(c.B * 255) .. " " .. item.Material.Name)
			end
		elseif item:IsA("GuiObject") and #listed < 15 then
			table.insert(listed, "- " .. item.Name .. " (" .. item.ClassName .. ") pos " .. tostring(item.Position) .. " size " .. tostring(item.Size))
		end
		if item:IsA("LuaSourceContainer") then table.insert(scripts, item) end
	end
	table.insert(lines, parts .. " parts, " .. (#all - 1) .. " things inside")
	for _, line in ipairs(listed) do table.insert(lines, line) end
	for _, item in ipairs(scripts) do
		local source = item.Source
		local name = item == obj and "(this)" or item.Name
		if #source <= 800 then
			table.insert(lines, "Script " .. name .. " (" .. item.ClassName .. "):\n" .. source)
		else
			table.insert(lines, "Script " .. name .. " (" .. item.ClassName .. "), " .. #source .. " characters, not included")
		end
	end
	return table.concat(lines, "\n")
end

-- Added to the message that gets sent, not shown in the chat. The server keeps 12000 characters
local function selectionNote(text)
	if not selectOn or not useSelected or #selected == 0 then return "" end
	local out = {"\n\n[Selected in the game. My message is about this. Edit only this; don't search or read the rest of the game unless needed.]"}
	for _, obj in ipairs(selected) do
		local ok, info = pcall(describe, obj)
		if ok then table.insert(out, info) end
	end
	local note = table.concat(out, "\n")
	local room = math.min(3900, 11900 - #text)
	if #note > room then
		if room < 300 then return "" end
		note = note:sub(1, room)
		while not utf8.len(note) do note = note:sub(1, -2) end
		note = note .. "\n[cut off]"
	end
	return note
end

-- Working state
local busy, thinkId = false, 0
local waitingFor = model
local wakeOn = readfile("loader_wake.txt") ~= "off" -- the "Wake up Claude" switch on the Tools page

-- AI cursor: a mouse pointer that goes to what the AI is working on. It only draws, so a problem here never stops the work
local cursor = {on = readfile("loader_cursor.txt") ~= "off", jobs = {}, running = false}
do
	local LOOKS = {
		claude = {"Claude", Color3.fromRGB(235, 120, 60)},
		gemini = {"Gemini", Color3.fromRGB(80, 140, 255)},
	}
	if env.FileLoaderCursor then env.FileLoaderCursor:Destroy() end
	local layer = make("ScreenGui", game:GetService("CoreGui"), {Name = "FileLoaderCursor", ResetOnSpawn = false, DisplayOrder = 50, Enabled = false})
	env.FileLoaderCursor = layer
	plugin.Unloading:Connect(function() layer:Destroy() end)

	-- Pixel arrow, W is the outline and O the color. Its tip is the top left corner
	local ARROW = {"W", "WW", "WOW", "WOOW", "WOOOW", "WOOOOW", "WOOOOOW", "WOOOOOOW", "WOOOOOOOW", "WOOOOWWWWW", "WOOWOOW", "WOW.WOOW", "WW..WOOW", ".....WW"}
	local holder = make("Frame", layer, {Size = UDim2.fromOffset(20, 28), BackgroundTransparency = 1})
	local painted = {}
	for y, line in ipairs(ARROW) do
		local x = 1
		while x <= #line do
			local c, stop = line:sub(x, x), x
			while line:sub(stop + 1, stop + 1) == c do stop += 1 end
			if c ~= "." then
				local p = make("Frame", holder, {
					Size = UDim2.fromOffset((stop - x + 1) * 2, 2), Position = UDim2.fromOffset((x - 1) * 2, (y - 1) * 2),
					BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1),
				})
				if c == "O" then table.insert(painted, p) end
			end
			x = stop + 1
		end
	end
	local ring = make("Frame", layer, {AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Visible = false})
	make("UICorner", ring, {CornerRadius = UDim.new(1, 0)})
	local ringLine = make("UIStroke", ring, {Thickness = 3})
	local tag = plain(make("TextLabel", layer, {
		AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 22), TextColor3 = Color3.new(1, 1, 1), TextSize = 12, Text = "",
	}), Enum.Font.GothamBold)
	make("UICorner", tag, {CornerRadius = UDim.new(0, 8)})
	make("UIPadding", tag, {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)})
	local card = make("Frame", layer, {Size = UDim2.fromOffset(240, 112), BackgroundColor3 = BG, Visible = false, ClipsDescendants = true})
	make("UICorner", card, {CornerRadius = UDim.new(0, 10)})
	local cardLine = make("UIStroke", card, {Thickness = 2})
	local codeText = plain(make("TextLabel", card, {
		Size = UDim2.new(1, -16, 1, -12), Position = UDim2.fromOffset(8, 6), BackgroundTransparency = 1, TextColor3 = TEXT, TextSize = 11, Text = "",
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom,
	}), Enum.Font.Code)

	-- Where something is on the screen. nil if it can't be seen, like a script
	local function spot(obj, screen)
		if not obj or not obj.Parent or obj == workspace then return nil end
		if obj:IsA("GuiObject") then
			if obj.AbsoluteSize.X < 1 then return nil end
			return obj.AbsolutePosition + obj.AbsoluteSize / 2
		end
		if not (obj:IsA("Model") or obj:IsA("BasePart")) then return nil end
		local at = workspace.CurrentCamera:WorldToScreenPoint(obj:GetPivot().Position)
		if at.Z < 0 then return Vector2.new(screen.X - at.X, screen.Y) end -- behind the camera: wait at the edge
		return Vector2.new(at.X, at.Y)
	end

	local function click(at, color)
		ringLine.Color = color
		ringLine.Transparency = 0
		ring.Position = UDim2.fromOffset(at.X, at.Y)
		ring.Size = UDim2.fromOffset(6, 6)
		ring.Visible = true
		local how = TweenInfo.new(0.4)
		Tweens:Create(ring, how, {Size = UDim2.fromOffset(46, 46)}):Play()
		Tweens:Create(ringLine, how, {Transparency = 1}):Play()
	end

	local at -- where the pointer is now
	local function loop()
		local job, began, arrived, target, lines
		local idle = os.clock()
		while cursor.on and layer.Parent and env.FileLoaderSession == session do
			local dt = task.wait()
			local screen = layer.AbsoluteSize
			local look = LOOKS[busy and waitingFor == "gemini" and "gemini" or "claude"]
			if not job and cursor.jobs[1] then
				job, began, arrived = table.remove(cursor.jobs, 1), os.clock(), false
				target = job.obj or target
				lines = job.code and job.code:split("\n")
			end
			local side = frame.AbsolutePosition + Vector2.new(frame.AbsoluteSize.X + 24, 70)
			if side.X > screen.X - 60 then side = screen / 2 end
			local goal = spot(target, screen) or side
			goal = Vector2.new(math.clamp(goal.X, 8, math.max(8, screen.X - 30)), math.clamp(goal.Y, 8, math.max(8, screen.Y - 60)))
			at = at or side
			at += (goal - at) * (1 - math.exp(-9 * dt))
			if job and not arrived and (goal - at).Magnitude < 6 then
				arrived = true
				if job.obj then click(goal, look[2]) end
			end

			for _, p in ipairs(painted) do p.BackgroundColor3 = look[2] end
			tag.BackgroundColor3, cardLine.Color = look[2], look[2]
			local doing = job and job.label or busy and statusLine.Text:gsub("%.+$", "") or ""
			tag.Text = look[1] .. (doing ~= "" and ": " .. doing or "")
			holder.Position = UDim2.fromOffset(at.X, at.Y)
			local x = math.max(4, math.min(at.X + 18, screen.X - math.max(tag.AbsoluteSize.X, lines and 240 or 0) - 6))
			local below = at.Y + 160 < screen.Y
			tag.Position = UDim2.fromOffset(x, below and at.Y + 24 or at.Y - 26)
			card.Visible = lines ~= nil
			if lines then
				card.Position = UDim2.fromOffset(x, below and at.Y + 50 or at.Y - 142)
				local shown = math.clamp(math.ceil((os.clock() - began) / 1.6 * #lines), 1, #lines)
				codeText.Text = table.concat(lines, "\n", math.max(1, shown - 7), shown)
			end

			if job and os.clock() - began > (lines and 2.2 or 1) then job, lines = nil, nil end
			if job or busy then idle = os.clock() end
			if not job and #cursor.jobs == 0 and os.clock() - idle > 4 then return end
		end
	end

	function cursor.wake()
		if not cursor.on or cursor.running then return end
		cursor.running = true
		layer.Enabled = not cursor.hidden
		task.spawn(function()
			local ok, err = pcall(loop)
			if not ok then warn("[Cursor] " .. tostring(err)) end
			cursor.running = false
			table.clear(cursor.jobs)
			layer.Enabled = false
			card.Visible = false
		end)
	end

	-- Go to something. obj and code can be left out
	function cursor.work(label, obj, code)
		if not cursor.on then return end
		if code then
			code = code:sub(1, 3000):gsub("\t", "  ")
			while not utf8.len(code) and code ~= "" do code = code:sub(1, -2) end
		end
		if #cursor.jobs >= 8 then table.remove(cursor.jobs, 1) end
		table.insert(cursor.jobs, {label = label, obj = obj, code = code})
		cursor.wake()
	end

	-- Out of the way while a picture is taken
	function cursor.hide(hidden)
		cursor.hidden = hidden
		layer.Enabled = cursor.running and not hidden
	end

	-- Things a script names, like workspace.Map.Shop, for when it changes something without adding anything
	local function named(code)
		local out = {}
		local function follow(root, path)
			local obj = root
			for part in path:gmatch("[^%.]+") do
				local child = obj:FindFirstChild(part)
				if not child then break end
				obj = child
			end
			if obj ~= root and not table.find(out, obj) and #out < 5 then table.insert(out, obj) end
		end
		for _, place in ipairs({{"[Ww]orkspace", workspace}, {"StarterGui", playerGui}}) do
			for path in code:gmatch(place[1] .. "%.([%w_%.]+)") do follow(place[2], path) end
			for path in code:gmatch(place[1] .. "\"?%)?:%w+Child%(%s*[\"']([^\"']+)") do follow(place[2], path) end
		end
		return out
	end

	-- Watch a script while it runs, then visit what it made. Returns the function to call when the script is done
	function cursor.watch(code)
		if not cursor.on then return function() end end
		local got, wires = {}, {}
		for _, place in ipairs({workspace, playerGui}) do
			table.insert(wires, place.DescendantAdded:Connect(function(obj)
				if #got < 400 and (obj:IsA("GuiObject") or obj:IsA("Model") or obj:IsA("BasePart")) then table.insert(got, obj) end
			end))
		end
		return function()
			task.delay(0.1, function() -- the last "added" signals can come a moment late
				for _, wire in ipairs(wires) do wire:Disconnect() end
				pcall(function()
					local inside, tops = {}, {}
					for _, obj in ipairs(got) do inside[obj] = true end
					for _, obj in ipairs(got) do
						if obj.Parent and not inside[obj.Parent] then table.insert(tops, obj) end
					end
					local list, verb = #tops >= 3 and tops or got, "Building "
					if #list == 0 then list, verb = named(code), "Changing " end
					local step = math.max(1, #list / 5)
					for i = 1, math.min(5, #list) do
						local obj = list[math.floor((i - 1) * step) + 1]
						if obj.Parent then cursor.work(verb .. obj.Name, obj) end
					end
				end)
			end)
		end
	end
end

local bounce = Tweens:Create(titleGhost, TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, -1, true), {Position = UDim2.fromOffset(22, 14)})
local shimmer = Tweens:Create(statusLine, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {TextTransparency = 0.6})
local function setThinking(on)
	thinkId += 1
	local id = thinkId
	busy = on
	bounce:Cancel()
	shimmer:Cancel()
	titleGhost.Position = UDim2.fromOffset(22, 20)
	statusLine.TextTransparency = 0
	statusLine.Text = on and "Thinking..." or ""
	sendButton.Text = on and "■" or "↑"
	if not on then return end
	bounce:Play()
	shimmer:Play()
	cursor.wake()
	task.delay(900, function()
		if id == thinkId then setThinking(false) end
	end)
end

-- Past conversations, saved on this device
local CHAT_FILE = "loader_chats.txt"
local HttpJson = game:GetService("HttpService")
local chats = {}
if isfile(CHAT_FILE) then
	pcall(function() chats = HttpJson:JSONDecode(readfile(CHAT_FILE)) end)
end
local function newChatData() return {id = HttpJson:GenerateGUID(false), title = "New chat", msgs = {}} end
local current = newChatData()
local function saveChats()
	pcall(function() writefile(CHAT_FILE, HttpJson:JSONEncode(chats)) end)
end

-- Cuts a text without leaving half an emoji or a broken letter, because those can't be sent or saved
local function clip(text, most)
	text = text:sub(1, most)
	for _ = 1, 200 do
		local fine, bad = utf8.len(text)
		if fine then return text end
		if bad + 3 >= #text and #text >= most then text = text:sub(1, bad - 1) else text = text:sub(1, bad - 1) .. "?" .. text:sub(bad + 1) end
	end
	return (text:gsub("[\128-\255]", "?"))
end

local count = 0
local function draw(who, text, animate)
	count += 1
	welcome.Visible = false
	local label = plain(make("TextLabel", messages, {
		Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = count,
		BackgroundTransparency = who == "You" and 0 or 1, BackgroundColor3 = PANEL,
		TextColor3 = who == "System" and DIM or TEXT, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextSize = who == "System" and 12 or 14, Text = text,
	}))
	make("UICorner", label, {CornerRadius = UDim.new(0, 8)})
	make("UIPadding", label, {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6)})
	local function toBottom()
		task.defer(function()
			messages.CanvasPosition = Vector2.new(0, messages.AbsoluteCanvasSize.Y)
		end)
	end
	toBottom()
	if animate then
		task.spawn(function()
			pcall(function()
				for i = 0, utf8.len(text) or #text, 4 do
					label.MaxVisibleGraphemes = i
					task.wait(0.02)
				end
				label.MaxVisibleGraphemes = -1
			end)
			toBottom()
		end)
	end
end

local function addMessage(who, text)
	text = tostring(text)
	draw(who, text, who == "Claude")
	if who == "System" then return end
	table.insert(current.msgs, {who = who, text = clip(text, 8000)})
	local older = current.msgs[#current.msgs - 10]
	if older then older.text = clip(older.text, 1500) end -- long ones only stay whole while they are new
	while #current.msgs > 60 do table.remove(current.msgs, 1) end
	if current.title == "New chat" and who == "You" then current.title = clip(text, 40) end
	for i, c in ipairs(chats) do
		if c == current then table.remove(chats, i) break end
	end
	table.insert(chats, 1, current)
	while #chats > 20 do table.remove(chats) end
	saveChats()
end

local function openChat(chat)
	current = chat
	for _, child in ipairs(messages:GetChildren()) do
		if child:IsA("TextLabel") then child:Destroy() end
	end
	welcome.Visible = #chat.msgs == 0
	for _, m in ipairs(chat.msgs) do draw(m.who, m.text) end
	show(chatPage)
end

local historyList = scroller(historyPage, UDim2.fromScale(1, 1))
local function showHistory()
	show(historyPage)
	for _, child in ipairs(historyList:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	for i, chat in ipairs(chats) do
		local line = make("Frame", historyList, {Size = UDim2.new(1, -8, 0, 36), BackgroundTransparency = 1, LayoutOrder = i})
		flat(line, chat.title, UDim2.new(1, -42, 1, 0), nil, PANEL).Activated:Connect(function()
			if busy then statusLine.Text = "Wait or stop first" show(chatPage) return end
			openChat(chat)
		end)
		local remove = flat(line, "x", UDim2.fromOffset(36, 36), UDim2.new(1, -36, 0, 0), PANEL)
		remove.Activated:Connect(function()
			if remove.Text == "x" then remove.Text = "Sure?" remove.TextSize = 10 return end
			table.remove(chats, table.find(chats, chat))
			if chat == current then openChat(newChatData()) end
			saveChats()
			showHistory()
		end)
	end
end
historyButton.Activated:Connect(showHistory)
newButton.Activated:Connect(function()
	if busy then statusLine.Text = "Wait or stop first" return end
	openChat(newChatData())
end)

-- Plugins page
local insert = button(pluginPage, "Insert Model", UDim2.new(1, 0, 0, 36))

local featuresButton = button(pluginPage, "Features", UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 40))
local blenderButton = button(pluginPage, "Blender", UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 80))
local penpotButton = button(pluginPage, "Penpot", UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 120))

-- File picker page
local status = make("TextLabel", filePage, {
	Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, TextColor3 = Color3.new(1, 1, 1),
	TextSize = 12, Font = Enum.Font.Gotham, TextWrapped = true, Text = "",
})
local list = scroller(filePage, UDim2.new(1, 0, 1, -70))
list.Position = UDim2.fromOffset(0, 32)
local refresh = button(filePage, "Refresh", UDim2.new(0.5, -3, 0, 34), UDim2.new(0, 0, 1, -34))
local unload = button(filePage, "Unload all", UDim2.new(0.5, -3, 0, 34), UDim2.new(0.5, 3, 1, -34), Color3.fromRGB(130, 50, 50))

chatTab.Activated:Connect(function() show(chatPage) end)
pluginTab.Activated:Connect(function() show(pluginPage) end)
minimize.Activated:Connect(function()
	body.Visible = not body.Visible
	frame.Size = UDim2.fromOffset(W, body.Visible and H or 40)
	minimize.Text = body.Visible and "-" or "+"
end)

-- Drag by the title bar
local dragInput, dragStart, startPos
bar.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
		dragInput, dragStart, startPos = i, i.Position, frame.Position
		i.Changed:Connect(function()
			if i.UserInputState == Enum.UserInputState.End then dragInput = nil end
		end)
	end
end)
local moveConnection = UIS.InputChanged:Connect(function(i)
	if not dragInput then return end
	if i == dragInput or i.UserInputType == Enum.UserInputType.MouseMovement then
		local d = i.Position - dragStart
		frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end)
gui.Destroying:Connect(function() moveConnection:Disconnect() end)

show(chatPage)

-- Put a model on top of the spawn (in front of you if the game has no SpawnLocation)
local function putInFront(obj)
	if not obj:IsA("PVInstance") then return end
	local target
	local spawnPart = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	if spawnPart then
		target = spawnPart.Position + Vector3.new(0, spawnPart.Size.Y / 2, 0)
	else
		target = (workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -20)).Position
	end
	local box, size
	if obj:IsA("Model") then
		box, size = obj:GetBoundingBox()
	elseif obj:IsA("BasePart") then
		box, size = obj.CFrame, obj.Size
	else
		return
	end
	-- line up the bottom of the model with the target
	local bottom = box.Position - Vector3.new(0, size.Y / 2, 0)
	obj:PivotTo(obj:GetPivot() + (target - bottom))
end

-- OBJ -> MeshPart
local function loadObj(path, scale)
	local ok, result = pcall(function()
		scale = tonumber(scale) or 1
		local mesh = game:GetService("AssetService"):CreateEditableMesh()
		local ids, faces = {}, 0
		for line in readfile(path):gmatch("[^\r\n]+") do
			local x, y, z = line:match("^%s*v%s+(%S+)%s+(%S+)%s+(%S+)")
			if x then
				table.insert(ids, mesh:AddVertex(Vector3.new(tonumber(x), tonumber(y), tonumber(z)) * scale))
			elseif line:match("^%s*f%s") then
				local c = {}
				for word in line:match("f%s+(.*)"):gmatch("%S+") do
					local i = tonumber(word:match("^%-?%d+"))
					table.insert(c, ids[i < 0 and #ids + i + 1 or i])
				end
				for i = 2, #c - 1 do
					mesh:AddTriangle(c[1], c[i], c[i + 1])
					faces += 1
					if faces % 2000 == 0 then task.wait() end
				end
			end
		end
		assert(faces > 0, "No faces found in OBJ")
		local part = game:GetService("AssetService"):CreateMeshPartAsync(Content.fromObject(mesh))
		part.Name = (path:match("[^/\\]+$") or path):gsub("%.%w+$", "")
		part.Anchored = true
		part.Parent = workspace
		putInFront(part)
		table.insert(loaded, part)
		return part.Name
	end)
	status.Text = ok and ("Loaded " .. result) or ("Load failed: " .. tostring(result))
	addMessage("System", status.Text)
	return status.Text
end

local function load(path, scale, near)
	if path:lower():match("%.obj$") then return loadObj(path, scale) end
	local ok, objects = pcall(function()
		local file = path
		local lower = path:lower()
		if lower:match("%.rbxlx?$") then
			-- same format as a model file, so load a copy with a model extension
			file = lower:match("x$") and "_place_temp.rbxmx" or "_place_temp.rbxm"
			writefile(file, readfile(path))
		end
		return game:GetObjects(getcustomasset(file))
	end)
	if not ok then
		status.Text = "Load failed: " .. tostring(objects)
		addMessage("System", status.Text)
		warn(status.Text)
		return status.Text
	end
	local function place(obj, parent)
		if parent then
			obj.Parent = parent
		elseif obj:IsA("ScreenGui") then
			obj.ResetOnSpawn = false
			obj.Parent = playerGui
		elseif obj:IsA("Tool") then
			obj.Parent = backpack
		else
			if obj:IsA("Model") and tonumber(scale) then pcall(obj.ScaleTo, obj, tonumber(scale)) end
			obj.Parent = workspace
			if near then putInFront(obj) end
		end
		table.insert(loaded, obj)
	end

	-- Place files (.rbxl) can return services; move their contents instead
	local targets = {
		Workspace = workspace, StarterGui = playerGui, StarterPack = backpack,
		ReplicatedStorage = game:GetService("ReplicatedStorage"), Lighting = game:GetService("Lighting"),
	}
	local skipped = 0
	for _, obj in ipairs(objects) do
		local target = targets[obj.ClassName]
		if target then
			for _, child in ipairs(obj:GetChildren()) do
				if child:IsA("Camera") or child:IsA("Terrain") then
					skipped += 1
				else
					local direct = target ~= playerGui and target ~= backpack
					local ok2 = pcall(place, child, direct and target or nil)
					if not ok2 then skipped += 1 end
				end
			end
		elseif not pcall(place, obj) then
			skipped += 1
		end
	end
	if skipped > 0 then
		addMessage("System", skipped .. " items couldn't be loaded")
	end
	status.Text = "Loaded " .. path
	return status.Text
end

-- Download a model into the workspace folder, then load it
local function fetch(url, file)
	local ok, res = pcall(httpRequest, {Url = url, Method = "GET"})
	if not ok or res.StatusCode ~= 200 then return false end
	writefile(file, res.Body)
	return true
end

local function download(url, name, scale)
	url = url:gsub("%s", "")
	local function fail(text)
		addMessage("System", text)
		return text
	end
	if not (httpRequest and writefile) then return fail("This loader can't download") end
	if not url:match("^https?://") then return fail("The link must start with http") end
	local base = url:match("^[^?#]+")
	local file = base:match("[^/]+$") or "model"
	local ext = file:lower():match("%.(%w+)$")
	if ext ~= "obj" and ext ~= "rbxm" and ext ~= "rbxmx" then
		return fail("Use a direct link to an .obj, .rbxm or .rbxmx file")
	end
	if name then file = name .. "." .. ext end
	file = file:gsub("[^%w%._%- ]", "_")
	if not fetch(url, file) then return fail("Download failed") end
	if ext == "obj" then -- grab a texture with the same name, if there is one
		local textureUrl = base:sub(1, -4) .. "png" .. url:sub(#base + 1)
		fetch(textureUrl, (file:gsub("%.%w+$", ".png")))
	end
	return load(file, scale, true)
end

local function unloadAll()
	for _, obj in ipairs(loaded) do
		obj:Destroy()
	end
	table.clear(loaded)
	status.Text = "Unloaded"
	return status.Text
end

local MODEL_TYPES = {rbxm = true, rbxmx = true, rbxl = true, rbxlx = true, obj = true}

local function scan(folder, found)
	for _, path in ipairs(listfiles(folder)) do
		if isfolder(path) then
			scan(path, found)
		elseif not path:match("_place_temp") and MODEL_TYPES[path:lower():match("%.(%w+)$") or ""] then
			table.insert(found, path)
		end
	end
	return found
end

local function getFiles()
	if not (listfiles and isfolder) then
		return nil, "This loader can't list or load files"
	end
	local ok, result = pcall(scan, "", {})
	if not ok then return nil, "Scan failed: " .. tostring(result) end
	return result
end

local function showFiles()
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	local found, err = getFiles()
	if not found then
		status.Text = err
		return
	end
	status.Text = #found == 0 and "No model files found" or "Tap a file to load it"
	for _, path in ipairs(found) do
		local name = path:match("[^/\\]+$") or path
		button(list, name, UDim2.new(1, -8, 0, 34)).Activated:Connect(function()
			load(path)
		end)
	end
end

insert.Activated:Connect(function()
	show(filePage)
	showFiles()
end)
refresh.Activated:Connect(showFiles)
unload.Activated:Connect(unloadAll)

local function post(data)
	return pcall(httpRequest, {
		Url = URL .. "/message/" .. SECRET, Method = "POST",
		Headers = {["Content-Type"] = "application/json"},
		Body = HttpService:JSONEncode(data),
	})
end

local function sendMessage(ready)
	if busy then return end
	local text = ready or input.Text
	if text:match("^%s*$") then return end
	if not httpRequest then
		addMessage("System", "No HTTP support")
		return
	end
	local history = {}
	for i = math.max(1, #current.msgs - 7), #current.msgs do
		local m = current.msgs[i]
		table.insert(history, {role = m.who == "You" and "user" or "assistant", content = m.text})
	end
	readSelection()
	local ok, res = post({text = text .. selectionNote(text), model = model, chat = current.id, history = #history > 0 and history or nil, wake = wakeOn})
	if ok and res.StatusCode == 200 then
		if not ready then input.Text = "" end
		show(chatPage)
		addMessage("You", text)
		if res.Body == "saved" then
			addMessage("System", "Saved. In the Claude app, say \"check messages\"")
			return
		end
		waitingFor = model
		setThinking(true)
	else
		addMessage("System", "Couldn't send")
	end
end
sendButton.Activated:Connect(function()
	if not busy then sendMessage() return end
	post({text = "stop", model = waitingFor})
	table.clear(cursor.jobs)
	setThinking(false)
	addMessage("System", "Stopped")
end)
input.FocusLost:Connect(function(enter)
	if enter then sendMessage() end
end)

-- Secret popup
local popup
local function askSecret(message)
	if popup then return end
	popup = make("Frame", gui, {
		Size = UDim2.fromOffset(260, 130), Position = UDim2.fromScale(0.5, 0.35),
		AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(28, 28, 36), ZIndex = 10,
	})
	make("UICorner", popup, {})
	make("TextLabel", popup, {
		Size = UDim2.new(1, -16, 0, 36), Position = UDim2.fromOffset(8, 4), BackgroundTransparency = 1,
		Text = message, TextWrapped = true, TextColor3 = Color3.new(1, 1, 1),
		TextSize = 14, Font = Enum.Font.GothamBold, ZIndex = 11,
	})
	local box = make("TextBox", popup, {
		Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, 44),
		BackgroundColor3 = Color3.fromRGB(55, 55, 70), TextColor3 = Color3.new(1, 1, 1),
		PlaceholderText = "Paste secret here", Text = "", ClearTextOnFocus = false,
		TextSize = 14, Font = Enum.Font.Gotham, ClipsDescendants = true, ZIndex = 11,
	})
	make("UICorner", box, {})
	local save = button(popup, "Save", UDim2.new(1, -16, 0, 36), UDim2.fromOffset(8, 86), Color3.fromRGB(50, 120, 70))
	save.ZIndex = 11
	save.Activated:Connect(function()
		local text = box.Text:gsub("%s", "")
		if text == "" then return end
		SECRET = text
		if writefile then
			pcall(writefile, "loader_secret.txt", text)
		end
		popup:Destroy()
		popup = nil
		addMessage("System", "Secret saved")
	end)
end

if SECRET == "" then
	askSecret("Enter your secret")
end

-- Script approval popup
local approval
local function report(text)
	pcall(httpRequest, {
		Url = URL .. "/message/" .. SECRET, Method = "POST",
		Headers = {["Content-Type"] = "application/json"},
		Body = HttpService:JSONEncode({text = text}),
	})
end

-- Runs a script as one undo step. An action (saving a script) returns its own way back, for when RuStudio can't record
local runner = {auto = readfile("loader_autorun.txt") ~= "off", undo = {}, count = 0}
function runner.execute(code, action)
	local fn, problem = action, nil
	if not fn then fn, problem = loadstring(code) end
	if not fn then return "Script error: " .. tostring(problem) end
	local history = game:GetService("ChangeHistoryService")
	runner.count += 1
	local label = "Claude script " .. os.time() .. "-" .. runner.count
	local recording
	pcall(function() recording = history:TryBeginRecording(label) end)
	local result, late
	local place, saved = code:match("^SAVE %S+ ([^\n]*)\n\n(.*)$")
	if action and place then
		cursor.work("Writing " .. (place:match("[^/]+$") or place), nil, saved)
	else
		cursor.work("Running a script", nil, code)
	end
	local seen = action and function() end or cursor.watch(code)
	task.spawn(function()
		local ok, back = pcall(fn)
		seen()
		if recording and pcall(function() history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end) then
			table.insert(runner.undo, function()
				local can, name = history:GetCanUndo()
				if not (can and name == label) then return "skip" end -- it changed nothing, or something newer is on top
				history:Undo()
			end)
		elseif ok and action and type(back) == "function" then
			table.insert(runner.undo, back)
		end
		result = ok and "Script ran" or ("Script error: " .. tostring(back))
		if late then
			addMessage("System", result)
			report(result)
		end
	end)
	local start = os.clock()
	while not result and os.clock() - start < 15 do task.wait(0.05) end
	if not result then
		late = true
		return "The script is still running. Its result will come as a message"
	end
	return result
end

local function askRun(code, action)
	if not loadstring then return "This loader can't run scripts" end
	if runner.auto then
		local result = runner.execute(code, action)
		addMessage("System", result)
		return result -- goes straight back to Claude
	end
	if approval then approval:Destroy() end
		body.Visible = true
	frame.Size = UDim2.fromOffset(W, H)
	minimize.Text = "-"
	local box = make("Frame", frame, {
		Size = UDim2.fromScale(1, 1), Active = true,
		BackgroundColor3 = Color3.fromRGB(28, 28, 36), ZIndex = 20,
	})

	approval = box
	make("UICorner", box, {})
	local view = make("ScrollingFrame", box, {
		Size = UDim2.new(1, -16, 1, -56), Position = UDim2.fromOffset(8, 8), BackgroundTransparency = 1,
		BorderSizePixel = 0, ZIndex = 21, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	})
	make("TextLabel", view, {
		Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		Text = code:sub(1, 16000), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.new(1, 1, 1), TextSize = 12, Font = Enum.Font.Code, ZIndex = 21,
	})
	local run = button(box, "Run", UDim2.new(0.5, -12, 0, 36), UDim2.new(0, 8, 1, -44), Color3.fromRGB(50, 120, 70))
	local cancel = button(box, "Cancel", UDim2.new(0.5, -12, 0, 36), UDim2.new(0.5, 4, 1, -44), Color3.fromRGB(130, 50, 50))
	run.ZIndex, cancel.ZIndex = 21, 21
	run.Activated:Connect(function()
		box:Destroy()
		approval = nil
		local result = runner.execute(code, action)
		addMessage("System", result)
		report(result)
	end)
	cancel.Activated:Connect(function()
		box:Destroy()
		approval = nil
		report("Script cancelled")
	end)
	return "Waiting for the user to tap Run"
end

-- Features (starter packs)
local featureList = scroller(featurePage, UDim2.fromScale(1, 1))
local FEATURE_FILE = "loader_features.json"
local enabled = {}
if isfile and isfile(FEATURE_FILE) then
	pcall(function() enabled = HttpService:JSONDecode(readfile(FEATURE_FILE)) end)
end

local ran = {}
local function runFeature(f)
	if ran[f.name] then return end
	local fn, err = loadstring(f.code)
	local ok = false
	if fn then ok, err = pcall(fn) end
	ran[f.name] = ok
	addMessage("System", ok and (f.name .. " on") or (f.name .. " failed: " .. tostring(err)))
end

local function loadFeatures()
	if not (httpRequest and loadstring) then
		addMessage("System", "This loader can't run features")
		return
	end
	local ok, res = pcall(httpRequest, {Url = URL .. "/features/" .. SECRET, Method = "GET"})
	if not ok or res.StatusCode ~= 200 then
		addMessage("System", "Couldn't get features")
		return
	end
	local features = HttpService:JSONDecode(res.Body)
	for _, child in ipairs(featureList:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	for _, f in ipairs(features) do
		local b = button(featureList, "", UDim2.new(1, -8, 0, 36))
		local function label()
			b.Text = f.name .. (enabled[f.name] and ": ON" or ": OFF")
		end
		label()
		b.Activated:Connect(function()
			enabled[f.name] = not enabled[f.name] or nil
			label()
			if writefile then pcall(writefile, FEATURE_FILE, HttpService:JSONEncode(enabled)) end
			if enabled[f.name] then
				runFeature(f)
			else
				addMessage("System", f.name .. " off after you rejoin")
			end
		end)
		if enabled[f.name] then runFeature(f) end
	end
end

featuresButton.Activated:Connect(function()
	show(featurePage)
	loadFeatures()
end)
if SECRET ~= "" then task.spawn(loadFeatures) end

-- Blender and Penpot
local toolList = scroller(toolPage, UDim2.fromScale(1, 1))
local rows = 0
local function clearTools()
	for _, child in ipairs(toolList:GetChildren()) do
		if not child:IsA("UIListLayout") then child:Destroy() end
	end
	rows = 0
end
local function row(text, color, onTap)
	rows += 1
	local b = button(toolList, text, UDim2.new(1, -8, 0, 36), nil, color)
	b.LayoutOrder = rows
	if onTap then b.Activated:Connect(onTap) end
	return b
end

local function jsonFiles()
	local found = {}
	local function walk(folder)
		for _, path in ipairs(listfiles(folder)) do
			if isfolder(path) then
				walk(path)
			elseif path:lower():match("%.json$") and not path:match("loader_features%.json$") then
				table.insert(found, path)
			end
		end
	end
	if listfiles and isfolder and readfile then pcall(walk, "") end
	return found
end

local function readJson(path)
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
	return ok and type(data) == "table" and data or nil
end

blenderButton.Activated:Connect(function()
	show(toolPage)
	clearTools()

	rows += 1
	local linkBox = make("TextBox", toolList, {
		Size = UDim2.new(1, -8, 0, 36), LayoutOrder = rows,
		BackgroundColor3 = Color3.fromRGB(55, 55, 70), TextColor3 = Color3.new(1, 1, 1),
		PlaceholderText = "Paste .obj/.rbxm link", Text = "", ClearTextOnFocus = false,
		TextSize = 14, Font = Enum.Font.Gotham, ClipsDescendants = true,
	})
	make("UICorner", linkBox, {})
	row("Download and insert", Color3.fromRGB(50, 120, 70), function()
		download(linkBox.Text)
	end)

	-- manifest entries: {"name": "Sword", "url": "https://.../sword.obj", "scale": 1}
	for _, path in ipairs(jsonFiles()) do
		for _, a in ipairs(readJson(path) or {}) do
			if type(a) == "table" and type(a.name) == "string" and type(a.url) == "string" then
				row(a.name, nil, function() download(a.url, a.name, a.scale) end)
			end
		end
	end

	-- files already in the workspace folder
	for _, path in ipairs(getFiles() or {}) do
		if path:lower():match("%.obj$") or path:lower():match("%.rbxmx?$") then
			row(path:match("[^/\\]+$") or path, nil, function() load(path, nil, true) end)
		end
	end
end)

local function applyTokens(path)
	local ok, res = pcall(httpRequest, {
		Url = URL .. "/convert/" .. SECRET, Method = "POST",
		Headers = {["Content-Type"] = "application/json"},
		Body = HttpService:JSONEncode({filename = path, content = readfile(path)}),
	})
	if not ok or res.StatusCode ~= 200 then
		addMessage("System", "Couldn't convert")
		return
	end
	local result = HttpService:JSONDecode(res.Body)
	local fn = result.method == "penpot-tokens" and loadstring and loadstring(result.luau_code)
	if not fn then
		addMessage("System", "Not a Penpot token file")
		return
	end
	local ran, theme = pcall(fn)
	if not ran then
		addMessage("System", "Theme error: " .. tostring(theme))
		return
	end
	env.Theme = theme
	if setclipboard then setclipboard(result.luau_code) end
	clearTools()
	row("Theme loaded" .. (setclipboard and ", code copied" or ""))
	for name, color in pairs(theme.colors) do
		local swatch = row(name, color)
		theme.corner(swatch, "button")
	end
end

penpotButton.Activated:Connect(function()
	show(toolPage)
	clearTools()
	if writefile and isfile and not isfile("penpot_sample.json") then
		pcall(writefile, "penpot_sample.json", '{"colors":{"primary":"#4f7cff","danger":"#c0392b"},"radius":{"button":10}}')
	end
	local files = jsonFiles()
	if #files == 0 or not httpRequest then row("Can't read token files") return end
	for _, path in ipairs(files) do
		row(path:match("[^/\\]+$") or path, nil, function() applyTokens(path) end)
	end
end)

local studio = {undo = runner.undo}
local SERVICES = {"Workspace", "ReplicatedFirst", "ReplicatedStorage", "ServerScriptService", "ServerStorage", "StarterGui", "StarterPlayer", "StarterPack", "Lighting"}
local LIMIT = 15000

function studio.resolve(path)
	local obj = game
	for part in path:gmatch("[^/]+") do
		local child = obj:FindFirstChild(part)
		if not child and obj == game then
			local ok, service = pcall(game.GetService, game, part)
			child = ok and service or nil
		end
		if not child then return nil end
		obj = child
	end
	return obj
end

local function fullPath(obj)
	local parts = {}
	while obj and obj ~= game do
		table.insert(parts, 1, obj.Name)
		obj = obj.Parent
	end
	return table.concat(parts, "/")
end

local function cut(text, offset)
	offset = math.max(offset or 1, 1)
	local part = text:sub(offset, offset + LIMIT - 1)
	local last = offset + #part - 1
	if last < #text then
		part = part .. "\n[CUT OFF: showed characters " .. offset .. "-" .. last .. " of " .. #text .. ". Read again with offset " .. (last + 1) .. "]"
	end
	return part
end

function studio.explore(data)
	local path, offset = data:match("^([^\n]*)\n?(.*)$")
	local obj = studio.resolve(path)
	if not obj then return "Not found: " .. path end
	if obj:IsA("LuaSourceContainer") then return cut(obj.Source, tonumber(offset)) end
	local lines, full = {}, false
	local function walk(parent, indent, depth)
		for _, child in ipairs(parent:GetChildren()) do
			if #lines >= 300 then full = true return end
			local n = #child:GetChildren()
			local note = (depth >= 3 and n > 0) and (" [" .. n .. " children not shown]") or ""
			table.insert(lines, indent .. child.Name .. " (" .. child.ClassName .. ")" .. note)
			if depth < 3 then walk(child, indent .. "  ", depth + 1) end
		end
	end
	if obj == game then
		for _, name in ipairs(SERVICES) do
			table.insert(lines, name)
			walk(game:GetService(name), "  ", 1)
		end
	else
		walk(obj, "", 1)
	end
	if full then table.insert(lines, "[CUT OFF at 300 lines. Read a folder by path to see more]") end
	return cut(table.concat(lines, "\n"), tonumber(offset))
end

function studio.props(path)
	local obj = studio.resolve(path)
	if not obj then return "Not found: " .. path end
	local lines = {fullPath(obj) .. " (" .. obj.ClassName .. ")"}
	for _, p in ipairs({
		"Position", "Size", "Orientation", "Anchored", "CanCollide", "Transparency", "Color", "Material",
		"AnchorPoint", "Visible", "Enabled", "Disabled", "ZIndex", "Text", "TextColor3", "TextSize", "Font",
		"BackgroundColor3", "BackgroundTransparency", "Image", "Value", "Texture", "SoundId", "MeshId",
	}) do
		local ok, value = pcall(function() return obj[p] end)
		if ok and value ~= nil then table.insert(lines, p .. " = " .. tostring(value)) end
	end
	for name, value in pairs(obj:GetAttributes()) do
		table.insert(lines, "Attribute " .. name .. " = " .. tostring(value))
	end
	return table.concat(lines, "\n")
end

function studio.search(query)
	local needle, found = query:lower(), {}
	for _, name in ipairs(SERVICES) do
		for _, obj in ipairs(game:GetService(name):GetDescendants()) do
			if obj:IsA("LuaSourceContainer") then
				local n = 0
				for line in (obj.Source .. "\n"):gmatch("([^\n]*)\n") do
					n += 1
					if line:lower():find(needle, 1, true) then
						table.insert(found, fullPath(obj) .. ":" .. n .. ": " .. line:sub(1, 150))
						if #found >= 100 then
							table.insert(found, "[CUT OFF at 100 matches]")
							return cut(table.concat(found, "\n"))
						end
					end
				end
			end
		end
	end
	return #found == 0 and "No matches" or cut(table.concat(found, "\n"))
end

function studio.output()
	local ok, history = pcall(function() return game:GetService("LogService"):GetLogHistory() end)
	if not ok then return "RuStudio can't read the Output: " .. tostring(history) end
	local lines = {}
	for i = math.max(1, #history - 59), #history do
		local entry = history[i]
		local kind = tostring(entry.messageType):match("Message(%w+)$") or "?"
		table.insert(lines, kind .. ": " .. tostring(entry.message):sub(1, 400))
	end
	if #lines == 0 then return "Output is empty" end
	local text = table.concat(lines, "\n")
	if #text > LIMIT then text = "[older output cut]\n" .. text:sub(-LIMIT) end
	return text
end

function studio.save(data)
	local class, path, name, code = data:match("^([^\n]*)\n([^\n]*)\n([^\n]*)\n(.*)$")
	if not class then return "Bad save request. Update server.js" end
	local parent
	if path ~= "" then
		parent = studio.resolve(path)
		if not parent or parent == game then return "Folder not found: " .. path end
	elseif class == "Script" then
		parent = game:GetService("ServerScriptService")
	elseif class == "LocalScript" then
		parent = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
	else
		parent = game:GetService("ReplicatedStorage")
	end
	local where = fullPath(parent) .. "/" .. name
	return askRun("SAVE " .. class .. " " .. where .. "\n\n" .. code, function()
		local obj = parent:FindFirstChild(name)
		if obj then
			assert(obj.ClassName == class, "Something else already has that name")
			local old = obj.Source
			obj.Source = code
			return function() obj.Source = old end
		else
			obj = Instance.new(class)
			obj.Name = name
			obj.Source = code
			obj.Parent = parent
			return function() obj:Destroy() end
		end
	end)
end

function studio.undoLast()
	while #studio.undo > 0 do
		local ok, err = pcall(table.remove(studio.undo))
		if not ok then return "Undo failed: " .. tostring(err) end
		if err ~= "skip" then return "Undone" end
	end
	return "Nothing of Claude's to undo. If you changed something after it, use RuStudio's own undo"
end

button(pluginPage, "Undo last change", UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 160)).Activated:Connect(function()
	addMessage("System", studio.undoLast())
	show(chatPage)
end)


-- On/off switch for sending the selected object
local selectSwitch = button(pluginPage, "", UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 200))
local function showSwitch()
	selectSwitch.Text = "Send selected: " .. (selectOn and "ON" or "OFF")
end
showSwitch()
selectSwitch.Activated:Connect(function()
	selectOn = not selectOn
	writefile("loader_selected.txt", selectOn and "on" or "off")
	showSwitch()
	if selectOn then
		useSelected = true
		readSelection()
		showSelected()
	else
		selectButton.Visible = false
	end
end)

-- On/off switch for running Claude's scripts without asking
local autoSwitch = button(pluginPage, "", UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 280))
local function showAuto() autoSwitch.Text = "Run without asking: " .. (runner.auto and "ON" or "OFF") end
showAuto()
autoSwitch.Activated:Connect(function()
	runner.auto = not runner.auto
	writefile("loader_autorun.txt", runner.auto and "on" or "off")
	showAuto()
end)

-- On/off switch for the AI cursor
local cursorSwitch = button(pluginPage, "", UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 320))
local function showCursor() cursorSwitch.Text = "AI cursor: " .. (cursor.on and "ON" or "OFF") end
showCursor()
cursorSwitch.Activated:Connect(function()
	cursor.on = not cursor.on
	writefile("loader_cursor.txt", cursor.on and "on" or "off")
	showCursor()
end)

-- On/off switch for waking a sleeping Claude chat. Off: messages wait until a chat checks or listens
local wakeSwitch = button(pluginPage, "", UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 360))
local function showWake() wakeSwitch.Text = "Wake up Claude: " .. (wakeOn and "ON" or "OFF") end
showWake()
wakeSwitch.Activated:Connect(function()
	wakeOn = not wakeOn
	writefile("loader_wake.txt", wakeOn and "on" or "off")
	showWake()
end)

-- Add-ons: runs simple Roblox Studio plugins by giving them a stand-in "plugin" object. No AI used
do
	local listPage = addonPage
	local UIS = game:GetService("UserInputService")
	local saved = {}
	pcall(function() saved = HttpService:JSONDecode(readfile("loader_addons.txt")) end)
	local function save() writefile("loader_addons.txt", HttpService:JSONEncode(saved)) end

	local EXAMPLE = [[
local bar = plugin:CreateToolbar("Trees")
local plant = bar:CreateButton("plant", "Plant trees around the selected object", "", "Plant 5 trees")
plant.Click:Connect(function()
	local target = game:GetService("Selection"):Get()[1]
	local center = target and target:IsA("PVInstance") and target:GetPivot().Position or Vector3.new(0, 20, 0)
	local folder = Instance.new("Folder")
	folder.Name = "Trees"
	for i = 1, 5 do
		local spot = center + Vector3.new(math.random(-20, 20), 0, math.random(-20, 20))
		local trunk = Instance.new("Part")
		trunk.Size, trunk.Position, trunk.Anchored = Vector3.new(1, 5, 1), spot + Vector3.new(0, 2.5, 0), true
		trunk.Color, trunk.Parent = Color3.fromRGB(130, 85, 45), folder
		local leaves = Instance.new("Part")
		leaves.Size, leaves.Position, leaves.Anchored = Vector3.new(4, 4, 4), spot + Vector3.new(0, 7, 0), true
		leaves.Color, leaves.TopSurface, leaves.Parent = Color3.fromRGB(75, 200, 70), Enum.SurfaceType.Studs, folder
	end
	folder.Parent = workspace
end)
]]

	local linkBox = make("TextBox", listPage, {
		Size = UDim2.new(1, -74, 0, 34), BackgroundColor3 = PANEL, TextColor3 = TEXT, TextSize = 12, Font = Enum.Font.Gotham,
		PlaceholderText = "Paste a GitHub plugin link", Text = "", ClearTextOnFocus = false, ClipsDescendants = true,
	})
	make("UICorner", linkBox, {})
	local addButton = flat(listPage, "Add", UDim2.fromOffset(68, 34), UDim2.new(1, -68, 0, 0), PURPLE)
	local exampleButton = flat(listPage, "Add the tree example", UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 40), PANEL)
	local note = plain(make("TextLabel", listPage, {Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 74), BackgroundTransparency = 1, TextColor3 = DIM, TextSize = 12, TextWrapped = true, Text = "Add-ons are other people's code. Only add ones you trust."}))
	local list = scroller(listPage, UDim2.new(1, 0, 1, -122))
	list.Position = UDim2.fromOffset(0, 122)

	local running -- {name, buttons, cleanup}
	local draw, add
	local lastError, converting = {}, false

	-- Ask the server to have Gemini convert or fix a plugin
	local function gemini(name, data)
		if converting then return end
		converting = true
		note.Text = "Gemini is working... this can take a few minutes"
		task.spawn(function()
			local ok, problem = pcall(function()
				local res = httpRequest({Url = URL .. "/addon/" .. SECRET, Method = "POST",
					Headers = {["Content-Type"] = "application/json"}, Body = HttpService:JSONEncode(data)})
				assert(res.StatusCode == 200, "Server said " .. tostring(res.StatusCode) .. ". Is it updated?")
				local job = HttpService:JSONDecode(res.Body).job
				for _ = 1, 100 do
					task.wait(3)
					local poll = httpRequest({Url = URL .. "/addon/" .. SECRET .. "/" .. job, Method = "GET"})
					local result = HttpService:JSONDecode(poll.Body)
					if result.done then
						assert(not result.error, result.error)
						local fine, bad = loadstring("local plugin, script = ...\n" .. result.code)
						add(name, result.code, data.url)
						note.Text = (result.note or "") .. (fine and "Ready. Tap Run." or "It has a mistake, tap Fix: " .. tostring(bad))
						if not fine then lastError[name] = tostring(bad) end
						return
					end
				end
				error("Gemini took too long")
			end)
			if not ok then note.Text = tostring(problem):gsub("^.-:%d+: ", "") end
			converting = false
		end)
	end

	-- Remember errors from a running add-on, including ones from its buttons
	pcall(function()
		local connection = game:GetService("LogService").MessageOut:Connect(function(message, kind)
			if running and kind == Enum.MessageType.MessageError and message:find("local plugin, script", 1, true) then
				lastError[running.name] = message
				note.Text = "Error. Tap Fix to have Gemini repair it"
			end
		end)
		gui.Destroying:Connect(function() connection:Disconnect() end)
	end)

	local function stop()
		if not running then return end
		for _, item in ipairs(running.cleanup) do
			pcall(function()
				if typeof(item) == "RBXScriptConnection" then item:Disconnect() else item:Destroy() end
			end)
		end
		running = nil
	end

	local function signal(run)
		local event = Instance.new("BindableEvent")
		table.insert(run.cleanup, event)
		return event
	end

	-- Taps in the 3D view stand in for the mouse
	local function makeMouse(run)
		local down, up, move = signal(run), signal(run), signal(run)
		local at = Vector2.new(0, 0)
		local function cast()
			local ray = workspace.CurrentCamera:ScreenPointToRay(at.X, at.Y)
			return workspace:Raycast(ray.Origin, ray.Direction * 1000), ray
		end
		local function watch(sig, event)
			table.insert(run.cleanup, sig:Connect(function(i, used)
				local tap = i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1
				if used or not (tap or i.UserInputType == Enum.UserInputType.MouseMovement) then return end
				at = Vector2.new(i.Position.X, i.Position.Y)
				if tap or event == move then event:Fire() end
			end))
		end
		watch(UIS.InputBegan, down)
		watch(UIS.InputEnded, up)
		watch(UIS.InputChanged, move)
		return setmetatable({Button1Down = down.Event, Button1Up = up.Event, Move = move.Event, Icon = ""}, {__index = function(_, key)
			local hit, ray = cast()
			if key == "Hit" then return CFrame.new(hit and hit.Position or ray.Origin + ray.Direction * 500) end
			if key == "Target" then return hit and hit.Instance end
			if key == "X" then return at.X end
			if key == "Y" then return at.Y end
			return nil
		end})
	end

	local function fakePlugin(run)
		local fake = {}
		function fake:CreateToolbar()
			return {CreateButton = function(_, id, _, _, text)
				local click = signal(run)
				table.insert(run.buttons, {text = (text and text ~= "") and text or id, click = click})
				task.defer(draw)
				return {Click = click.Event, SetActive = function() end, Enabled = true, ClickableWhenViewportHidden = true}
			end}
		end
		function fake:CreateDockWidgetPluginGui()
			local window = make("Frame", gui, {Size = UDim2.fromOffset(300, 340), Position = UDim2.new(0, 500, 0.12, 0), BackgroundColor3 = BG, Visible = false, Active = true, ClipsDescendants = true})
			make("UICorner", window, {})
			table.insert(run.cleanup, window)
			return window
		end
		function fake:GetSetting(key) return plugin:GetSetting("addon_" .. run.name .. "_" .. tostring(key)) end
		function fake:SetSetting(key, value) plugin:SetSetting("addon_" .. run.name .. "_" .. tostring(key), value) end
		local mouse
		function fake:GetMouse()
			mouse = mouse or makeMouse(run)
			return mouse
		end
		function fake:Activate() end
		function fake:Deactivate() end
		function fake:IsActivated() return true end
		fake.Deactivation = signal(run).Event
		fake.Unloading = signal(run).Event
		return fake
	end

	-- Fixed rules: a dock window becomes a normal frame, so Enabled means Visible and it has no Title
	local function translate(code)
		for name in code:gmatch("([%a_][%w_]*)%s*=%s*plugin:CreateDockWidgetPluginGui") do
			code = code:gsub("%f[%w_]" .. name .. "%.Enabled%f[^%w_]", name .. ".Visible")
			code = code:gsub("%f[%w_]" .. name .. "%.Title%s*=", "local _ =")
		end
		return code
	end

	local function start(addon)
		stop()
		local code = addon.code
		if code:find("script%.Parent") or code:find("require%(script") or code:find("script:WaitForChild") then
			return "This needs more files. Add the repo link instead"
		end
		local chunk, problem = loadstring("local plugin, script = ...\n" .. translate(code))
		if not chunk then
			lastError[addon.name] = tostring(problem)
			return "Can't read it. Tap Fix: " .. tostring(problem)
		end
		local run = {name = addon.name, buttons = {}, cleanup = {}}
		running = run
		task.spawn(function()
			local ok, err = pcall(chunk, fakePlugin(run), nil)
			if not ok then
				lastError[addon.name] = tostring(err)
				note.Text = "Error, tap Fix: " .. tostring(err)
				addMessage("System", addon.name .. " failed: " .. tostring(err))
			end
		end)
		return "Running " .. addon.name
	end

	draw = function()
		for _, child in ipairs(list:GetChildren()) do
			if not child:IsA("UIListLayout") then child:Destroy() end
		end
		local order = 0
		local function row()
			order += 1
			return make("Frame", list, {Size = UDim2.new(1, -8, 0, 34), BackgroundTransparency = 1, LayoutOrder = order})
		end
		for i, addon in ipairs(saved) do
			local on = running and running.name == addon.name
			local line = row()
			flat(line, (on and "Stop " or "Run ") .. addon.name, UDim2.new(1, -84, 1, 0), nil, on and LINE or PANEL).Activated:Connect(function()
				if on then stop() note.Text = "Stopped" else note.Text = start(addon) end
				draw()
			end)
			flat(line, "Fix", UDim2.fromOffset(40, 34), UDim2.new(1, -80, 0, 0), PANEL).Activated:Connect(function()
				if on then stop() end
				gemini(addon.name, {code = addon.code, error = lastError[addon.name], url = addon.url})
				draw()
			end)
			local remove = flat(line, "x", UDim2.fromOffset(34, 34), UDim2.new(1, -34, 0, 0), PANEL)
			remove.Activated:Connect(function()
				if remove.Text == "x" then remove.Text = "Sure?" remove.TextSize = 10 return end
				if on then stop() end
				table.remove(saved, i)
				save()
				draw()
			end)
			if on then
				for _, b in ipairs(running.buttons) do
					flat(row(), "› " .. b.text, UDim2.new(1, -20, 1, 0), UDim2.fromOffset(20, 0), PURPLE).Activated:Connect(function() b.click:Fire() end)
				end
			end
		end
	end

	add = function(name, code, url)
		for i, a in ipairs(saved) do
			if a.name == name then table.remove(saved, i) break end
		end
		table.insert(saved, {name = name, code = code, url = url})
		save()
		note.Text = "Added " .. name .. ". Tap Run."
		draw()
	end

	addButton.Activated:Connect(function()
		local url = linkBox.Text:gsub("%s", "")
		url = url:gsub("^https://github%.com/([^/]+/[^/]+)/blob/", "https://raw.githubusercontent.com/%1/")
		local repo, rest = url:match("^https://github%.com/[^/]+/([^/?#]+)(.*)$")
		if not url:match("^https://raw%.githubusercontent%.com/.+%.luau?$") then
			if not (repo or url:match("^https://raw%.githubusercontent%.com/")) then
				note.Text = "Paste a GitHub link"
				return
			end
			local name = (rest and rest:match("([^/]+)/?$")) or repo or url:match("([^/]+)$")
			linkBox.Text = ""
			gemini((name:gsub("%.%w+$", ""):gsub("[^%w_%- ]", " ")), {url = url})
			return
		end
		note.Text = "Downloading..."
		local ok, res = pcall(httpRequest, {Url = url, Method = "GET"})
		if not ok or res.StatusCode ~= 200 then
			note.Text = "Download failed. Is the repo public?"
			return
		end
		if #res.Body > 150000 then
			note.Text = "That plugin is too big"
			return
		end
		linkBox.Text = ""
		add((url:match("([^/]+)%.luau?$"):gsub("[^%w_%- ]", " ")), res.Body)
	end)
	exampleButton.Activated:Connect(function() add("Tree example", EXAMPLE) end)

	button(pluginPage, "Add-ons", UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 240)).Activated:Connect(function()
		show(addonPage)
		draw()
	end)
	gui.Destroying:Connect(stop)
end

-- Prompty: turns the rough idea in the chat box into a full prompt, using the vault and what is in this game
do
	local note = plain(make("TextLabel", promptPage, {Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, TextColor3 = PURPLE, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = ""}))
	local view = make("ScrollingFrame", promptPage, {
		Size = UDim2.new(1, 0, 1, -118), Position = UDim2.fromOffset(0, 34), BackgroundColor3 = PANEL, BorderSizePixel = 0,
		ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	})
	make("UICorner", view, {CornerRadius = UDim.new(0, 8)})
	local box = plain(make("TextBox", view, {
		Size = UDim2.new(1, -20, 0, 0), Position = UDim2.fromOffset(8, 6), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		TextColor3 = TEXT, TextSize = 13, TextWrapped = true, MultiLine = true, ClearTextOnFocus = false, Text = "",
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	}))
	local last -- the idea and the notes behind the prompt on screen
	local working = false

	-- Names only, no code: which scripts exist and what sits at the top of each service
	local function gameList()
		local scripts, things = {}, {}
		for _, name in ipairs(SERVICES) do
			local service, tops = game:GetService(name), {}
			for _, child in ipairs(service:GetChildren()) do
				if #tops < 40 and not child:IsA("LuaSourceContainer") and not child.Name:match("^Backup") then table.insert(tops, child.Name) end
			end
			if #tops > 0 then table.insert(things, name .. ": " .. table.concat(tops, ", ")) end
			for _, obj in ipairs(service:GetDescendants()) do
				if #scripts < 150 and obj:IsA("LuaSourceContainer") and not fullPath(obj):find("Backup", 1, true) then
					table.insert(scripts, fullPath(obj) .. " (" .. obj.ClassName .. ")")
				end
			end
		end
		return ("SCRIPTS\n" .. table.concat(scripts, "\n")):sub(1, 6000) .. "\nOBJECTS\n" .. table.concat(things, "\n"):sub(1, 3000)
	end

	local function ask(data)
		if working then return end
		working = true
		show(promptPage)
		note.Text = "Prompty is reading your vault and your game..."
		task.spawn(function()
			local ok, problem = pcall(function()
				local fine, list = pcall(gameList)
				data.game = fine and list or ""
				while not utf8.len(data.game) do data.game = data.game:sub(1, -2) end
				local res = httpRequest({Url = URL .. "/prompty/" .. SECRET, Method = "POST",
					Headers = {["Content-Type"] = "application/json"}, Body = HttpService:JSONEncode(data)})
				local reply = res.StatusCode ~= 404 and HttpService:JSONDecode(res.Body) or {error = "Your server doesn't have this yet"}
				assert(not reply.error, reply.error)
				for _ = 1, 80 do
					task.wait(2)
					local result = HttpService:JSONDecode(httpRequest({Url = URL .. "/prompty/" .. SECRET .. "/" .. reply.job, Method = "GET"}).Body)
					if result.done then
						assert(not result.error, result.error)
						box.Text = result.prompt
						view.CanvasPosition = Vector2.zero
						local paths = {}
						for _, n in ipairs(result.notes) do table.insert(paths, n.path) end
						last = {idea = data.idea, notes = paths, look = result.look}
						if input.Text == data.idea then input.Text = "" end
						note.Text = "Used " .. #paths .. " vault notes" .. (type(result.style) == "string" and " and your " .. result.style .. " kit" or "") .. ". You can edit it, then send"
						return
					end
				end
				error("Prompty took too long. Try again")
			end)
			if not ok then note.Text = tostring(problem):gsub("^.-:%d+: ", "") end
			working = false
		end)
	end

	promptButton.Activated:Connect(function()
		local idea = input.Text
		if working or (idea:match("^%s*$") and box.Text ~= "") then show(promptPage) return end
		if idea:match("^%s*$") then statusLine.Text = "Type your idea first, then tap Prompty" return end
		if SECRET == "" then statusLine.Text = "Enter your secret first" return end
		ask({idea = idea})
	end)
	for i, change in ipairs({{"Stricter", "stricter"}, {"Edge cases", "edge"}, {"Shorter", "shorter"}}) do
		flat(promptPage, change[1], UDim2.new(1 / 3, -4, 0, 34), UDim2.new((i - 1) / 3, (i - 1) * 2, 1, -78), PANEL).Activated:Connect(function()
			if last and box.Text ~= "" then ask({idea = last.idea, notes = last.notes, look = last.look, refine = change[2], previous = box.Text}) end
		end)
	end
	flat(promptPage, "Back", UDim2.new(1 / 3, -4, 0, 36), UDim2.new(0, 0, 1, -38), PANEL).Activated:Connect(function() show(chatPage) end)
	flat(promptPage, "Send to the AI", UDim2.new(2 / 3, -2, 0, 36), UDim2.new(1 / 3, 2, 1, -38), PURPLE).Activated:Connect(function()
		if working or box.Text:match("^%s*$") then return end
		if busy then note.Text = "The AI is still working on your last message" return end
		sendMessage(box.Text)
	end)
end

-- Imagety: Codex draws how something should look before anyone builds it. The pictures come as plain pixels
do
	local note = plain(make("TextLabel", artPage, {Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, TextColor3 = PURPLE, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = "Type what you want, then tap Draw. You get one picture with every side."}))
	local shown = make("ImageLabel", artPage, {Size = UDim2.new(1, 0, 1, -190), Position = UDim2.fromOffset(0, 32), BackgroundColor3 = PANEL, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Fit})
	make("UICorner", shown, {CornerRadius = UDim.new(0, 8)})
	local left = flat(artPage, "<", UDim2.fromOffset(44, 30), UDim2.new(0, 0, 1, -154), PANEL)
	local right = flat(artPage, ">", UDim2.fromOffset(44, 30), UDim2.new(1, -44, 1, -154), PANEL)
	local which = plain(make("TextLabel", artPage, {Size = UDim2.new(1, -96, 0, 30), Position = UDim2.new(0, 48, 1, -154), BackgroundTransparency = 1, TextColor3 = DIM, TextSize = 12, Text = "No pictures yet"}))
	local box = plain(make("TextBox", artPage, {
		Size = UDim2.new(1, 0, 0, 36), Position = UDim2.new(0, 0, 1, -118), BackgroundColor3 = PANEL, BorderSizePixel = 0, ClipsDescendants = true,
		TextColor3 = TEXT, PlaceholderText = "What should it look like, or what should change?", PlaceholderColor3 = DIM, TextSize = 13, TextWrapped = true, ClearTextOnFocus = false, Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
	}))
	make("UICorner", box, {CornerRadius = UDim.new(0, 8)})
	make("UIPadding", box, {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)})
	local pickButton = flat(artPage, "Pick this one", UDim2.new(1 / 3, -4, 0, 34), UDim2.new(0, 0, 1, -78), PANEL)
	local changeButton = flat(artPage, "Change it", UDim2.new(1 / 3, -4, 0, 34), UDim2.new(1 / 3, 2, 1, -78), PANEL)
	local buildButton = flat(artPage, "Build it", UDim2.new(1 / 3, -4, 0, 34), UDim2.new(2 / 3, 4, 1, -78), PANEL)
	local ideasButton = flat(artPage, "2 ideas", UDim2.new(1 / 4, -4, 0, 36), UDim2.new(1 / 4, 1, 1, -38), PANEL)
	local drawButton = flat(artPage, "Draw", UDim2.new(1 / 2, -2, 0, 36), UDim2.new(1 / 2, 2, 1, -38), PURPLE)
	local pictures, at, ready, drawing, asking, watching, turn, canvas = {}, 0, {}, false, false, false, 0, nil

	local function get(path)
		return httpRequest({Url = URL .. "/imagety/" .. SECRET .. path, Method = "GET"})
	end
	local digit = {}
	for i = 1, 64 do digit[("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):byte(i)] = i - 1 end
	-- "width height", a new line, then red, green, blue as base64
	local function load(text)
		local w, h, from = text:match("^(%d+) (%d+)\n()")
		w, h = tonumber(w), tonumber(h)
		assert(w and #text - from + 1 >= w * h * 4, "The picture didn't arrive whole")
		local out = buffer.create(w * h * 4)
		for i = 0, w * h - 1 do -- 4 letters are exactly one pixel
			local a, b, c, d = text:byte(from + i * 4, from + i * 4 + 3)
			local n = digit[a] * 262144 + digit[b] * 4096 + digit[c] * 64 + digit[d]
			buffer.writeu32(out, i * 4, bit32.bor(bit32.rshift(n, 16), bit32.band(n, 0xFF00), bit32.lshift(bit32.band(n, 0xFF), 16), 0xFF000000))
		end
		return {w = w, h = h, pixels = out}
	end
	local function showPicture()
		local picture = pictures[at]
		turn += 1
		local mine = turn
		local sheet = picture and picture.kind == "sheet"
		which.Text = picture and ((sheet and "Full sheet, " or "Idea, ") .. at .. " of " .. #pictures) or "No pictures yet"
		pickButton.TextTransparency = picture and not sheet and 0 or 0.6
		changeButton.TextTransparency, buildButton.TextTransparency = picture and 0 or 0.6, picture and 0 or 0.6
		buildButton.BackgroundColor3 = sheet and PURPLE or PANEL
		if not picture then return end
		task.spawn(function()
			local ok, problem = pcall(function()
				if not ready[picture.id] then
					which.Text = "Loading the picture..."
					local res = get("/" .. picture.id)
					assert(res.StatusCode == 200, "That picture is gone")
					ready[picture.id] = load(res.Body)
				end
				if mine ~= turn then return end
				local p = ready[picture.id]
				local size = Vector2.new(p.w, p.h)
				local image = game:GetService("AssetService"):CreateEditableImage({Size = size})
				image:WritePixelsBuffer(Vector2.zero, size, p.pixels)
				shown.ImageContent = Content.fromObject(image)
				if canvas then canvas:Destroy() end
				canvas = image
			end)
			if mine ~= turn then return end
			which.Text = (sheet and "Full sheet, " or "Idea, ") .. at .. " of " .. #pictures
			if not ok then note.Text = tostring(problem):gsub("^.-:%d+: ", "") end
		end)
	end
	local function refresh()
		local res = get("")
		assert(res.StatusCode == 200, "Your server doesn't have Imagety yet")
		local state = HttpService:JSONDecode(res.Body)
		local newest, had = state.pictures[#state.pictures], pictures[#pictures]
		if newest and not (had and had.id == newest.id) then
			-- start at the first new one
			local first = #state.pictures
			while first > 1 and had and state.pictures[first - 1].id ~= had.id and state.pictures[first - 1].kind == newest.kind do first -= 1 end
			local keep = {}
			for _, p in ipairs(state.pictures) do keep[p.id] = ready[p.id] end
			pictures, at, ready = state.pictures, first, keep
			showPicture()
		end
		if state.busy then note.Text = state.status
		elseif drawing and state.problem ~= "" then note.Text = state.problem
		elseif drawing then note.Text = (state.words ~= "" and state.words or "Done.") end
		drawing = state.busy
		drawButton.Text = drawing and "Stop" or "Draw"
	end
	local function watch()
		if watching then return end
		watching = true
		task.spawn(function()
			local missed = 0
			while env.FileLoaderSession == session do
				local ok, problem = pcall(refresh)
				missed = ok and 0 or missed + 1
				if missed >= 5 then note.Text = tostring(problem):gsub("^.-:%d+: ", "") drawing = false drawButton.Text = "Draw" end
				if missed >= 5 or (ok and not drawing and not artPage.Visible) then break end
				local was = drawing
				for _ = 1, was and 3 or 6 do -- also finds what was drawn in the chat app
					task.wait(1)
					if drawing ~= was then break end
				end
			end
			watching = false
		end)
	end
	local function send(data, done)
		if asking then return end
		if SECRET == "" then note.Text = "Enter your secret first" return end
		asking = true
		task.spawn(function()
			local ok, problem = pcall(function()
				local res = httpRequest({Url = URL .. "/imagety/" .. SECRET, Method = "POST", Headers = {["Content-Type"] = "application/json"}, Body = HttpService:JSONEncode(data)})
				assert(res.StatusCode == 200, "Your server doesn't have Imagety yet")
				local reply = HttpService:JSONDecode(res.Body)
				assert(not reply.error, reply.error)
				done(reply)
			end)
			if not ok then note.Text = tostring(problem):gsub("^.-:%d+: ", "") end
			asking = false
		end)
	end
	local function start(step, text, picture)
		if drawing then note.Text = "Still drawing. Wait or tap Stop first." return end
		show(artPage)
		note.Text = "Asking Codex..."
		send({step = step, text = clip(text, 4000), picture = picture}, function()
			box.Text = ""
			drawing = true
			drawButton.Text = "Stop"
			watch()
		end)
	end

	artButton.Activated:Connect(function()
		if SECRET == "" then statusLine.Text = "Enter your secret first" return end
		if not input.Text:match("^%s*$") then box.Text = input.Text input.Text = "" end
		show(artPage)
		watch()
	end)
	drawButton.Activated:Connect(function()
		if drawing then send({step = "stop"}, function() drawing = false drawButton.Text = "Draw" note.Text = "Stopped" end) return end
		if box.Text:match("^%s*$") then note.Text = "Type your idea first" return end
		start("idea", box.Text)
	end)
	ideasButton.Activated:Connect(function()
		if box.Text:match("^%s*$") then note.Text = "Type your idea first" return end
		start("ideas", box.Text)
	end)
	pickButton.Activated:Connect(function()
		if pictures[at] and pictures[at].kind ~= "sheet" then start("sheet", box.Text, pictures[at].id) end
	end)
	changeButton.Activated:Connect(function()
		if not pictures[at] then return end
		if box.Text:match("^%s*$") then note.Text = "Type what should change, then tap Change it" return end
		start("idea", box.Text, pictures[at].id)
	end)
	buildButton.Activated:Connect(function()
		if not pictures[at] then return end
		if busy or drawing then note.Text = "The AI is still working. Wait or stop first." return end
		send({step = "build", picture = pictures[at].id, model = model, wake = wakeOn}, function(reply)
			show(chatPage)
			addMessage("You", "Build this design")
			if reply.answer == "saved" then addMessage("System", "Saved. In the Claude app, say \"check messages\"") return end
			waitingFor = model
			setThinking(true)
		end)
	end)
	left.Activated:Connect(function() if #pictures > 1 then at = (at - 2) % #pictures + 1 showPicture() end end)
	right.Activated:Connect(function() if #pictures > 1 then at = at % #pictures + 1 showPicture() end end)
	flat(artPage, "Back", UDim2.new(1 / 4, -4, 0, 36), UDim2.new(0, 0, 1, -38), PANEL).Activated:Connect(function() show(chatPage) end)
	showPicture()
end

-- MCP connection

local function runCommand(cmd)

	if cmd.command == "play" then
		task.delay(0.5, function() -- after the answer is sent
			local ok, err = pcall(function() game:GetService("StudioTestService"):ExecutePlayModeAsync({by = "Claude"}) end)
			if not ok then warn("Claude Lite: couldn't start Play: " .. tostring(err)) end
		end)
		return "OK"
	end
	if cmd.command == "look" then
		task.spawn(function()
			gui.Enabled = false -- keep this panel out of the picture
			cursor.hide(true)
			task.wait(0.1)
			pcall(sendPicture, URL, SECRET)
			gui.Enabled = true
			cursor.hide(false)
		end)
		return "OK"
	end
	if cmd.command == "explore" or cmd.command == "props" then
		local path = tostring(cmd.name):match("^[^\n]*")
		cursor.work("Reading " .. (path:match("[^/]+$") or "your game"), path ~= "" and studio.resolve(path) or nil)
	elseif cmd.command == "search" then
		cursor.work("Searching scripts")
	end
	if cmd.command == "output" then return studio.output() end
	if cmd.command == "props" then return studio.props(cmd.name) end
	if cmd.command == "search" then return studio.search(cmd.name) end

	if cmd.command == "explore" then return studio.explore(cmd.name or "") end
	if cmd.command == "save" then return studio.save(cmd.name) end
	if cmd.command == "undo" then return studio.undoLast() end

	if cmd.command == "unload" then return unloadAll() end
	if cmd.command == "run" then return askRun(cmd.name) end
	if cmd.command == "download" then return download(cmd.name) end
	if cmd.command == "obj" then -- first line is the model name, the rest is OBJ text
		local name, obj = tostring(cmd.name):match("^([^\n]*)\n(.+)$")
		if not (name and writefile) then return "Couldn't save the model" end
		local file = name:gsub("[^%w_%- ]", "_") .. ".obj"
		writefile(file, obj)
		local before = #loaded
		local answer = load(file, 1, true)
		if #loaded > before then cursor.work("Adding " .. name, loaded[#loaded]) end
		return answer
	end
	if cmd.command == "say" then
		local text = tostring(cmd.name)
		if text == "[done]" then -- Opus finished the whole reply
			setThinking(false)
			return "OK"
		end
		if text:sub(1, 8) == "[status]" then
			if busy then statusLine.Text = text:sub(9) end
			return "OK"
		end
		if waitingFor == "sonnet" then setThinking(false) end
		addMessage("Claude", text)
		return "Shown in the chat box"
	end
	local found, err = getFiles()
	if not found then return err end
	if cmd.command == "list" then
		return #found == 0 and "No model files found" or table.concat(found, "\n")
	end
	for _, path in ipairs(found) do -- only files from the list can be loaded
		if path == cmd.name or path:match("[^/\\]+$") == cmd.name then
			return load(path)
		end
	end
	return "File not found: " .. tostring(cmd.name)
end

if not httpRequest then
	addMessage("System", "No HTTP support, chat is off")
	return
end

task.spawn(function()
	while env.FileLoaderSession == session do
		if SECRET == "" then
			task.wait(1)
			continue
		end
		local pause = 2
		local ok, err = pcall(function()
			local res = httpRequest({Url = URL .. "/poll/" .. SECRET, Method = "GET"})
			if res.StatusCode == 404 then
				SECRET = ""
				askSecret("Wrong secret, try again")
				return
			end
			assert(res.StatusCode == 200, "Server returned " .. tostring(res.StatusCode))
			local cmd = HttpService:JSONDecode(res.Body)
			if cmd.id then
				pause = 0.2 -- more may be waiting
				local ran, text = pcall(runCommand, cmd)
				httpRequest({
					Url = URL .. "/result/" .. SECRET,
					Method = "POST",
					Headers = {["Content-Type"] = "application/json"},
					Body = HttpService:JSONEncode({id = cmd.id, text = clip(tostring(ran and text or ("Error: " .. tostring(text))), 200000)}),
				})
			end
		end)
		if not ok then warn("[MCP] " .. tostring(err)) end
		task.wait(pause)
	end
end)
-- END OF PLUGIN
