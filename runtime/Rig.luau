--!strict
-- The character the camera sits in: its parts, eye height and hidden body.
local Rig = {}
Rig.__index = Rig

local function find(character: Model): (Humanoid?, BasePart?, BasePart?)
	local root = character:FindFirstChild("HumanoidRootPart")
	local head = character:FindFirstChild("Head")
	return character:FindFirstChildOfClass("Humanoid"),
		if root and root:IsA("BasePart") then root else nil,
		if head and head:IsA("BasePart") then head else nil
end

local function construct(character: Model, humanoid: Humanoid, root: BasePart, head: BasePart)
	return setmetatable({
		character = character,
		humanoid = humanoid,
		root = root,
		headHeight = root.CFrame:PointToObjectSpace(head.Position).Y,
		hidden = {} :: { [BasePart]: number },
		connections = {} :: { RBXScriptConnection },
	}, Rig)
end

export type Rig = typeof(construct({} :: any, {} :: any, {} :: any, {} :: any))

-- Returns nil while the character is still missing parts; call again next frame.
function Rig.TryNew(character: Model): Rig?
	if not character:IsDescendantOf(workspace) then
		return nil
	end
	local humanoid, root, head = find(character)
	if not humanoid or not root or not head then
		return nil
	end
	local self = construct(character, humanoid, root, head)
	for _, item in character:GetDescendants() do
		self:Hide(item)
	end
	table.insert(
		self.connections,
		character.DescendantAdded:Connect(function(item)
			self:Hide(item)
		end)
	)
	table.insert(
		self.connections,
		character.DescendantRemoving:Connect(function(item)
			local original = self.hidden[item :: any]
			if original then
				self.hidden[item :: any] = nil;
				(item :: BasePart).LocalTransparencyModifier = original
			end
		end)
	)
	return self
end

-- Held tools stay visible, as they do in Roblox's own first person.
function Rig.Hide(self: Rig, item: Instance)
	if item:IsA("BasePart") and not item:FindFirstAncestorWhichIsA("Tool") then
		self.hidden[item] = item.LocalTransparencyModifier
		item.LocalTransparencyModifier = 1
	end
end

-- Roblox's transparency controller writes the same property, so repeat it each frame.
function Rig.KeepHidden(self: Rig)
	for part in self.hidden do
		part.LocalTransparencyModifier = 1
	end
end

function Rig.IsAlive(self: Rig): boolean
	return self.root.Parent ~= nil and self.humanoid.Health > 0
end

function Rig.Destroy(self: Rig)
	for _, connection in self.connections do
		connection:Disconnect()
	end
	for part, original in self.hidden do
		part.LocalTransparencyModifier = original
	end
	table.clear(self.hidden)
end

return Rig
