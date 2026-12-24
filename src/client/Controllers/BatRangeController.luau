--!strict
-- Zona de golpe del bate: mientras lo puedes usar, pinta en el piso hasta dónde llega y avisa
-- (piso naranja y botón latiendo) cuando un zombie está dentro. Es solo una ayuda visual con
-- las mismas cuentas del servidor (SkillRules); a quién le pegas lo decide él.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local SkillRules = require(Shared:WaitForChild("SkillRules"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local BatRange = require(script.Parent.Parent.BatRange)
local SkillController = require(script.Parent.SkillController)

type TroveObject = typeof(Trove.new())

local TICK = 0.1 -- cada cuánto se revisa (segundos)
local DUMMY_CHEST = Vector3.new(0, 3, 0) -- del pie del muñeco de práctica a su pecho (studs)

local BatRangeController = {}

local shownTrove: TroveObject? = nil
local shownRoot: BasePart? = nil
local range: BatRange.BatRange? = nil

local function aliveBody(player: Player): (Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil, nil
	end
	return humanoid, root
end

-- A quién se le puede pegar: zombies que no estén agarrando o, al practicar, los muñecos.
local function targetPositions(): { Vector3 }
	local positions: { Vector3 } = {}
	local me = Players.LocalPlayer
	if me:GetAttribute(Attributes.ROL) == nil then
		for _, mark in CollectionService:GetTagged(Config.TRAINING_DUMMY_TAG) do
			if mark:IsA("BasePart") then
				table.insert(positions, mark.Position + DUMMY_CHEST)
			end
		end
		return positions
	end
	for _, player in Players:GetPlayers() do
		if
			player ~= me
			and player:GetAttribute(Attributes.ROL) == "Zombie"
			and player:GetAttribute(Attributes.STATE) ~= "Agarrando"
		then
			local _, root = aliveBody(player)
			if root then
				table.insert(positions, root.Position)
			end
		end
	end
	return positions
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

-- ¿Si golpeas ahora le das a alguien?
local function canHit(root: BasePart): boolean
	local origin, look = root.Position, root.CFrame.LookVector
	for _, position in targetPositions() do
		if
			SkillRules.inCone(origin, look, position, Config.PUSHER_RANGE, Config.PUSHER_CONE)
			and not isBlocked(origin, position)
		then
			return true
		end
	end
	return false
end

local function hide()
	local trove = shownTrove
	shownTrove, shownRoot, range = nil, nil, nil
	if trove then
		trove:Destroy()
		SkillController.setInReach(false)
	end
end

local function update()
	local humanoid, root = aliveBody(Players.LocalPlayer)
	if not humanoid or not root or SkillController.usableSkill() ~= "Pusher" then
		hide()
		return
	end
	if shownRoot ~= root then
		hide()
		local trove = Trove.new()
		shownTrove, shownRoot = trove, root
		range = BatRange.show(trove, humanoid, root)
	end
	local hot = canHit(root)
	local current = range
	if current then
		current.setHot(hot)
	end
	SkillController.setInReach(hot)
end

function BatRangeController.Start()
	task.spawn(function()
		while true do
			update()
			task.wait(TICK)
		end
	end)
end

return BatRangeController
