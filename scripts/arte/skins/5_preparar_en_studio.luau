-- Paso 5: deja un modelo recién importado listo para SkinService.
-- Se corre en Studio en modo edición (barra de comandos o MCP), después de Archivo > Importar.
-- Revisa las piezas, les pone `Offset` y `Attach` y las guarda en ServerStorage.SkinModels.
-- No publica ni guarda el lugar.

-- ===== AJUSTAR EN CADA SKIN =====
local IMPORTADO = "Personaje" -- cómo empieza el nombre del modelo importado, en Workspace
local NOMBRE = "MiSkin" -- el mismo que `model` en SkinLooks
local REEMPLAZAR = false -- true = cambia un modelo que ya existe con ese nombre
-- =================================

-- Centro de cada parte del cuerpo clásico de bloques, en studs (pies en y=0). Medido en Studio.
local CENTRO = {
	Head = Vector3.new(0, 4.586, 0),
	UpperTorso = Vector3.new(0, 3.2, 0),
	LowerTorso = Vector3.new(0, 2.2, 0),
	RightUpperArm = Vector3.new(1.5, 3.369, 0),
	RightLowerArm = Vector3.new(1.5, 2.776, 0),
	RightHand = Vector3.new(1.5, 2.15, 0),
	RightUpperLeg = Vector3.new(0.5, 1.579, 0),
	RightLowerLeg = Vector3.new(0.5, 0.799, 0),
	RightFoot = Vector3.new(0.5, 0.15, 0),
}
for _, parte in { "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot" } do
	local derecha = CENTRO["Right" .. parte]
	CENTRO["Left" .. parte] = Vector3.new(-derecha.X, derecha.Y, derecha.Z)
end
-- Si una pieza queda más lejos que esto de su parte, la escala o los nombres están mal.
local MAX_DISTANCIA = 0.6

local importado: Model?
for _, hijo in workspace:GetChildren() do
	-- El importador a veces deja un espacio o tabulador al final: se compara solo el inicio.
	if hijo:IsA("Model") and string.sub(hijo.Name, 1, #IMPORTADO) == IMPORTADO then
		assert(importado == nil, `hay dos modelos que empiezan con {IMPORTADO}: deja solo uno`)
		importado = hijo
	end
end
assert(importado, `no hay un modelo {IMPORTADO} en Workspace`)

local piezas: { [string]: MeshPart } = {}
local piso = math.huge
for _, cosa in importado:GetDescendants() do
	assert(not cosa:IsA("LuaSourceContainer"), `el modelo trae un script: {cosa:GetFullName()}`)
	if cosa:IsA("MeshPart") then
		local nombre = string.gsub(cosa.Name, "%s", "")
		assert(piezas[nombre] == nil, `pieza repetida: {nombre}`)
		piezas[nombre] = cosa
		piso = math.min(piso, cosa.Position.Y - cosa.Size.Y / 2)
	end
end
for nombre in CENTRO do
	assert(piezas[nombre], `falta la pieza {nombre}`)
end

local carpeta = game:GetService("ServerStorage"):FindFirstChild("SkinModels")
assert(carpeta, "falta la carpeta ServerStorage.SkinModels")
local anterior = carpeta:FindFirstChild(NOMBRE)
assert(anterior == nil or REEMPLAZAR, `ya existe {NOMBRE}: usa REEMPLAZAR = true para cambiarlo`)

local torso = piezas.UpperTorso.Position
local origen = Vector3.new(torso.X, piso, torso.Z)
local modelo = Instance.new("Model")
modelo.Name = NOMBRE
local total = 0
for nombre, pieza in piezas do
	-- Una pieza que no es parte del cuerpo (el pelo) se pega a la cabeza.
	local parte = if CENTRO[nombre] then nombre else "Head"
	local lugar = pieza.Position - origen
	local distancia = (lugar - CENTRO[parte]).Magnitude
	assert(
		parte ~= nombre or distancia <= MAX_DISTANCIA,
		`{nombre} quedó a {string.format("%.2f", distancia)} studs de su lugar`
	)
	local copia = pieza:Clone()
	for _, hijo in copia:GetChildren() do
		if not hijo:IsA("SurfaceAppearance") then -- la textura puede venir ahí
			hijo:Destroy()
		end
	end
	copia.Name = nombre
	copia.Anchored = true
	copia.CanCollide = false
	copia.CanTouch = false
	copia.CanQuery = false
	copia.CFrame = CFrame.new(lugar + Vector3.new(0, 50, 0)) * pieza.CFrame.Rotation
	copia:SetAttribute("Offset", CFrame.new(lugar - CENTRO[parte]) * pieza.CFrame.Rotation)
	if parte ~= nombre then
		copia:SetAttribute("Attach", parte)
	end
	copia.Parent = modelo
	total += 1
end

if anterior then
	anterior:Destroy()
end
modelo.Parent = carpeta
importado:Destroy()
print(`[Skin] {NOMBRE} listo: {total} piezas. Falta probarlo en Play.`)
