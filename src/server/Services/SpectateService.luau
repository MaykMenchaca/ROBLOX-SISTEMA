--!strict
-- SpectateService: deja que quien espera en el lobby vea la ronda en vivo.
-- La cámara la mueve su pantalla (SpectateController); el servidor solo decide si puede y le
-- manda la parte del mapa que rodea a quien mira. El mapa está a miles de studs del lobby: sin
-- esto, el teléfono no la tendría cargada.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local SpectateRules = require(ReplicatedStorage.Shared.SpectateRules)

local Net = require(script.Parent.Parent.Net)

local MAX_PER_SECOND = 5 -- tope de peticiones por jugador (mensajes/segundo)
local CHECK_INTERVAL = 0.5 -- cada cuánto se revisa que se pueda seguir viendo (segundos)

type Watch = { target: Player, root: BasePart? }

local SpectateService = {}

local watches: { [Player]: Watch } = {}

local function dropFocus(player: Player, watch: Watch)
	local root = watch.root
	watch.root = nil
	if root and player.Parent == Players then
		player:RemoveReplicationFocus(root)
	end
end

local function stop(player: Player)
	local watch = watches[player]
	if watch then
		watches[player] = nil
		dropFocus(player, watch)
	end
end

local function canWatch(player: Player, target: Player): boolean
	return player ~= target
		and target.Parent == Players
		and SpectateRules.isTarget(target:GetAttribute(Attributes.ROL))
		and SpectateRules.canWatch(
			ReplicatedStorage:GetAttribute(Attributes.PHASE),
			player:GetAttribute(Attributes.ROL)
		)
end

-- Pone el foco en el cuerpo actual de a quien mira (cambia si reaparece o cambia de skin).
local function refresh(player: Player, watch: Watch)
	local character = watch.target.Character
	local found = character and character:FindFirstChild("HumanoidRootPart")
	local root = if found and found:IsA("BasePart") then found else nil
	if root == watch.root then
		return
	end
	dropFocus(player, watch)
	if root then
		player:AddReplicationFocus(root)
		watch.root = root
	end
end

-- El cliente manda el número de a quien quiere ver, o `false` para dejar de ver.
local function onRequest(player: Player, request: unknown)
	stop(player)
	if typeof(request) ~= "number" then
		return
	end
	-- Se busca comparando: un número raro (NaN, infinito) simplemente no es de nadie.
	for _, target in Players:GetPlayers() do
		if target.UserId == request and canWatch(player, target) then
			local watch: Watch = { target = target, root = nil }
			watches[player] = watch
			refresh(player, watch)
			return
		end
	end
end

function SpectateService.Start()
	Net.on(RemoteNames.REQUEST_SPECTATE, MAX_PER_SECOND, onRequest)
	task.spawn(function()
		while true do
			for player, watch in table.clone(watches) do
				if canWatch(player, watch.target) then
					refresh(player, watch)
				else
					stop(player)
				end
			end
			task.wait(CHECK_INTERVAL)
		end
	end)
end

function SpectateService.OnPlayerRemoving(player: Player)
	watches[player] = nil
end

return SpectateService
