--!strict
-- LeaderboardService: dueño de la tabla "Mejores de la semana" (rescates y atrapados).
-- Es el único que lee y escribe los OrderedDataStore; RoundStatsService le avisa cada punto.
--
-- Los puntos se juntan en memoria y se guardan de golpe (al acabar la ronda, al salir alguien y
-- cada minuto): así no se gasta el límite de peticiones. Si guardar falla, el punto se queda
-- pendiente y se intenta otra vez. En Studio no se toca nada real: la tabla vive en memoria.
-- Los servidores privados no suman, para que nadie llegue al primer lugar jugando con sus amigos.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")
local Workspace = game:GetService("Workspace")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local WeeklyRules = require(ReplicatedStorage.Shared.WeeklyRules)

local DataService = require(script.Parent.DataService)

type Category = WeeklyRules.Category
type Entry = WeeklyRules.Entry
type Store = {
	add: (userId: number, amount: number) -> number, -- devuelve el total nuevo
	get: (userId: number) -> number,
	top: (count: number) -> { Entry },
}

local STORE_BASE = "MejoresSemana"
local PLACES = 5 -- lugares que muestra cada columna
local REFRESH = 60 -- cada cuánto se guarda y se vuelve a leer la tabla (segundos)
local MIN_READ_GAP = 15 -- tiempo mínimo entre dos lecturas de la tabla (segundos)
local CLOSE_WAIT = 20 -- lo que espera el servidor al cerrar para guardar (segundos)
local OWN: { [Category]: string } = {
	Rescues = Attributes.WEEK_RESCUES,
	Catches = Attributes.WEEK_CATCHES,
}

local LeaderboardService = {}

local counts = game.PrivateServerOwnerId == 0
-- pending[semana][categoría][jugador] = puntos que faltan por guardar.
local pending: { [number]: { [Category]: { [number]: number } } } = {}
local saved: { [Player]: { [Category]: number } } = {} -- lo que ya estaba guardado
local names: { [number]: string } = {}
local stores: { [string]: Store } = {}
local currentWeek = 0
local lastRead = -math.huge
local reading = false
local saving = 0 -- guardados en camino
local testWeeks = 0 -- solo pruebas en Studio: semanas adelantadas

-- La hora del servidor es la misma para todos, así que todos cambian de semana a la vez.
local function week(): number
	return WeeklyRules.week(Workspace:GetServerTimeNow()) + testWeeks
end

local function memoryStore(): Store
	local scores: { [number]: number } = {}
	return {
		add = function(userId, amount)
			scores[userId] = (scores[userId] or 0) + amount
			return scores[userId]
		end,
		get = function(userId)
			return scores[userId] or 0
		end,
		top = function(count)
			local entries: { Entry } = {}
			for id, score in scores do
				table.insert(entries, { id = id, score = score })
			end
			return WeeklyRules.rank(entries, count)
		end,
	}
end

local function realStore(name: string): Store
	local ordered = DataStoreService:GetOrderedDataStore(name)
	return {
		add = function(userId, amount)
			return ordered:IncrementAsync(WeeklyRules.key(userId), amount) :: number
		end,
		get = function(userId)
			local value: unknown = ordered:GetAsync(WeeklyRules.key(userId))
			return if typeof(value) == "number" then value else 0
		end,
		top = function(count)
			local entries: { Entry } = {}
			for _, row in ordered:GetSortedAsync(false, count):GetCurrentPage() :: { any } do
				local id = WeeklyRules.userIdOf(row.key)
				if id and typeof(row.value) == "number" then
					table.insert(entries, { id = id, score = row.value })
				end
			end
			return WeeklyRules.rank(entries, count)
		end,
	}
end

local function storeFor(category: Category, ofWeek: number): Store
	local name = WeeklyRules.storeName(DataService.storeName(STORE_BASE), category, ofWeek)
	local store = stores[name]
	if not store then
		store = if RunService:IsStudio() then memoryStore() else realStore(name)
		stores[name] = store
	end
	return store
end

local function pendingOf(ofWeek: number, category: Category): { [number]: number }
	local byWeek = pending[ofWeek]
	if not byWeek then
		byWeek = { Rescues = {}, Catches = {} }
		pending[ofWeek] = byWeek
	end
	return byWeek[category]
end

-- Tus puntos de la semana: lo guardado más lo que falta por guardar.
local function publishOwn(player: Player)
	local mine = saved[player]
	if not mine or player.Parent ~= Players then
		return
	end
	for _, category in WeeklyRules.CATEGORIES do
		local total = mine[category] + (pendingOf(currentWeek, category)[player.UserId] or 0)
		player:SetAttribute(OWN[category], total)
	end
end

local function saveOne(ofWeek: number, category: Category, userId: number)
	local list = pendingOf(ofWeek, category)
	local amount = list[userId]
	if not amount then
		return
	end
	-- Se saca de la lista antes de esperar: lo que gane mientras tanto cuenta aparte.
	list[userId] = nil
	saving += 1
	local ok, total = pcall(storeFor(category, ofWeek).add, userId, amount)
	saving -= 1
	if not ok then
		-- Si Roblox sí sumó pero avisó error, se contaría doble: es raro y aquí se acepta.
		list[userId] = (list[userId] or 0) + amount
		warn("[Leaderboard] no se pudo guardar:", total)
		return
	end
	local player = Players:GetPlayerByUserId(userId)
	local mine = player and saved[player]
	if player and mine and ofWeek == currentWeek then
		mine[category] = total
		publishOwn(player)
	end
end

