--!strict
--[[
	Construye el mapa "Patio de la escuela" (subfase 4.2).
	Medidas, nombres y colores: docs/mapas/patio.md.

	Cómo usarlo: en Studio, en modo EDICIÓN (sin darle a Play), guarda antes una versión
	del lugar y ejecuta este archivo UNA vez (barra de comandos o execute_luau).
	Si se vuelve a ejecutar, rehace el patio sin duplicar nada (y borra los retoques hechos a mano dentro de Mapa).
]]

local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

assert(not RunService:IsRunning(), "Ejecuta este script en modo edición, no durante una prueba.")

local VERSION = "patio-1"

-- "Deco" es solo adorno: no choca, no la detectan los rayos y no da sombra.
-- "Spawn" y "Zona" son marcas invisibles.
type Kind = "Solid" | "Deco" | "Spawn" | "Zone"
type Shape = "Block" | "Wedge" | "Cylinder" | "Ball"

type Look = {
	color: Color3,
	material: Enum.Material,
}

local function look(r: number, g: number, b: number, material: Enum.Material): Look
	return { color = Color3.fromRGB(r, g, b), material = material }
end

local SUELO = look(150, 150, 155, Enum.Material.Concrete)
local LADRILLO = look(214, 170, 120, Enum.Material.Brick)
local AZUL_ZONA = look(90, 170, 230, Enum.Material.SmoothPlastic)
local NARANJA_ZONA = look(250, 190, 70, Enum.Material.SmoothPlastic)
local BLANCO = look(255, 255, 255, Enum.Material.SmoothPlastic)
local METAL_BLANCO = look(240, 240, 240, Enum.Material.Metal)
local ASTA_BASE = look(120, 120, 120, Enum.Material.Concrete)
local ASTA_POSTE = look(200, 200, 205, Enum.Material.Metal)
local BANDERA = look(60, 160, 90, Enum.Material.Fabric)
local BARDITA = look(200, 100, 70, Enum.Material.Brick)
local TORRE = look(60, 120, 220, Enum.Material.SmoothPlastic)
local RAMPA = look(250, 200, 40, Enum.Material.SmoothPlastic)
local TOBOGAN = look(220, 60, 60, Enum.Material.SmoothPlastic)
local COLUMPIO = look(220, 60, 60, Enum.Material.Metal)
local ASIENTO = look(40, 40, 40, Enum.Material.Plastic)
local TIENDA = look(245, 225, 170, Enum.Material.SmoothPlastic)
local TECHO = look(180, 60, 50, Enum.Material.Slate)
local VIDRIO_TIENDA = look(90, 190, 220, Enum.Material.SmoothPlastic)
local MOSTRADOR = look(140, 90, 50, Enum.Material.Wood)
local TOLDO_ROJO = look(220, 60, 60, Enum.Material.Fabric)
local TOLDO_BLANCO = look(255, 255, 255, Enum.Material.Fabric)
local PASTO = look(90, 160, 70, Enum.Material.Grass)
local SETO = look(50, 120, 55, Enum.Material.Grass)
local TRONCO = look(120, 80, 45, Enum.Material.Wood)
local COPA = look(70, 150, 60, Enum.Material.Grass)
local GRADA = look(130, 140, 160, Enum.Material.Metal)
local BANCA = look(150, 100, 55, Enum.Material.Wood)
local PATA = look(80, 80, 80, Enum.Material.Metal)
local VENTANA = look(150, 210, 240, Enum.Material.SmoothPlastic)

type Piece = {
	name: string,
	size: Vector3,
	position: Vector3,
	look: Look,
	kind: Kind,
	shape: Shape,
	rotationY: number, -- grados
}

local pieces: { Piece } = {}

local function add(
	name: string,
	size: Vector3,
	position: Vector3,
	appearance: Look,
	kind: Kind?,
	shape: Shape?,
	rotationY: number?
)
	table.insert(pieces, {
		name = name,
		size = size,
		position = position,
		look = appearance,
		kind = kind or "Solid",
		shape = shape or "Block",
		rotationY = rotationY or 0,
	})
end

-- Cilindro de pie: aquí solo se dice su grosor y su altura.
local function addPole(
	name: string,
	diameter: number,
	height: number,
	position: Vector3,
	appearance: Look,
	kind: Kind?
)
	add(name, Vector3.new(diameter, height, diameter), position, appearance, kind, "Cylinder")
end

local function addBall(name: string, diameter: number, position: Vector3, appearance: Look)
	add(name, Vector3.one * diameter, position, appearance, "Deco", "Ball")
end

-- Suelo y muros
add("Suelo", Vector3.new(116, 1, 104), Vector3.new(300, 0.5, 0), SUELO)
add("MuroN", Vector3.new(116, 16, 2), Vector3.new(300, 9, -51), LADRILLO)
add("MuroS", Vector3.new(116, 16, 2), Vector3.new(300, 9, 51), LADRILLO)
add("MuroO", Vector3.new(2, 16, 100), Vector3.new(243, 9, 0), LADRILLO)
add("MuroE", Vector3.new(2, 16, 100), Vector3.new(357, 9, 0), LADRILLO)

