--!strict
-- MapEventState: en qué va el evento del mapa, según los atributos del servidor.
-- Módulo de apoyo: el arranque no lo carga. Lo usan la luz, el agua y los avisos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local MapEventRules = require(Shared:WaitForChild("MapEventRules"))
local Pieces = require(Shared:WaitForChild("Pieces"))

export type State = {
	kind: string, -- "" = no hay evento
	stage: MapEventRules.Stage,
	startsAt: number,
	endsAt: number,
	now: number, -- hora del servidor
}

local MapEventState = {}

function MapEventState.get(): State
	local now = Workspace:GetServerTimeNow()
	local kind = ReplicatedStorage:GetAttribute(Attributes.MAP_EVENT)
	local startsAt = Pieces.number(ReplicatedStorage, Attributes.MAP_EVENT_STARTS_AT, 0)
	local endsAt = Pieces.number(ReplicatedStorage, Attributes.MAP_EVENT_ENDS_AT, 0)
	local stage = MapEventRules.stage(now, startsAt, endsAt)
	if typeof(kind) ~= "string" or kind == "" or stage == "Idle" then
		return { kind = "", stage = "Idle", startsAt = 0, endsAt = 0, now = now }
	end
	return { kind = kind, stage = stage, startsAt = startsAt, endsAt = endsAt, now = now }
end

return MapEventState
