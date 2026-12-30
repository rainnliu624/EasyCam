--!strict
-- Owns mouse look and the camera while enabled. All per-frame work is in Render.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VRService = game:GetService("VRService")

local Collision = require(script.Parent.Collision)
local Effects = require(script.Parent.Effects)
local Ownership = require(script.Parent.Ownership)
local Rig = require(script.Parent.Rig)
local Types = require(script.Parent.Types)
local Zoom = require(script.Parent.Zoom)

local BINDING = "EasyCam"
local MAX_SPEED = 32 -- studs per second; keeps falls and flings from racing the bob
local MIN_DT = 1e-5

local Controller = {}
Controller.__index = Controller

local function construct(settings: Types.Settings, beforeRender: () -> ())
	return setmetatable({
		settings = settings,
		beforeRender = beforeRender,
		running = false,
		manualProfile = nil :: string?,
		ownership = Ownership.new(),
		zoom = Zoom.new(),
		effects = Effects.new(settings.Profiles.Walk),
		connections = {} :: { RBXScriptConnection },
		character = nil :: Model?,
		rig = nil :: Rig.Rig?,
		collision = nil :: Collision.Collision?,
		focused = true,
		menuOpen = false,
		mouse = Vector2.zero,
		yaw = 0,
		pitch = 0,
		viewYaw = 0,
		viewPitch = 0,
		height = 0,
		previous = {
			mouseBehavior = Enum.MouseBehavior.Default,
			mouseIcon = true,
			cameraMode = Enum.CameraMode.Classic,
		},
	}, Controller)
end

Controller.new = construct
export type Controller = typeof(construct({} :: any, {} :: any))

function Controller.Log(self: Controller, message: string)
	if self.settings.Debug then
		print(`[EasyCam] {message}`)
	end
end

function Controller.ClearEffects(self: Controller)
	self.effects = Effects.new(self:Profile(0))
end

-- Drops the current character and starts watching another.
function Controller.SetCharacter(self: Controller, character: Model?)
	if self.rig then
		self.rig:Destroy()
		self.rig = nil
	end
	if self.collision then
		self.collision:Destroy()
		self.collision = nil
	end
	self.character = character
	self.mouse = Vector2.zero
	self:ClearEffects()
end

function Controller.TryAttach(self: Controller)
	local rig = if self.character then Rig.TryNew(self.character) else nil
	if not rig then
		return
	end
	self.rig = rig
	self.collision = Collision.new(rig.character)
	self.height = rig.headHeight + self.settings.Camera.StandingEyeOffset
	local look = rig.root.CFrame.LookVector
	self.yaw = math.atan2(-look.X, -look.Z)
	self.pitch, self.viewYaw, self.viewPitch = 0, self.yaw, 0
	self:Log(`Attached to {rig.character.Name} ({rig.humanoid.RigType.Name})`)
end

function Controller.AcceptsLook(self: Controller): boolean
	return self.focused
		and not self.menuOpen
		and UserInputService:GetFocusedTextBox() == nil
		and self.rig ~= nil
		and self.rig:IsAlive()
end

function Controller.Profile(self: Controller, speed: number): Types.Profile
	local profiles, movement = self.settings.Profiles, self.settings.Movement
	if movement.AutoProfile then
		return if speed >= movement.SprintSpeedThreshold then profiles.Sprint else profiles.Walk
	end
	return profiles[self.manualProfile or "Walk"] or profiles.Walk
end

-- Applies mouse movement and smoothing. Returns the degrees turned this frame.
function Controller.Look(self: Controller, dt: number, mouse: Vector2): number
	local camera, smoothing = self.settings.Camera, self.settings.Smoothing
	-- Mouse movement is already a distance, so it is never scaled by dt.
	local turn = -mouse.X * camera.MouseSensitivity
	local limit = math.rad(camera.PitchLimit)
	self.yaw += math.rad(turn)
	self.pitch = math.clamp(self.pitch - math.rad(mouse.Y * camera.MouseSensitivity), -limit, limit)

	local blend = if smoothing.LookResponse <= 0 then 1 else 1 - math.exp(-smoothing.LookResponse * dt)
	local lag = math.rad(smoothing.MaxLookLag)
	local viewYaw = self.viewYaw + (self.yaw - self.viewYaw) * blend
	local viewPitch = self.viewPitch + (self.pitch - self.viewPitch) * blend
	self.viewYaw = self.yaw + math.clamp(viewYaw - self.yaw, -lag, lag)
	self.viewPitch = self.pitch + math.clamp(viewPitch - self.pitch, -lag, lag)

	-- Shift both angles together, so long sessions stay precise without a visible wrap.
	if math.abs(self.yaw) > math.pi * 100 then
		local wrap = math.floor(self.yaw / (math.pi * 2)) * math.pi * 2
		self.yaw -= wrap
		self.viewYaw -= wrap
	end
	return turn
end

