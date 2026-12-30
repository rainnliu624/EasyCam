--!strict
-- Slow rise and fall that also runs while idle.
local Types = require(script.Parent.Parent.Types)

local TAU = math.pi * 2
local PITCH_PER_STUD = 3 -- degrees of nod for each stud of rise

local Breathing = {}
Breathing.__index = Breathing

function Breathing.new()
	return setmetatable({ phase = 0, weight = 0 }, Breathing)
end

export type Breathing = typeof(Breathing.new())

function Breathing.Step(
	self: Breathing,
	dt: number,
	settings: Types.Settings,
	profile: Types.Profile
): (Vector3, Vector3)
	local target = if settings.Breathing.Enabled then 1 else 0
	self.weight += (target - self.weight) * (1 - math.exp(-settings.Smoothing.ProfileResponse * dt))
	self.phase = (self.phase + profile.BreathRate * TAU * dt) % TAU
	local breath = math.sin(self.phase) * profile.Breath * self.weight
	return Vector3.new(0, breath, 0), Vector3.new(breath * PITCH_PER_STUD, 0, 0)
end

return Breathing
