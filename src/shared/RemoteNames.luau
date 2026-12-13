--!strict
-- Nombres de los remotes entre cliente y servidor;
-- los de servidor → cliente se envían con `Net.fireAll`.
-- El servidor (Net) crea un RemoteEvent por cada nombre de ALL dentro
-- de la carpeta FOLDER; el cliente los busca con estos mismos textos.
-- Agregar un remote = una línea aquí (la constante y su entrada en ALL).

local REQUEST_STRUGGLE = "RequestStruggle"
local REQUEST_RESCUE = "RequestRescue"
local ROUND_AWARDS = "RoundAwards" -- servidor -> cliente

return table.freeze({
	FOLDER = "Remotes",
	REQUEST_STRUGGLE = REQUEST_STRUGGLE,
	REQUEST_RESCUE = REQUEST_RESCUE,
	ROUND_AWARDS = ROUND_AWARDS,
	ALL = table.freeze({ REQUEST_STRUGGLE, REQUEST_RESCUE, ROUND_AWARDS }),
})
