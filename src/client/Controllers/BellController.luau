--!strict
-- BellController: mece la campana de la iglesia (etiqueta "EventBell") cuando sube la niebla.
-- La pieza gira alrededor de "Pivot" (Vector3 del mundo) sobre "Axis" (Vector3 unitario).
-- El ángulo sale de la hora del servidor (FogRules): todos ven y oyen lo mismo sin mensajes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local FogRules = require(Shared:WaitForChild("FogRules"))
local Pieces = require(Shared:WaitForChild("Pieces"))

local MapEventState = require(script.Parent.Parent.MapEventState)

local BELL_SOUND = "rbxassetid://71677171740124" -- hecho con scripts/arte/sonidos/campana.py; vacío = no suena
local BELL_VOLUME = 1.5
local BELL_NEAR = 80 -- hasta aquí se oye completa (studs)
local BELL_FAR = 700 -- hasta aquí se alcanza a oír: todo el mapa (studs)

-- Si el evento se corta a la mitad, la campana regresa a su sitio así de rápido (radianes/s).
local RETURN_SPEED = 0.8

type Bell = {
	base: CFrame, -- donde la puso el mapa
	pivot: CFrame,
	axis: Vector3,
	sound: Sound?,
}

local BellController = {}

local bells: { [BasePart]: Bell } = {}
local shown = 0 -- ángulo dibujado (radianes)
local lastStrike = 0 -- última campanada que sonó

local function place(part: BasePart, bell: Bell)
	part.CFrame = if shown == 0
		then bell.base
		else bell.pivot * CFrame.fromAxisAngle(bell.axis, shown) * bell.pivot:ToObjectSpace(
			bell.base
		)
end

local function createSound(part: BasePart): Sound?
	if BELL_SOUND == "" then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = "BellStrike"
	sound.SoundId = BELL_SOUND
	sound.Volume = BELL_VOLUME
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = BELL_NEAR
	sound.RollOffMaxDistance = BELL_FAR
	sound.Parent = part
	return sound
end

local function step(deltaTime: number)
	if next(bells) == nil then
		shown = 0
		return
	end
	-- Casi siempre no hay evento: no gastar en cada cuadro.
	if shown == 0 and ReplicatedStorage:GetAttribute(Attributes.MAP_EVENT) == "" then
		lastStrike = 0
		return
	end
	local state = MapEventState.get()
	local angle, strike = 0, 0
	if state.kind == "Fog" then
		angle = FogRules.bellAngle(state.now, state.startsAt, Config.EVENT_WARNING)
		strike = FogRules.bellStrike(state.now, state.startsAt, Config.EVENT_WARNING)
	else
		local limit = RETURN_SPEED * deltaTime
		angle = shown - math.clamp(shown, -limit, limit)
	end
	if angle ~= shown then
		shown = angle
		for part, bell in bells do
			place(part, bell)
		end
	end
	if strike ~= lastStrike then
		lastStrike = strike
		if strike > 0 then
			for _, bell in bells do
				if bell.sound then
					bell.sound:Play()
				end
			end
		end
	end
end

function BellController.Start()
	Pieces.watch(Pieces.TAGS.EVENT_BELL, function(instance: Instance)
		if not instance:IsA("BasePart") or bells[instance] then
			return
		end
		local axis = Pieces.vector(instance, "Axis", Vector3.xAxis)
		local bell: Bell = {
			base = instance.CFrame,
			pivot = CFrame.new(Pieces.vector(instance, "Pivot", instance.Position)),
			axis = if axis.Magnitude > 0.001 then axis.Unit else Vector3.xAxis,
			sound = createSound(instance),
		}
		bells[instance] = bell
		place(instance, bell) -- pudo llegar a medio vaivén
	end, function(instance: Instance)
		local part = instance :: BasePart
		local bell = bells[part]
		if bell then
			bells[part] = nil
			part.CFrame = bell.base -- por si vuelve la misma pieza
			if bell.sound then
				bell.sound:Destroy()
			end
		end
	end)
	RunService.PreSimulation:Connect(step)
end

return BellController
