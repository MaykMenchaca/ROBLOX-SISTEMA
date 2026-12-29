--!strict
-- Íconos dibujados solo con Frames, UICorner y UIStroke (sin imágenes externas).
-- Módulo de apoyo del cliente: solo dibuja. Cada función devuelve un cuadro cuadrado
-- (Size 1×1 centrado); quien lo usa cambia su Position, Size o AnchorPoint.

local UiTheme = require(script.Parent.UiTheme)

local Colors = UiTheme.Colors

local UiIcons = {}

-- Colores de los íconos de habilidad (RGB).
local WATER = Color3.fromRGB(70, 200, 255)
local BAT = Color3.fromRGB(255, 70, 170) -- los colores del bate que llevas en la mano
local BAT_LIGHT = Color3.fromRGB(255, 190, 230)
local ROAR = Color3.fromRGB(255, 150, 50)
local LIFE_RED = Color3.fromRGB(235, 60, 70)

-- Cuadro cuadrado transparente donde se dibuja el ícono.
local function holder(name: string): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	UiTheme.aspect(frame, 1)
	return frame
end

-- Una pieza del dibujo: centro y tamaño en fracciones del cuadro.
local function piece(
	parent: Instance,
	name: string,
	color: Color3,
	center: Vector2,
	size: Vector2,
	radius: UDim?
): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(center.X, center.Y)
	frame.Size = UDim2.fromScale(size.X, size.Y)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	if radius then
		UiTheme.corner(frame, radius)
	end
	frame.Parent = parent
	return frame
end

local function circle(
	parent: Instance,
	name: string,
	color: Color3,
	center: Vector2,
	size: number
): Frame
	return piece(parent, name, color, center, Vector2.new(size, size), UiTheme.Radius.Round)
end

-- Moneda: círculo dorado con borde, anillo interior, marca y brillo.
function UiIcons.coin(): Frame
	local icon = holder("CoinIcon")
	local base = circle(icon, "Base", Colors.Gold, Vector2.new(0.5, 0.5), 1)
	UiTheme.stroke(base, Colors.GoldDark, 2)
	circle(icon, "Ring", UiTheme.lighten(Colors.GoldDark, 0.25), Vector2.new(0.5, 0.5), 0.72)
	circle(icon, "Inner", Colors.Gold, Vector2.new(0.5, 0.5), 0.58)
	piece(
		icon,
		"Mark",
		UiTheme.lighten(Colors.GoldDark, 0.2),
		Vector2.new(0.5, 0.5),
		Vector2.new(0.13, 0.34),
		UiTheme.Radius.Pill
	)
	local shine = circle(icon, "Shine", Colors.White, Vector2.new(0.32, 0.3), 0.2)
	shine.BackgroundTransparency = 0.3
	return icon
end

-- Bolsa de compras: asa redonda, cuerpo claro y una moneda al frente.
function UiIcons.bag(): Frame
	local icon = holder("BagIcon")
	local handle = circle(icon, "Handle", Colors.White, Vector2.new(0.5, 0.32), 0.46)
	handle.BackgroundTransparency = 1
	UiTheme.stroke(handle, Colors.White, 3) -- clara: se ve sobre los paneles oscuros
	local body = piece(
		icon,
		"Body",
		Colors.White,
		Vector2.new(0.5, 0.66),
		Vector2.new(0.84, 0.62),
		UDim.new(0.22, 0)
	)
	UiTheme.stroke(body, Colors.Outline, 3)
	UiTheme.gradient(body, Color3.new(1, 1, 1), Color3.fromRGB(215, 215, 225))
	local coin = UiIcons.coin()
	coin.Position = UDim2.fromScale(0.5, 0.68)
	coin.Size = UDim2.fromScale(0.36, 0.36)
	coin.Parent = icon
	return icon
end

