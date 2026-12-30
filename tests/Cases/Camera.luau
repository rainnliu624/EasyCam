local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Root = game:GetService("ReplicatedStorage").EasyCam
local Collision = require(Root.Collision)
local Config = require(Root.Config)
local Controller = require(Root.Controller)
local Defaults = require(Root.Defaults)

local player = Players.LocalPlayer

local function frames(n)
	for _ = 1, n do
		RunService.PreRender:Wait()
	end
	RunService.Heartbeat:Wait()
end

local function probes()
	local n = 0
	for _, child in workspace:GetChildren() do
		if child.Name == "_EasyCamProbe" then
			n += 1
		end
	end
	return n
end

-- Measured in the render step that placed the camera, before physics moves the body on.
local function eyeError()
	local thread = coroutine.running()
	RunService:BindToRenderStep("EasyCamTestMeasure", Enum.RenderPriority.Last.Value, function()
		RunService:UnbindFromRenderStep("EasyCamTestMeasure")
		task.spawn(thread)
	end)
	coroutine.yield()
	local character = player.Character
	local eye = character.HumanoidRootPart.Position + Vector3.new(0, 1.6, 0)
	return (workspace.CurrentCamera.CFrame.Position - eye).Magnitude
end

return {
	{
		"enabled camera sits at the eyes and hides the body",
		function(t)
			frames(5)
			t.equal(workspace.CurrentCamera.CameraType, Enum.CameraType.Scriptable)
			t.near(workspace.CurrentCamera.FieldOfView, 62, 0.01)
			t.near(eyeError(), 0, 0.5, "distance from eyes")
			t.equal(player.Character.Head.LocalTransparencyModifier, 1)
		end,
	},
	{
		"settings reach the live camera",
		function(t, EasyCam)
			EasyCam:Set("Camera.FieldOfView", 90)
			frames(3)
			t.near(workspace.CurrentCamera.FieldOfView, 90, 0.01)
			local before = workspace.CurrentCamera.CFrame.Y
			EasyCam:Set("Camera.StandingEyeOffset", 1)
			task.wait(1)
			t.near(workspace.CurrentCamera.CFrame.Y - before, 0.88, 0.05, "eye offset")
		end,
	},
	{
		"disable restores everything, however often it is toggled",
		function(t, EasyCam)
			EasyCam:Disable()
			frames(3)
			local camera = workspace.CurrentCamera
			local before =
				{ camera.CameraType, camera.FieldOfView, player.CameraMode, UserInputService.MouseBehavior }
			for _ = 1, 20 do
				EasyCam:Enable()
				EasyCam:Enable()
				frames(1)
				t.equal(probes(), 1, "probes while enabled")
				EasyCam:Disable()
				EasyCam:Disable()
			end
			t.equal(camera.CameraType, before[1])
			t.near(camera.FieldOfView, before[2], 0.01)
			t.equal(player.CameraMode, before[3])
			t.equal(UserInputService.MouseBehavior, before[4])
			t.equal(probes(), 0, "probes left behind")
			t.equal(EasyCam:Get("Enabled"), false)
			local moved = CFrame.new(0, 50, 0)
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = moved
			frames(3)
			t.equal(camera.CFrame, moved, "camera still driven after Disable")
			camera.CameraType = before[1]
		end,
	},
	{
		"the body returns after Disable, and held tools stay visible",
		function(t, EasyCam)
			local tool, handle = Instance.new("Tool"), Instance.new("Part")
			handle.Name, handle.Parent, tool.Parent = "Handle", tool, player.Character
			frames(5)
			t.equal(handle.LocalTransparencyModifier, 0, "tool while enabled")
			t.equal(player.Character.Head.LocalTransparencyModifier, 1, "head while enabled")
			tool:Destroy()
			EasyCam:Disable()
			task.wait(0.5)
			t.equal(player.Character.Head.LocalTransparencyModifier, 0, "head after Disable")
			t.equal(workspace.CurrentCamera.CameraSubject, player.Character.Humanoid, "subject")
			t.ok(eyeError() > 3, "still zoomed into first person")
			t.equal(player.CameraMinZoomDistance, 0.5, "zoom limit")
			for _ = 1, 5 do
				EasyCam:Enable()
				EasyCam:Disable()
			end
			task.wait(0.5)
			t.ok(eyeError() > 3, "zoom lost after rapid toggling")
			t.equal(player.CameraMinZoomDistance, 0.5, "zoom limit after rapid toggling")
		end,
	},
	{
		"a replaced CurrentCamera is picked up",
		function(t)
			local old = workspace.CurrentCamera
			local new = Instance.new("Camera")
			new.Parent = workspace
			-- selene: allow(incorrect_standard_library_use)
			workspace.CurrentCamera = new
			frames(4)
			t.equal(new.CameraType, Enum.CameraType.Scriptable)
			t.near(new.FieldOfView, 62, 0.01)
			t.near(eyeError(), 0, 0.5)
			t.ok(old.CameraType ~= Enum.CameraType.Scriptable, "old camera was not released")
		end,
	},
	{
		"mouse look is exact, limited and stable",
		function(t)
			local settings = Config.Copy(Defaults)
			local controller = Controller.new(settings, function() end)
			for _ = 1, 100 do
				controller:Look(1 / 60, Vector2.new(10, 0))
			end
			for _ = 1, 60 do
				controller:Look(1 / 60, Vector2.zero)
			end
			t.near(math.deg(controller.viewYaw), -140, 0.01, "yaw after 1000 px")
			controller:Look(1 / 60, Vector2.new(0, -1e6))
			t.near(math.deg(controller.pitch), 82, 0.01, "pitch limit")
			t.ok(math.deg(controller.pitch - controller.viewPitch) <= 3.001, "lag above the cap")
			for _ = 1, 5000 do
				controller:Look(1 / 60, Vector2.new(4000, 0))
				t.ok(
					math.abs(controller.yaw) < 400
						and math.deg(math.abs(controller.yaw - controller.viewYaw)) <= 3.001
				)
			end
		end,
	},
	{
		"profiles follow speed unless one is chosen",
		function(t, EasyCam)
			local settings = Config.Copy(Defaults)
			local controller = Controller.new(settings, function() end)
			t.equal(controller:Profile(16), settings.Profiles.Walk)
			t.equal(controller:Profile(18), settings.Profiles.Sprint)
			settings.Movement.AutoProfile = false
			controller.manualProfile = "Sprint"
			t.equal(controller:Profile(0), settings.Profiles.Sprint)
			EasyCam:SetProfile("Sprint")
			EasyCam:SetAutoProfile(true)
			t.equal(EasyCam:Get("Movement.AutoProfile"), true)
		end,
	},
	{
		"collision keeps the camera out of walls and tight gaps",
		function(t)
			local settings = Config.Copy(Defaults).Collision
			local model = Instance.new("Model")
			local collision = Collision.new(model)
			local camera = workspace.CurrentCamera
			local wall = workspace.Wall -- front face at z = -29.5
			local position
			for z = -20, -40, -0.5 do
				-- Body stays in front of the wall while the wanted position goes through it.
				position =
					collision:Resolve(settings, Vector3.new(0, 5, -28), Vector3.new(0, 5, z), camera, 1 / 60)
				t.ok(position.Z > wall.Position.Z + 0.5 + settings.Radius, `went into the wall: {position}`)
			end
			local start = position.Z
			for _ = 1, 120 do
				position = collision:Resolve(
					settings,
					Vector3.new(0, 5, -28),
					Vector3.new(0, 5, -28),
					camera,
					1 / 60
				)
			end
			t.ok(start < -28 and math.abs(position.Z + 28) < 0.01, `did not recover: {position}`)
			settings.Enabled = false
			position =
				collision:Resolve(settings, Vector3.new(0, 5, -28), Vector3.new(0, 5, -40), camera, 1 / 60)
			t.equal(position.Z, -40, "disabled collision")
			collision:Destroy()
			model:Destroy()
		end,
	},
	{
		"teleports are followed at once",
		function(t)
			player.Character:PivotTo(CFrame.new(120, 4, 90))
			frames(1)
			t.near(eyeError(), 0, 0.3, "one frame after teleporting")
			player.Character:PivotTo(CFrame.new(0, 4, 10))
			frames(3)
		end,
	},
	{
		"respawning reattaches to the new character",
		function(t)
			local old = player.Character
			old.Humanoid.Health = 0
			local new = player.CharacterAdded:Wait()
			new:WaitForChild("Head")
			task.wait(1)
			t.ok(new ~= old)
			t.near(eyeError(), 0, 0.5)
			t.equal(new.Head.LocalTransparencyModifier, 1)
			t.equal(probes(), 1)
		end,
	},
}
