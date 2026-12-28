--!nonstrict
-- ui_layout_check (copied from folk-ui, tuned for folk-pet-sim-ui: lip shadows and drop-shadow text skipped,
-- every UIScale counted). Run via tools/phone_check.luau. Read-only layout gate for every folk-ui branch. Run with the Studio MCP execute_luau (Edit or Client).
-- Fails the mistakes that make a menu look cheap even when the style is right:
--   OFFSCREEN     a painted element runs past the screen edge (rail labels cut off, buttons half off-screen)
--   TEXT_OVERFLOW text does not fit its box (TextFits false)
--   TEXT_TINY     rendered text under 14 px (after every UIScale)
--   ICON_ON_TEXT  an icon/image covers part of a text's glyphs (title icon eating the first letter)
--   TEXT_ON_TEXT  two texts' glyphs overlap
--   TAP_SMALL     a button under 44 px on its short side
--   OUT_OF_WINDOW a piece sticks out of its window by more than 16 px (X hanging off the header, chips off a card).
--                 Deliberate overhangs (a tilted header icon) get the attribute Overhang = true and may stick out 40% of their size.
--   CLOSE_SPOT    the close button is not in the window's top-right corner
--   PIECE_OVERLAP two top-level pieces of one ScreenGui (HUD groups, rail, dock, action button) overlap each other
--   TOUCH_ZONE    on a phone-sized screen (height < 500) a button sits in the jump-button corner (bottom-right 25 % x 35 %).
--                 A modal window that turns GuiService.TouchControlsEnabled off while open sets the ScreenGui attribute Modal = true.
-- Usage: set TARGET to a ScreenGui (or nil = every enabled ScreenGui in StarterGui / PlayerGui), run, read the report.
-- Check at 1920x1080 and 1280x720 and in the Device Simulator on a phone (844x390): layouts break at small sizes first.

local TARGET, SIM = ... -- run as loadstring(src)(gui or nil, Vector2 or nil); nil = defaults below
-- SIM = Vector2.new(844, 390) checks as if the screen were that size (iPhone 14 landscape): every ScreenGui's pieces are
-- moved into a frame of that size for the check and put back after. Run the UI's own fit code for that size first.
-- (SIM: see above)
local MIN_TEXT, MIN_TAP, SLACK = 14, 44, 16

local cam = workspace.CurrentCamera
local VW, VH = cam.ViewportSize.X, cam.ViewportSize.Y
if SIM then VW, VH = SIM.X, SIM.Y end
local fails, n = {}, 0
local function fail(id, o, msg)
	n += 1
	local path = o:GetFullName():gsub("^.-PlayerGui%.", ""):gsub("^StarterGui%.", ""):gsub("SimScreen%.", "")
	if #fails < 60 then table.insert(fails, ("%-13s %s  %s"):format(id, path, msg)) end
end

local function rect(x, y, w, h) return {x = x, y = y, w = w, h = h} end
local function inter(a, b)
	local x1, y1 = math.max(a.x, b.x), math.max(a.y, b.y)
	local x2, y2 = math.min(a.x + a.w, b.x + b.w), math.min(a.y + a.h, b.y + b.h)
	if x2 <= x1 or y2 <= y1 then return nil end
	return rect(x1, y1, x2 - x1, y2 - y1)
end
local function area(r) return r and r.w * r.h or 0 end
local function abs(o) return rect(o.AbsolutePosition.X, o.AbsolutePosition.Y, o.AbsoluteSize.X, o.AbsoluteSize.Y) end

local function shown(o, gui)
	local p = o
	while p and p ~= gui do
		if p:IsA("GuiObject") and not p.Visible then return false end
		p = p.Parent
	end
	return true
end
-- visible part after ClipsDescendants / ScrollingFrame ancestors; nil = fully hidden
local function clipped(o, gui)
	local r = abs(o)
	local p = o.Parent
	while p and p ~= gui do
		if p:IsA("GuiObject") and (p.ClipsDescendants or p:IsA("ScrollingFrame")) then
			r = inter(r, abs(p))
			if not r then return nil end
		end
		p = p.Parent
	end
	return r
end
local function scaleOf(o, gui)
	local s, p = 1, o
	while p and p ~= gui do
		for _, u in p:GetChildren() do if u:IsA("UIScale") then s *= u.Scale end end -- Fit AND Pop both count
		p = p.Parent
	end
	return s
