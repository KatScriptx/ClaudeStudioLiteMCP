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

		-- bait bought with cash
		berry1 = {Kind = "cash", Cash = 500, Name = "Berry Bait", Icon = img(93330456124994), Bait = "berry", Amount = 1},
		-- Golden Bait is random and costs Robux, so before it is sold the shop must also show a list with every pet's name and chance
		gold1 = {Kind = "product", Id = 0, Price = 0, Soon = true, Count = 1, Name = "Golden Bait", Icon = img(132278529227985), Bait = "gold", Amount = 1},
		gold5 = {Kind = "product", Id = 0, Price = 0, Soon = true, Count = 5, Name = "5 Golden Baits", Icon = img(132278529227985), Bait = "gold", Amount = 5},
	},
	Tabs = {
		{Name = "Boosts", Icon = img(73020269042037), Big = "rescue3", Cards = {"rescue1", "potion", "shield"}},
		{Name = "Forever", Icon = img(77689842675584), Big = "double", Cards = {"big", "fast"}},
		{Name = "Baits", Icon = img(93330456124994), Baits = {"gold", "berry"}},
	},
	-- the pets each bait can bring: {pet, chance in %, rarity, size of its picture (92 if left out)}. The chances of one bait add up to 100.
	-- Secret is the big black ??? one. Eat = seconds the pet stands still
	Baits = {
		gold = {Name = "Golden Bait", Icon = img(132278529227985), Buy = {"gold1", "gold5"}, Eat = 8,
			Pets = {{"Camel", 40, 3}, {"Walrus", 30, 4}, {"Flamingo", 19, 5}, {"Komodo Dragon", 9, 6}}, Secret = {"Moonfire Kitsune", 2, 7}},
		berry = {Name = "Berry Bait", Icon = img(93330456124994), Buy = {"berry1"}, Eat = 5,
			Pets = {{"Hedgehog", 45, 1}, {"Highland Cow", 30, 2}, {"Frog", 16, 3, 72}, {"Red Panda", 8.5, 4}}, Secret = {"Moonfire Kitsune", 0.5, 7}},
	},
}
