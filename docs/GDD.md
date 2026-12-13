# GDD · "El Zombie" (nombre provisional, P1)

Versión 1 · 2026-12-05 · estado: borrador hasta aprobación

Describe lo que **ya existe** en el prototipo (subfases 2.2 a 2.4) y lo que viene. Lo no decidido va marcado *(propuesta)*. Concepto completo: [CONCEPTO.md](CONCEPTO.md). Decisiones: [DECISIONES.md](DECISIONES.md).

## 1. Visión en 3 frases
- Es "el juego del recreo": un zombie persigue a todos y cada persona que atrapa se vuelve zombie.
- Las rondas son cortas, se entienden en 10 segundos y caben en un clip de TikTok.
- Apto para todas las edades: zombies de caricatura, sin sangre. (En Fase 3 se suma el agarre con rescate, que es lo que nos diferencia.)

## 2. Bucle de una ronda
Todo lo decide el servidor. Los números salen de `src/shared/Config.luau`.

| Paso | Qué pasa | Duración |
|---|---|---|
| 1. Lobby | Espera a tener jugadores suficientes. HUD: "Esperando jugadores (1/2)". | hasta 2 jugadores |
| 2. Intermedio | Cuenta regresiva. | 15 s |
| 3. Ventaja | Los humanos van al mapa. El Paciente Cero se queda en el lobby con brillo verde. | 10 s |
| 4. Ronda | El zombie entra al mapa y persigue. Tocar = convertir al instante. | 120 s |
| 5. Resultados | Se ve quién ganó y los premios de la ronda; luego todos vuelven al lobby. | 8 s |

Duración total de un ciclo: unos 2.5 minutos (más rápido que los 3 min de CONCEPTO; se ajusta en el playtest 2.6).

## 3. Paciente Cero y conversión
- Al empezar se elige al azar al **Paciente Cero** (1 hasta 14 jugadores, 2 desde 15, máximo 3 con más de 20: D-09). Siempre queda al menos 1 humano.
- Al terminar la ventaja, el zombie aparece en el punto de `Spawns` **más lejano a los humanos**, para no perder la ventaja.
- **Conversión (prototipo):** el servidor revisa cada 0.1 s; si un zombie está a 5 studs o menos de un humano vivo, ese humano pasa a zombie al instante. El cliente no manda nada.
- Quien se convierte recibe el brillo verde. Si alguien se cae o muere, reaparece en el mapa con el mismo bando. Quien entra a mitad de ronda espera en el lobby.
- Todos corren a la misma velocidad: 16 studs/s (D-12).

## 4. Condiciones de victoria
- **Ganan los humanos** si al terminar el tiempo queda al menos 1 humano, o si todos los zombies se van de la partida.
- **Ganan los zombies** si no queda ningún humano (convertidos o desconectados).
- Pantalla de resultados con premios: existe (3.6): Héroe, Mejor zombie, Último sobreviviente/Sobrevivientes; sin monedas.

## 5. Mapa gris "Anillo con atajos"
Detalle en [mapas/gris.md](mapas/gris.md). Resumen:
- 124 x 124 studs, 21 piezas grises, pasillo de 20 de ancho alrededor de 4 bloques, con 2 pasos en cruz y una plazoleta central.
- 8 puntos de aparición repartidos por los pasillos. Una vuelta completa son unos 25 s; un atajo ahorra unos 6 s.
- Pensado para correr en círculos sin callejones. Es solo para probar la persecución: el patio low poly viene en la subfase 4.3 (ver SUBFASES).
- Pendiente de playtest 2.6: si se puede huir 60 s o más, si se usan los atajos y si el tamaño se siente justo.

## 6. Tabla de Config (todo provisional hasta el playtest 2.6)

