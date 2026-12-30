local Root = game:GetService("ReplicatedStorage").EasyCam
local Config = require(Root.Config)
local Defaults = require(Root.Defaults)
local Presets = require(Root.Presets)
local Schema = require(Root.Schema)

local function count(map)
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

return {
	{
		"schema describes every default, and every default is valid",
		function(t)
			local values, problem = Config.Flatten(Defaults)
			t.equal(problem, nil, "problem")
			t.equal(count(values), #Schema.Fields + 2 * #Schema.ProfileFields, "setting count")
		end,
	},
	{
		"defaults are frozen all the way down",
		function(t)
			t.ok(table.isfrozen(Defaults) and table.isfrozen(Defaults.Profiles.Walk))
		end,
	},
	{
		"project config is applied over the defaults",
		function(t, EasyCam)
			t.equal(EasyCam:Get("Smoothing.HeightResponse"), 12)
			t.equal(EasyCam:Get("Smoothing.LookResponse"), 70)
		end,
	},
	{
		"Get returns copies",
		function(t, EasyCam)
			EasyCam:Get("Camera").FieldOfView = 5
			EasyCam:Get("Profiles").Walk.Stride = 5
			t.equal(EasyCam:Get("Camera.FieldOfView"), 62)
			t.equal(EasyCam:Get("Profiles.Walk.Stride"), 7.5)
		end,
	},
	{
		"bad values are refused with a useful message",
		function(t, EasyCam)
			local function set(path, value, message)
				t.throws(function()
					EasyCam:Set(path, value)
				end, message)
			end
			set("Camera.Fov", 70, 'Unknown setting "Camera.Fov"')
			set("Camera.FieldOfView", 500, "between 30 and 120, got 500")
			set("Camera.FieldOfView", 0 / 0, "got NaN")
			set("Camera.FieldOfView", "70", "must be a number, got string")
			set("Bobbing.Enabled", 1, "true or false")
			set("Shake.MaxShakes", 2.5, "whole number")
			set("Collision.CollisionGroup", "Nope", "not a registered collision group")
			set("Camera", {}, "Use Configure")
			set("Profiles.Ghost.Roll", 1, 'Unknown profile "Ghost"')
			set(nil, 1, "must be text")
			t.throws(function()
				EasyCam:Get("Nope")
			end, 'Unknown setting "Nope"')
			t.throws(function()
				EasyCam:SetPreset("Nope")
			end, "Exploration, Horror, Parkour, Tactical")
			t.throws(function()
				EasyCam:SetProfile("Nope")
			end, "Unknown profile")
			t.throws(function()
				EasyCam:Shake(5, 1)
			end, "between 0 and 2")
			t.throws(function()
				EasyCam:Shake(1, 0 / 0)
			end, "duration")
			t.throws(function()
				EasyCam:Tween("Bobbing.Enabled", false, 1)
			end, "Only numbers")
			t.throws(function()
				EasyCam:RegisterProfile("A.B", {})
			end, "without dots")
		end,
	},
	{
		"Configure is all or nothing",
		function(t, EasyCam)
			t.throws(function()
				EasyCam:Configure({ Camera = { FieldOfView = 90 }, Tilt = { Response = -1 } })
			end, "Tilt.Response")
			t.equal(EasyCam:Get("Camera.FieldOfView"), 62)
			EasyCam:Configure({ Camera = { FieldOfView = 90 }, Profiles = { Limp = { Roll = 1 } } })
			t.equal(EasyCam:Get("Camera.FieldOfView"), 90)
			t.equal(EasyCam:Get("Camera.PitchLimit"), 82, "untouched sibling")
			t.equal(EasyCam:Get("Profiles.Limp.Stride"), 7.5, "inherited from Walk")
		end,
	},
	{
		"presets are valid, set the same keys and keep player choices",
		function(t, EasyCam)
			local expected = count((Config.Flatten(Presets.Horror.Settings)))
			EasyCam:Set("Effects.Scale", 0.2)
			EasyCam:Set("Camera.MouseSensitivity", 0.3)
			for name, preset in Presets do
				local values, problem = Config.Flatten(preset.Settings)
				t.equal(problem, nil, name)
				t.equal(count(values), expected, name)
				EasyCam:SetPreset(name)
				t.equal(EasyCam:Get("Camera.FieldOfView"), preset.Settings.Camera.FieldOfView)
				t.equal(EasyCam:Get("Effects.Scale"), 0.2)
				t.equal(EasyCam:Get("Camera.MouseSensitivity"), 0.3)
			end
		end,
	},
	{
		"RegisterProfile replaces rather than merges, and Reset removes it",
		function(t, EasyCam)
			EasyCam:RegisterProfile("Exhausted", { Roll = 0.3 })
			EasyCam:RegisterProfile("Exhausted", { Breath = 0.025 })
			t.equal(EasyCam:Get("Profiles.Exhausted.Roll"), 0.12)
			t.equal(EasyCam:Get("Profiles.Exhausted.Breath"), 0.025)
			EasyCam:SetProfile("Exhausted")
			t.equal(EasyCam:Get("Movement.AutoProfile"), false)
			EasyCam:Reset()
			t.equal(EasyCam:Get("Movement.AutoProfile"), true)
			t.equal(EasyCam:Get("Profiles").Exhausted, nil)
		end,
	},
	{
		"tweens progress, finish, get replaced and get cancelled",
		function(t, EasyCam)
			local startedAt = os.clock()
			EasyCam:Tween("Effects.Scale", 0, 1)
			for _ = 1, 5 do
				task.wait(0.1)
				local value = EasyCam:Get("Effects.Scale")
				local elapsed = math.min(os.clock() - startedAt, 1)
				t.near(value, 0.5 + 0.5 * math.cos(elapsed * math.pi), 0.02, `after {elapsed}s`)
			end
			EasyCam:Tween("Effects.Scale", 0.8, 0.1)
			task.wait(0.2)
			t.equal(EasyCam:Get("Effects.Scale"), 0.8)
			EasyCam:Tween("Camera.FieldOfView", 100, 0.2)
			EasyCam:Set("Camera.FieldOfView", 50)
			task.wait(0.3)
			t.equal(EasyCam:Get("Camera.FieldOfView"), 50)
			EasyCam:Disable()
			EasyCam:Tween("Camera.FieldOfView", 70, 0.1)
			task.wait(0.2)
			t.equal(EasyCam:Get("Camera.FieldOfView"), 70, "while disabled")
		end,
	},
}
