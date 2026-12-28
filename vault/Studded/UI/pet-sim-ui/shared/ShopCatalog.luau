-- ShopCatalog (ReplicatedStorage ModuleScript): one table both the shop client and ShopServer read.
-- Key = the shop button's "Buy" attribute. Fill Product (Developer Product id) or Pass (Game Pass id) from the
-- Creator Dashboard; 0 = not set up yet (the button flashes "Soon!").
-- Grant (products only, run on the server after payment): attribute name -> amount added. Passes set attribute
-- "Pass_<Key>" = true for the owner every join.
local C = {}

-- Robux developer products
C.ChronosEgg = { Product = 0, Grant = { ChronosEggs = 1 } }
C.Chronos1 = { Product = 0, Grant = { ChronosEggs = 1 } }
C.Chronos3 = { Product = 0, Grant = { ChronosEggs = 3 } }
C.Chronos10 = { Product = 0, Grant = { ChronosEggs = 10 } }
C.Gems_Handful = { Product = 0, Grant = { Gems = 100 } }
C.Gems_Pouch = { Product = 0, Grant = { Gems = 550 } }
C.Gems_Sack = { Product = 0, Grant = { Gems = 1200 } }
C.Gems_Chest = { Product = 0, Grant = { Gems = 2600 } }
C.Gems_Vault = { Product = 0, Grant = { Gems = 6000 } }
C.Gems_Mountain = { Product = 0, Grant = { Gems = 14000 } }

-- Game passes (owned forever)
C.MagicEggs = { Pass = 0 }
C.SecretHunter = { Pass = 0 }
C.Bundle_Starter = { Product = 0, Grant = { Gems = 500, ChronosEggs = 3 } }
C.Bundle_Hatcher = { Product = 0, Grant = { Gems = 2600, ChronosEggs = 10 } }
C.Bundle_Mega = { Product = 0, Grant = { Gems = 14000, ChronosEggs = 25 } } -- + VIP: give the pass in ShopServer or drop it from the text
C.Pass_VIP = { Pass = 0 }
C.Pass_Luck = { Pass = 0 }
C.Pass_Triple = { Pass = 0 }
C.Pass_Auto = { Pass = 0 }
C.Pass_Fast = { Pass = 0 }
C.Pass_Storage = { Pass = 0 }

-- ponytail: MagicEggsGift (gifting) and Egg_<id>_1/_3/_Auto (gem-priced hatching) have no backend yet; they show "Soon!".
-- Gifting = a product whose receipt grants the pass to a chosen player; hatching = a gem spend + pet roll on the server.
return C
