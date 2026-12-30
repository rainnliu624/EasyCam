local Root = game:GetService("ReplicatedStorage").EasyCam
local Config = require(Root.Config)
local Defaults = require(Root.Defaults)
local Effects = require(Root.Effects)

local WALK = { speed = 16, moving = true, strafe = 0, turn = 0 }
local IDLE = { speed = 0, moving = false, strafe = 0, turn = 0 }

local function run(effects, settings, motion, seconds, fps, profile)
	local position, rotation
	for _ = 1, math.round(seconds * fps) do
		position, rotation = effects:Step(1 / fps, settings, profile or settings.Profiles.Walk, motion)
	end
	return position, rotation
end

return {
	{
		"motion matches at 30, 60 and 240 FPS",
		function(t)
			local settings = Config.Copy(Defaults)
			local reference = run(Effects.new(settings.Profiles.Walk), settings, WALK, 5, 240)
			for _, fps in { 30, 60 } do
				local position = run(Effects.new(settings.Profiles.Walk), settings, WALK, 5, fps)
				t.near((position - reference).Magnitude, 0, 0.004, `{fps} FPS`)
			end
		end,
	},
	{
		"scale zero removes all cosmetic motion",
		function(t)
			local settings = Config.Copy(Defaults)
			settings.Effects.Scale = 0
			local effects = Effects.new(settings.Profiles.Walk)
			effects.shake:Add(2, 5, 12)
			local position, rotation =
				run(effects, settings, { speed = 30, moving = true, strafe = 1, turn = 20 }, 1, 60)
			t.equal(position, Vector3.zero)
			t.equal(rotation, Vector3.zero)
		end,
	},
	{
		"motion stays finite and bounded for ten minutes with constant shaking",
		function(t)
			local settings = Config.Copy(Defaults)
			local effects = Effects.new(settings.Profiles.Walk)
			for i = 1, 36000 do
				effects.shake:Add(2, 30, settings.Shake.MaxShakes)
				local position, rotation = effects:Step(
					1 / 60,
					settings,
					settings.Profiles.Sprint,
					{ speed = 32, moving = true, strafe = math.sin(i), turn = math.sin(i / 9) * 90 }
				)
				if not (position.Magnitude <= 0.1601 and rotation.Magnitude <= math.rad(2.201)) then
					error(`frame {i}: {position} {rotation}`)
				end
			end
			t.equal(#effects.shake.active, 12, "active shakes")
		end,
	},
	{
		"idle breathes without bobbing, and each switch works",
		function(t)
			local settings = Config.Copy(Defaults)
			local effects = Effects.new(settings.Profiles.Walk)
			run(effects, settings, WALK, 2, 60)
			run(effects, settings, IDLE, 3, 60)
			t.near(effects.bobbing.weight, 0, 0.001, "bob weight at idle")
			t.near(effects.breathing.weight, 1, 0.001, "breath weight at idle")
			settings.Breathing.Enabled, settings.Bobbing.Enabled, settings.Tilt.Enabled = false, false, false
			local position, rotation =
				run(effects, settings, { speed = 16, moving = true, strafe = 1, turn = 3 }, 4, 60)
			t.near(position.Magnitude, 0, 1e-6)
			t.near(rotation.Magnitude, 0, 1e-6)
		end,
	},
	{
		"profile changes ease in",
		function(t)
			local settings = Config.Copy(Defaults)
			local effects = Effects.new(settings.Profiles.Walk)
			effects:Step(1 / 60, settings, settings.Profiles.Sprint, WALK)
			t.ok(effects.profile.Stride > 7.5 and effects.profile.Stride < 8, "first frame snapped")
			run(effects, settings, WALK, 3, 60, settings.Profiles.Sprint)
			t.near(effects.profile.Stride, 9, 0.001)
		end,
	},
	{
		"a shake ends on time",
		function(t)
			local settings = Config.Copy(Defaults)
			local effects = Effects.new(settings.Profiles.Walk)
			effects.shake:Add(1, 0.5, 12)
			run(effects, settings, IDLE, 0.6, 60)
			t.equal(#effects.shake.active, 0)
		end,
	},
}
