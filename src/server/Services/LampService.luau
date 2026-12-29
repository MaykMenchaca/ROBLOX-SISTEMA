--!strict
-- LampService: dueño del atributo LampOff (el humano apagó su linterna para esconderse).
-- El cliente solo pide prenderla o apagarla; la luz la dibuja cada pantalla (FlashlightController).
-- Al cambiar de bando o empezar otra ronda, la linterna vuelve a estar prendida.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)
local Trove = require(ReplicatedStorage.Packages.Trove)

local Net = require(script.Parent.Parent.Net)

type TroveObject = typeof(Trove.new())

local troves: { [Player]: TroveObject } = {}

local LampService = {}

-- Pedido del cliente: prender (true) o apagar (false). Solo los humanos llevan linterna.
function LampService.request(player: Player, on: unknown)
	if typeof(on) ~= "boolean" or player:GetAttribute(Attributes.ROL) ~= "Humano" then
		return
	end
	player:SetAttribute(Attributes.LAMP_OFF, if on then nil else true)
end

function LampService.Start()
	Net.on(RemoteNames.REQUEST_LAMP, Config.LAMP_MAX_PER_SECOND, function(player, on)
		LampService.request(player, on)
	end)
end

function LampService.OnPlayerAdded(player: Player)
	local trove = Trove.new()
	troves[player] = trove
	trove:Connect(player:GetAttributeChangedSignal(Attributes.ROL), function()
		player:SetAttribute(Attributes.LAMP_OFF, nil)
	end)
end

function LampService.OnPlayerRemoving(player: Player)
	local trove = troves[player]
	if trove then
		troves[player] = nil
		trove:Destroy()
	end
end

return LampService
