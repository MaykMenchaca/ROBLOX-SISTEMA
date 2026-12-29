--!strict
-- A quién le pueden pegar el bate y el agua, visto desde este cliente: zombies que no estén
-- agarrando ni recién empujados o, al practicar en el lobby, los muñecos. Son las mismas reglas del servidor,
-- pero solo para apuntar y dibujar: a quién le das lo decide él.
-- Módulo de apoyo: el arranque no lo carga como controlador.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AimRules = require(Shared:WaitForChild("AimRules"))
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local SkillRules = require(Shared:WaitForChild("SkillRules"))

-- `part` + `offset` sirven para pegarle un dibujo encima.
export type Target = { position: Vector3, part: BasePart, offset: Vector3 }

local DUMMY_CHEST = Vector3.new(0, 3, 0) -- del pie del muñeco de práctica a su pecho (studs)

local SkillTargets = {}

-- El Humanoid y la raíz del jugador, solo si está vivo.
function SkillTargets.aliveBody(player: Player): (Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil, nil
	end
	return humanoid, root
end

local function list(): { Target }
	local targets: { Target } = {}
	local me = Players.LocalPlayer
	if me:GetAttribute(Attributes.ROL) == nil then
		for _, mark in CollectionService:GetTagged(Config.TRAINING_DUMMY_TAG) do
			if mark:IsA("BasePart") then
				local position = mark.Position + DUMMY_CHEST
				table.insert(targets, { position = position, part = mark, offset = DUMMY_CHEST })
			end
		end
		return targets
	end
	local now = Workspace:GetServerTimeNow()
	for _, player in Players:GetPlayers() do
		local safeUntil = player:GetAttribute(Attributes.PUSH_SAFE_UNTIL)
		if
			player ~= me
			and player:GetAttribute(Attributes.ROL) == "Zombie"
			and player:GetAttribute(Attributes.STATE) ~= "Agarrando"
			and not (type(safeUntil) == "number" and now < safeUntil)
		then
			local _, root = SkillTargets.aliveBody(player)
			if root then
				table.insert(
					targets,
					{ position = root.Position, part = root, offset = Vector3.zero }
				)
			end
		end
	end
	return targets
end

-- ¿Hay pared en medio? Mismas reglas que el servidor: solo lo sólido y sin contar personajes.
local function isBlocked(from: Vector3, to: Vector3): boolean
	local ignore: { Instance } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			table.insert(ignore, character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	params.IgnoreWater = true
	return Workspace:Raycast(from, to - from, params) ~= nil
end

-- El más cercano a `origin` dentro de `range` y sin pared en medio.
function SkillTargets.nearest(origin: Vector3, range: number): Target?
	local targets = list()
	local candidates: { AimRules.Candidate } = {}
	for index, target in targets do
		table.insert(candidates, { id = index, position = target.position })
	end
	for _, id in AimRules.byDistance(origin, candidates, range) do
		if not isBlocked(origin, targets[id].position) then
			return targets[id]
		end
	end
	return nil
end

-- ¿Hay alguien a quien pegarle en el cono que sale de `origin` hacia `look`?
function SkillTargets.anyInCone(
	origin: Vector3,
	look: Vector3,
	range: number,
	cone: number
): boolean
	for _, target in list() do
		if
			SkillRules.inCone(origin, look, target.position, range, cone)
			and not isBlocked(origin, target.position)
		then
			return true
		end
	end
	return false
end

return SkillTargets
