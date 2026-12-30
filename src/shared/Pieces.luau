--!strict
-- Pieces: cómo se leen las piezas con función de los mapas (etiquetas y atributos).
-- El acuerdo entre modelos y código está en docs/mapas/interactivo.md.
-- Los mapas que no se juegan esperan en ServerStorage y CONSERVAN sus etiquetas: el servidor
-- debe pedir las piezas con `inMap`, que solo mira el mapa puesto.

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Pieces = {}

Pieces.TAGS = table.freeze({
	METRO_STOP = "MetroStop",
	ZIPLINE = "Zipline",
	LEVER = "Lever",
	EVENT_DOOR = "EventDoor",
	EVENT_LIGHT = "EventLight",
	EVENT_BELL = "EventBell",
	TIDE_WATER = "TideWater",
	LIFT_DOOR = "LiftDoor",
	WIND_FAN = "WindFan",
	WIND_ZONE = "WindZone",
})

-- Grupo de puertas que abre el evento del mapa (las demás las abre su palanca).
Pieces.EVENT_GROUP = "Evento"

-- Número finito de un atributo; si falta o es raro, `default`.
function Pieces.number(instance: Instance, name: string, default: number): number
	local value = instance:GetAttribute(name)
	if typeof(value) ~= "number" or value ~= value or math.abs(value) == math.huge then
		return default
	end
	return value
end

function Pieces.vector(instance: Instance, name: string, default: Vector3): Vector3
	local value = instance:GetAttribute(name)
	return if typeof(value) == "Vector3" then value else default
end

-- Grupo de una palanca o puerta. Vale texto o número; "" = sin grupo.
function Pieces.group(instance: Instance): string
	local value = instance:GetAttribute("Group")
	return if typeof(value) == "string" or typeof(value) == "number" then tostring(value) else ""
end

-- Piezas con esa etiqueta que están en el mapa puesto (Workspace.Mapa).
function Pieces.inMap(tag: string): { Instance }
	local found: { Instance } = {}
	local mapa = Workspace:FindFirstChild("Mapa")
	if mapa then
		for _, instance in CollectionService:GetTagged(tag) do
			if instance:IsDescendantOf(mapa) then
				table.insert(found, instance)
			end
		end
	end
	return found
end

-- Llama a `added` por cada pieza que ya existe o que llegue después, y a `removed` cuando se va
-- (con StreamingEnabled, las piezas lejanas van y vienen).
function Pieces.watch(
	tag: string,
	added: (instance: Instance) -> (),
	removed: (instance: Instance) -> ()
)
	CollectionService:GetInstanceAddedSignal(tag):Connect(added)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(removed)
	for _, instance in CollectionService:GetTagged(tag) do
		added(instance)
	end
end

return table.freeze(Pieces)
