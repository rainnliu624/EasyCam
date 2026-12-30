--!strict
-- Takes over workspace.CurrentCamera and gives it back as it was.
local Ownership = {}
Ownership.__index = Ownership

type Saved = {
	camera: Camera,
	cameraType: Enum.CameraType,
	subject: Instance?,
	fieldOfView: number,
	fieldOfViewMode: Enum.FieldOfViewMode,
	cframe: CFrame,
	focus: CFrame,
}

function Ownership.new()
	return setmetatable({ saved = nil :: Saved? }, Ownership)
end

export type Ownership = typeof(Ownership.new())

-- Call every frame: CurrentCamera can be replaced at any time.
function Ownership.Acquire(self: Ownership, fieldOfView: number, humanoid: Humanoid?): Camera?
	local camera = workspace.CurrentCamera
	local saved = self.saved
	if not saved or saved.camera ~= camera then
		self:Release(humanoid)
		if camera then
			self.saved = {
				camera = camera,
				cameraType = camera.CameraType,
				subject = camera.CameraSubject,
				fieldOfView = camera.FieldOfView,
				fieldOfViewMode = camera.FieldOfViewMode,
				cframe = camera.CFrame,
				focus = camera.Focus,
			}
		end
	end
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfViewMode = Enum.FieldOfViewMode.Vertical
		camera.FieldOfView = fieldOfView
	end
	return camera
end

function Ownership.Release(self: Ownership, humanoid: Humanoid?)
	local saved = self.saved
	self.saved = nil
	if not saved then
		return
	end
	local camera = saved.camera
	camera.FieldOfViewMode = saved.fieldOfViewMode
	camera.FieldOfView = saved.fieldOfView
	-- The saved subject may belong to a character that has since respawned.
	if saved.subject and saved.subject:IsDescendantOf(workspace) then
		camera.CameraSubject = saved.subject :: any
	elseif humanoid and humanoid.Parent then
		camera.CameraSubject = humanoid
	end
	if saved.cameraType == Enum.CameraType.Scriptable then
		camera.CFrame, camera.Focus = saved.cframe, saved.focus
	end
	-- Otherwise keep the CFrame, so Roblox's camera carries on facing the same way.
	camera.CameraType = saved.cameraType
end

return Ownership