-- Zonas de los extremos (los pisos y líneas se ven; las zonas invisibles se usarán en la 5.2)
add("PisoZonaA", Vector3.new(16, 0.1, 100), Vector3.new(252, 1.05, 0), AZUL_ZONA, "Deco")
add("PisoZonaB", Vector3.new(16, 0.1, 100), Vector3.new(348, 1.05, 0), NARANJA_ZONA, "Deco")
add("LineaZonaA", Vector3.new(1, 0.1, 100), Vector3.new(260, 1.15, 0), BLANCO, "Deco")
add("LineaZonaB", Vector3.new(1, 0.1, 100), Vector3.new(340, 1.15, 0), BLANCO, "Deco")
add("ZonaA", Vector3.new(16, 12, 100), Vector3.new(252, 7, 0), BLANCO, "Zone")
add("ZonaB", Vector3.new(16, 12, 100), Vector3.new(348, 7, 0), BLANCO, "Zone")

-- Cancha
for _, z in { -16, 16 } do
	add("LineaCancha", Vector3.new(36, 0.1, 0.5), Vector3.new(300, 1.1, z), BLANCO, "Deco")
end
for _, x in { 282, 300, 318 } do
	add("LineaCancha", Vector3.new(0.5, 0.1, 32), Vector3.new(x, 1.1, 0), BLANCO, "Deco")
end

-- Porterías (sin red)
for _, x in { 282, 318 } do
	for _, z in { -7, 7 } do
		add("PorteriaPoste", Vector3.new(1, 8, 1), Vector3.new(x, 5, z), METAL_BLANCO)
	end
	add("PorteriaTravesano", Vector3.new(1, 1, 15), Vector3.new(x, 9.5, 0), METAL_BLANCO)
end

-- Asta con bandera
addPole("AstaBase", 6, 2, Vector3.new(300, 2, 0), ASTA_BASE)
addPole("AstaPoste", 1, 16, Vector3.new(300, 11, 0), ASTA_POSTE)
add("Bandera", Vector3.new(5, 3, 0.2), Vector3.new(303, 17, 0), BANDERA, "Deco")

-- Barditas saltables (atajo)
for _, z in { -26, 26 } do
	add("Bardita", Vector3.new(10, 3, 2), Vector3.new(300, 2.5, z), BARDITA)
end

-- Resbaladilla.
-- Una WedgePart sin girar tiene la cara inclinada mirando hacia -Z local, o sea que la
-- rampa SUBE hacia +Z local (la pared alta queda atrás, en +Z). Al girar sobre Y:
--   +90 grados: +Z local pasa a +X. La rampa (al oeste) sube hacia la torre.
--   -90 grados: +Z local pasa a -X. El tobogán (al este) sube hacia la torre.
-- El tamaño es el local: con el giro, el largo (Z) queda a lo largo del eje X del mundo.
add("ResbaladillaTorre", Vector3.new(6, 6, 6), Vector3.new(278, 4, -24), TORRE)
add("Rampa", Vector3.new(6, 6, 6), Vector3.new(272, 4, -24), RAMPA, "Solid", "Wedge", 90)
add("Tobogan", Vector3.new(4, 6, 8), Vector3.new(285, 4, -24), TOBOGAN, "Solid", "Wedge", -90)

-- Columpio
for _, x in { 272, 284 } do
	add("ColumpioPoste", Vector3.new(1, 9, 1), Vector3.new(x, 5.5, -32), COLUMPIO)
end
add("ColumpioBarra", Vector3.new(13, 1, 1), Vector3.new(278, 10.5, -32), COLUMPIO)
for _, x in { 275, 281 } do
	add("ColumpioAsiento", Vector3.new(2, 0.4, 1), Vector3.new(x, 4, -32), ASIENTO, "Deco")
	add("ColumpioCuerda", Vector3.new(0.2, 6, 0.2), Vector3.new(x, 7, -32), ASIENTO, "Deco")
end

-- Tiendita
add("TienditaCuerpo", Vector3.new(20, 10, 16), Vector3.new(322, 6, -26), TIENDA)
add("TienditaTecho", Vector3.new(22, 1, 18), Vector3.new(322, 11.5, -26), TECHO)
add("TienditaVentana", Vector3.new(8, 4, 0.2), Vector3.new(322, 5.5, -17.8), VIDRIO_TIENDA, "Deco")
add("TienditaMostrador", Vector3.new(10, 1, 1), Vector3.new(322, 3, -17.5), MOSTRADOR, "Deco")
add("TienditaLetrero", Vector3.new(10, 2, 0.2), Vector3.new(322, 9, -17.8), BLANCO, "Deco")
for index, x in { 318, 322, 326 } do
	local color = if index == 2 then TOLDO_BLANCO else TOLDO_ROJO
	add("TienditaToldo", Vector3.new(4, 0.4, 3), Vector3.new(x, 8, -16.5), color, "Deco")
