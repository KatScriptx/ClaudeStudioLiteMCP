-- Nations of Warfare: every number that changes how it feels. Change one, press Play, try it
return {
	Map = "Trench", -- "Trench", or "GrayRoom" to practice
	Start = "Town", -- where you start: "Town" or "Trench"
	-- moving, in studs per second
	Walk = 12, Run = 19, Crouch = 7, Prone = 3.5, Aim = 6.5, Mud = 0.6, Jump = 36,
	-- the rifle
	Magazine = 5, BoltTime = 1.05, ReloadTime = 2.7, Range = 1500,
	HeadDamage = 200, BodyDamage = 55, LimbDamage = 36, -- a soldier has 100 health
	HipSpread = 2.4, AimSpread = 0.03, -- degrees
	Sway = 0.42, CrouchSway = 0.6, ProneSway = 0.3, -- how much the sights drift when aiming, in degrees. Crouch and prone multiply it
	Kick = 3.1, AimKick = 2.2, -- how far the view jumps up, in degrees
	CamKick = 4.2, CamAimKick = 3.2, CamRoll = 2.2, CamStay = 0.25, -- the camera: degrees it snaps up, twists, and how much of that stays
	AimTime = 0.24, FieldOfView = 75, AimFieldOfView = 44,
	-- you
	Heal = 12, HealAfter = 8, -- health per second, and how long nobody may hit you first
	Scare = 1.6, -- how shaky your aim gets when a bullet passes close
	-- the enemy. Skill: 0.7 is easy, 1 is normal, 1.4 is scary good
	Enemy = {
		Skill = 1, Count = 1, First = 6, Respawn = 7,
		Damage = 50, Hit = 0.56, -- how often he hits someone who stands still close by
		HitMoving = 0.012, Warning = 45, -- how much harder you are to hit for each stud per second, and from how far his first shot is only a warning
		Walk = 7, Run = 15, Sight = 115, Hear = 220, -- Sight is short because of the fog
		LookTime = {0.9, 1.7}, AimTime = {0.8, 1.4}, HideTime = {1, 2.4}, ScaredTime = {1, 2.2}, -- seconds, from and to
		Bold = 0.3, -- how often he leaves his trench to come closer
		Brave = 0.35, -- how often he stays up after a shot
		-- the charge: he yells and runs at you with the bayonet
		Charge = 0.5, ChargeSpeed = 19.5, ChargeFrom = {12, 75}, ChargeRest = 16, Stab = 65, -- how often, how fast, from how far, seconds between two charges, damage
		Dodge = 0.8, DodgeAfter = {0.35, 0.8}, DodgeRest = {1.3, 2.8}, DodgeSpeed = 13, -- when you aim at him: how often he jumps aside, after how long, pause between two, speed
		HelmetDamage = 35, -- the first shot into his helmet knocks it off instead of killing him
		Patience = 9, -- after this many seconds in one place he comes around the side
		Lost = 7, -- after this long without seeing you he walks to where you were
	},
	-- the old town: who holds it. Skill and Damage are a bit lower than in the trench, because there are more of them
	Town = {
		Skill = 0.85, Damage = 40, Sight = 130, Hear = 85, -- Hear: who notices a shot, so the whole town doesn't come at once
		SniperSight = 190, SniperAim = {1.5, 2.3}, -- seconds you see the glint of his scope before he shoots
		Hunt = 40, -- seconds without a fight before somebody comes looking for you
	},
	-- the truck. Studs per second on a road, on grass and in mud
	Truck = {
		Speed = 62, Grass = 46, Mud = 27, Gas = 26, Brake = 48, Sea = -27,
		Homes = {{-292, 1155, -76}, {471, 231, -135}, {1508, 1650, 153}, {-484, -1138, -72}, {1088, -1680, 98}}, -- x, z and turn: at Millbrook, behind your trench, Port Ashford, Grauwald, Steinfels
		Return = 45, -- seconds alone before it is back at its place
	},
	-- the map: name, x, z, 1 is yours and -1 is theirs
	Map_Image = "rbxassetid://103947054933714",
	Places = {{"Millbrook", -500, 1150, -1}, {"Port Ashford", 1650, 1900, -1}, {"Fort Harrow", 900, 1050, 1}, {"Grauwald", -750, -1250, -1}, {"Steinfels", 1350, -1750, -1}, {"Fort Eisen", 250, -1150, -1}},
	Rain = 260, -- drops per second. Less is lighter for phones
	Look = 0.45, AimLook = 0.2, -- touch: degrees the view turns for each pixel you slide. The player can change it with - and +
	Sounds = { -- sound, volume, pitch
		idle = {"rbxassetid://77366972374862", 0.5, 0.9}, engine = {"rbxassetid://101732134099789", 0.55, 0.9},
		horn = {"rbxassetid://6469362005", 0.9, 0.9}, paper = {"rbxassetid://9118835414", 0.7, 1},
		bell = {"rbxassetid://9113804189", 1.4, 0.9},
		shot = {"rbxassetid://103104730555203", 1, 1},
		bolt = {"rbxassetid://93265832279166", 0.8, 1},
		boltClose = {"rbxassetid://133390161654321", 0.8, 1},
		clip = {"rbxassetid://99473608044731", 0.8, 1},
		empty = {"rbxassetid://103900362811995", 0.7, 1},
		dirt = {"rbxassetid://9118598279", 0.8, 1},
		metal = {"rbxassetid://9125672726", 0.5, 1.3},
		hit = {"rbxasset://sounds/clickfast.wav", 0.7, 2},
		step = {"rbxasset://sounds/action_footsteps_plastic.mp3", 0.25, 0.8},
		crack = {"rbxassetid://97101828268236", 1, 1},
		thud = {"rbxassetid://111824338056647", 0.9, 1},
		hurt = {"rbxassetid://118658960190821", 0.9, 1},
		heart = {"rbxassetid://135454814111440", 0.8, 1},
		rain = {"rbxassetid://5911952995", 0.35, 1},
		thunder = {"rbxassetid://136909414800877", 0.9, 1},
		guns = {"rbxassetid://9113169432", 0.6, 1},
		yell = {"rbxassetid://80448132497117", 1.6, 0.95},
		stab = {"rbxassetid://108673879396403", 1, 0.9},
		breath = {"rbxassetid://6814463121", 0.6, 1},
		ring = {"rbxassetid://18939003571", 0.35, 1},
		mudStep = {"rbxassetid://17763013466", 0.5, 1},
	},
}