end
local function isText(o) return (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) and o.Text ~= "" and o.TextTransparency < 0.9 end
local function isImage(o) return (o:IsA("ImageLabel") or o:IsA("ImageButton")) and o.Image ~= "" and o.ImageTransparency < 0.9 end
local function painted(o) return isText(o) or isImage(o) or o.BackgroundTransparency < 0.95 end
-- where the glyphs actually are inside a text object
local function glyphs(t)
	local r, b = abs(t), t.TextBounds
	local x = t.TextXAlignment == Enum.TextXAlignment.Left and r.x or t.TextXAlignment == Enum.TextXAlignment.Right and r.x + r.w - b.X or r.x + (r.w - b.X) / 2
	local y = t.TextYAlignment == Enum.TextYAlignment.Top and r.y or t.TextYAlignment == Enum.TextYAlignment.Bottom and r.y + r.h - b.Y or r.y + (r.h - b.Y) / 2
	return rect(x, y, b.X, b.Y)
end
-- the window an element belongs to: the nearest opaque panel ancestor (>= 300x200, smaller than the screen).
-- Works when windows are nested in holders (a phone-preview frame, a group) instead of sitting on the ScreenGui.
local function windowOf(o, gui)
	local p = o.Parent
	while p and p ~= gui do
		if p:IsA("GuiObject") and p.BackgroundTransparency < 0.5 and p.AbsoluteSize.X >= 300 and p.AbsoluteSize.Y >= 200
			and not (p.AbsoluteSize.X >= VW * 0.9 and p.AbsoluteSize.Y >= VH * 0.9) then
			return p
		end
		p = p.Parent
	end
	return nil
end
local function isAncestor(a, b) return b:IsDescendantOf(a) end

local guis = {}
if TARGET then guis = {TARGET}
else
	local roots = {game:GetService("StarterGui")}
	local lp = game:GetService("Players").LocalPlayer
	if lp and lp:FindFirstChild("PlayerGui") then roots = {lp.PlayerGui} end
	for _, r in roots do for _, g in r:GetChildren() do if g:IsA("ScreenGui") and g.Enabled then table.insert(guis, g) end end end
end

