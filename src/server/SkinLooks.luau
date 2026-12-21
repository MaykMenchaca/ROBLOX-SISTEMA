--!strict
-- SkinLooks: datos puros de las skins (colores por región, piezas simples y modelo de cuerpo).
-- Sin `game` ni servicios: SkinService los aplica. Las posiciones se ajustan a ojo en Studio.
-- Región sin color = se queda la del avatar.
-- `model` = nombre de un Model en ServerStorage.SkinModels con piezas que se llaman como las
-- partes R15 (Head, UpperTorso, LeftUpperArm…): cada una tapa su parte. Las piezas con otro
-- nombre (el pelo) dicen en su atributo `Attach` a qué parte van, y `Offset` dice en qué lugar.
-- El modelo se hace a la medida del cuerpo clásico de bloques, que SkinService pone al equiparla.
-- SkinService solo aplica ids del catálogo de la tienda (Config.SHOP_ITEMS) que el jugador pueda usar.

export type Region = "Head" | "Torso" | "Arms" | "Hands" | "Legs"
export type LookPart = {
	shape: Enum.PartType,
	size: Vector3,
	color: Color3,
	attach: "Head" | "Torso",
	offset: CFrame,
	material: Enum.Material?,
	transparency: number?,
}
export type Look = {
	colors: { [Region]: Color3 },
	material: Enum.Material?,
	parts: { LookPart },
	model: string?,
}

local ZOMBIE_GREEN = Color3.fromRGB(90, 200, 90)

local LOOKS: { [string]: Look } = {
	-- Prueba del método de Blender: solo para el dueño y sus amigos (ver Config).
	ZombiePrueba = {
		colors = {},
		parts = {},
		model = "ZombiePrueba",
	},
}

for _, look in LOOKS do
	table.freeze(look.colors)
	table.freeze(look.parts)
	table.freeze(look)
end
table.freeze(LOOKS)

local SkinLooks = {
	ZOMBIE_GREEN = ZOMBIE_GREEN,
	LOOKS = LOOKS,
}

-- Región de una parte del personaje (R15 y R6); nil = no se pinta (p. ej. HumanoidRootPart).
function SkinLooks.regionOf(partName: string): Region?
	if partName == "Head" then
		return "Head"
	end
	if partName == "UpperTorso" or partName == "LowerTorso" or partName == "Torso" then
		return "Torso"
	end
	if partName == "LeftHand" or partName == "RightHand" then
		return "Hands"
	end
	if
		partName == "Left Arm"
		or partName == "Right Arm"
		or string.match(partName, "^%a+UpperArm$") ~= nil
		or string.match(partName, "^%a+LowerArm$") ~= nil
	then
		return "Arms"
	end
	if
		partName == "Left Leg"
		or partName == "Right Leg"
		or string.match(partName, "^%a+UpperLeg$") ~= nil
		or string.match(partName, "^%a+LowerLeg$") ~= nil
		or string.match(partName, "^%a+Foot$") ~= nil
	then
		return "Legs"
	end
	return nil
end

-- Copia de un avatar con el cuerpo clásico de bloques en tamaño normal. La ropa, los accesorios
-- y las animaciones se quedan igual; el original no se toca.
function SkinLooks.toBlockBody(original: HumanoidDescription): HumanoidDescription
	local block = original:Clone()
	-- 0 = la parte básica de Roblox.
	block.Head = 0
	block.Torso = 0
	block.LeftArm = 0
	block.RightArm = 0
	block.LeftLeg = 0
	block.RightLeg = 0
	block.HeightScale = 1
	block.WidthScale = 1
	block.DepthScale = 1
	block.HeadScale = 1
	block.BodyTypeScale = 0
	block.ProportionScale = 0
	return block
end

return SkinLooks
