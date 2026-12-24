--!strict
--[[
	Construye los mapas "Dentro del arcade" (Estampida) y "Planeta Esmeralda" (Infección).
	Diseño y medidas: docs/mapas/arcade.md y docs/mapas/esmeralda.md.

	Cómo usarlo: en Studio, en modo EDICIÓN, guarda antes una versión del lugar y ejecuta este
	archivo una vez. Los deja en ServerStorage.Mapas; MapService los saca cuando toca jugarlos.
	Repetirlo los rehace sin duplicar (y borra los retoques hechos a mano dentro de ellos).

	Cómo está organizado:
	  1. Colores.   2. Funciones para fabricar piezas.
	  3. Arcade.    4. Esmeralda.    5. Revisiones y construcción.

	Las X se cuentan desde el centro del mapa (X = 300 en el mundo, como el patio).
	La cara de arriba del suelo está en Y = 1.
]]

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

assert(not RunService:IsRunning(), "Ejecuta este script en modo edición, no durante una prueba.")

local CENTER_X = 300
local MAX_PIECES = 2500

----------------------------------------------------------------------------------------------
-- 1. Colores
----------------------------------------------------------------------------------------------

type Look = { color: Color3, material: Enum.Material, transparency: number }

local function look(r: number, g: number, b: number, material: Enum.Material?, alpha: number?): Look
	return {
		color = Color3.fromRGB(r, g, b),
		material = material or Enum.Material.SmoothPlastic,
		transparency = alpha or 0,
	}
end

local NEON = Enum.Material.Neon
local INVISIBLE = look(255, 255, 255, nil, 1)
local NEGRO = look(22, 20, 34)
local BLANCO = look(236, 236, 246)
local ROSA = look(240, 70, 190, NEON)
local CIAN = look(50, 210, 240, NEON)
local AMARILLO = look(250, 205, 60, NEON)
local MORADO = look(140, 80, 240, NEON)
local VERDE = look(90, 230, 110, NEON)
local ROJO = look(240, 60, 80, NEON)
-- El mismo color más apagado: las piezas grandes de neón deslumbran.
local function dim(source: Look, factor: number, material: Enum.Material?): Look
	local c = source.color
	return {
		color = Color3.new(c.R * factor, c.G * factor, c.B * factor),
		material = material or source.material,
		transparency = source.transparency,
	}
end
local NEONES = { ROSA, CIAN, AMARILLO, MORADO, VERDE }

----------------------------------------------------------------------------------------------
-- 2. Funciones para fabricar piezas
----------------------------------------------------------------------------------------------

type Piece = {
	name: string,
	size: Vector3,
	position: Vector3,
	look: Look,
	kind: string, -- Solid (choca), Deco (adorno), Ghost (no choca, se mueve), Spawn, Zone, Buff
	shape: string, -- Block, Pole, Ball, Wedge
	yaw: number, -- giro en grados
	pitch: number, -- inclinación en grados
	text: string?,
	face: Enum.NormalId?,
	light: number?,
	tag: string?,
	attributes: { [string]: any }?,
}

local pieces: { Piece } = {}

