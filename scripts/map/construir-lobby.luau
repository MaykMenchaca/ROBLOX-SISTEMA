--!strict
--[[
	Construye el lobby "Plaza urbana nocturna" (lobby-6): la isla donde esperan los jugadores,
	con estilo urbano de neón (materiales oscuros y acentos que brillan).
	Descripción y medidas: docs/mapas/lobby.md.

	Cómo usarlo: en Studio, en modo EDICIÓN (sin darle a Play), guarda antes una versión
	del lugar y ejecuta este archivo UNA vez (barra de comandos o execute_luau).
	Si se vuelve a ejecutar, rehace el lobby sin duplicar nada. El SpawnLocation que ya exista
	fuera de Mapa se respeta: solo se mueve al centro del lobby (si no hay ninguno, se crea).

	Cómo está organizado:
	  1. Colores.
	  2. Funciones para fabricar piezas (iguales a las del patio).
	  3. Un bloque por cada zona del lobby. Aquí se cambia el diseño.
	  4. Revisiones (cantidad de piezas y punto de aparición libre).
	  5. Construcción en Studio.

	Las posiciones se cuentan desde el centro del lobby, que en el mundo es (300, ·, 260).
	Norte = Z negativa (hacia el patio). La isla flota: la cara de arriba del pasto queda en
	Y mundial 60 (BASE_Y = 59). Debajo hay una losa invisible de regreso: quien cae de la isla
	la toca y vuelve al punto de aparición. Se quitó lo escolar (bardas, valla, mirador con
	telescopio, regalos y guirnaldas). Los jugadores aparecen mirando al sur, hacia el letrero.
]]

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

assert(not RunService:IsRunning(), "Ejecuta este script en modo edición, no durante una prueba.")

local VERSION = "lobby-6"
local CENTER_X = 300
local CENTER_Z = 260
local BASE_Y = 59 -- la cara de arriba del pasto queda en Y mundial 60
local ISLAND_DIAMETER = 160
local ISLAND_RADIUS = ISLAND_DIAMETER / 2
local MAX_PIECES = 1200
local TRAMPOLINE_TAG = "Trampoline"
local RETURN_TAG = "LobbyReturn"
local PRACTICE_TAG = "BuffPractice" -- Config.BUFF_PRACTICE_TAG
local TRAINING_PAD_TAG = "TrainingPad" -- Config.TRAINING_PAD_TAG
local TRAINING_DUMMY_TAG = "TrainingDummy" -- Config.TRAINING_DUMMY_TAG
local RETURN_ATTRIBUTE = "ReturnCFrame"
local RETURN_LIFT = 3
-- Copiados de otros lugares para las revisiones de la sección 4.
local PATIO_EDGE_Z = 117 -- barda norte del patio (docs/mapas/patio.md)
local AFK_MAX_STEP = 60 -- Config.luau

-- El punto de aparición está en el centro de la isla, mirando al sur (hacia el letrero).
-- Se calcula antes de construir las piezas: la losa de regreso lo guarda como atributo.
local SPAWN_LOCAL = Vector3.new(0, 0, 0)
local SPAWN_CFRAME = CFrame.new(CENTER_X + SPAWN_LOCAL.X, BASE_Y + 1.2, CENTER_Z + SPAWN_LOCAL.Z)
	* CFrame.Angles(0, math.pi, 0)

----------------------------------------------------------------------------------------------
-- 1. Colores
----------------------------------------------------------------------------------------------

local function look(r: number, g: number, b: number, material: Enum.Material?, alpha: number?)
	return {
		color = Color3.fromRGB(r, g, b),
		material = material or Enum.Material.SmoothPlastic,
		transparency = alpha or 0,
	}
end

-- Estilo urbano con neón: pocos colores, materiales oscuros y acentos que brillan.
local CARBON = look(34, 36, 42, Enum.Material.Metal)
local GRAFITO = look(58, 61, 70)
local CONCRETO = look(112, 116, 124, Enum.Material.Concrete)
local CONCRETO_OSCURO = look(76, 79, 88, Enum.Material.Concrete)
local MADERA_OSCURA = look(92, 66, 46, Enum.Material.WoodPlanks)
local FONDO = look(18, 19, 24) -- casi negro, para los letreros
local NEGRO = look(45, 45, 52)
local METAL = look(168, 172, 180, Enum.Material.Metal)
local DORADO = look(196, 158, 72, Enum.Material.Metal) -- solo la moneda de la tienda
local ORO = look(236, 190, 84)
-- Neón: solo estos tres en todo el lobby (y el blanco de "EL"). Verde = principal, morado = secundario.
local NEON_VERDE = look(96, 220, 70, Enum.Material.Neon)
local NEON_MORADO = look(138, 70, 235, Enum.Material.Neon)
local LUZ_CALIDA = look(255, 214, 150, Enum.Material.Neon) -- focos pequeños
-- Naturaleza, en tonos apagados
local PASTO = look(74, 112, 70, Enum.Material.Grass)
local TIERRA = look(84, 68, 56, Enum.Material.Ground)
local TRONCO = look(78, 58, 44, Enum.Material.Wood)
local HOJA = look(52, 96, 62, Enum.Material.Grass)
local HOJA_CLARA = look(76, 122, 74, Enum.Material.Grass)
local PINO = look(38, 80, 70, Enum.Material.Grass)
local PINO_OSCURO = look(30, 64, 56, Enum.Material.Grass)
local COPA_MORADA = look(96, 66, 140, Enum.Material.Grass)
local COPA_MORADA_CLARA = look(122, 92, 168, Enum.Material.Grass)
local COPA_MORADA_OSCURA = look(74, 48, 112, Enum.Material.Grass)
local PIEDRA = look(98, 98, 106, Enum.Material.Slate)
local ROCA_OSCURA = look(62, 62, 72, Enum.Material.Slate)
local SOMBRA = look(40, 36, 44, Enum.Material.SmoothPlastic, 0.82)
local INVISIBLE = look(255, 255, 255, Enum.Material.SmoothPlastic, 1)
-- Letras de los letreros
local TINTA_VERDE = Color3.fromRGB(150, 255, 120)
local TINTA_BLANCA = Color3.fromRGB(238, 240, 246)

----------------------------------------------------------------------------------------------
-- 2. Funciones para fabricar piezas
----------------------------------------------------------------------------------------------

-- "Solid" choca. "Deco" es solo adorno: no choca, no la detectan los rayos y no da sombra.
-- "Spawn" y "Zone" son marcas invisibles.
local pieces = {}

local function add(name: string, size: Vector3, position: Vector3, appearance, kind: string?)
	local piece = {
		name = name,
		size = size,
		position = position + Vector3.new(CENTER_X, BASE_Y, CENTER_Z),
		look = appearance,
		kind = kind or "Solid",
		shape = "Block",
		rotation = Vector3.new(0, 0, 0), -- grados
		text = nil, -- letrero (SurfaceGui)
		face = nil, -- cara del letrero
		ink = nil, -- color de las letras
		power = nil, -- fuerza del trampolín
		light = nil, -- alcance de la luz
		skillId = nil, -- habilidad que presta el pedestal (TrainingService)
		dummy = false, -- aquí pone el servidor un muñeco de práctica
		floating = nil, -- texto flotante: { título, detalle, color }
		buffId = nil, -- power-up de práctica (BuffService pone la esfera aquí)
	}
	table.insert(pieces, piece)
	return piece
end

