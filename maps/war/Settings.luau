-- Nations of Warfare: every number that changes how it feels. Change one, press Play, try it
return {
	-- moving, in studs per second
	Walk = 12, Run = 19, Crouch = 7, Prone = 3.5, Aim = 6.5, Mud = 0.6, Jump = 36,
	-- the rifle
	Magazine = 5, BoltTime = 1.05, ReloadTime = 2.7, Range = 1500,
	HeadDamage = 200, BodyDamage = 55, LimbDamage = 36, -- a soldier has 100 health
	HipSpread = 2.4, AimSpread = 0.03, -- degrees
	Sway = 0.42, CrouchSway = 0.6, ProneSway = 0.3, -- how much the sights drift when aiming, in degrees. Crouch and prone multiply it
	Kick = 3.1, AimKick = 2.2, -- how far the view jumps up, in degrees
	AimTime = 0.24, FieldOfView = 75, AimFieldOfView = 44,
	Look = 0.45, AimLook = 0.2, -- touch: degrees the view turns for each pixel you slide. The player can change it with - and +
	Sounds = { -- sound, volume, pitch
		shot = {"rbxassetid://103104730555203", 1, 1},
		bolt = {"rbxassetid://93265832279166", 0.8, 1},
		boltClose = {"rbxassetid://133390161654321", 0.8, 1},
		clip = {"rbxassetid://99473608044731", 0.8, 1},
		empty = {"rbxassetid://103900362811995", 0.7, 1},
		dirt = {"rbxassetid://9118598279", 0.8, 1},
		metal = {"rbxassetid://9125672726", 0.5, 1.3},
		hit = {"rbxasset://sounds/clickfast.wav", 0.7, 2},
		step = {"rbxasset://sounds/action_footsteps_plastic.mp3", 0.25, 0.8},
		mudStep = {"rbxassetid://17763013466", 0.5, 1},
	},
}
