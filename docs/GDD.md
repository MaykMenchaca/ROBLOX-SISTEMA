# GDD · "Atrapa al Humano"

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
| 2. Intermedio | Cuenta regresiva y votación de mapa (tarjeta o portal; un voto, se puede cambiar). Cierra cuando quedan 6 s. | 20 s |
| 3. Ventaja | Los humanos van al mapa. A los 5 s llegan los zombies, quietos, y ven la silueta de los humanos otros 5 s. | 10 s |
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
| `INTERMISSION_TIME` | 20 | s | Espera antes de la ronda |
| `VOTE_CLOSE_TIME` | 6 | s | Lo que falta de esa espera al cerrar la votación: ahí se pone el mapa |
| `HEAD_START_TIME` | 10 | s | Ventaja de los humanos |
| `REVEAL_TIME` | 5 | s | Final de la ventaja: los zombies, quietos, ven las siluetas |
| `SIGHT_PULSE_EVERY` / `SIGHT_PULSE_TIME` | 4 / 0.8 | s | A oscuras, cada cuánto y cuánto tiempo ve el zombie las siluetas |
| `BLACKOUT_EXHAUST_TIME` | 1 | s | Susto del apagón: energía a cero y esta espera para recargar |
| `INITIAL_ZOMBIE_STEPS` | 1 / 2 desde 15 / 3 desde 21 | zombies | Zombies al inicio según jugadores (D-09) |
| `ROUND_TIME` | 120 | s | Duración de la ronda |
| `RESULTS_TIME` | 8 | s | Tiempo del resultado y los premios |
| `AWARDS_MIN_SCORE` | 1 | rescates o conversiones | Mínimo para ganar Héroe o Mejor zombie |
| `AWARDS_MAX_NAMES` | 2 | nombres | Nombres visibles en una tarjeta antes del "+N" |
| `GRAB_MISS_COOLDOWN` | 0.5 | s | Espera del zombie tras un AGARRAR que falla (D-19) |
| `SPRINT_MULTIPLIER` | 1.5 | × | Velocidad al correr (D-20) *(propuesta)* |
| `SPRINT_DRAIN_TIME` | 4 | s | De energía llena a vacía corriendo *(propuesta)* |
| `SPRINT_REGEN_DELAY` | 1.5 | s | Espera antes de recargar *(propuesta)* |
| `SPRINT_REGEN_TIME` | 9 | s | De energía vacía a llena *(propuesta)* |
| `SPRINT_AUTO_RESUME` | 0.5 | fracción | Energía con la que la palanca vuelve a correr sola *(propuesta)* |
| `STICK_RUN_DISTANCE` | 95 | píxeles | Cuánto se sube la palanca para correr *(propuesta)* |
| `STICK_LOCK_DISTANCE` | 180 | píxeles | Altura del candado para seguir corriendo *(propuesta)* |
| `TRAINING_COOLDOWN` | 2 | s | Recarga al practicar habilidades en el lobby *(propuesta)* |
| `BUFF_SPAWN_INTERVAL` | 15 | s | Cada cuánto aparece un power-up *(propuesta)* |
| `BUFF_FIRST_DELAY` | 10 | s | Primer power-up tras soltar a los zombies *(propuesta)* |
| `BUFF_MAX_ACTIVE` | 3 | power-ups | Máximo a la vez *(propuesta)* |
| `BUFF_PICKUP_DISTANCE` | 6 | studs | Distancia para tomarlo *(propuesta)* |
| `SHIELD_TIME` | 3 | s | Burbuja: no te pueden agarrar *(propuesta)* |
| `SCENT_TIME` | 3 | s | Olfato: se ve al humano más cercano *(propuesta)* |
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
1. **Agarrar:** el zombie (`State` Libre) pulsa el botón AGARRAR (E en PC; D-19) y el servidor agarra al humano Libre y no Inmune más cercano a menos de `GRAB_DISTANCE`; si no hay nadie, falla y espera `GRAB_MISS_COOLDOWN`. Zombie pasa a Agarrando y el humano a Atrapado; ambos quedan quietos, cara a cara. Empieza la barra de conversión.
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
P1 nombre · ~~P4~~ (D-17) · ~~P5~~ (D-18) · ~~P2~~ (D-11) · ~~P3~~ (D-12) · ~~P8~~ (D-13) · ~~P9~~ (D-09) · ~~N2~~ (D-10).

CONCEPTO.md ya se actualizó con D-09 (antes decía "más de 12").

