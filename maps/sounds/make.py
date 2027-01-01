t=open('/home/claude/maprepo/maps/bait4/TrapServer.luau').read()
def one(a,b):
    global t
    assert t.count(a)==1,(t.count(a),a[:90]); t=t.replace(a,b)
one('	m:SetAttribute("K", k)\n','	m:SetAttribute("K", k)\n	m:SetAttribute("Metal", level > 1)\n')
one('		p.Name = "CageDust"\n','		p.Name = "CageDust" -- the script GameSounds makes the noise\n')
# the dust has to have its name and attribute before it appears
one('		local p = part(map, Vector3.new(12 * k, 0.4, 12 * k),','		local p = part(nil, Vector3.new(12 * k, 0.4, 12 * k),')
one('		p.Name = "CageDust" -- the script GameSounds makes the noise\n','		p.Name = "CageDust" -- the script GameSounds makes the noise\n		p:SetAttribute("Metal", cage:GetAttribute("Metal"))\n		p.Parent = map\n')
one('''local function setSpeed(player, speed)
''','''-- a sound that only this player hears. The names are in the script GameSounds
local function sfx(player, name)
	remote:FireClient(player, "sfx", name)
end

local function setSpeed(player, speed)
''')
one('				say(player, "You got away!")\n','				say(player, "You got away!")\n				sfx(player, "away")\n')
one('				hum.Health = 0\n','				hum.Health = 0\n				sfx(player, "caught")\n')
one('	setSpeed(player, WALK_SPEED)\n	say(player, text)\n','	setSpeed(player, WALK_SPEED)\n	say(player, text)\n	sfx(player, "lost")\n')
one('		say(player, "Missed! It ran away.")\n','		say(player, "Missed! It ran away.")\n		sfx(player, "miss")\n')
one('	chase(zone.home, player)\nend\n','	sfx(player, "catch")\n	chase(zone.home, player)\nend\n')
one('		say(player, "Pen full, so the pet was sold!")\n','		say(player, "Pen full, so the pet was sold!")\n		sfx(player, "cash")\n')
one('	say(player, TIERS[c.tier].name .. " pet saved!")\n','	say(player, TIERS[c.tier].name .. " pet saved!")\n	sfx(player, "home")\n')
one('used a Sleep Potion! Shhh...") end\n','used a Sleep Potion! Shhh...") sfx(other, "potion") end\n	elseif d.ready then -- not for what you already own when you join\n		sfx(player, "buy")\n')
one('			say(player, nextCage.name .. " Trap unlocked!")\n','			say(player, nextCage.name .. " Trap unlocked!")\n			sfx(player, "upgrade")\n')
one('			d.carry.calmIn = math.random(3, 6)\n','			d.carry.calmIn = math.random(3, 6)\n			sfx(player, "calmed")\n')
one('			say(player, "Stolen! Run!")\n','			say(player, "Stolen! Run!")\n			sfx(victim, "stolen")\n			sfx(player, "steal")\n')
one('			note = total > 0 and ("Sold for $" .. total) or "No pets to sell."\n','			note = total > 0 and ("Sold for $" .. total) or "No pets to sell."\n			sfx(player, total > 0 and "cash" or "no")\n')
one('				note = "Rebirth complete!"\n','				note = "Rebirth complete!"\n				sfx(player, "rebirth")\n')
i=t.index('				note = "Rebirth complete!"'); a='				note = "Not enough cash yet."\n'; j=t.index(a,i); t=t[:j]+a+'				sfx(player, "no")\n'+t[j+len(a):]
one('				note = nextCage.name .. " Trap unlocked!"\n','				note = nextCage.name .. " Trap unlocked!"\n				sfx(player, "upgrade")\n')
one('				note = nextCage and "Not enough cash yet." or "You have the best trap."\n','				note = nextCage and "Not enough cash yet." or "You have the best trap."\n				sfx(player, "no")\n')
# wider lobby, bigger pens
one("local PEN_X = {-52.5, -17.5, 17.5, 52.5}", "local PEN_X = {-93, -31, 31, 93}")
one("(n % 4 - 1.5) * 7.6, TOP, -91 + math.floor(n / 4) * 7)", "(n % 4 - 1.5) * 11.8, TOP, -109 + math.floor(n / 4) * 9)")
one("(n % 3 - 1) * 9, TOP, -88 + math.floor(n / 3) * 8)", "(n % 3 - 1) * 14.5, TOP, -107.5 + math.floor(n / 3) * 10.8)")
one("root.CFrame = CFrame.new(x, TOP + 5, -52)", "root.CFrame = CFrame.new(x, TOP + 5, -60)")
open('TrapServer.luau','w').write(t)
