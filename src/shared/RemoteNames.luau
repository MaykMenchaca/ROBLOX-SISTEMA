--!strict
-- Nombres de los remotes entre cliente y servidor;
-- los de servidor → cliente se envían con `Net.fireAll`.
-- El servidor (Net) crea un RemoteEvent por cada nombre de ALL dentro
-- de la carpeta FOLDER; el cliente los busca con estos mismos textos.
-- Agregar un remote = una línea aquí (la constante y su entrada en ALL).

local REQUEST_STRUGGLE = "RequestStruggle"
local REQUEST_RESCUE = "RequestRescue"
local REQUEST_GRAB = "RequestGrab"
local ROUND_AWARDS = "RoundAwards" -- servidor -> cliente
local REQUEST_SKILL = "RequestSkill"
local REQUEST_BUY_ITEM = "RequestBuyItem"
local REQUEST_EQUIP_ITEM = "RequestEquipItem"
local REQUEST_SPRINT = "RequestSprint"
local SKILL_FEEDBACK = "SkillFeedback" -- servidor -> cliente
local ROUND_MOMENT = "RoundMoment" -- servidor -> cliente
local BUFF_TAKEN = "BuffTaken" -- servidor -> cliente
local TUTORIAL_FINISHED = "TutorialFinished"
local REQUEST_MAP = "RequestMap"
local VOTE_MAP = "VoteMap"
local REQUEST_SPECTATE = "RequestSpectate"
local REQUEST_SELECT_SKILL = "RequestSelectSkill"
local REQUEST_LAMP = "RequestLamp"
local ZOMBIE_WON = "ZombieWon" -- servidor -> cliente

return table.freeze({
	FOLDER = "Remotes",
	REQUEST_STRUGGLE = REQUEST_STRUGGLE,
	REQUEST_RESCUE = REQUEST_RESCUE,
	REQUEST_GRAB = REQUEST_GRAB,
	ROUND_AWARDS = ROUND_AWARDS,
	REQUEST_SKILL = REQUEST_SKILL,
	REQUEST_BUY_ITEM = REQUEST_BUY_ITEM,
	REQUEST_EQUIP_ITEM = REQUEST_EQUIP_ITEM,
	REQUEST_SPRINT = REQUEST_SPRINT,
	SKILL_FEEDBACK = SKILL_FEEDBACK,
	ROUND_MOMENT = ROUND_MOMENT,
	BUFF_TAKEN = BUFF_TAKEN,
	TUTORIAL_FINISHED = TUTORIAL_FINISHED,
	REQUEST_MAP = REQUEST_MAP,
	VOTE_MAP = VOTE_MAP,
	REQUEST_SPECTATE = REQUEST_SPECTATE,
	REQUEST_SELECT_SKILL = REQUEST_SELECT_SKILL,
	REQUEST_LAMP = REQUEST_LAMP,
	ZOMBIE_WON = ZOMBIE_WON,
	ALL = table.freeze({
		REQUEST_STRUGGLE,
		REQUEST_RESCUE,
		REQUEST_GRAB,
		ROUND_AWARDS,
		REQUEST_SKILL,
		REQUEST_BUY_ITEM,
		REQUEST_EQUIP_ITEM,
		REQUEST_SPRINT,
		SKILL_FEEDBACK,
		ROUND_MOMENT,
		BUFF_TAKEN,
		TUTORIAL_FINISHED,
		REQUEST_MAP,
		VOTE_MAP,
		REQUEST_SPECTATE,
		REQUEST_SELECT_SKILL,
		REQUEST_LAMP,
		ZOMBIE_WON,
	}),
})
