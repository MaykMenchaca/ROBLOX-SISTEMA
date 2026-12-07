--!strict
-- Nombres de los remotes (mensajes cliente -> servidor).
-- El servidor (Net) crea un RemoteEvent por cada nombre de ALL dentro
-- de la carpeta FOLDER; el cliente los busca con estos mismos textos.
-- Agregar un remote = una línea aquí (la constante y su entrada en ALL).

local REQUEST_STRUGGLE = "RequestStruggle"
local REQUEST_RESCUE = "RequestRescue"

return table.freeze({
	FOLDER = "Remotes",
	REQUEST_STRUGGLE = REQUEST_STRUGGLE,
	REQUEST_RESCUE = REQUEST_RESCUE,
	ALL = table.freeze({ REQUEST_STRUGGLE, REQUEST_RESCUE }),
})