-- Persona: cabeza y cuerpo redondeados. Con `zombie` lleva ojos rojos.
function UiIcons.person(color: Color3, zombie: boolean): Frame
	local icon = holder(if zombie then "ZombieIcon" else "HumanIcon")
	local body = piece(
		icon,
		"Body",
		color,
		Vector2.new(0.5, 0.78),
		Vector2.new(0.76, 0.46),
		UiTheme.Radius.Pill
	)
	UiTheme.stroke(body, Colors.Outline, 2)
	local head = circle(icon, "Head", color, Vector2.new(0.5, 0.3), 0.48)
	UiTheme.stroke(head, Colors.Outline, 2)
	local eyeColor = if zombie then Color3.fromRGB(220, 30, 30) else Colors.Outline
	circle(head, "EyeLeft", eyeColor, Vector2.new(0.33, 0.45), 0.2)
	circle(head, "EyeRight", eyeColor, Vector2.new(0.67, 0.45), 0.2)
	return icon
end

-- Gota de agua: un rombo arriba y un círculo abajo, con brillo.
local function drawWater(icon: Frame)
	local tip = piece(icon, "Tip", WATER, Vector2.new(0.5, 0.45), Vector2.new(0.42, 0.42))
	tip.Rotation = 45
	circle(icon, "Drop", WATER, Vector2.new(0.5, 0.63), 0.6)
	local shine = circle(icon, "Shine", Colors.White, Vector2.new(0.38, 0.62), 0.16)
	shine.BackgroundTransparency = 0.25
end

-- Bate inflable en diagonal, con sus franjas claras y dos líneas de movimiento.
local function drawBat(icon: Frame)
	-- Se dibuja de pie y se inclina todo junto.
	local bat = holder("Bat")
	bat.Rotation = 40
	bat.Parent = icon
	local parts = {
		{ color = BAT_LIGHT, center = Vector2.new(0.5, 0.97), size = Vector2.new(0.24, 0.1) },
		{ color = BAT_LIGHT, center = Vector2.new(0.5, 0.78), size = Vector2.new(0.13, 0.36) },
		{ color = BAT, center = Vector2.new(0.5, 0.33), size = Vector2.new(0.34, 0.72) },
	}
	-- Primero todos los bordes y encima los colores: así las uniones no muestran rayas.
	for _, info in parts do
		local border =
			piece(bat, "Border", Colors.Outline, info.center, info.size, UiTheme.Radius.Pill)
		border.Size += UDim2.fromScale(0.07, 0.07)
	end
	for _, info in parts do
		local front = piece(bat, "Front", info.color, info.center, info.size, UiTheme.Radius.Pill)
		front.ZIndex = 2
	end
	for _, y in { 0.24, 0.42 } do
		local band = piece(bat, "Band", BAT_LIGHT, Vector2.new(0.5, y), Vector2.new(0.34, 0.07))
		band.ZIndex = 3
	end
	for index, info in
		{
			{ center = Vector2.new(0.2, 0.36), width = 0.3 },
			{ center = Vector2.new(0.14, 0.54), width = 0.2 },
		}
	do
		local line = piece(
			icon,
			`Line{index}`,
			Colors.White,
			info.center,
			Vector2.new(info.width, 0.07),
			UiTheme.Radius.Pill
		)
		line.Rotation = 40
		line.BackgroundTransparency = 0.2
	end
end

-- Salto: dos flechas "^" una encima de otra.
local function drawLeap(icon: Frame)
	for index, apex in { 0.14, 0.42 } do
		local left = piece(
			icon,
			`Left{index}`,
			Colors.Zombie,
			Vector2.new(0.345, apex + 0.155),
			Vector2.new(0.46, 0.15),
			UiTheme.Radius.Pill
		)
		left.Rotation = -45
		local right = piece(
			icon,
			`Right{index}`,
			Colors.Zombie,
			Vector2.new(0.655, apex + 0.155),
			Vector2.new(0.46, 0.15),
			UiTheme.Radius.Pill
		)
		right.Rotation = 45
	end
end

