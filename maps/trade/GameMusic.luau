-- Music: a calm song, and a fast one while a guardian is after you. Both are from APM, the music Roblox gives to every game.
-- Change the numbers here. LOUD: 0 is off
local CALM = {id = 9038622067, loud = 0.16} -- Lakefront Days (Ukulele Version)
local CHASE = {id = 1844611874, loud = 0.26} -- Comedy Chase
local Tween = game:GetService("TweenService")
local group = Instance.new("SoundGroup")
group.Name = "Music"
group.Parent = game:GetService("SoundService")
local function song(s, name)
	local o = Instance.new("Sound")
	o.Name, o.SoundId, o.Looped, o.Volume, o.SoundGroup = name, "rbxassetid://" .. s.id, true, 0, group
	o.Parent = group
	return o
end
local calm, chase = song(CALM, "Calm"), song(CHASE, "Chase")
local function fade(o, to, time)
	if to > 0 and not o.IsPlaying then o:Play() end
	local t = Tween:Create(o, TweenInfo.new(time, Enum.EasingStyle.Linear), {Volume = to})
	t.Completed:Connect(function(state) if state == Enum.PlaybackState.Completed and to == 0 then o:Pause() end end)
	t:Play()
end
fade(calm, CALM.loud, 3)
local chased = false
game:GetService("ReplicatedStorage"):WaitForChild("TrapEvent").OnClientEvent:Connect(function(kind, data)
	if kind ~= "ui" or (data.chased == true) == chased then return end
	chased = data.chased == true
	if chased then
		chase.TimePosition = 0
		fade(calm, 0, 0.5)
		fade(chase, CHASE.loud, 0.4)
	else
		fade(chase, 0, 1.5)
		fade(calm, CALM.loud, 2.5)
	end
end)