| Nombre | Valor | Unidad | Qué hace |
|---|---|---|---|
| `MIN_PLAYERS` | 2 | jugadores | Mínimo para empezar una ronda |
| `INTERMISSION_TIME` | 15 | s | Espera antes de la ronda |
| `HEAD_START_TIME` | 10 | s | Ventaja de los humanos |
| `INITIAL_ZOMBIE_STEPS` | 1 / 2 desde 15 / 3 desde 21 | zombies | Zombies al inicio según jugadores (D-09) |
| `ROUND_TIME` | 120 | s | Duración de la ronda |
| `RESULTS_TIME` | 8 | s | Tiempo del resultado y los premios |
| `AWARDS_MIN_SCORE` | 1 | rescates o conversiones | Mínimo para ganar Héroe o Mejor zombie |
| `AWARDS_MAX_NAMES` | 2 | nombres | Nombres visibles en una tarjeta antes del "+N" |
| `GRAB_CHECK_INTERVAL` | 0.1 | s | Cada cuánto se buscan agarres |
| `GRAB_FACE_DISTANCE` | 3 | studs | Separación cara a cara al agarrar |
| `NET_MAX_PER_SECOND` | 15 | mensajes/s | Tope por jugador y remote (anti-inundación) |
| `MAP_FALLBACK_RADIUS` | 60 | studs | Radio de respaldo si no hay mapa |
| `MAP_FALLBACK_MIN_RADIUS` | 25 | studs | Radio mínimo, para no caer sobre el lobby |
| `SPAWN_HEIGHT_OFFSET` | 3 | studs | Altura extra al aparecer |
| `ZOMBIE_HIGHLIGHT_COLOR` | (60, 220, 90) | RGB | Color del resplandor del zombie |
| `GRAB_BAR_MAX_DISTANCE` | 120 | studs | Hasta dónde se ven la barra y los textos de efectos de otros jugadores (studs) |
| `FX_BURST_PARTICLES` | 12 | partículas | Partículas por ráfaga |
| `FX_TEXT_TIME` | 1 | s | Duración de los textos flotantes (¡ZOMBIE!, ¡LIBRE!) |
| `FX_SOUND_MAX_DISTANCE` | 80 | studs | A partir de esta distancia no se oye |
| `CAMERA_SHAKE_TIME` | 0.25 | s | Duración de la sacudida de cámara |
| `CAMERA_SHAKE_STRENGTH` | 0.3 | studs | Desplazamiento máximo de la cámara |

## 7. Agarre y rescate (decisiones D-11 a D-16; números provisionales hasta el playtest 3.8)
Borrador: se confirma tras el playtest 2.6. Todo lo decide el servidor; el cliente solo pide ("agarrar", "forcejear", "rescatar") y muestra. El "agarre" es una atrapada de juego (un abrazo torpe de zombie de caricatura): sin morder ni dolor.

### Flujo
1. **Agarrar:** el zombie (`State` Libre) toca a un humano Libre y no Inmune a menos de `GRAB_DISTANCE`. Zombie pasa a Agarrando y el humano a Atrapado; ambos quedan quietos, cara a cara. Empieza la barra de conversión.
2. **Forcejear:** el atrapado toca el botón grande "¡FORCEJEAR!" (o Espacio). Cada toque válido resta `STRUGGLE_REDUCTION` a la barra; los toques más rápidos que `STRUGGLE_MIN_INTERVAL` se ignoran, sin castigo. Forcejear **no libera solo**: gana tiempo para que llegue ayuda.
3. **Rescatar:** un humano Libre a menos de `RESCUE_DISTANCE` del atrapado ve el botón "¡RESCATAR!" y lo toca (E en PC; D-16). El agarre se cancela; el zombie queda Aturdido `STUN_TIME`; el rescatado queda Inmune `IMMUNITY_TIME`; ambos humanos reciben impulso de velocidad. El rescatador suma 1 rescate y monedas extra *(3.6 y 5.x)*.
4. **Convertir:** si la barra llega al final, el atrapado se vuelve zombie (velocidad `ZOMBIE_SPEED_CONVERTED`) y sigue jugando de inmediato; nadie se queda mirando.
5. **Soltar:** tras cualquier fin de agarre el zombie espera `GRAB_COOLDOWN` antes de poder agarrar otra vez.