-- Rugido: ondas redondas que salen del centro.
local function drawRoar(icon: Frame)
	local outer = circle(icon, "WaveOuter", ROAR, Vector2.new(0.5, 0.5), 0.96)
	outer.BackgroundTransparency = 0.65
	local middle = circle(icon, "WaveMiddle", ROAR, Vector2.new(0.5, 0.5), 0.68)
	middle.BackgroundTransparency = 0.35
	local core = circle(icon, "Core", ROAR, Vector2.new(0.5, 0.5), 0.4)
	UiTheme.stroke(core, Colors.Outline, 2)
	piece(
		core,
		"Mouth",
		Colors.Outline,
		Vector2.new(0.5, 0.6),
		Vector2.new(0.5, 0.32),
		UiTheme.Radius.Pill
	)
end

-- Mano de zombie abierta, con garras. Devuelve el ícono y la función que cambia su color.
-- Cada pieza se dibuja dos veces (borde oscuro detrás, color delante) para que las uniones
-- entre dedos y palma no muestren rayas.
function UiIcons.zombieHand(): (Frame, (color: Color3) -> ())
	local icon = holder("ZombieHand")
	local skin: { Frame } = {}
	local function part(center: Vector2, size: Vector2, rotation: number, radius: UDim)
		local border = piece(icon, "Border", Colors.Outline, center, size, radius)
		border.Size += UDim2.fromScale(0.08, 0.08)
		border.Rotation = rotation
		local front = piece(icon, "Skin", Colors.Zombie, center, size, radius)
		front.Rotation = rotation
		front.ZIndex = 2
		table.insert(skin, front)
	end

	part(Vector2.new(0.52, 0.7), Vector2.new(0.5, 0.46), 0, UDim.new(0.35, 0)) -- palma
	part(Vector2.new(0.16, 0.62), Vector2.new(0.15, 0.4), -48, UiTheme.Radius.Pill) -- pulgar
	part(Vector2.new(0.3, 0.32), Vector2.new(0.15, 0.48), -14, UiTheme.Radius.Pill)
	part(Vector2.new(0.49, 0.26), Vector2.new(0.15, 0.52), -2, UiTheme.Radius.Pill)
	part(Vector2.new(0.67, 0.31), Vector2.new(0.15, 0.48), 10, UiTheme.Radius.Pill)
	part(Vector2.new(0.84, 0.44), Vector2.new(0.14, 0.4), 24, UiTheme.Radius.Pill)

	return icon,
		function(color: Color3)
			for _, front in skin do
				front.BackgroundColor3 = color
			end
		end
end

-- Flotador salvavidas: aro blanco con 4 franjas rojas. El agujero toma el color del fondo.
-- Devuelve el ícono y la función que lo recolorea (color del ícono, color del fondo).
function UiIcons.lifeRing(): (Frame, (iconColor: Color3, backColor: Color3) -> ())
	local icon = holder("LifeRing")
	local ring = circle(icon, "Ring", Colors.White, Vector2.new(0.5, 0.5), 0.9)
	UiTheme.stroke(ring, Colors.Outline, 2)
	local bands: { Frame } = {}
	for index, angle in { 45, 135, 225, 315 } do
		local radians = math.rad(angle)
		local band = piece(
			icon,
			`Band{index}`,
			LIFE_RED,
			Vector2.new(0.5 + math.cos(radians) * 0.33, 0.5 + math.sin(radians) * 0.33),
			Vector2.new(0.2, 0.27),
			UiTheme.Radius.Small
		)
		band.Rotation = angle + 90
		table.insert(bands, band)
	end
	local hole = circle(icon, "Hole", Colors.Panel, Vector2.new(0.5, 0.5), 0.42)
	UiTheme.stroke(hole, Colors.Outline, 2)

	return icon,
		function(iconColor: Color3, backColor: Color3)
			hole.BackgroundColor3 = backColor
			local blocked = iconColor == Colors.Gray
			ring.BackgroundColor3 = if blocked then Colors.Muted else Colors.White
			for _, band in bands do
				band.BackgroundColor3 = if blocked then Colors.Gray else LIFE_RED
			end
		end
end