end

-- Jardinera (el seto corta la vista) con dos árboles
add("JardineraBase", Vector3.new(20, 1, 16), Vector3.new(278, 1.5, 26), PASTO)
add("JardineraSeto", Vector3.new(14, 10, 3), Vector3.new(278, 6, 26), SETO)
for _, spot in { Vector2.new(269, 32), Vector2.new(287, 20) } do
	addPole("JardineraTronco", 2.5, 10, Vector3.new(spot.X, 6, spot.Y), TRONCO)
	addBall("JardineraCopa", 8, Vector3.new(spot.X, 13, spot.Y), COPA)
end

-- Gradas
add("Grada1", Vector3.new(20, 2, 5), Vector3.new(322, 2, 21.5), GRADA)
add("Grada2", Vector3.new(20, 4, 5), Vector3.new(322, 3, 26.5), GRADA)
add("Grada3", Vector3.new(20, 6, 5), Vector3.new(322, 4, 31.5), GRADA)

-- Bancas. "side" es -1 en el norte y 1 en el sur.
for _, x in { 278, 322 } do
	for _, side in { -1, 1 } do
		add("BancaAsiento", Vector3.new(8, 0.5, 2), Vector3.new(x, 2.75, 48 * side), BANCA)
		add("BancaRespaldo", Vector3.new(8, 2, 0.5), Vector3.new(x, 4, 49.5 * side), BANCA)
		add("BancaPata", Vector3.new(6, 1.5, 1), Vector3.new(x, 1.75, 48 * side), PATA)
	end
end

-- Ventanas de salón en el muro norte
for _, x in { 254, 268, 282, 296, 310, 324, 338, 350 } do
	add("VentanaSalon", Vector3.new(6, 5, 0.2), Vector3.new(x, 9, -49.9), VENTANA, "Deco")
end

-- Árboles de fuera (X, Z)
for _, spot in
	{
		Vector2.new(265, -58),
		Vector2.new(335, -58),
		Vector2.new(265, 58),
		Vector2.new(335, 58),
		Vector2.new(236, -25),
		Vector2.new(364, -25),
		Vector2.new(236, 25),
		Vector2.new(364, 25),
	}
do
	addPole("ArbolTronco", 3, 19, Vector3.new(spot.X, 9.5, spot.Y), TRONCO, "Deco")
	addBall("ArbolCopa", 12, Vector3.new(spot.X, 22, spot.Y), COPA)
end

-- Spawns S1 a S12 (X, Z)
for index, spot in
	{
		Vector2.new(250, -42),
		Vector2.new(250, 0),
		Vector2.new(250, 42),
		Vector2.new(278, -42),
		Vector2.new(300, -42),
		Vector2.new(322, -42),
		Vector2.new(350, -42),
		Vector2.new(350, 0),
		Vector2.new(350, 42),
		Vector2.new(322, 42),
		Vector2.new(300, 42),
		Vector2.new(278, 42),
	}
do
	add("S" .. index, Vector3.new(4, 1, 4), Vector3.new(spot.X, 1.5, spot.Y), BLANCO, "Spawn")
end

-- Convierte una fila de datos en una pieza de Roblox (todavía sin colocarla en el juego).
local function build(piece: Piece): BasePart
	local part: BasePart
	local size = piece.size
	local rotation = CFrame.Angles(0, math.rad(piece.rotationY), 0)

	if piece.shape == "Wedge" then
		part = Instance.new("WedgePart")
	else
		local basic = Instance.new("Part")
		if piece.shape == "Cylinder" then
			basic.Shape = Enum.PartType.Cylinder
			-- El eje largo de un cilindro es X: se gira 90 grados sobre Z para ponerlo de
			-- pie, y por eso la altura va en X dentro del tamaño.
			size = Vector3.new(size.Y, size.X, size.Z)
			rotation = CFrame.Angles(0, 0, math.rad(90))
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
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth

	if piece.kind ~= "Solid" then
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
	end
	if piece.kind == "Spawn" or piece.kind == "Zone" then
		part.Transparency = 1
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

for _, piece in pieces do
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

-- 3) Guardar el mapa anterior si todavía no es el patio. Nunca se pisa una copia que ya exista.
if mapa:GetAttribute("Version") == nil then
	if #mapa:GetChildren() > 0 then
		local backup = mapa:Clone()
		backup.Name = if ServerStorage:FindFirstChild("Mapa_gris")
			then `Mapa_gris_{os.time()}`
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
for _, child in mapa:GetChildren() do
	if not child:IsA("PackageLink") then
		child:Destroy()
	end
end
for _, instance in loose do
	instance.Parent = mapa
end
mapa:SetAttribute("Version", VERSION)
mapa.Parent = Workspace

-- 5) El lobby: solo se crea un SpawnLocation si no existe ninguno fuera del mapa.
local hasLobbySpawn = false
for _, instance in Workspace:GetDescendants() do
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

local summary = `Patio construido ({VERSION}): {#pieces} piezas en Workspace.Mapa.`
print(summary)
return summary
