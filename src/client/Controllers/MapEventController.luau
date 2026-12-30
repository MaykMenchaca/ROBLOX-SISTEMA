--!strict
-- MapEventController: avisos del evento del mapa y focos que se apagan en el apagón y en la
-- niebla (etiqueta "EventLight"). La luz general la cambia MapMoodController y el agua la mueve
-- TideController. Solo dibuja en esta pantalla; el evento lo decide el servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local MapEventRules = require(Shared:WaitForChild("MapEventRules"))
local Pieces = require(Shared:WaitForChild("Pieces"))

local GrabEffects = require(script.Parent.Parent.GrabEffects)
local MapEventState = require(script.Parent.Parent.MapEventState)
local UiTheme = require(script.Parent.Parent.UiTheme)
local HudController = require(script.Parent.HudController)

local Colors = UiTheme.Colors

local INTERVAL = 0.1 -- cada cuánto se revisa (segundos)
local OFF_COLOR = 0.6 -- cuánto se oscurece un foco apagado (fracción)

type Texts = { warning: string, start: string, finish: string, color: Color3 }
local TEXTS: { [string]: Texts } = {
	Blackout = {
		warning = "SE VA LA LUZ EN",
		start = "¡APAGÓN! ¡QUÉ SUSTO!",
		finish = "¡VOLVIÓ LA LUZ!",
		color = Colors.Yellow,
	},
	Tide = {
		warning = "SUBE EL AGUA EN",
		start = "¡MAREA ALTA! SUBE",
		finish = "¡BAJÓ EL AGUA!",
		color = Colors.Turquoise,
	},
	Fog = {
		warning = "SUBE LA NIEBLA EN",
		start = "¡NIEBLA!",
		finish = "SE FUE LA NIEBLA",
		color = Colors.Turquoise,
	},
	Wind = {
		warning = "LLEGA EL VIENTO EN",
		start = "¡VIENTO! ¡SALTA Y VUELA!",
		finish = "SE FUE EL VIENTO",
		color = Colors.Yellow,
	},
}

-- Valor original de una propiedad, para dejar el foco como estaba.
type Saved = { instance: Instance, property: string, value: any }

local MapEventController = {}

-- Focos del mapa. Lista vacía = encendido; con valores = apagado.
local lights: { [Instance]: { Saved } } = {}
local lastKind = "" -- evento que se está mostrando
local lastStage: MapEventRules.Stage = "Idle"
local lastSecond: number? = nil

local function change(saved: { Saved }, instance: Instance, property: string, value: any)
	local target = instance :: any
	table.insert(saved, { instance = instance, property = property, value = target[property] })
	target[property] = value
end

-- El foco puede ser una luz, una pieza que brilla o una pieza con luces dentro.
local function turnOff(root: Instance, saved: { Saved })
	local list = root:GetDescendants()
	table.insert(list, root)
	for _, instance in list do
		if instance:IsA("Light") then
			change(saved, instance, "Enabled", false)
		elseif instance:IsA("BasePart") and instance.Material == Enum.Material.Neon then
			change(saved, instance, "Material", Enum.Material.SmoothPlastic)
			change(saved, instance, "Color", UiTheme.darken(instance.Color, OFF_COLOR))
		end
	end
end

local function turnOn(saved: { Saved })
	for _, entry in saved do
		(entry.instance :: any)[entry.property] = entry.value
	end
	table.clear(saved)
end

local function setLights(on: boolean)
	for root, saved in lights do
		if on and #saved > 0 then
			turnOn(saved)
		elseif not on and #saved == 0 then
			turnOff(root, saved)
		end
	end
end

-- Los avisos son para quien está en el mapa, no para quien espera en el lobby.
local function isInMap(): boolean
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and root:IsA("BasePart") and root.Position.Z < Config.LOBBY_MIN_Z
end

local function announce(state: MapEventState.State)
	local changed = state.kind ~= lastKind or state.stage ~= lastStage
	local texts = TEXTS[if state.kind ~= "" then state.kind else lastKind]
	local wasActive = lastStage == "Active"
	lastKind = state.kind
	lastStage = state.stage
	if not texts or not isInMap() then
		return
	end
	if state.stage == "Warning" then
		-- Cuenta atrás: 3, 2, 1.
		local second = math.ceil(state.startsAt - state.now)
		if second ~= lastSecond then
			lastSecond = second
			HudController.announce(`{texts.warning} {second}`, texts.color, 1)
			GrabEffects.playUiSound("Tick")
		end
		return
	end
	lastSecond = nil
	if not changed then
		return
	end
	if state.stage == "Active" then
		HudController.announce(texts.start, texts.color)
	elseif wasActive and ReplicatedStorage:GetAttribute(Attributes.PHASE) == "Round" then
		HudController.announce(texts.finish, texts.color)
	end
end

local function update()
	local state = MapEventState.get()
	local on = true
	if state.kind == "Blackout" or state.kind == "Fog" then
		on = state.stage == "Warning" and MapEventRules.flickerOn(state.now)
	end
	setLights(on)
	announce(state)
end

function MapEventController.Start()
	Pieces.watch(Pieces.TAGS.EVENT_LIGHT, function(instance: Instance)
		if not lights[instance] then
			lights[instance] = {}
		end
	end, function(instance: Instance)
		-- Se fue de esta pantalla: se deja encendido por si vuelve la misma pieza.
		local saved = lights[instance]
		if saved then
			lights[instance] = nil
			turnOn(saved)
		end
	end)
	task.spawn(function()
		while true do
			update()
			task.wait(INTERVAL)
		end
	end)
end

return MapEventController
