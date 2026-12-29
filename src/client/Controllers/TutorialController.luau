--!strict
-- Práctica para jugadores nuevos (5.5): en el lobby rescatas a un amigo y luego te atrapan
-- a ti, con los mismos botones de la partida. Todo ocurre en esta pantalla: los muñecos no
-- existen para los demás y no cambia nada del juego. Al servidor solo se le avisa que terminó.
-- Si empieza la ronda (Rol) o el personaje muere, la práctica se corta y se limpia sola.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Config = require(Shared:WaitForChild("Config"))
local GrabRules = require(Shared:WaitForChild("GrabRules"))
local RemoteNames = require(Shared:WaitForChild("RemoteNames"))
local TutorialRules = require(Shared:WaitForChild("TutorialRules"))
local Trove = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Trove"))

local GrabEffects = require(script.Parent.Parent.GrabEffects)
local GuideLine = require(script.Parent.Parent.GuideLine)
local HeadBar = require(script.Parent.Parent.HeadBar)
local TutorialPanel = require(script.Parent.Parent.TutorialPanel)
local TutorialPuppets = require(script.Parent.Parent.TutorialPuppets)
local GrabController = require(script.Parent.GrabController)
local GrabFxController = require(script.Parent.GrabFxController)
local RescueController = require(script.Parent.RescueController)
local SkillController = require(script.Parent.SkillController)

type TroveObject = typeof(Trove.new())
type Stage = { center: Vector3, side: Vector3 }

local POLL_TIME = 0.5 -- cada cuánto se revisa si toca practicar (segundos)
local RETRY_TIME = 4 -- espera si no se pudo armar la práctica (segundos)
local TICK = 0.1 -- cada cuánto se revisan los pasos (segundos)
local BAR_SECONDS_LEFT = 1.1 -- a cuánto de llenarse se queda la barra del amigo (segundos)
local BAR_REFRESH = 0.6
local BAR_MARGIN = 0.15 -- antes de llenarse por completo, la barra vuelve a empezar (segundos)
local FRIEND_STOP = 3.5 -- a qué distancia se para tu amigo al salvarte (studs)
local LAND_TIME = 1.5 -- espera máxima a que caigas al piso si ibas saltando (segundos)
-- Dónde buscar lugar (grados): primero a un lado, para que tu personaje no los tape.
local STAGE_ANGLES = { -25, 25, 0, 50, -50, 90, -90, 130, -130, 180 }
local STAGE_BOX = Vector3.new(8, 4, 6) -- espacio libre que necesitan los muñecos (studs)
local MAX_SLOPE = 2.5 -- desnivel máximo entre tú y los muñecos (studs)

local TutorialController = {}

local refs: TutorialPanel.Refs? = nil
local running: TroveObject? = nil -- lo que existe solo mientras se practica
local finished = false -- ya la hizo o la saltó en esta visita (aunque el servidor no conteste aún)
local knowsRescue = false -- ya hizo la primera parte: si lo cortó una ronda, sigue en la segunda
local readySince: number? = nil
local retryAt = 0

local function getBody(): (Model?, Humanoid?, BasePart?)
	local character = Players.LocalPlayer.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil, nil, nil
	end
	return character, humanoid, root
end

local function startInfo(): TutorialRules.StartInfo
	local player = Players.LocalPlayer
	local character, _, root = getBody()
	-- Solo se practica en el lobby: el dueño puede estar recorriendo un mapa sin ronda.
	local inLobby = root ~= nil and root.Position.Z > Config.LOBBY_MIN_Z
	return {
		done = player:GetAttribute(Attributes.TUTORIAL_DONE),
		rol = player:GetAttribute(Attributes.ROL),
		phase = ReplicatedStorage:GetAttribute(Attributes.PHASE),
		-- Presence: en celular puede haber un anuncio antes de que la persona vea el juego.
		-- Mientras miras la ronda no hay práctica.
		alive = character ~= nil
			and inLobby
			and player.Presence == Enum.PlayerPresence.Connected
			and player:GetAttribute(Attributes.WATCHING) ~= true,
	}
