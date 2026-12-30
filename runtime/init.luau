--!strict
-- EasyCam: a configurable first-person camera. Client only.
--
--   local EasyCam = require(game.ReplicatedStorage.EasyCam)
--   EasyCam:SetPreset("Parkour")
--   EasyCam:Tween("Camera.FieldOfView", 80, 0.5)
--
-- Every client script that requires this module shares one camera.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

assert(RunService:IsClient(), "[EasyCam] can only be used from client scripts")
if not game:IsLoaded() then
	game.Loaded:Wait() -- child modules and EasyCamConfig may still be replicating
end

local Config = require(script.Config)
local Controller = require(script.Controller)
local Defaults = require(script.Defaults)
local Presets = require(script.Presets)
local Types = require(script.Types)

export type Settings = Types.Settings
export type Profile = Types.Profile

type Tween = { from: number, to: number, startedAt: number, duration: number, whole: boolean }

local MAX_SHAKE_INTENSITY = 2
local MAX_SHAKE_DURATION = 30

local EasyCam = { Version = "0.1.0" }

local function fail(message: string): never
	error(`[EasyCam] {message}`, 3)
end

local function apply(settings: Settings, values: { [string]: any })
	for path, value in values do
		Config.Write(settings, path, value)
	end
end

-- The project's own settings live beside this module, so replacing EasyCam with a
-- newer version never touches them.
local function loadProjectSettings(): Settings
	local settings: Settings = Config.Copy(Defaults)
	local module = script.Parent and script.Parent:FindFirstChild("EasyCamConfig")
	if module and module:IsA("ModuleScript") then
		local ok, patch = pcall(require, module)
		if not ok then
			warn(`[EasyCam] EasyCamConfig failed to load, using defaults: {patch}`)
			return settings
		end
		local values, problem = Config.Flatten(patch)
		if problem then
			warn(`[EasyCam] EasyCamConfig is invalid, using defaults: {problem}`)
			return settings
		end
		apply(settings, values)
	end
	return settings
end

local project = loadProjectSettings()
local live: Settings = Config.Copy(project)
local tweens: { [string]: Tween } = {}