### Qué ve cada jugador
| Quién | Ve y siente |
|---|---|
| Zombie | Brazos hacia adelante, barra sobre el atrapado; no se puede mover. Aturdido: estrellitas girando y mensaje "¡Mareado!". |
| Atrapado | Barra grande arriba, botón FORCEJEAR enorme (zona del pulgar), vibración y sacudida de cámara leves. Siempre tiene algo que hacer. |
| Rescatador | Aro amarillo en el atrapado y botón RESCATAR al estar cerca; al rescatar, "+rescate" y monedas. |
| Resto | Barra roja visible sobre el atrapado y un icono de alarma: invita a ayudar o a huir. El Inmune parpadea con burbuja azul. |

### Casos borde
- **Zombie ya agarrando:** no agarra a un segundo humano; los demás en rango se ignoran.
- **Rescatador agarrado mientras corre hacia el rescate:** pasa a Atrapado y su petición de rescate se rechaza.
- **Dos rescatadores a la vez:** gana la primera petición válida; la segunda se ignora sin error, y solo el primero cuenta el rescate.
- **Zombie se desconecta o cae:** el atrapado queda libre con `IMMUNITY_TIME`. **El atrapado se desconecta:** el zombie queda Libre, sin aturdimiento.
- **Fin de ronda durante un agarre:** se limpia todo; una conversión a medias no cuenta. Si la barra se llena justo antes del fin y era el último humano, ganan los zombies.
- **Atrapado se reinicia, muere o cae al vacío:** cuenta como conversión (D-15); el zombie queda Libre con `GRAB_COOLDOWN`.
- **Agarrar a alguien Inmune o Aturdido/Atrapado:** se rechaza.

### Tabla de Config del agarre *(provisional hasta el playtest 3.8; `RESCUE_COINS` sigue en propuesta)*
| Nombre | Valor | Unidad | Qué hace |
|---|---|---|---|
| `GRAB_CONVERSION_TIME` | 3 | s | Tiempo de la barra si no se forcejea (D-11) |
| `STRUGGLE_REDUCTION` | 0.1 | s por toque | Cuánto retrocede la barra con cada toque válido (D-11) |
| `STRUGGLE_MIN_INTERVAL` | 0.2 | s | Mínimo entre toques que cuentan (máx. 5 por segundo) |
| `GRAB_DISTANCE` | 6 | studs | Distancia máxima para agarrar (incluye margen por retraso de red) |
| `RESCUE_DISTANCE` | 6 | studs | Distancia máxima del rescatador al atrapado |
| `RESCUE_DISTANCE_MARGIN` | 2 | studs | Tolerancia del servidor por latencia (acepta hasta `RESCUE_DISTANCE` + margen) |
| `STUN_TIME` | 2 | s | Aturdimiento del zombie tras un rescate |
| `STUN_SPEED_MULTIPLIER` | 0.5 | × | Velocidad del zombie aturdido (camina a la mitad, sin saltar; D-14) |
| `IMMUNITY_TIME` | 2 | s | Inmunidad del rescatado (D-13) |
| `RESCUE_BOOST_MULTIPLIER` | 1.3 | x | Impulso de velocidad de rescatado y rescatador (16 pasa a unos 21) |
| `RESCUE_BOOST_TIME` | 2.5 | s | Duración del impulso |
| `ZOMBIE_SPEED_PATIENT_ZERO` | 16 | studs/s | Velocidad del Paciente Cero |
| `ZOMBIE_SPEED_CONVERTED` | 16 | studs/s | Velocidad de los convertidos (D-12) |
| `GRAB_COOLDOWN` | 1 | s | Espera del zombie tras soltar antes de agarrar otra vez |
| `RESCUE_COINS` | 15 | monedas | Premio al rescatador (se ajusta con la economía, 5.x) |

## 8. Decisiones abiertas que tocan este documento
P1 nombre · ~~P2~~ (D-11) · ~~P3~~ (D-12) · ~~P8~~ (D-13) · ~~P9~~ (D-09) · ~~N2~~ (D-10).

CONCEPTO.md ya se actualizó con D-09 (antes decía "más de 12").

## 9. Ideas (ya pasadas a docs/IDEAS.md)
- Probar el mapa "Ocho con plaza central" como segundo mapa gris.
- Mostrar quién es el Paciente Cero con un aviso en pantalla al soltarlo.
- Contador de "conversiones" por jugador desde ya (base de los premios del final).