local checked = 0
for _, realGui in guis do
	local gui, moved = realGui, {}
	if SIM then -- stand-in screen: positions and scales resolve against SIM instead of the real viewport
		gui = Instance.new("Frame")
		gui.Name, gui.Size, gui.BackgroundTransparency = "SimScreen", UDim2.fromOffset(SIM.X, SIM.Y), 1
		for _, c in realGui:GetChildren() do if c:IsA("GuiObject") then table.insert(moved, c) end end
		gui.Parent = realGui
		for _, c in moved do c.Parent = gui end
		task.wait()
	end
	local texts, images = {}, {}
	for _, o in gui:GetDescendants() do
		if not o:IsA("GuiObject") or o:GetAttribute("Ink") or not shown(o, gui) or not painted(o) then continue end
		local isShadow = o.Name:sub(-6) == "Shadow" -- lip shadows under cards/buttons hang below on purpose
		local vis = clipped(o, gui)
		if not vis then continue end
		checked += 1
		local r = vis -- judge only the visible part: scroller-clipped cards are fine
		local s = scaleOf(o, gui)
		-- OFFSCREEN (rotated items use their unrotated box: good enough for small tilts)
		if vis.x < -2 or vis.y < -2 or vis.x + vis.w > VW + 2 or vis.y + vis.h > VH + 2 then
			fail("OFFSCREEN", o, ("box %d,%d %dx%d past a %dx%d screen"):format(vis.x, vis.y, vis.w, vis.h, VW, VH))
		end
		if isText(o) then
			if not o.TextScaled and not o.TextFits then fail("TEXT_OVERFLOW", o, ("'%s' does not fit %dx%d"):format(o.Text, o.AbsoluteSize.X, o.AbsoluteSize.Y)) end
			local px = (o.TextScaled and o.TextBounds.Y or o.TextSize * s)
			if px < MIN_TEXT then fail("TEXT_TINY", o, ("'%s' renders at %.0f px"):format(o.Text, px)) end
			table.insert(texts, o)
		end
		if isImage(o) then table.insert(images, o) end
		local full = o.AbsoluteSize -- tap size is the whole button; a scroller may show only a sliver of it
		if o:IsA("GuiButton") and math.min(full.X, full.Y) < MIN_TAP and not o:GetAttribute("NotTappable") then
			fail("TAP_SMALL", o, ("%dx%d"):format(full.X, full.Y))
		end
		local win = windowOf(o, gui)
		if win then
			local w = abs(win)
			local outX = math.max(0, w.x - r.x, (r.x + r.w) - (w.x + w.w))
			local outY = math.max(0, w.y - r.y, (r.y + r.h) - (w.y + w.h))
			local over = o:GetAttribute("Overhang")
			if over then
				if outX > r.w * 0.4 or outY > r.h * 0.4 then fail("OUT_OF_WINDOW", o, ("overhang %dx%d px is over 40%% of its size"):format(outX, outY)) end
			elseif (outX > SLACK or outY > SLACK) and not isShadow and not (o.Parent and o.Parent:GetAttribute("Overhang")) then
				fail("OUT_OF_WINDOW", o, ("sticks out %d,%d px from %s"):format(outX, outY, win.Name))
			end
			local nm = o.Name:lower()
			if o:IsA("GuiButton") and (nm == "close" or nm == "x" or nm == "closebutton") then
				local cx, cy = r.x + r.w / 2, r.y + r.h / 2
				if cx < w.x + w.w * 0.8 or cy > w.y + math.max(w.h * 0.22, 110) then fail("CLOSE_SPOT", o, "close button is not in the window's top-right corner") end
			end
		end
	end
	-- top-level pieces must not collide (a big action button over the dock, a rail over the wallet)
	local pieces = {}
	for _, c in gui:GetChildren() do
		if c:IsA("GuiObject") and c.Visible then
			local box
			for _, d in {c, table.unpack(c:GetDescendants())} do
				if d:IsA("GuiObject") and shown(d, gui) and painted(d) then
					local v = clipped(d, gui)
					if v then
						box = box and rect(math.min(box.x, v.x), math.min(box.y, v.y), 0, 0) or rect(v.x, v.y, 0, 0)
						box.r = math.max(box.r or v.x + v.w, v.x + v.w); box.b = math.max(box.b or v.y + v.h, v.y + v.h)
					end
				end
			end
			if box then box.w = box.r - box.x; box.h = box.b - box.y; table.insert(pieces, {c, box}) end
		end
	end
	for i = 1, #pieces do
		for j = i + 1, #pieces do
			local hit = inter(pieces[i][2], pieces[j][2])
			if area(hit) > 64 then fail("PIECE_OVERLAP", pieces[i][1], ("overlaps %s by %dx%d px"):format(pieces[j][1].Name, hit.w, hit.h)) end
		end
	end
	if VH < 500 and not realGui:GetAttribute("Modal") then -- Modal = the gui hides touch controls while open
		local jump = rect(VW * 0.75, VH * 0.65, VW * 0.25, VH * 0.35)
		for _, o in gui:GetDescendants() do
			if o:IsA("GuiButton") and shown(o, gui) then
				local v = clipped(o, gui)
				if v and area(inter(v, jump)) > 0 then fail("TOUCH_ZONE", o, "sits where the phone jump button is") end
			end
		end
	end
	-- overlap checks on glyph boxes
	for i, t in texts do
		local g = glyphs(t)
		local ga = math.max(1, area(g))
		for _, im in images do
			if isAncestor(im, t) or isAncestor(t, im) then continue end -- icon drawn as a text's own background
			local hit = inter(g, clipped(im, gui) or rect(0, 0, 0, 0))
			if area(hit) > ga * 0.06 and im.ZIndex >= t.ZIndex then
				fail("ICON_ON_TEXT", t, ("'%s' covered %d%% by %s"):format(t.Text, math.floor(area(hit) / ga * 100), im.Name))
			end
		end
		for j = i + 1, #texts do
			local u = texts[j]
			if isAncestor(t, u) or isAncestor(u, t) then continue end
			if t.Text == u.Text and (t.Name:find("Shadow") or u.Name:find("Shadow")) then continue end -- drop-shadow copy
			local hit = inter(g, glyphs(u))
			if area(hit) > math.min(ga, area(glyphs(u))) * 0.06 then
				fail("TEXT_ON_TEXT", t, ("'%s' overlaps '%s'"):format(t.Text, u.Text))
			end
		end
	end
	if SIM then
		for _, c in moved do c.Parent = realGui end
		gui:Destroy()
	end
end

local head = ("ui_layout_check %s  (%d elements, %d problems, %s %dx%d)"):format(n == 0 and "PASS" or "FAIL", checked, n, SIM and "simulated" or "viewport", VW, VH)
return head .. "\n" .. table.concat(fails, "\n")
