# Lobby "La Plaza" (`plaza-1`)

Plaza de día y colorida donde esperan los jugadores, con formas gorditas y sin texturas ([D-27](../DECISIONES.md)). Reemplaza al plan de "El Laboratorio" y a la isla flotante.

Se dibuja en Blender y la arma `scripts/map/plaza/construir.luau` en `Workspace.Lobby`. Cómo hacerlo: [README de la plaza](../../scripts/map/plaza/README.md).

## Tamaño y lugar
- Centro en (300, 60, 6000), lejos de los mapas para que no se vean entre sí y el teléfono no cargue los dos.
- 62 mallas, 205 piezas, 244 choques invisibles y 392,652 triángulos en escena.
- El modelo se queda siempre cargado (`Persistent`), así nadie cae al volver.

## Qué hay
Apareces en el centro mirando a la mano. Los lados de la tabla son desde ahí.

| Dónde | Qué hay |
|---|---|
| Al frente | mano gigante de zombie que sale de un hoyo y sostiene el letrero "ATRAPA AL HUMANO" (falta decidir el nombre en inglés) |
| Al frente, a la derecha | 3 portales para votar: Ciudad, Esmeralda y Arcade |
| Al frente, a la izquierda | tienda: al entrar se abre el panel y al salir se cierra |
| Entre la tienda y la mano | tabla "Mejores de la semana" |
| Izquierda | práctica de habilidades (4 pedestales) y 3 muñecos |
| Derecha | 4 pedestales de poderes |
| Atrás | circuito de obstáculos |
| Esquinas de atrás | 2 trampolines |
| Alrededor | jardines, calle con coches que dan vueltas, edificios, globos en movimiento y nubes |

## Circuito de obstáculos
Plataformas numeradas, una barra que gira, un puente con empujadores, pisos azules que se apagan y una torre con un lanzador que te manda a una nube con un trofeo. No da monedas.

## Votación de mapa
- La espera dura 20 s. La votación cierra cuando quedan 6 s y ahí se pone el mapa.
- Salen tarjetas con foto abajo al centro. Se vota tocando una o metiéndose a un portal.
- Un voto por persona; se puede cambiar antes del cierre.
- Sin votos, sale al azar como antes.
- Arcade es de Estampida: solo se puede votar si hay jugadores suficientes para ese modo (3).

## Mejores de la semana
- Dos listas de 5: más rescates y más atrapados. Abajo, tus puntos y cuánto falta para reiniciar.
- **Se reinicia sola** cada lunes a las 00:00 UTC (domingo 6 p. m. en el centro de México): cada semana usa un almacén nuevo, así que no hay que borrar nada.
- Los puntos se guardan al acabar la ronda, al salir y cada minuto. Si falla, se intenta otra vez.
- Los servidores privados no suman.
- En Studio la tabla vive en memoria y se borra al detener la prueba. Para probarla: `game.ServerStorage.DevCommands:Invoke("week", "add", "TuNombre", 3, 7)` y `"week", "next"` para saltar a la semana siguiente.

## Ver la ronda
Quien llega a media ronda ve el botón **VER LA RONDA**. La cámara sigue a un jugador, las flechas cambian de jugador y SALIR regresa. Se cierra sola al acabar la ronda. Mientras miras, tu personaje se queda quieto en el lobby.

## Si te caes
Una losa invisible muy abajo de la plaza te regresa al punto de aparición. Lo hace `LobbyReturnController`.

## Luz
El constructor de la plaza pone la luz de día para todo el juego. `scripts/map/construir-patio.luau` pone luz de noche: si lo vuelves a correr, corre después la plaza.

## Etiquetas que espera el código
| Etiqueta | Atributo | Quién la usa |
|---|---|---|
| `MapPortal` | `MapId` | `MapVoteService` y `MapVoteController` |
| `WeeklyBoard` | — | `WeeklyBoardController` dibuja ahí la tabla (cara de atrás de la pieza) |
| `ShopZone` | — | `ShopController` abre y cierra la tienda |
| `TrainingPad` | `SkillId` | `TrainingService` presta esa habilidad a quien lo pisa |
| `TrainingDummy` | — | `TrainingDummies` arma ahí un muñeco |
| `BuffPractice` | `BuffId` | `BuffService` pone ahí un power-up de práctica |
| `Trampoline` | `BouncePower` | `TrampolineController` |
| `Launcher` | `Target`, `Flight` | `ObstacleController` (la torre) |
| `Obstacle` | `Kind` y sus valores | `ObstacleController` mueve coches, globos, barra, empujadores, pisos y adornos |
| `LobbyReturn` | `ReturnCFrame` | `LobbyReturnController` |

## Estado
Tabla y VER LA RONDA: comprobadas en Studio con 2 jugadores simulados (28 dic 2026). **Falta** ver la tabla en el juego publicado.

Comprobado en Studio con 1 jugador (28 dic 2026): voto por portal y por tarjeta, viaje al mapa sin caerse, tienda, trampolín, lanzador a la nube, regreso al caer y habilidad prestada. **Falta probar** en un teléfono real y con varios jugadores.