-- Tweens have no loop of their own: they are brought up to date whenever the camera
-- renders or a setting is read, so they also finish while the camera is disabled.
local function updateTweens()
	local now = os.clock()
	for path, tween in tweens do
		local t = (now - tween.startedAt) / tween.duration
		if t >= 1 then
			tweens[path] = nil
			Config.Write(live, path, tween.to)
		else
			local eased = TweenService:GetValue(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			local value = tween.from + (tween.to - tween.from) * eased
			Config.Write(live, path, if tween.whole then math.round(value) else value)
		end
	end
end

local controller = Controller.new(live, updateTweens)

local function commit(values: { [string]: any })
	updateTweens()
	for path in values do
		tweens[path] = nil
	end
	apply(live, values)
	if values.Enabled == true then
		live.Enabled = controller:Enable()
	elseif values.Enabled == false then
		controller:Disable()
	end
end

local function problemWith(path: any): string?
	if type(path) ~= "string" then
		return `Setting path must be text, got {typeof(path)}`
	end
	local name = string.match(path, "^Profiles%.([^%.]+)")
	if name and not live.Profiles[name] then
		return `Unknown profile "{name}". Create it with RegisterProfile first`
	end
	return nil
end

local function checkValue(path: any, value: any): string?
	local problem = problemWith(path)
	if problem then
		return problem
	end
	if type(Config.Read(live, path)) == "table" then
		return `"{path}" is a group of settings. Use Configure to change several at once`
	end
	return Config.Check(path, value)
end

-- Takes over the camera. Returns false on devices EasyCam does not support.
function EasyCam.Enable(_self: any): boolean
	commit({ Enabled = true })
	return live.Enabled
end

-- Gives the camera and mouse back to Roblox. Settings are kept.
function EasyCam.Disable(_self: any)
	commit({ Enabled = false })
end

-- Reads a setting, a group such as "Camera", or everything when no path is given.
function EasyCam.Get(_self: any, path: string?): any
	updateTweens()
	if path == nil then
		return Config.Copy(live)
	end
	local value = if type(path) == "string" then Config.Read(live, path) else nil
	if value == nil then
		fail(problemWith(path) or `Unknown setting "{path}"`)
	end
	return Config.Copy(value)
end

function EasyCam.Set(_self: any, path: string, value: any)
	local problem = checkValue(path, value)
	if problem then
		fail(problem)
	end
	commit({ [path] = value })
end

-- Applies a partial configuration. Nothing changes if any part of it is invalid.
function EasyCam.Configure(_self: any, patch: any)
	local values, problem = Config.Flatten(patch)
	if problem then
		fail(problem)
	end
	commit(values)
end

-- Eases a number to a new value. A new tween or Set on the same path replaces it.
function EasyCam.Tween(_self: any, path: string, value: number, duration: number)
	local problem = checkValue(path, value)
	if problem then
		fail(problem)
	end
	if type(value) ~= "number" then
		fail(`Only numbers can be tweened, and {path} is not one`)
	end
	if type(duration) ~= "number" or not (duration >= 0 and duration < math.huge) then
		fail(`Tween duration must be 0 seconds or more, got {duration}`)
	end
	if duration == 0 then
		commit({ [path] = value })
		return
	end
	updateTweens()
	tweens[path] = {
		from = Config.Read(live, path),
		to = value,
		startedAt = os.clock(),
		duration = duration,
		whole = (Config.Field(path) :: any).Integer == true,
	}
end

function EasyCam.SetPreset(_self: any, name: string)
	local preset = Presets[name]
	if not preset then
		local names = {}
		for known in Presets do
			table.insert(names, known)
		end
		table.sort(names)
		fail(`Unknown preset "{name}". Choose from {table.concat(names, ", ")}`)
	end
	local values = Config.Flatten(preset.Settings)
	commit(values)
end

-- Creates or replaces a profile. Fields left out use Walk's defaults.
function EasyCam.RegisterProfile(_self: any, name: string, patch: any)
	local problem = Config.CheckProfileName(name)
	if problem then
		fail(problem)
	end
	local _, invalid = Config.Flatten({ Profiles = { [name] = patch } })
	if invalid then
		fail(invalid)
	end
	local profile: any = Config.Copy(Defaults.Profiles.Walk)
	for field, value in patch do
		profile[field] = value
	end
	local values = {}
	for field, value in profile do
		values[`Profiles.{name}.{field}`] = value
	end
	commit(values)
end

-- Uses one profile until SetAutoProfile(true).
function EasyCam.SetProfile(_self: any, name: string)
	if type(name) ~= "string" or not live.Profiles[name] then
		fail(`Unknown profile "{name}". Create it with RegisterProfile first`)
	end
	controller.manualProfile = name
	commit({ ["Movement.AutoProfile"] = false })
end

-- Turns Walk/Sprint selection by speed on or off.
function EasyCam.SetAutoProfile(_self: any, enabled: boolean)
	local problem = Config.Check("Movement.AutoProfile", enabled)
	if problem then
		fail(problem)
	end
	commit({ ["Movement.AutoProfile"] = enabled })
end

-- Intensity is 0 to 2 and duration is seconds. Ignored while the camera is disabled.
function EasyCam.Shake(_self: any, intensity: number, duration: number)
	if type(intensity) ~= "number" or not (intensity >= 0 and intensity <= MAX_SHAKE_INTENSITY) then
		fail(`Shake intensity must be between 0 and {MAX_SHAKE_INTENSITY}, got {intensity}`)
	end
	if type(duration) ~= "number" or not (duration > 0 and duration <= MAX_SHAKE_DURATION) then
		fail(`Shake duration must be above 0 and at most {MAX_SHAKE_DURATION} seconds, got {duration}`)
	end
	controller:Shake(intensity, duration)
end

-- Returns to the project's settings (EasyCamConfig, or the defaults) and clears tweens,
-- shakes and custom profiles. The camera stays enabled or disabled as it was.
function EasyCam.Reset(_self: any)
	table.clear(tweens)
	local fresh: any, target: any = Config.Copy(project), live
	fresh.Enabled = live.Enabled
	for key, value in fresh do
		target[key] = value
	end
	controller.manualProfile = nil
	controller:ClearEffects()
end

-- Releases everything EasyCam holds. Enable starts it again with the project's settings.
function EasyCam.Destroy(self: any)
	EasyCam.Disable(self)
	EasyCam.Reset(self)
end

return table.freeze(EasyCam)
