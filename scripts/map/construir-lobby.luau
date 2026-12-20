--!strict
--[[
	Construye el lobby "Isla flotante" (lobby-2): la isla donde esperan los jugadores.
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

local VERSION = "lobby-2"
local CENTER_X = 300
local CENTER_Z = 260
local BASE_Y = 59 -- la cara de arriba del pasto queda en Y mundial 60
local ISLAND_DIAMETER = 160
local ISLAND_RADIUS = ISLAND_DIAMETER / 2
local MAX_PIECES = 1200
local TRAMPOLINE_TAG = "Trampoline"
local RETURN_TAG = "LobbyReturn"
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

-- Colores vivos pero suaves, para que de día no se vea "quemado".
local ROJO = look(190, 78, 74)
local NARANJA = look(212, 132, 66)
local AMARILLO = look(224, 186, 76)
local VERDE = look(88, 154, 100)
local TURQUESA = look(72, 154, 158)
local AZUL = look(72, 120, 176)
local MORADO = look(128, 100, 164)
local ROSA = look(204, 118, 150)
local BLANCO = look(222, 219, 210)
local PAPEL = look(232, 228, 214)
local NEGRO = look(45, 45, 52)
local GRIS = look(112, 116, 126)
local GRIS_CLARO = look(160, 162, 168)
local METAL = look(168, 172, 180, Enum.Material.Metal)
local DORADO = look(196, 158, 72, Enum.Material.Metal)
local MADERA = look(152, 104, 64, Enum.Material.WoodPlanks)
local MADERA_CLARA = look(186, 140, 90, Enum.Material.Wood)
local TRONCO = look(112, 78, 52, Enum.Material.Wood)
local TIERRA = look(130, 98, 70, Enum.Material.Ground)
local SETO = look(62, 122, 66, Enum.Material.Grass)
local HOJA = look(80, 140, 70, Enum.Material.Grass)
local HOJA_CLARA = look(128, 170, 78, Enum.Material.Grass)
local PINO = look(48, 108, 78, Enum.Material.Grass)
local PIEDRA = look(138, 136, 134, Enum.Material.Slate)
local LUZ = look(246, 222, 160)
local SOMBRA = look(40, 36, 44, Enum.Material.SmoothPlastic, 0.82)
local INVISIBLE = look(255, 255, 255, Enum.Material.SmoothPlastic, 1)

----------------------------------------------------------------------------------------------
-- 2. Funciones para fabricar piezas
----------------------------------------------------------------------------------------------

local COLORES = { ROJO, NARANJA, AMARILLO, VERDE, TURQUESA, AZUL, MORADO, ROSA }

local function color(index: number)
	return COLORES[(index - 1) % #COLORES + 1]
end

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

local function flower(x: number, z: number, paint)
	ball("Flor", 0.9, x, 1.45, z, paint)
end

local function stone(x: number, z: number, size: number)
	ball("Piedra", size, x, 1, z, PIEDRA)
end

local function treeBase(x: number, z: number)
	shadow(x, z, 10)
	disc("Alcorque", 5, x, 1, 1.16, z, TIERRA)
	for _, o in ipairs({ { 1, 0.2 }, { -0.5, 0.9 } }) do
		beam(
			"Raiz",
			v(x + o[1] * 0.5, 2.2, z + o[2] * 0.5),
			v(x + o[1] * 2.1, 1.1, z + o[2] * 2.1),
			0.55,
			TRONCO
		)
	end
	flower(x + 1.8, z + 1.3, ROSA)
	flower(x - 1.6, z + 1.7, PAPEL)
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
		disc("Pino", width * 0.68, x, y + 1.2, y + 2.2, z, SETO)
	end
	ball("Estrella", 1.4, x, 16.2, z, AMARILLO)
	ball("Pinia", 0.8, x + 4, 4.6, z + 1, TRONCO)
	ball("Pinia", 0.8, x - 2.6, 6.8, z - 2.4, TRONCO)
end

local function flowerTree(x: number, z: number)
	treeBase(x, z)
	local pale, deep =
		look(226, 160, 188, Enum.Material.Grass), look(190, 96, 134, Enum.Material.Grass)
	local mid = look(212, 128, 164, Enum.Material.Grass)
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
		part("Descansabrazo", u - 0.25, u + 0.25, 3.9, 4.15, -1, 1.5, MADERA_CLARA, "Deco")
		part("BancaPata", u - 0.15, u + 0.15, 3, 3.9, -0.95, -0.7, NEGRO, "Deco")
	end
end

local function lamp(x: number, z: number)
	disc("FarolBase", 2, x, 1, 1.6, z, NEGRO)
	disc("FarolBase", 1.3, x, 1.6, 2.4, z, NEGRO)
	pole("Farol", 0.6, x, 2.4, 11.6, z, NEGRO)
	disc("FarolAro", 1, x, 7, 7.3, z, DORADO)
	disc("FarolAro", 1.2, x, 11.6, 12, z, DORADO)
	ball("FarolLuz", 1.7, x, 12.9, z, LUZ).light = 14
	for _, o in ipairs({ { 0.85, 0 }, { -0.85, 0 } }) do
		disc("FarolReja", 0.16, x + o[1], 12, 13.8, z + o[2], NEGRO)
	end
	disc("FarolTapa", 2.6, x, 13.8, 14.2, z, NEGRO)
	disc("FarolTapa", 1.4, x, 14.2, 14.7, z, NEGRO)
	ball("FarolPunta", 0.6, x, 15, z, DORADO)
end

local function trampoline(x: number, z: number, power: number)
	shadow(x, z, 11.5)
	pole("TrampolinBase", 9, x, 1, 2.1, z, AZUL)
	local mat = pole("TrampolinLona", 6.6, x, 2.1, 2.5, z, NEGRO)
	mat.power = power
	disc("TrampolinCentro", 2.6, x, 2.5, 2.53, z, AMARILLO)
	disc("TrampolinCentro", 1.4, x, 2.5, 2.56, z, ROJO)
	for i = 0, 7 do
		local a = i * math.pi / 4
		local cx, cz = math.cos(a), math.sin(a)
		beam(
			"Resorte",
			v(x + cx * 3.2, 2.3, z + cz * 3.2),
			v(x + cx * 4.1, 2.25, z + cz * 4.1),
			0.22,
			METAL
		)
		local pad = add(
			"TrampolinCojin",
			v(1.7, 0.35, 0.8),
			v(x + cx * 4.3, 2.25, z + cz * 4.3),
			if i % 2 == 0 then ROJO else AMARILLO,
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
			GRIS
		)
	end
end

----------------------------------------------------------------------------------------------
-- 3. Zonas del lobby
----------------------------------------------------------------------------------------------
-- Isla circular de 160 de diámetro (radio 80). El centro queda libre para esperar.

-- 3.1 Isla flotante --------------------------------------------------------------------------------

-- El pasto: la cara de arriba queda en Y mundial 60 (Y local 1, BASE_Y = 59).
pole("IslaPasto", ISLAND_DIAMETER, 0, -1, 1, 0, look(104, 178, 92, Enum.Material.Grass))
-- La orilla de tierra, justo debajo del pasto.
pole("IslaOrilla", ISLAND_DIAMETER + 1, 0, -3, -1, 0, TIERRA, "Deco")
-- La roca se estrecha hacia abajo en tramos de 8 studs.
local ROCA_OSCURA = look(96, 92, 90, Enum.Material.Slate)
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
-- Seto bajo alrededor de toda la isla: nadie se cae por accidente, pero se puede saltar.
for i = 0, 47 do
	local a = i * 2 * math.pi / 48
	local seto = add("Seto", v(1.6, 2.5, 10.6), v(math.cos(a) * 78, 2.25, math.sin(a) * 78), SETO)
	seto.rotation = v(0, -math.deg(a), 0) -- el largo queda tangente al borde
	if i % 2 == 0 then
		ball("SetoFlor", 1.2, math.cos(a) * 78, 3.9, math.sin(a) * 78, color(i))
	end
end

-- 3.2 Blanco de bienvenida en el centro (alrededor del punto de aparición) ---------------------------

disc("Blanco", 28, 0, 1.05, 1.1, 0, AMARILLO)
disc("Blanco", 21, 0, 1.1, 1.14, 0, ROJO)
disc("Blanco", 14, 0, 1.14, 1.18, 0, BLANCO)
disc("Blanco", 7.5, 0, 1.18, 1.22, 0, AZUL)

-- 3.3 Letrero gigante "EL ZOMBIE" en el sur --------------------------------------------------------
-- Cada letra es una cuadrícula de 5 x 7 cubos; las filas seguidas se juntan en una sola caja.

-- Ya no hay barda sur: dos pilares sostienen el letrero y un zócalo une sus bases.
for _, side in ipairs({ -1, 1 }) do
	box("LetreroPilar", side * 52 - 2, side * 52 + 2, 1, 15, 42.8, 45.8, MORADO)
end
box("LetreroBase", -57, 57, 13, 15, 43.6, 45, MORADO, "Deco")

local FONT = {
	E = { "11111", "10000", "10000", "11110", "10000", "10000", "11111" },
	L = { "10000", "10000", "10000", "10000", "10000", "10000", "11111" },
	Z = { "11111", "00001", "00010", "00100", "01000", "10000", "11111" },
	O = { "01110", "10001", "10001", "10001", "10001", "10001", "01110" },
	M = { "10001", "11011", "10101", "10101", "10001", "10001", "10001" },
	B = { "11110", "10001", "10001", "11110", "10001", "10001", "11110" },
	I = { "11111", "00100", "00100", "00100", "00100", "00100", "11111" },
}
local LETTER_COLORS = { ROJO, NARANJA, AMARILLO, VERDE, TURQUESA, AZUL, MORADO, ROSA }
local CUBE = 2 -- tamaño de cada cubito de la letra
local LETTER_GAP = 2.4
local WORD_GAP = 7

-- Tablero de fondo (sobre los pilares) con marco y luces
box("LetreroFondo", -57, 57, 15, 36, 43.6, 45, look(40, 44, 84), "Deco")
box("LetreroMarco", -58, 58, 35.4, 36.6, 43.2, 45.2, DORADO, "Deco")
box("LetreroMarco", -58, 58, 14.4, 15.6, 43.2, 45.2, DORADO, "Deco")
for _, side in ipairs({ -1, 1 }) do
	box(
		"LetreroMarco",
		side * 57.4 - 0.6,
		side * 57.4 + 0.6,
		14.4,
		36.6,
		43.2,
		45.2,
		DORADO,
		"Deco"
	)
end

-- Texto a dibujar: cada palabra es una lista de letras. El jugador mira al sur, así que
-- la izquierda de su pantalla es +X: la primera letra va en el lado este.
local words = { "EL", "ZOMBIE" }
local totalWidth = 0
for wi, word in ipairs(words) do
	totalWidth = totalWidth + #word * 5 * CUBE + (#word - 1) * LETTER_GAP
	if wi < #words then
		totalWidth = totalWidth + WORD_GAP
	end
end
local cursor = totalWidth / 2
local letterIndex = 0
for _, word in ipairs(words) do
	for ci = 1, #word do
		local letter = string.sub(word, ci, ci)
		letterIndex = letterIndex + 1
		local paint = LETTER_COLORS[(letterIndex - 1) % #LETTER_COLORS + 1]
		for row, bits in ipairs(FONT[letter]) do
			local top = 34 - (row - 1) * CUBE
			local col = 1
			while col <= 5 do
				if string.sub(bits, col, col) == "1" then
					local last = col
					while last < 5 and string.sub(bits, last + 1, last + 1) == "1" do
						last = last + 1
					end
					-- La columna 1 es la del lado este (X mayor)
					local xEast = cursor - (col - 1) * CUBE
					local xWest = cursor - last * CUBE
					box("Letra", xWest, xEast, top - CUBE, top, 41.4, 43.6, paint, "Deco")
					box(
						"LetraContorno",
						xWest - 0.3,
						xEast + 0.3,
						top - CUBE - 0.3,
						top + 0.3,
						43.6,
						44.2,
						NEGRO,
						"Deco"
					)
					col = last + 1
				else
					col = col + 1
				end
			end
		end
		cursor = cursor - 5 * CUBE - LETTER_GAP
	end
	cursor = cursor + LETTER_GAP - WORD_GAP
end
-- Focos de colores sobre el marco
for i = 0, 8 do
	ball("LetreroFoco", 1.6, -48 + i * 12, 37.4, 44, if i % 2 == 0 then AMARILLO else BLANCO).light =
		18
end

-- 3.4 Arco de bienvenida con arcoíris (mira al letrero) ---------------------------------------------------

local ARCH_Z = 20
local bands = { ROJO, AMARILLO, VERDE, AZUL }
for band, paint in ipairs(bands) do
	local radius = 19 - (band - 1) * 1.9
	for i = 0, 11 do
		local a1 = math.pi * i / 12
		local a2 = math.pi * (i + 1) / 12
		beam(
			"Arcoiris",
			v(math.cos(a1) * radius, 1 + math.sin(a1) * radius, ARCH_Z),
			v(math.cos(a2) * radius, 1 + math.sin(a2) * radius, ARCH_Z),
			1.9,
			paint
		)
	end
end
-- Nubes en los pies del arco
for _, side in ipairs({ -1, 1 }) do
	local x = side * 15
	ball("ArcoNube", 7, x, 2.5, ARCH_Z, PAPEL)
	ball("ArcoNube", 5.6, x + side * 4, 2, ARCH_Z + 1, PAPEL)
	ball("ArcoNube", 5, x - side * 4, 2, ARCH_Z - 1, PAPEL)
	ball("ArcoNube", 4.4, x, 5, ARCH_Z, PAPEL)
end
-- Globos atados a los pies del arco
for i, spot in ipairs({ { -22, 14 }, { -24, 16 }, { -20, 25 }, { 22, 14 }, { 24, 16 }, { 20, 25 } }) do
	local x, z = spot[1], spot[2]
	local height = 9 + (i % 3) * 2
	beam("GloboHilo", v(x, 1, z), v(x, height, z), 0.12, GRIS_CLARO)
	ball("Globo", 3.4, x, height + 1.7, z, color(i + 1))
end

-- 3.5 Tablero "Siguiente ronda" en el oeste (texto fijo por ahora) --------------------------------------

box("TableroMarco", -60, -59, 5, 22.5, -17, 17, NEGRO, "Deco")
local head = box("TableroTitulo", -59, -58.8, 17, 21.5, -16, 16, AZUL, "Deco")
head.text, head.face, head.ink = "SIGUIENTE RONDA", "Right", Color3.fromRGB(255, 232, 120)
local body = box("TableroTexto", -59, -58.8, 6, 16.4, -16, 16, look(28, 40, 76), "Deco")
body.text, body.face, body.ink =
	"¡Prepárate!\nLa ronda empieza pronto", "Right", Color3.fromRGB(240, 244, 255)
for _, z in ipairs({ -15, 15 }) do
	for _, y in ipairs({ 5.6, 22 }) do
		ball("TableroLuz", 1, -58.4, y, z, AMARILLO).light = 10
	end
end
bench(-46, -8, "Z", AZUL, 1)
bench(-46, 8, "Z", AZUL, 1)
-- Ya no hay barda oeste: dos postes sostienen el tablero.
for _, z in ipairs({ -17.5, 17.5 }) do
	pole("TableroPoste", 1, -59.5, 1, 23, z, NEGRO)
end

-- 3.6 Tienda decorativa en el este ----------------------------------------------------------------------

box("TiendaFondo", 59, 60, 1, 14, -14, 14, MADERA_CLARA, "Deco")
for level, y in ipairs({ 4, 7.5, 11 }) do
	box("TiendaEstante", 56.5, 59, y, y + 0.5, -13, 13, MADERA)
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
			color(n + level),
			"Deco"
		)
	end
end
box("TiendaMostrador", 47, 51, 1, 4.2, -13, 13, MADERA)
deco("TiendaMostradorTapa", 46.6, 51.4, 4.2, 4.6, -13.4, 13.4, MADERA_CLARA)
deco("TiendaMostradorFrente", 46.4, 46.6, 1.4, 4, -12, 12, AZUL)
for n = 0, 3 do
	local z = -9 + n * 6
	box("TiendaMuestra", 48, 50, 4.6, 6.4, z, z + 2, color(n + 3), "Deco")
	ball("TiendaMuestraBola", 1.4, 49, 7, z + 1, color(n + 5))
end
-- Toldo de rayas, inclinado, con dos postes
for n = 0, 13 do
	local toldo = add(
		"Toldo",
		v(14, 0.4, 2),
		v(44.5, 14.6, -12 + n * 2),
		if n % 2 == 0 then ROJO else BLANCO,
		"Deco"
	)
	toldo.rotation = v(0, 0, 14)
end
for _, z in ipairs({ -13.5, 13.5 }) do
	pole("TiendaPoste", 0.8, 38, 1, 14, z, METAL)
end
box("TiendaViga", 37.6, 38.4, 13.4, 14.2, -14, 14, METAL, "Deco")
local tienda = box("TiendaLetrero", 37.4, 37.8, 15, 20, -9, 9, AMARILLO, "Deco")
tienda.text, tienda.face = "TIENDA", "Left"
tube("TiendaMoneda", "X", 6, 0.8, v(38, 24.4, 0), DORADO, "Deco")
tube("TiendaMonedaCentro", "X", 4, 0.9, v(37.9, 24.4, 0), AMARILLO, "Deco")

-- 3.7 Mirador de nubes (norte) ----------------------------------------------------------------------------------
-- Solo quedan las dos bancas al borde de la isla; lo demás escolar se quitó.

for _, side in ipairs({ -1, 1 }) do
	bench(side * 28, -41, "X", MADERA, -1)
end

-- 3.8 Para entretenerse: trampolines, mini obby de 5 saltos y pelotas ---------------------------------

trampoline(28, 29, 85)
trampoline(48, 29, 85)

-- Mini obby: cinco bloques cada vez más altos (suben 3 cada uno), con un salto de 4 a 5 de hueco
local OBBY = { { -54, 16 }, { -54, 25.5 }, { -45, 25.5 }, { -45, 35 }, { -54, 35 } }
for i, spot in ipairs(OBBY) do
	local top = 1 + i * 3
	box(
		"ObbyBloque",
		spot[1] - 2.5,
		spot[1] + 2.5,
		1,
		top,
		spot[2] - 2.5,
		spot[2] + 2.5,
		color(i + 1)
	)
	local number = deco(
		"ObbyNumero",
		spot[1] - 1.5,
		spot[1] + 1.5,
		top,
		top + 0.1,
		spot[2] - 1.5,
		spot[2] + 1.5,
		BLANCO
	)
	number.text, number.face = tostring(i), "Top"
end
pole("ObbyMeta", 0.4, -54, 16, 22.5, 35, METAL, "Deco")
deco("ObbyBandera", -54, -49, 20, 22.5, 34.9, 35.1, ROJO)
local obbySign = box("ObbyLetrero", -58, -50, 4, 7.4, 9.7, 10.1, AMARILLO, "Deco")
obbySign.text, obbySign.face = "MINI OBBY", "Back"
pole("ObbyLetreroPoste", 0.5, -56, 1, 4, 9.9, MADERA, "Deco")
pole("ObbyLetreroPoste", 0.5, -52, 1, 4, 9.9, MADERA, "Deco")

-- Pelotas grandes de adorno (sin colisión: nunca estorban), junto al letrero
for i, spot in ipairs({ { -28, 41 }, { -22, 39.4 }, { 28, 41.4 }, { 8, 41.6 } }) do
	ball("PelotaGrande", 5, spot[1], 3.5, spot[2], color(i * 2))
end

-- 3.9 Árboles, bancas y faroles cerca del borde ----------------------------------------------------

roundTree(-54, -37, 9, HOJA)
roundTree(54, -37, 9, HOJA)
pineTree(-56, -22)
pineTree(56, -22)
flowerTree(-38, 40)
flowerTree(38, 40)
flowerTree(56, 38)
for _, spot in ipairs({
	{ -38, -41 },
	{ 38, -41 },
	{ -58, 41 },
	{ 58, 22 },
	{ -14, 41 },
	{ 14, 41 },
}) do
	lamp(spot[1], spot[2])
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
	{ 15, 68, 13, 3, 0 }, -- ángulo, radio, diámetro de la roca, discos, musgo
	{ 50, 60, 12, 3, 0 },
	{ 85, 52, 10, 3, 1 },
	{ 120, 45, 9, 3, 0 },
	{ 150, 38, 8, 3, 0 },
	{ 185, 55, 11, 3, 0 },
	{ 215, 30, 7, 2, 0 },
	{ 250, 25, 7, 2, 1 },
	{ 300, 70, 14, 3, 0 },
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
		ball("Musgo", 2.5, x + d * 0.25, top - d / 2 + 1, z + d * 0.2, HOJA)
	end
end

-- Cascadas en el norte (lejos del letrero, tienda, tablero, obby y trampolines).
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
			BLANCO
		)
	end
end

-- Nubes blancas que tapan la losa de regreso y el suelo viejo. Se quedan en Z ≥ -105 para
-- no salirse de la losa y no atraviesan el pasto (quedan por debajo de la roca de la isla).
local NUBE = look(245, 246, 252)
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
local PASTO = look(104, 178, 92, Enum.Material.Grass)
local function islote(x: number, y: number, z: number, d: number, adorno: string)
	disc("IslotePasto", d, x, y, y + 0.6, z, PASTO)
	pole("IsloteRoca", d - 3, x, y - 2.5, y, z, PIEDRA, "Deco")
	ball("IsloteRocaColgante", 3.5, x, y - 4.3, z, ROCA_OSCURA)
	if adorno == "flor" then
		ball("IsloteFlor", 1.6, x, y + 1.7, z, ROSA)
	else
		beam("IsloteGloboHilo", v(x, y + 0.6, z), v(x, y + 3, z), 0.12, GRIS_CLARO)
		ball("IsloteGlobo", 3, x, y + 4.2, z, color(3))
	end
end
islote(70, 4, 80, 13, "flor")
islote(-85, 8, -70, 12, "globo")
islote(40, 10, -95, 11, "flor")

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
	if piece.light then
		local light = Instance.new("PointLight")
		light.Range = piece.light
		light.Brightness = 0.5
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
		label.Font = Enum.Font.FredokaOne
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

local summary = "Lobby construido (" .. VERSION .. "): " .. #pieces .. " piezas en Workspace.Lobby."
print(summary)
return summary
