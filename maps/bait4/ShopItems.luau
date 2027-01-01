-- Everything in the Robux shop.
-- Id = 0 means it isn't made on Roblox yet: players see SOON, and in Studio you can try it for free.
-- Make it at create.roblox.com (Monetization), then put its number here. Kind "product" = can be bought again, "pass" = forever.
-- Price is only shown until the Id is filled in. After that the real price comes from Roblox.
local function img(id) return "rbxassetid://" .. id end
return {
	Items = {
		rescue1 = {Kind = "product", Id = 0, Price = 29, Name = "Pet Rescue", Sub = "Saves 1 pet", Icon = img(78304869865198), Rescues = 1},
		rescue3 = {Kind = "product", Id = 0, Price = 69, Name = "3 Pet Rescues", Sub = "Guardian got you? The pet you carry goes home anyway!", Icon = img(78304869865198), Rescues = 3, Tag = "BEST VALUE"},
		potion = {Kind = "product", Id = 0, Price = 39, Name = "Sleep Potion", Sub = "Guardians nap 60s", Icon = img(73020269042037), Potion = 60},
		shield = {Kind = "product", Id = 0, Price = 25, Name = "Steal Shield", Sub = "No stealing, 10 min", Icon = img(106374404816658), Shield = 600},

		double = {Kind = "pass", Id = 0, Price = 199, Name = "2x Cash", Sub = "Your pets earn double, forever!", Icon = img(77689842675584), Flag = "double"},
		big = {Kind = "pass", Id = 0, Price = 149, Name = "Big Pen", Sub = "Holds 20 pets", Icon = img(125105480554989), Flag = "big"},
		fast = {Kind = "pass", Id = 0, Price = 99, Name = "Fast Feet", Sub = "Run faster, forever", Icon = img(124057758130514), Flag = "fast"},

		-- crates with baits. What is in them: the module Baits
		wood1 = {Kind = "crate", Cash = 500, Name = "Bait Crate", Crate = "wood", Amount = 1},
		wood3 = {Kind = "crate", Cash = 500, Name = "3 Bait Crates", Crate = "wood", Amount = 3},
		wood10 = {Kind = "crate", Cash = 500, Name = "10 Bait Crates", Crate = "wood", Amount = 10},
		gold1 = {Kind = "product", Id = 0, Price = 49, Count = 1, Name = "Golden Crate", Crate = "gold", Amount = 1},
		gold5 = {Kind = "product", Id = 0, Price = 199, Count = 5, Name = "5 Golden Crates", Crate = "gold", Amount = 5},
	},
	Tabs = {
		{Name = "Boosts", Icon = img(73020269042037), Big = "rescue3", Cards = {"rescue1", "potion", "shield"}},
		{Name = "Forever", Icon = img(77689842675584), Big = "double", Cards = {"big", "fast"}},
		{Name = "Baits", Icon = img(108533308198130), Crates = {"gold", "wood"}},
	},
}
