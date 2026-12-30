--!strict
export type Profile = {
	Stride: number,
	Side: number,
	Lift: number,
	Pitch: number,
	Roll: number,
	BreathRate: number,
	Breath: number,
}

export type Settings = {
	Enabled: boolean,
	Debug: boolean,
	Camera: {
		FieldOfView: number,
		MouseSensitivity: number,
		PitchLimit: number,
		StandingEyeOffset: number,
	},
	Smoothing: {
		LookResponse: number,
		MaxLookLag: number,
		HeightResponse: number,
		ProfileResponse: number,
	},
	Effects: { Scale: number, MaxPosition: number, MaxRotation: number },
	Tilt: {
		Enabled: boolean,
		StrafeRoll: number,
		TurnRoll: number,
		TurnInertia: number,
		Response: number,
	},
	Bobbing: { Enabled: boolean },
	Breathing: { Enabled: boolean },
	Shake: { Enabled: boolean, MaxShakes: number },
	Collision: {
		Enabled: boolean,
		Radius: number,
		Skin: number,
		RecoveryResponse: number,
		TeleportDistance: number,
		CollisionGroup: string,
	},
	Movement: { SprintSpeedThreshold: number, AutoProfile: boolean },
	Profiles: { [string]: Profile },
}

-- What the effects need to know about the character this frame.
export type Motion = {
	speed: number, -- horizontal studs per second
	moving: boolean, -- walking under its own power, not carried by a platform
	strafe: number, -- -1 left to 1 right, relative to the view
	turn: number, -- degrees turned this frame, positive to the left
}

return nil
