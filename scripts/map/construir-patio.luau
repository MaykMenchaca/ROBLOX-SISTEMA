--!strict
--[[
	Construye el mapa "Patio de la escuela" v4 (patio-4), el doble de grande que el v2.
	Zonas, áreas y reglas de distribución: docs/mapas/patio.md.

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

local VERSION = "patio-4"
local CENTER_X = 300
local MAX_PIECES = 4000
local TRAMPOLINE_TAG = "Trampoline"
local BUFF_TAG = "BuffSpawn"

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
-- Regla de diseño: pocas áreas grandes, plazas abiertas entre ellas y los adornos pegados
-- a muros y esquinas. Medidas relativas al centro (X = 0 es el 300 del mundo).
--   Interior: X de -130 a 130 y Z de -115 a 115 (260 x 230). Norte = Z negativa.

-- Columna sencilla con base y capitel. Choca solo el fuste.
local function column(x: number, z: number, y1: number, y2: number, paint)
	pole("Columna", 2.4, x, y1, y2, z, paint)
	deco("ColumnaBase", x - 1.7, x + 1.7, y1, y1 + 0.8, z - 1.7, z + 1.7, GRIS_CLARO)
	deco("ColumnaCapitel", x - 1.9, x + 1.9, y2 - 0.9, y2, z - 1.9, z + 1.9, PAPEL)
end

-- Seto bajo con flores encima. Va de (x1,z1) a (x2,z2), alineado a un eje.
local function hedge(x1: number, x2: number, z1: number, z2: number, paint)
	box("Seto", x1, x2, 1, 4.6, z1, z2, SETO)
	deco("SetoTop", x1 - 0.2, x2 + 0.2, 4.6, 5.2, z1 - 0.2, z2 + 0.2, HOJA)
	local horizontal = math.abs(x2 - x1) > math.abs(z2 - z1)
	local long = math.max(math.abs(x2 - x1), math.abs(z2 - z1))
	for i = 0, math.floor(long / 5) - 1 do
		local t = 2.5 + i * 5
		local fx = (x1 + x2) / 2
		local fz = (z1 + z2) / 2
		if horizontal then
			fx = math.min(x1, x2) + t
		else
			fz = math.min(z1, z2) + t
		end
		ball("SetoFlor", 1.1, fx, 5.2, fz, paint)
	end
end

-- 3.1 Suelo, bardas, zonas seguras y piso pintado ------------------------------------------------

box("Suelo", -132, 132, 0, 1, -117, 117, SUELO)

for _, z in ipairs({ -116, 116 }) do
	box("Barda", -132, 132, 1, 17, z - 1, z + 1, LADRILLO)
	box("BardaRemate", -132.3, 132.3, 17, 17.8, z - 1.3, z + 1.3, CREMA, "Deco")
	box("Barrera", -132, 132, 17, 60, z - 1, z + 1, INVISIBLE)
end
box("Barda", -132, -130, 1, 17, -115, 115, LADRILLO)
box("BardaRemate", -132.3, -129.7, 17, 17.8, -115, 115, CREMA, "Deco")
box("Barrera", -132, -130, 17, 60, -115, 115, INVISIBLE)

-- Barda este con una reja en medio para ver la calle y el autobús
for _, range in ipairs({ { -115, -30 }, { 30, 115 } }) do
	box("Barda", 130, 132, 1, 17, range[1], range[2], LADRILLO)
	box("BardaRemate", 129.7, 132.3, 17, 17.8, range[1], range[2], CREMA, "Deco")
end
box("Barrera", 130, 132, 17, 60, -115, 115, INVISIBLE)
box("Barrera", 130.5, 131.5, 1, 17, -30, 30, INVISIBLE)
box("RejaBase", 130, 132, 1, 3, -30, 30, CREMA)
for i = 0, 9 do
	pole("RejaBarrote", 0.7, 131, 3, 15, -27 + i * 6, AZUL, "Deco")
end
box("RejaRiel", 130.6, 131.4, 14, 15, -30, 30, AZUL, "Deco")
for _, z in ipairs({ -30, 30 }) do
	pole("RejaColumna", 3, 131.6, 1, 19, z, AMARILLO, "Deco")
	ball("RejaBola", 3.5, 131.6, 20, z, ROJO)
end

-- Zonas seguras: 24 de fondo, despejadas. Los pisos se ven; las zonas son invisibles.
for _, zone in ipairs({ { "A", -1, AZUL }, { "B", 1, NARANJA } }) do
	local letter, side, paint = zone[1], zone[2], zone[3]
	box("PisoZona" .. letter, side * 106, side * 130, 1, 1.1, -115, 115, paint, "Deco")
	box("LineaZona" .. letter, side * 105, side * 106, 1, 1.15, -115, 115, BLANCO, "Deco")
	box("Zona" .. letter, side * 106, side * 130, 1, 13, -115, 115, INVISIBLE, "Zone")
end

-- Plazas de concreto claro con borde de junta (pintura plana, no estorban)
local function plaza(x1: number, x2: number, z1: number, z2: number)
	box("Plaza", x1, x2, 1, 1.05, z1, z2, SUELO_CLARO, "Deco")
	box("PlazaBorde", x1, x2, 1, 1.08, z1, z1 + 0.6, JUNTA, "Deco")
	box("PlazaBorde", x1, x2, 1, 1.08, z2 - 0.6, z2, JUNTA, "Deco")
	box("PlazaBorde", x1, x1 + 0.6, 1, 1.08, z1, z2, JUNTA, "Deco")
	box("PlazaBorde", x2 - 0.6, x2, 1, 1.08, z1, z2, JUNTA, "Deco")
end
plaza(-70, 70, -64, -32) -- frente a los salones
plaza(-58, 58, 32, 60) -- frente al comedor
plaza(-104, -66, 26, 54) -- bajo el castillo
-- Camino central de este a oeste (cruza la cancha y la fuente)
box("Camino", -104, 104, 1, 1.05, -7, 7, SUELO_OSCURO, "Deco")
for i = -8, 8 do
	box("CaminoRaya", i * 12 - 2, i * 12 + 2, 1, 1.08, -0.3, 0.3, JUNTA, "Deco")
end

-- Pasto en las cuatro esquinas, junto a las bardas (ahí van los árboles)
for _, sx in ipairs({ -1, 1 }) do
	for _, sz in ipairs({ -1, 1 }) do
		box("Pasto", sx * 74, sx * 104, 1, 1.08, sz * 77, sz * 113, PASTO, "Deco")
		box("PastoBorde", sx * 74, sx * 104, 1, 1.12, sz * 77, sz * 77 + sz * 0.5, CEMENTO, "Deco")
	end
end

-- Murales (pintura plana sobre las bardas)
tube("MuralSol", "X", 12, 0.2, v(-129.9, 11, -62), AMARILLO, "Deco")
tube("MuralSolCentro", "X", 8, 0.2, v(-129.8, 11, -62), NARANJA, "Deco")
for i, paint in ipairs({ ROJO, NARANJA, AMARILLO, VERDE, AZUL, MORADO }) do
	local half = 36 - i * 4.5
	box(
		"MuralArcoiris",
		-130,
		-129.8,
		14.6 - i * 1.5,
		16.1 - i * 1.5,
		5 - half,
		5 + half,
		paint,
		"Deco"
	)
end
for i, z in ipairs({ 60, 80, 98 }) do
	tube(
		"MuralColina",
		"X",
		14 + i * 2,
		0.15 + i * 0.05,
		v(-129.9, 1, z),
		if i % 2 == 0 then VERDE else SETO,
		"Deco"
	)
end
for i, z in ipairs({ -104, -84, -64, -44, 44, 64, 84, 104 }) do
	tube("MuralGlobo", "X", 7, 0.2, v(129.9, if i % 2 == 0 then 11 else 8, z), color(i), "Deco")
end
-- 3.2 Norte: salones de dos pisos ----------------------------------------------------------------
-- Tres salones (40 de ancho) entre Z -98 y -68. Arriba, un balcón con torre del reloj.

local FRONT_N, BACK_N = -68, -98

for i, c in ipairs({ -40, 0, 40 }) do
	local paint = ({ CREMA, MENTA, DURAZNO })[i]
	local trim = ({ ROJO, AZUL, MORADO })[i]
	local x1, x2 = c - 20, c + 20
	local floorLook = ({
		look(200, 150, 100, Enum.Material.WoodPlanks),
		look(160, 200, 240),
		look(240, 200, 120),
	})[i]
	box("SalonPiso", x1 + 0.5, x2 - 0.5, 1, 1.05, BACK_N + 0.5, FRONT_N - 0.5, floorLook, "Deco")

	-- Frente (al patio) y fondo (al callejón): ventana, puerta de 12 y ventana
	wall("X", FRONT_N, x1, x2, 1, 18, paint, {
		{ c - 17, c - 9, 5, 13 },
		{ c - 6, c + 6, 1, 14 },
		{ c + 9, c + 17, 5, 13 },
	}, trim, 1)
	wall("X", BACK_N, x1, x2, 1, 18, paint, {
		{ c - 17, c - 9, 5, 13 },
		{ c - 6, c + 6, 1, 14 },
		{ c + 9, c + 17, 5, 13 },
	}, trim, -1)
	sign("SALÓN " .. i, c, 15.9, FRONT_N + 0.8, 12, "Back", BLANCO)

	-- Pizarrón en la pared oeste, con marco, repisa, gises y texto
	local bx = c - 19.4
	deco("Pizarron", bx, bx + 0.15, 4, 10, -96.5, -87.5, PIZARRON)
	deco("PizarronMarco", bx, bx + 0.35, 10, 10.45, -97, -87, MADERA_CLARA)
	deco("PizarronMarco", bx, bx + 0.35, 3.55, 4, -97, -87, MADERA_CLARA)
	deco("PizarronMarco", bx, bx + 0.35, 4, 10, -97, -96.5, MADERA_CLARA)
	deco("PizarronMarco", bx, bx + 0.35, 4, 10, -87.5, -87, MADERA_CLARA)
	deco("PizarronRepisa", bx, bx + 0.9, 3.3, 3.55, -96.5, -87.5, MADERA)
	for n, z in ipairs({ -95, -93.9, -92.8 }) do
		deco("Gis", bx + 0.45, bx + 0.65, 3.55, 3.75, z, z + 0.7, ({ PAPEL, AMARILLO, ROSA })[n])
	end
	local lesson = deco("Leccion", bx + 0.16, bx + 0.22, 4.5, 9.5, -96, -88, PIZARRON)
	lesson.text = ({ "2 + 2 = 4", "A  E  I  O  U", "¡RECREO!" })[i]
	lesson.face = "Right"
	lesson.ink = Color3.fromRGB(235, 240, 230)

	-- Casilleros en la pared este (al fondo, lejos de las puertas)
	local ex = c + 19.5
	for n = 0, 3 do
		local z = -97.2 + n * 2.3
		box("Casillero", ex - 1.3, ex, 1, 9, z, z + 2.2, GRIS_CLARO)
		deco("CasilleroPuerta", ex - 1.45, ex - 1.3, 1.3, 8.7, z + 0.15, z + 2.05, color(i + n + 2))
		deco("Rejilla", ex - 1.52, ex - 1.45, 7.4, 7.9, z + 0.5, z + 1.7, NEGRO)
		deco("CasilleroManija", ex - 1.65, ex - 1.45, 4.6, 5.4, z + 1.65, z + 1.9, METAL)
	end

	-- Cuatro pupitres a los lados: el pasillo del centro queda libre
	desk(c - 15, -91, color(i + 1))
	desk(c - 15, -77, color(i + 3))
	desk(c + 9, -91, color(i + 5))
	desk(c + 9, -77, color(i + 7))
	box("LamparaSalon", c - 3, c + 3, 17.4, 17.8, -84, -82, LUZ, "Deco").light = 24
end

-- Paredes de los extremos y divisiones con puerta de 12: se corre de salón en salón
wall("Z", -60, BACK_N, FRONT_N, 1, 18, LILA, {})
wall("Z", 60, BACK_N, FRONT_N, 1, 18, LILA, {})
for _, x in ipairs({ -20, 20 }) do
	wall("Z", x, BACK_N, FRONT_N, 1, 18, BLANCO, { { -85, -73, 1, 14 } }, AMARILLO, 1)
end

-- Balcón (techo de los salones): su cara de arriba queda en Y = 19
box("BalconPiso", -62, 62, 18, 19, -99, -64, CEMENTO)
box("BalconFaja", -62, 62, 17.5, 19.05, -64.05, -63.8, ROJO, "Deco")
rail("X", -64.4, -62, 62, 19, {}, GRIS)
rail("Z", -61.7, -82, -64, 19, { { -76, -66 } }, GRIS)
rail("Z", 61.7, -82, -64, 19, { { -76, -66 } }, GRIS)
-- Segundo piso: fondo con ventanas grandes, extremos con ventana y techo sobre la mitad de atrás
wall("X", BACK_N, -60, 60, 19, 36, CREMA, {
	{ -54, -42, 22, 32 },
	{ -30, -18, 22, 32 },
	{ -6, 6, 22, 32 },
	{ 18, 30, 22, 32 },
	{ 42, 54, 22, 32 },
}, AZUL, -1)
wall("Z", -60, BACK_N, -82, 19, 36, LILA, { { -95, -85, 22, 32 } }, BLANCO, -1)
wall("Z", 60, BACK_N, -82, 19, 36, LILA, { { -95, -85, 22, 32 } }, BLANCO, 1)
box("TechoBalcon", -63, 63, 36, 37, -101, -80, TEJA)
box("TechoRemate", -63.5, 63.5, 37, 37.8, -101.5, -100.5, CREMA, "Deco")
box("TechoRemate", -63.5, 63.5, 37, 37.8, -80.5, -79.5, CREMA, "Deco")
box("TechoViga", -63, 63, 34.6, 36, -80.6, -79.4, CREMA, "Deco")
for _, z in ipairs({ -97, -91, -85 }) do
	box("TechoTeja", -62, 62, 37, 37.25, z - 0.4, z + 0.4, TEJA_CLARA, "Deco")
end
for _, x in ipairs({ -60, -30, 0, 30, 60 }) do
	pole("PosteBalcon", 2, x, 19, 36, -80, CREMA)
end
local escuela = box("LetreroEscuela", -16, 16, 36.4, 40.4, -80.3, -79.9, ROJO, "Deco")
escuela.text, escuela.face = "ESCUELA", "Front"
escuela.ink = Color3.fromRGB(250, 246, 230)

-- Escaleras de 12 de ancho en los dos extremos (suben de Z -36 a Z -72)
stairs("Z", -36, -72, 60, 72, 18, CEMENTO, GRIS_CLARO)
stairs("Z", -36, -72, -72, -60, 18, CEMENTO, GRIS_CLARO)

-- Torre del reloj (punto de referencia que se ve desde todo el patio)
deco("Torre", -7, 7, 37, 52, -96.5, -83.5, CREMA)
deco("TorreBanda", -7.6, 7.6, 47.6, 48.6, -97.1, -82.9, ROJO)
deco("TorreBanda", -7.6, 7.6, 37, 38.4, -97.1, -82.9, GRIS_CLARO)
-- Relojes en las cuatro caras: aro, cara y marca central
for _, face in ipairs({
	{ 0, -83.3, "Z", 1 },
	{ 0, -96.7, "Z", -1 },
	{ 7.2, -90, "X", 1 },
	{ -7.2, -90, "X", -1 },
}) do
	local px, pz, axis, out = face[1], face[2], face[3], face[4]
	local dx, dz = 0, 0
	if axis == "X" then
		dx = 0.12 * out
	else
		dz = 0.12 * out
	end
	tube("RelojAro", axis, 9.6, 0.5, v(px, 43, pz), NEGRO, "Deco")
	tube("RelojCara", axis, 8.6, 0.5, v(px + dx, 43, pz + dz), PAPEL, "Deco")
	ball("RelojCentro", 0.8, px + dx * 3, 43, pz + dz * 3, NEGRO)
end
beam("RelojHora", v(0, 43, -83.1), v(0, 46.4, -83.1), 0.3, NEGRO)
beam("RelojMinuto", v(0, 43, -83.1), v(2.8, 42, -83.1), 0.22, ROJO)
for i, level in ipairs({ { 6.5, 53, 56 }, { 4.8, 56, 59 }, { 3.2, 59, 62 }, { 1.6, 62, 64.5 } }) do
	deco(
		"TorreTecho",
		-level[1],
		level[1],
		level[2],
		level[3],
		-90 - level[1],
		-90 + level[1],
		if i % 2 == 0 then TEJA_CLARA else TEJA
	)
end
deco("TorreAlero", -8.4, 8.4, 52, 53, -98.4, -81.6, CREMA)
pole("Asta", 0.4, 0, 64.5, 72, -90, METAL, "Deco")
ball("AstaPunta", 0.9, 0, 72.2, -90, DORADO)
deco("Bandera", 0.2, 5.2, 68.5, 71.5, -90.15, -89.85, ROJO)

-- Trampolín que sube al balcón (la fuerza alcanza para llegar a Y = 19)
trampoline(28, -56, 90)

-- 3.3 Sur: comedor con cooperativa y azotea -----------------------------------------------------
-- Entre Z 64 y 98 (34 de fondo). Abierto al norte con columnas; puertas de 12 al fondo y a los lados.

box("ComedorPiso", -49.5, 49.5, 1, 1.05, 64, 97.5, look(236, 214, 170), "Deco")
for i = -3, 3 do
	box("ComedorFranja", i * 14 - 3, i * 14 + 3, 1, 1.08, 64, 97.5, look(226, 200, 152), "Deco")
end
wall("X", 98, -50, 50, 1, 18, CREMA, {
	{ -46, -34, 1, 14 },
	{ -28, -16, 5, 13 },
	{ -8, 8, 5, 13 },
	{ 16, 28, 5, 13 },
	{ 34, 46, 1, 14 },
}, ROJO, 1)
wall("Z", -50, 64, 98, 1, 18, MENTA, { { 80, 92, 1, 14 } }, AMARILLO, -1)
wall("Z", 50, 64, 98, 1, 18, MENTA, { { 80, 92, 1, 14 } }, AMARILLO, 1)
for _, x in ipairs({ -48, -30, -14, 14, 30, 48 }) do
	column(x, 64, 1, 18, CREMA)
end

-- Techo = azotea (cara de arriba en Y = 19)
box("AzoteaPiso", -52, 52, 18, 19, 62, 100, CEMENTO)
box("AzoteaFaja", -52, 52, 17.5, 19.05, 61.95, 62.2, AZUL, "Deco")
rail("X", 62.3, -52, 52, 19, {}, METAL)
rail("X", 99.7, -52, 52, 19, {}, METAL)
rail("Z", -51.7, 62, 100, 19, { { 70, 80 } }, METAL)
rail("Z", 51.7, 62, 100, 19, { { 70, 80 } }, METAL)
stairs("Z", 40, 76, 52, 64, 18, CEMENTO, GRIS_CLARO)
stairs("Z", 40, 76, -64, -52, 18, CEMENTO, GRIS_CLARO)
trampoline(-28, 54, 90) -- sube a la azotea

-- Letrero colgado entre las columnas
local comedorSign = box("LetreroComedor", -10, 10, 14.6, 17.4, 63.5, 63.9, AMARILLO, "Deco")
comedorSign.text, comedorSign.face = "COMEDOR", "Front"
for _, x in ipairs({ -8, 8 }) do
	beam("LetreroCadena", v(x, 17.4, 63.7), v(x, 18, 63.7), 0.25, NEGRO)
end

-- Cuatro mesas con espacio entre ellas
for _, x in ipairs({ -36, -12, 12, 36 }) do
	diningTable(x, 74)
end

-- Cooperativa: mostrador al fondo con toldo de rayas
box("Mostrador", -30, 30, 1, 4.2, 92, 95.4, MADERA)
deco("MostradorTapa", -30.4, 30.4, 4.2, 4.6, 91.6, 95.8, MADERA_CLARA)
deco("MostradorFrente", -29, 29, 1.4, 4, 91.5, 91.6, ROJO)
for n = 0, 9 do
	local toldo = add(
		"Toldo",
		v(6, 0.4, 8),
		v(-27 + n * 6, 10.4, 92),
		if n % 2 == 0 then ROJO else BLANCO,
		"Deco"
	)
	toldo.rotation = v(-18, 0, 0)
end
for _, x in ipairs({ -29.5, 29.5 }) do
	pole("ToldoPoste", 0.5, x, 4.6, 10, 91.6, METAL, "Deco")
end
sign("COOPERATIVA", 0, 15.4, 97.2, 24, "Front", AMARILLO)
deco("CajaRegistradora", -3, 3, 4.6, 6.4, 93, 95, GRIS)
deco("CajaRegistradoraPantalla", -2, 2, 6.4, 7.8, 94, 94.4, VERDE)
for i, x in ipairs({ -22, -14, 14, 22 }) do
	ball("Fruta", 1.2, x, 5.2, 93.6, color(i + 1))
	disc("FrutaPlato", 2.6, x, 4.6, 4.8, 93.6, PAPEL)
end
-- Refrigerador y máquina expendedora, pegados a los muros de los lados
box("Refri", -49.4, -45.6, 1, 9, 93, 97, BLANCO)
deco("RefriPuerta", -45.6, -45.4, 1.4, 8.6, 93.2, 96.8, GRIS_CLARO)
deco("RefriManija", -45.5, -45.2, 3, 6, 93.4, 93.7, METAL)
box("Expendedora", 45.6, 49.4, 1, 9, 93, 97, ROJO)
deco("ExpendedoraVidrio", 45.3, 45.6, 3.5, 8, 93.4, 95.6, VIDRIO)
deco("ExpendedoraBotones", 45.3, 45.6, 4, 7, 95.9, 96.6, AMARILLO)
deco("ExpendedoraSalida", 45.3, 45.6, 1.6, 2.8, 93.6, 96.4, NEGRO)
box("LamparaComedor", -3, 3, 17.4, 17.8, 78, 80, LUZ, "Deco").light = 26

-- Azotea: tinaco, dos mesas con sombrilla y macetas
pole("TinacoPata", 5.2, -40, 19, 21, 90, GRIS)
pole("Tinaco", 5.4, -40, 21, 28, 90, AZUL)
disc("TinacoTapa", 5.8, -40, 28, 28.5, 90, GRIS_CLARO)
for n, x in ipairs({ 6, 30 }) do
	pole("MesaAzotea", 1, x, 19, 22.4, 84, GRIS)
	disc("MesaAzoteaTapa", 7, x, 22.4, 22.9, 84, color(n + 4))
	pole("Sombrilla", 0.4, x, 22.9, 33, 84, GRIS, "Deco")
	disc("SombrillaTela", 15, x, 33, 33.4, 84, color(n + 1))
end
planter(-12, 96, 19, ROSA)
planter(12, 96, 19, AMARILLO)

-- 3.4 Centro: cancha techada ----------------------------------------------------------------------
-- Abierta por los cuatro lados: se puede cruzar corriendo entre las columnas. Techo en Y 29.

local CANCHA = look(96, 150, 196, Enum.Material.Concrete)
local CANCHA_ZONA = look(214, 120, 96, Enum.Material.Concrete)
box("CanchaPiso", -35, 35, 1, 1.1, -22, 22, CANCHA, "Deco")
box("CanchaZona", -35, -23, 1, 1.12, -12, 12, CANCHA_ZONA, "Deco")
box("CanchaZona", 23, 35, 1, 1.12, -12, 12, CANCHA_ZONA, "Deco")
box("LineaCancha", -35, 35, 1, 1.15, -22, -21.6, BLANCO, "Deco")
box("LineaCancha", -35, 35, 1, 1.15, 21.6, 22, BLANCO, "Deco")
box("LineaCancha", -35, -34.6, 1, 1.15, -22, 22, BLANCO, "Deco")
box("LineaCancha", 34.6, 35, 1, 1.15, -22, 22, BLANCO, "Deco")
box("LineaCancha", -0.2, 0.2, 1, 1.15, -22, 22, BLANCO, "Deco")
disc("CirculoCentral", 14, 0, 1.1, 1.14, 0, BLANCO)
disc("CirculoCentral", 13.4, 0, 1.14, 1.18, 0, CANCHA)

for _, x in ipairs({ -36, -14, 14, 36 }) do
	for _, z in ipairs({ -24, 24 }) do
		column(x, z, 1, 29, if z < 0 then ROJO else AZUL)
	end
end
box("CanchaTecho", -39, 39, 29, 30, -27, 27, METAL)
for _, z in ipairs({ -24, 24 }) do
	box("CanchaViga", -39, 39, 27.4, 29, z - 0.8, z + 0.8, GRIS, "Deco")
end
for _, x in ipairs({ -36, -14, 14, 36 }) do
	box("CanchaViga", x - 0.8, x + 0.8, 27.4, 29, -27, 27, GRIS, "Deco")
end
for i = 0, 2 do
	box(
		"CanchaTechoBanda",
		-39,
		39,
		30,
		30.3,
		-16 + i * 16 - 3,
		-16 + i * 16 + 3,
		color(i * 2 + 1),
		"Deco"
	)
end
local cancha = box("CanchaLetrero", -10, 10, 30, 34, -26.6, -26.2, AMARILLO, "Deco")
cancha.text, cancha.face = "CANCHA", "Front"
box("LamparaCancha", -3, 3, 27, 27.4, -1, 1, LUZ, "Deco").light = 30
-- Banderines colgando del techo
for i = 0, 9 do
	local x = -36 + i * 8
	for _, z in ipairs({ -27.2, 27.2 }) do
		box("Banderin", x - 1, x + 1, 26.4, 28.8, z - 0.1, z + 0.1, color(i + 1), "Deco")
	end
end
-- Porterías (solo los postes chocan) y dos aros de basquetbol a los lados
for _, side in ipairs({ -1, 1 }) do
	local gx = side * 33
	for _, z in ipairs({ -4.5, 4.5 }) do
		pole("PorteriaPoste", 0.7, gx, 1, 9, z, BLANCO)
	end
	tube("PorteriaTravesano", "Z", 0.7, 9.7, v(gx, 9, 0), BLANCO, "Deco")
	box(
		"PorteriaRed",
		math.min(gx, gx + side * 3),
		math.max(gx, gx + side * 3),
		1,
		9,
		-4.5,
		4.5,
		ESPUMA,
		"Deco"
	)
end
for _, ax in ipairs({ -25, 25 }) do
	for _, side in ipairs({ -1, 1 }) do
		local z = side * 19
		pole("AroPoste", 0.8, ax, 1, 11, z + side * 1.4, GRIS)
		box(
			"AroTablero",
			ax - 3.2,
			ax + 3.2,
			10,
			14.2,
			z + side * 0.7 - 0.15,
			z + side * 0.7 + 0.15,
			BLANCO,
			"Deco"
		)
		box(
			"AroMarco",
			ax - 1.4,
			ax + 1.4,
			11,
			12.6,
			z + side * 0.5 - 0.2,
			z + side * 0.5 - 0.05,
			ROJO,
			"Deco"
		)
		disc("Aro", 3, ax, 10, 10.25, z - side * 0.6, NARANJA)
		disc("AroRed", 2, ax, 8.4, 10, z - side * 0.6, ESPUMA)
	end
end
-- Bancas para mirar el juego, pegadas a los bordes de la cancha
for _, x in ipairs({ -18, 18 }) do
	bench(x, 29.5, "X", AZUL, 1)
	bench(x, -29.5, "X", ROJO, -1)
end

-- 3.5 Oeste-centro: castillo de juegos -------------------------------------------------------------
-- Base de 24 x 24 y 6 de alto, cuatro torres, escalera al sur y resbaladilla al norte.

local CX = -76
local CASTILLO = look(176, 160, 208)
box("Castillo", CX - 12, CX + 12, 1, 7, -12, 12, CASTILLO)
deco("CastilloZoclo", CX - 12.4, CX + 12.4, 1, 2, -12.4, 12.4, GRIS_CLARO)
deco("CastilloBanda", CX - 12.3, CX + 12.3, 6, 7, -12.3, 12.3, CREMA)
box("CastilloMosaico", CX - 6, CX + 6, 7, 7.08, -6, 6, ROSA, "Deco")
box("CastilloMosaico", CX - 4, CX + 4, 7, 7.12, -4, 4, AMARILLO, "Deco")
disc("CastilloMosaico", 4, CX, 7.1, 7.16, 0, AZUL)
pole("CastilloMastil", 2.4, CX, 7, 11.5, 0, TURQUESA)
ball("CastilloBola", 4.4, CX, 12.5, 0, ROJO, "Solid")
-- Muros bajos entre las torres (la entrada sur y la salida de la resbaladilla quedan libres)
box("CastilloMuro", CX - 12, CX - 11, 7, 9, -6, 6, CASTILLO)
box("CastilloMuro", CX + 11, CX + 12, 7, 9, -6, 6, CASTILLO)
box("CastilloMuro", CX - 6, CX - 3, 7, 9, -12, -11, CASTILLO)
box("CastilloMuro", CX + 3, CX + 6, 7, 9, -12, -11, CASTILLO)
for _, side in ipairs({ -1, 1 }) do
	for _, z in ipairs({ -4.5, -1.5, 1.5, 4.5 }) do
		deco(
			"CastilloAlmena",
			CX + side * 11.5 - 0.5,
			CX + side * 11.5 + 0.5,
			9,
			10.2,
			z - 0.7,
			z + 0.7,
			CASTILLO
		)
	end
end
local towerColors = { ROSA, AZUL, AMARILLO, VERDE }
local towerIndex = 0
for _, sx in ipairs({ -1, 1 }) do
	for _, sz in ipairs({ -1, 1 }) do
		towerIndex = towerIndex + 1
		local paint = towerColors[towerIndex]
		local tx, tz = CX + sx * 9, sz * 9
		box("Torre", tx - 3, tx + 3, 7, 19, tz - 3, tz + 3, paint)
		deco("TorreBanda", tx - 3.3, tx + 3.3, 16.6, 17.6, tz - 3.3, tz + 3.3, CREMA)
		deco(
			"TorreVentana",
			tx + sx * 3 - 0.1,
			tx + sx * 3 + 0.1,
			11,
			14.5,
			tz - 0.9,
			tz + 0.9,
			NEGRO
		)
		deco(
			"TorreVentana",
			tx - 0.9,
			tx + 0.9,
			11,
			14.5,
			tz + sz * 3 - 0.1,
			tz + sz * 3 + 0.1,
			NEGRO
		)
		disc("TorreTecho", 8, tx, 19, 20, tz, ROJO)
		disc("TorreTecho", 6.2, tx, 20, 22, tz, TEJA)
		disc("TorreTecho", 4, tx, 22, 24, tz, ROJO)
		disc("TorreTecho", 1.8, tx, 24, 26, tz, TEJA)
		pole("TorreAsta", 0.3, tx, 26, 31, tz, METAL, "Deco")
		deco("TorreBandera", tx, tx + 3, 28.4, 30.6, tz - 0.1, tz + 0.1, color(towerIndex + 4))
	end
end
sign("CASTILLO", CX, 15, 11.9, 12, "Back", AMARILLO)
slide(CX - 3, CX + 3, -12, 7, -20, 1, AMARILLO, ROJO)
stairs("Z", 24, 12, CX - 6, CX + 6, 6, ARENA, CREMA)
trampoline(-94, 44, 70)

-- 3.6 Este-centro: jardín con fuente ---------------------------------------------------------------
-- Fuente de 24 de ancho con una estrella (punto de referencia) y setos en las cuatro esquinas.

local FX = 76
disc("JardinPasto", 56, FX, 1, 1.1, 0, PASTO)
disc("JardinCamino", 42, FX, 1.1, 1.14, 0, SUELO_CLARO)
disc("JardinCaminoAnillo", 41, FX, 1.14, 1.16, 0, SUELO_OSCURO)
disc("JardinCaminoCentro", 38, FX, 1.16, 1.18, 0, SUELO_CLARO)
pole("FuenteBorde", 24, FX, 1, 4, 0, CEMENTO)
disc("FuenteBordeTapa", 25, FX, 4, 4.5, 0, CREMA)
disc("FuenteAgua", 21, FX, 4, 4.45, 0, AGUA)
pole("FuenteColumna", 5, FX, 4, 10, 0, CREMA)
disc("FuenteTazon", 11, FX, 9, 10.2, 0, CEMENTO)
disc("FuenteTazonAgua", 9.6, FX, 10.2, 10.45, 0, AGUA)
pole("FuenteTallo", 1.6, FX, 10.4, 14, 0, DORADO, "Deco")
ball("FuenteEstrella", 5, FX, 16.4, 0, AMARILLO)
for i = 0, 7 do
	local a = i * math.pi / 4
	local ca, sa = math.cos(a), math.sin(a)
	beam("Chorro", v(FX + ca * 1.2, 14, sa * 1.2), v(FX + ca * 5.4, 10.4, sa * 5.4), 0.4, ESPUMA)
	ball("Gota", 0.9, FX + ca * 8, 4.5, sa * 8, ESPUMA)
end
for _, sx in ipairs({ -1, 1 }) do
	for _, sz in ipairs({ -1, 1 }) do
		local x = FX + sx * 24
		hedge(
			math.min(x, x - sx * 10),
			math.max(x, x - sx * 10),
			sz * 18 - 1.2,
			sz * 18 + 1.2,
			color(sx + sz + 4)
		)
		hedge(
			x - 1.2,
			x + 1.2,
			math.min(sz * 10, sz * 18),
			math.max(sz * 10, sz * 18),
			color(sx * 2 + sz + 4)
		)
		-- Maceta de flores dentro de cada esquina
		disc("FloreroTierra", 5.5, FX + sx * 16, 1.1, 1.3, sz * 13.5, TIERRA)
		for n = 0, 4 do
			local a = n * math.pi * 0.4
			flower(FX + sx * 16 + math.cos(a) * 1.8, sz * 13.5 + math.sin(a) * 1.8, color(n + 2))
		end
	end
end
bench(FX + 21, 14, "Z", AMARILLO, 1)
bench(FX + 21, -14, "Z", AMARILLO, 1)
bench(FX - 21, 14, "Z", AMARILLO, -1)
bench(FX - 21, -14, "Z", AMARILLO, -1)

-- 3.7 Esquinas con pasto: árboles y bancas pegados a las bardas ---------------------------------------

for _, sx in ipairs({ -1, 1 }) do
	for _, sz in ipairs({ -1, 1 }) do
		roundTree(sx * 98, sz * 105, 9, HOJA)
		pineTree(sx * 83, sz * 106)
		flowerTree(sx * 94, sz * 88)
		bench(sx * 90, sz * 112, "X", MADERA, sz)
	end
end
-- Floreros pintados contra las bardas de los callejones traseros (planos: no estorban el paso)
for _, x in ipairs({ -40, 0, 40 }) do
	for _, z in ipairs({ -113.6, 113.6 }) do
		box("FloreroTierra", x - 5, x + 5, 1, 1.25, z - 1.2, z + 1.2, TIERRA, "Deco")
		for n = 0, 4 do
			flower(x - 4 + n * 2, z, color(n + 2 + (x + 40) / 40))
		end
	end
end

-- 3.8 Detalles de pared y de piso ------------------------------------------------------------------------

for _, spot in ipairs({
	{ -52, -62 },
	{ 52, -62 },
	{ -36, 60 },
	{ 36, 60 },
	{ -44, -31 },
	{ 44, 31 },
	{ -98, 82 },
	{ 98, -82 },
}) do
	lamp(spot[1], spot[2])
end
trashCan(-22, -66, VERDE)
trashCan(22, -66, AZUL)
trashCan(-12, 61, AMARILLO)
trashCan(12, 61, ROJO)

-- Rayuela pintada en la plaza del sur
for i, spot in ipairs({
	{ 0, 38 },
	{ 0, 41.4 },
	{ -1.7, 44.8 },
	{ 1.7, 44.8 },
	{ 0, 48.2 },
	{ -1.7, 51.6 },
	{ 1.7, 51.6 },
	{ 0, 55 },
}) do
	box(
		"Rayuela",
		spot[1] - 1.5,
		spot[1] + 1.5,
		1,
		1.1,
		spot[2] - 1.5,
		spot[2] + 1.5,
		color(i),
		"Deco"
	)
end

-- 3.8b Piso con vida: pintura plana de 0.1 de alto (sin choque, sin sombra) ---------------------------------
-- Capas: 1.0 a 1.1 baldosas y franjas, 1.1 a 1.2 juegos y marcas, 1.2 a 1.3 sombras suaves.

local function flat(name: string, x1: number, x2: number, z1: number, z2: number, y: number, paint)
	return box(name, x1, x2, y, y + 0.1, z1, z2, paint, "Deco")
end

local function flatDisc(name: string, diameter: number, x: number, z: number, y: number, paint)
	return disc(name, diameter, x, y, y + 0.1, z, paint)
end

-- Sombra suave pintada (más baja que las marcas)
local function shade(x: number, z: number, diameter: number)
	flatDisc("SombraSuave", diameter, x, z, 1.2, SOMBRA)
end

-- Baldosas a cuadros de un solo tono extra (el tono base ya es el de la plaza)
local function tiles(x1: number, x2: number, z1: number, z2: number, size: number, paint)
	local cols = math.floor((x2 - x1) / size)
	local rows = math.floor((z2 - z1) / size)
	for ix = 0, cols - 1 do
		for iz = 0, rows - 1 do
			if (ix + iz) % 2 == 0 then
				flat(
					"Baldosa",
					x1 + ix * size,
					x1 + (ix + 1) * size,
					z1 + iz * size,
					z1 + (iz + 1) * size,
					1.05,
					paint
				)
			end
		end
	end
end

-- Flecha pintada: punta en (x, z) mirando a +X (dir = 1) o -X (dir = -1)
local function arrow(x: number, z: number, dir: number, paint)
	flat(
		"FlechaCuerpo",
		math.min(x, x - dir * 12),
		math.max(x, x - dir * 12),
		z - 0.9,
		z + 0.9,
		1.1,
		paint
	)
	for _, s in ipairs({ -1, 1 }) do
		local arm =
			add("FlechaPunta", v(8, 0.1, 1.8), v(x - dir * 2.8, 1.15, z + s * 2.8), paint, "Deco")
		arm.rotation = v(0, math.deg(math.atan2(s, dir)), 0)
	end
end

-- Baldosas por área (cada plaza con su color)
tiles(-70, 70, -64, -32, 8, look(168, 156, 140, Enum.Material.Concrete))
tiles(-56, 56, 32, 56, 8, look(196, 178, 150, Enum.Material.Concrete))
tiles(-104, -66, 26, 54, 8, look(206, 186, 140, Enum.Material.Concrete))
-- Felpudos de colores frente a cada puerta de los salones y bajo cada hueco del comedor
for i, c in ipairs({ -40, 0, 40 }) do
	flat("Felpudo", c - 6, c + 6, -66.5, -62, 1.1, ({ ROJO, AZUL, MORADO })[i])
	flat("FelpudoBorde", c - 5, c + 5, -65.8, -62.7, 1.15, PAPEL)
end
for i, x in ipairs({ -39, -22, 0, 22, 39 }) do
	flat("Felpudo", x - 5, x + 5, 58, 63, 1.1, color(i + 3))
end

-- Caminos de otro tono (arena): del patio a cada puerta, al castillo y a la fuente
for _, c in ipairs({ -40, 0, 40 }) do
	flat("CaminoArena", c - 7, c + 7, -62, -26, 1.08, ARENA)
	flat("CaminoArenaBorde", c - 7, c - 6.4, -62, -26, 1.12, JUNTA)
	flat("CaminoArenaBorde", c + 6.4, c + 7, -62, -26, 1.12, JUNTA)
end
flat("CaminoArena", CX - 7, CX + 7, 24, 44, 1.08, ARENA)
-- Aro de ladrillo alrededor de la fuente
flatDisc("FuenteAnillo", 36, FX, 0, 1.2, LADRILLO)
flatDisc("FuenteAnillo", 33, FX, 0, 1.3, CREMA)

-- Pasto en franjas: pegado a los edificios y a las bardas
flat("PastoFranja", -60, 60, -68, -65, 1.1, PASTO)
flat("PastoFranja", -50, 50, 61, 64, 1.1, PASTO)
flat("PastoFranja", -72, 72, -115, -112.4, 1.1, PASTO)
flat("PastoFranja", -72, 72, 112.4, 115, 1.1, PASTO)
flat("PastoFranja", -106, -104, -115, 115, 1.1, PASTO)
flat("PastoFranja", 104, 106, -115, 115, 1.1, PASTO)

-- Zonas seguras: flechas hacia el patio, letra grande y rayas de carril
for _, zone in ipairs({ { -1, "A", 1 }, { 1, "B", -1 } }) do
	local side, letter, dir = zone[1], zone[2], zone[3]
	for _, z in ipairs({ -96, -62, -14, 14, 62, 96 }) do
		arrow(side * 108, z, dir, BLANCO)
	end
	flat("ZonaMarca", side * 112 - 7, side * 112 + 7, -7, 7, 1.12, BLANCO)
	local mark = flat(
		"ZonaLetra",
		side * 112 - 6,
		side * 112 + 6,
		-6,
		6,
		1.2,
		side == -1 and AZUL or NARANJA
	)
	mark.text, mark.face = letter, "Top"
	mark.ink = Color3.fromRGB(250, 250, 245)
	for i = -4, 4 do
		flat("ZonaRaya", side * 124 - 0.3, side * 124 + 0.3, i * 24 - 5, i * 24 + 5, 1.12, BLANCO)
	end
end

-- Pistas de carreras en los callejones traseros: tres carriles con meta de cuadros
for _, edge in ipairs({ { -1, -1 }, { 1, 1 } }) do
	local sz, dz = edge[1], edge[2]
	local z0 = sz * 99.5
	flat(
		"PistaAsfalto",
		-72,
		72,
		math.min(z0, z0 + dz * 12.6),
		math.max(z0, z0 + dz * 12.6),
		1.1,
		look(96, 100, 112, Enum.Material.Concrete)
	)
	for lane = 0, 3 do
		local z = z0 + dz * (0.3 + lane * 4.2)
		flat("PistaLinea", -72, 72, z - 0.2, z + 0.2, 1.2, BLANCO)
	end
	for n = 0, 3 do
		for m = 0, 1 do
			local z = z0 + dz * (0.3 + n * 3.15)
			flat(
				"PistaMeta",
				60 + m * 2,
				62 + m * 2,
				math.min(z, z + dz * 3.15),
				math.max(z, z + dz * 3.15),
				1.2,
				if (n + m) % 2 == 0 then NEGRO else BLANCO
			)
		end
	end
	for lane = 0, 2 do
		local z = z0 + dz * (2.4 + lane * 4.2)
		local number = flat(
			"PistaNumero",
			-68,
			-64,
			z - 1.4,
			z + 1.4,
			1.2,
			look(96, 100, 112, Enum.Material.Concrete)
		)
		number.text, number.face = tostring(lane + 1), "Top"
		number.ink = Color3.fromRGB(255, 255, 255)
	end
end

-- Juegos pintados en las plazas
-- Tres en raya (plaza del norte, oeste)
for _, o in ipairs({ -4, 4 }) do
	flat("TresEnRaya", -48 + o - 0.3, -48 + o + 0.3, -57, -39, 1.2, BLANCO)
	flat("TresEnRaya", -57, -39, -48 + o - 0.3, -48 + o + 0.3, 1.2, BLANCO)
end
for i, spot in ipairs({ { -8, -8 }, { 0, 0 }, { 8, 8 }, { 8, -8 } }) do
	local mx, mz = -48 + spot[1], -48 + spot[2]
	if i % 2 == 1 then
		flatDisc("TresX", 5, mx, mz, 1.3, ROJO)
		flatDisc("TresXHueco", 3.4, mx, mz, 1.35, SUELO_CLARO)
	else
		flat("TresO", mx - 3, mx + 3, mz - 0.5, mz + 0.5, 1.3, AZUL)
		flat("TresO", mx - 0.5, mx + 0.5, mz - 3, mz + 3, 1.3, AZUL)
	end
end
-- Diana de círculos (plaza del norte, este)
for i, d in ipairs({ 18, 14, 10, 6, 2.6 }) do
	flatDisc("Diana", d, 48, -48, 1.1 + i * 0.03, if i % 2 == 1 then ROJO else BLANCO)
end
-- Rayuela del norte y círculos de salto en la plaza del sur
for i = 1, 6 do
	flat("Rayuela", -2, 2, -60 + i * 3.6, -57 + i * 3.6, 1.2, color(i))
end
for i, spot in ipairs({ { -48, 44 }, { -36, 52 }, { 36, 52 }, { 48, 44 } }) do
	flatDisc("CirculoSalto", 8, spot[1], spot[2], 1.2, color(i + 1))
	flatDisc("CirculoSalto", 5, spot[1], spot[2], 1.3, BLANCO)
	flatDisc("CirculoSalto", 2.2, spot[1], spot[2], 1.4, color(i + 1))
end
-- Flechas que apuntan a cada zona segura
arrow(-96, -48, -1, AMARILLO)
arrow(-96, 48, -1, AMARILLO)
arrow(96, -48, 1, AMARILLO)
arrow(96, 48, 1, AMARILLO)
-- Huellas de pies por el camino central
for i = 0, 7 do
	flatDisc("Huella", 1.8, -90 + i * 20, if i % 2 == 0 then -2 else 2, 1.2, ROSA)
end

-- Sombras suaves: bajo la cancha, a los pies de los edificios y de los árboles de las esquinas
flat("SombraSuave", -39, 39, -27, 27, 1.22, SOMBRA)
flat("SombraSuave", -60, 60, -67, -62, 1.22, SOMBRA)
flat("SombraSuave", -52, 52, 62, 66, 1.22, SOMBRA)
for _, sx in ipairs({ -1, 1 }) do
	for _, sz in ipairs({ -1, 1 }) do
		shade(sx * 98 + 4, sz * 105 + 3, 20)
		shade(sx * 83 + 4, sz * 106 + 3, 16)
		shade(sx * 94 + 4, sz * 88 + 3, 16)
	end
end

-- Murales grandes en las bardas
-- Norte: ciudad de colores (se ve desde el callejón y las esquinas)
local CIUDAD = { ROJO, AZUL, AMARILLO, VERDE, MORADO, NARANJA, TURQUESA, ROSA }
for i = 0, 11 do
	local x = -100 + i * 17
	local h = 7 + (i * 5) % 7
	local paint = CIUDAD[i % 8 + 1]
	box("MuralEdificio", x - 7, x + 7, 1, 1 + h, -114.9, -114.85, paint, "Deco")
	box("MuralEdificioTecho", x - 7.4, x + 7.4, 1 + h, 1.7 + h, -114.9, -114.85, GRIS, "Deco")
	for row = 0, math.floor(h / 4) - 1 do
		for col = 0, 2 do
			box(
				"MuralVentana",
				x - 4.5 + col * 3.6,
				x - 2.7 + col * 3.6,
				3 + row * 3.4,
				4.8 + row * 3.4,
				-114.85,
				-114.8,
				LUZ,
				"Deco"
			)
		end
	end
end
tube("MuralSolGrande", "Z", 12, 0.1, v(80, 14, -114.8), AMARILLO, "Deco")
-- Sur: bosque con montañas
for i, x in ipairs({ -80, -30, 30, 80 }) do
	tube(
		"MuralMontana",
		"Z",
		34,
		0.1,
		v(x, 1, 114.9),
		if i % 2 == 0 then GRIS_CLARO else PIEDRA,
		"Deco"
	)
end
for i = 0, 10 do
	local x = -96 + i * 19
	box("MuralTronco", x - 0.7, x + 0.7, 1, 6, 114.85, 114.9, TRONCO, "Deco")
	tube("MuralCopa", "Z", 8, 0.1, v(x, 9, 114.8), if i % 2 == 0 then HOJA else SETO, "Deco")
end
-- Oeste: planetas junto al arcoíris; este: ondas y peces
for i, spot in ipairs({ { -100, 9, 14 }, { -84, 7, 10 }, { 46, 10, 12 } }) do
	tube("MuralPlaneta", "X", spot[3], 0.1, v(-129.85, spot[2], spot[1]), color(i * 2 + 1), "Deco")
	tube(
		"MuralPlanetaAnillo",
		"X",
		spot[3] * 0.4,
		0.15,
		v(-129.8, spot[2], spot[1]),
		color(i * 2 + 2),
		"Deco"
	)
end
for i = 0, 7 do
	box(
		"MuralOla",
		129.8,
		129.9,
		1 + (i % 2) * 0.6,
		3 + (i % 2) * 0.6,
		-112 + i * 16,
		-98 + i * 16,
		AZUL,
		"Deco"
	)
end

-- 3.9 Spawns (16): 8 en las zonas y 8 repartidos por las plazas ------------------------------------------

local spawnSpots = {
	{ -118, -84 },
	{ -118, -28 },
	{ -118, 28 },
	{ -118, 84 },
	{ 118, -84 },
	{ 118, -28 },
	{ 118, 28 },
	{ 118, 84 },
	{ -96, -48 },
	{ -96, 70 },
	{ -48, -48 },
	{ 48, -48 },
	{ -42, 45 },
	{ 42, 45 },
	{ 96, -48 },
	{ 96, 70 },
}
for i, spot in ipairs(spawnSpots) do
	box("S" .. i, spot[1] - 2, spot[1] + 2, 1, 2, spot[2] - 2, spot[2] + 2, INVISIBLE, "Spawn")
end

-- 3.9b Puntos de power-up (8): 3 en el callejón norte, 2 en la plaza norte y 3 en el callejón sur

local buffSpots = {
	{ -70, -106 },
	{ 0, -106 },
	{ 70, -106 },
	{ -24, -52 },
	{ 18, -52 },
	{ -70, 106 },
	{ 0, 106 },
	{ 70, 106 },
}
for i, spot in ipairs(buffSpots) do
	box("B" .. i, spot[1] - 1, spot[1] + 1, 2, 4, spot[2] - 1, spot[2] + 1, INVISIBLE, "Buff")
end

-- 3.10 Fuera de las bardas (todo de adorno, no se puede llegar) -------------------------------------------

for _, area in ipairs({
	{ -200, -132, -170, 170 },
	{ 132, 200, -170, 170 },
	{ -132, 132, -170, -117 },
	{ -132, 132, 117, 170 },
}) do
	box("PastoFuera", area[1], area[2], 0, 0.3, area[3], area[4], PASTO, "Deco")
end
box("Calle", 138, 158, 0, 0.4, -170, 170, look(75, 80, 95, Enum.Material.Asphalt), "Deco")
for i = -3, 3 do
	box("CalleRaya", 147.4, 148.6, 0, 0.45, i * 46 - 8, i * 46 + 8, AMARILLO, "Deco")
end

-- Autobús escolar estacionado frente a la reja (su puerta mira al patio)
local BUS = look(222, 170, 48)
local BX = 143
shadow(BX, -4, 14)
deco("Bus", BX - 5, BX + 5, 3, 14, -18, 14, BUS)
deco("BusTrompa", BX - 4, BX + 4, 3, 8, 14, 21, BUS)
tube("BusTecho", "Z", 4, 32, v(BX, 13.2, -2), BUS, "Deco")
for _, side in ipairs({ -1, 1 }) do
	local x = BX + side * 5.1
	for _, y in ipairs({ 4, 6.6 }) do
		deco("BusFranja", x - 0.15, x + 0.15, y, y + 0.45, -18.1, 14.1, NEGRO)
	end
	for i = 0, 4 do
		local z = -16.5 + i * 5.4
		deco("BusVentana", x - 0.1, x + 0.1, 8.2, 11.9, z, z + 4.2, VIDRIO)
	end
	for _, z in ipairs({ -12, 17 }) do
		local wx = BX + side * 4.6
		tube("BusRueda", "X", 5, 2, v(wx, 2.8, z), NEGRO, "Deco")
		tube("Rin", "X", 2.8, 0.3, v(wx + side * 1.05, 2.8, z), METAL, "Deco")
	end
	tube("Faro", "Z", 1.2, 0.3, v(BX + side * 3.1, 5, 21.1), LUZ, "Deco")
	tube("Calavera", "Z", 1.2, 0.3, v(BX + side * 3.1, 5, -18.1), ROJO, "Deco")
end
deco("BusParabrisas", BX - 4, BX + 4, 8.6, 12.4, 14, 14.2, VIDRIO)
deco("BusDefensa", BX - 4.4, BX + 4.4, 3, 3.9, 21, 21.8, GRIS)
deco("BusPuerta", BX - 5.4, BX - 5.1, 3.2, 12, 10, 13.6, NEGRO)
local busSign = deco("BusLetrero", BX - 5.3, BX - 5.1, 4.7, 6.4, -9, 8, PAPEL)
busSign.text, busSign.face = "TRANSPORTE ESCOLAR", "Left"

-- Casitas de colores con techo de dos aguas. "front": "S", "N" o "E" (hacia dónde mira la fachada).
local function house(x: number, z: number, front: string, appearance, roof)
	deco("Casa", x - 8, x + 8, 0, 17, z - 7, z + 7, appearance)
	deco("CasaZoclo", x - 8.3, x + 8.3, 0, 1.6, z - 7.3, z + 7.3, PIEDRA)
	for _, side in ipairs({ -1, 1 }) do
		local slope = deco("CasaTecho", x - 9, x + 9, 17, 24, z, z + side * 8, roof)
		slope.shape = "Wedge"
		if side > 0 then
			slope.rotation = v(0, 180, 0)
		end
	end
	tube("Cumbrera", "X", 0.9, 18.6, v(x, 24, z), PAPEL, "Deco")
	deco("Chimenea", x + 4, x + 6.4, 19, 26, z - 3.4, z - 1, LADRILLO)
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
	face("Manija", 0.9, 1.3, 4.3, 4.7, 0.8, DORADO)
	for _, u in ipairs({ -5.2, 5.2 }) do
		face("VentanaMarco", u - 2, u + 2, 3.6, 8, 0.2, PAPEL)
		face("CasaVentana", u - 1.6, u + 1.6, 4, 7.6, 0.3, VIDRIO)
		face("Jardinera", u - 1.8, u + 1.8, 2.9, 3.5, 0.9, TEJA)
	end
end
house(-70, 138, "N", AZUL, TEJA_CLARA)
house(0, 142, "N", ROSA, TURQUESA)
house(70, 138, "N", AMARILLO, TEJA)
house(-70, -138, "S", DURAZNO, TEJA)
house(-6, -142, "S", MENTA, MORADO)
house(66, -138, "S", LILA, AZUL)
house(-165, -50, "E", TURQUESA, TEJA)
house(-165, 50, "E", DURAZNO, AZUL)

for i, spot in ipairs({
	{ -110, -128 },
	{ 30, -130 },
	{ 110, -128 },
	{ -36, 130 },
	{ 38, 130 },
	{ -150, 0 },
	{ -150, 90 },
	{ -150, -90 },
	{ 170, -60 },
	{ 170, 50 },
}) do
	local x, z = spot[1], spot[2]
	disc("ArbolTronco", 3, x, 0, 18, z, TRONCO)
	ball("ArbolCopa", 12, x, 22, z, if i % 2 == 0 then HOJA else SETO)
	ball("ArbolCopa", 8, x + 5, 19, z + 2, HOJA_CLARA)
end
-- Nubes altas y chicas, para que no tapen la cámara
for _, spot in ipairs({ { -140, -190 }, { 60, -200 }, { 200, 60 }, { -80, 200 }, { -220, 30 } }) do
	ball("Nube", 10, spot[1], 150, spot[2], PAPEL)
	ball("Nube", 8, spot[1] + 6, 149, spot[2] + 2, PAPEL)
	ball("Nube", 7, spot[1] - 6, 149, spot[2] - 1, PAPEL)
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
	if spawnPiece.kind == "Spawn" or spawnPiece.kind == "Buff" then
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
	if piece.kind == "Buff" then
		CollectionService:AddTag(part, BUFF_TAG)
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
local buffSpawns = newFolder("BuffSpawns")
local loose: { Instance } = { spawns, zones, buffSpawns }

for _, piece in ipairs(pieces) do
	local part = build(piece)
	if piece.kind == "Spawn" then
		part.Parent = spawns
	elseif piece.kind == "Zone" then
		part.Parent = zones
	elseif piece.kind == "Buff" then
		part.Parent = buffSpawns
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

-- 6) Luz de noche morada, con claridad suficiente para jugar en celular. Vale para todo el
-- juego (patio y lobby). Se reutilizan los efectos si ya existen (no se duplican).
Lighting.ClockTime = 20.5
Lighting.GeographicLatitude = 25
Lighting.Brightness = 1.6
Lighting.ExposureCompensation = 0.1
Lighting.Ambient = Color3.fromRGB(122, 114, 164)
Lighting.OutdoorAmbient = Color3.fromRGB(142, 132, 190)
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
air.Color = Color3.fromRGB(70, 64, 110)
air.Decay = Color3.fromRGB(40, 34, 70)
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
