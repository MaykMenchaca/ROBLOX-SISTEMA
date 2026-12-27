# Lobby "Isla flotante" (`lobby-6`)

Isla en el cielo donde esperan los jugadores, con estilo de plaza urbana de noche: materiales oscuros y luces de neón verde y morado. La construye `scripts/map/construir-lobby.luau` (978 piezas, máximo 1200) en `Workspace.Lobby`.

## Cómo construirlo
1. En Studio (modo edición), guarda una versión del lugar.
2. Ejecuta el script una vez. Repetirlo rehace el lobby sin duplicar.
3. Se respeta el `SpawnLocation` que ya exista fuera de `Mapa` (solo se mueve al centro); si no hay, crea `LobbySpawn`.

La luz de noche la pone `scripts/map/construir-patio.luau`, porque es la misma para todo el juego.

## Dónde está
Centro en (300, ·, 260), con el pasto en Y = 60. Mide 160 de diámetro y queda a más de 60 studs del patio.

## Qué hay
El jugador aparece en el centro mirando al sur (su izquierda es el este).

| Zona | Qué hay |
|---|---|
| Centro | punto de aparición en una plaza con aros de luz y caminos a la tienda, el tablero y el letrero |
| Sur | portal de luz y letrero gigante "ATRAPA AL HUMANO", en dos renglones |
| Suroeste | "PRUEBA LOS PODERES" (4 pedestales) y parkour de 5 saltos |
| Oeste | tablero "Siguiente ronda" (texto fijo por ahora) con bancas |
| Noroeste | "PRUEBA LAS HABILIDADES": 4 pedestales y 3 muñecos |
| Este | kiosco "TIENDA" decorativo |
| Sureste | 2 trampolines |
| Norte | sillones, guirnaldas de focos y 3 cascadas |
| Debajo | rocas, cristales, nubes e islotes de adorno |

## Si te caes
Una losa invisible (Y 14 a 22) te regresa al punto de aparición. Lo hace `LobbyReturnController`.

## Etiquetas que espera el código
| Etiqueta | Atributo | Quién la usa |
|---|---|---|
| `Trampoline` | `BouncePower` | `TrampolineController` |
| `LobbyReturn` | `ReturnCFrame` | `LobbyReturnController` |
| `BuffPractice` | `BuffId` | `BuffService` pone ahí un power-up de práctica |
| `TrainingPad` | `SkillId` | `TrainingService` presta esa habilidad a quien lo pisa |
| `TrainingDummy` | — | `TrainingDummies` arma ahí un muñeco |
