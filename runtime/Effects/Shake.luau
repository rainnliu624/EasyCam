--!strict
local Types = require(script.Parent.Parent.Types)

type Entry = { age: number, duration: number, intensity: number, seed: number }

local FREQUENCY = 15
local POSITION = 0.065 -- studs at intensity 1
local ROTATION = 0.9 -- degrees at intensity 1

local Shake = {}
Shake.__index = Shake

function Shake.new()
	return setmetatable({ active = {} :: { Entry }, count = 0 }, Shake)
end

export type Shake = typeof(Shake.new())

function Shake.Add(self: Shake, intensity: number, duration: number, limit: number)
	while #self.active >= limit do
		table.remove(self.active, 1)
	end
	self.count += 1
	table.insert(self.active, {
		age = 0,
		duration = duration,
		intensity = intensity,
		seed = self.count * 13.37 % 1000,
	})
end

function Shake.Step(self: Shake, dt: number, settings: Types.Settings): (Vector3, Vector3)
	local position, rotation = Vector3.zero, Vector3.zero
	if not settings.Shake.Enabled then
		table.clear(self.active)
	end
	for i = #self.active, 1, -1 do
		local entry = self.active[i]
		entry.age += dt
		if entry.age >= entry.duration then
			table.remove(self.active, i)
			continue
		end
		-- A short attack avoids a jump on the first frame; the decay avoids one on the last.
		local attack = math.min(entry.age / math.min(0.04, entry.duration * 0.2), 1)
		local strength = attack * (1 - entry.age / entry.duration) ^ 2 * entry.intensity
		local t = entry.age * FREQUENCY
		local x = math.noise(t, entry.seed, 1) * 2
		local y = math.noise(t, entry.seed, 7) * 2
		local z = math.noise(t, entry.seed, 19) * 2
		position += Vector3.new(x, y, z) * strength * POSITION
		rotation += Vector3.new(y, x, z * 0.65) * strength * ROTATION
	end
	return position, rotation
end

return Shake