## 9. Ideas (ya pasadas a docs/IDEAS.md)
- Probar el mapa "Ocho con plaza central" como segundo mapa gris.
- Mostrar quién es el Paciente Cero con un aviso en pantalla al soltarlo.
- Contador de "conversiones" por jugador desde ya (base de los premios del final).

## 10. Progresión (subfase 4.1; D-17; todos los números son *(propuesta)* hasta el playtest 4.9)
Se gana jugando y se gasta en habilidades y skins. Sin Robux, cajas, azar ni niveles/XP en el MVP (solo monedas: un sistema menos que programar). El servidor calcula y paga todo.

### Monedas: fuentes
| Nombre en Config | Valor | Rango | Cuándo se paga |
|---|---|---|---|
| `ROUND_COINS` | 10 | 5–20 | Terminar la ronda, si te moviste |
| `SURVIVE_COINS` | 2 | 1–3 | Cada `SURVIVE_INTERVAL` vivo como humano, si te moviste (máx. 24 en Infección) |
| `SURVIVE_INTERVAL` | 10 s | 10–30 | Intervalo de supervivencia |
| `RESCUE_COINS` | 15 | 10–20 | Rescate |
| `RESCUE_PAID_MAX` | 4 | 3–6 | Rescates pagados por ronda (evita que dos amigos "granjeen") |
| `INFECT_COINS` | 10 | 5–15 | Convertir a un humano |
| `INFECT_PAID_MAX` | 6 | 4–10 | Conversiones pagadas por ronda |
| `HUMAN_WIN_COINS` | 20 | 15–30 | Humano vivo al ganar |
| `ZOMBIE_WIN_COINS` | 10 | 5–20 | Cada zombie si ganan los zombies |
| `CROSS_COINS` | 3 | 2–5 | Cada cruce logrado en Estampida |
| `WELCOME_COINS` | 50 | 25–100 | Una sola vez, al terminar la primera ronda |
| `GROUP_BONUS` | +10 % | 5–20 % | Miembros del grupo de Roblox (subfase 4.5) |

Meta: unas 45 monedas por ronda promedio (unas 1000 por hora). Se mide en 4.9.

### Sumideros y precios
| Qué | Nombre en Config | Precio | Rango |
|---|---|---|---|
| Bate inflable (antes empujador) | `PRICE_PUSHER` | 300 | 200–400 |
| Rugido | `PRICE_ROAR` | 300 | 200–400 |
| Skins (una de cada precio por bando) | `SKIN_PRICES` | 100 / 250 / 500 / 800 | ±30 % |

Primera skin en unas 2 rondas, primera habilidad en unas 6 (15 min), todo (3900) en unas 85 rondas (3.5 h). Comprar pide confirmación, con "Comprar" y "Cancelar" del mismo tamaño.

### 8 skins (solo colores, materiales y piezas simples soldadas; sin assets externos)

*(2026-12-19)* Estas 8 skins se quitaron del juego; se rehacen con Blender. `SKIN_PRICES` se conserva como escalera de precios.

| Bando | Skin | Cómo se hace | Precio |
|---|---|---|---|
| Humano | Uniforme | Torso blanco, piernas azul marino | 100 |
| Humano | Explorador | Beige y verde; sombrero de dos cilindros | 250 |
| Humano | Astronauta | Blanco metálico; casco de esfera transparente | 500 |
| Humano | Superhéroe | Rojo y azul; antifaz y capa de piezas planas | 800 |
| Zombie | Calaverita | Blanco y negro; flores de bolitas de colores | 100 |
| Zombie | Payaso | Colores vivos; nariz roja y pelo de esferas | 250 |
| Zombie | Luchador | Máscara y botas de dos colores | 500 |
| Zombie | Robot | Material metálico; antena de neón | 800 |

Las skins zombie conservan cabeza o manos verdes y el resplandor, para reconocer el bando. Se equipa 1 skin por bando y ninguna cambia el tamaño de colisión.

### 4 habilidades (1 equipada por bando)
| Habilidad | Se obtiene | Efecto |
|---|---|---|
| Pistola de agua (humano) | Gratis | De lejos: se va sola al zombie más cercano que se vea (también por la espalda), lo empuja poco y lo frena |
| Bate inflable (humano) | Monedas | De cerca (arco de golpe y ¡BONK!): empuja fuerte a todos los zombies del lado al que apuntes |
| Salto (zombie) | Gratis | Impulso hacia adelante |
| Rugido (zombie) | Monedas | Tras un aviso corto, deja sin energía a los humanos cercanos (D-21) |

