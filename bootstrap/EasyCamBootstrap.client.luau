--!strict
-- Starts EasyCam when the player joins. Delete this script to start it yourself.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EasyCam = require(ReplicatedStorage:WaitForChild("EasyCam"))

if EasyCam:Get("Enabled") then
	EasyCam:Enable()
end
