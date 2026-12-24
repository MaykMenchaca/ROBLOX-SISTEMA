--!strict
-- Efectos del agarre para TODOS los jugadores: barra sobre la cabeza de cada atrapado,
-- partículas, textos y sonidos. Solo mira atributos que pone el servidor; no decide
-- nada del juego. El cliente sí puede escuchar `Players.PlayerAdded` (la regla de no
-- hacerlo es del servidor).
-- Cada jugador tiene su propio seguimiento (`Watched`) con Troves separados:
--   trove          → conexiones a sus atributos y a CharacterAdded (hasta que sale).
--   characterTrove → lo que cuelga de su personaje (se limpia al reaparecer o salir).
--   stateTrove     → estrellas y burbuja (se limpia en cada cambio de State).
--   barTrove       → la barra sobre la cabeza (hasta que GrabEndsAt vuelve a nil).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local GrabFxRules = require(Shared:WaitForChild("GrabFxRules"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local ConversionBar = require(script.Parent.Parent.ConversionBar)
local GrabEffects = require(script.Parent.Parent.GrabEffects)
local HeadBar = require(script.Parent.Parent.HeadBar)

type TroveObject = typeof(Trove.new())

local ROOT_WAIT_TIME = 5 -- segundos que esperamos a que cargue el HumanoidRootPart

-- Lo que sabemos de cada jugador que seguimos.
type Watched = {
	player: Player,
	trove: TroveObject,
	character: Model?,
	rig: GrabEffects.Rig?, -- dónde se dibujan los efectos (nil si el personaje no cargó)
	characterTrove: TroveObject,
	stateTrove: TroveObject,
	barTrove: TroveObject?,
	bar: ConversionBar.Bar?,
	barAdornee: BasePart?, -- la parte sobre la que está la barra (cabeza o raíz)
	lastState: string?,
	lastRol: string?,
	lastEndsAt: number?,
}

local GrabFxController = {}

local watchedByPlayer: { [Player]: Watched } = {}

-- Los atributos llegan como valores de cualquier tipo: se comprueba antes de usarlos.
local function readString(value: unknown): string?
	if typeof(value) == "string" then
		return value
	end
	return nil
end

local function readNumber(value: unknown): number?
	-- `value == value` descarta NaN.
	if typeof(value) == "number" and value == value then
		return value
	end
	return nil
end

-- Devuelve el rig del personaje; si aún no existe, intenta crearlo ahora. Con
-- StreamingEnabled las partes de un personaje lejano pueden llegar tarde: así el
-- primer efecto que haga falta lo reintenta en vez de quedarse sin dibujo.
local function getRig(watched: Watched): GrabEffects.Rig?
	local rig = watched.rig
	if rig then
		return rig
	end
	local character = watched.character
	if not character then
		return nil
	end
	local newRig = GrabEffects.newRig(character, watched.characterTrove)
	watched.rig = newRig
	return newRig
end

-- Muestra un efecto sobre el personaje del jugador. En Studio además lo avisa en la
-- consola (para probar). Sin personaje cargado solo queda el aviso.
local function playEffect(watched: Watched, kind: GrabFxRules.FxKind)
	if RunService:IsStudio() then
		print(`[GrabFx] {kind} {watched.player.Name}`)
	end

	local rig = getRig(watched)
	if not rig then
		return
	end
	-- La cámara y el destello son solo para quien lo sufre (el jugador de esta pantalla).
	local isLocal = watched.player == Players.LocalPlayer
	if kind == "Grabbed" then
		GrabEffects.burst(rig, GrabEffects.COLORS.grabSpark)
		GrabEffects.playSound(rig, "Grab")
		if isLocal then
			GrabEffects.shakeCamera()
		end
	elseif kind == "Converted" then
		GrabEffects.burst(rig, GrabEffects.COLORS.convert)
		GrabEffects.floatText(rig, "¡ZOMBIE!", GrabEffects.COLORS.convert)
		GrabEffects.playSound(rig, "Convert")
		if isLocal then
			GrabEffects.screenFlash(GrabEffects.COLORS.convert)
			GrabEffects.shakeCamera()
		end
	elseif kind == "Freed" then
		GrabEffects.floatText(rig, "¡LIBRE!", GrabEffects.COLORS.freed)
	elseif kind == "Stunned" then
		-- Suena en el zombie aturdido; las estrellas salen por el State (applyStateVisuals).
		GrabEffects.playSound(rig, "Rescue")
	end
end

-- Confeti de un color sobre el personaje de un jugador (lo usa MomentController en
-- las conversiones). Sin personaje cargado no hace nada.
function GrabFxController.confetti(player: Player, color: Color3)
	local watched = watchedByPlayer[player]
	if not watched then
		return
	end
	local rig = getRig(watched)
	if not rig then
		return
	end
	GrabEffects.burst(rig, color)
end

-- Forcejeo aceptado por el servidor (GrabEndsAt subió): sonido corto en el atrapado.
local function onStruggle(watched: Watched)
	local rig = getRig(watched)
	if rig then
		GrabEffects.playSound(rig, "Struggle")
	end
end

-- Estrellas y burbuja según el State actual: Aturdido → estrellas, Inmune → burbuja.
-- Empieza SIEMPRE limpiando: así llamarla dos veces seguidas no duplica nada, y lo
-- dibujado dura solo lo que dura el estado.
local function applyStateVisuals(watched: Watched)
	watched.stateTrove:Clean()
	local rig = getRig(watched)
	if not rig then
		return
	end
	local state = readString(watched.player:GetAttribute(Attributes.STATE))
	if state == "Aturdido" then
		watched.stateTrove:Add(GrabEffects.stars(rig))
	elseif state == "Inmune" then
		watched.stateTrove:Add(GrabEffects.bubble(rig))
	end
end

-- Borra la barra de ese jugador (si la hay). Llamarla dos veces no da error.
local function destroyBar(watched: Watched)
	local barTrove = watched.barTrove
	-- Primero se olvida la barra: así nadie puede llamar `update` sobre una destruida.
	watched.barTrove = nil
	watched.bar = nil
	watched.barAdornee = nil
	if barTrove then
		barTrove:Destroy()
	end
end

-- Crea la barra (con su "¡!") sobre `adornee`. Todo queda en `barTrove`.
local function createBar(watched: Watched, adornee: BasePart, playerGui: PlayerGui)
	local barTrove = Trove.new()
	watched.bar = HeadBar.new(barTrove, adornee, playerGui)
	watched.barTrove = barTrove
	watched.barAdornee = adornee
end

-- Pone, actualiza o quita la barra de ESE jugador según SU propio GrabEndsAt.
local function refreshBar(watched: Watched)
	-- El jugador local ve su barra en pantalla (GrabController), no sobre su cabeza.
	if watched.player == Players.LocalPlayer then
		return
	end

	local endsAt = readNumber(watched.player:GetAttribute(Attributes.GRAB_ENDS_AT))
	if endsAt == nil then
		destroyBar(watched)
		return
	end

	-- Con StreamingEnabled la cabeza (o la raíz) puede salir y volver a entrar: si la
	-- parte de la barra ya no está en el personaje, se borra y se crea de nuevo.
	local adornee = watched.barAdornee
	local currentCharacter = watched.character
	if
		watched.bar
		and (not adornee or not currentCharacter or not adornee:IsDescendantOf(currentCharacter))
	then
		destroyBar(watched)
	end

	if not watched.bar then
		-- Si el personaje aún no cargó, no se dibuja nada: se reintenta con
		-- CharacterAdded, al llegar la cabeza o la raíz, o con el siguiente cambio
		-- de atributo.
		local character = watched.character
		if not character then
			return
		end
		local head = character:FindFirstChild("Head")
			or character:FindFirstChild("HumanoidRootPart")
		if not head or not head:IsA("BasePart") then
			return
		end
		local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not playerGui then
			return
		end
		createBar(watched, head, playerGui)
	end

	local bar = watched.bar
	if bar then
		bar:update(endsAt)
	end
end

-- Nuevo personaje: se borra lo del anterior y se espera a que cargue el nuevo.
local function setCharacter(watched: Watched, character: Model)
	watched.characterTrove:Clean()
	watched.stateTrove:Clean()
	destroyBar(watched)
	watched.rig = nil
	watched.character = character

	-- Con StreamingEnabled la cabeza o la raíz pueden llegar (o volver) más tarde:
	-- entonces se reintenta la barra y, si aún no había rig, las estrellas o la burbuja.
	-- La conexión vive en characterTrove: se corta al reaparecer o salir.
	watched.characterTrove:Connect(character.ChildAdded, function(child: Instance)
		if child.Name ~= "Head" and child.Name ~= "HumanoidRootPart" then
			return
		end
		local hadRig = watched.rig ~= nil
		refreshBar(watched)
		if not hadRig then
			applyStateVisuals(watched) -- intenta crear el rig y dibujar lo del estado
		end
	end)

	-- El hilo vive en characterTrove: si el personaje cambia otra vez, se cancela.
	watched.characterTrove:Add(task.spawn(function()
		character:WaitForChild("HumanoidRootPart", ROOT_WAIT_TIME)
		if watched.character == character then
			getRig(watched)
			refreshBar(watched)
			applyStateVisuals(watched)
		end
	end))
end

local function onStateChanged(watched: Watched)
	local current = readString(watched.player:GetAttribute(Attributes.STATE))
	local kind = GrabFxRules.stateEffect(watched.lastState, current)
	watched.lastState = current
	applyStateVisuals(watched) -- limpia lo del estado anterior y dibuja lo del nuevo
	if kind then
		playEffect(watched, kind)
	end
end

local function onRolChanged(watched: Watched)
	local current = readString(watched.player:GetAttribute(Attributes.ROL))
	local kind = GrabFxRules.rolEffect(watched.lastRol, current)
	watched.lastRol = current
	if kind then
		playEffect(watched, kind)
	end
end

local function onEndsAtChanged(watched: Watched)
	local current = readNumber(watched.player:GetAttribute(Attributes.GRAB_ENDS_AT))
	if GrabFxRules.isStruggle(watched.lastEndsAt, current) then
		onStruggle(watched)
	end
	watched.lastEndsAt = current
	refreshBar(watched)
end

local function track(player: Player)
	if watchedByPlayer[player] then
		return
	end

	-- Los valores actuales se guardan SIN efecto: quien entra a mitad de ronda solo
	-- ve las barras y los estados que ya hay.
	local watched: Watched = {
		player = player,
		trove = Trove.new(),
		character = nil,
		rig = nil,
		characterTrove = Trove.new(),
		stateTrove = Trove.new(),
		barTrove = nil,
		bar = nil,
		barAdornee = nil,
		lastState = readString(player:GetAttribute(Attributes.STATE)),
		lastRol = readString(player:GetAttribute(Attributes.ROL)),
		lastEndsAt = readNumber(player:GetAttribute(Attributes.GRAB_ENDS_AT)),
	}
	watchedByPlayer[player] = watched

	local trove = watched.trove
	trove:Connect(player:GetAttributeChangedSignal(Attributes.STATE), function()
		onStateChanged(watched)
	end)
	trove:Connect(player:GetAttributeChangedSignal(Attributes.ROL), function()
		onRolChanged(watched)
	end)
	trove:Connect(player:GetAttributeChangedSignal(Attributes.GRAB_ENDS_AT), function()
		onEndsAtChanged(watched)
	end)
	trove:Connect(player.CharacterAdded, function(character: Model)
		setCharacter(watched, character)
	end)

	local character = player.Character
	if character then
		setCharacter(watched, character)
	end
end

local function untrack(player: Player)
	local watched = watchedByPlayer[player]
	if not watched then
		return
	end
	watchedByPlayer[player] = nil

	destroyBar(watched)
	watched.stateTrove:Destroy()
	watched.characterTrove:Destroy()
	watched.rig = nil
	watched.character = nil
	watched.trove:Destroy()
end

-- Sin trabajo: existe por simetría con los demás controladores.
function GrabFxController.Init() end

function GrabFxController.Start()
	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(untrack)
	for _, player in Players:GetPlayers() do
		track(player)
	end
end

return GrabFxController
