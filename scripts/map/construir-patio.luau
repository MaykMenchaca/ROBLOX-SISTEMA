--!strict
--[[
	Construye el mapa "Patio de la escuela" v2 (patio-2).
	Zonas y áreas: docs/mapas/patio.md.

	Cómo usarlo: en Studio, en modo EDICIÓN (sin darle a Play), guarda antes una versión
	del lugar y ejecuta este archivo UNA vez (barra de comandos o execute_luau).
	Si se vuelve a ejecutar, rehace el patio sin duplicar nada (y borra los retoques hechos a mano dentro de Mapa).

	Cómo está organizado:
	  1. Colores.
	  2. Funciones para fabricar piezas (caja, poste, pared con puertas, escalera, árbol...).
	  3. Un bloque por cada área del patio. Aquí se cambia el diseño.
	  4. Revisiones (cantidad de piezas y spawns libres).
	  5. Construcción en Studio e iluminación.

	Las posiciones X se cuentan desde el centro del patio (X = 300 en el mundo).
	Norte = Z negativa. La cara de arriba del suelo está en Y = 1.
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

assert(not RunService:IsRunning(), "Ejecuta este script en modo edición, no durante una prueba.")

local VERSION = "patio-2"
local CENTER_X = 300
local MAX_PIECES = 3500
local TRAMPOLINE_TAG = "Trampoline"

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
local SUELO = look(168, 156, 142, Enum.Material.Concrete)
local SUELO_CLARO = look(178, 167, 152, Enum.Material.Concrete)
local SUELO_OSCURO = look(157, 146, 134, Enum.Material.Concrete)
local JUNTA = look(128, 118, 108, Enum.Material.Concrete)
local CEMENTO = look(172, 164, 152, Enum.Material.Concrete)
local LADRILLO = look(172, 108, 86, Enum.Material.Brick)
local LADRILLO_OSCURO = look(142, 86, 72, Enum.Material.Brick)
local TEJA = look(178, 92, 66, Enum.Material.Slate)
local TEJA_CLARA = look(196, 112, 78, Enum.Material.Slate)
local CREMA = look(224, 205, 160)
local DURAZNO = look(214, 160, 128)
local MENTA = look(150, 192, 170)
local LILA = look(166, 150, 190)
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
local PASTO = look(104, 150, 76, Enum.Material.Grass)
local SETO = look(62, 122, 66, Enum.Material.Grass)
local HOJA = look(80, 140, 70, Enum.Material.Grass)
local HOJA_CLARA = look(128, 170, 78, Enum.Material.Grass)
local PINO = look(48, 108, 78, Enum.Material.Grass)
local ARENA = look(212, 188, 132, Enum.Material.Sand)
local PIEDRA = look(138, 136, 134, Enum.Material.Slate)
local AGUA = look(96, 170, 214, Enum.Material.Glass, 0.35)
local ESPUMA = look(214, 236, 244, Enum.Material.SmoothPlastic, 0.25)
local VIDRIO = look(150, 198, 222, Enum.Material.Glass, 0.5)
local LUZ = look(246, 222, 160)
local PIZARRON = look(46, 92, 72)
local SOMBRA = look(40, 36, 44, Enum.Material.SmoothPlastic, 0.82)
local INVISIBLE = look(255, 255, 255, Enum.Material.SmoothPlastic, 1)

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
		position = position + Vector3.new(CENTER_X, 0, 0),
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

-- Letrero con texto. "face" es el lado que se lee: "Back" mira al sur y "Front" al norte.
local function sign(
	text: string,
	x: number,
	y: number,
	z: number,
	width: number,
	face: string,
	appearance
)
	local piece = box(
		"Letrero",
		x - width / 2,
		x + width / 2,
		y - 1.25,
		y + 1.25,
		z - 0.15,
		z + 0.15,
		appearance,
		"Deco"
	)
	piece.text = text
	piece.face = face
end

-- Pared recta con huecos (puertas y ventanas), con todos sus detalles.
-- axis "X": la pared corre de x=a a x=b en z=at. axis "Z": corre de z=a a z=b en x=at.
-- Cada hueco es {desde, hasta, yAbajo, yArriba}, en orden de menor a mayor.
-- "out" (1 o -1) es el lado hacia donde se abren las hojas de las puertas.
local function wall(
	axis: string,
	at: number,
	a: number,
	b: number,
	y1: number,
	y2: number,
	appearance,
	openings,
	trim,
	out: number?
)
	local side = out or 1

	-- Caja medida "a lo largo de la pared" (s) y "a través de la pared" (t).
	local function part(
		name: string,
		s1: number,
		s2: number,
		low: number,
		high: number,
		t1: number,
		t2: number,
		paint,
		kind: string?
	)
		if axis == "X" then
			return box(name, s1, s2, low, high, at + t1, at + t2, paint, kind)
		end
		return box(name, at + t1, at + t2, low, high, s1, s2, paint, kind)
	end

	local function segment(from: number, to: number, low: number, high: number)
		if to - from <= 0.05 or high - low <= 0.05 then
			return
		end
		part("Pared", from, to, low, high, -0.5, 0.5, appearance)
		if low <= y1 then -- zoclo
			part("Zoclo", from, to, y1, y1 + 1.3, -0.62, 0.62, GRIS, "Deco")
		end
	end

	-- Hoja de puerta abierta, pegada a la pared.
	local function leaf(s1: number, s2: number, high: number, paint)
		local f = side * 0.55
		part("PuertaHoja", s1, s2, y1 + 0.1, high - 0.3, f, f + side * 0.35, MADERA, "Deco")
		for _, panel in ipairs({ { 1, 4.6 }, { 5.6, 9.6 } }) do
			part(
				"PuertaTablero",
				s1 + 0.6,
				s2 - 0.6,
				y1 + panel[1],
				y1 + panel[2],
				f + side * 0.3,
				f + side * 0.45,
				paint,
				"Deco"
			)
		end
		part(
			"Manija",
			s2 - 1.1,
			s2 - 0.5,
			y1 + 4.9,
			y1 + 5.2,
			f + side * 0.45,
			f + side * 0.8,
			DORADO,
			"Deco"
		)
		part("Bisagra", s1, s1 + 0.3, y1 + 1.5, y1 + 2.3, f, f + side * 0.5, NEGRO, "Deco")
		part("Bisagra", s1, s1 + 0.3, high - 2.8, high - 2, f, f + side * 0.5, NEGRO, "Deco")
	end

	local cursor = a
	local holes = openings or {}
	for index, hole in ipairs(holes) do
		local from, to, low, high = hole[1], hole[2], hole[3], hole[4]
		local nextStart = b
		if holes[index + 1] then
			nextStart = holes[index + 1][1]
		end
		segment(cursor, from, y1, y2)
		segment(from, to, y1, low) -- antepecho (debajo de la ventana)
		segment(from, to, high, y2) -- dintel (encima del hueco)
		local frame = trim or BLANCO
		part("Marco", from - 0.6, to + 0.6, high, high + 0.6, -0.75, 0.75, frame, "Deco")
		part("Marco", from - 0.6, from + 0.15, low, high, -0.75, 0.75, frame, "Deco")
		part("Marco", to - 0.15, to + 0.6, low, high, -0.75, 0.75, frame, "Deco")
		if low > y1 then -- ventana: repisa, cruceta y persiana
			part("Repisa", from - 0.9, to + 0.9, low - 0.35, low + 0.05, -1.05, 1.05, PAPEL, "Deco")
			local middle = (from + to) / 2
			part("Cruceta", middle - 0.1, middle + 0.1, low, high, -0.15, 0.15, PAPEL, "Deco")

			part("Persiana", from, to, high - 0.9, high, -0.3, 0.3, frame, "Deco")
		else -- puerta: umbral y hoja abierta donde haya pared libre
			part("Umbral", from, to, y1, y1 + 0.14, -1.3, 1.3, PIEDRA, "Deco")
			if nextStart - to >= 5 then
				leaf(to + 0.7, to + 5, high, frame)
			elseif from - cursor >= 5 then
				leaf(from - 5, from - 0.7, high, frame)
			end
		end
		cursor = to
	end
	segment(cursor, b, y1, y2)
	part("Cornisa", a, b, y2 - 0.7, y2, -0.8, 0.8, PAPEL, "Deco")
end

-- Escalera de escalones de 1 stud de alto, desde el suelo (Y=1) hasta Y = 1 + steps.
-- Sube de "bottom" a "top" a lo largo del eje; de c1 a c2 es su ancho.
local function stairs(
	axis: string,
	bottom: number,
	top: number,
	c1: number,
	c2: number,
	steps: number,
	appearance,
	alt
)
	local depth = (top - bottom) / steps
	local function at(along: number, y: number, across: number): Vector3
		if axis == "X" then
			return v(along, y, across)
		end
		return v(across, y, along)
	end
	for i = 1, steps do
		local from = bottom + depth * (i - 1)
		local to = bottom + depth * i
		local paint = if i % 2 == 0 then alt else appearance
		if axis == "X" then
			box("Escalon", from, to, 1, 1 + i, c1, c2, paint)
		else
			box("Escalon", c1, c2, 1, 1 + i, from, to, paint)
		end
	end
	-- Pasamanos a los dos lados
	for _, across in ipairs({ c1 - 0.2, c2 + 0.2 }) do
		beam("Pasamanos", at(bottom, 4.5, across), at(top, 4.5 + steps, across), 0.45, DORADO)
		for i = 0, 2 do
			local along = bottom + (top - bottom) * i / 2
			local y = 1 + steps * i / 2
			beam("PasamanosPoste", at(along, y, across), at(along, y + 3.5, across), 0.35, GRIS)
		end
	end
end

-- Barandal: un riel sólido arriba y postes de adorno. "gaps" son los huecos {desde, hasta}.
local function rail(
	axis: string,
	at: number,
	a: number,
	b: number,
	floorY: number,
	gaps,
	appearance
)
	local function run(from: number, to: number)
		if to - from < 0.5 then
			return
		end
		-- Un poste en cada punta y uno más cada 32 studs (los tramos cortos, uno solo).
		local count = math.floor((to - from) / 48 + 0.5)
		if count == 0 and to - from > 8 then
			count = 1
		end
		if axis == "X" then
			box("Barandal", from, to, floorY + 2.4, floorY + 3.1, at - 0.3, at + 0.3, appearance)
		else
			box("Barandal", at - 0.3, at + 0.3, floorY + 2.4, floorY + 3.1, from, to, appearance)
		end
		for i = 0, count do
			local p = from + 0.3 + (to - from - 0.6) * i / math.max(1, count)
			local x = if axis == "X" then p else at
			local z = if axis == "X" then at else p
			pole("BarandalPoste", 0.5, x, floorY, floorY + 2.4, z, METAL, "Deco")
		end
	end

	local cursor = a
	for _, gap in ipairs(gaps or {}) do
		run(cursor, gap[1])
		cursor = gap[2]
	end
	run(cursor, b)
end

-- Flor: tallo, cuatro pétalos y centro.
local function flower(x: number, z: number, paint)
	ball("Flor", 0.9, x, 1.45, z, paint)
end

local function stone(x: number, z: number, size: number)
	ball("Piedra", size, x, 1, z, PIEDRA)
end

local function tuft(x: number, z: number)
	beam("Brizna", v(x, 1, z), v(x - 0.45, 2, z), 0.2, HOJA_CLARA)
	beam("Brizna", v(x, 1, z), v(x + 0.45, 1.9, z - 0.2), 0.2, HOJA)
end

-- Tierra, raíces, piedras y flores al pie de un árbol.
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

-- Árboles de formas distintas.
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

local function palmTree(x: number, z: number)
	treeBase(x, z)
	pole("Tronco", 1.6, x, 1, 7, z, TRONCO)
	pole("Tronco", 1.3, x + 0.3, 7, 14, z, TRONCO)
	for i = 1, 6 do
		disc("Anillo", 1.95, x + 0.1, i * 2, i * 2 + 0.35, z, MADERA_CLARA)
	end
	local top = v(x + 0.3, 14.2, z)
	for i = 0, 7 do
		local a = i * math.pi / 4
		local mid = v(top.X + math.cos(a) * 2.6, 14.9, top.Z + math.sin(a) * 2.6)
		local tip = v(top.X + math.cos(a) * 5, 13.2, top.Z + math.sin(a) * 5)
		local paint = if i % 2 == 0 then HOJA else HOJA_CLARA
		beam("Palma", top, mid, 0.9, paint)
		beam("Palma", mid, tip, 0.6, paint)
	end
	ball("Coco", 1.3, x + 1, 13.4, z, TRONCO)
	ball("Coco", 1.3, x - 0.3, 13.3, z + 0.7, TRONCO)
	ball("Coco", 1.2, x - 0.2, 13.4, z - 0.7, TRONCO)
end

-- Banca de tablones con patas de fierro. "back" (1 o -1) es el lado del respaldo.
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

-- Mesa de comedor de tablones con dos bancas y la comida servida.
local function diningTable(x: number, z: number)
	shadow(x, z, 9)
	for _, t in ipairs({ -1.22, 0, 1.22 }) do
		box(
			"Mesa",
			x - 4,
			x + 4,
			3.7,
			4.05,
			z + t - 0.57,
			z + t + 0.57,
			if t == 0 then MADERA else MADERA_CLARA
		)
	end
	for _, dx in ipairs({ -3.4, 3.4 }) do
		for _, dz in ipairs({ -1.3, 1.3 }) do
			deco(
				"MesaPata",
				x + dx - 0.25,
				x + dx + 0.25,
				1,
				3.7,
				z + dz - 0.25,
				z + dz + 0.25,
				GRIS
			)
		end
		deco("MesaTravesano", x + dx - 0.2, x + dx + 0.2, 2, 2.3, z - 1.3, z + 1.3, GRIS)
	end
	for _, side in ipairs({ -3.2, 3.2 }) do
		for _, t in ipairs({ -0.36, 0.36 }) do
			box(
				"MesaBanca",
				x - 4,
				x + 4,
				2.3,
				2.6,
				z + side + t - 0.32,
				z + side + t + 0.32,
				MADERA_CLARA
			)
		end
		for _, dx in ipairs({ -3.2, 3.2 }) do
			deco(
				"MesaBancaPata",
				x + dx - 0.25,
				x + dx + 0.25,
				1,
				2.3,
				z + side - 0.5,
				z + side + 0.5,
				GRIS
			)
		end
	end
	for i, spot in ipairs({ { -2.4, -0.9 }, { 2.4, 0.9 } }) do
		local px, pz = x + spot[1], z + spot[2]
		disc("Plato", 1.5, px, 4.05, 4.15, pz, PAPEL)
		if i % 2 == 0 then -- taco
			deco("Tortilla", px - 0.45, px + 0.45, 4.18, 4.4, pz - 0.25, pz + 0.25, ARENA)
			deco("Relleno", px - 0.35, px + 0.35, 4.4, 4.52, pz - 0.15, pz + 0.15, VERDE)
		else -- fruta y pan
			ball("Manzana", 0.6, px - 0.2, 4.45, pz, ROJO)
			ball("Pan", 0.55, px + 0.35, 4.35, pz, MADERA_CLARA)
		end
		disc("Vaso", 0.55, px + 1.05, 4.05, 4.85, pz, color(i + 1))
	end
	disc("Servilletero", 0.8, x, 4.05, 4.7, z, METAL)
end

-- Pupitre con libros, lápiz y silla. El pizarrón queda al oeste.
local function desk(x: number, z: number, appearance)
	box("Pupitre", x - 1.4, x + 1.4, 3.15, 3.45, z - 2, z + 2, MADERA_CLARA)
	deco("PupitreCanto", x - 1.5, x + 1.5, 3.05, 3.2, z - 2.1, z + 2.1, appearance)
	deco("Cajonera", x - 0.9, x + 0.9, 2.4, 3.05, z - 1.6, z + 1.6, appearance)
	for _, dz in ipairs({ -1.75, 1.75 }) do
		deco("PupitrePata", x - 1.2, x + 1.2, 1, 3.1, z + dz - 0.12, z + dz + 0.12, GRIS)
	end
	deco("Libro", x - 1, x + 0.1, 3.45, 3.7, z - 1.6, z - 0.4, appearance)
	deco("LibroHojas", x - 0.95, x + 0.15, 3.5, 3.65, z - 1.55, z - 0.45, PAPEL)
	deco("Cuaderno", x - 0.2, x + 0.9, 3.45, 3.52, z + 0.1, z + 0.85, PAPEL)

	deco("Lapiz", x + 1.05, x + 1.2, 3.45, 3.6, z + 0.2, z + 1.4, AMARILLO)
	deco("LapizPunta", x + 1.07, x + 1.18, 3.47, 3.58, z + 1.4, z + 1.65, NEGRO)
	deco("Silla", x + 2.1, x + 3.7, 2.3, 2.55, z - 0.85, z + 0.85, appearance)
	for _, dz in ipairs({ -0.7, 0.7 }) do
		deco("SillaPata", x + 2.2, x + 3.6, 1, 2.3, z + dz - 0.1, z + dz + 0.1, GRIS)
	end
	deco("SillaPoste", x + 3.5, x + 3.6, 2.55, 3.5, z - 0.7, z + 0.7, GRIS)
	deco("SillaRespaldo", x + 3.45, x + 3.75, 3.5, 4.5, z - 0.85, z + 0.85, appearance)
end

local function trashCan(x: number, z: number, appearance)
	pole("Bote", 2.3, x, 1, 4, z, appearance)
	disc("BoteAro", 2.55, x, 1, 1.35, z, NEGRO)
	disc("BoteAro", 2.5, x, 3.4, 3.65, z, GRIS_CLARO)
	disc("BoteTapa", 2.8, x, 4, 4.35, z, GRIS)
	disc("BoteTapa", 1.8, x, 4.35, 4.65, z, GRIS)
	disc("BoteBoca", 0.9, x, 4.65, 4.68, z, NEGRO)
	deco("BoteEtiqueta", x - 0.6, x + 0.6, 2, 3, z + 1.05, z + 1.22, PAPEL)
	deco("BoteSimbolo", x - 0.25, x + 0.25, 2.25, 2.75, z + 1.2, z + 1.28, VERDE)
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

local function planter(x: number, z: number, floorY: number, paint)
	pole("Maceta", 2.4, x, floorY, floorY + 1.6, z, TEJA_CLARA)
	disc("MacetaBorde", 2.9, x, floorY + 1.6, floorY + 1.95, z, TEJA)
	disc("MacetaTierra", 2.3, x, floorY + 1.95, floorY + 2, z, TIERRA)
	ball("Planta", 2.3, x, floorY + 2.7, z, HOJA)
	ball("Planta", 1.5, x + 0.8, floorY + 2.6, z + 0.4, HOJA_CLARA)
	ball("Planta", 1.4, x - 0.8, floorY + 2.5, z - 0.4, SETO)
	ball("Flor", 0.8, x, floorY + 4, z, paint)
	ball("Flor", 0.6, x + 0.9, floorY + 3.3, z + 0.6, paint)
	ball("Flor", 0.6, x - 0.8, floorY + 3.2, z - 0.7, paint)
end

local function backpack(x: number, z: number, floorY: number, appearance)
	deco("Mochila", x - 0.9, x + 0.9, floorY, floorY + 1.8, z - 0.55, z + 0.55, appearance)
	tube("MochilaTapa", "X", 1.1, 1.8, v(x, floorY + 1.8, z), appearance, "Deco")
	deco(
		"MochilaBolsa",
		x - 0.65,
		x + 0.65,
		floorY + 0.2,
		floorY + 1.1,
		z + 0.55,
		z + 0.9,
		AMARILLO
	)
	deco("Cierre", x - 0.55, x + 0.55, floorY + 0.95, floorY + 1.02, z + 0.9, z + 0.95, NEGRO)
	for _, dx in ipairs({ -0.6, 0.6 }) do
		deco(
			"Asa",
			x + dx - 0.12,
			x + dx + 0.12,
			floorY + 0.3,
			floorY + 1.9,
			z - 0.85,
			z - 0.6,
			NEGRO
		)
	end
	deco("AsaMano", x - 0.35, x + 0.35, floorY + 2.35, floorY + 2.6, z - 0.15, z + 0.15, NEGRO)
	ball("Llavero", 0.35, x + 0.9, floorY + 0.9, z + 0.7, ROJO)
end

-- Trampolín: base sólida, lona etiquetada (la lee TrampolineController), resortes y patas.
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

-- Rampa inclinada que baja hacia +Z, con bordes de color.
local function slide(
	x1: number,
	x2: number,
	z1: number,
	y1: number,
	z2: number,
	y2: number,
	appearance,
	edge
)
	local run = z2 - z1
	local drop = y1 - y2
	local length = math.sqrt(run * run + drop * drop)
	local angle = math.deg(math.atan(drop / run))
	local midY = (y1 + y2) / 2
	local midZ = (z1 + z2) / 2
	local floor = add(
		"Tobogan",
		Vector3.new(x2 - x1, 0.8, length),
		Vector3.new((x1 + x2) / 2, midY - 0.4, midZ),
		appearance
	)
	floor.rotation = Vector3.new(angle, 0, 0)
	for _, x in ipairs({ x1 - 0.3, x2 + 0.3 }) do
		local side =
			add("ToboganBorde", Vector3.new(0.6, 2, length), Vector3.new(x, midY + 0.3, midZ), edge)
		side.rotation = Vector3.new(angle, 0, 0)
	end
end

----------------------------------------------------------------------------------------------
-- 3. Áreas del patio
----------------------------------------------------------------------------------------------

-- 3.1 Suelo, bardas y zonas seguras -----------------------------------------------------------

box("Suelo", -94, 94, 0, 1, -82, 82, SUELO)

for _, z in ipairs({ -81, 81 }) do
	box("Barda", -94, 94, 1, 17, z - 1, z + 1, LADRILLO)
	box("BardaRemate", -94, 94, 17, 17.8, z - 1.3, z + 1.3, CREMA, "Deco")
	box("Barrera", -94, 94, 17, 60, z - 1, z + 1, INVISIBLE)
end
box("Barda", -94, -92, 1, 17, -80, 80, LADRILLO)
box("BardaRemate", -94.3, -91.7, 17, 17.8, -80, 80, CREMA, "Deco")
box("Barrera", -94, -92, 17, 60, -80, 80, INVISIBLE)

-- Barda este con reja en medio, para ver la calle y el autobús
for _, range in ipairs({ { -80, -26 }, { 26, 80 } }) do
	box("Barda", 92, 94, 1, 17, range[1], range[2], LADRILLO)
	box("BardaRemate", 91.7, 94.3, 17, 17.8, range[1], range[2], CREMA, "Deco")
end
box("Barrera", 92, 94, 17, 60, -80, 80, INVISIBLE)
box("Barrera", 92.5, 93.5, 1, 17, -26, 26, INVISIBLE)
box("RejaBase", 92, 94, 1, 3, -26, 26, CREMA)
for i = 0, 8 do
	pole("RejaBarrote", 0.7, 93, 3, 15, -24 + i * 6, AZUL, "Deco")
end
box("RejaRiel", 92.6, 93.4, 14, 15, -26, 26, AZUL, "Deco")
for _, z in ipairs({ -26, 26 }) do
	pole("RejaColumna", 3, 93, 1, 19, z, AMARILLO, "Deco")
	ball("RejaBola", 3.5, 93, 20, z, ROJO)
end

-- Zonas seguras: 20 de fondo, despejadas. Los pisos se ven; las zonas son invisibles.
for _, zone in ipairs({ { "A", -1, AZUL }, { "B", 1, NARANJA } }) do
	local letter, side, paint = zone[1], zone[2], zone[3]
	box("PisoZona" .. letter, side * 72, side * 92, 1, 1.1, -80, 80, paint, "Deco")
	box("LineaZona" .. letter, side * 71, side * 72, 1, 1.15, -80, 80, BLANCO, "Deco")
	box("Zona" .. letter, side * 72, side * 92, 1, 13, -80, 80, INVISIBLE, "Zone")
end

-- Murales (pintura plana sobre las bardas)
-- Oeste: sol, colinas y arcoíris
tube("MuralSol", "X", 9, 0.2, Vector3.new(-91.9, 11, -48), AMARILLO, "Deco")
tube("MuralSolCentro", "X", 6, 0.2, Vector3.new(-91.8, 11, -48), NARANJA, "Deco")
for i, paint in ipairs({ ROJO, NARANJA, AMARILLO, VERDE, AZUL, MORADO }) do
	local half = 22 - i * 2.6
	box("MuralArcoiris", -92, -91.8, 13.6 - i * 1.5, 15.1 - i * 1.5, -half, half, paint, "Deco")
end
for i, z in ipairs({ 34, 46, 60 }) do
	tube(
		"MuralColina",
		"X",
		11 + i,
		0.15 + i * 0.05,
		Vector3.new(-91.9, 1, z),
		if i % 2 == 0 then VERDE else SETO,
		"Deco"
	)
end
-- Este (partes sólidas): globos de colores
for i, z in ipairs({ -66, -50, -36, 36, 50, 66 }) do
	local y = if i % 2 == 0 then 11 else 8
	tube("MuralGlobo", "X", 6, 0.2, Vector3.new(91.9, y, z), color(i), "Deco")
end
-- Norte y sur (se ven desde los callejones): franjas de cuadros
for i = 1, 3 do
	local x = -96 + i * 48
	box("MuralCuadro", x - 3, x + 3, 5, 11, -80, -79.8, color(i), "Deco")
	box("MuralCuadro", x - 3, x + 3, 5, 11, 79.8, 80, color(i + 3), "Deco")
end

-- 3.2 Norte: salones (planta baja) y balcón (arriba) ------------------------------------------

for i, c in ipairs({ -32, 0, 32 }) do
	local paint = ({ CREMA, MENTA, DURAZNO })[i]
	local trim = ({ ROJO, AZUL, MORADO })[i]
	box(
		"SalonPiso",
		c - 15.5,
		c + 15.5,
		1,
		1.05,
		-71,
		-47,
		({
			look(200, 150, 100, Enum.Material.WoodPlanks),
			look(160, 200, 240),
			look(240, 200, 120),
		})[i],
		"Deco"
	)
	-- Frente (al patio): puerta a la izquierda y ventana baja a la derecha
	wall("X", -46.5, c - 16, c + 16, 1, 15, paint, {
		{ c - 12.5, c - 3.5, 1, 12 },
		{ c + 4, c + 12, 4, 11 },
	}, trim, 1)
	-- Atrás (al callejón): ventana a la izquierda y puerta a la derecha
	wall("X", -71.5, c - 16, c + 16, 1, 15, paint, {
		{ c - 12, c - 4, 4, 11 },
		{ c + 3.5, c + 12.5, 1, 12 },
	}, trim, -1)
	sign("SALÓN " .. i, c + 8, 13.2, -45.7, 9, "Back", BLANCO)

	-- Pizarrón en la pared oeste de cada salón, con marco, repisa, gises y texto
	local westX = c - 15.4
	deco("Pizarron", westX, westX + 0.15, 4, 10, -70.6, -60.9, PIZARRON)
	deco("PizarronMarco", westX, westX + 0.35, 10, 10.45, -71, -60.5, MADERA_CLARA)
	deco("PizarronMarco", westX, westX + 0.35, 3.55, 4, -71, -60.5, MADERA_CLARA)
	deco("PizarronMarco", westX, westX + 0.35, 4, 10, -71, -70.6, MADERA_CLARA)
	deco("PizarronMarco", westX, westX + 0.35, 4, 10, -60.9, -60.5, MADERA_CLARA)
	deco("PizarronRepisa", westX, westX + 0.9, 3.3, 3.55, -70.6, -60.9, MADERA)
	for n, z in ipairs({ -68.5, -67.4, -66.3 }) do
		deco(
			"Gis",
			westX + 0.45,
			westX + 0.65,
			3.55,
			3.75,
			z,
			z + 0.7,
			({ PAPEL, AMARILLO, ROSA })[n]
		)
	end
	deco("Borrador", westX + 0.3, westX + 0.85, 3.55, 3.95, -63.5, -62.2, AZUL)
	local lesson = deco("Leccion", westX + 0.16, westX + 0.22, 4.5, 9.5, -70, -61.5, PIZARRON)
	lesson.text = ({ "2 + 2 = 4", "A  E  I  O  U", "¡RECREO!" })[i]
	lesson.face = "Right"
	lesson.ink = Color3.fromRGB(235, 240, 230)

	-- Casilleros en la pared este
	local eastX = c + 15.5
	for n = 0, 3 do
		local z = -70.8 + n * 2.3
		local door = color(i + n + 2)
		box("Casillero", eastX - 1.3, eastX, 1, 9, z, z + 2.2, GRIS_CLARO)
		deco("CasilleroPuerta", eastX - 1.45, eastX - 1.3, 1.3, 8.7, z + 0.15, z + 2.05, door)
		deco("Rejilla", eastX - 1.52, eastX - 1.45, 7.4, 7.9, z + 0.5, z + 1.7, NEGRO)
		deco("CasilleroManija", eastX - 1.65, eastX - 1.45, 4.6, 5.4, z + 1.65, z + 1.9, METAL)
		deco("CasilleroNumero", eastX - 1.52, eastX - 1.45, 6.4, 6.9, z + 0.8, z + 1.4, PAPEL)
	end
	-- Reloj de pared con manecillas
	local clockX = eastX - 0.2
	tube("RelojAro", "X", 3, 0.3, v(clockX, 11.6, -66), NEGRO, "Deco")
	tube("RelojCara", "X", 2.6, 0.3, v(clockX - 0.1, 11.6, -66), PAPEL, "Deco")
	beam("RelojHora", v(clockX - 0.3, 11.6, -66), v(clockX - 0.3, 12.4, -66), 0.16, NEGRO)
	beam("RelojMinuto", v(clockX - 0.3, 11.6, -66), v(clockX - 0.3, 11.9, -65), 0.12, ROJO)

	-- Carteles en la pared del frente
	for n, poster in ipairs({ { c - 1.8, "¡LEE!" }, { c + 1.9, "RECICLA" } }) do
		local x = poster[1]
		deco("CartelMarco", x - 1.6, x + 1.6, 5.3, 9.7, -47.15, -47, color(i + n * 3))
		local sheet = deco("Cartel", x - 1.3, x + 1.3, 5.6, 9.4, -47.25, -47.15, PAPEL)
		sheet.text = poster[2]
		sheet.face = "Front"
		ball("Chinche", 0.3, x, 9.5, -47.25, ROJO)
	end

	desk(c - 6, -64.5, color(i + 1))
	desk(c - 6, -55, color(i + 3))
	desk(c + 3, -64.5, color(i + 5))
	desk(c + 3, -55, color(i + 7))
	box("LamparaSalon", c - 3, c + 3, 14.6, 15, -60, -58, LUZ, "Deco").light = 22
	backpack(c + 13, -50, 1, color(i + 4))
end

-- Paredes laterales y divisiones con puerta: se puede correr de salón en salón
wall("Z", -47.5, -72, -46, 1, 15, LILA, {})
wall("Z", 47.5, -72, -46, 1, 15, LILA, {})
for _, x in ipairs({ -16, 16 }) do
	wall("Z", x, -71, -47, 1, 15, BLANCO, { { -59.5, -49.5, 1, 12 } }, AMARILLO, 1)
end

-- Techo de los salones = piso del balcón (cara de arriba en Y=16)
box("BalconPiso", -48, 48, 15, 16, -72, -46, CEMENTO)
box("BalconFaja", -48, 48, 14.6, 16.05, -46.05, -45.8, ROJO, "Deco")
for i = -1, 1 do
	box("BalconLoseta", i * 28 - 5, i * 28 + 5, 16, 16.05, -63, -55, color(i + 5), "Deco")
end
rail("X", -46.4, -48, 48, 16, { { -19.6, -12.4 }, { 11, 21 } }, ROJO)
rail("X", -71.6, -48, 48, 16, {}, ROJO)
rail("Z", -47.6, -71.3, -46.7, 16, { { -64, -56 } }, ROJO)
rail("Z", 47.6, -71.3, -46.7, 16, { { -64, -56 } }, ROJO)

-- Dos escaleras, una en cada extremo
stairs("X", -66.75, -48, -64, -56, 15, AZUL, TURQUESA)
stairs("X", 66.75, 48, -64, -56, 15, AZUL, TURQUESA)

-- Tobogán de tubo del balcón al patio, con aros de colores
slide(-19, -13, -46, 16, -24, 1, TURQUESA, AZUL)
for i = 1, 3 do
	local z = -46 + i * 6
	local y = 16 - i * 6 * 15 / 22
	for _, x in ipairs({ -19.8, -12.2 }) do
		box("AroLado", x - 0.4, x + 0.4, y, y + 8, z - 0.5, z + 0.5, color(i * 2), "Deco")
	end
	tube("AroArriba", "X", 1.4, 8.4, Vector3.new(-16, y + 8.3, z), color(i * 2), "Deco")
end

-- Torre del reloj en el balcón
box("TorreReloj", -7, 7, 16, 23, -71.3, -69.3, CREMA)
box("TorreTecho", -8, 8, 23, 24.2, -71.3, -69, ROJO)
ball("TorreBola", 2.5, 0, 25.4, -70.2, AMARILLO)
tube("RelojAro", "Z", 6, 0.3, Vector3.new(0, 19.8, -69.15), NEGRO, "Deco")
tube("RelojCara", "Z", 5, 0.3, Vector3.new(0, 19.8, -69), BLANCO, "Deco")
box("RelojHora", -0.2, 0.2, 19.8, 21.4, -68.85, -68.75, NEGRO, "Deco")
box("RelojMinuto", 0, 2, 19.65, 19.95, -68.85, -68.75, ROJO, "Deco")
sign("ESCUELA PRIMARIA", 0, 16.2 + 1.2, -69.1, 13, "Back", AMARILLO)

for i, x in ipairs({ -40, -28, 28, 40 }) do
	planter(x, -68, 16, color(i * 2))
end
bench(-34, -68.5, "X", AMARILLO)
bench(34, -68.5, "X", TURQUESA)
backpack(-25, -60, 16, MORADO)

-- 3.3 Sur: comedor (abierto al norte y al oeste) y cooperativa --------------------------------

box("ComedorPiso", -48, 14, 1, 1.05, 46, 72, look(245, 235, 200), "Deco")
for _, x in ipairs({ -47, -30, -15, 0 }) do
	pole("ComedorColumna", 2, x, 1, 15, 47, AMARILLO)
end
pole("ComedorColumna", 2, -47, 1, 15, 61, AMARILLO)

wall("X", 71.5, -48, 14, 1, 15, DURAZNO, {
	{ -42, -34, 4, 11 },
	{ -25, -16, 1, 12 },
	{ -8, 4, 4, 11 },
}, TURQUESA, -1)
for _, x in ipairs({ -36, -18, -1 }) do
	diningTable(x, 54)
	diningTable(x, 65.5)
	box("LamparaComedor", x - 2, x + 2, 14.6, 15, 59, 61, LUZ, "Deco").light = 20
end
box("BarraComida", 9, 13.5, 1, 4, 60, 70, MADERA)
for i, z in ipairs({ 62, 65, 68 }) do
	pole("Olla", 2.2, 11, 4, 5.4, z, color(i * 3))
end

-- Cooperativa: tres entradas (patio, comedor y lado este)
wall("X", 46.5, 14, 48, 1, 15, MENTA, {
	{ 17, 26, 1, 12 },
	{ 30, 44, 4, 11 },
}, ROJO, -1)
wall("Z", 14.5, 47, 71, 1, 15, MENTA, { { 48, 57, 1, 12 } }, ROJO, -1)
wall("Z", 47.5, 47, 71, 1, 15, MENTA, { { 61, 70, 1, 12 } }, ROJO, 1)
wall("X", 71.5, 14, 48, 1, 15, MENTA, { { 26, 36, 4, 11 } }, ROJO, -1)
box("CoopPiso", 15, 47, 1, 1.05, 47, 71, look(180, 220, 255), "Deco")
box("Mostrador", 30, 44, 1, 4, 55, 57, ROJO)
box("MostradorTapa", 29.5, 44.5, 4, 4.4, 54.6, 57.4, BLANCO)
for i = 1, 4 do
	ball("Dulce", 1.2, 29.5 + i * 2.9, 5, 56, color(i))
end
box("Repisa", 30, 46, 6, 6.4, 69.5, 71, MADERA, "Deco")
box("Repisa", 30, 46, 9.5, 9.9, 69.5, 71, MADERA, "Deco")
for i = 1, 4 do
	box("Caja", 28 + i * 3.6, 30 + i * 3.6, 6.4, 8.4, 69.7, 71, color(i + 2), "Deco")
	pole("Refresco", 1, 29 + i * 3.6, 9.9, 11.8, 70.2, color(i + 5), "Deco")
end
box("Refrigerador", 16, 20, 1, 9, 66, 70.5, BLANCO)
box("RefrigeradorPuerta", 16.5, 19.5, 2, 8.5, 65.8, 66, VIDRIO, "Deco")
box("LamparaCoop", 28, 34, 14.6, 15, 58, 60, LUZ, "Deco").light = 24

-- Toldo de rayas y letreros
for i = 0, 4 do
	local paint = if i % 2 == 0 then ROJO else BLANCO
	box("Toldo", 30 + i * 2.8, 32.8 + i * 2.8, 11.8, 12.4, 43.5, 46, paint, "Deco")
end
sign("COOPERATIVA", 31, 13.6, 45.6, 16, "Front", AMARILLO)
sign("COMEDOR", -22.5, 13.6, 45.6, 13, "Front", BLANCO)

-- Azotea transitable (cara de arriba en Y=16)
box("AzoteaPiso", -48, 48, 15, 16, 46, 72, CEMENTO)
box("AzoteaFaja", -48, 48, 14.6, 16.05, 45.8, 46.05, AZUL, "Deco")
rail("X", 46.4, -48, 48, 16, { { -36, -24 }, { 6, 14 } }, AZUL)
rail("X", 71.6, -48, 48, 16, {}, AZUL)
rail("Z", -47.6, 46.7, 71.3, 16, { { 50, 58 } }, AZUL)
rail("Z", 47.6, 46.7, 71.3, 16, { { 50, 58 } }, AZUL)
stairs("X", -66.75, -48, 50, 58, 15, MORADO, ROSA)
stairs("X", 66.75, 48, 50, 58, 15, MORADO, ROSA)

-- Tinaco, mesas con sombrilla y aire acondicionado
pole("Tinaco", 8, 38, 17, 23, 65, NEGRO)
pole("TinacoTapa", 3, 38, 23, 24, 65, NEGRO)
pole("TinacoBase", 6, 38, 16, 17, 65, GRIS)
for i, x in ipairs({ -30, -6, 18 }) do
	pole("SombrillaPalo", 0.6, x, 16, 24, 62, METAL, "Deco")
	pole("Sombrilla", 9, x, 24, 24.6, 62, color(i * 2), "Deco")
	pole("SombrillaPunta", 4, x, 24.6, 25.4, 62, BLANCO, "Deco")
	pole("MesaRedonda", 4.5, x, 18.4, 19, 62, BLANCO)
	pole("MesaRedondaPata", 1, x, 16, 18.4, 62, GRIS)
end
box("Aire", 8, 14, 16, 18.5, 66, 70, METAL)
box("Aire", -44, -38, 16, 18.5, 66, 70, METAL)
planter(44, 50, 16, ROJO)
planter(-44, 68, 16, AMARILLO)

-- 3.4 Centro: cancha techada -------------------------------------------------------------------

box("CanchaPiso", -30, 30, 1, 1.05, -20, 20, look(70, 170, 210), "Deco")
box("CanchaArea", -30, -18, 1, 1.08, -10, 10, NARANJA, "Deco")
box("CanchaArea", 18, 30, 1, 1.08, -10, 10, NARANJA, "Deco")
pole("CanchaCirculo", 13, 0, 1, 1.1, 0, BLANCO, "Deco")
pole("CanchaCirculoDentro", 11.8, 0, 1, 1.12, 0, AMARILLO, "Deco")
for _, z in ipairs({ -20, 20 }) do
	box("LineaCancha", -30, 30, 1, 1.15, z - 0.3, z + 0.3, BLANCO, "Deco")
end
for _, x in ipairs({ -30, 0, 30 }) do
	box("LineaCancha", x - 0.3, x + 0.3, 1, 1.15, -20, 20, BLANCO, "Deco")
end

for _, side in ipairs({ -1, 1 }) do
	-- Portería
	for _, z in ipairs({ -6, 6 }) do
		pole("PorteriaPoste", 0.8, side * 28, 1, 8, z, BLANCO)
	end
	tube("PorteriaTravesano", "Z", 0.8, 12.8, Vector3.new(side * 28, 8.2, 0), BLANCO)
	-- Red de la portería hecha de hilos
	local back = side * 30
	for n = 0, 4 do
		local z = -6 + n * 3
		deco("Red", back - 0.06, back + 0.06, 1, 7.4, z - 0.06, z + 0.06, PAPEL)
		beam("Red", v(side * 28, 8.2, z), v(back, 7.4, z), 0.12, PAPEL)
	end
	for n = 1, 3 do
		local y = 1 + n * 2
		deco("Red", back - 0.06, back + 0.06, y, y + 0.12, -6, 6, PAPEL)
		for _, z in ipairs({ -6, 6 }) do
			beam("Red", v(side * 28, y, z), v(back, y, z), 0.12, PAPEL)
		end
	end
	disc("PosteBase", 1.6, side * 28, 1, 1.5, -6, GRIS)
	disc("PosteBase", 1.6, side * 28, 1, 1.5, 6, GRIS)
	-- Canasta
	pole("CanastaPoste", 1.2, side * 31, 1, 12, 0, AZUL)
	box("Tablero", side * 30 - 0.25, side * 30 + 0.25, 10, 14, -4, 4, BLANCO)
	box(
		"TableroCuadro",
		side * 29.7 - 0.05,
		side * 29.7 + 0.05,
		10.8,
		12.4,
		-1.4,
		1.4,
		ROJO,
		"Deco"
	)
	-- Aro redondo y red de hilos
	local hoopX = side * 28.3
	for n = 0, 7 do
		local a1, a2 = n * math.pi / 4, (n + 1) * math.pi / 4
		beam(
			"Aro",
			v(hoopX + math.cos(a1) * 1.4, 10.7, math.sin(a1) * 1.4),
			v(hoopX + math.cos(a2) * 1.4, 10.7, math.sin(a2) * 1.4),
			0.25,
			NARANJA
		)
		beam(
			"RedCanasta",
			v(hoopX + math.cos(a1) * 1.4, 10.6, math.sin(a1) * 1.4),
			v(hoopX + math.cos(a2) * 0.8, 8.8, math.sin(a2) * 0.8),
			0.1,
			PAPEL
		)
	end
	deco("AroSoporte", side * 28.6, side * 29.7, 10.5, 10.9, -0.3, 0.3, NARANJA)
	for _, z in ipairs({ -4, 4 }) do
		deco("TableroMarco", side * 29.65, side * 30.3, 10, 14, z - 0.2, z + 0.2, ROJO)
	end
	deco("TableroMarco", side * 29.65, side * 30.3, 13.8, 14.2, -4.2, 4.2, ROJO)
	disc("CanastaColchon", 2.2, side * 31, 1, 4.5, 0, AZUL)
end

-- Postes y techo a dos aguas (muy alto, para no estorbar la cámara)
for _, x in ipairs({ -32, 0, 32 }) do
	for _, z in ipairs({ -22, 22 }) do
		pole("TechoPoste", 1.6, x, 1, 27, z, METAL)
		pole("TechoPosteBase", 2.6, x, 1, 3, z, ROJO)
	end
end
for _, z in ipairs({ -22, 22 }) do
	tube("TechoViga", "X", 1.4, 66, Vector3.new(0, 27, z), AZUL, "Deco")
end
for i = 0, 5 do
	local paint = if i % 2 == 0 then AZUL else BLANCO
	box("Techo", -33 + i * 11, -22 + i * 11, 27.6, 28.6, -24, 24, paint)
end
tube("TechoCumbrera", "X", 3, 67, Vector3.new(0, 29, 0), AMARILLO, "Deco")
for i = 1, 4 do
	ball("Banderin", 2, -40 + i * 16, 26, 24, color(i))
	ball("Banderin", 2, -40 + i * 16, 26, -24, color(i + 2))
end
for _, x in ipairs({ -16, 16 }) do
	pole("LamparaCancha", 4, x, 27, 27.6, 0, LUZ, "Deco").light = 30
end

-- 3.5 Oeste: zona de juegos --------------------------------------------------------------------

-- Castillo: dos plataformas (piso en Y=11) unidas por un puente
for index, z in ipairs({ -16, 12 }) do
	box("CastilloPiso", -59, -49, 10, 11, z - 5, z + 5, if index == 1 then ROSA else MORADO)
	for _, x in ipairs({ -58.4, -49.6 }) do
		for _, dz in ipairs({ -4.4, 4.4 }) do
			pole("CastilloPata", 1.2, x, 1, 10, z + dz, AMARILLO)
			pole("CastilloPalo", 0.8, x, 11, 23, z + dz, AZUL)
			box("Almena", x - 0.8, x + 0.8, 14.1, 15.4, z + dz - 0.8, z + dz + 0.8, ROJO, "Deco")
		end
	end
	pole("CastilloTecho", 14, -54, 23, 24, z, ROJO)
	pole("CastilloTecho", 10, -54, 24, 25.5, z, NARANJA, "Deco")
	pole("CastilloTecho", 6, -54, 25.5, 27, z, AMARILLO, "Deco")

	pole("CastilloAsta", 0.3, -54, 28.5, 32, z, METAL, "Deco")
	box(
		"CastilloBandera",
		-54,
		-51,
		30.2,
		32,
		z - 0.1,
		z + 0.1,
		if index == 1 then AZUL else ROSA,
		"Deco"
	)
end
rail("X", -20.7, -59, -49, 11, { { -57.5, -50.5 } }, TURQUESA)
rail("X", -11.3, -59, -49, 11, { { -57, -51 } }, TURQUESA)
rail("Z", -58.7, -20.4, -11.6, 11, {}, TURQUESA)
rail("Z", -49.3, -20.4, -11.6, 11, {}, TURQUESA)
rail("X", 7.3, -59, -49, 11, { { -57, -51 } }, TURQUESA)
rail("X", 16.7, -59, -49, 11, { { -57.5, -50.5 } }, TURQUESA)
rail("Z", -58.7, 7.6, 16.4, 11, {}, TURQUESA)
rail("Z", -49.3, 7.6, 16.4, 11, { { 8, 16 } }, TURQUESA)

box("Puente", -57, -51, 10.2, 11, -11, 7, MADERA)
for i = 0, 3 do
	box("PuenteTabla", -57, -51, 11, 11.05, -9.5 + i * 4.5, -8 + i * 4.5, TRONCO, "Deco")
end
rail("Z", -56.7, -11, 7, 11, {}, NARANJA)
rail("Z", -51.3, -11, 7, 11, {}, NARANJA)

stairs("Z", -33, -21, -57, -51, 10, VERDE, HOJA_CLARA)
slide(-57, -51, 17, 11, 33, 1, AMARILLO, ROJO) -- resbaladilla grande
trampoline(-43, 15, 75) -- sube a la segunda plataforma

-- Dos túneles de tubo (paso interior de 8 x 8)
local function tunnel(axis: string, x: number, z: number, length: number, appearance, ring)
	local half = length / 2
	if axis == "X" then
		for _, s in ipairs({ -1, 1 }) do
			box("TunelPared", x - half, x + half, 1, 9, z + s * 4, z + s * 5, appearance)
			tube("TunelCurva", "X", 2.6, length, Vector3.new(x, 9, z + s * 4), appearance, "Deco")
		end
		box("TunelTecho", x - half, x + half, 9, 10, z - 4, z + 4, appearance)
		for i = -1, 1, 2 do
			box(
				"TunelAro",
				x + i * (half - 0.6) - 0.6,
				x + i * (half - 0.6) + 0.6,
				10,
				10.8,
				z - 4.8,
				z + 4.8,
				ring,
				"Deco"
			)
			for _, s in ipairs({ -1, 1 }) do
				box(
					"TunelAroLado",
					x + i * (half - 0.6) - 0.6,
					x + i * (half - 0.6) + 0.6,
					1,
					10,
					z + s * 5,
					z + s * 5.5,
					ring,
					"Deco"
				)
			end
		end
	else
		for _, s in ipairs({ -1, 1 }) do
			box("TunelPared", x + s * 4, x + s * 5, 1, 9, z - half, z + half, appearance)
			tube("TunelCurva", "Z", 2.6, length, Vector3.new(x + s * 4, 9, z), appearance, "Deco")
		end
		box("TunelTecho", x - 4, x + 4, 9, 10, z - half, z + half, appearance)
		for i = -1, 1, 2 do
			box(
				"TunelAro",
				x - 4.8,
				x + 4.8,
				10,
				10.8,
				z + i * (half - 0.6) - 0.6,
				z + i * (half - 0.6) + 0.6,
				ring,
				"Deco"
			)
			for _, s in ipairs({ -1, 1 }) do
				box(
					"TunelAroLado",
					x + s * 5,
					x + s * 5.5,
					1,
					10,
					z + i * (half - 0.6) - 0.6,
					z + i * (half - 0.6) + 0.6,
					ring,
					"Deco"
				)
			end
		end
	end
end
tunnel("X", -40, -28, 14, VERDE, AMARILLO)
tunnel("Z", -40, 2, 16, NARANJA, MORADO)

-- Columpios
for _, z in ipairs({ -7, 11 }) do
	pole("ColumpioPoste", 1, -66, 1, 11, z, ROJO)
end
tube("ColumpioBarra", "Z", 1.2, 19, Vector3.new(-66, 11.2, 2), AZUL)
for i, z in ipairs({ -3, 2, 7 }) do
	local paint = color(i * 2)
	shadow(-66, z, 3)
	deco("ColumpioAsiento", -66.8, -65.2, 3.4, 3.7, z - 1.2, z + 1.2, paint)
	deco("AsientoBorde", -66.9, -66.7, 3.35, 3.75, z - 1.25, z + 1.25, NEGRO)
	deco("AsientoBorde", -65.3, -65.1, 3.35, 3.75, z - 1.25, z + 1.25, NEGRO)
	for _, dz in ipairs({ -1, 1 }) do
		-- cadena: eslabones alternados
		for n = 0, 3 do
			local y = 3.7 + n * 1.8
			local wide = 0.12
			if n % 2 == 0 then
				wide = 0.36
			end
			deco(
				"Cadena",
				-66 - wide / 2,
				-66 + wide / 2,
				y,
				y + 1.9,
				z + dz - (0.48 - wide) / 2,
				z + dz + (0.48 - wide) / 2,
				METAL
			)
		end
		disc("Argolla", 0.6, -66, 10.6, 11, z + dz, DORADO)
		ball("Tornillo", 0.3, -66, 3.8, z + dz, DORADO)
	end
end
for _, z in ipairs({ -7, 11 }) do
	for _, dx in ipairs({ -2.2, 2.2 }) do
		beam("ColumpioTirante", v(-66 + dx, 1, z), v(-66, 10.6, z), 0.7, ROJO)
		disc("ColumpioPie", 1.4, -66 + dx, 1, 1.4, z, GRIS)
	end
	ball("ColumpioRemate", 1.5, -66, 11.6, z, AMARILLO)
end

-- Arenero con cubeta y pelotas
box("Arena", -49, -35, 1, 1.3, 23, 37, ARENA, "Deco")
box("ArenaBorde", -49.8, -35, 1, 1.8, 22.2, 23, MADERA)
box("ArenaBorde", -49.8, -35, 1, 1.8, 37, 37.8, MADERA)
box("ArenaBorde", -49.8, -49, 1, 1.8, 23, 37, MADERA)
box("ArenaBorde", -35, -34.2, 1, 1.8, 22.2, 37.8, MADERA)
pole("Cubeta", 2, -45, 1.3, 3, 27, ROJO, "Deco")
ball("CastilloArena", 3, -40, 1.5, 33, ARENA)
pole("CastilloArenaTorre", 1.4, -40, 2.5, 4, 33, ARENA, "Deco")
ball("Pelota", 2.2, -38, 2.3, 26, AZUL)

-- 3.6 Este: jardín y fuente --------------------------------------------------------------------

box("Jardin", 36, 70, 1, 1.05, -32, 32, PASTO, "Deco")
box("Sendero", 36, 70, 1, 1.08, -3, 3, ARENA, "Deco")
box("Sendero", 47, 53, 1, 1.09, -32, 32, ARENA, "Deco")

-- Fuente: el punto de referencia del mapa
pole("FuenteBorde", 17, 50, 1, 2.6, 0, BLANCO)
pole("FuenteAgua", 15.5, 50, 2.6, 2.8, 0, AGUA, "Deco")
pole("FuenteColumna", 3.5, 50, 2.6, 8, 0, TURQUESA)
pole("FuentePlato", 9, 50, 8, 9, 0, BLANCO)
pole("FuentePlatoAgua", 8, 50, 9, 9.2, 0, AGUA, "Deco")
pole("FuenteColumna", 1.8, 50, 9, 13, 0, TURQUESA)
pole("FuentePlato", 5, 50, 13, 13.7, 0, BLANCO)
ball("FuenteEstrella", 3.5, 50, 16, 0, LUZ).light = 18
for _, offset in ipairs({ { -5.5, 0 }, { 5.5, 0 }, { 0, -5.5 }, { 0, 5.5 } }) do
	pole("Chorro", 0.7, 50 + offset[1], 2.8, 7, offset[2], AGUA, "Deco")
	ball("Gota", 1.3, 50 + offset[1], 7.3, offset[2], AGUA)
end

for _, z in ipairs({ -26, 26 }) do
	box("Seto", 37, 45, 1, 3.8, z - 1, z + 1, SETO)
	box("Seto", 55, 63, 1, 3.8, z - 1, z + 1, SETO)
	for i, x in ipairs({ 41, 59 }) do
		ball("Flor", 1.8, x, 4.2, z, color(i * 2 + 1))
	end
end
box("Seto", 67, 69, 1, 3.8, -18, -7, SETO)
box("Seto", 67, 69, 1, 3.8, 7, 18, SETO)

bench(50, -14, "X", ROJO)
bench(50, 14, "X", AZUL)
bench(63, 0, "Z", AMARILLO)

roundTree(40, -18, 9, HOJA)
pineTree(62, -18)
flowerTree(40, 18)
roundTree(62, 18, 10, HOJA_CLARA)
palmTree(58, -44)
palmTree(58, 42)
pineTree(66, -72)
pineTree(-66, 72)
roundTree(-66, -74, 8, HOJA)
flowerTree(66, 72)
flowerTree(-66, -40)
roundTree(-66, 28, 8, HOJA)

-- Flores sueltas en el pasto
for i = 1, 4 do
	local x = 37 + (i * 13) % 29
	local z = (if i % 2 == 0 then 1 else -1) * (8 + (i * 5) % 16)
	ball("Florecita", 0.8, x, 1.4, z, color(i))
end

trampoline(54, -38, 70) -- salto por diversión, junto al jardín

-- Asta con bandera
pole("AstaBase", 6, 40, 1, 2.5, -40, CEMENTO)
pole("AstaPoste", 0.8, 40, 2.5, 24, -40, METAL)
ball("AstaBola", 1.4, 40, 24.6, -40, AMARILLO)
local VERDE_BANDERA = look(34, 112, 76, Enum.Material.Fabric)
local ROJO_BANDERA = look(180, 46, 52, Enum.Material.Fabric)
local CAFE_AGUILA = look(122, 82, 46)
deco("Bandera", 40.4, 42.8, 19.5, 23.7, -40.1, -39.9, VERDE_BANDERA)
deco("Bandera", 42.8, 45.2, 19.5, 23.7, -40.1, -39.9, PAPEL)
deco("Bandera", 45.2, 47.6, 19.5, 23.7, -40.1, -39.9, ROJO_BANDERA)
-- Emblema sencillo: águila sobre un nopal con ramas verdes (se ve por los dos lados)
tube("Aguila", "Z", 0.8, 0.36, v(44, 21.8, -40), CAFE_AGUILA, "Deco")
ball("AguilaCabeza", 0.45, 44.35, 22.35, -40, CAFE_AGUILA)
beam("AguilaAla", v(43.9, 21.9, -40), v(43.2, 22.6, -40), 0.34, CAFE_AGUILA)
beam("AguilaAla", v(43.7, 21.6, -40), v(43.1, 21.9, -40), 0.34, CAFE_AGUILA)
deco("Pico", 44.5, 44.75, 22.25, 22.4, -40.2, -39.8, DORADO)
tube("Nopal", "Z", 0.55, 0.34, v(44, 21.15, -40), VERDE_BANDERA, "Deco")
for n = 0, 6 do
	local a = math.pi * (1.1 + n * 0.133)
	ball("Laurel", 0.36, 44 + math.cos(a) * 0.95, 21.75 + math.sin(a) * 0.95, -40, VERDE_BANDERA)
end
disc("AstaCorona", 1.6, 40, 24, 24.3, -40, DORADO)
for n, r in ipairs({ 8, 7 }) do
	local paint = PIEDRA
	if n == 2 then
		paint = GRIS_CLARO
	end
	disc("AstaEscalon", r, 40, 1, 1.2 + n * 0.25, -40, paint)
end

-- 3.7 Trampolines a las alturas, juegos pintados y detalles ------------------------------------

trampoline(-30, 39, 90) -- sube a la azotea del comedor
trampoline(16, -39, 90) -- sube al balcón de los salones

-- Rayuela (avión)
local hopscotch = {
	{ 0, 27 },
	{ 0, 30 },
	{ -1.6, 33 },
	{ 1.6, 33 },
	{ 0, 36 },
	{ -1.6, 39 },
	{ 1.6, 39 },
	{ 0, 42 },
}
for i, spot in ipairs(hopscotch) do
	box(
		"Rayuela",
		spot[1] - 1.4,
		spot[1] + 1.4,
		1,
		1.1,
		spot[2] - 1.4,
		spot[2] + 1.4,
		color(i),
		"Deco"
	)
end
-- Camino de huellas hacia el trampolín de la azotea
for i = 1, 4 do
	pole("Huella", 1.6, -18 - i * 2.4, 1, 1.1, 30 + i * 1.2, AMARILLO, "Deco")
end

lamp(-34, -40)
lamp(34, -28)
lamp(-32, 30)
lamp(34, 40)
lamp(-70, -46)
lamp(70, 46)

trashCan(-45, -42, VERDE)
trashCan(30, -42, AZUL)
trashCan(10, 42, AMARILLO)
trashCan(66, 45, ROJO)

backpack(-12, 30, 1, ROJO)

for i, spot in ipairs({
	{ 8, -30 },
	{ -8, 16 },
	{ 30, 28 },
	{ -62, -26 },
	{ 66, -52 },
}) do
	ball("Pelota", 2.4, spot[1], 2.2, spot[2], color(i + 1))
end

-- Cajas apiladas para esconderse (se pueden saltar)
for i, spot in ipairs({ { 30, -34 }, { -6, -76 }, { 34, 76 }, { -54, 72 }, { 54, -72 } }) do
	box(
		"CajaGrande",
		spot[1] - 2,
		spot[1] + 2,
		1,
		5,
		spot[2] - 2,
		spot[2] + 2,
		look(215, 160, 90, Enum.Material.WoodPlanks)
	)
	box("CajaChica", spot[1] + 2, spot[1] + 4.5, 1, 3.5, spot[2] - 1.2, spot[2] + 1.3, color(i * 3))
end

-- 3.8 Fuera de las bardas (todo de adorno) -----------------------------------------------------

for _, area in ipairs({
	{ -150, -94, -130, 130 },
	{ 94, 150, -130, 130 },
	{ -94, 94, -130, -82 },
	{ -94, 94, 82, 130 },
}) do
	box("PastoFuera", area[1], area[2], 0, 0.3, area[3], area[4], PASTO, "Deco")
end
box("Calle", 97, 117, 0, 0.4, -130, 130, look(75, 80, 95, Enum.Material.Asphalt), "Deco")
for i = -2, 2 do
	box("CalleRaya", 106.6, 107.4, 0, 0.45, i * 46 - 8, i * 46 + 8, AMARILLO, "Deco")
end

-- Autobús escolar (estacionado frente a la reja; su puerta mira al patio)
local BUS = look(222, 170, 48)
shadow(103, -6, 14)
deco("Bus", 98, 108, 3, 14, -18, 14, BUS)
deco("BusTrompa", 99, 107, 3, 8, 14, 21, BUS)
tube("BusTecho", "Z", 4, 32, v(103, 13.2, -2), BUS, "Deco")
for _, x in ipairs({ 97.9, 108.1 }) do
	for _, y in ipairs({ 4, 6.6, 12.6 }) do
		deco("BusFranja", x - 0.15, x + 0.15, y, y + 0.45, -18.1, 14.1, NEGRO)
	end
	for i = 0, 4 do
		local z = -16.5 + i * 5.4
		deco("BusVentana", x - 0.1, x + 0.1, 8.2, 11.9, z, z + 4.2, VIDRIO)
		deco("BusVentanaMarco", x - 0.06, x + 0.06, 7.8, 12.3, z - 0.3, z + 4.5, NEGRO)

		deco("BusVentanaRiel", x - 0.14, x + 0.14, 9.9, 10.1, z, z + 4.2, GRIS)
	end
end
-- Puerta
deco("BusPuerta", 97.6, 97.9, 3.2, 12, 10, 13.6, NEGRO)
for _, z in ipairs({ 10.25, 11.9 }) do
	deco("BusPuertaVidrio", 97.5, 97.6, 5, 11.6, z, z + 1.45, VIDRIO)
end
deco("BusEstribo", 97, 98, 2.6, 3.1, 10, 13.6, GRIS)
-- Parabrisas, parrilla, faros, calaveras y defensas
deco("BusParabrisas", 99, 102.8, 8.6, 12.4, 14, 14.2, VIDRIO)
deco("BusParabrisas", 103.2, 107, 8.6, 12.4, 14, 14.2, VIDRIO)
deco("Limpiador", 100, 102, 9, 9.15, 14.2, 14.3, NEGRO)
deco("Limpiador", 104, 106, 9, 9.15, 14.2, 14.3, NEGRO)
for i = 0, 3 do
	deco("Parrilla", 101, 105, 4.2 + i * 0.8, 4.6 + i * 0.8, 21, 21.2, NEGRO)
end
for _, x in ipairs({ 99.9, 106.1 }) do
	tube("FaroAro", "Z", 1.7, 0.3, v(x, 5, 21.1), METAL, "Deco")
	tube("Faro", "Z", 1.2, 0.3, v(x, 5, 21.3), LUZ, "Deco")
	tube("Calavera", "Z", 1.2, 0.3, v(x, 5, -18.1), ROJO, "Deco")
	ball("LuzTecho", 0.9, x, 13.8, 14, NARANJA)
	ball("LuzTecho", 0.9, x, 13.8, -18, ROJO)
end
deco("Defensa", 98.6, 107.4, 3, 3.9, 21, 21.8, GRIS)
deco("Defensa", 97.8, 108.2, 3, 3.9, -18.8, -18, GRIS)
for _, side in ipairs({ -1, 1 }) do
	beam("Espejo", v(103 + side * 4, 9, 20), v(103 + side * 6, 10, 20), 0.25, NEGRO)
	deco("Espejo", 103 + side * 6 - 0.3, 103 + side * 6 + 0.3, 9.4, 11.2, 19.8, 20.2, NEGRO)
end
-- Llantas con rin
for _, z in ipairs({ -12, 17 }) do
	for _, side in ipairs({ -1, 1 }) do
		local x = 103 + side * 4.6
		tube("BusRueda", "X", 5, 2, v(x, 2.8, z), NEGRO, "Deco")
		tube("Rin", "X", 2.8, 0.3, v(x + side * 1.05, 2.8, z), METAL, "Deco")
		tube("RinCentro", "X", 1, 0.3, v(x + side * 1.25, 2.8, z), GRIS, "Deco")
		for n = 0, 2 do
			local a = n * math.pi * 0.66
			ball("Birlo", 0.35, x + side * 1.25, 2.8 + math.sin(a) * 1, z + math.cos(a) * 1, NEGRO)
		end
		deco("Salpicadera", x - 1.1, x + 1.1, 5.2, 5.8, z - 2.9, z + 2.9, NEGRO)
	end
end
deco("SenalAlto", 97.2, 97.5, 8, 10.6, -17.6, -15, ROJO)
local stop = deco("SenalTexto", 97.1, 97.2, 8.6, 10, -17.4, -15.2, ROJO)
stop.text, stop.face, stop.ink = "ALTO", "Left", Color3.fromRGB(245, 245, 240)
local busSign = deco("BusLetrero", 97.6, 97.8, 4.7, 6.4, -9, 8, PAPEL)
busSign.text, busSign.face = "TRANSPORTE ESCOLAR", "Left"

-- Casitas de colores con techo de dos aguas, puerta, ventanas, chimenea y jardineras.
-- "front" dice hacia dónde mira la fachada: "S" (sur), "N" (norte) o "E" (este).
local function house(x: number, z: number, front: string, appearance, roof)
	deco("Casa", x - 8, x + 8, 0, 17, z - 7, z + 7, appearance)
	deco("CasaZoclo", x - 8.3, x + 8.3, 0, 1.6, z - 7.3, z + 7.3, PIEDRA)
	deco("CasaCornisa", x - 8.4, x + 8.4, 16.4, 17.1, z - 7.4, z + 7.4, PAPEL)
	for _, side in ipairs({ -1, 1 }) do
		local slope = deco("CasaTecho", x - 9, x + 9, 17, 24, z, z + side * 8, roof)
		slope.shape = "Wedge"
		if side > 0 then
			slope.rotation = v(0, 180, 0)
		end
		for i = 0, 5, 3 do -- hileras de tejas
			local y = 17 + i * 1.17
			local depth = 8 - i * 1.34
			deco(
				"Tejas",
				x - 9.2,
				x + 9.2,
				y,
				y + 0.35,
				z + side * (depth - 0.3),
				z + side * (depth + 0.25),
				roof
			)
		end
	end
	tube("Cumbrera", "X", 0.9, 18.6, v(x, 24, z), PAPEL, "Deco")
	deco("Chimenea", x + 4, x + 6.4, 19, 26, z - 3.4, z - 1, LADRILLO)
	deco("ChimeneaTapa", x + 3.6, x + 6.8, 26, 26.6, z - 3.8, z - 0.6, LADRILLO_OSCURO)

	-- Caja sobre la fachada: u = a lo largo, t = cuánto sobresale.
	local function face(
		name: string,
		u1: number,
		u2: number,
		y1: number,
		y2: number,
		t: number,
		paint
	)
		if front == "S" then
			return deco(name, x + u1, x + u2, y1, y2, z + 7, z + 7 + t, paint)
		elseif front == "N" then
			return deco(name, x + u1, x + u2, y1, y2, z - 7 - t, z - 7, paint)
		end
		return deco(name, x + 8, x + 8 + t, y1, y2, z + u1, z + u2, paint)
	end
	face("PuertaMarco", -2.2, 2.2, 0, 9.4, 0.2, PAPEL)
	face("CasaPuerta", -1.8, 1.8, 0, 9, 0.35, MADERA)
	face("PuertaTablero", -1.2, 1.2, 1.4, 4, 0.45, MADERA_CLARA)
	face("PuertaTablero", -1.2, 1.2, 5, 8, 0.45, MADERA_CLARA)
	face("Manija", 0.9, 1.3, 4.3, 4.7, 0.8, DORADO)
	face("Escalon", -2.6, 2.6, 0, 0.6, 1.6, PIEDRA)
	face("Alero", -2.8, 2.8, 10, 10.6, 1.6, roof)
	for _, u in ipairs({ -5.2, 5.2 }) do
		for _, y in ipairs({ 4 }) do
			face("VentanaMarco", u - 2, u + 2, y - 0.4, y + 4, 0.2, PAPEL)
			face("CasaVentana", u - 1.6, u + 1.6, y, y + 3.6, 0.3, VIDRIO)
			face("Cruceta", u - 0.12, u + 0.12, y, y + 3.6, 0.4, PAPEL)

			face("Repisa", u - 2.3, u + 2.3, y - 0.7, y - 0.3, 0.7, PAPEL)
		end
		face("Jardinera", u - 1.8, u + 1.8, 2.9, 3.5, 0.9, TEJA)
		face("JardineraFlores", u - 1.6, u + 1.6, 3.5, 3.9, 0.8, HOJA)
	end
end
house(-70, -102, "S", DURAZNO, TEJA)
house(-24, -106, "S", MENTA, MORADO)
house(46, -102, "S", LILA, AZUL)
house(-60, 104, "N", AZUL, TEJA_CLARA)
house(0, 108, "N", ROSA, TURQUESA)
house(58, 104, "N", AMARILLO, TEJA)
house(-112, -40, "E", TURQUESA, TEJA)
house(-112, 40, "E", DURAZNO, AZUL)

for i, spot in ipairs({
	{ -48, -92 },
	{ 4, -94 },
	{ 70, -90 },
	{ -30, 94 },
	{ 30, 92 },
	{ -106, 0 },
	{ -104, 70 },
	{ 130, -50 },
	{ 130, 44 },
}) do
	local x, z = spot[1], spot[2]
	local crown = SETO
	if i % 2 == 0 then
		crown = HOJA
	end
	disc("ArbolTronco", 3, x, 0, 18, z, TRONCO)
	beam("Rama", v(x, 12, z), v(x + 5, 19, z + 1), 1.2, TRONCO)
	beam("Rama", v(x, 11, z), v(x - 5, 18, z - 1), 1.2, TRONCO)
	ball("ArbolCopa", 12, x, 22, z, crown)
	ball("ArbolCopa", 8, x + 5, 19, z + 2, HOJA_CLARA)
end
-- Nubes altas y chicas, para que no tapen la cámara
for _, spot in ipairs({ { -110, -150 }, { 40, -170 }, { 150, 40 }, { -60, 160 }, { -170, 30 } }) do
	ball("Nube", 10, spot[1], 150, spot[2], PAPEL)
	ball("Nube", 8, spot[1] + 6, 149, spot[2] + 2, PAPEL)
	ball("Nube", 7, spot[1] - 6, 149, spot[2] - 1, PAPEL)
	ball("Nube", 6, spot[1] + 2, 152, spot[2] - 3, PAPEL)
end

-- 3.9a Piso: baldosas con juntas, tierra y pasto ------------------------------------------------

for ix = 0, 11 do
	for iz = 0, 12 do
		local shade = (ix * 7 + iz * 11) % 9
		if shade < 1 then
			local x, z = -72 + ix * 12, -80 + iz * 12
			local paint = SUELO_CLARO
			if shade == 0 then
				paint = SUELO_OSCURO
			end
			deco("Baldosa", x, x + 12, 1, 1.01, z, math.min(z + 12, 80), paint)
		end
	end
end
for i = 0, 12 do
	local x = -72 + i * 12
	deco("Junta", x - 0.08, x + 0.08, 1, 1.02, -80, 80, JUNTA)
end
for i = 1, 13 do
	local z = -80 + i * 12
	deco("Junta", -72, 72, 1, 1.025, z - 0.08, z + 0.08, JUNTA)
end

-- Manchón de tierra con pasto, flores y piedras (todo plano o adorno: no estorba).
local function patch(x: number, z: number, width: number, depth: number, index: number)
	deco("Tierra", x - width / 2, x + width / 2, 1, 1.1, z - depth / 2, z + depth / 2, TIERRA)
	deco(
		"Pasto",
		x - width / 2 + 0.6,
		x + width / 2 - 0.6,
		1,
		1.14,
		z - depth / 2 + 0.6,
		z + depth / 2 - 0.6,
		PASTO
	)
	tuft(x - width * 0.35, z - depth * 0.2)
	flower(x - width * 0.15, z - depth * 0.1, color(index))
	flower(x + width * 0.22, z + depth * 0.15, color(index + 3))
	stone(x + width * 0.45, z + depth * 0.3, 0.9)
end
for i, spot in ipairs({
	{ -55, -74.5 },
	{ -28, -77.5 },
	{ 8, -74.5 },
	{ 38, -77.5 },
	{ 60, -78 },
	{ -52, 77.5 },
	{ -26, 74.5 },
	{ 2, 77.5 },
	{ 20, 74.5 },
	{ 46, 77.5 },
}) do
	patch(spot[1], spot[2], 8, 3.6, i)
end
for i, spot in ipairs({
	{ -66, -48 },
	{ -66, 44 },
	{ 62, -46 },
	{ 60, 45 },
	{ -28, -40 },
	{ 40, -42 },
	{ -66, 68 },
	{ 64, 68 },
	{ -62, -68 },
	{ 62, -69 },
}) do
	patch(spot[1], spot[2], 7, 4.5, i + 2)
end

-- Flechas pintadas en las zonas: apuntan hacia el otro lado
for _, side in ipairs({ -1, 1 }) do
	local paint = look(232, 186, 128)
	if side < 0 then
		paint = look(150, 184, 214)
	end
	for i = -2, 2 do
		local x, z = side * 82, i * 28
		beam("Flecha", v(x + side * 3, 1.14, z - 4), v(x - side * 3, 1.14, z), 0.9, paint)
		beam("Flecha", v(x + side * 3, 1.14, z + 4), v(x - side * 3, 1.14, z), 0.9, paint)
	end
end

-- 3.9b Bardas: pilastras, zoclo y ladrillos sueltos --------------------------------------------

local function pilaster(x1: number, x2: number, z1: number, z2: number)
	deco("Pilastra", x1, x2, 1, 17, z1, z2, LADRILLO_OSCURO)

	deco("PilastraCapitel", x1 - 0.3, x2 + 0.3, 16.2, 18.2, z1 - 0.3, z2 + 0.3, CREMA)
end
for i = 0, 5 do
	local x = -85 + i * 34
	pilaster(x - 1, x + 1, -80.4, -79.6)
	pilaster(x - 1, x + 1, 79.6, 80.4)
end
for _, z in ipairs({ -77, -55, -33, -11, 11, 33, 55, 77 }) do
	pilaster(-92.4, -91.6, z - 1, z + 1)
	if math.abs(z) > 26 then
		pilaster(91.6, 92.4, z - 1, z + 1)
	end
end
deco("BardaZoclo", -92, 92, 1, 2.2, -80, -79.7, PIEDRA)
deco("BardaZoclo", -92, 92, 1, 2.2, 79.7, 80, PIEDRA)
deco("BardaZoclo", -92, -91.7, 1, 2.2, -80, 80, PIEDRA)
for i = 1, 12 do
	local along = -86 + (i * 37) % 172
	local y = 3 + (i * 5) % 12
	local paint = LADRILLO_OSCURO
	if i % 2 == 1 then
		paint = TEJA_CLARA
	end
	if i % 4 == 0 then
		deco("Ladrillo", along, along + 2.4, y, y + 0.9, -80, -79.85, paint)
	elseif i % 4 == 1 then
		deco("Ladrillo", along, along + 2.4, y, y + 0.9, 79.85, 80, paint)
	else
		deco("Ladrillo", -92, -91.85, y, y + 0.9, along * 0.85, along * 0.85 + 2.4, paint)
	end
end
-- Rayos del sol y nubes del mural
for i = 0, 7 do
	local a = i * math.pi / 4
	beam(
		"MuralRayo",
		v(-91.85, 11 + math.sin(a) * 5.2, -48 + math.cos(a) * 5.2),
		v(-91.85, 11 + math.sin(a) * 7, -48 + math.cos(a) * 7),
		0.6,
		AMARILLO
	)
end
for _, z in ipairs({ -30, 26, 62 }) do
	for _, o in ipairs({ { 0, 0, 3.4 }, { 2.4, -0.5, 2.6 }, { -2.4, -0.5, 2.4 } }) do
		tube("MuralNube", "X", o[3], 0.3, v(-91.85, 14 + o[2], z + o[1]), PAPEL, "Deco")
	end
end

-- 3.9c Edificios: tejas, columnas, bajantes y remates ------------------------------------------

for _, eave in ipairs({ { -46, 1 }, { -72, -1 }, { 46, -1 }, { 72, 1 } }) do
	local z, out = eave[1], eave[2]
	for i = 0, 15 do
		local paint = TEJA
		if i % 2 == 1 then
			paint = TEJA_CLARA
		end
		local tile =
			add("Teja", v(5.8, 0.35, 1.8), v(-48 + i * 6 + 3, 14.5, z + out * 0.9), paint, "Deco")
		tile.rotation = v(out * 28, 0, 0)
	end
end
local function column(x: number, z: number, paint)
	disc("ColumnaBase", 2.2, x, 1, 2.4, z, PIEDRA)
	disc("Columna", 1.3, x, 2.4, 12.8, z, paint)
	disc("ColumnaCapitel", 2.2, x, 12.8, 13.8, z, PAPEL)
end
for _, x in ipairs({ -48, -16, 16, 48 }) do
	column(x, -45.9, BLANCO)
end
for _, x in ipairs({ 14, 48 }) do
	column(x, 45.9, BLANCO)
end
for _, x in ipairs({ -47, -30, -15, 0 }) do
	disc("ColumnaBase", 3, x, 1, 2.2, 47, PIEDRA)
	disc("ColumnaCapitel", 3, x, 14, 15, 47, PAPEL)
end
for _, spot in ipairs({ { -48.9, -72.6 }, { 48.9, -72.6 }, { -48.9, 72.6 }, { 48.9, 72.6 } }) do
	disc("Bajante", 0.7, spot[1], 1.6, 14.6, spot[2], GRIS)
	for _, y in ipairs({ 3, 8, 13 }) do
		disc("BajanteAbrazadera", 1, spot[1], y, y + 0.3, spot[2], NEGRO)
	end
	deco("BajanteSalida", spot[1] - 0.4, spot[1] + 0.4, 1, 1.7, spot[2] - 0.6, spot[2] + 0.6, GRIS)
end
-- Torre del reloj: marcas, tejas y campanas
for i = 0, 11 do
	local a = i * math.pi / 6
	ball("RelojMarca", 0.35, math.cos(a) * 2.1, 19.8 + math.sin(a) * 2.1, -68.8, NEGRO)
end
for i = -3, 3 do
	local paint = TEJA
	if i % 2 ~= 0 then
		paint = TEJA_CLARA
	end
	deco("TorreTeja", i * 2.2 - 1, i * 2.2 + 1, 24.2, 24.6, -71.2, -68.8, paint)
end
for _, x in ipairs({ -6.8, 6.8 }) do
	disc("TorreColumna", 0.9, x, 16, 23, -69.1, PAPEL)
	ball("Campana", 1.6, x * 0.7, 21.6, -69.2, DORADO)
end
-- Losas de la azotea y del balcón, rejillas y tinaco
for i = 0, 5 do
	local x = -48 + i * 16
	deco("JuntaAzotea", x - 0.07, x + 0.07, 16, 16.02, 46, 72, JUNTA)
	deco("JuntaAzotea", x - 0.07, x + 0.07, 16, 16.02, -72, -46, JUNTA)
end
for _, x in ipairs({ -41, 11 }) do
	for i = 0, 4 do
		deco("Rejilla", x - 2.6, x + 2.6, 16.5 + i * 0.35, 16.65 + i * 0.35, 65.9, 66, NEGRO)
	end
	disc("Ventilador", 3, x, 18.5, 18.65, 68, NEGRO)
	beam("Aspa", v(x - 1.3, 18.7, 68), v(x + 1.3, 18.7, 68), 0.3, GRIS_CLARO)
	beam("Aspa", v(x, 18.7, 66.7), v(x, 18.7, 69.3), 0.3, GRIS_CLARO)
end
for _, y in ipairs({ 18, 20, 22 }) do
	disc("TinacoAro", 8.3, 38, y, y + 0.35, 65, GRIS)
end
disc("Tubo", 0.6, 42.6, 16, 21, 65, METAL)
for i, x in ipairs({ -30, -6, 18 }) do
	for n = 0, 7 do
		local a = n * math.pi / 4
		beam(
			"Varilla",
			v(x, 24.8, 62),
			v(x + math.cos(a) * 4.6, 24.1, 62 + math.sin(a) * 4.6),
			0.25,
			PAPEL
		)
		if n % 4 == 0 then
			ball(
				"Fleco",
				0.6,
				x + math.cos(a) * 4.5,
				23.8,
				62 + math.sin(a) * 4.5,
				color(i * 2 + 1)
			)
		end
	end
	for _, side in ipairs({ -3.4, 3.4 }) do
		disc("Banquito", 1.8, x + side, 17.5, 17.9, 62, color(i * 2))
		disc("BanquitoPata", 0.35, x + side, 16, 17.5, 62, GRIS)
	end
	disc("Vaso", 0.6, x - 1, 19, 19.9, 62.6, color(i))
	disc("Plato", 1.3, x + 0.9, 19, 19.12, 61.4, PAPEL)
end

-- 3.9d Comedor y cooperativa: menú, máquina expendedora, cosas del mostrador -------------------

local menu = deco("Menu", -6.5, 3.5, 11.2, 13.8, 70.7, 71, PIZARRON)
menu.text, menu.face, menu.ink =
	"MENÚ: TACOS · FRUTA · AGUA", "Front", Color3.fromRGB(240, 236, 220)
deco("MenuMarco", -7, 4, 13.8, 14.2, 70.6, 71, MADERA_CLARA)
deco("MenuMarco", -7, 4, 10.8, 11.2, 70.6, 71, MADERA_CLARA)
-- Máquina expendedora junto a la pared de la cooperativa
box("Expendedora", 10, 14, 1, 10, 48.5, 51.5, ROJO)
deco("ExpendedoraVidrio", 9.8, 10, 3.6, 9, 48.8, 50.6, VIDRIO)
for i = 0, 3 do
	local y = 4 + i * 1.25
	deco("ExpendedoraRepisa", 9.85, 10, y - 0.15, y, 48.8, 50.6, METAL)
	for n = 0, 2 do
		disc("Lata", 0.42, 9.8, y, y + 0.8, 49.15 + n * 0.55, color(i + n + 1))
	end
end
deco("ExpendedoraRanura", 9.85, 10, 5.4, 6.4, 50.95, 51.2, NEGRO)
deco("ExpendedoraSalida", 9.85, 10, 1.6, 2.8, 48.9, 51.1, NEGRO)
deco("ExpendedoraLuz", 9.85, 10, 9.2, 9.8, 48.8, 51.2, LUZ)
for i = 0, 5 do
	deco("Charola", 9.4, 11, 4 + i * 0.2, 4.15 + i * 0.2, 69, 69.9, color(i + 1))
end
for _, z in ipairs({ 62, 65, 68 }) do
	disc("OllaTapa", 2.4, 11, 5.4, 5.6, z, METAL)
	ball("OllaPerilla", 0.5, 11, 5.85, z, NEGRO)
	deco("OllaAsa", 9.6, 12.4, 4.9, 5.1, z - 0.2, z + 0.2, NEGRO)
end
-- Mostrador de la cooperativa
for i = 0, 6 do
	local paint = ROJO
	if i % 2 == 0 then
		paint = PAPEL
	end
	deco("MostradorPanel", 30.5 + i * 2, 31.9 + i * 2, 1.4, 3.6, 54.85, 55, paint)
end
deco("CajaRegistradora", 41, 43.4, 4.4, 5.6, 55.2, 56.8, GRIS)
deco("CajaPantalla", 41.3, 43.1, 5.6, 6.5, 55.8, 56.1, NEGRO)
deco("CajaTeclas", 41.3, 43.1, 5.6, 5.7, 55.3, 55.8, PAPEL)
for i = 0, 2 do
	local x = 31 + i * 1.8
	disc("Frasco", 1.3, x, 4.4, 6, 55.4, VIDRIO)
	disc("FrascoTapa", 1.45, x, 6, 6.3, 55.4, ROJO)
	ball("Paleta", 0.6, x, 5, 55.4, color(i + 4))
end
for i = 1, 8 do
	deco("Bolsita", 29.6 + i * 1.8, 30.8 + i * 1.8, 2.8, 4.4, 70.2, 70.9, color(i + 1))
	disc("Jugo", 0.8, 29.9 + i * 1.8, 6.4, 7.9, 69.6, color(i + 4))
end
local prices = deco("Precios", 37, 44, 11.6, 13.8, 70.8, 71, PAPEL)
prices.text, prices.face = "PALETA $5  ·  JUGO $8", "Front"

-- 3.9e Zona de juegos: castillo, puente, túneles y arenero -------------------------------------

for index, z in ipairs({ -16, 12 }) do
	for i = 0, 4 do
		local paint = MADERA
		if i % 2 == 1 then
			paint = MADERA_CLARA
		end
		deco("Tablon", -59 + i * 2 + 0.1, -59 + i * 2 + 1.9, 11, 11.04, z - 4.9, z + 4.9, paint)
	end
	local skirt = ROSA
	if index == 1 then
		skirt = MORADO
	end
	for _, x in ipairs({ -59.05, -48.95 }) do
		deco("Faldon", x - 0.15, x + 0.15, 9.6, 11, z - 5, z + 5, skirt)
		for i = 0, 4 do
			ball("Tornillo", 0.45, x, 10.4, z - 4 + i * 2, DORADO)
		end
	end
	for _, x in ipairs({ -58.4, -49.6 }) do
		beam("Riostra", v(x, 2, z - 4.4), v(x, 9.4, z + 4.4), 0.45, NARANJA)
		for _, dz in ipairs({ -4.4, 4.4 }) do
			disc("PataBase", 1.9, x, 1, 1.6, z + dz, PIEDRA)
			disc("PaloAnillo", 1.2, x, 21.8, 22.3, z + dz, DORADO)
			ball("PaloBola", 1, x, 16, z + dz, AMARILLO)
		end
	end
	shadow(-54, z, 13)
	for i = 0, 7 do
		local a = i * math.pi / 4
		local paint = PAPEL
		if i % 2 == 0 then
			paint = AMARILLO
		end
		ball("Fleco", 1.3, -54 + math.cos(a) * 6.7, 22.9, z + math.sin(a) * 6.7, paint)
	end
end
-- Escalera de cuerda (de adorno) al costado del primer torreón
for _, z in ipairs({ -18, -14 }) do
	beam("Cuerda", v(-61, 1, z), v(-59.2, 11, z), 0.3, MADERA_CLARA)
end
for i = 1, 8 do
	local x = -61 + i * 0.2
	beam("Peldano", v(x, 1 + i * 1.1, -18), v(x, 1 + i * 1.1, -14), 0.35, MADERA)
end
for i = 0, 11 do
	local paint = MADERA
	if i % 2 == 1 then
		paint = TRONCO
	end
	deco("PuenteTabla", -57, -51, 11, 11.06, -10.8 + i * 1.5, -9.7 + i * 1.5, paint)
end
for _, x in ipairs({ -56.7, -51.3 }) do
	for i = 0, 2 do
		local z = -11 + i * 6
		beam("Soga", v(x, 14, z), v(x, 13.2, z + 3), 0.3, MADERA_CLARA)
		beam("Soga", v(x, 13.2, z + 3), v(x, 14, z + 6), 0.3, MADERA_CLARA)
		disc("PuentePoste", 0.5, x, 11, 14.4, z, TRONCO)
		ball("PuentePomo", 0.8, x, 14.6, z, DORADO)
	end
end
for _, x in ipairs({ -57.3, -50.7 }) do
	beam("Soporte", v(x, 1, 25), v(x, 5.2, 25), 0.6, AZUL)
end
deco("ResbaladillaFinal", -57, -51, 1, 1.2, 33, 35.5, ROJO)
for _, z in ipairs({ -31, -25 }) do
	for i = 0, 3 do
		disc("Lunar", 1, -45 + i * 3.4, 10, 10.06, z, color(i + 2))
	end
end
-- Pala, moldes y torres de arena
beam("PalaMango", v(-43.5, 1.5, 29), v(-41.5, 3, 29.6), 0.3, AZUL)
deco("Pala", -44.6, -43.4, 1.3, 1.6, 28.4, 29.4, AZUL)
for _, o in ipairs({ { -41.2, 33 }, { -38.8, 33 }, { -40, 34.3 } }) do
	disc("TorreArena", 1, o[1], 1.3, 3, o[2], ARENA)
	ball("TorreArenaPunta", 0.8, o[1], 3.2, o[2], ARENA)
end
for i = 0, 2 do
	disc("Molde", 1.2, -47 + i * 1.6, 1.3, 2, 34.5, color(i * 3 + 1))
end
for i = 0, 5 do
	ball("TornilloArenero", 0.45, -49.4, 1.85, 23.5 + i * 2.6, DORADO)
	ball("TornilloArenero", 0.45, -34.6, 1.85, 23.5 + i * 2.6, DORADO)
end

-- 3.9f Jardín: borde y agua de la fuente, plantas ------------------------------------------------

for i = 0, 11 do
	local a = i * math.pi / 6
	local paint, tile = GRIS_CLARO, AZUL
	if i % 2 == 0 then
		paint, tile = PIEDRA, TURQUESA
	end
	local rim = add(
		"FuenteSillar",
		v(4.5, 0.6, 1.5),
		v(50 + math.cos(a) * 8.3, 2.8, math.sin(a) * 8.3),
		paint,
		"Deco"
	)
	rim.rotation = v(0, 90 - math.deg(a), 0)
	ball("Azulejo", 0.9, 50 + math.cos(a) * 8.7, 1.9, math.sin(a) * 8.7, tile)
end
for i = 0, 7 do
	local a = i * math.pi / 4
	local cx, cz = math.cos(a), math.sin(a)
	ball("Surtidor", 0.7, 50 + cx * 4.4, 9, cz * 4.4, DORADO)

	beam(
		"ChorroArco",
		v(50 + cx * 5.6, 9.4, cz * 5.6),
		v(50 + cx * 6.5, 7.4, cz * 6.5),
		0.3,
		ESPUMA
	)
	beam("ChorroArco", v(50 + cx * 6.5, 7.4, cz * 6.5), v(50 + cx * 7, 2.9, cz * 7), 0.3, AGUA)
	disc("Salpicadura", 1.3, 50 + cx * 7, 2.8, 2.86, cz * 7, ESPUMA)
end
for _, o in ipairs({ { 3, 4 }, { -5, 2.5 }, { 4.5, -4 }, { -3, -5 } }) do
	disc("Lirio", 1.6, 50 + o[1], 2.8, 2.88, o[2], HOJA)
	ball("LirioFlor", 0.6, 50 + o[1], 3, o[2], ROSA)
end
for _, o in ipairs({ { 2.6, 0.4 }, { -1.5, -3 }, { -2, 3.6 }, { 6, 1 } }) do
	disc("Moneda", 0.5, 50 + o[1], 2.8, 2.84, o[2], DORADO)
end
for _, z in ipairs({ -26, 26 }) do
	for i = 0, 3 do
		local a, b = HOJA, SETO
		if i % 2 == 1 then
			a, b = SETO, HOJA
		end
		ball("SetoBola", 3.2, 38.2 + i * 2, 3.5, z, a)
		ball("SetoBola", 3.2, 56.2 + i * 2, 3.5, z, b)
	end
end
for _, z in ipairs({ -12.5, 12.5 }) do
	for i = 0, 5 do
		local paint = HOJA
		if i % 2 == 1 then
			paint = SETO
		end
		ball("SetoBola", 2.2, 68, 3.7, z - 4.5 + i * 1.8, paint)
	end
end
for i = 0, 7 do
	local z = -30 + i * 8
	if math.abs(z) > 9 then
		disc("Laja", 2, 48.6 + (i % 2) * 2.8, 1, 1.15, z, PIEDRA)
	end
	disc("Laja", 2, 37 + i * 2.1, 1, 1.16, (i % 2) * 2 - 1, PIEDRA)
end
for i = 1, 26 do
	local x = 37 + (i * 11) % 32
	local z = (5 + (i * 7) % 19) * (2 * (i % 2) - 1)
	flower(x, z, color(i))
end

-- 3.9g Cosas tiradas por el patio ----------------------------------------------------------------

backpack(24, -44, 1, VERDE)
backpack(-44, 42, 1, MORADO)
for _, spot in ipairs({ { 30, -34 }, { -6, -76 }, { 34, 76 }, { -54, 72 }, { 54, -72 } }) do
	local x, z = spot[1], spot[2]
	for _, y in ipairs({ 1.2, 4.4 }) do
		deco("CajaTabla", x - 2.1, x + 2.1, y, y + 0.5, z - 2.1, z + 2.1, MADERA)
	end
	for _, dz in ipairs({ -2.08, 2.08 }) do
		beam("CajaCruz", v(x - 1.7, 1.7, z + dz), v(x + 1.7, 4.4, z + dz), 0.35, MADERA)
	end
	deco("CajaLibro", x - 1.2, x + 0.6, 5, 5.3, z - 0.9, z + 0.5, AZUL)
	deco("CajaLibro", x - 1, x + 0.5, 5.3, 5.55, z - 0.7, z + 0.4, ROJO)
end
for i, spot in ipairs({ { 8, -30 }, { -8, 16 }, { 30, 28 }, { -62, -26 }, { 66, -52 } }) do
	tube("PelotaFranja", "X", 2.46, 0.35, v(spot[1], 2.2, spot[2]), PAPEL, "Deco")
	tube("PelotaFranja", "Z", 2.45, 0.35, v(spot[1], 2.2, spot[2]), color(i + 4), "Deco")
end
-- Números de la rayuela
for i, spot in ipairs({
	{ 0, 27 },
	{ 0, 30 },
	{ -1.6, 33 },
	{ 1.6, 33 },
	{ 0, 36 },
	{ -1.6, 39 },
	{ 1.6, 39 },
	{ 0, 42 },
}) do
	local number = deco(
		"RayuelaNumero",
		spot[1] - 0.9,
		spot[1] + 0.9,
		1.1,
		1.14,
		spot[2] - 0.9,
		spot[2] + 0.9,
		PAPEL
	)
	number.text, number.face = tostring(i), "Top"
end

-- 3.9 Spawns (16): 8 en las zonas y 8 en la franja ---------------------------------------------

local spawnSpots = {
	{ -82, -60 },
	{ -82, -20 },
	{ -82, 20 },
	{ -82, 60 },
	{ 82, -60 },
	{ 82, -20 },
	{ 82, 20 },
	{ 82, 60 },
	{ -66, -34 },
	{ -64, 40 },
	{ -24, -34 },
	{ 26, -28 },
	{ -12, 40 },
	{ 30, 16 },
	{ 64, -38 },
	{ 66, 34 },
}
for i, spot in ipairs(spawnSpots) do
	box("S" .. i, spot[1] - 2, spot[1] + 2, 1, 2, spot[2] - 2, spot[2] + 2, INVISIBLE, "Spawn")
end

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

for _, spawnPiece in ipairs(pieces) do
	if spawnPiece.kind == "Spawn" then
		local p = spawnPiece.position
		for _, piece in ipairs(pieces) do
			if piece.kind == "Solid" then
				local low, high = bounds(piece)
				-- El personaje ocupa unos 4x4 studs y 6 de alto sobre el suelo.
				local overlaps = low.X < p.X + 2
					and high.X > p.X - 2
					and low.Z < p.Z + 2
					and high.Z > p.Z - 2
				if overlaps and high.Y > 1.2 and low.Y < 8 then
					error("El spawn " .. spawnPiece.name .. " choca con " .. piece.name)
				end
			end
		end
	end
end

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

	if piece.kind ~= "Solid" then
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

local function newFolder(name: string): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	return folder
end

-- 1) Construir todo fuera del juego. Si algo falla aquí, el mapa actual queda intacto.
local spawns = newFolder("Spawns")
local zones = newFolder("Zonas")
local loose: { Instance } = { spawns, zones }

for _, piece in ipairs(pieces) do
	local part = build(piece)
	if piece.kind == "Spawn" then
		part.Parent = spawns
	elseif piece.kind == "Zone" then
		part.Parent = zones
	else
		table.insert(loose, part)
	end
end

-- 2) Buscar el Model Mapa, o crearlo.
local existing = Workspace:FindFirstChild("Mapa")
assert(existing == nil or existing:IsA("Model"), "Workspace.Mapa existe pero no es un Model.")

