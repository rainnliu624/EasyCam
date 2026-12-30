-- Runs every case module on the client during Play, one case at a time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EasyCam = require(ReplicatedStorage:WaitForChild("EasyCam"))
local player = game:GetService("Players").LocalPlayer

local t = {}
function t.equal(actual, expected, what)
	if actual ~= expected then
		error(`{what or "value"}: expected {expected}, got {actual}`, 2)
	end
end
function t.near(actual, expected, tolerance, what)
	if not (math.abs(actual - expected) <= tolerance) then
		error(`{what or "value"}: expected {expected} +/- {tolerance}, got {actual}`, 2)
	end
end
function t.ok(value, what)
	if not value then
		error(what or "expected a truthy value", 2)
	end
end
function t.throws(fn, pattern)
	local ok, message = pcall(fn)
	if ok then
		error("expected an error", 2)
	elseif not string.find(tostring(message), pattern, 1, true) then
		error(`expected an error containing "{pattern}", got "{message}"`, 2)
	end
end

local character = player.Character or player.CharacterAdded:Wait()
character:WaitForChild("Head")
task.wait(1)

local passed, failed = 0, 0
for _, name in { "Settings", "Effects", "Camera" } do
	for _, case in require(ReplicatedStorage.EasyCamTests:WaitForChild(name)) do
		EasyCam:Reset()
		EasyCam:Enable()
		local ok, message = xpcall(case[2], debug.traceback, t, EasyCam)
		if ok then
			passed += 1
			print(`[PASS] {name} > {case[1]}`)
		else
			failed += 1
			warn(`[FAIL] {name} > {case[1]}: {message}`)
		end
	end
end
EasyCam:Reset()
EasyCam:Enable()
print(`[SUMMARY] {passed} passed, {failed} failed`)
