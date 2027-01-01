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
	Sounds = {
		shot = {"rbxasset://sounds/Rocket shot.wav", 0.5, 2.6}, -- sound, volume, pitch
		bolt = {"rbxasset://sounds/switch.wav", 0.7, 0.8},
		boltClose = {"rbxasset://sounds/switch.wav", 0.8, 0.65},
		clip = {"rbxasset://sounds/clickfast.wav", 0.8, 0.7},
		empty = {"rbxasset://sounds/clickfast.wav", 0.6, 1.4},
		dirt = {"rbxasset://sounds/collide.wav", 0.5, 0.8},
		metal = {"rbxasset://sounds/collide.wav", 0.6, 1.6},
		hit = {"rbxasset://sounds/clickfast.wav", 0.7, 2},
		step = {"rbxasset://sounds/action_footsteps_plastic.mp3", 0.25, 0.8},
	},
}