-- Cadena que se rompe (forcejear): dos eslabones separados con chispas en medio. Devuelve el
-- ícono y la función que lo recolorea (color del ícono, color del fondo).
function UiIcons.brokenChain(): (Frame, (iconColor: Color3, backColor: Color3) -> ())
	local icon = holder("BrokenChain")
	local links: { Frame } = {}
	local holes: { Frame } = {}
	for _, center in { Vector2.new(0.27, 0.71), Vector2.new(0.73, 0.29) } do
		local link =
			piece(icon, "Link", Colors.White, center, Vector2.new(0.56, 0.36), UiTheme.Radius.Pill)
		link.Rotation = -45
		UiTheme.stroke(link, Colors.Outline, 2)
		local hole = piece(
			link,
			"Hole",
			Colors.Panel,
			Vector2.new(0.5, 0.5),
			Vector2.new(0.6, 0.38),
			UiTheme.Radius.Pill
		)
		UiTheme.stroke(hole, Colors.Outline, 2)
		table.insert(links, link)
		table.insert(holes, hole)
	end
	for _, spark in
		{
			{ center = Vector2.new(0.3, 0.3), angle = 45 },
			{ center = Vector2.new(0.42, 0.2), angle = 75 },
			{ center = Vector2.new(0.7, 0.7), angle = 45 },
			{ center = Vector2.new(0.58, 0.8), angle = 75 },
		}
	do
		local line = piece(
			icon,
			"Spark",
			Colors.Yellow,
			spark.center,
			Vector2.new(0.2, 0.07),
			UiTheme.Radius.Pill
		)
		line.Rotation = spark.angle
		UiTheme.stroke(line, Colors.Outline, 1)
	end
	return icon,
		function(iconColor: Color3, backColor: Color3)
			for _, link in links do
				link.BackgroundColor3 = iconColor
			end
			for _, hole in holes do
				hole.BackgroundColor3 = backColor
			end
		end
end

-- Linterna de casa en diagonal: mango y cabeza amarillos, vidrio blanco y tres rayos.
function UiIcons.lamp(): Frame
	local icon = holder("LampIcon")
	-- Se dibuja de pie (la luz arriba) y se inclina todo junto.
	local lamp = holder("Lamp")
	lamp.Rotation = 40
	lamp.Parent = icon
	local parts = {
		{ color = Colors.Yellow, center = Vector2.new(0.5, 0.78), size = Vector2.new(0.25, 0.46) },
		{ color = Colors.Gray, center = Vector2.new(0.5, 0.55), size = Vector2.new(0.34, 0.12) },
		{ color = Colors.Yellow, center = Vector2.new(0.5, 0.43), size = Vector2.new(0.48, 0.18) },
		{ color = Colors.White, center = Vector2.new(0.5, 0.32), size = Vector2.new(0.54, 0.09) },
	}
	local radius = UDim.new(0, 4)
	for _, info in parts do
		local border = piece(lamp, "Border", Colors.Outline, info.center, info.size, radius)
		border.Size += UDim2.fromScale(0.07, 0.07)
	end
	for _, info in parts do
		local front = piece(lamp, "Front", info.color, info.center, info.size, radius)
		front.ZIndex = 2
	end
	local button = circle(lamp, "Button", Colors.Red, Vector2.new(0.5, 0.72), 0.12)
	button.ZIndex = 3
	for _, ray in { { x = 0.22, angle = -28 }, { x = 0.5, angle = 0 }, { x = 0.78, angle = 28 } } do
		local y = if ray.angle == 0 then 0.08 else 0.13
		local line = piece(
			lamp,
			"Ray",
			UiTheme.lighten(Colors.Yellow, 0.45),
			Vector2.new(ray.x, y),
			Vector2.new(0.08, 0.2),
			UiTheme.Radius.Pill
		)
		line.Rotation = ray.angle
	end
	return icon
end

local SKILL_DRAWERS: { [string]: (icon: Frame) -> () } = {
	Water = drawWater,
	Pusher = drawBat,
	Leap = drawLeap,
	Roar = drawRoar,
}

-- Ícono de una habilidad por su id; vacío si no se conoce.
function UiIcons.skill(id: string): Frame
	local icon = holder("SkillIcon")
	local draw = SKILL_DRAWERS[id]
	if draw then
		draw(icon)
	end
	return icon
end

return UiIcons