local mapa: Model
if existing then
	mapa = existing :: Model
else
	mapa = Instance.new("Model")
	mapa.Name = "Mapa"
end

-- 3) Guardar el mapa anterior si es el gris (sin versión). Nunca se pisa una copia que ya exista.
if mapa:GetAttribute("Version") == nil then
	if #mapa:GetChildren() > 0 then
		local backup = mapa:Clone()
		backup.Name = if ServerStorage:FindFirstChild("Mapa_gris")
			then "Mapa_gris_" .. os.time()
			else "Mapa_gris"
		-- La copia no debe quedar enlazada al paquete original.
		local link = backup:FindFirstChildOfClass("PackageLink")
		if link then
			link:Destroy()
		end
		backup.Parent = ServerStorage
	end
end

-- 4) Vaciar (menos PackageLink) y meter lo nuevo.
for _, child in ipairs(mapa:GetChildren()) do
	if not child:IsA("PackageLink") then
		child:Destroy()
	end
end
for _, instance in ipairs(loose) do
	instance.Parent = mapa
end
mapa:SetAttribute("Version", VERSION)
mapa.Parent = Workspace

-- 5) El lobby: solo se crea un SpawnLocation si no existe ninguno fuera del mapa.
local hasLobbySpawn = false
for _, instance in ipairs(Workspace:GetDescendants()) do
	if instance:IsA("SpawnLocation") and not instance:IsDescendantOf(mapa) then
		hasLobbySpawn = true
		break
	end
