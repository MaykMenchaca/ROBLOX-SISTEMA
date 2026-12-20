--!strict
-- Reproduce las animaciones del personaje local (más emoción).
-- id vacío = no se reproduce y no falla. Un track por Animator y nombre; la tabla de
-- animadores usa claves débiles para no retener personajes que ya se fueron.
-- Módulo de apoyo: el arranque no lo carga como controlador.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animations = require(Shared:WaitForChild("Animations"))

-- Un track por Animator y nombre. La clave es débil: cuando el Animator (con su
-- personaje) desaparece, su caché de tracks se puede recolectar.
local tracks: { [Animator]: { [Animations.AnimationName]: AnimationTrack } } = setmetatable(
	{},
	{ __mode = "k" }
) :: any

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

	local cache = tracks[animator]
	if cache == nil then
		cache = {}
		tracks[animator] = cache
	end

	local existing = cache[name]
	if existing then
		existing:Play()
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

	track.Priority = Enum.AnimationPriority.Action
	track.Looped = looped == true
	cache[name] = track
	track:Play()
	return track
end

function AnimationPlayer.stop(name: Animations.AnimationName)
	local animator = getAnimator()
	if not animator then
		return
	end
	local cache = tracks[animator]
	local track = cache and cache[name]
	if track then
		track:Stop()
	end
end

return AnimationPlayer
