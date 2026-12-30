--!strict
-- Distances are studs, angles are degrees, responses are per second.
local Types = require(script.Parent.Types)

local Defaults: Types.Settings = {
	Enabled = true,
	Debug = false,
	Camera = {
		FieldOfView = 62,
		MouseSensitivity = 0.14, -- degrees per pixel of mouse movement
		PitchLimit = 82,
		StandingEyeOffset = 0.12, -- added to the rig's measured head height
	},
	Smoothing = {
		LookResponse = 70, -- 0 = immediate raw aim
		MaxLookLag = 3,
		HeightResponse = 11,
		ProfileResponse = 8,
	},
	Effects = {
		Scale = 1, -- 0 = no cosmetic motion
		MaxPosition = 0.16,
		MaxRotation = 2.2,
	},
	Tilt = {
		Enabled = true,
		StrafeRoll = 0.65,
		TurnRoll = 0.35,
		TurnInertia = 2,
		Response = 12,
	},
	Bobbing = { Enabled = true },
	Breathing = { Enabled = true },
	Shake = { Enabled = true, MaxShakes = 12 },
	Collision = {
		Enabled = true,
		Radius = 0.22, -- lower bound; grows to enclose the near plane
		Skin = 0.035,
		RecoveryResponse = 14,
		TeleportDistance = 10,
		CollisionGroup = "Default",
	},
	Movement = {
		SprintSpeedThreshold = 18,
		AutoProfile = true,
	},
	Profiles = {
		-- Stride is the studs travelled per full bob cycle (two steps).
		Walk = {
			Stride = 7.5,
			Side = 0.025,
			Lift = 0.035,
			Pitch = 0.14,
			Roll = 0.12,
			BreathRate = 0.24,
			Breath = 0.009,
		},
		Sprint = {
			Stride = 9,
			Side = 0.038,
			Lift = 0.055,
			Pitch = 0.23,
			Roll = 0.19,
			BreathRate = 0.43,
			Breath = 0.016,
		},
	},
}

local function freeze(value: any)
	for _, child in value do
		if type(child) == "table" then
			freeze(child)
		end
	end
	table.freeze(value)
end
freeze(Defaults)

return Defaults
