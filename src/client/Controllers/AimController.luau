--!strict
-- Apuntar (cliente): encuentra a quién le va lo que usas (el zombie más cercano), gira al
-- personaje hacia allá al usarlo y mantiene la pose de la pistola de agua mientras la llevas.
-- No hay cruz ni cámara especial. A quién le das de verdad lo decide el servidor.
-- Único dueño de Humanoid.AutoRotate en el cliente.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AimRules = require(Shared:WaitForChild("AimRules"))
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local AnimationPlayer = require(script.Parent.Parent.AnimationPlayer)
local SkillTargets = require(script.Parent.Parent.SkillTargets)

type TroveObject = typeof(Trove.new())

-- Hasta dónde busca objetivo cada habilidad que se apunta (studs).
local RANGES: { [string]: number } = {
	Water = Config.WATER_RANGE,
	Pusher = Config.PUSHER_RANGE,
}
local FACE_TIME = 0.35 -- cuánto se queda mirando hacia donde pegó (segundos)

local AimController = {}

local posing = false -- la pose de la pistola está puesta
local characterTrove: TroveObject? = nil -- conexiones del personaje actual
local faceThread: thread? = nil -- espera para volver a girar solo

-- A quién le iría esta habilidad ahora mismo; nil si no hay nadie al alcance o no se apunta.
function AimController.findTarget(skill: string): SkillTargets.Target?
	local range = RANGES[skill]
	local _, root = SkillTargets.aliveBody(Players.LocalPlayer)
	if not range or not root then
		return nil
	end
	return SkillTargets.nearest(root.Position, range)
end

-- Dirección horizontal (largo 1) hacia ese objetivo.
function AimController.directionTo(target: SkillTargets.Target): Vector3?
	local _, root = SkillTargets.aliveBody(Players.LocalPlayer)
	if not root then
		return nil
	end
	return AimRules.flatten(target.position - root.Position)
end

-- Voltea al personaje hacia `direction` y lo deja así un momento, aunque vaya corriendo.
function AimController.face(direction: Vector3)
	local humanoid, root = SkillTargets.aliveBody(Players.LocalPlayer)
	if not humanoid or not root or root.Anchored or humanoid.Sit or humanoid.PlatformStand then
		return
	end
	local previous = faceThread
	if previous then
		task.cancel(previous)
	end
	humanoid.AutoRotate = false
	root.CFrame = CFrame.lookAlong(root.Position, direction)
	faceThread = task.delay(FACE_TIME, function()
		faceThread = nil
		humanoid.AutoRotate = true
	end)
end

local function refresh()
	local player = Players.LocalPlayer
	local wanted = SkillTargets.aliveBody(player) ~= nil
		and AimRules.isAimMode(
			ReplicatedStorage:GetAttribute(Attributes.PHASE) :: string?,
			player:GetAttribute(Attributes.ROL) :: string?,
			player:GetAttribute(Attributes.HUMAN_SKILL) :: string?,
			player:GetAttribute(Attributes.STATE) :: string?,
			player:GetAttribute(Attributes.TRIAL_SKILL) :: string?
		)
	if wanted == posing then
		return
	end
	posing = wanted
	if wanted then
		AnimationPlayer.play("WaterAim", true)
	else
		AnimationPlayer.stop("WaterAim")
	end
end

-- Engancha un personaje nuevo: la pose se vuelve a poner en el cuerpo nuevo.
local function onCharacter(character: Model)
	local previous = characterTrove
	if previous then
		previous:Clean()
	end
	local trove = Trove.new()
	characterTrove = trove
	if posing then
		posing = false
		AnimationPlayer.stop("WaterAim")
	end
	task.spawn(function()
		local humanoid = character:WaitForChild("Humanoid", 10)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if characterTrove ~= trove or not root or not humanoid or not humanoid:IsA("Humanoid") then
			return
		end
		trove:Connect(humanoid.Died, refresh)
		refresh()
	end)
end

function AimController.Start()
	local player = Players.LocalPlayer
	ReplicatedStorage:GetAttributeChangedSignal(Attributes.PHASE):Connect(refresh)
	for _, name in
		{ Attributes.ROL, Attributes.HUMAN_SKILL, Attributes.STATE, Attributes.TRIAL_SKILL }
	do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
end

return AimController
