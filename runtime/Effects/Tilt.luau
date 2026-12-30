--!strict
-- Leans into strafes and turns, and lets the view trail a fast turn slightly.
local Types = require(script.Parent.Parent.Types)

local FULL_TURN = 180 -- degrees per second that count as a full-strength turn
local MAX_TURN = 360

local Tilt = {}
Tilt.__index = Tilt

function Tilt.new()
	return setmetatable({ turnRate = 0, roll = 0, weight = 0 }, Tilt)
end

export type Tilt = typeof(Tilt.new())

function Tilt.Step(self: Tilt, dt: number, settings: Types.Settings, motion: Types.Motion): (Vector3, Vector3)
	local tilt = settings.Tilt
	local blend = 1 - math.exp(-tilt.Response * dt)
	self.weight += ((if tilt.Enabled then 1 else 0) - self.weight) * blend
	self.turnRate += (math.clamp(motion.turn / dt, -MAX_TURN, MAX_TURN) - self.turnRate) * blend
	local turn = math.clamp(self.turnRate / FULL_TURN, -1, 1)
	self.roll += (-motion.strafe * tilt.StrafeRoll - turn * tilt.TurnRoll - self.roll) * blend
	return Vector3.zero, Vector3.new(0, -turn * tilt.TurnInertia, self.roll) * self.weight
end

return Tilt
