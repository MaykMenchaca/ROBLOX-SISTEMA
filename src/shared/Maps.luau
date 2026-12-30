--!strict
-- Catálogo de mapas: nombre, modos, tiempos de cruce y luz de cada uno.
-- Los modelos viven en Studio: el que está puesto es Workspace.Mapa y los demás esperan en
-- ServerStorage.Mapas con su id como nombre. Agregar un mapa = una entrada aquí + su modelo.
-- Números de los cruces: propuesta hasta el playtest.

local MapEventRules = require(script.Parent.MapEventRules)
local MapRules = require(script.Parent.MapRules)

-- Tiempos de la Estampida en un mapa (si no trae, se usan los de Config).
export type CrossRules = {
	first: number, -- duración del primer cruce (segundos)
	step: number, -- cuánto se acorta cada cruce (segundos)
	minimum: number, -- duración mínima (segundos)
	count: number, -- cruces por ronda
	coins: number, -- monedas por cruce logrado
}

-- Neblina que tapa lo lejano: a `start` studs empieza y a `finish` ya no se ve nada detrás.
export type Fog = { color: Color3, start: number, finish: number }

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
	fog: Fog?, -- si trae, se usa en lugar del aire (air…): se ve clara también de noche
	sky: { [string]: string }?, -- imágenes del cielo por cara (Ft, Bk, Lf, Rt, Up, Dn)
}

export type MapInfo = {
	name: string,
	modes: { MapRules.Mode },
	color: Color3, -- color del nombre en los menús
	photo: string?, -- foto para la tarjeta de votar
	cross: CrossRules?,
	crossNews: string?, -- aviso desde el segundo cruce (qué cambió en el mapa)
	mood: Mood?,
	event: MapEventRules.EventInfo?, -- evento durante la ronda (lo corre MapEventService)
	flashlight: boolean?, -- humanos con linterna y zombies con ojos que brillan
}

