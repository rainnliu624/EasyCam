--!strict
-- Every preset sets the same keys, so switching never leaves traces of the last one.
-- Sensitivity, Effects.Scale and collision are left alone: those belong to the
-- player or the map, and a preset must not undo someone's reduced-motion choice.
local Defaults = require(script.Parent.Defaults)

export type Preset = { Label: string, Description: string, Settings: any }

local presets: { [string]: Preset } = {
	Horror = {
		Label = "Immersive Horror",
		Description = "Narrow view, gentle breathing and noticeable movement.",
		-- EasyCam's defaults are this preset.
		Settings = {
			Camera = { FieldOfView = Defaults.Camera.FieldOfView },
			Smoothing = Defaults.Smoothing,
			Effects = {
				MaxPosition = Defaults.Effects.MaxPosition,
				MaxRotation = Defaults.Effects.MaxRotation,
			},
			Tilt = Defaults.Tilt,
			Bobbing = Defaults.Bobbing,
			Breathing = Defaults.Breathing,
			Profiles = Defaults.Profiles,
		},
	},
	Tactical = {
		Label = "Tactical FPS",
		Description = "Immediate look with restrained bob and roll.",
		Settings = {
			Camera = { FieldOfView = 75 },
			Smoothing = { LookResponse = 0, MaxLookLag = 0, HeightResponse = 16, ProfileResponse = 12 },
			Effects = { MaxPosition = 0.08, MaxRotation = 1.2 },
			Tilt = { Enabled = true, StrafeRoll = 0.25, TurnRoll = 0.1, TurnInertia = 0, Response = 16 },
			Bobbing = { Enabled = true },
			Breathing = { Enabled = true },
			Profiles = {
				Walk = {
					Stride = 7.5,
					Side = 0.01,
					Lift = 0.014,
					Pitch = 0.05,
					Roll = 0.04,
					BreathRate = 0.22,
					Breath = 0.004,
				},
				Sprint = {
					Stride = 9,
					Side = 0.018,
					Lift = 0.026,
					Pitch = 0.1,
					Roll = 0.08,
					BreathRate = 0.36,
					Breath = 0.007,
				},
			},
		},
	},
	Parkour = {
		Label = "Parkour Action",
		Description = "Wide view with expressive movement.",
		Settings = {
			Camera = { FieldOfView = 90 },
			Smoothing = { LookResponse = 90, MaxLookLag = 2, HeightResponse = 14, ProfileResponse = 9 },
			Effects = { MaxPosition = 0.24, MaxRotation = 3.5 },
			Tilt = { Enabled = true, StrafeRoll = 1.4, TurnRoll = 0.9, TurnInertia = 1, Response = 10 },
			Bobbing = { Enabled = true },
			Breathing = { Enabled = true },
			Profiles = {
				Walk = {
					Stride = 7.5,
					Side = 0.035,
					Lift = 0.048,
					Pitch = 0.2,
					Roll = 0.18,
					BreathRate = 0.28,
					Breath = 0.01,
				},
				Sprint = {
					Stride = 10,
					Side = 0.06,
					Lift = 0.085,
					Pitch = 0.38,
					Roll = 0.32,
					BreathRate = 0.5,
					Breath = 0.018,
				},
			},
		},
	},
	Exploration = {
		Label = "Exploration Cinematic",
		Description = "Soft look and very little distraction.",
		Settings = {
			Camera = { FieldOfView = 70 },
			Smoothing = { LookResponse = 40, MaxLookLag = 4, HeightResponse = 8, ProfileResponse = 5 },
			Effects = { MaxPosition = 0.1, MaxRotation = 1.5 },
			Tilt = { Enabled = true, StrafeRoll = 0.3, TurnRoll = 0.2, TurnInertia = 0.8, Response = 8 },
			Bobbing = { Enabled = true },
			Breathing = { Enabled = true },
			Profiles = {
				Walk = {
					Stride = 8,
					Side = 0.014,
					Lift = 0.02,
					Pitch = 0.07,
					Roll = 0.06,
					BreathRate = 0.2,
					Breath = 0.007,
				},
				Sprint = {
					Stride = 9.5,
					Side = 0.022,
					Lift = 0.034,
					Pitch = 0.13,
					Roll = 0.1,
					BreathRate = 0.34,
					Breath = 0.011,
				},
			},
		},
	},
}

return presets
