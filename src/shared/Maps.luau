--!strict
-- Catálogo de mapas: nombre, modos, tiempos de cruce y luz de cada uno.
-- Los modelos viven en Studio: el que está puesto es Workspace.Mapa y los demás esperan en
-- ServerStorage.Mapas con su id como nombre. Agregar un mapa = una entrada aquí + su modelo.
-- Números de los cruces: propuesta hasta el playtest.

local MapRules = require(script.Parent.MapRules)

-- Tiempos de la Estampida en un mapa (si no trae, se usan los de Config).
export type CrossRules = {
	first: number, -- duración del primer cruce (segundos)
	step: number, -- cuánto se acorta cada cruce (segundos)
	minimum: number, -- duración mínima (segundos)
	count: number, -- cruces por ronda
	coins: number, -- monedas por cruce logrado
}

-- Luz del mapa. La pone cada cliente solo mientras su personaje está en el mapa.
export type Mood = {
	clockTime: number,
	brightness: number,
	exposure: number,
	ambient: Color3,
	outdoorAmbient: Color3,
	airColor: Color3,
	airDecay: Color3,
	airDensity: number,
	airHaze: number,
	sky: { [string]: string }?, -- imágenes del cielo por cara (Ft, Bk, Lf, Rt, Up, Dn)
}

export type MapInfo = {
	name: string,
	modes: { MapRules.Mode },
	color: Color3, -- color del nombre en los menús
	cross: CrossRules?,
	mood: Mood?,
}

local LIST: { [string]: MapInfo } = {
	Patio = {
		name = "PATIO DE LA ESCUELA",
		modes = { "Infection" },
		color = Color3.fromRGB(255, 210, 50),
	},
	Esmeralda = {
		name = "PLANETA ESMERALDA",
		modes = { "Infection" },
		color = Color3.fromRGB(60, 230, 160),
		mood = {
			clockTime = 14.5,
			brightness = 2.4,
			exposure = 0.05,
			ambient = Color3.fromRGB(120, 128, 130),
			outdoorAmbient = Color3.fromRGB(150, 160, 150),
			airColor = Color3.fromRGB(226, 236, 150),
			airDecay = Color3.fromRGB(150, 200, 110),
			airDensity = 0.22,
			airHaze = 0.6,
			-- Pintado con scripts/arte/cielos/esmeralda.py.
			sky = {
				Ft = "rbxassetid://103873817478823",
				Bk = "rbxassetid://118070464884847",
				Lf = "rbxassetid://102488824418980",
				Rt = "rbxassetid://99861452477226",
				Up = "rbxassetid://105082010524743",
				Dn = "rbxassetid://140460172575666",
			},
		},
	},
	Arcade = {
		name = "DENTRO DEL ARCADE",
		modes = { "Stampede" },
		color = Color3.fromRGB(240, 90, 220),
		cross = { first = 38, step = 3, minimum = 28, count = 4, coins = 6 },
		mood = {
			clockTime = 0,
			brightness = 1.2,
			exposure = 0.15,
			ambient = Color3.fromRGB(128, 110, 176),
			outdoorAmbient = Color3.fromRGB(132, 116, 186),
			airColor = Color3.fromRGB(54, 30, 96),
			airDecay = Color3.fromRGB(28, 14, 60),
			airDensity = 0.24,
			airHaze = 1,
		},
	},
}

local Maps = {
	DEFAULT = "Patio", -- el modelo de Workspace.Mapa que no dice su id
	ORDER = table.freeze({ "Patio", "Esmeralda", "Arcade" }), -- orden en los menús
	LIST = LIST,
}

function Maps.get(id: unknown): MapInfo?
	if typeof(id) ~= "string" then
		return nil
	end
	return LIST[id]
end

function Maps.modesOf(id: string): { MapRules.Mode }
	local info = LIST[id]
	return if info then info.modes else {}
end

return table.freeze(Maps)
