--!strict
-- TrainingService: la zona del lobby para probar las habilidades antes de comprarlas.
-- Pisar un pedestal (etiqueta TRAINING_PAD_TAG, atributo SkillId) presta esa habilidad a
-- quien no está jugando; al alejarse de la zona o al empezar a jugar, se quita.
-- No da nada permanente: no toca lo comprado ni lo equipado (eso es de ShopService).
-- El cliente no pide nada: el servidor mira dónde está cada quien.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local SkillRules = require(ReplicatedStorage.Shared.SkillRules)

local CharacterQuery = require(script.Parent.Parent.CharacterQuery)
local TrainingDummies = require(script.Parent.Parent.TrainingDummies)
local InfectionService = require(script.Parent.InfectionService)
local SkillService = require(script.Parent.SkillService)

type Pad = { id: string, position: Vector3 }

local pads: { Pad } = {}

local TrainingService = {}

-- Piezas del mapa con esa etiqueta.
local function taggedParts(tag: string): { BasePart }
	local list: { BasePart } = {}
	for _, instance in CollectionService:GetTagged(tag) do
		if instance:IsA("BasePart") and instance:IsDescendantOf(Workspace) then
			table.insert(list, instance)
		end
	end
	return list
end

local function tick(center: Vector3)
	for _, player in Players:GetPlayers() do
		if InfectionService.getRol(player) ~= nil then
			continue -- está jugando: SkillService ya se la quitó al recibir su bando
		end
		local parts = CharacterQuery.getAlive(player)
		local position = if parts then parts.root.Position else nil
		if not position or (position - center).Magnitude > Config.TRAINING_RADIUS then
			SkillService.setTrial(player, nil)
			continue
		end
		for _, pad in pads do
			if (position - pad.position).Magnitude <= Config.TRAINING_PAD_DISTANCE then
				SkillService.setTrial(player, pad.id)
				break
			end
		end
	end
end

function TrainingService.Start()
	local sum = Vector3.zero
	for _, part in taggedParts(Config.TRAINING_PAD_TAG) do
		local id = part:GetAttribute(Attributes.SKILL_ID)
		if SkillRules.isSkillId(id, Config.SKILLS, Config.SKILL_ID_MAX_LENGTH) then
			table.insert(pads, { id = id :: string, position = part.Position })
			sum += part.Position
		end
	end
	local marks = taggedParts(Config.TRAINING_DUMMY_TAG)
	TrainingDummies.setup(marks)
	for _, mark in marks do
		sum += mark.Position
	end
	if #pads == 0 then
		return -- mapa sin zona de entrenamiento
	end
	local center = sum / (#pads + #marks)

	task.spawn(function()
		while true do
			task.wait(Config.TRAINING_TICK)
			local ok, problem = pcall(tick, center)
			if not ok then
				warn(`[TrainingService] falló la práctica: {tostring(problem)}`)
				task.wait(1) -- para no llenar la consola si se repite
			end
		end
	end)
end

return TrainingService
