--!strict
-- FriendAccessService: decide quién ve los artículos de prueba de la tienda (friendsOnly).
-- Los ven el dueño del juego y sus amigos de Roblox; en Studio, todos (para probar).
-- Es el único que escribe el atributo FriendAccess del jugador. El cliente solo lo usa para
-- dibujar; ShopService y SkinService deciden con el valor que puso el servidor.

local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Attributes = require(ReplicatedStorage.Shared.Attributes)

local FRIEND_CHECK_TRIES = 2 -- intentos de preguntar a Roblox si son amigos
local FRIEND_CHECK_RETRY_DELAY = 1 -- espera entre intentos (segundos)

local FriendAccessService = {}

local ownerId: number? = nil

-- Dueño del juego: la cuenta que lo creó, o el dueño del grupo si es de un grupo.
local function getOwnerId(): number?
	if ownerId ~= nil then
		return ownerId
	end
	if game.CreatorType == Enum.CreatorType.User then
		ownerId = game.CreatorId
	elseif game.CreatorType == Enum.CreatorType.Group then
		local ok, info = pcall(GroupService.GetGroupInfoAsync, GroupService, game.CreatorId)
		if ok and typeof(info) == "table" then
			local owner = info.Owner
			if typeof(owner) == "table" and typeof(owner.Id) == "number" then
				ownerId = owner.Id
			end
		end
	end
	return ownerId
end

local function decide(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	local owner = getOwnerId()
	if owner == nil or owner <= 0 then
		return false
	end
	if player.UserId == owner then
		return true
	end
	for attempt = 1, FRIEND_CHECK_TRIES do
		local ok, isFriend = pcall(player.IsFriendsWith, player, owner)
		if ok then
			return isFriend == true
		end
		if attempt < FRIEND_CHECK_TRIES then
			task.wait(FRIEND_CHECK_RETRY_DELAY)
		end
	end
	return false
end

function FriendAccessService.OnPlayerAdded(player: Player)
	local hasAccess = decide(player)
	if player.Parent == Players then
		player:SetAttribute(Attributes.FRIEND_ACCESS, hasAccess)
	end
end

return FriendAccessService