local function add(
	name: string,
	size: Vector3,
	position: Vector3,
	appearance: Look,
	kind: string?
): Piece
	local piece: Piece = {
		name = name,
		size = size,
		position = position + Vector3.new(CENTER_X, 0, 0),
		look = appearance,
		kind = kind or "Solid",
		shape = "Block",
		yaw = 0,
		pitch = 0,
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
	appearance: Look,
	kind: string?
): Piece
	return add(
		name,
		Vector3.new(math.abs(x2 - x1), math.abs(y2 - y1), math.abs(z2 - z1)),
		Vector3.new((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2),
		appearance,
		kind
	)
end

-- Cilindro de pie.
local function pole(
	name: string,
	diameter: number,
	x: number,
	y1: number,
	y2: number,
	z: number,
	appearance: Look,
	kind: string?
): Piece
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

local function ball(
	name: string,
	diameter: number,
	x: number,
	y: number,
	z: number,
	appearance: Look,
	kind: string?
): Piece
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

-- Pieza que se mueve (la mueve ObstacleController en cada cliente).
local function moving(piece: Piece, attributes: { [string]: any }): Piece
	piece.tag = "Obstacle"
	piece.attributes = attributes
	return piece
end

local function spawnAt(x: number, y: number, z: number)
	box("Spawn", x - 2, x + 2, y, y + 1, z - 2, z + 2, INVISIBLE, "Spawn")
end

local function buffAt(x: number, y: number, z: number)
	box("BuffSpawn", x - 1, x + 1, y + 1, y + 3, z - 1, z + 1, INVISIBLE, "Buff")
end

type Plan = { id: string, version: string, fallY: number, fallReturn: Vector3, pieces: { Piece } }
local plans: { Plan } = {}

local function finish(id: string, version: string, fallY: number, fallReturn: Vector3)
	table.insert(plans, {
		id = id,
		version = version,
		fallY = fallY,
		fallReturn = fallReturn + Vector3.new(CENTER_X, 0, 0),
		pieces = pieces,
	})
	pieces = {}
end

----------------------------------------------------------------------------------------------
-- 3. Dentro del arcade: pista de 360 de largo por 70 de ancho entre las dos zonas
----------------------------------------------------------------------------------------------

do
	local PISO = look(38, 33, 62)
	local PISO_CLARO = look(54, 46, 88)
	local PARED = look(28, 24, 48)
	local PLASTICO = look(66, 56, 108)
	local AZUL = look(44, 110, 190)
	local NARANJA = look(214, 126, 44)
	local HALF = 35 -- medio ancho de la pista
	local LARGO = 180 -- del centro al borde de cada zona
	local FONDO = 24 -- fondo de cada zona
	local PIT = -26 -- fondo de los hoyos

	-- Piso firme con borde de neón y líneas de cuadrícula.
	local function floor(
		x1: number,
		x2: number,
		z1: number,
		z2: number,
		appearance: Look,
		edge: Look
	)
		box("Piso", x1, x2, -3, 1, z1, z2, appearance)
		box("Borde", x1, x1 + 0.5, 0.96, 1.08, z1, z2, edge, "Deco")
		box("Borde", x2 - 0.5, x2, 0.96, 1.08, z1, z2, edge, "Deco")
	end
	local function grid(x1: number, x2: number)
		for x = x1 + 10, x2 - 5, 10 do
			box("Linea", x - 0.12, x + 0.12, 0.96, 1.04, -HALF, HALF, PISO_CLARO, "Deco")
		end
		for z = -25, 25, 10 do
			box("Linea", x1, x2, 0.96, 1.04, z - 0.12, z + 0.12, PISO_CLARO, "Deco")
		end
	end

	floor(-LARGO - FONDO, -LARGO, -HALF, HALF, AZUL, CIAN)
	floor(LARGO, LARGO + FONDO, -HALF, HALF, NARANJA, AMARILLO)
	floor(-LARGO, -70, -HALF, HALF, PISO, ROSA)
	floor(-10, 10, -HALF, HALF, PISO, CIAN)
	floor(70, LARGO, -HALF, HALF, PISO, ROSA)
	grid(-LARGO, -70)
	grid(70, LARGO)
	box("ZonaA", -LARGO - FONDO, -LARGO, 1, 13, -HALF, HALF, INVISIBLE, "Zone")
	box("ZonaB", LARGO, LARGO + FONDO, 1, 13, -HALF, HALF, INVISIBLE, "Zone")

	-- Paredes bajas (dejan ver) con una barrera invisible encima para que nadie salga volando.
	local END = LARGO + FONDO
	for _, side in { -1, 1 } do
		box("Pared", -END - 2, END + 2, PIT, 7, side * HALF, side * (HALF + 2), PARED)
		box(
			"Neon",
			-END,
			END,
			6.6,
			7.3,
			side * HALF,
			side * (HALF + 0.6),
			if side < 0 then CIAN else ROSA,
			"Deco"
		)
		box(
			"Barrera",
			-END - 2,
			END + 2,
			7,
			40,
			side * HALF,
			side * (HALF + 2),
			INVISIBLE,
			"Barrier"
		)
		box("Pared", side * END, side * (END + 2), PIT, 7, -HALF, HALF, PARED)
		box("Barrera", side * END, side * (END + 2), 7, 40, -HALF, HALF, INVISIBLE, "Barrier")
	end

	-- Fondo de los hoyos: circuito de luz.
	for _, side in { -1, 1 } do
		box("Fondo", side * 10, side * 70, PIT, PIT + 1, -HALF, HALF, NEGRO, "Deco")
		for index = 0, 5 do
			local x = side * (15 + index * 10)
			box("Circuito", x - 0.3, x + 0.3, PIT + 1, PIT + 1.2, -HALF, HALF, MORADO, "Deco")
		end
		for z = -30, 30, 12 do
			box(
				"Circuito",
				side * 10,
				side * 70,
				PIT + 1,
				PIT + 1.2,
				z - 0.3,
				z + 0.3,
				CIAN,
				"Deco"
			)
		end
	end

	-- Maquinita de arcade: sirve para taparse. `turn` = hacia dónde mira (1 = este, -1 = oeste).
	local function cabinet(x: number, z: number, turn: number, neon: Look)
		box("Maquinita", x - 2.5, x + 2.5, 1, 10, z - 3, z + 3, PLASTICO)
		local side = dim(neon, 0.5, Enum.Material.SmoothPlastic)
		for _, edge in { -3, 3 } do
			box(
				"MaquinitaLado",
				x - 2.7,
				x + 2.7,
				1,
				10.4,
				z + edge - 0.2,
				z + edge + 0.2,
				side,
				"Deco"
			)
			local rim = x + turn * 2.75
			box(
				"MaquinitaFilo",
				rim - 0.12,
				rim + 0.12,
				1,
				10.4,
				z + edge - 0.22,
				z + edge + 0.22,
				neon,
				"Deco"
			)
		end
		local front = x + turn * 2.55
		box("Pantalla", front - 0.1, front + 0.1, 5.2, 8.4, z - 2.3, z + 2.3, NEGRO, "Deco")
		box("Pantalla", front - 0.16, front + 0.16, 6.2, 6.8, z - 1.6, z + 0.4, neon, "Deco")
		box("Pantalla", front - 0.16, front + 0.16, 7.2, 7.8, z - 0.2, z + 1.6, AMARILLO, "Deco")
		box("Tablero", x + turn * 2.5, x + turn * 4, 3.6, 4.2, z - 2.6, z + 2.6, PARED, "Deco")
		ball("Palanca", 0.9, x + turn * 3.4, 4.9, z - 1.3, ROJO)
		ball("Boton", 0.7, x + turn * 3.4, 4.3, z + 0.6, CIAN)
		ball("Boton", 0.7, x + turn * 3.4, 4.3, z + 1.6, VERDE)
	end
	for side = -1, 1, 2 do
		cabinet(side * 164, -20, side, ROSA)
		cabinet(side * 164, 20, side, CIAN)
		cabinet(side * 156, 0, side, MORADO)
		cabinet(side * 79, -14, side, VERDE)
		cabinet(side * 79, 14, side, AMARILLO)
	end

	-- Tramo 1 (oeste): barras que giran. Se saltan o se rodean.
	local function spinner(
		x: number,
		z: number,
		length: number,
		speed: number,
		phase: number,
		neon: Look
	)
		pole("Eje", 3, x, 1, 5, z, PLASTICO)
		pole("EjeLuz", 3.3, x, 4.9, 5.3, z, neon, "Deco")
		local pivot = Vector3.new(x + CENTER_X, 2.6, z)
		local function attributes(knock: number): { [string]: any }
			return { Kind = "Spin", Pivot = pivot, Speed = speed, Phase = phase, Knock = knock }
		end
		moving(
			box("Barra", x - length / 2, x + length / 2, 1.9, 3.3, z - 0.8, z + 0.8, neon, "Ghost"),
			attributes(46)
		)
		for _, tip in { -1, 1 } do
			local tipX = x + tip * length / 2
			moving(
				box("Punta", tipX - 0.7, tipX + 0.7, 1.7, 3.5, z - 1, z + 1, BLANCO, "Ghost"),
				attributes(0)
			)
		end
	end
	spinner(-134, -22, 22, 1.5, 0, ROSA)
	spinner(-134, 0, 22, -1.5, 0.8, CIAN)
	spinner(-134, 22, 22, 1.5, 1.6, ROSA)
	spinner(-105, -11, 23, -1.9, 0.4, AMARILLO)
	spinner(-105, 11, 23, 1.9, 1.2, AMARILLO)

	-- Tramos 2 y 3: hoyo con tres caminos. Puente seguro (lejos del centro), pisos que se
	-- apagan (centro) y botones para saltar (el otro lado).
	local function pit(side: number, safe: number)
		local x1, x2 = side * 10, side * 70
		box("Puente", x1, x2, -1, 1, safe * 25, safe * 34, PLASTICO)
		box("PuenteBorde", x1, x2, 0.96, 1.1, safe * 25, safe * 25.5, VERDE, "Deco")
		box("PuenteBorde", x1, x2, 0.96, 1.1, safe * 33.5, safe * 34, VERDE, "Deco")
		for _, x in { 28, 52 } do
			box("Escalon", side * x - 2, side * x + 2, 1, 3.6, safe * 25, safe * 34, MORADO)
		end
		for column = 0, 5 do
			for row = -1, 1 do
				local x, z = side * (15 + column * 10), row * 12
				local neon = NEONES[(column + row + 5) % #NEONES + 1]
				local tile =
					box("PisoLuz", x - 4.7, x + 4.7, 0, 1, z - 5.6, z + 5.6, dim(neon, 0.45))
				moving(tile, {
					Kind = "Blink",
					Period = 6,
					OnFraction = 0.66,
					Phase = ((column * 0.19) + (row + 1) * 0.31) % 1,
					Unsafe = true,
				})
			end
		end
		for index = 0, 3 do
			local x = side * (18 + index * 14.7)
			pole("BotonBase", 9, x, -2, 0.4, -safe * 28, NEGRO)
			pole("BotonSalto", 7.6, x, 0.4, 1, -safe * 28, NEONES[index + 1])
		end
	end
	pit(-1, -1)
	pit(1, 1)

	-- Centro: palanca gigante.
	pole("BasePalanca", 11, 0, 1, 2.6, 0, PLASTICO)
	pole("BaseLuz", 11.4, 0, 2.4, 2.8, 0, CIAN, "Deco")
	pole("Palo", 2.4, 0, 2.6, 17, 0, look(170, 172, 190, Enum.Material.Metal))
	local knob = ball("Bola", 9, 0, 20, 0, ROJO)
	knob.light = 40

	-- Tramo 4 (este): bloques que van y vienen, con ojos.
	local function pusher(x: number, period: number, phase: number, neon: Look)
		local offset = Vector3.new(0, 0, 21)
		local function attributes(knock: number): { [string]: any }
			return { Kind = "Slide", Offset = offset, Period = period, Phase = phase, Knock = knock }
		end
		moving(
			box("Bloque", x - 2.5, x + 2.5, 1.2, 7.2, -6, 6, dim(neon, 0.55), "Ghost"),
			attributes(40)
		)
		for _, sideX in { -1, 1 } do
			for _, eyeZ in { -2.6, 2.6 } do
				local eyeX = x + sideX * 2.55
				moving(
					box(
						"Ojo",
						eyeX - 0.1,
						eyeX + 0.1,
						3.8,
						6,
						eyeZ - 1.1,
						eyeZ + 1.1,
						BLANCO,
						"Ghost"
					),
					attributes(0)
				)
				moving(
					box(
						"Pupila",
						eyeX - 0.2,
						eyeX + 0.2,
						4,
						5,
						eyeZ - 0.5,
						eyeZ + 0.5,
						NEGRO,
						"Ghost"
					),
					attributes(0)
				)
			end
		end
		box("Riel", x - 0.4, x + 0.4, 0.96, 1.08, -28, 28, neon, "Deco")
	end
	pusher(96, 4.4, 0, VERDE)
	pusher(110, 3.8, 0.3, ROSA)
	pusher(124, 4.2, 0.6, CIAN)
	pusher(138, 3.6, 0.15, AMARILLO)

	-- Arcos de luz para ubicarse.
	for index, x in { -180, -90, 0, 90, 180 } do
		local neon = if x == -180 then CIAN elseif x == 180 then AMARILLO else NEONES[index]
		for _, side in { -1, 1 } do
			box("Arco", x - 0.35, x + 0.35, 7, 27, side * 36.2, side * 37, neon, "Deco")
		end
		local top = box("Arco", x - 0.35, x + 0.35, 26.4, 27.2, -37, 37, neon, "Deco")
		top.light = 45
	end
	for _, side in { -1, 1 } do
		local board = box("Letrero", side * 203.4, side * 204, 12, 24, -24, 24, NEGRO, "Deco")
		board.text = if side < 0 then "ZONA AZUL" else "ZONA NARANJA"
		board.face = if side < 0 then Enum.NormalId.Right else Enum.NormalId.Left
	end

	-- Dibujos de pixeles gigantes a los lados (hechos por nosotros).
	local ART = {
		{ "0110110", "1111111", "1111111", "0111110", "0011100", "0001000" }, -- corazón
		{ "0001000", "0011100", "1111111", "0111110", "0110110", "1100011" }, -- estrella
		{ "0011100", "0111110", "1101011", "1111111", "0100010", "1000001" }, -- bicho
		{ "0011100", "0111110", "0110110", "0110110", "0111110", "0011100" }, -- moneda
	}
	for index = 0, 7 do
		for _, side in { -1, 1 } do
			local art = ART[(index + (if side > 0 then 2 else 0)) % #ART + 1]
			local neon = NEONES[(index + (if side > 0 then 1 else 0)) % #NEONES + 1]
			local centerX = -175 + index * 50
			for row, text in art do
				-- Los pixeles seguidos se unen en una sola pieza.
				local column = 1
				while column <= #text do
					local last = column
					if string.sub(text, column, column) == "1" then
						while string.sub(text, last + 1, last + 1) == "1" do
							last += 1
						end
						local y = 34 - row * 2.6
						box(
							"Pixel",
							centerX + (column - 4.5) * 2.6,
							centerX + (last - 3.5) * 2.6,
							y,
							y + 2.4,
							side * 50,
							side * 51,
							dim(neon, 0.55),
							"Deco"
						)
					end
					column = last + 1
				end
			end
		end
	end

	-- Apariciones: 6 en las zonas y 10 en los pisos firmes de la franja.
	for _, z in { -20, 0, 20 } do
		spawnAt(-192, 1, z)
		spawnAt(192, 1, z)
	end
	for _, spot in
		{
			{ -90, -27 },
			{ -90, 0 },
			{ -90, 27 },
			{ 0, -22 },
			{ 0, 22 },
			{ 86, -27 },
			{ 86, 0 },
			{ 86, 27 },
			{ 148, -28 },
			{ -150, 28 },
		}
	do
		spawnAt(spot[1], 1, spot[2])
	end
	for _, spot in
		{
			{ -146, -12 },
			{ -88, 7 },
			{ 0, -12 },
			{ 0, 12 },
			{ 88, -7 },
			{ 146, 12 },
			{ -40, -29.5 },
			{ 40, 29.5 },
		}
	do
		buffAt(spot[1], 1, spot[2])
	end
	finish("Arcade", "arcade-1", -8, Vector3.new(0, 6, 20))
end

----------------------------------------------------------------------------------------------
-- 4. Planeta Esmeralda: islas unidas por puentes y géiseres
----------------------------------------------------------------------------------------------

do
	local PASTO = look(52, 104, 190, Enum.Material.Grass)
	local PASTO_CLARO = look(76, 136, 214, Enum.Material.Grass)
	local ROCA = look(124, 104, 122, Enum.Material.Slate)
	local ROCA_CLARA = look(152, 130, 142, Enum.Material.Slate)
	local AGUA = look(44, 172, 146, Enum.Material.Glass, 0.12)
	local MARFIL = look(224, 216, 236)
	local LILA = look(166, 148, 206)
	local TRONCO = look(196, 176, 160, Enum.Material.Wood)
	local COPA = look(36, 120, 132, Enum.Material.Grass)
	local COPA_CLARA = look(58, 156, 150, Enum.Material.Grass)
	local CRISTAL = look(96, 255, 170, NEON)
	local ESPUMA = look(206, 255, 240, nil, 0.35)
	local PIEDRA = look(206, 198, 214, Enum.Material.Slate)

	type Island = { x: number, z: number, r: number }
	local islands: { [string]: Island } = {
		C = { x = 0, z = 0, r = 38 },
		NO = { x = -84, z = -66, r = 33 },
		NE = { x = 84, z = -66, r = 33 },
		SO = { x = -84, z = 66, r = 33 },
		SE = { x = 84, z = 66, r = 33 },
		N = { x = 0, z = -88, r = 21 },
		S = { x = 0, z = 88, r = 21 },
		O = { x = -106, z = 0, r = 19 },
		E = { x = 106, z = 0, r = 19 },
	}

	local function rockyIsland(x: number, z: number, r: number, kind: string)
		pole("Pasto", r * 2, x, -1, 1, z, PASTO, kind)
		pole("Roca", r * 2 - 1.6, x, -5, -1, z, ROCA_CLARA, kind)
		pole("Roca", r * 2 - 5, x, -14, -5, z, ROCA, kind)
	end
	for _, island in islands do
		rockyIsland(island.x, island.z, island.r, "Solid")
		pole("PastoClaro", island.r * 1.25, island.x, 0.98, 1.06, island.z, PASTO_CLARO, "Deco")
	end

	box("Agua", -600, 600, -7, -5, -600, 600, AGUA, "Deco")
	box("FondoAgua", -600, 600, -16, -15, -600, 600, look(18, 92, 90), "Deco")

	-- Unitario de una isla a otra.
	local function between(a: Island, b: Island): (number, number, number)
		local dx, dz = b.x - a.x, b.z - a.z
		local distance = math.sqrt(dx * dx + dz * dz)
		return dx / distance, dz / distance, distance
	end

	local function bridge(from: string, to: string)
		local a, b = islands[from], islands[to]
		local ux, uz, distance = between(a, b)
		local start, stop = a.r - 2.5, distance - b.r + 2.5
		local length, middle = stop - start, (start + stop) / 2
		local x, z = a.x + ux * middle, a.z + uz * middle
		local yaw = math.deg(math.atan2(ux, uz))
		local deck = add("Puente", Vector3.new(14, 1, length), Vector3.new(x, 0.62, z), PIEDRA)
		deck.yaw = yaw
		for _, side in { -1, 1 } do
			local edgeX, edgeZ = x + uz * side * 6.8, z - ux * side * 6.8
			local rail = add(
				"Barandal",
				Vector3.new(0.6, 0.5, length - 4),
				Vector3.new(edgeX, 1.3, edgeZ),
				CRISTAL,
				"Deco"
			)
			rail.yaw = yaw
		end
	end
	for _, pair in
		{
			{ "NO", "N" },
			{ "N", "NE" },
			{ "SO", "S" },
			{ "S", "SE" },
			{ "NO", "O" },
			{ "O", "SO" },
			{ "NE", "E" },
			{ "E", "SE" },
			{ "C", "NO" },
			{ "C", "SE" },
			{ "C", "N" },
			{ "C", "S" },
		}
	do
		bridge(pair[1], pair[2])
	end

	-- Géiser: te lanza de una isla al centro de la otra.
	local FLIGHT = 1.15
	local function geyser(from: string, to: string)
		local a, b = islands[from], islands[to]
		local ux, uz, distance = between(a, b)
		local x, z = a.x + ux * (a.r - 7), a.z + uz * (a.r - 7)
		local landing = distance - b.r + 13 -- 13 studs adentro de la orilla, lejos de su géiser
		-- El de regreso está en la misma línea: se cae a un lado para no salir disparado otra vez.
		local side = 8
		pole("GeiserAro", 11, x, 0.98, 1.3, z, ROCA_CLARA, "Deco")
		local pad = pole("Geiser", 8, x, 1, 1.4, z, ESPUMA, "Deco")
		pad.look = look(80, 190, 160, NEON)
		pad.tag = "Launcher"
		pad.attributes = {
			Target = Vector3.new(
				CENTER_X + a.x + ux * landing + uz * side,
				4.3,
				a.z + uz * landing - ux * side
			),
			Flight = FLIGHT,
		}
		pole("Chorro", 3, x, 1.4, 11, z, look(110, 200, 180, NEON, 0.6), "Deco")
		pole("Chorro", 5, x, 1.4, 5, z, look(110, 200, 180, NEON, 0.75), "Deco")
	end
	for _, pair in
		{
			{ "C", "NE" },
			{ "NE", "C" },
			{ "C", "SO" },
			{ "SO", "C" },
			{ "C", "O" },
			{ "O", "C" },
			{ "C", "E" },
			{ "E", "C" },
		}
	do
		geyser(pair[1], pair[2])
	end

	-- Árbol alto de copas redondas.
	local function tree(x: number, y: number, z: number, height: number)
		pole("Tronco", 1.8, x, y, y + height, z, TRONCO)
		ball("Copa", height * 0.62, x, y + height + 1.5, z, COPA)
		ball("Copa", height * 0.34, x + height * 0.26, y + height * 0.72, z + 1.5, COPA_CLARA)
	end
	-- Casa cápsula: domo con anillo de luz, puerta y antena en espiral.
	local function house(
		x: number,
		z: number,
		diameter: number,
		lookX: number,
		lookZ: number,
		shell: Look
	)
		pole("CasaBase", diameter, x, 1, 3, z, LILA)
		ball("Casa", diameter - 0.6, x, 3, z, shell, "Solid")
		pole("CasaLuz", diameter + 0.4, x, 2.8, 3.2, z, CRISTAL, "Deco")
		local length = math.sqrt(lookX * lookX + lookZ * lookZ)
		local ux, uz = lookX / length, lookZ / length
		local door = add(
			"Puerta",
			Vector3.new(diameter * 0.3, 5, 1.2),
			Vector3.new(x + ux * diameter * 0.47, 3.5, z + uz * diameter * 0.47),
			NEGRO,
			"Deco"
		)
		door.yaw = math.deg(math.atan2(ux, uz))
		local top = 3 + diameter / 2
		pole("Antena", 0.6, x, top - 1, top + 5, z, MARFIL, "Deco")
		for step = 1, 3 do
			pole(
				"AntenaAro",
				3 - step * 0.7,
				x,
				top + step * 1.4,
				top + step * 1.4 + 0.35,
				z,
				CRISTAL,
				"Deco"
			)
		end
	end
	local function crystal(x: number, y: number, z: number, height: number)
		for index, lean in { -16, 6, 22 } do
			local tall = height * (1.15 - index * 0.22)
			local shard = add(
				"Cristal",
				Vector3.new(height * 0.2, tall, height * 0.2),
				Vector3.new(x + (index - 2) * height * 0.2, y + tall * 0.42, z),
				CRISTAL,
				"Deco"
			)
			shard.pitch = lean
			shard.yaw = index * 55
		end
	end
	local function rock(x: number, z: number, diameter: number)
		ball("Piedra", diameter, x, 1 + diameter * 0.15, z, ROCA_CLARA, "Solid")
	end

	-- Centro: aldea alrededor de un cristal grande.
	pole("Pedestal", 9, 0, 1, 2.6, 0, PIEDRA)
	crystal(0, 2.6, 0, 13)
	local glow = ball("LuzCristal", 2, 0, 8, 0, CRISTAL)
	glow.light = 45
	house(9.5, -22, 12, -0.4, 1, MARFIL)
	house(-9.5, 22, 12, 0.4, -1, MARFIL)
	house(-23, 11, 9, 1, -0.4, LILA)
	house(23, -11, 9, -1, 0.4, LILA)

	-- Noreste y suroeste: mirador de roca con rampa; también se baja saltando.
	local function lookout(centerX: number, centerZ: number, side: number)
		local x, z = centerX + side * 11, centerZ - 9 * side
		pole("Mirador", 22, x, 1, 10, z, ROCA)
		pole("MiradorPasto", 22.6, x, 9.6, 10.4, z, PASTO_CLARO)
		-- La rampa sube hacia el mirador por el lado libre de la isla.
		local ramp =
			add("Rampa", Vector3.new(10, 9.4, 22), Vector3.new(x, 5.7, z + side * 20), ROCA_CLARA)
		ramp.shape = "Wedge"
		ramp.yaw = if side > 0 then 180 else 0
		tree(x + side * 5, 10.4, z - side * 4, 13)
		buffAt(x, 10.4, z)
		crystal(x - side * 7, 10.4, z - side * 3, 5)
	end
	lookout(84, -66, 1)
	lookout(-84, 66, -1)

	-- Noroeste y sureste: arboledas con una casa.
	house(-98, -80, 14, 1, 1, MARFIL)
	house(98, 80, 14, -1, -1, MARFIL)
	for _, spot in
		{
			{ -104, -58, 17 },
			{ -78, -90, 15 },
			{ -66, -78, 19 },
			{ 104, 58, 17 },
			{ 78, 90, 15 },
			{ 66, 78, 19 },
		}
	do
		tree(spot[1], 1, spot[2], spot[3])
	end
	-- Islas chicas
	tree(-9, 1, -98, 18)
	rock(10, -98, 7)
	tree(9, 1, 98, 18)
	rock(-10, 98, 7)
	tree(-116, 1, 7, 16)
	rock(-114, -8, 6)
	tree(116, 1, -7, 16)
	rock(114, 8, 6)
	for _, spot in
		{
			{ -72, -48, 5 },
			{ 72, 48, 5 },
			{ 60, -80, 5 },
			{ -60, 80, 5 },
			{ -28, -20, 4 },
			{ 28, 20, 4 },
		}
	do
		crystal(spot[1], 1, spot[2], spot[3])
	end
	tree(108, 1, -80, 16)
	tree(-108, 1, 80, 16)

	-- Paisaje lejano: islotes, agujas de roca y dos lunas. No se puede llegar.
	for index = 0, 15 do
		local angle = index / 16 * 2 * math.pi + (index % 3) * 0.09
		local radius = 200 + (index * 53) % 150
		local x, z = math.cos(angle) * radius, math.sin(angle) * radius
		local r = 14 + (index * 7) % 14
		if z > 100 and math.abs(x) < 130 then
			continue -- ahí flota el lobby
		end
		if index % 2 == 0 then
			rockyIsland(x, z, r, "Deco")
			pole("Tronco", 2.4, x, 1, 22, z, TRONCO, "Deco")
			ball("Copa", 15, x, 25, z, COPA)
			ball("Copa", 9, x + 6, 18, z + 3, COPA_CLARA)
		else
			local tall = 34 + (index * 11) % 40
			pole("Aguja", r, x, -8, tall, z, ROCA, "Deco")
			pole("Aguja", r * 1.5, x + 4, -8, tall * 0.5, z + 5, ROCA_CLARA, "Deco")
			pole("AgujaPasto", r + 1.5, x, tall, tall + 2, z, PASTO, "Deco")
		end
	end
	ball("Luna", 90, -330, 230, -480, look(226, 255, 240, NEON, 0.15))
	ball("Luna", 44, -230, 290, -500, look(255, 226, 250, NEON, 0.15))

	for _, spot in
		{
			{ 0, -31 },
			{ 0, 31 },
			{ -16, -14 },
			{ 16, 14 }, -- centro
			{ -84, -56 },
			{ -64, -60 },
			{ 84, 56 },
			{ 64, 60 }, -- noroeste y sureste
			{ 78, -44 },
			{ 66, -72 },
			{ -78, 44 },
			{ -66, 72 }, -- noreste y suroeste
			{ 0, -88 },
			{ 0, 88 },
			{ -104, 0 },
			{ 104, 0 }, -- islas chicas
		}
	do
		spawnAt(spot[1], 1, spot[2])
	end
	for _, spot in { { 13, 3 }, { -13, -3 }, { -84, -72 }, { 84, 72 }, { 4, -80 }, { -4, 80 } } do
		buffAt(spot[1], 1, spot[2])
	end
	finish("Esmeralda", "esmeralda-1", -1.5, Vector3.new(16, 6, 14))
end

----------------------------------------------------------------------------------------------
-- 5. Revisiones y construcción
----------------------------------------------------------------------------------------------

local function rotationOf(piece: Piece): CFrame
	return CFrame.Angles(0, math.rad(piece.yaw), 0) * CFrame.Angles(math.rad(piece.pitch), 0, 0)
end

-- Una aparición no puede quedar dentro de una pieza sólida ni en el aire.
local function checkSpots(plan: Plan)
	assert(#plan.pieces <= MAX_PIECES, `{plan.id}: demasiadas piezas ({#plan.pieces})`)
	for _, spot in plan.pieces do
		if spot.kind ~= "Spawn" and spot.kind ~= "Buff" then
			continue
		end
		local floorY = spot.position.Y - spot.size.Y / 2 - (if spot.kind == "Buff" then 1 else 0)
		local hasFloor = false
		for _, piece in plan.pieces do
			if piece.kind ~= "Solid" then
				continue
			end
			local p = (CFrame.new(piece.position) * rotationOf(piece)):PointToObjectSpace(
				spot.position
			)
			local top = piece.position.Y + piece.size.Y / 2
			local bottom = piece.position.Y - piece.size.Y / 2
			local round = piece.shape == "Pole" or piece.shape == "Ball"
			local function over(margin: number): boolean
				if round then
					return Vector3.new(p.X, 0, p.Z).Magnitude <= piece.size.X / 2 + margin
				end
				return math.abs(p.X) <= piece.size.X / 2 + margin
					and math.abs(p.Z) <= piece.size.Z / 2 + margin
			end
			if math.abs(top - floorY) < 0.3 and over(0) then
				hasFloor = true
			elseif top > floorY + 0.3 and bottom < floorY + 6 and over(2) then
				error(`{plan.id}: {spot.kind} en {spot.position} choca con {piece.name}`)
			end
		end
		assert(hasFloor, `{plan.id}: {spot.kind} en {spot.position} no tiene piso`)
	end
end

local function build(piece: Piece): BasePart
	local part: BasePart
	local size = piece.size
	local rotation = rotationOf(piece)
	if piece.shape == "Wedge" then
		part = Instance.new("WedgePart")
	else
		local basic = Instance.new("Part")
		if piece.shape == "Pole" then
			basic.Shape = Enum.PartType.Cylinder
			-- El eje largo del cilindro es X: se gira para ponerlo de pie.
			size = Vector3.new(size.Y, size.X, size.Z)
			rotation *= CFrame.Angles(0, 0, math.rad(90))
		elseif piece.shape == "Ball" then
			basic.Shape = Enum.PartType.Ball
		end
		basic.TopSurface = Enum.SurfaceType.Smooth
		basic.BottomSurface = Enum.SurfaceType.Smooth
		part = basic
	end
	part.Name = piece.name
	part.Anchored = true
	part.Size = size
	part.CFrame = CFrame.new(piece.position) * rotation
	part.Color = piece.look.color
	part.Material = piece.look.material
	part.Transparency = piece.look.transparency
	part.CanTouch = false -- nada del mapa usa eventos de contacto
	if piece.kind ~= "Solid" then
		part.CanCollide = piece.kind == "Barrier"
		part.CanQuery = false
		part.CastShadow = false
	end
	if piece.look.material == NEON then
		part.CastShadow = false
	end
	if piece.kind == "Buff" then
		CollectionService:AddTag(part, "BuffSpawn")
	end
	if piece.tag then
		CollectionService:AddTag(part, piece.tag)
	end
	for name, value in piece.attributes or {} do
		part:SetAttribute(name, value)
	end
	if piece.light then
		local light = Instance.new("PointLight")
		light.Range = piece.light
		light.Brightness = 1.2
		light.Color = piece.look.color
		light.Shadows = false
		light.Parent = part
	end
	if piece.text then
		local gui = Instance.new("SurfaceGui")
		gui.Face = piece.face or Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 20
		gui.LightInfluence = 0
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.Font = Enum.Font.GothamBlack
		label.TextColor3 = Color3.fromRGB(255, 240, 160)
		label.Text = piece.text
		label.Parent = gui
		gui.Parent = part
	end
	return part
end

for _, plan in plans do
	checkSpots(plan)
end

local storage = ServerStorage:FindFirstChild("Mapas")
if not storage then
	storage = Instance.new("Folder")
	storage.Name = "Mapas"
	storage.Parent = ServerStorage
end

local summary: { string } = {}
for _, plan in plans do
	local model = Instance.new("Model")
	model.Name = plan.id
	local folders: { [string]: Folder } = {}
	for kind, name in { Spawn = "Spawns", Zone = "Zonas", Buff = "BuffSpawns" } do
		local folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = model
		folders[kind] = folder
	end
	for _, piece in plan.pieces do
		build(piece).Parent = folders[piece.kind] or model
	end
	model:SetAttribute("MapId", plan.id)
	model:SetAttribute("Version", plan.version)
	model:SetAttribute("FallY", plan.fallY)
	model:SetAttribute("FallReturn", plan.fallReturn)

	-- Si ese mapa está puesto en Workspace se cambia ahí mismo; si no, va a la reserva.
	local placed = Workspace:FindFirstChild("Mapa")
	local parent: Instance = storage :: Folder
	local old = parent:FindFirstChild(plan.id)
	if placed and placed:GetAttribute("MapId") == plan.id then
		old = placed
		parent = Workspace
		model.Name = "Mapa"
	end
	if old then
		old:Destroy()
	end
	model.Parent = parent
	table.insert(summary, `{plan.id} ({plan.version}): {#plan.pieces} piezas`)
end

local text = "Mapas construidos: " .. table.concat(summary, ", ")
print(text)
return text