end

local function inputKind(): TutorialRules.InputKind
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Touch then
		return "Touch"
	elseif input == Enum.PreferredInput.Gamepad or input == Enum.PreferredInput.MicroGamepad then
		return "Gamepad"
	end
	return "Keyboard"
end

local function showStep(step: TutorialRules.Step)
	local panel = refs
	if not panel then
		return
	end
	local title, hint = TutorialRules.text(step, inputKind())
	local part = TutorialRules.partOf(step)
	TutorialPanel.show(
		panel,
		title,
		hint,
		if part then `PRÁCTICA {part}/{TutorialRules.PRACTICE_COUNT}` else ""
	)
end

local function stop()
	local trove = running
	running = nil
	readySince = nil
	if trove then
		trove:Destroy()
	end
end

-- Terminó o la saltó: se avisa al servidor para que no vuelva a salir sola.
local function markFinished()
	finished = true
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER)
			:WaitForChild(RemoteNames.TUTORIAL_FINISHED)
		if remote:IsA("RemoteEvent") then
			remote:FireServer()
		end
	end)
end

-- Busca frente al jugador un lugar plano y despejado; si no hay, prueba hacia los lados.
local function findStage(root: BasePart, character: Model): Stage?
	local feet = TutorialPuppets.ground(root.Position)
	local camera = Workspace.CurrentCamera
	if not feet or not camera then
		return nil
	end
	local look = camera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	local forward = if flat.Magnitude > 0.1 then flat.Unit else Vector3.new(0, 0, -1)

	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { character }
	overlap.RespectCanCollide = true
	local rays = RaycastParams.new()
	rays.FilterType = Enum.RaycastFilterType.Exclude
	rays.FilterDescendantsInstances = { character }
	rays.RespectCanCollide = true

	for _, angle in STAGE_ANGLES do
		local direction = CFrame.Angles(0, math.rad(angle), 0):VectorToWorldSpace(forward)
		local side = direction:Cross(Vector3.yAxis)
		local offset = direction * Config.TUTORIAL_DISTANCE
		local center = TutorialPuppets.ground(root.Position + offset)
		if center and math.abs(center.Y - feet.Y) <= MAX_SLOPE then
			local box =
				CFrame.lookAlong(center + Vector3.new(0, STAGE_BOX.Y / 2 + 0.7, 0), direction)
			local blocked = Workspace:Raycast(root.Position, offset, rays) ~= nil
				or #Workspace:GetPartBoundsInBox(box, STAGE_BOX, overlap) > 0
			if not blocked then
				return { center = center, side = side }
			end
		end
	end
	return nil
end

-- Parte 1: tu amigo está atrapado y lo rescatas.
local function practiceRescue(
	trove: TroveObject,
	zombie: TutorialPuppets.Puppet,
	friend: TutorialPuppets.Puppet
)
	TutorialPuppets.setPose(zombie, "Grab")
	TutorialPuppets.setPose(friend, "Struggle")
	showStep("Rescue")

	local scene = Trove.new()
	trove:Add(scene, "Destroy")
	GuideLine.show(scene, friend.model)
	local bar = HeadBar.new(scene, friend.root, Players.LocalPlayer:WaitForChild("PlayerGui"))

	local rescued = false
	RescueController.setPractice({
		character = friend.model,
		onRescue = function()
			rescued = true
		end,
	})
	scene:Add(function()
		RescueController.setPractice(nil)
	end)

	-- La barra se queda casi llena y destella: se ve la prisa, pero nunca se acaba el tiempo.
	local nextBar = 0
	while not rescued do
		if os.clock() >= nextBar then
			nextBar = os.clock() + BAR_REFRESH
			bar:update(Workspace:GetServerTimeNow() + BAR_SECONDS_LEFT)
		end
		task.wait(TICK)
	end
	trove:Remove(scene)

	knowsRescue = true
	showStep("Rescued")
	TutorialPuppets.setPose(zombie, "Idle")
	TutorialPuppets.setPose(friend, "Idle")
	GrabEffects.playSound(zombie.rig, "Rescue")
	GrabEffects.burst(friend.rig, GrabEffects.COLORS.freed)
	GrabEffects.floatText(friend.rig, "¡LIBRE!", GrabEffects.COLORS.freed)
	local stars = trove:Add(GrabEffects.stars(zombie.rig))
	task.wait(Config.TUTORIAL_READ_TIME)
	trove:Remove(stars)