-- Guarda lo pendiente (de todos o de uno). No espera: cada guardado va por su cuenta.
local function save(onlyUserId: number?)
	for ofWeek, byWeek in pending do
		for category, list in byWeek do
			for userId in table.clone(list) do
				if onlyUserId == nil or userId == onlyUserId then
					task.spawn(saveOne, ofWeek, category, userId)
				end
			end
		end
	end
end

-- Nombres visibles de los jugadores de la tabla (la mayoría no está en este servidor).
local function loadNames(ids: { number })
	local missing: { number } = {}
	for _, id in ids do
		local player = Players:GetPlayerByUserId(id)
		if player then
			names[id] = player.DisplayName
		elseif not names[id] and id > 0 then
			table.insert(missing, id)
		end
	end
	if #missing == 0 then
		return
	end
	local ok, infos = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, missing)
	if ok then
		for _, info in infos :: { any } do
			names[info.Id] = info.DisplayName
		end
	end
end

local read: () -> ()

local function hasPending(): boolean
	for _, byWeek in pending do
		for _, list in byWeek do
			if next(list) ~= nil then
				return true
			end
		end
	end
	return false
end

-- Lee la tabla y la publica para todos. Si falla, se queda la que había.
function read()
	if reading or os.clock() - lastRead < MIN_READ_GAP then
		return
	end
	reading = true
	lastRead = os.clock()
	local ofWeek = currentWeek
	local ok, err = pcall(function()
		local tops: { [Category]: { Entry } } = {}
		local ids: { number } = {}
		for _, category in WeeklyRules.CATEGORIES do
			tops[category] = storeFor(category, ofWeek).top(PLACES)
			for _, entry in tops[category] do
				if not table.find(ids, entry.id) then
					table.insert(ids, entry.id)
				end
			end
		end
		loadNames(ids)
		if ofWeek ~= currentWeek then
			return -- cambió la semana mientras se leía
		end
		local board: { [string]: { any } } = {}
		for category, entries in tops do
			local rows = {}
			for _, entry in entries do
				table.insert(
					rows,
					{ id = entry.id, score = entry.score, name = names[entry.id] or "Jugador" }
				)
			end
			board[category] = rows
		end
		ReplicatedStorage:SetAttribute(Attributes.WEEKLY_TOP, HttpService:JSONEncode(board))
	end)
	reading = false
	if not ok then
		warn("[Leaderboard] no se pudo leer la tabla:", err)
	end
	if ofWeek ~= currentWeek then
		task.defer(read) -- lo que se leyó ya no sirve: se lee la semana nueva
	end
end

local function loadOwn(player: Player)
	local ofWeek = currentWeek
	local mine: { [Category]: number } = { Rescues = 0, Catches = 0 }
	for _, category in WeeklyRules.CATEGORIES do
		local ok, value = pcall(storeFor(category, ofWeek).get, player.UserId)
		if ok then
			mine[category] = value
		end
	end
	if player.Parent == Players then
		-- Si la semana cambió mientras se leía, empieza en cero.
		saved[player] = if ofWeek == currentWeek then mine else { Rescues = 0, Catches = 0 }
		publishOwn(player)
	end
end

-- Al cambiar de semana, la tabla y los puntos de todos empiezan de cero.
local function checkWeek()
	local now = week()
	if now == currentWeek then
		return
	end
	currentWeek = now
	lastRead = -math.huge
	table.clear(names)
	ReplicatedStorage:SetAttribute(Attributes.WEEKLY_TOP, "")
	for player, mine in saved do
		mine.Rescues, mine.Catches = 0, 0
		publishOwn(player)
	end
end

-- Suma un punto. Lo llama RoundStatsService cuando un rescate o una conversión ya fue válida.
function LeaderboardService.add(player: Player, category: Category, amount: number?)
	if not counts then
		return
	end
	checkWeek()
	local list = pendingOf(currentWeek, category)
	list[player.UserId] = (list[player.UserId] or 0) + (amount or 1)
	publishOwn(player)
end

-- Guarda lo de la ronda y actualiza la tabla sin hacer esperar a quien llama.
function LeaderboardService.finishRound()
	task.spawn(function()
		save()
		task.wait(3) -- tiempo para que lleguen los guardados
		checkWeek()
		read()
	end)
end

-- Solo pruebas en Studio: adelanta el calendario tantas semanas (0 = hoy).
function LeaderboardService.setTestWeeks(weeks: number): boolean
	if not RunService:IsStudio() then
		return false
	end
	testWeeks = weeks
	checkWeek()
	return true
end

function LeaderboardService.Init()
	currentWeek = week()
	ReplicatedStorage:SetAttribute(Attributes.WEEKLY_TOP, "")
end

function LeaderboardService.Start()
	task.spawn(function()
		while true do
			checkWeek()
			save()
			read()
			-- Si la semana está por acabar, despierta justo cuando empieza la nueva.
			local left = WeeklyRules.secondsLeft(Workspace:GetServerTimeNow())
			task.wait(math.min(REFRESH, left + 1))
		end
	end)
	game:BindToClose(function()
		local limit = os.clock() + CLOSE_WAIT
		while (saving > 0 or hasPending()) and os.clock() < limit do
			if saving == 0 then
				save() -- el primer intento, o repetir lo que haya fallado
			end
			task.wait(0.5)
		end
	end)
end

function LeaderboardService.OnPlayerAdded(player: Player)
	loadOwn(player)
end

function LeaderboardService.OnPlayerRemoving(player: Player)
	saved[player] = nil
	save(player.UserId)
end

return LeaderboardService