| Nombre en Config | Valor | Rango |
|---|---|---|
| `WATER_RANGE` / `WATER_PUSH` | 30 / 8 studs | 20–40 / 5–12 |
| `WATER_COOLDOWN` | 4 s (antes 8) | 3–8 |
| `PUSHER_RANGE` / `PUSHER_PUSH` | 11 / 18 studs | 9–13 / 12–24 |
| `PUSHER_LAG_SLACK` *(propuesta)* | 1.5 studs (alcance extra que perdona el servidor; la zona del piso muestra solo `PUSHER_RANGE`) | 0–2 |
| `PUSHER_CONE` | 120° | 90–150 |
| `PUSHER_COOLDOWN` | 12 s | 10–16 |
| `PUSH_SLOW_MULTIPLIER` / `PUSH_SLOW_TIME` (las dos de arriba) | 0.5× / 1 s | 0.4–0.7 / 0.5–1.5 |
| `PUSH_PROTECTION_TIME` (el zombie no puede ser empujado otra vez) | 3 s | 2–5 |
| `LEAP_DISTANCE` / `LEAP_TIME` | 20 studs / 0.5 s | 14–24 / 0.4–0.7 |
| `LEAP_COOLDOWN` | 10 s | 8–15 |
| `ROAR_WINDUP` / `ROAR_RADIUS` | 0.4 s / 30 studs (antes 0.5 / 20) | 0.3–1 / 24–36 |
| `ROAR_WINDUP_WALK` (velocidad del zombie en el aviso) | 0.5× | 0.3–0.8 |
| `ROAR_EXHAUST_TIME` (sin energía ni recarga) | 3 s | 2–4 |
| `ROAR_SLOW_MULTIPLIER` / `ROAR_SLOW_TIME` | 0.85× / 3 s (antes 0.7 / 2) | 0.7–0.9 / 2–4 |
| `ROAR_COOLDOWN` | 18 s (antes 20) | 15–30 |

**Reglas para no romper el agarre:**
- Solo durante la ronda (no en la ventaja).
- Los humanos usan habilidad si están Libres o Inmunes; los zombies, solo Libres.
- El agua y el empujador no afectan a un zombie Agarrando: al atrapado solo lo salva un rescate.
- El rugido no afecta a Atrapados ni cambia la barra. El salto no atraviesa paredes y el agarre posterior sigue las reglas normales.
- El servidor elige los objetivos; no hay empuje a través de paredes.

**Controles:** un solo botón grande de habilidad (unos 90 px) abajo a la derecha, encima del de salto, sin tapar FORCEJEAR ni RESCATAR, con icono y recarga visible. **Bate:** un toque pega hacia el zombie más cercano; si arrastras el botón, apuntas a cualquier lado (360°), al soltar pega y si regresas al centro se cancela. **Agua:** un toque y va sola. La **barra de abajo** elige qué herramienta llevas (teclas 1 y 2; cruceta en mando) y prende la linterna (F). En PC, tecla **Q** (o arrastrar el botón con el ratón); en mando, **R1**. Las teclas siempre van al más cercano.

**Notas de la subfase 4.8 (prototipo):**
- `PUSH_TIME` = 0.25 s de duración del empuje *(propuesta)*.
- Durante el aviso del rugido el zombie camina a la mitad y no salta (D-21; antes quedaba quieto).
- La recarga se reinicia al cambiar de bando.
- Desde la 4.6 la habilidad se elige en la tienda (el botón "cambiar" se quitó).

**Notas de las subfases 4.6/4.7 (propuesta, sin probar en Studio):**
- Ids en inglés de skins y habilidades (por ejemplo `Explorer`, `Clown`, `Water`, `Pusher`); los nombres que ve el jugador van en español.
- La tienda abre en Lobby, Intermission y Results; en la ventaja y en la ronda está cerrada.
- Comprar equipa solo; tocar la skin puesta la quita.
- Con skin se esconden la ropa y los accesorios del personaje.
- Con R6 no hay manos separadas: queda el resplandor del zombie. Se recomienda R15.

