-- The treadmills: how fast they train you (studs a second, every second), and what they cost
return {
	List = {
		{name = "Basic", rate = 0.015, cost = 0, color = Color3.fromRGB(222, 228, 242)},
		{name = "Rare", rate = 0.025, cost = 500, color = Color3.fromRGB(70, 160, 255)},
		{name = "Epic", rate = 0.045, cost = 5000, color = Color3.fromRGB(175, 90, 255)},
		{name = "Legendary", rate = 0.08, cost = 40000, color = Color3.fromRGB(255, 200, 40)},
		{name = "Secret", rate = 0.15, cost = 300000, color = Color3.fromRGB(90, 250, 220)},
	},
	Start = 26, -- everybody's speed without training
	Max = 19, -- the most you can add: 45 in total
	At = Vector3.new(22.5, 0, -59.2), -- from the middle of a pen. You run to -z, with your pets in front of you
	-- is this position on the belt of the treadmill that stands at spot?
	On = function(position, spot)
		local o = position - spot
		return math.abs(o.X) < 2.6 and o.Z > -3.9 and o.Z < 5.3 and o.Y > 1.5 and o.Y < 7
	end,
}
