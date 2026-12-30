--!strict
-- Resolves the final camera position, effects included, against the world.
local Types = require(script.Parent.Types)

type CollisionSettings = typeof(({} :: Types.Settings).Collision)

local Collision = {}
Collision.__index = Collision

function Collision.new(character: Model)
	local probe = Instance.new("Part")
	probe.Name = "_EasyCamProbe"
	probe.Shape = Enum.PartType.Ball
	probe.Anchored = true
	probe.CanCollide, probe.CanTouch, probe.CanQuery = false, false, false
	probe.Transparency = 1
	probe.CastShadow = false

	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = { character, probe }
	ray.RespectCanCollide = true

	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { character, probe }
	overlap.RespectCanCollide = true
	overlap.MaxParts = 1

	probe.Parent = workspace
	return setmetatable({
		probe = probe,
		ray = ray,
		overlap = overlap,
		last = nil :: Vector3?,
		correction = Vector3.zero,
	}, Collision)
end

export type Collision = typeof(Collision.new(Instance.new("Model")))

function Collision.Sweep(self: Collision, from: Vector3, to: Vector3, radius: number, skin: number): Vector3
	local direction = to - from
	if direction.Magnitude < 0.0001 then
		return to
	end
	local hit = workspace:Spherecast(from, radius, direction, self.ray)
	return if hit then from + direction.Unit * math.max(0, hit.Distance - skin) else to
end

-- Spherecasts ignore parts they start inside, so overlaps need their own check.
function Collision.IsClear(self: Collision, position: Vector3, radius: number): boolean
	self.probe.Size = Vector3.one * radius * 2
	self.probe.Position = position
	return #workspace:GetPartsInPart(self.probe, self.overlap) == 0
end

function Collision.Reset(self: Collision)
	self.last, self.correction = nil, Vector3.zero
end

function Collision.Resolve(
	self: Collision,
	settings: CollisionSettings,
	anchor: Vector3,
	desired: Vector3,
	camera: Camera,
	dt: number
): Vector3
	if not settings.Enabled then
		self:Reset()
		return desired
	end
	if self.ray.CollisionGroup ~= settings.CollisionGroup then
		self.ray.CollisionGroup = settings.CollisionGroup
		self.overlap.CollisionGroup = settings.CollisionGroup
	end
	-- Enclose the near plane's corners, or wide screens would see through walls.
	local skin = settings.Skin
	local near = math.abs(camera.NearPlaneZ)
	local aspect = camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)
	local halfHeight = near * math.tan(math.rad(camera.FieldOfView) * 0.5)
	local corner = math.sqrt(near * near + halfHeight * halfHeight * (1 + aspect * aspect))
	local radius = math.max(settings.Radius, corner) + skin

	local last = self.last
	if last and (desired - last).Magnitude > settings.TeleportDistance then
		self:Reset()
		last = nil
	end
	local safe = self:Sweep(anchor, desired, radius, skin)
	if last and self:IsClear(last, radius) then
		safe = self:Sweep(last, safe, radius, skin)
	end
	if not self:IsClear(safe, radius) then
		-- Something moved into the camera. Fall back to the body, then to the last good spot.
		if self:IsClear(anchor, radius) then
			safe = anchor
		elseif last and self:IsClear(last, radius) then
			safe = last
		end
	end

	-- Retract at once, ease back out.
	local correction = safe - desired
	if correction.Magnitude >= self.correction.Magnitude then
		self.correction = correction
	else
		self.correction = self.correction:Lerp(correction, 1 - math.exp(-settings.RecoveryResponse * dt))
	end
	-- The eased path is swept too, so easing can never push back into a wall.
	local result = self:Sweep(safe, desired + self.correction, radius, skin)
	if not self:IsClear(result, radius) then
		result = safe
	end
	self.last = result
	return result
end

function Collision.Destroy(self: Collision)
	self.probe:Destroy()
end

return Collision
