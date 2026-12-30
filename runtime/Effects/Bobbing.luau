--!strict
-- Footstep motion. Cadence follows distance walked, not time, so it matches any speed.
local Types = require(script.Parent.Parent.Types)

local TAU = math.pi * 2
local FULL_SPEED = 7 -- studs per second at which the bob reaches full strength

local Bobbing = {}
Bobbing.__index = Bobbing

function Bobbing.new()
	return setmetatable({ phase = 0, weight = 0 }, Bobbing)
end

export type Bobbing = typeof(Bobbing.new())

-- Position is in studs and rotation in degrees, for every effect.
function Bobbing.Step(
	self: Bobbing,
	dt: number,
	settings: Types.Settings,
	profile: Types.Profile,
	motion: Types.Motion
): (Vector3, Vector3)
	local target = if motion.moving and settings.Bobbing.Enabled
		then math.clamp(motion.speed / FULL_SPEED, 0, 1)
		else 0
	self.weight += (target - self.weight) * (1 - math.exp(-settings.Smoothing.ProfileResponse * dt))
	if motion.moving then
		self.phase = (self.phase + motion.speed / profile.Stride * TAU * dt) % TAU
	end
	local phase, weight = self.phase, self.weight
	return Vector3.new(math.sin(phase) * profile.Side, -math.cos(phase * 2) * profile.Lift, 0) * weight,
		Vector3.new(math.sin(phase * 2) * profile.Pitch, 0, math.sin(phase) * profile.Roll) * weight
end

return Bobbing
