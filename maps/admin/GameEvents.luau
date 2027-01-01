-- Every event and what it does. An event gives wild pets a mutation. What a mutation is worth is in PetKinds (K.Muts)
-- Every: seconds between two hits. Clock: time of day while it runs. Tint: colour of the whole picture
local E = {}
E.AUTO = 0 -- minutes between events that start by themselves. 0: only from the admin panel
E.AUTO_LENGTH = 3 -- how many minutes those take
E.Order = {"star", "storm", "snow", "candy", "blood"}
local function img(id) return "rbxassetid://" .. id end
local hex = Color3.fromHex
E.List = {
	star = {Name = "Star Shower", Mut = "Starstruck", Icon = img(76860407531483), Every = 13, Clock = 0, Tint = hex("D9D2FF"), Look = {"B79BFF", "7A4FE0", "3E1F9C"},
		Rain = {Size = 1.7, Rate = 42, Speed = 30, Life = 1.9, Push = Vector3.new(16, 0, 6)}, Sound = {9116395089, 0.9, 1.5},
		Fall = {{0, 0, 0, 3, 3, 1.6, "FFC93A"}, {0, 2.4, 0, 1.6, 2, 1.5, "FFD85E"}, {2.4, 0.5, 0, 2, 1.5, 1.5, "FFD85E"}, {-2.4, 0.5, 0, 2, 1.5, 1.5, "FFD85E"}, {1.3, -2.1, 0, 1.5, 1.8, 1.5, "F2A81E"}, {-1.3, -2.1, 0, 1.5, 1.8, 1.5, "F2A81E"}}},
	storm = {Name = "Thunderstorm", Mut = "Shocked", Icon = img(128775776174257), Every = 11, Clock = nil, Tint = hex("A9B6CC"), Look = {"FFE97A", "F2B01E", "B8700A"},
		Rain = {Streak = true, Size = 0.55, Rate = 320, Speed = 62, Life = 0.9, Push = Vector3.new(8, 0, 0), Color = hex("B9D6EE")}, Sound = {9126099928, 0.5, 1}},
	snow = {Name = "Blizzard", Mut = "Frozen", Icon = img(89504304993019), Every = 9, Clock = nil, Tint = hex("D2E8FF"), Look = {"C9F3FF", "6CC8F0", "2C86C8"},
		Rain = {Size = 1.15, Rate = 120, Speed = 15, Life = 3, Push = Vector3.new(26, 0, 8)}, Sound = {9116395089, 0.8, 1.9},
		Fall = {{0, 0, 0, 3.4, 3.4, 3.4, "CFEFFF"}, {0, 2.2, 0, 2, 1.4, 2, "EAF9FF"}, {0, -2.2, 0, 2, 1.4, 2, "9AD6F5"}, {2.2, 0, 0, 1.4, 2, 2, "B5E4FA"}, {-2.2, 0, 0, 1.4, 2, 2, "B5E4FA"}}},
	candy = {Name = "Candy Rain", Mut = "Candied", Icon = img(77050530750144), Every = 12, Clock = nil, Tint = hex("FFE3F1"), Look = {"FFB3DA", "FF64AE", "C42E7C"},
		Rain = {Size = 1.8, Rate = 48, Speed = 20, Life = 2.4, Push = Vector3.new(2, 0, 2)}, Sound = {9116395089, 0.9, 1.25},
		Fall = {{0, 0, 0, 3.4, 3.4, 3.4, "FF6FB5"}, {0, 0, 0, 1.2, 3.6, 3.6, "FFF2F8"}, {2.5, 0, 0, 1.6, 2.2, 1, "E8479A"}, {-2.5, 0, 0, 1.6, 2.2, 1, "E8479A"}}},
	blood = {Name = "Blood Moon", Mut = "Cursed", Icon = img(109733557123474), Every = 15, Clock = 0, Tint = hex("FFB4B4"), Moon = true, Look = {"F5616B", "B01E34", "5A0C1E"},
		Rain = {Size = 0.9, Rate = 60, Speed = 5, Life = 4, Push = Vector3.new(0, 3, 0), Up = true, Color = hex("C8323E"), Plain = true}, Sound = {9116395089, 1, 0.6},
		Fall = {{0, 0, 0, 3, 3, 3, "8E1B2E"}, {0, 1.9, 0, 1.8, 1, 1.8, "C23044"}, {0, -1.9, 0, 1.8, 1, 1.8, "4A0E1C"}, {1.9, 0, 0, 1, 1.8, 1.8, "6E1526"}, {-1.9, 0, 0, 1, 1.8, 1.8, "6E1526"}}},
}
return E