local LIST: { [string]: MapInfo } = {
	Patio = {
		name = "PATIO DE LA ESCUELA",
		photo = "rbxassetid://132607577722979",
		modes = { "Infection" },
		color = Color3.fromRGB(255, 210, 50),
	},
	Esmeralda = {
		name = "PLANETA ESMERALDA",
		photo = "rbxassetid://131633607093326",
		modes = { "Infection" },
		color = Color3.fromRGB(60, 230, 160),
		event = { kind = "Tide", duration = 20, every = 32 },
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
	Ciudad = {
		name = "CIUDAD INVADIDA",
		photo = "rbxassetid://135704273775808",
		modes = { "Infection" },
		color = Color3.fromRGB(170, 120, 255),
		event = { kind = "Blackout", duration = 15, every = 32 },
	},
	Arcade = {
		name = "DENTRO DEL ARCADE",
		photo = "rbxassetid://103171236592253",
		modes = { "Stampede" },
		color = Color3.fromRGB(240, 90, 220),
		cross = { first = 54, step = 3, minimum = 45, count = 4, coins = 6 },
		crossNews = "¡ENTRA OTRA BOLA!",
		mood = {
			clockTime = 14, -- de noche Roblox apaga el cielo pintado
			brightness = 1.2,
			exposure = 0.15,
			ambient = Color3.fromRGB(150, 132, 200),
			outdoorAmbient = Color3.fromRGB(160, 140, 210),
			airColor = Color3.fromRGB(190, 70, 190),
			airDecay = Color3.fromRGB(90, 30, 130),
			airDensity = 0.2,
			airHaze = 0,
			-- Pintado con scripts/arte/cielos/arcade.py.
			sky = {
				Ft = "rbxassetid://131500831644345",
				Bk = "rbxassetid://76737479991300",
				Lf = "rbxassetid://122925310778609",
				Rt = "rbxassetid://96891918560329",
				Up = "rbxassetid://124058264804710",
				Dn = "rbxassetid://116041940037263",
			},
		},
	},
	Pueblo = {
		name = "PUEBLO DE LA NIEBLA",
		photo = "rbxassetid://103295341661781",
		modes = { "Infection" },
		color = Color3.fromRGB(150, 175, 255),
		event = { kind = "Fog", duration = 18, every = 32 },
		flashlight = true,
		-- Noche azul que sí deja ver en un teléfono.
		mood = {
			clockTime = 14, -- de noche Roblox apaga el cielo pintado
			brightness = 0.9,
			exposure = 0,
			ambient = Color3.fromRGB(78, 88, 128),
			outdoorAmbient = Color3.fromRGB(92, 104, 150),
			airColor = Color3.fromRGB(70, 86, 124),
			airDecay = Color3.fromRGB(36, 44, 80),
			airDensity = 0.28,
			airHaze = 1.2,
			fog = { color = Color3.fromRGB(48, 66, 118), start = 40, finish = 620 },
			sky = {
				Ft = "rbxassetid://119959440031084",
				Bk = "rbxassetid://118157978775642",
				Lf = "rbxassetid://118790013273645",
				Rt = "rbxassetid://73461270902985",
				Up = "rbxassetid://122976357215806",
				Dn = "rbxassetid://104606139728254",
			},
		},
	},
	Hospital = {
		name = "HOSPITAL EN CUARENTENA",
		photo = "rbxassetid://81760941053193",
		modes = { "Infection" },
		color = Color3.fromRGB(110, 205, 195),
		event = { kind = "Blackout", duration = 16, every = 32 },
		flashlight = true,
		-- Adentro mandan los focos; afuera, la misma noche del pueblo.
		mood = {
			clockTime = 14, -- de noche Roblox apaga el cielo pintado
			brightness = 0.5,
			exposure = 0,
			ambient = Color3.fromRGB(92, 100, 104),
			outdoorAmbient = Color3.fromRGB(84, 96, 130),
			airColor = Color3.fromRGB(70, 86, 124),
			airDecay = Color3.fromRGB(36, 44, 80),
			airDensity = 0.28,
			airHaze = 1.2,
			fog = { color = Color3.fromRGB(48, 66, 118), start = 40, finish = 620 },
			sky = {
				Ft = "rbxassetid://119959440031084",
				Bk = "rbxassetid://118157978775642",
				Lf = "rbxassetid://118790013273645",
				Rt = "rbxassetid://73461270902985",
				Up = "rbxassetid://122976357215806",
				Dn = "rbxassetid://104606139728254",
			},
		},
	},
	Salon = {
		name = "SALÓN GIGANTE",
		photo = "rbxassetid://97313535129721",
		modes = { "Infection" },
		color = Color3.fromRGB(255, 176, 60),
		event = { kind = "Wind", duration = 16, every = 32 },
		-- Luz cálida: con la azulada de siempre, las paredes se ven grises.
		mood = {
			clockTime = 15,
			brightness = 2.2,
			exposure = 0,
			ambient = Color3.fromRGB(176, 164, 148),
			outdoorAmbient = Color3.fromRGB(206, 194, 176),
			airColor = Color3.fromRGB(255, 240, 214),
			airDecay = Color3.fromRGB(220, 200, 170),
			airDensity = 0.05,
			airHaze = 0,
		},
	},
}

local Maps = {
	DEFAULT = "Patio", -- el modelo de Workspace.Mapa que no dice su id
	ORDER = table.freeze({ "Ciudad", "Esmeralda", "Arcade", "Pueblo", "Hospital", "Salon" }), -- orden en los menús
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

-- ¿Está ese mapa en la lista de los que ya tienen modelo (atributo MapList)? Sin lista, sí.
function Maps.isInstalled(list: unknown, id: string): boolean
	return typeof(list) ~= "string" or table.find(string.split(list, ","), id) ~= nil
end

return table.freeze(Maps)