end

-- Parte 2: el zombie te atrapa, forcejeas y tu amigo te salva. Devuelve false si moriste.
local function practiceStruggle(
	trove: TroveObject,
	zombie: TutorialPuppets.Puppet,
	friend: TutorialPuppets.Puppet
): boolean
	local function myFeet(): Vector3?
		local _, humanoid, root = getBody()
		if not humanoid or not root then
			return nil
		end
		return root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
	end

	showStep("Coming")
	local caught = TutorialPuppets.runTo(
		zombie,
		myFeet,
		Config.TUTORIAL_ZOMBIE_SPEED,
		Config.GRAB_FACE_DISTANCE,
		Config.TUTORIAL_CHASE_TIME
	)
	local character, humanoid, root = getBody()
	if not caught or not character or not humanoid or not root then
		return false
	end
	-- Si iba saltando, se espera a que caiga para no dejarlo flotando.
	local deadline = os.clock() + LAND_TIME
	while humanoid.FloorMaterial == Enum.Material.Air and os.clock() < deadline do
		task.wait()
	end

	local scene = Trove.new()
	trove:Add(scene, "Destroy")

	-- Quietos y cara a cara, como en la partida. Anclar aquí solo afecta a esta pantalla.
	root.Anchored = true
	scene:Add(function()
		root.Anchored = false
	end)
	local position = root.Position
	local away = zombie.root.Position - position
	local flat = Vector3.new(away.X, 0, away.Z)
	local direction = if flat.Magnitude > 0.1 then flat.Unit else root.CFrame.LookVector
	root.CFrame = CFrame.lookAlong(position, direction)
	local feet = myFeet() or TutorialPuppets.feet(zombie)
	TutorialPuppets.place(zombie, feet + direction * Config.GRAB_FACE_DISTANCE, feet)
	TutorialPuppets.setPose(zombie, "Grab")

	showStep("Trapped")
	local me = GrabEffects.newRig(character, trove)
	if me then
		GrabEffects.burst(me, GrabEffects.COLORS.grabSpark)
		GrabEffects.playSound(me, "Grab")
	end
	GrabEffects.shakeCamera()

	local taps = 0
	local lastTap: number? = nil
	local endsAt = Workspace:GetServerTimeNow() + Config.GRAB_CONVERSION_TIME
	GrabController.startPractice(endsAt, function()
		-- Las mismas cuentas que hace el servidor en la partida.
		local now = os.clock()
		if not GrabRules.acceptStruggle(lastTap, now, Config.STRUGGLE_MIN_INTERVAL) then
			return
		end
		lastTap = now
		taps += 1
		endsAt = GrabRules.applyStruggle(
			endsAt,
			Workspace:GetServerTimeNow(),
			Config.STRUGGLE_REDUCTION,
			Config.GRAB_CONVERSION_TIME
		)
		GrabController.updatePractice(endsAt)
		if me then
			GrabEffects.playSound(me, "Struggle")
		end
	end)
	scene:Add(GrabController.stopPractice)
	SkillController.setHidden(true)
	scene:Add(function()
		SkillController.setHidden(false)
	end)

	-- Mientras te salvan, la barra tampoco se llena.
	scene:Add(task.spawn(function()
		while true do
			local kept = TutorialRules.keepAlive(
				endsAt,
				Workspace:GetServerTimeNow(),
				BAR_MARGIN,
				Config.GRAB_CONVERSION_TIME
			)
			if kept ~= endsAt then
				endsAt = kept
				GrabController.updatePractice(endsAt)
			end
			task.wait(TICK / 2)
		end
	end))

	local started = os.clock()
	while
		not TutorialRules.friendArrives(
			taps,
			os.clock() - started,
			Config.TUTORIAL_TAPS,
			Config.TUTORIAL_TRAPPED_TIME
		)
	do
		task.wait(TICK)
	end
	TutorialPuppets.runTo(
		friend,
		myFeet,
		Config.TUTORIAL_FRIEND_SPEED,
		FRIEND_STOP,
		Config.TUTORIAL_CHASE_TIME
	)
	trove:Remove(scene)

	showStep("Saved")
	TutorialPuppets.setPose(zombie, "Idle")
	GrabEffects.playSound(zombie.rig, "Rescue")
	trove:Add(GrabEffects.stars(zombie.rig))
	if me then
		GrabEffects.burst(me, GrabEffects.COLORS.freed)
		GrabEffects.floatText(me, "¡LIBRE!", GrabEffects.COLORS.freed)
	end
	task.wait(Config.TUTORIAL_READ_TIME)
	return true
