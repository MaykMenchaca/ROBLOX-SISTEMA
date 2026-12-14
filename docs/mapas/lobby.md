# Lobby "Plaza de bienvenida" (`lobby-1`)

Plaza donde esperan los jugadores. Lo construye `scripts/map/construir-lobby.luau` (unas 830 piezas, máximo 1200), en `Workspace.Lobby`, separada del patio.

## Cómo construirlo
1. En Studio (modo edición), guarda una versión del lugar.
2. Ejecuta el script una vez. Repetirlo rehace el lobby sin duplicar.
3. Se respeta el `SpawnLocation` que ya exista fuera de `Mapa` (solo se mueve al centro); si no hay, crea `LobbySpawn` (Neutral, sin escudo ni daño).

## Dónde está
Centro en (300, 0, 260), interior de 120 × 90 (el patio queda al norte, a unos 100 studs). `MapService.sendToLobby` no cambia: reaparecer con `LoadCharacter` coloca al jugador en el SpawnLocation.

## Qué hay
| Zona | Qué hay |
|---|---|
| Centro | punto de aparición sobre un blanco de colores; los jugadores miran al sur |
| Sur | letrero gigante "EL ZOMBIE" de cubos de colores sobre la barda, y el arco de arcoíris con globos |
| Oeste | tablero grande "Siguiente ronda" (texto fijo por ahora) con bancas |
| Este | puesto de "TIENDA" decorativo con toldo, mostrador, estantes y moneda |
| Norte | mirador con escalera y telescopio mirando al patio, tras una valla de barrotes |
| Esquinas | trampolines (etiqueta `Trampoline`), mini obby de 5 saltos, pelotas grandes de adorno, árboles, bancas, faroles y guirnaldas |

Bardas de 14 con barrera invisible arriba: nadie sale. Todo el adorno es plano o sin colisión; el centro y los caminos quedan libres.
