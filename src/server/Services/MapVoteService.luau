--!strict
-- MapVoteService: guarda el voto de cada jugador para el siguiente mapa.
-- Se vota de dos formas: tocando una tarjeta (el cliente solo pide) o metiéndose a un portal del
-- lobby (piezas con la etiqueta "MapPortal" y el atributo "MapId"; aquí se mira la posición).
-- Un voto por jugador; se puede cambiar hasta que RoundService cierra la votación.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local MapRules = require(ReplicatedStorage.Shared.MapRules)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local ZoneRules = require(ReplicatedStorage.Shared.ZoneRules)

local Net = require(script.Parent.Parent.Net)

local PORTAL_TAG = "MapPortal"
local PORTAL_INTERVAL = 0.2 -- cada cuánto se mira quién entró a un portal (segundos)
local MAX_PER_SECOND = 4 -- tope de votos por jugador (mensajes/segundo)

local MapVoteService = {}

local options: { string } = {} -- mapas que se pueden votar; vacío = votación cerrada
local inside: { [Player]: Instance } = {} -- en qué portal está cada quien
local rng = Random.new()

local function setOptions(ids: { string })
	options = ids
	ReplicatedStorage:SetAttribute(Attributes.VOTE_OPTIONS, table.concat(ids, ","))
end

local function clearVotes()
	table.clear(inside)
	for _, player in Players:GetPlayers() do
		player:SetAttribute(Attributes.MAP_VOTE, nil)
	end
end

local function vote(player: Player, id: unknown)
	if typeof(id) == "string" and table.find(options, id) then
		player:SetAttribute(Attributes.MAP_VOTE, id)
	end
end

function MapVoteService.isOpen(): boolean
	return #options > 0
end

-- Empieza una votación nueva entre esos mapas.
function MapVoteService.open(ids: { string })
	clearVotes()
	setOptions(ids)
end

-- Cambia los mapas que se pueden votar sin borrar los votos que siguen valiendo.
function MapVoteService.updateOptions(ids: { string })
	setOptions(ids)
	for _, player in Players:GetPlayers() do
		local id = player:GetAttribute(Attributes.MAP_VOTE)
		if typeof(id) == "string" and not table.find(ids, id) then
			player:SetAttribute(Attributes.MAP_VOTE, nil)
		end
	end
end

-- Cierra la votación. Devuelve el mapa ganador, o nil si nadie votó.
function MapVoteService.close(): string?
	local votes: { [string]: number } = {}
	for _, player in Players:GetPlayers() do
		local id = player:GetAttribute(Attributes.MAP_VOTE)
		if typeof(id) == "string" then
			votes[id] = (votes[id] or 0) + 1
		end
	end
	local winner = MapRules.mostVoted(options, votes, function(a: number, b: number): number
		return rng:NextInteger(a, b)
	end)
	setOptions({})
	clearVotes()
	return winner
end

-- Entrar a un portal vota una vez. Quedarse dentro no repite el voto: así una tarjeta tocada
-- después sí lo cambia.
local function checkPortals()
	local portals = CollectionService:GetTagged(PORTAL_TAG)
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local current: Instance? = nil
		if root and root:IsA("BasePart") then
			for _, portal in portals do
				if
					portal:IsA("BasePart")
					and ZoneRules.contains(portal.CFrame, portal.Size, root.Position)
				then
					current = portal
					break
				end
			end
		end
		if current ~= inside[player] then
			inside[player] = current :: any
			if current then
				vote(player, current:GetAttribute(Attributes.MAP_ID))
			end
		end
	end
end

function MapVoteService.Init()
	setOptions({})
end

function MapVoteService.Start()
	Net.on(RemoteNames.VOTE_MAP, MAX_PER_SECOND, vote)
	task.spawn(function()
		while true do
			if MapVoteService.isOpen() then
				checkPortals()
			end
			task.wait(PORTAL_INTERVAL)
		end
	end)
end

function MapVoteService.OnPlayerRemoving(player: Player)
	inside[player] = nil
end

return MapVoteService
