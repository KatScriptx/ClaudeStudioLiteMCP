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