**Notas de las subfases 4.4/4.5 (propuesta, sin probar en Studio):**
- Detección de quieto: `AFK_MIN_MOVE` = 8 studs, `AFK_MAX_STEP` = 60 studs y `REWARD_SAMPLE_INTERVAL` = 1 s.
- Sobrevivir paga solo en Infección; en Estampida paga el cruce (`CROSS_COINS`), no la supervivencia.
- Duración mínima para pagar ronda y victoria: `MIN_PAID_ROUND_TIME` = 45 s (rondas más cortas no pagan ronda ni victoria).
- El bono de grupo se calcula al final de la ronda sobre lo ganado, sin contar la bienvenida, y está apagado con `GROUP_ID = 0`.
- La bienvenida (`WELCOME_COINS`) no pide moverse.
- Si los datos no cargaron, esas monedas se pierden (no se guardan).

## 11. Modo Estampida (entra al MVP: D-18; números *(propuesta)* hasta el playtest)
**Mapa (D-22):** la pista [Dentro del arcade](mapas/arcade.md), de 360 studs entre zonas, con sus propios tiempos: 4 cruces de 54, 51, 48 y 45 s y 6 monedas por cruce (`src/shared/Maps.luau`). La tabla de abajo es la del patio, que solo se usa para Estampida si falta la pista.

**Reglas**
1. Los humanos empiezan en `ZonaA`; los zombies (mismo número que D-09), en la franja. Hay `HEAD_START_TIME` para ubicarse.
2. Suena el silbato, con un cartel y una flecha hacia la otra zona: hay que llegar antes de que acabe el tiempo.
3. Quien no llegue se convierte (aunque se haya quedado esperando) y pasa a la franja. Quien ya llegó puede salir a rescatar sin perder el cruce, pero pueden agarrarlo.
4. Agarre, forcejeo, rescate y habilidades funcionan igual que en Infección. Ningún agarre empieza dentro de una zona y los zombies no pueden entrar en ellas.
5. Si al acabar el tiempo hay agarres abiertos, se espera a que terminen y se dan `CROSS_GRACE_TIME` más para llegar (como máximo `CROSS_MAX_EXTENSION` en total).
6. Descanso corto y silbato de regreso. Cada cruce tiene menos tiempo.
7. **Gana el último humano en pie.** Si no queda nadie, ganan los zombies. Si tras el último cruce quedan varios, ganan todos ellos.

| Nombre en Config | Valor | Rango |
|---|---|---|
| `STAMPEDE_MIN_PLAYERS` (así empiezan 2 humanos o más) | 3 | 3–5 |
| `CROSS_TIME` (primer cruce) | 12 s | 10–15 |
| `CROSS_TIME_STEP` (menos por cruce) | 1 s | 0.5–1.5 |
| `CROSS_TIME_MIN` | 8 s | 7–10 |
| `CROSS_REST_TIME` | 5 s | 3–8 |
| `CROSS_GRACE_TIME` / `CROSS_MAX_EXTENSION` | 4 / 10 s | 3–5 / 6–12 |
| `STAMPEDE_MAX_CROSSES` (ronda de unos 2 min) | 8 | 6–10 |
| Franja: largo entre zonas × ancho (layout) | 80 × 100 studs | 70–100 × 60–120 |
| Fondo de cada zona segura (layout) | 16 studs | 12–24 |

**Elegir el modo:** se vota el mapa (D-27) y el mapa que gana decide el modo. Sin votos, el modo se alterna (Infección, Estampida, Infección…) y el mapa sale al azar entre los de ese modo, sin repetir el último si hay otro. Con menos de 3 jugadores se juega Infección y no se puede votar el mapa de Estampida.

**Para 4.2 (patio):** el layout debe servir a los dos modos: circuito para Infección y dos extremos libres para las zonas.

**Decisiones de implementación (propuesta 5.2):**
- La primera ronda es Infección; después se alterna.
- La zona cuenta por suelo: la altura no importa.
- El zombie que entra a una zona aparece fuera de ella, del lado de la franja.
- Los agarres solo ocurren durante los cruces.
- Con 1 humano, la ronda acaba al instante y gana ese humano.
- La flecha "¡AQUÍ!" es solo para humanos.
- Valores (propuesta, sin playtest): `STAMPEDE_GUARD_INTERVAL` = 0.2 s (cada cuánto se saca a los zombies de las zonas), `ZONE_PUSH_MARGIN` = 2 studs (distancia al borde al expulsar), `ZONE_SPAWN_INSET` = 3 studs (distancia mínima al borde al aparecer), `CROSS_BANNER_TIME` = 2 s (cuánto se ve el cartel).
- `CROSS_COINS`: pendiente de la subfase 4.5 (monedas por cruce).

