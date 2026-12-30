--!strict
-- Locking first person zooms Roblox's camera all the way in, and unlocking leaves it
-- there. This puts the player's own zoom distance back.
local DEFAULT_DISTANCE = 12.5 -- Roblox's starting zoom
local FIRST_PERSON = 1 -- closer than this, the player was already in first person
local SETTLE_TIME = 0.1

local Zoom = {}
Zoom.__index = Zoom

function Zoom.new()
	return setmetatable({
		distance = DEFAULT_DISTANCE,
		minimum = nil :: number?, -- the game's own limit, while ours stands in for it
	}, Zoom)
end

export type Zoom = typeof(Zoom.new())

function Zoom.Save(self: Zoom)
	if self.minimum then
		return -- still zooming back out, so the last saved distance is the real one
	end
	local camera = workspace.CurrentCamera
	-- Without a subject Roblox's camera has not started, and its distance means nothing.
	self.distance = if camera and camera.CameraSubject
		then (camera.CFrame.Position - camera.Focus.Position).Magnitude
		else DEFAULT_DISTANCE
end

function Zoom.Restore(self: Zoom, player: Player)
	if self.distance < FIRST_PERSON or self.minimum then
		return
	end
	-- Raising the minimum is the only public way to move Roblox's zoom.
	self.minimum = player.CameraMinZoomDistance
	player.CameraMinZoomDistance = math.min(self.distance, player.CameraMaxZoomDistance)
	task.delay(SETTLE_TIME, function()
		player.CameraMinZoomDistance = self.minimum :: number
		self.minimum = nil
	end)
end

return Zoom