end

local function run(trove: TroveObject)
	local character, _, root = getBody()
	local stage = if character and root then findStage(root, character) else nil
	local zombie = if stage then TutorialPuppets.create(trove, "Zombie") else nil
	local friend = if zombie then TutorialPuppets.create(trove, "Friend") else nil
	if not stage or not zombie or not friend then
		retryAt = os.clock() + RETRY_TIME
		task.defer(stop) -- `stop` cancela este mismo hilo: no se llama desde aquí
		return
	end

	local half = stage.side * (Config.GRAB_FACE_DISTANCE / 2)
	TutorialPuppets.place(zombie, stage.center - half, stage.center + half)
	TutorialPuppets.place(friend, stage.center + half, stage.center - half)
	TutorialPuppets.setPose(zombie, "Idle")
	TutorialPuppets.setPose(friend, "Idle")

	if not knowsRescue then
		practiceRescue(trove, zombie, friend)
	end
	if not practiceStruggle(trove, zombie, friend) then
		task.defer(stop) -- murió a media práctica: no cuenta como hecha y se repite al reaparecer
		return
	end

	showStep("Done")
	GrabFxController.confetti(Players.LocalPlayer, GrabEffects.COLORS.star)
	GrabEffects.playUiSound("Streak")
	markFinished()
	task.wait(Config.TUTORIAL_END_TIME)
	task.defer(stop)
end

local function start()
	if running then
		return
	end
	local trove = Trove.new()
	running = trove
	local panel = refs
	if panel then
		panel.help.Visible = false
		trove:Add(function()
			TutorialPanel.hide(panel)
		end)
	end
	trove:Add(task.spawn(run, trove))
end

-- Dos veces por segundo: ¿toca empezar?, ¿hay que cortarla?, ¿se ve el botón "?"?
local function update()
	local info = startInfo()
	local allowed = TutorialRules.canPractice(info)
	if running and not allowed then
		stop()
	end
	local panel = refs
	if panel then
		panel.help.Visible = allowed and running == nil and info.done ~= nil
	end
	if running or finished or not TutorialRules.shouldAutoStart(info) then
		readySince = nil
		return
	end
	local now = os.clock()
	local since = readySince or now
	readySince = since
	if now - since >= Config.TUTORIAL_START_DELAY and now >= retryAt then
		start()
	end
end

function TutorialController.Init()
	local panel = TutorialPanel.create(Players.LocalPlayer:WaitForChild("PlayerGui"))
	refs = panel
	panel.skip.Activated:Connect(function()
		stop()
		markFinished()
	end)
	panel.help.Activated:Connect(function()
		knowsRescue = false -- quien la pide otra vez quiere verla completa
		if TutorialRules.canPractice(startInfo()) then
			start()
		end
	end)
end

function TutorialController.Start()
	-- Cortes inmediatos: no esperan a la siguiente revisión.
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal(Attributes.ROL):Connect(update)
	player:GetAttributeChangedSignal(Attributes.WATCHING):Connect(update)
	player.CharacterRemoving:Connect(stop)
	task.spawn(function()
		while true do
			update()
			task.wait(POLL_TIME)
		end
	end)
end

return TutorialController
