--!strict
-- Efectos de las habilidades (cliente). El servidor decide qué pasó y avisa:
--   "Hit"      X en la cruz (solo a quien disparó)
--   "Swing"    estela del bate          "Bonk"  golpe del bate
--   "Water"    chorro de agua           "Leap"  salto del zombie
--   "RoarWarn" aviso del rugido         "Roar"  rugido
-- Menos "Hit", los ven todos los que estén cerca. Aquí solo se dibuja y se suena.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))

local AimController = require(script.Parent.AimController)
local HudController = require(script.Parent.HudController)
local GrabEffects = require(script.Parent.Parent.GrabEffects)
local HitFx = require(script.Parent.Parent.HitFx)
local SkillFx = require(script.Parent.Parent.SkillFx)
local UiTheme = require(script.Parent.Parent.UiTheme)

local BONK_TEXT = "¡BONK!"
local EXHAUSTED_TEXT = "¡SIN ENERGÍA!" -- aviso al humano que alcanzó el rugido
local BONK_DELAY = 0.05 -- el golpe llega un instante después de la estela (segundos)

local SkillFeedbackController = {}

local function characterOf(attacker: unknown): Model?
	if typeof(attacker) == "Instance" and attacker:IsA("Player") then
		return attacker.Character
	end
	return nil
end

-- El agua sale de la boquilla de la pistola que se ve en la mano; si no hay, de `origin`.
local function muzzle(character: Model?, origin: Vector3): Vector3
	local item = character and character:FindFirstChild("HeldItem")
	local nozzle = item and item:FindFirstChild("Nozzle")
	return if nozzle and nozzle:IsA("BasePart") then nozzle.Position else origin
end

local function myPosition(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- Si el rugido te alcanzó (eres humano libre dentro del área), avisa que te quedaste sin
-- energía. Solo es un aviso: quién quedó cansado lo decidió el servidor.
local function warnIfExhausted(origin: Vector3, mine: Vector3?)
	local player = Players.LocalPlayer
	if
		mine
		and (mine - origin).Magnitude <= Config.ROAR_RADIUS
		and player:GetAttribute(Attributes.ROL) == "Humano"
		and player:GetAttribute(Attributes.STATE) ~= "Atrapado"
	then
		HudController.announce(EXHAUSTED_TEXT, UiTheme.Colors.Red, Config.ROAR_EXHAUST_TIME)
	end
end

-- Los argumentos llegan de la red: se validan antes de usarlos.
-- `second` es hacia dónde mira o, en el agua, hasta dónde llegó el chorro.
local function onFeedback(
	kind: unknown,
	position: unknown,
	second: unknown,
	attacker: unknown,
	didHit: unknown
)
	if typeof(position) ~= "Vector3" then
		return
	end
	local isMine = attacker == Players.LocalPlayer
	if kind == "Hit" then
		AimController.showHitMarker()
		GrabEffects.playUiSound("Hit")
	elseif kind == "Bonk" then
		task.delay(BONK_DELAY, function()
			HitFx.hit(position, {
				text = BONK_TEXT,
				color = GrabEffects.COLORS.bonk,
				sound = "Bonk",
				shake = isMine,
			})
		end)
	elseif kind == "Swing" and typeof(second) == "Vector3" then
		HitFx.swing(position, second, GrabEffects.COLORS.bonk)
	elseif kind == "Water" and typeof(second) == "Vector3" then
		SkillFx.water(muzzle(characterOf(attacker), position), second, didHit == true)
	elseif kind == "Leap" then
		SkillFx.leap(position, characterOf(attacker), isMine)
	elseif kind == "RoarWarn" then
		SkillFx.roarWarning(position)
	elseif kind == "Roar" then
		local mine = myPosition()
		SkillFx.roar(position, mine)
		warnIfExhausted(position, mine)
	end
end

function SkillFeedbackController.Start()
	HitFx.preload()
	SkillFx.preload()
	-- Start no espera: el remote (lo crea el servidor) se busca en otro hilo.
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER)
			:WaitForChild(RemoteNames.SKILL_FEEDBACK)
		if remote:IsA("RemoteEvent") then
			remote.OnClientEvent:Connect(onFeedback)
		else
			warn("[SkillFeedbackController] SkillFeedback no es un RemoteEvent:", remote.ClassName)
		end
	end)
end

return SkillFeedbackController