function Controller.Render(self: Controller, dt: number)
	self.beforeRender()
	if not self.running then
		return -- beforeRender may have disabled the camera
	end
	if not self.rig then
		self:TryAttach()
	end
	local settings = self.settings
	local rig, collision = self.rig, self.collision
	local camera = self.ownership:Acquire(settings.Camera.FieldOfView, if rig then rig.humanoid else nil)
	local looking = self:AcceptsLook()
	UserInputService.MouseBehavior = if looking
		then Enum.MouseBehavior.LockCenter
		else Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = not looking
	local mouse = if looking then self.mouse else Vector2.zero
	self.mouse = Vector2.zero
	if not camera or not rig or not collision or not rig:IsAlive() then
		return
	end

	dt = math.max(dt, MIN_DT)
	local turn = self:Look(dt, mouse)
	local yawFrame = CFrame.Angles(0, self.viewYaw, 0)
	local orientation = yawFrame * CFrame.Angles(self.viewPitch, 0, 0)

	local humanoid, root = rig.humanoid, rig.root
	local velocity = root.AssemblyLinearVelocity
	local speed = Vector2.new(velocity.X, velocity.Z).Magnitude
	local moving = humanoid.FloorMaterial ~= Enum.Material.Air
		and humanoid.MoveDirection.Magnitude > 0.05
		and not humanoid.Sit
	local offset, rotation = self.effects:Step(dt, settings, self:Profile(speed), {
		speed = math.min(speed, MAX_SPEED),
		moving = moving,
		strafe = if moving then yawFrame:VectorToObjectSpace(humanoid.MoveDirection).X else 0,
		turn = turn,
	})

	local height = rig.headHeight + settings.Camera.StandingEyeOffset
	self.height += (height - self.height) * (1 - math.exp(-settings.Smoothing.HeightResponse * dt))
	local desired = root.Position + Vector3.new(0, self.height, 0) + orientation:VectorToWorldSpace(offset)
	local position = collision:Resolve(settings.Collision, root.Position, desired, camera, dt)
	camera.CFrame = CFrame.new(position) * orientation * CFrame.Angles(rotation.X, rotation.Y, rotation.Z)
	camera.Focus = CFrame.new(position + camera.CFrame.LookVector * 12)
	rig:KeepHidden()
end

function Controller.Shake(self: Controller, intensity: number, duration: number)
	if self.running and self.settings.Shake.Enabled then
		self.effects.shake:Add(intensity, duration, self.settings.Shake.MaxShakes)
	end
end

-- Returns false where the camera cannot work; Roblox's camera is then left alone.
function Controller.Enable(self: Controller): boolean
	if self.running then
		return true
	end
	if VRService.VREnabled or not UserInputService.MouseEnabled then
		warn("[EasyCam] Needs a mouse and does not support VR. Roblox's camera stays active.")
		return false
	end
	local player = Players.LocalPlayer
	self.running = true
	self.focused, self.menuOpen = true, GuiService.MenuIsOpen
	self.previous = {
		mouseBehavior = UserInputService.MouseBehavior,
		mouseIcon = UserInputService.MouseIconEnabled,
		cameraMode = player.CameraMode,
	}
	self.zoom:Save()
	player.CameraMode = Enum.CameraMode.LockFirstPerson
	self:SetCharacter(player.Character)

	local function on(signal: RBXScriptSignal, handler: (...any) -> ())
		table.insert(self.connections, signal:Connect(handler))
	end
	on(player.CharacterAdded, function(character)
		self:SetCharacter(character)
	end)
	on(player.CharacterRemoving, function(character)
		if character == self.character then
			self:SetCharacter(nil)
		end
	end)
	on(UserInputService.InputChanged, function(input: InputObject, processed: boolean)
		if
			not processed
			and input.UserInputType == Enum.UserInputType.MouseMovement
			and self:AcceptsLook()
		then
			self.mouse += Vector2.new(input.Delta.X, input.Delta.Y)
		end
	end)
	on(UserInputService.WindowFocusReleased, function()
		self.focused = false
	end)
	on(UserInputService.WindowFocused, function()
		self.focused = true
	end)
	on(GuiService.MenuOpened, function()
		self.menuOpen = true
	end)
	on(GuiService.MenuClosed, function()
		self.menuOpen = false
	end)
	RunService:BindToRenderStep(BINDING, Enum.RenderPriority.Camera.Value + 1, function(dt)
		self:Render(dt)
	end)
	self:Log("Enabled")
	return true
end

function Controller.Disable(self: Controller)
	if not self.running then
		return
	end
	self.running = false
	RunService:UnbindFromRenderStep(BINDING)
	for _, connection in self.connections do
		connection:Disconnect()
	end
	table.clear(self.connections)
	local player = Players.LocalPlayer
	local character = player.Character
	self.ownership:Release(if character then character:FindFirstChildOfClass("Humanoid") else nil)
	self:SetCharacter(nil)
	player.CameraMode = self.previous.cameraMode
	self.zoom:Restore(player)
	UserInputService.MouseBehavior = self.previous.mouseBehavior
	UserInputService.MouseIconEnabled = self.previous.mouseIcon
	self:Log("Disabled")
end

return Controller
