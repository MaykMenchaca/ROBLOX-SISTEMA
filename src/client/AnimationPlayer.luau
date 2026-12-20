--!strict
-- Reproduce las animaciones del personaje local (más emoción).
-- id vacío = no se reproduce y no falla. Un track por nombre, solo del personaje actual.
-- Módulo de apoyo: el arranque no lo carga como controlador.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animations = require(Shared:WaitForChild("Animations"))

-- Tracks del Animator actual; al cambiar de personaje se empieza de cero.
-- Ojo: no usar una tabla débil con Instances como clave. Roblox puede borrar la entrada
-- aunque el personaje siga vivo, y entonces `stop` ya no encuentra qué detener.
local currentAnimator: Animator? = nil
local tracks: { [Animations.AnimationName]: AnimationTrack } = {}

local AnimationPlayer = {}

local function getAnimator(): Animator?
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		return humanoid:FindFirstChildOfClass("Animator")
	end
	return nil
end

function AnimationPlayer.play(name: Animations.AnimationName, looped: boolean?): AnimationTrack?
	local info = Animations[name]
	if info.id == "" then
		return nil
	end
	local animator = getAnimator()
	if not animator then
		return nil
	end

	if animator ~= currentAnimator then
		currentAnimator = animator
		tracks = {}
	end

	local existing = tracks[name]
	if existing then
		existing:Play(info.fadeIn)
		-- Si aún sonaba la anterior, empieza de nuevo desde el primer cuadro.
		existing.TimePosition = 0
		return existing
	end

	-- LoadAnimation puede fallar si el id es inválido: se ignora y no rompe el juego.
	local ok, track = pcall(function()
		local animation = Instance.new("Animation")
		animation.AnimationId = info.id
		return animator:LoadAnimation(animation)
	end)
	if not ok or track == nil then
		return nil
	end

	track.Priority = info.priority
	track.Looped = looped == true
	tracks[name] = track
	track:Play(info.fadeIn)
	return track
end

function AnimationPlayer.stop(name: Animations.AnimationName)
	local track = tracks[name]
	if track then
		track:Stop()
	end
end

-- Descarga todas al entrar: así la primera vez que se usa una habilidad no llega tarde.
-- Espera a la red, por eso va en su propio hilo.
function AnimationPlayer.preload()
	task.spawn(function()
		local list: { Instance } = {}
		for _, info in Animations do
			if info.id ~= "" then
				local animation = Instance.new("Animation")
				animation.AnimationId = info.id
				table.insert(list, animation)
			end
		end
		pcall(function()
			ContentProvider:PreloadAsync(list)
		end)
		for _, animation in list do
			animation:Destroy()
		end
	end)
end

return AnimationPlayer