end
if not hasLobbySpawn then
	local lobby = Instance.new("SpawnLocation")
	lobby.Name = "LobbySpawn"
	lobby.Anchored = true
	lobby.Size = Vector3.new(12, 1, 12)
	lobby.Position = Vector3.new(0, 0.5, 0)
	lobby.TopSurface = Enum.SurfaceType.Smooth
	lobby.BottomSurface = Enum.SurfaceType.Smooth
	lobby.Parent = Workspace
end

-- 6) Luz de día alegre. Se reutilizan los efectos si ya existen (no se duplican).
Lighting.ClockTime = 14.5
Lighting.GeographicLatitude = 25
Lighting.Brightness = 1.6
Lighting.ExposureCompensation = -0.2
Lighting.Ambient = Color3.fromRGB(104, 102, 110)
Lighting.OutdoorAmbient = Color3.fromRGB(126, 126, 136)
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.4

local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
if not atmosphere then
	atmosphere = Instance.new("Atmosphere")
	atmosphere.Parent = Lighting
end
local air = atmosphere :: Atmosphere
air.Density = 0.22
air.Offset = 0.1
air.Color = Color3.fromRGB(196, 210, 228)
air.Decay = Color3.fromRGB(140, 165, 200)
air.Glare = 0
air.Haze = 0.4

local correction = Lighting:FindFirstChild("PatioColor")
if not correction then
	correction = Instance.new("ColorCorrectionEffect")
	correction.Name = "PatioColor"
	correction.Parent = Lighting
end
local tint = correction :: ColorCorrectionEffect
tint.Saturation = 0.02
tint.Contrast = 0.04
tint.Brightness = 0

local summary = "Patio construido (" .. VERSION .. "): " .. #pieces .. " piezas en Workspace.Mapa."
print(summary)
return summary