-- Caja descrita por sus bordes: de x1 a x2, de y1 a y2 y de z1 a z2.
local function box(
	name: string,
	x1: number,
	x2: number,
	y1: number,
	y2: number,
	z1: number,
	z2: number,
	appearance,
	kind: string?
)
	return add(
		name,
		Vector3.new(math.abs(x2 - x1), math.abs(y2 - y1), math.abs(z2 - z1)),
		Vector3.new((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2),
		appearance,
		kind
	)
end

-- Cilindro de pie (poste, disco, mesa redonda...).
local function pole(
	name: string,
	diameter: number,
	x: number,
	y1: number,
	y2: number,
	z: number,
	appearance,
	kind: string?
)
	local piece = add(
		name,
		Vector3.new(diameter, y2 - y1, diameter),
		Vector3.new(x, (y1 + y2) / 2, z),
		appearance,
		kind
	)
	piece.shape = "Pole"
	return piece
end

-- Cilindro acostado: axis "X" o "Z" es la dirección en la que se alarga.
local function tube(
	name: string,
	axis: string,
	diameter: number,
	length: number,
	position: Vector3,
	appearance,
	kind: string?
)
	local piece = add(name, Vector3.new(length, diameter, diameter), position, appearance, kind)
	piece.shape = "Cylinder"
	if axis == "Z" then
		piece.rotation = Vector3.new(0, 90, 0)
	end
	return piece
end

local function ball(
	name: string,
	diameter: number,
	x: number,
	y: number,
	z: number,
	appearance,
	kind: string?
)
	local piece = add(
		name,
		Vector3.new(diameter, diameter, diameter),
		Vector3.new(x, y, z),
		appearance,
		kind or "Deco"
	)
	piece.shape = "Ball"
	return piece
end

-- Atajos para lo pequeño: siempre son adorno (no chocan ni dan sombra).
local function deco(
	name: string,
	x1: number,
	x2: number,
	y1: number,
	y2: number,
	z1: number,
	z2: number,
	appearance
)
	return box(name, x1, x2, y1, y2, z1, z2, appearance, "Deco")
end

local function disc(
	name: string,
	diameter: number,
	x: number,
	y1: number,
	y2: number,
	z: number,
	appearance
)
	return pole(name, diameter, x, y1, y2, z, appearance, "Deco")
end

-- Sombra suave pintada en el suelo, debajo de árboles y muebles.
local function shadow(x: number, z: number, diameter: number)
	disc("Sombra", diameter, x, 1, 1.13, z, SOMBRA)
end

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

-- Barra inclinada entre dos puntos (pasamanos, cadenas, ramas, patas abiertas).
local function beam(name: string, a: Vector3, b: Vector3, thick: number, appearance)
	local dx, dy, dz = b.X - a.X, b.Y - a.Y, b.Z - a.Z
	local flat = math.sqrt(dx * dx + dz * dz)
	local length = math.sqrt(flat * flat + dy * dy)
	local piece = add(
		name,
		v(thick, thick, length),
		v((a.X + b.X) / 2, (a.Y + b.Y) / 2, (a.Z + b.Z) / 2),
		appearance,
		"Deco"
	)
	piece.rotation = v(-math.deg(math.atan2(dy, flat)), math.deg(math.atan2(dx, dz)), 0)
	return piece
end

local function stone(x: number, z: number, size: number)
	ball("Piedra", size, x, 1, z, PIEDRA)
end

local function treeBase(x: number, z: number)
	shadow(x, z, 10)
	disc("AlcorqueAro", 5.5, x, 1, 1.15, z, NEON_MORADO)
	disc("Alcorque", 5, x, 1, 1.18, z, TIERRA)
	for _, o in ipairs({ { 1, 0.2 }, { -0.5, 0.9 } }) do
		beam(
			"Raiz",
			v(x + o[1] * 0.5, 2.2, z + o[2] * 0.5),
			v(x + o[1] * 2.1, 1.1, z + o[2] * 2.1),
			0.55,
			TRONCO
		)
	end
	stone(x - 1.9, z - 1.2, 1)
end

local function roundTree(x: number, z: number, height: number, leaves)
	treeBase(x, z)
	pole("Tronco", 1.9, x, 1, 1 + height * 0.6, z, TRONCO)
	disc("Tronco", 1.4, x, 1 + height * 0.6, 2 + height, z, TRONCO)
	beam("Rama", v(x, height * 0.7, z), v(x + 2.6, height + 1.5, z + 0.8), 0.6, TRONCO)
	beam("Rama", v(x, height * 0.6, z), v(x - 2.4, height, z - 1), 0.55, TRONCO)
	ball("Copa", 7.5, x, 3.4 + height, z, leaves)
	ball("Copa", 5.2, x + 3, 1.8 + height, z + 1, HOJA_CLARA)
	ball("Copa", 4.8, x - 2.8, 1.6 + height, z - 1.2, HOJA)
	ball("Copa", 4.4, x - 0.8, 5.8 + height, z + 0.8, HOJA_CLARA)
	ball("Copa", 4, x + 1, 2.6 + height, z - 2.8, leaves)
	ball("Copa", 3.8, x - 1.2, 2.4 + height, z + 2.8, leaves)
	for i, o in ipairs({ { 3.4, 4.6, 1 }, { -3, 4, 1.5 }, { 0.5, 7.4, -1.5 }, { 2, 2, 3 } }) do
		ball(
			"Follaje",
			2,
			x + o[1],
			o[2] + height,
			z + o[3],
			if i % 2 == 0 then HOJA else HOJA_CLARA
		)
	end
end

local function pineTree(x: number, z: number)
	treeBase(x, z)
	pole("Tronco", 1.8, x, 1, 5, z, TRONCO)
	for i, width in ipairs({ 9, 7.4, 5.8, 4.2, 2.6 }) do
		local y = 2.6 + i * 2.2
		disc("Pino", width, x, y, y + 1.2, z, PINO)
		disc("Pino", width * 0.68, x, y + 1.2, y + 2.2, z, PINO_OSCURO)
	end
	ball("Pinia", 0.8, x + 4, 4.6, z + 1, TRONCO)
	ball("Pinia", 0.8, x - 2.6, 6.8, z - 2.4, TRONCO)
end

local function purpleTree(x: number, z: number)
	treeBase(x, z)
	local pale, mid, deep = COPA_MORADA_CLARA, COPA_MORADA, COPA_MORADA_OSCURA
	pole("Tronco", 1.5, x, 1, 7, z, TRONCO)
	beam("Rama", v(x, 6, z), v(x + 2.4, 10, z - 1), 0.7, TRONCO)
	beam("Rama", v(x, 6, z), v(x - 2.4, 10, z + 1), 0.7, TRONCO)
	ball("Copa", 6.5, x, 11.4, z, mid)
	ball("Copa", 4.8, x + 2.8, 10.2, z - 1, pale)
	ball("Copa", 4.4, x - 2.8, 10.2, z + 1, deep)
	ball("Copa", 3.8, x, 10, z + 2.6, pale)
	ball("Copa", 3.6, x + 0.6, 13.8, z - 0.8, pale)
	for i, o in ipairs({ { 3.6, 12, 1 }, { -3.2, 12.2, -1 }, { 1, 13.4, 2.2 }, { -1, 9, -3 } }) do
		ball("Follaje", 1.8, x + o[1], o[2], z + o[3], if i % 2 == 0 then deep else mid)
	end
end

local function bench(x: number, z: number, axis: string, appearance, back: number?)
	local side = back or 1
	local function part(
		name: string,
		u1: number,
		u2: number,
		y1: number,
		y2: number,
		t1: number,
		t2: number,
		paint,
		kind: string?
	)
		if axis == "X" then
			box(name, x + u1, x + u2, y1, y2, z + t1 * side, z + t2 * side, paint, kind)
		else
			box(name, x + t1 * side, x + t2 * side, y1, y2, z + u1, z + u2, paint, kind)
		end
	end
	for _, t in ipairs({ -0.75, 0, 0.75 }) do
		part("BancaTablon", -3.6, 3.6, 2.6, 3, t - 0.32, t + 0.32, appearance)
	end
	for _, y in ipairs({ 3.8, 4.8 }) do
		part("BancaRespaldo", -3.6, 3.6, y, y + 0.7, 1.15, 1.45, appearance, "Deco")
	end
	for _, u in ipairs({ -3, 3 }) do
		part("BancaPata", u - 0.2, u + 0.2, 1, 2.6, -0.9, -0.6, NEGRO, "Deco")
		part("BancaPata", u - 0.2, u + 0.2, 1, 5.6, 1.45, 1.75, NEGRO, "Deco")
		part("BancaTravesano", u - 0.2, u + 0.2, 1.6, 1.9, -0.9, 1.6, NEGRO, "Deco")
		part("Descansabrazo", u - 0.25, u + 0.25, 3.9, 4.15, -1, 1.5, GRAFITO, "Deco")
		part("BancaPata", u - 0.15, u + 0.15, 3, 3.9, -0.95, -0.7, NEGRO, "Deco")
	end
end

local function farola(x: number, z: number)
	disc("FarolBase", 1.8, x, 1, 1.5, z, CARBON)
	pole("Farol", 0.6, x, 1.5, 9, z, CARBON)
	disc("FarolLuz", 0.6, x, 9, 12, z, LUZ_CALIDA).light = 16
	disc("FarolTapa", 0.9, x, 12, 12.3, z, CARBON)
end

local function trampoline(x: number, z: number, power: number)
	shadow(x, z, 11.5)
	pole("TrampolinBase", 9, x, 1, 2.1, z, CARBON)
	disc("TrampolinAro", 7.3, x, 2.1, 2.42, z, NEON_VERDE)
	local mat = pole("TrampolinLona", 6.6, x, 2.1, 2.5, z, NEGRO)
	mat.power = power
	disc("TrampolinCentro", 2.4, x, 2.5, 2.54, z, NEON_MORADO)
	disc("TrampolinCentro", 1.8, x, 2.5, 2.58, z, NEGRO)
	for i = 0, 7 do
		local a = i * math.pi / 4
		local pad = add(
			"TrampolinCojin",
			v(1.7, 0.35, 0.7),
			v(x + math.cos(a) * 4.3, 2.25, z + math.sin(a) * 4.3),
			GRAFITO,
			"Deco"
		)
		pad.rotation = v(0, 90 - math.deg(a), 0)
	end
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		beam(
			"TrampolinPata",
			v(x + math.cos(a) * 4.3, 2, z + math.sin(a) * 4.3),
			v(x + math.cos(a) * 5.3, 1, z + math.sin(a) * 5.3),
			0.4,
			NEGRO
		)
	end
end

-- Guirnalda de focos: un cable que cuelga en curva entre dos postes, con 7 foquitos.
local function guirnalda(a: Vector3, b: Vector3)
	local function at(t: number): Vector3
		return a:Lerp(b, t) - v(0, 10 * t * (1 - t), 0)
	end
	for i = 0, 7 do
		beam("GuirnaldaCable", at(i / 8), at((i + 1) / 8), 0.12, NEGRO)
		if i > 0 then
			local p = at(i / 8)
			ball("GuirnaldaFoco", 0.6, p.X, p.Y - 0.35, p.Z, LUZ_CALIDA)
		end
	end
end

----------------------------------------------------------------------------------------------
-- 3. Zonas del lobby
----------------------------------------------------------------------------------------------
-- Isla circular de 160 de diámetro (radio 80). El centro queda libre para esperar.

-- 3.1 Isla flotante --------------------------------------------------------------------------------

-- El pasto: la cara de arriba queda en Y mundial 60 (Y local 1, BASE_Y = 59).
pole("IslaPasto", ISLAND_DIAMETER, 0, -1, 1, 0, PASTO)
-- La orilla de tierra, justo debajo del pasto.
pole("IslaOrilla", ISLAND_DIAMETER + 1, 0, -3, -1, 0, TIERRA, "Deco")
-- La roca se estrecha hacia abajo en tramos de 8 studs.
for i, diameter in ipairs({ 150, 124, 94, 60, 28 }) do
	local top = -3 - 8 * (i - 1)
	pole(
		"IslaRoca",
		diameter,
		0,
		top - 8,
		top,
		0,
		if i % 2 == 0 then ROCA_OSCURA else PIEDRA,
		"Deco"
	)
end
-- Borde bajo con tira de luz: nadie se cae por accidente, pero se puede saltar.
for i = 0, 47 do
	local a = i * 2 * math.pi / 48
	local x, z = math.cos(a) * 78, math.sin(a) * 78
	local borde = add("Borde", v(1.6, 2.5, 10.6), v(x, 2.25, z), CARBON)
	borde.rotation = v(0, -math.deg(a), 0) -- el largo queda tangente a la orilla
	local tira = add(
		"BordeNeon",
		v(0.5, 0.2, 10.3),
		v(x, 3.6, z),
		if i % 4 == 0 then NEON_MORADO else NEON_VERDE,
		"Deco"
	)
	tira.rotation = borde.rotation
end

-- 3.2 Plaza del centro (alrededor del punto de aparición) y caminos --------------------------------

-- Cada aro de luz es un disco de neón tapado por otro un poco más chico.
disc("Plaza", 46, 0, 1, 1.1, 0, CONCRETO_OSCURO)
disc("PlazaAro", 32, 0, 1.1, 1.13, 0, NEON_VERDE)
disc("Plaza", 31, 0, 1.1, 1.16, 0, CONCRETO)
disc("PlazaAro", 14, 0, 1.16, 1.19, 0, NEON_MORADO)
disc("Plaza", 13.4, 0, 1.16, 1.22, 0, CARBON)
-- Caminos hacia la tienda (este), el tablero (oeste) y el letrero (sur), con línea de luz a los lados.
for _, c in ipairs({ { 21, 46 }, { -57, -21 } }) do
	deco("Camino", c[1], c[2], 1, 1.06, -4, 4, CONCRETO_OSCURO)
	for _, z in ipairs({ -4, 4 }) do
		deco("CaminoLuz", c[1] + 1.5, c[2] - 1.5, 1, 1.09, z - 0.15, z + 0.15, NEON_VERDE)
	end
end
deco("Camino", -4, 4, 1, 1.06, 21, 42, CONCRETO_OSCURO)
for _, x in ipairs({ -4, 4 }) do
	deco("CaminoLuz", x - 0.15, x + 0.15, 1, 1.09, 22.8, 42, NEON_VERDE)
end

-- 3.3 Letrero gigante "ATRAPA AL HUMANO" en el sur --------------------------------------------------------
-- Cada letra es una cuadrícula de 5 x 7 cubos; las filas seguidas se juntan en una sola caja.

-- Ya no hay barda sur: dos pilares sostienen el letrero y un zócalo une sus bases.
for _, side in ipairs({ -1, 1 }) do
	box("LetreroPilar", side * 52 - 2, side * 52 + 2, 1, 15, 42.8, 45.8, CARBON)
	deco("LetreroPilarLuz", side * 52 - 0.2, side * 52 + 0.2, 1.4, 12.6, 42.6, 42.8, NEON_MORADO)
end
box("LetreroBase", -57, 57, 13, 15, 43.6, 45, CARBON, "Deco")

local FONT = {
	A = { "01110", "10001", "10001", "11111", "10001", "10001", "10001" },
	H = { "10001", "10001", "10001", "11111", "10001", "10001", "10001" },
	L = { "10000", "10000", "10000", "10000", "10000", "10000", "11111" },
	M = { "10001", "11011", "10101", "10101", "10001", "10001", "10001" },
	N = { "10001", "11001", "10101", "10101", "10011", "10001", "10001" },
	O = { "01110", "10001", "10001", "10001", "10001", "10001", "01110" },
	P = { "11110", "10001", "10001", "11110", "10000", "10000", "10000" },
	R = { "11110", "10001", "10001", "11110", "10100", "10010", "10001" },
	T = { "11111", "00100", "00100", "00100", "00100", "00100", "00100" },
	U = { "10001", "10001", "10001", "10001", "10001", "10001", "01110" },
}
local BLANCO_NEON = look(235, 238, 242, Enum.Material.Neon) -- solo para "ATRAPA AL"
local CONTORNO_BLANCO = look(70, 74, 86)
local CONTORNO_VERDE = look(24, 74, 28)
local CUBE = 1.5 -- tamaño de cada cubito de la letra
local LETTER_GAP = 1.8
local WORD_GAP = 5
local SIGN_TOP = 42 -- altura de arriba del tablero

-- Tablero de fondo (sobre los pilares) con marco y una tira de luz por dentro
box("LetreroFondo", -57, 57, 15, SIGN_TOP, 43.6, 45, FONDO, "Deco")
box("LetreroMarco", -58, 58, SIGN_TOP - 0.6, SIGN_TOP + 0.6, 43.2, 45.2, CARBON, "Deco")
box("LetreroMarco", -58, 58, 14.4, 15.6, 43.2, 45.2, CARBON, "Deco")
deco("LetreroLuz", -56.8, 56.8, SIGN_TOP - 0.9, SIGN_TOP - 0.6, 43.3, 43.6, NEON_MORADO)
deco("LetreroLuz", -56.8, 56.8, 15.6, 15.9, 43.3, 43.6, NEON_MORADO)
for _, side in ipairs({ -1, 1 }) do
	local x = side * 57.4
	box("LetreroMarco", x - 0.6, x + 0.6, 14.4, SIGN_TOP + 0.6, 43.1, 45.3, CARBON, "Deco")
	deco(
		"LetreroLuz",
		side * 56.65 - 0.15,
		side * 56.65 + 0.15,
		15.9,
		SIGN_TOP - 0.9,
		43.3,
		43.6,
		NEON_MORADO
	)
end

-- Texto a dibujar, un renglón por entrada. El jugador mira al sur, así que la izquierda de su
-- pantalla es +X: la primera letra va en el lado este.
local lines = {
	{ text = "ATRAPA AL", top = 40.2, paint = BLANCO_NEON, edge = CONTORNO_BLANCO },
	{ text = "HUMANO", top = 27.3, paint = NEON_VERDE, edge = CONTORNO_VERDE },
}
for _, line in ipairs(lines) do
	local width = -LETTER_GAP
	for ci = 1, #line.text do
		local isSpace = string.sub(line.text, ci, ci) == " "
		width = width + (if isSpace then WORD_GAP - LETTER_GAP else 5 * CUBE + LETTER_GAP)
	end
	local cursor = width / 2
	for ci = 1, #line.text do
		local letter = string.sub(line.text, ci, ci)
		if letter == " " then
			cursor = cursor - (WORD_GAP - LETTER_GAP)
			continue
		end
		-- Un tramo igual en filas seguidas es una sola pieza alta: así el letrero pesa menos.
		local open: { [string]: number } = {} -- "columna-columna" → fila donde empezó
		for row = 1, 8 do
			local bits = FONT[letter][row] or "00000" -- la fila 8 está vacía: cierra lo que siga abierto
			local now: { [string]: boolean } = {}
			for first, run, after in string.gmatch(bits, "()(1+)()") do
				local _ = run
				now[`{first}-{(after :: any) - 1}`] = true
			end
			for key, from in pairs(open) do
				if not now[key] then
					local first = tonumber(string.sub(key, 1, 1)) :: number
					local last = tonumber(string.sub(key, 3, 3)) :: number
					-- La columna 1 es la del lado este (X mayor)
					local xEast = cursor - (first - 1) * CUBE
					local xWest = cursor - last * CUBE
					local high = line.top - (from - 1) * CUBE
					local low = line.top - (row - 1) * CUBE
					box("Letra", xWest, xEast, low, high, 42.4, 43.6, line.paint, "Deco")
					box(
						"LetraContorno",
						xWest - 0.4,
						xEast + 0.4,
						low - 0.4,
						high + 0.4,
						43,
						44,
						line.edge,
						"Deco"
					)
					open[key] = nil
				end
			end
			for key in pairs(now) do
				open[key] = open[key] or row
			end
		end
		cursor = cursor - 5 * CUBE - LETTER_GAP
	end
end
-- Focos sobre el marco (solo tres dan luz, para cuidar los celulares)
for i = 0, 8 do
	local foco = ball("LetreroFoco", 1, -48 + i * 12, SIGN_TOP + 1, 43.6, LUZ_CALIDA)
	if i % 3 == 1 then
		foco.light = 20
	end
end

-- 3.4 Portal de luz (camino al letrero) ------------------------------------------------------------

local ARCH_Z = 20
local ARCH_RADIUS = 10 -- chico a propósito: desde la aparición no debe tapar el letrero
for _, band in ipairs({
	{ ARCH_RADIUS, 1.6, CARBON }, -- radio, grosor, color
	{ ARCH_RADIUS - 1, 0.4, NEON_VERDE },
	{ ARCH_RADIUS + 1, 0.4, NEON_MORADO },
}) do
	local radius, thick, paint = band[1], band[2], band[3]
	for i = 0, 15 do
		local a1 = math.pi * i / 16
		local a2 = math.pi * (i + 1) / 16
		beam(
			"Portal",
			v(math.cos(a1) * radius, 1 + math.sin(a1) * radius, ARCH_Z),
			v(math.cos(a2) * radius, 1 + math.sin(a2) * radius, ARCH_Z),
			thick,
			paint
		)
	end
end
for _, side in ipairs({ -1, 1 }) do
	local x = side * ARCH_RADIUS
	box("PortalBase", x - 1.7, x + 1.7, 1, 3, ARCH_Z - 1.7, ARCH_Z + 1.7, CARBON)
	deco("PortalBaseLuz", x - 1.8, x + 1.8, 2.4, 2.6, ARCH_Z - 1.8, ARCH_Z + 1.8, NEON_MORADO)
end

-- 3.5 Tablero "Siguiente ronda" en el oeste (texto fijo por ahora) --------------------------------------

box("TableroMarco", -60, -59, 5, 22.5, -17, 17, CARBON, "Deco")
local head = box("TableroTitulo", -59, -58.8, 17, 21.5, -16, 16, FONDO, "Deco")
head.text, head.face, head.ink = "SIGUIENTE RONDA", "Right", TINTA_VERDE
local body = box("TableroTexto", -59, -58.8, 6, 16.4, -16, 16, look(24, 26, 33), "Deco")
body.text, body.face, body.ink = "¡Prepárate!\nLa ronda empieza pronto", "Right", TINTA_BLANCA
for _, y in ipairs({ 5.3, 21.9 }) do
	deco("TableroLuz", -59, -58.7, y, y + 0.3, -16.6, 16.6, NEON_MORADO)
end
for _, z in ipairs({ -15, 15 }) do
	ball("TableroFoco", 0.8, -58.4, 23, z, LUZ_CALIDA).light = 14
end
bench(-46, -8, "Z", MADERA_OSCURA, 1)
bench(-46, 8, "Z", MADERA_OSCURA, 1)
-- Ya no hay barda oeste: dos postes sostienen el tablero.
for _, z in ipairs({ -17.5, 17.5 }) do
	pole("TableroPoste", 1, -59.5, 1, 23, z, CARBON)
end

-- 3.6 Tienda decorativa en el este: kiosco urbano --------------------------------------------------

-- Productos en grises; uno de cada cuatro brilla.
local PRODUCTOS =
	{ CONCRETO, GRAFITO, CONCRETO, NEON_VERDE, GRAFITO, CONCRETO, GRAFITO, NEON_MORADO }
local function producto(index: number)
	return PRODUCTOS[(index - 1) % #PRODUCTOS + 1]
end

box("TiendaFondo", 59, 60, 1, 14, -14, 14, GRAFITO, "Deco")
for level, y in ipairs({ 4, 7.5, 11 }) do
	box("TiendaEstante", 56.5, 59, y, y + 0.5, -13, 13, CARBON)
	for n = 0, 7 do
		local z = -11 + n * 3.1
		box(
			"TiendaProducto",
			57.2,
			58.6,
			y + 0.5,
			y + 2 + (n % 3) * 0.5,
			z,
			z + 1.8,
			producto(n + level * 3),
			"Deco"
		)
	end
end
box("TiendaMostrador", 47, 51, 1, 4.2, -13, 13, CARBON)
deco("TiendaMostradorTapa", 46.6, 51.4, 4.2, 4.6, -13.4, 13.4, MADERA_OSCURA)
deco("TiendaMostradorFrente", 46.4, 47, 1.4, 4, -12, 12, GRAFITO)
deco("TiendaMostradorLuz", 46.2, 46.4, 3.4, 3.6, -12, 12, NEON_VERDE)
for n = 0, 3 do
	local z = -9 + n * 6
	box("TiendaMuestra", 48, 50, 4.6, 6, z, z + 2, GRAFITO, "Deco")
	ball("TiendaMuestraBola", 1.3, 49, 6.6, z + 1, if n % 2 == 0 then NEON_VERDE else NEON_MORADO)
end
-- Toldo de rayas con dos postes y una tira de luz al frente
for n = 0, 13 do
	add(
		"Toldo",
		v(14, 0.4, 2),
		v(44.5, 14.6, -13 + n * 2),
		if n % 2 == 0 then CARBON else GRAFITO,
		"Deco"
	)
end
deco("ToldoLuz", 37.2, 37.5, 14.45, 14.75, -14, 14, NEON_MORADO)
for _, z in ipairs({ -7, 7 }) do
	deco("TiendaLuz", 49.8, 50.2, 14.1, 14.4, z - 4, z + 4, LUZ_CALIDA).light = 20
end
for _, z in ipairs({ -13.5, 13.5 }) do
	pole("TiendaPoste", 0.8, 38, 1, 14, z, CARBON)
end
box("TiendaViga", 37.6, 38.4, 13.4, 14.2, -14, 14, CARBON, "Deco")
local tienda = box("TiendaLetrero", 37.4, 37.8, 15, 20, -9, 9, FONDO, "Deco")
tienda.text, tienda.face, tienda.ink = "TIENDA", "Left", TINTA_VERDE
deco("TiendaLetreroMarco", 37.6, 38, 14.8, 20.2, -9.2, 9.2, NEON_MORADO)
tube("TiendaMoneda", "X", 5, 0.8, v(38, 23.2, 0), DORADO, "Deco")
tube("TiendaMonedaCentro", "X", 3.4, 0.9, v(37.9, 23.2, 0), ORO, "Deco")

-- 3.7 Zona para pasar el rato (norte, frente a las cascadas) ----------------------------------------

for _, side in ipairs({ -1, 1 }) do
	bench(side * 30, -41, "X", MADERA_OSCURA, -1)
	-- Piso de tarima, sillón en L (tarimas con cojines) y mesa baja
	deco("SalaPiso", side * 6.5, side * 21.5, 1, 1.07, -48.4, -35, CONCRETO_OSCURO)
	box("SalaSillon", side * 8, side * 20, 1, 2.1, -47, -44, MADERA_OSCURA)
	box("SalaSillon", side * 17, side * 20, 1, 2.1, -44, -37, MADERA_OSCURA)
	for n = 0, 2 do
		box("SalaCojin", side * (8.2 + n * 3), side * (10.9 + n * 3), 2.1, 2.7, -46.8, -44, GRAFITO)
	end
	for n = 0, 1 do
		box(
			"SalaCojin",
			side * 17,
			side * 19.8,
			2.1,
			2.7,
			-43.8 + n * 3.4,
			-40.6 + n * 3.4,
			GRAFITO
		)
	end
	box("SalaRespaldo", side * 8, side * 20.6, 1, 4.6, -47.6, -47, MADERA_OSCURA)
	box("SalaRespaldo", side * 20, side * 20.6, 1, 4.6, -47, -37, MADERA_OSCURA)
	box("SalaMesa", side * 10, side * 14.4, 1, 2.2, -41.4, -38, CARBON)
	deco("SalaMesaLuz", side * 9.9, side * 14.5, 1.7, 1.85, -41.5, -37.9, NEON_VERDE)
end
-- Guirnaldas de focos en zigzag sobre la zona
local POSTES = { { -24, -35 }, { -12, -50 }, { 0, -35 }, { 12, -50 }, { 24, -35 } }
for i, spot in ipairs(POSTES) do
	pole("GuirnaldaPoste", 0.5, spot[1], 1, 13, spot[2], CARBON)
	local nextSpot = POSTES[i + 1]
	if nextSpot then
		guirnalda(v(spot[1], 12.8, spot[2]), v(nextSpot[1], 12.8, nextSpot[2]))
	end
end

-- 3.8 Para entretenerse: trampolines y parkour de 5 saltos ---------------------------------

trampoline(28, 29, 85)
trampoline(48, 29, 85)

-- Parkour: cinco bloques cada vez más altos (suben 3 cada uno), con un salto de 4 a 5 de hueco
local OBBY = { { -54, 16 }, { -54, 25.5 }, { -45, 25.5 }, { -45, 35 }, { -54, 35 } }
for i, spot in ipairs(OBBY) do
	local x, z, top = spot[1], spot[2], 1 + i * 3
	local glow = if i % 2 == 1 then NEON_VERDE else NEON_MORADO
	box("ObbyBloque", x - 2.5, x + 2.5, 1, top, z - 2.5, z + 2.5, GRAFITO)
	local tapa = deco("ObbyTapa", x - 2.3, x + 2.3, top, top + 0.1, z - 2.3, z + 2.3, CONCRETO)
	tapa.text, tapa.face, tapa.ink = tostring(i), "Top", Color3.fromRGB(26, 70, 30)
	for _, side in ipairs({ -1, 1 }) do
		local ex, ez = x + side * 2.55, z + side * 2.55
		deco("ObbyLuz", ex - 0.1, ex + 0.1, top - 0.3, top - 0.1, z - 2.65, z + 2.65, glow)
		deco("ObbyLuz", x - 2.45, x + 2.45, top - 0.3, top - 0.1, ez - 0.1, ez + 0.1, glow)
	end
end
pole("ObbyMeta", 0.4, -54, 16, 22.5, 35, METAL, "Deco")
deco("ObbyBandera", -54, -49, 20, 22.5, 34.9, 35.1, NEON_MORADO)
-- El letrero se lee desde el centro de la isla (mira al norte)
local obbySign = box("ObbyLetrero", -58, -50, 4, 7, 9.7, 10.1, FONDO, "Deco")
obbySign.text, obbySign.face, obbySign.ink = "PARKOUR", "Front", TINTA_VERDE
deco("ObbyLetreroMarco", -58.2, -49.8, 3.8, 7.2, 9.9, 10.3, NEON_MORADO)
pole("ObbyLetreroPoste", 0.5, -56, 1, 4, 10, CARBON, "Deco")
pole("ObbyLetreroPoste", 0.5, -52, 1, 4, 10, CARBON, "Deco")

-- 3.8b Prueba los poderes: 4 pedestales. La esfera la pone BuffService en la marca invisible.

deco("PracticaPiso", -46, -19.5, 1, 1.07, 11, 18.6, CONCRETO_OSCURO)
for i, p in ipairs({
	{ "Energy", "Llena tu energía" },
	{ "Shield", "No te agarran 3 s" },
	{ "Recharge", "Habilidad lista" },
	{ "Scent", "Marca al más cercano" },
}) do
	local x = -16.2 - i * 6.6
	disc("PracticaAro", 4.5, x, 1, 1.5, 14, if i % 2 == 0 then NEON_MORADO else NEON_VERDE)
	pole("PracticaPedestal", 4, x, 1, 1.8, 14, CARBON)
	local marca = box("PracticaMarca", x - 0.5, x + 0.5, 4, 5, 13.5, 14.5, INVISIBLE, "Deco")
	marca.buffId = p[1]
	local cartel = deco("PracticaCartel", x - 3.1, x + 3.1, 9.3, 12.3, 18, 18.3, FONDO)
	cartel.text, cartel.face, cartel.ink = p[2], "Front", TINTA_BLANCA
end
local titulo = deco("PracticaTitulo", -45.7, -19.7, 12.6, 15.3, 18, 18.3, FONDO)
titulo.text, titulo.face, titulo.ink = "PRUEBA LOS PODERES", "Front", TINTA_VERDE
deco("PracticaLuz", -45.7, -19.7, 15.3, 15.55, 17.9, 18.3, NEON_VERDE)
deco("PracticaLuz", -45.7, -19.7, 9, 9.25, 17.9, 18.3, NEON_MORADO)
for _, x in ipairs({ -45.9, -19.5 }) do
	pole("PracticaPoste", 0.5, x, 1, 15.7, 18.2, CARBON)
end

-- 3.8c Prueba las habilidades: 4 pedestales que las prestan y 3 muñecos (los pone el servidor).

deco("EntrenaPiso", -46, -19.5, 1, 1.07, -14, -8, CONCRETO_OSCURO)
deco("EntrenaPiso", -46, -19.5, 1, 1.07, -29, -21, CONCRETO_OSCURO)
deco("EntrenaLuz", -46, -19.5, 1.07, 1.12, -20.9, -20.7, NEON_MORADO)
local TINTA_HUMANO = Color3.fromRGB(110, 190, 255)
for i, p in ipairs({
	{ "Water", "PISTOLA DE AGUA", "Humano", TINTA_HUMANO },
	{ "Pusher", "BATE INFLABLE", "Humano", TINTA_HUMANO },
	{ "Leap", "SALTO", "Zombie", TINTA_VERDE },
	{ "Roar", "RUGIDO", "Zombie", TINTA_VERDE },
}) do
	local x = -16.2 - i * 6.6
	disc("EntrenaAro", 4.9, x, 1, 1.25, -11, if p[3] == "Zombie" then NEON_VERDE else NEON_MORADO)
	pole("EntrenaPedestal", 4.2, x, 1, 1.5, -11, CARBON)
	local marca = box("EntrenaMarca", x - 0.5, x + 0.5, 4, 5, -11.5, -10.5, INVISIBLE, "Deco")
	marca.skillId = p[1]
	marca.floating = { p[2], p[3], p[4] }
end
for i = 0, 2 do
	local x = -25 - i * 7.8
	disc("MunecoBase", 3.4, x, 1.07, 1.3, -25, NEON_MORADO)
	disc("MunecoBase", 3, x, 1.07, 1.4, -25, CARBON)
	local marca = box("MunecoMarca", x - 0.5, x + 0.5, 1.4, 1.5, -25.5, -24.5, INVISIBLE, "Deco")
	marca.rotation = v(0, 180, 0) -- mira al sur, hacia los pedestales
	marca.dummy = true
end
local entrena = deco("EntrenaTitulo", -45.7, -19.7, 8.4, 11.1, -31.3, -31, FONDO)
entrena.text, entrena.face, entrena.ink = "PRUEBA LAS HABILIDADES", "Back", TINTA_VERDE
deco("EntrenaTituloLuz", -45.7, -19.7, 11.1, 11.35, -31.3, -30.9, NEON_VERDE)
deco("EntrenaTituloLuz", -45.7, -19.7, 8.15, 8.4, -31.3, -30.9, NEON_MORADO)
for _, x in ipairs({ -45.9, -19.5 }) do
	pole("EntrenaPoste", 0.5, x, 1, 11.5, -31.2, CARBON)
end

-- 3.9 Árboles y faroles cerca del borde ----------------------------------------------------

roundTree(-54, -37, 9, HOJA)
roundTree(54, -37, 9, HOJA)
pineTree(-56, -22)
pineTree(56, -22)
purpleTree(-38, 38)
purpleTree(38, 38)
purpleTree(57, 38)
for _, spot in ipairs({
	{ -38, -41 },
	{ 38, -41 },
	{ -60, 41 },
	{ 58, 22 },
	{ -14, 39 },
	{ 14, 39 },
}) do
	farola(spot[1], spot[2])
end

-- 3.10 Losa de regreso -------------------------------------------------------------------------------------
-- Invisible y sin colisión, entre las nubes (Y mundial 14 a 22, Z mundial 150 a 370): quien cae
-- de la isla la toca y vuelve al punto de aparición (lo maneja el LobbyReturnController).
box("Regreso", -120, 120, -45, -37, -110, 110, INVISIBLE, "Return")

-- 3.11 Debajo y alrededor de la isla ----------------------------------------------------------
-- Todo es Deco (sin colisión ni sombra): no activa el regreso ni estorba.

-- Rocas colgantes: una bola pegada al tramo de IslaRoca que le toca (la roca se estrecha de
-- radio 75 en Y -3 a radio 14 en Y -43) y una estalactita de discos cada vez más angostos.
for i, g in ipairs({
	{ 15, 68, 13, 3, 1 }, -- ángulo, radio, diámetro de la roca, discos, cristales
	{ 50, 60, 12, 3, 0 },
	{ 85, 52, 10, 3, 1 },
	{ 120, 45, 9, 3, 0 },
	{ 150, 38, 8, 3, 0 },
	{ 185, 55, 11, 3, 1 },
	{ 215, 30, 7, 2, 0 },
	{ 250, 25, 7, 2, 1 },
	{ 300, 70, 14, 3, 1 },
	{ 335, 20, 6, 2, 0 },
	{ 30, 18, 6, 2, 0 },
}) do
	local a = math.rad(g[1])
	local r, d, n = g[2], g[3], g[4]
	local x, z = math.cos(a) * r, math.sin(a) * r
	local top = -3 - (75 - r) * 40 / 61 -- borde de la roca a este radio
	ball("RocaColgante", d, x, top - d / 2, z, if i % 2 == 0 then ROCA_OSCURA else PIEDRA)
	local y = top - d
	local dia = 4.5
	for j = 1, n do
		pole(
			"Estalactita",
			dia,
			x,
			y - 2.5,
			y,
			z,
			if j % 2 == 1 then PIEDRA else ROCA_OSCURA,
			"Deco"
		)
		dia = dia - 1.3
		y = y - 2.5
	end
	if g[5] == 1 then
		-- Tres cristales que asoman de la roca hacia afuera
		for _, k in ipairs({ { 0, 3.4, 1.3 }, { 0.5, 2.2, 1 }, { -0.5, 1.6, 0.9 } }) do
			local out = d / 2 + k[2]
			local ca, sa = math.cos(a + k[1]), math.sin(a + k[1])
			local cy = top - d / 2
			beam(
				"Cristal",
				v(x, cy, z),
				v(x + ca * out, cy + k[2], z + sa * out),
				k[3],
				NEON_MORADO
			)
		end
	end
end

-- Cascadas en el norte (lejos del letrero, tienda, tablero, obby y trampolines).
local NUBE = look(222, 224, 238)
local AGUA = look(110, 190, 245, Enum.Material.Glass, 0.3)
for _, a in ipairs({ 245, 270, 295 }) do
	local rad = math.rad(a)
	local x, z = math.cos(rad), math.sin(rad)
	disc("CascadaEstanque", 9, x * 68, 1, 1.12, z * 68, AGUA)
	local arroyo = add("CascadaArroyo", v(12, 0.1, 3), v(x * 74, 1.05, z * 74), AGUA, "Deco")
	arroyo.rotation = v(0, -a, 0) -- el largo queda en la dirección del radio
	local cortina = add("CascadaCortina", v(7, 40, 1), v(x * 80.8, -19, z * 80.8), AGUA, "Deco")
	cortina.rotation = v(0, -(a + 90), 0) -- el ancho queda tangente al borde
	local tx, tz = -math.sin(rad), math.cos(rad)
	for j, o in ipairs({ 0, -3.5, 3.2 }) do
		ball(
			"CascadaEspuma",
			if j % 2 == 0 then 6 else 8,
			x * 80.8 + tx * o,
			-39,
			z * 80.8 + tz * o,
			NUBE
		)
	end
end

-- Nubes blancas que tapan la losa de regreso y el suelo viejo. Se quedan en Z ≥ -105 para
-- no salirse de la losa y no atraviesan el pasto (quedan por debajo de la roca de la isla).
local function nube(x: number, y: number, z: number, ancho: number)
	ball("Nube", ancho, x, y, z, NUBE)
	ball("Nube", ancho - 4, x + ancho * 0.45, y + 2, z + ancho * 0.15, NUBE)
	ball("Nube", ancho - 6, x - ancho * 0.45, y + 1, z - ancho * 0.2, NUBE)
	ball("Nube", ancho - 8, x + ancho * 0.15, y - 1, z + ancho * 0.4, NUBE)
	ball("Nube", ancho - 7, x - ancho * 0.2, y + 3, z + ancho * 0.05, NUBE)
end
for _, c in ipairs({
	{ 0, -34, -60, 20 }, -- x, y, z, ancho de la nube
	{ 55, -38, -40, 18 },
	{ -55, -42, -40, 19 },
	{ 85, -36, 20, 21 },
	{ -85, -40, 20, 18 },
	{ 80, -33, 60, 20 },
	{ -80, -35, 60, 22 },
	{ 30, -39, 80, 18 },
	{ -30, -43, 80, 20 },
	{ 0, -32, -95, 21 },
}) do
	nube(c[1], c[2], c[3], c[4])
end

-- Islotes flotantes de adorno: no se llega a ellos, pero se ven desde la isla.
local function islote(x: number, y: number, z: number, d: number)
	disc("IslotePasto", d, x, y, y + 0.6, z, PASTO)
	pole("IsloteRoca", d - 3, x, y - 2.5, y, z, PIEDRA, "Deco")
	ball("IsloteRocaColgante", 3.5, x, y - 4.3, z, ROCA_OSCURA)
	beam("IsloteCristal", v(x, y, z), v(x + 0.8, y + 4.6, z + 0.4), 1.2, NEON_MORADO)
	beam("IsloteCristal", v(x - 1, y, z), v(x - 2, y + 2.8, z - 0.5), 0.8, NEON_MORADO)
end
islote(70, 4, 80, 13)
islote(-85, 8, -70, 12)
islote(40, 10, -95, 11)

----------------------------------------------------------------------------------------------
-- 4. Revisiones antes de tocar el juego
----------------------------------------------------------------------------------------------

-- Caja que ocupa una pieza (contando su giro).
local function bounds(piece)
	local half = piece.size / 2
	local pitch = math.rad(piece.rotation.X)
	local yaw = math.rad(piece.rotation.Y)
	local hx, hy, hz = half.X, half.Y, half.Z
	local tiltY = math.abs(math.cos(pitch)) * hy + math.abs(math.sin(pitch)) * hz
	local tiltZ = math.abs(math.sin(pitch)) * hy + math.abs(math.cos(pitch)) * hz
	local worldX = math.abs(math.cos(yaw)) * hx + math.abs(math.sin(yaw)) * tiltZ
	local worldZ = math.abs(math.sin(yaw)) * hx + math.abs(math.cos(yaw)) * tiltZ
	local extent = Vector3.new(worldX, tiltY, worldZ)
	return piece.position - extent, piece.position + extent
end

assert(#pieces <= MAX_PIECES, "Demasiadas piezas: " .. #pieces)

-- El punto de aparición (unos 4 x 4 studs y 6 de alto) no puede quedar dentro de una pieza que choca.
for _, piece in ipairs(pieces) do
	if piece.kind == "Solid" then
		local low, high = bounds(piece)
		local p = SPAWN_LOCAL + Vector3.new(CENTER_X, BASE_Y, CENTER_Z)
		local overlaps = low.X < p.X + 3
			and high.X > p.X - 3
			and low.Z < p.Z + 3
			and high.Z > p.Z - 3
		if
			overlaps
			and high.Y > BASE_Y + 1.2
			and low.Y < BASE_Y + 8
			and piece.look.transparency < 1
		then
			error("El punto de aparición choca con " .. piece.name)
		end
	end
end

-- Toda pieza que choca debe quedar dentro de la isla (su centro, a lo más ISLAND_RADIUS del centro).
for _, piece in ipairs(pieces) do
	if piece.kind == "Solid" then
		local horizontal = piece.position - Vector3.new(CENTER_X, piece.position.Y, CENTER_Z)
		assert(
			horizontal.Magnitude <= ISLAND_RADIUS,
			"Pieza sólida fuera de la isla: " .. piece.name
		)
	end
end

-- La losa de regreso: al menos una, con su parte de arriba bien por debajo de la isla.
local returnCount = 0
local returnNorthEdge = math.huge
for _, piece in ipairs(pieces) do
	if piece.kind == "Return" then
		returnCount = returnCount + 1
		local low, high = bounds(piece)
		if low.Z < returnNorthEdge then
			returnNorthEdge = low.Z
		end
		assert(high.Y < BASE_Y - 20, "La losa de regreso está demasiado alta: " .. piece.name)
	end
end
assert(returnCount >= 1, "Falta la losa de regreso.")
assert(
	CENTER_Z - ISLAND_RADIUS - PATIO_EDGE_Z > AFK_MAX_STEP,
	"La isla queda demasiado cerca del patio."
)
assert(returnNorthEdge > PATIO_EDGE_Z + 20, "La losa de regreso invade el patio.")

----------------------------------------------------------------------------------------------
-- 5. Construcción en Studio
----------------------------------------------------------------------------------------------

-- Convierte una fila de datos en una pieza de Roblox (todavía sin colocarla en el juego).
local function build(piece): BasePart
	local part: BasePart
	local size = piece.size
	local r = piece.rotation
	local rotation = CFrame.Angles(0, math.rad(r.Y), 0) * CFrame.Angles(math.rad(r.X), 0, 0)

	if piece.shape == "Wedge" then
		part = Instance.new("WedgePart")
	else
		local basic = Instance.new("Part")
		if piece.shape == "Pole" then
			basic.Shape = Enum.PartType.Cylinder
			-- El eje largo de un cilindro es X: se gira 90 grados sobre Z para ponerlo de
			-- pie, y por eso la altura va en X dentro del tamaño.
			size = Vector3.new(size.Y, size.X, size.Z)
			rotation = CFrame.Angles(0, 0, math.rad(90))
		elseif piece.shape == "Cylinder" then
			basic.Shape = Enum.PartType.Cylinder
		elseif piece.shape == "Ball" then
			basic.Shape = Enum.PartType.Ball
		end
		part = basic
	end

	part.Name = piece.name
	part.Anchored = true
	part.Size = size
	part.CFrame = CFrame.new(piece.position) * rotation
	part.Color = piece.look.color
	part.Material = piece.look.material
	part.Transparency = piece.look.transparency
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth

	if piece.kind == "Return" then
		-- Losa de regreso: no choca ni la detectan los rayos, pero sí detecta el toque.
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = true
		part.Transparency = 1
		part.CastShadow = false
		CollectionService:AddTag(part, RETURN_TAG)
		part:SetAttribute(RETURN_ATTRIBUTE, SPAWN_CFRAME + Vector3.new(0, RETURN_LIFT, 0))
	elseif piece.kind ~= "Solid" then
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
	end
	if piece.kind == "Spawn" or piece.kind == "Zone" or piece.look.transparency >= 1 then
		part.Transparency = 1
		part.CastShadow = false
	end

	if piece.power then
		part:SetAttribute("BouncePower", piece.power)
		CollectionService:AddTag(part, TRAMPOLINE_TAG)
	end
	if piece.buffId then
		part:SetAttribute("BuffId", piece.buffId)
		CollectionService:AddTag(part, PRACTICE_TAG)
	end
	if piece.skillId then
		part:SetAttribute("SkillId", piece.skillId)
		CollectionService:AddTag(part, TRAINING_PAD_TAG)
	end
	if piece.dummy then
		CollectionService:AddTag(part, TRAINING_DUMMY_TAG)
	end
	if piece.floating then
		local tag = Instance.new("BillboardGui")
		tag.Size = UDim2.fromScale(4.6, 1.45)
		tag.StudsOffset = Vector3.new(0, 3, 0)
		tag.DistanceLowerLimit = 24 -- de cerca no crece más
		tag.MaxDistance = 70
		tag.LightInfluence = 0
		for row = 1, 2 do
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, if row == 1 then 0.6 else 0.4)
			label.Position = UDim2.fromScale(0, if row == 1 then 0 else 0.6)
			label.BackgroundTransparency = 1
			label.TextScaled = true
			label.Font = Enum.Font.GothamBlack
			label.TextColor3 = if row == 1 then piece.floating[3] else TINTA_BLANCA
			label.TextStrokeTransparency = 0.4
			label.Text = piece.floating[row]
			label.Parent = tag
		end
		tag.Parent = part
	end
	if piece.light then
		local light = Instance.new("PointLight")
		light.Range = piece.light
		light.Brightness = 1
		light.Color = Color3.fromRGB(255, 235, 190)
		light.Shadows = false
		light.Parent = part
	end
	if piece.text then
		local gui = Instance.new("SurfaceGui")
		-- "face" es el lado del letrero que se lee: "Back" mira al sur y "Front" al norte.
		gui.Face = (Enum.NormalId :: any)[piece.face]
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.LightInfluence = 0.3
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.Font = Enum.Font.GothamBlack
		label.TextColor3 = piece.ink or Color3.fromRGB(45, 40, 55)
		label.Text = piece.text
		label.Parent = gui
		gui.Parent = part
	end

	return part
end

-- 1) Construir todo fuera del juego. Si algo falla aquí, el lobby actual queda intacto.
local built: { Instance } = {}
for _, piece in ipairs(pieces) do
	table.insert(built, build(piece))
end

-- 2) Buscar el Model Lobby, o crearlo. Se vacía (menos PackageLink) y se llena de nuevo.
local existing = Workspace:FindFirstChild("Lobby")
assert(existing == nil or existing:IsA("Model"), "Workspace.Lobby existe pero no es un Model.")
local lobby: Model
if existing then
	lobby = existing :: Model