## 12. Humanos del mapa y zombies coleccionables (D-24; subfases 4.12 y 4.14; números *(propuesta)* hasta el playtest)
**En una frase:** los jugadores siguen siendo humanos o zombies; además hay unos pocos **humanos extra** que mueve el juego, para que siempre haya a quién atrapar o rescatar. Atrapar o rescatar a cualquiera, jugador o extra, te da un **zombie que te quedas**.

**Los humanos del mapa**
1. Aparecen al empezar la ronda en puntos al azar, lejos de los zombies, de otros humanos y de las zonas seguras. Pasean, y si un zombie se acerca, huyen. Son un poco más lentos que un jugador.
2. **Eres zombie:** los atrapas con el mismo botón AGARRAR, sin forcejeo. Si hay un jugador al alcance, el botón lo agarra primero a él.
3. **Eres humano:** los rescatas con el mismo botón RESCATAR y los llevas de caballito al **refugio**, un círculo de luz que sale lejos de ti (te guía una línea). En Estampida se entregan en una zona segura. Si te atrapan, te conviertes o mueres, el humano se suelta.
4. No cuentan para ganar ni perder la ronda.

| Nombre en Config | Valor | Rango |
|---|---|---|
| `NPC_BASE_COUNT` + 1 por cada `NPC_PLAYERS_PER_EXTRA` jugadores, máximo `NPC_MAX_COUNT` | 3 + 1 cada 3, máx. 7 | 2–4 / 2–5 / 5–10 |
| `NPC_PRIZES_PER_ROUND` (zombies que puede ganar un jugador por ronda, por cualquier camino) | 2 | 1–3 |
| `NPC_RESPAWN_TIME` | 8 s | 5–15 |
| `NPC_WALK_SPEED` / `NPC_FLEE_SPEED` | 7 / 14.5 | 5–9 / 13–15.5 |
| `NPC_SCARE_DISTANCE` / `NPC_FLEE_DISTANCE` | 26 / 30 studs | 18–35 / 20–40 |
| `REFUGE_MIN_DISTANCE` / `REFUGE_RADIUS` | 80 / 7 studs | 50–120 / 5–10 |

**Qué zombie sale.** Lo sortea el servidor. Las probabilidades están siempre a la vista (en el álbum, 4.16). Es gratis y no se compra, así que no es una caja pagada (P6). Mientras no existan los 10, la probabilidad de las rarezas vacías se reparte entre las demás.

| Rareza | Sale | Cuántos | Zombies |
|---|---|---|---|
| Común | 60 % | 4 | **Karateka** (serio, saluda antes de perseguirte); por definir: 3 |
| Raro | 30 % | 3 | **Guerrero** (presumido, siempre quiere la revancha); por definir: 2 |
| Épico | 9 % | 2 | por definir |
| Legendario | 1 % | 1 | por definir |

Los dos primeros usan los modelos que ya existen, tal como están, y mientras sean de prueba solo le salen al dueño del juego y a sus amigos. A quien no le pueda salir ninguno recibe `INFECT_COINS` monedas. Los otros 8 los elige el equipo (4.13).

**Repetidos** *(propuesta, falta que el equipo lo confirme)*: no se pierden. Con 3 iguales tu zombie es **DORADO** y con 9, **NEÓN**.

**Monedas mientras no estás** *(para 4.15, sin programar)*: por hora, cada zombie distinto da 2 (común), 4 (raro), 8 (épico) o 20 (legendario); el doble si es dorado y cuatro veces si es neón. Se guardan como máximo 8 horas. Caben todos: hay un lugar por zombie distinto.

**Revisión en papel** (1 zombie por ronda y unas 22 rondas por hora, según la meta de la sección 10):
- Primera hora: unos 13 comunes, 7 raros y 2 épicos. El primer dorado sale en esa hora.
- El legendario tarda en promedio 100 zombies: unas 4.5 horas de juego. Uno de cada tres jugadores tardará más.
- Los 10 en neón: más de 40 horas. No se regala en un día ni la primera meta tarda semanas.
- Los 10 en normal dan 56 monedas por hora, y todos en neón 224: menos del 25 % de las 1000 por hora que se ganan jugando.

**Reglas fijas:** no dan ventaja en la ronda ni se venden con Robux (D-04). Tono de caricatura juvenil, sin sangre ni heridas (D-02).
