--!strict
-- Reads, validates and writes settings by path. Every write is checked first, so a
-- failed call never leaves the live settings half changed.
local PhysicsService = game:GetService("PhysicsService")

local Defaults = require(script.Parent.Defaults)
local Schema = require(script.Parent.Schema)
local Types = require(script.Parent.Types)

type Settings = Types.Settings

local Config = {}

function Config.Copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, child in value do
		copy[key] = Config.Copy(child)
	end
	return copy
end

-- Returns the profile name and field name of a "Profiles.<name>.<field>" path.
local function profilePath(path: string): (string?, string?)
	return string.match(path, "^Profiles%.([^%.]+)%.([^%.]+)$")
end

function Config.Field(path: string): Schema.Field?
	local _, field = profilePath(path)
	return if field then Schema.ProfileByPath[field] else Schema.ByPath[path]
end

-- Returns the problem with one value, or nil when it is valid.
function Config.Check(path: string, value: any): string?
	local field = Config.Field(path)
	if not field then
		return `Unknown setting "{path}"`
	end
	if field.Kind == "boolean" then
		return if type(value) == "boolean" then nil else `{path} must be true or false, got {typeof(value)}`
	elseif field.Kind == "group" then
		if type(value) ~= "string" then
			return `{path} must be a collision group name, got {typeof(value)}`
		end
		-- Casting with an unregistered group errors every frame, so refuse it here.
		return if PhysicsService:IsCollisionGroupRegistered(value)
			then nil
			else `{path} "{value}" is not a registered collision group`
	end
	if type(value) ~= "number" or value ~= value then
		return `{path} must be a number, got {if value ~= value then "NaN" else typeof(value)}`
	end
	local low, high = field.Min :: number, field.Max :: number
	if value < low or value > high then
		return `{path} must be between {low} and {high}, got {value}`
	end
	if field.Integer and value % 1 ~= 0 then
		return `{path} must be a whole number, got {value}`
	end
	return nil
end

function Config.CheckProfileName(name: any): string?
	if type(name) ~= "string" or name == "" or string.find(name, ".", 1, true) then
		return "Profile names must be non-empty text without dots"
	end
	return nil
end

local function flattenInto(out: { [string]: any }, prefix: string, patch: any, shape: any): string?
	if type(patch) ~= "table" then
		return `{if prefix == "" then "Configuration" else prefix} must be a table, got {typeof(patch)}`
	end
	for key, value in patch do
		if type(key) ~= "string" then
			return `{if prefix == "" then "Configuration" else prefix} has a non-text key: {tostring(key)}`
		end
		local path = if prefix == "" then key else `{prefix}.{key}`
		local problem: string?
		if prefix == "Profiles" then
			problem = Config.CheckProfileName(key) or flattenInto(out, path, value, Defaults.Profiles.Walk)
		elseif type(shape[key]) == "table" then
			problem = flattenInto(out, path, value, shape[key])
		else
			problem = Config.Check(path, value)
			out[path] = value
		end
		if problem then
			return problem
		end
	end
	return nil
end

-- Turns a nested patch into { [path] = value }. The second result is the first problem found.
function Config.Flatten(patch: any): ({ [string]: any }, string?)
	local out = {}
	return out, flattenInto(out, "", patch, Defaults)
end

-- Returns the raw value at a path; nil when there is none.
function Config.Read(settings: Settings, path: string): any
	local value: any = settings
	for _, key in string.split(path, ".") do
		if type(value) ~= "table" then
			return nil
		end
		value = value[key]
	end
	return value
end

-- Writes one already validated value. New profiles start from Walk's defaults.
function Config.Write(settings: Settings, path: string, value: any)
	local name = profilePath(path)
	if name and not settings.Profiles[name] then
		settings.Profiles[name] = Config.Copy(Defaults.Profiles[name] or Defaults.Profiles.Walk)
	end
	local keys = string.split(path, ".")
	local target: any = settings
	for i = 1, #keys - 1 do
		target = target[keys[i]]
	end
	target[keys[#keys]] = value
end

return Config