else
	lobby = Instance.new("Model")
	lobby.Name = "Lobby"
end
for _, child in ipairs(lobby:GetChildren()) do
	if not child:IsA("PackageLink") then
		child:Destroy()
	end
end
for _, instance in ipairs(built) do
	instance.Parent = lobby
end
lobby:SetAttribute("Version", VERSION)
lobby.Parent = Workspace

-- 3) SpawnLocation: se respeta el que ya exista fuera de Mapa y de Lobby (solo se mueve); si no hay, se crea.
local mapa = Workspace:FindFirstChild("Mapa")
local spawn: SpawnLocation? = nil
for _, instance in ipairs(Workspace:GetDescendants()) do
	if
		instance:IsA("SpawnLocation")
		and not instance:IsDescendantOf(lobby)
		and not (mapa and instance:IsDescendantOf(mapa))
	then
		spawn = instance
		break
	end
end
if not spawn then
	local created = Instance.new("SpawnLocation")
	created.Name = "LobbySpawn"
	created.Parent = Workspace
	spawn = created
end
local pad = spawn :: SpawnLocation
pad.Anchored = true
pad.CanCollide = true
pad.Neutral = true
pad.AllowTeamChangeOnTouch = false
pad.Duration = 0 -- sin escudo: en el lobby no hay daño
pad.Size = Vector3.new(14, 0.4, 14)
pad.Transparency = 1
pad.TopSurface = Enum.SurfaceType.Smooth
pad.BottomSurface = Enum.SurfaceType.Smooth
-- Girado 180 grados: los personajes aparecen mirando al sur, hacia el letrero
pad.CFrame = SPAWN_CFRAME
-- Roblox le pone una estrella por defecto: se quita para que no tape la plaza
for _, child in ipairs(pad:GetChildren()) do
	if child:IsA("Decal") then
		child:Destroy()
	end
end

local summary = "Lobby construido (" .. VERSION .. "): " .. #pieces .. " piezas en Workspace.Lobby."
print(summary)
return summary
