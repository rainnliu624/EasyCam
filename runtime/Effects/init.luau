--!strict
-- Adds up the cosmetic layers, then bounds and scales the total.
local Bobbing = require(script.Bobbing)
local Breathing = require(script.Breathing)
local Shake = require(script.Shake)
local Tilt = require(script.Tilt)
local Types = require(script.Parent.Types)

local Effects = {}
Effects.__index = Effects

local function limit(value: Vector3, maximum: number): Vector3
	return if value.Magnitude > maximum then value.Unit * maximum else value
end

function Effects.new(profile: Types.Profile)
	return setmetatable({
		bobbing = Bobbing.new(),
		breathing = Breathing.new(),
		tilt = Tilt.new(),
		shake = Shake.new(),
		profile = table.clone(profile), -- eased copy, so profile changes never snap
	}, Effects)
end

export type Effects = typeof(Effects.new({} :: Types.Profile))

-- Returns an offset in studs and a rotation in radians.
function Effects.Step(
	self: Effects,
	dt: number,
	settings: Types.Settings,
	target: Types.Profile,
	motion: Types.Motion
): (Vector3, Vector3)
	local blend = 1 - math.exp(-settings.Smoothing.ProfileResponse * dt)
	local profile: any = self.profile
	for key, value in target :: any do
		profile[key] += (value - profile[key]) * blend
	end
	local bobPosition, bobRotation = self.bobbing:Step(dt, settings, profile, motion)
	local breathPosition, breathRotation = self.breathing:Step(dt, settings, profile)
	local tiltPosition, tiltRotation = self.tilt:Step(dt, settings, motion)
	local shakePosition, shakeRotation = self.shake:Step(dt, settings)
	local limits = settings.Effects
	local position = limit(bobPosition + breathPosition + tiltPosition + shakePosition, limits.MaxPosition)
	local rotation = limit(bobRotation + breathRotation + tiltRotation + shakeRotation, limits.MaxRotation)
	return position * limits.Scale, rotation * math.rad(1) * limits.Scale
end

return Effects
