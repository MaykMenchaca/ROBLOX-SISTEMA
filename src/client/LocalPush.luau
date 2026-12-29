--!strict
-- LocalPush: mueve de golpe a TU personaje (obstáculos y géiseres del mapa).
-- Cada cliente simula a su propio personaje, así que esto no manda nada al servidor.
-- A quien está agarrando o atrapado no lo mueve nada: moverlo separaría a los dos cuerpos.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local DoorRules = require(Shared:WaitForChild("DoorRules"))

local MAX_FORCE = 60000 -- fuerza horizontal para sostener la velocidad durante el vuelo

local LocalPush = {}

-- HumanoidRootPart del jugador si está vivo y puede moverse; nil si no.
function LocalPush.getRoot(): (BasePart?, Humanoid?)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil, nil
	end
	-- El zombie que agarra está anclado, pero su víctima solo va soldada a él: por eso se mira el estado.
	local state = Players.LocalPlayer:GetAttribute(Attributes.STATE)
	if root.Anchored or state == "Atrapado" or state == "Agarrando" then
		return nil, nil
	end
	return root, humanoid
end

-- Si TU personaje quedó dentro de una pieza que va a chocar, lo saca. Devuelve false si estorba
-- y no se puede mover (está en un agarre): hay que esperar a que lo suelten.
function LocalPush.clear(cframe: CFrame, size: Vector3): boolean
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and root and root:IsA("BasePart") then
		local out = DoorRules.pushOut(cframe, size, root.Position)
		if out then
			if not LocalPush.getRoot() then
				return false
			end
			character:PivotTo(character:GetPivot() + out)
		end
	end
	return true
end

-- Lanza al personaje: la parte vertical es un impulso y la horizontal se sostiene
-- `duration` segundos (sin eso, el Humanoid la frenaría en el aire).
function LocalPush.apply(root: BasePart, humanoid: Humanoid, velocity: Vector3, duration: number)
	local previous = root:FindFirstChild("LocalPush")
	if previous then
		previous:Destroy()
	end
	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	root.AssemblyLinearVelocity = velocity

	local attachment = Instance.new("Attachment")
	attachment.Name = "LocalPush"
	local linear = Instance.new("LinearVelocity")
	linear.Attachment0 = attachment
	linear.RelativeTo = Enum.ActuatorRelativeTo.World
	linear.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	linear.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	linear.MaxAxesForce = Vector3.new(MAX_FORCE, 0, MAX_FORCE)
	linear.VectorVelocity = Vector3.new(velocity.X, 0, velocity.Z)
	linear.Parent = attachment -- al borrar el Attachment se va todo junto
	attachment.Parent = root
	Debris:AddItem(attachment, duration)
end

return LocalPush
