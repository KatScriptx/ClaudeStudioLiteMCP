-- The baits you keep forever. You get them from crates, use one at a time, and it lies under your trap.
-- 3 of the same make it level 2, 9 make it level 3. A number in {a, b, c} is for level 1, 2 and 3
local function img(id) return "rbxassetid://" .. id end
local B = {}
B.NEED = {1, 3, 9} -- how many of the same for each level
B.SPARE = {100, 250, 600, 1500, 5000, [7] = 20000} -- cash for one more of a bait that is already level 3, by rarity
B.Order = {"apple", "honey", "fish", "mushroom", "gold", "moon"}

-- Tier: 1 Common, 2 Rare, 3 Epic, 4 Golden, 5 Mythic, 7 Secret
-- Stop: seconds the pet stands still on the bait. Slow: how fast it runs (1 is normal). Wake: extra seconds before the guardian gets up
-- Quiet: how much noise the trap makes. Luck: how often the rarity is rolled, the best one counts. Visit: minutes between two Kitsunes, about
-- Model: blocks {x, y, z, width, height, depth, colour}, y is the bottom
B.List = {
	apple = {Name = "Apple", Tier = 1, Icon = img(99965089651229), Stop = {1, 1.5, 2},
		Text = function(b, l) return "Pets stop for " .. b.Stop[l] .. "s to eat" end,
		Model = {{0, 0, 0, 2.2, 0.4, 2.2, "B2182E"}, {0, 0.4, 0, 2.8, 1.7, 2.8, "DD3246"}, {0, 2.1, 0, 2, 0.4, 2, "DD3246"}, {0, 2.3, 0, 0.4, 0.9, 0.4, "7A4824"}, {0.7, 2.8, 0, 1.1, 0.3, 0.7, "55B42E"}}},
	honey = {Name = "Honey", Tier = 2, Icon = img(97684985095682), Slow = {0.7, 0.6, 0.5},
		Text = function(b, l) return "Sticky! Pets run " .. math.round((1 - b.Slow[l]) * 100) .. "% slower" end,
		Model = {{0, 0, 0, 2.6, 2, 2.6, "C9742F"}, {0, 2, 0, 2.8, 0.6, 2.8, "F2AE22"}, {1.1, 1.2, -1.2, 0.6, 0.9, 0.6, "F2AE22"}, {-0.8, 0.9, -1.2, 0.6, 1.2, 0.6, "F2AE22"}, {0, 2.6, 0, 2.4, 0.5, 2.4, "E6D3AE"}}},
	fish = {Name = "Fish", Tier = 3, Icon = img(122590756439787), Stop = {3, 4, 5}, Worlds = {Ice = true, Swamp = true}, Else = 1,
		Text = function(b, l) return "Ice and Swamp pets stop for " .. b.Stop[l] .. "s, others 1s" end,
		Model = {{0, 0.3, 0, 3, 1.4, 1.2, "3FA6E4"}, {0, 0.1, 0, 2.4, 0.5, 1, "BFE6F5"}, {1.9, 0.2, 0, 0.9, 1.8, 0.6, "1F73BE"}, {0, 1.6, 0, 1.2, 0.5, 0.5, "1F73BE"}, {-1, 1, 0, 0.5, 0.5, 1.3, "15151F"}}},
	mushroom = {Name = "Sleepy Mushroom", Short = "Mushroom", Tier = 4, Icon = img(105182443130055), Wake = {2, 3, 4}, Quiet = {0.7, 0.55, 0.4},
		Text = function(b, l) return "Guardians take " .. b.Wake[l] .. "s longer to wake up" end,
		Model = {{0, 0, 0, 1.2, 1.5, 1.2, "EADBBE"}, {0, 1.4, 0, 3.2, 0.8, 3.2, "6B50D6"}, {0, 2.2, 0, 2.2, 0.7, 2.2, "6B50D6"}, {0.5, 2.5, -0.4, 0.8, 0.5, 0.8, "CFC2F5"}, {-1.2, 1.7, 0.6, 0.8, 0.6, 0.8, "CFC2F5"}, {0.9, 1.7, -1.2, 0.7, 0.6, 0.7, "CFC2F5"}}},
	gold = {Name = "Golden Berry", Short = "Gold Berry", Tier = 5, Icon = img(132278529227985), Luck = {2, 3, 4},
		Text = function(_, l) return ({"Rarer pets show up near you", "Much rarer pets show up near you", "The rarest pets show up near you"})[l] end,
		Model = {{-0.8, 0, 0, 1.3, 1.3, 1.3, "F2B326"}, {0.8, 0, 0.2, 1.3, 1.3, 1.3, "E29A18"}, {0, 0, -0.9, 1.3, 1.3, 1.3, "F7C843"}, {0, 1.1, 0, 1.4, 1.3, 1.4, "F2B326"}, {0.6, 2.3, 0, 1.1, 0.3, 0.7, "2FA596"}, {-0.6, 2.3, 0, 1.1, 0.3, 0.7, "2FA596"}}},
	moon = {Name = "Moon Berry", Tier = 7, Icon = img(110134059766964), Stop = {2, 2.5, 3}, Visit = {10, 7, 5},
		Text = function(b, l) return "The Kitsune comes about every " .. b.Visit[l] .. " min" end,
		Model = {{0, 0, 0, 2.2, 0.4, 2.2, "1F1566"}, {0, 0.4, 0, 2.8, 1.7, 2.8, "3A2AA0"}, {0, 2.1, 0, 2, 0.4, 2, "3A2AA0"}, {0.1, 0.7, -1.2, 0.5, 1.1, 0.7, "8FDDE8"}, {0.5, 2.4, 0, 0.5, 0.8, 0.5, "2FB8A8"}, {-0.5, 2.4, 0, 0.5, 0.8, 0.5, "2FB8A8"}}},
}

-- {bait, chance in %}. The chances of one crate add up to 100. Secret is the big black ??? one
B.Crates = {
	wood = {Name = "Bait Crate", Icon = img(108533308198130), Cash = 500, Buy = {"wood1"}, Items = {{"apple", 50}, {"honey", 30}, {"fish", 15}, {"mushroom", 4.5}}, Secret = {"moon", 0.5}},
	gold = {Name = "Golden Crate", Icon = img(95221608586836), Buy = {"gold1", "gold5"}, Items = {{"honey", 45}, {"fish", 30}, {"mushroom", 16}, {"gold", 7}}, Secret = {"moon", 2}},
}

function B.Level(count)
	local level = 0
	for l, need in ipairs(B.NEED) do if (count or 0) >= need then level = l end end
	return level
end
return B
