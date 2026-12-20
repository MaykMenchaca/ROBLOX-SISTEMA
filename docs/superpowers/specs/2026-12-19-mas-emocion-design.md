# Diseño — Más emoción: controles, sensación y lobby isla

Fecha: 2026-12-19 · Pidió y decidió: MaykMenchaca · Escribió: Claude (orquestador)

## Por qué

Los amigos de Mayk probaron la versión 12. Mayk quiere que el juego se sienta **más emocionante** ("más dopamínico"). Para eso, cada acción que se repite tiene que dar una respuesta clara: apuntar y darle al zombie, golpearlo con el bate, agarrar y correr. También pidió algunos arreglos:

- La pistola de agua dispara hacia donde mira el personaje; **no se puede apuntar**.
- El "bate" (empujador inflable) es una esfera rosa sin objeto en la mano y sin animación.
- El agarre automático no se siente justo: quiere un **botón de agarrar**.
- Falta un **botón de correr**.
- El lobby tiene cosas de escuela. Lo escolar va solo en el mapa; el lobby debe ser **neutro pero llamativo**.
- Las skins actuales se quitan; se harán después en Blender con Mayk.

**Cuenta como éxito:** al probar con amigos se siente bien apuntar, golpear, agarrar y correr. Cada momento importante (darle a alguien, rescatar, convertir, escapar por poco, el final de la ronda) tiene su propia respuesta, y el juego no se siente saturado.

**Anti-meta:** llenar todo de partículas y sonidos. La investigación (roblox-game-design §6 y el caso de "dopamine overload") dice que el exceso quema a los jugadores. Los efectos son cortos, solo en momentos importantes y nunca tapan el juego.

## Decisiones de Mayk (2026-12-19)

1. **Botón AGARRAR.** El zombie agarra solo al presionar el botón, con la misma distancia de hoy (`GRAB_DISTANCE` = 6). **Reemplaza la primera parte de D-15** ("el agarre empieza solo al acercarse"). La parte de "Reset o muerte del atrapado cuenta como conversión" sigue igual.
2. **Sprint:** se mantiene presionado, con barra de energía que se recarga sola. Lo tienen **humanos y zombies**. Cambia CONCEPTO.md, donde Sprint era una habilidad de humano.
3. **Mira:** cruz en el centro de la pantalla, como en los shooters. El agua va a donde apunta la cruz.
4. **Lobby:** isla flotante en el cielo, colorida y sin nada de escuela.
5. **Entrega:** 4 tandas seguidas (controles → emoción → lobby y skins → power-ups). Fotos y subida al lugar DESARROLLADOR al final; las pruebas con amigos van al final.
6. **Animaciones:** se hacen como animaciones de Roblox (editor o generador de Studio). Las **sube Mayk desde su cuenta**, porque una animación solo funciona en juegos del mismo dueño.

Llamadas de Claude (Mayk puede corregirlas):
- El "bate" se vuelve **bate inflable** de juguete. El ID interno `Pusher` y su precio no cambian; solo cambian el nombre visible y el aspecto.
- La pestaña Skins se queda con un letrero "Próximamente".
- El botón AGARRAR está siempre visible para el zombie y **brilla** cuando hay un humano a su alcance. Si falla, espera `GRAB_MISS_COOLDOWN` = 0.5 s. En PC también funciona con la tecla **E**.
- Sprint con **Shift** en PC y con un botón junto al de saltar en celular.

## Enfoques considerados

- **Tandas:** (a) **3 tandas seguidas con prueba al final** — elegida: avanza rápido y cada tanda es un PR revisable; (b) probar cada tanda — más lento; (c) un solo paquete — más difícil encontrar errores.
- **Animaciones:** (a) **animaciones de Roblox subidas por el dueño** — elegida: se ven mejor y son el método estándar; (b) mover con código — rígido, choca con las articulaciones nuevas del avatar (AnimationConstraint) y habría que rehacerlo.
- **Mira:** (a) **cruz fija al centro con cámara al hombro** — elegida por Mayk ("como en los shooters"), funciona igual en celular y PC; (b) apuntar donde se toca — difícil en celular; (c) ayuda fuerte para apuntar — se queda como ayuda **pequeña** dentro de (a).

## Tanda 1 — Controles (PR 1)

### 1.1 Botón AGARRAR (servidor manda)
- Se quita el ciclo automático `checkGrabs` de `GrabService`. Nuevo remote cliente→servidor `RequestGrab` (sin datos), con tope de frecuencia en `Net`.
- El servidor valida que el zombie esté vivo, en estado Libre, en ronda activa, sin cooldown de agarre y fuera de zona segura. Después elige al **humano Libre más cercano** dentro de `GRAB_DISTANCE` (con su margen de latencia actual) y llama a `GrabService.tryStart`. Para elegir, reutiliza `GrabRules.nearestInRange`.
- Si no hay nadie: falla y aplica `GRAB_MISS_COOLDOWN` (0.5 s). El cooldown normal de agarre (`GRAB_COOLDOWN`) no cambia.
- Cliente: botón grande "AGARRAR" solo visible para zombies en ronda activa. Brilla (contorno/escala) cuando el cliente ve a un humano Libre a `GRAB_DISTANCE` o menos; esa estimación es solo visual. Tecla E en PC. Se esconde durante los premios, como los demás botones.
- La Estampida usa el mismo agarre: hereda el botón.

### 1.2 Sprint con energía
- Nuevo remote `RequestSprint(on: boolean)`. Se valida el tipo; tiene tope de frecuencia.
- El servidor lleva la energía de cada jugador (0–1). Mientras corre, la gasta en `SPRINT_DRAIN_TIME` = 4 s (de llena a vacía). Al soltar, espera `SPRINT_REGEN_DELAY` = 1 s y recarga en `SPRINT_REGEN_TIME` = 5 s. Con la energía en 0 deja de correr y hay que soltar el botón para volver a empezar.
- Correr aplica el modificador `Sprint` de `MovementService` con `walkMultiplier` = `SPRINT_MULTIPLIER` = 1.5. Ese modificador ya está contemplado en las pruebas de `MovementRules`. Los estados Agarrando, Atrapado y Aturdido siguen mandando sobre la velocidad.
- La energía se publica en el atributo `Stamina` del jugador, redondeada y sin mandar de más (≤ 10 cambios por segundo). Al morir, al cambiar de bando y al empezar ronda se llena.
- Cliente: botón SPRINT junto al de saltar (celular) y Shift (PC). Lleva una barrita de energía cerca del botón o bajo el personaje. Al correr, el FOV sube un poco (+8) con una transición corta y aparecen líneas de velocidad sutiles en los bordes.
- Las pruebas puras (gastar, recargar, espera, tope) van en un `SprintRules` compartido.

### 1.3 Cruz y pistola de agua
- Cuando un humano tiene equipada la pistola y la ronda está activa: cruz en el centro de la pantalla, cámara un poco detrás del hombro (`Humanoid.CameraOffset`) y el personaje gira con la cámara, como en los shooters. Fuera de eso, todo vuelve a la normalidad.
- Al disparar, el cliente manda la **dirección de la cruz**: un rayo desde la cámara por el centro de la pantalla hacia el punto del mundo, convertido en dirección desde el personaje. Viaja como argumento de `RequestSkill`.
- El servidor valida la dirección: un número de 3 componentes, finito, normalizado y no hacia abajo de forma absurda. Si es inválida, usa la dirección del personaje. Busca zombies en un **cono angosto** (`WATER_AIM_CONE` = 12°) alrededor de esa dirección, hasta `WATER_RANGE`, **con línea de vista** (raycast que ignora personajes). Esa es la ayuda pequeña para apuntar. El chorro se dibuja hacia el punto apuntado.
- Si le da a alguien, el servidor avisa **solo al tirador** con el nuevo remote servidor→cliente `SkillFeedback` ("hit"). El cliente muestra en la cruz la marca de "le diste" (una X que se agranda y desaparece) y un sonido.
- La pistola **se ve en la mano**: un modelo sencillo de partes (juguete de colores), creado por el servidor y soldado a la mano derecha mientras esté equipada. Así la ven todos.

### 1.4 Bate inflable
- Mismo efecto y números del empujador (`PUSHER_*`). Cambia lo visible: nombre "Bate inflable" y un modelo de bate de juguete en la mano (partes, colores vivos) mientras esté equipado.
- Al usarlo: animación de batear (o un respaldo si todavía no hay ID, ver 1.5), sonido "¡bonk!" y texto flotante "¡BONK!" sobre el zombie golpeado. La esfera rosa se cambia por un arco corto de golpe.

### 1.5 Animaciones (estructura)
- Nuevo módulo compartido `Animations.luau`, igual que `Sounds.luau`: nombre → `{ id: string }`. Si el `id` está vacío, no se reproduce nada y nada falla.
- Nombres: `WaterAim` (sostener y apuntar), `WaterShoot`, `BatSwing`, `ZombieGrab`, `ZombieLeap`, `ZombieRoar`.
- Se reproducen con el `Animator` del personaje. Las de acción las reproduce el cliente dueño, porque se replican solas.
- Claude crea las animaciones en la copia local de Studio (editor o `generate_animation`) y deja instrucciones para que Mayk las publique desde su cuenta y pegue los IDs, o se los pase a Claude. Hasta entonces el juego funciona sin ellas, y el bate usa un respaldo: el modelo del bate gira con un tween.

## Tanda 2 — Emoción (PR 2)

Todo el efecto visual vive en el cliente. El servidor solo manda el aviso de qué pasó, por un remote o atributos que ya existen.

- **Marca de impacto y "¡BONK!":** ver 1.3 y 1.4.
- **Rachas:** cada rescate o conversión después del primero de la misma ronda muestra al jugador "¡x2 RESCATES!" o "¡x3 CONVERSIONES!", con un color que sube de tono, un sonido y monedas que vuelan a la píldora de monedas. El conteo sale de `RoundStatsService`.
- **"¡POR POCO!":** si un atrapado se libera (rescate o forcejeo) con la barra en `NEAR_MISS_PROGRESS` = 0.8 o más, la víctima y su rescatador ven "¡POR POCO!" y un temblor corto.
- **Últimos 10 segundos:** número grande en el centro (10…1) con un tic por segundo. La tarjeta de tiempo late en rojo. Se aplica a Infección y a cada cruce de Estampida.
- **Conversión:** el zombie que convierte ve "¡CONVERTIDO!" con confeti verde corto (reutiliza `GrabFxController`).
- **Sonidos nuevos** en `Sounds.luau`: `Hit`, `Bonk`, `Streak`, `Tick`, `NearMiss`, `SprintStart`. Son audio de la Creator Store, nunca modelos. Con el `id` vacío no suenan.
- Límite: como máximo un texto grande en pantalla a la vez. Si llegan varios, se muestra el último. Todo dura 1.5 s o menos.

## Tanda 3 — Lobby isla y skins (PR 3)

### 3.1 Lobby isla flotante
- Se reescribe `scripts/map/construir-lobby.luau`. Mismo centro horizontal (300, 260); la isla flota alto (parte de arriba cerca de Y = 60) y debajo tiene rocas colgantes y cascadas que caen a nubes.
- Va lo llamativo y neutro de antes: letrero 3D "EL ZOMBIE", arco arcoíris, tablero de "Siguiente ronda", puesto de la TIENDA, trampolines, mini obby y pelotas. **Se quita todo lo escolar** (mochilas, etc.).
- Quien cae de la isla vuelve al punto de aparición del lobby mediante una parte de regreso bajo la isla, sin morir. Se respeta o mueve el `SpawnLocation`, como hoy. Máximo 1200 piezas. `Version` = "lobby-2".
- El lobby queda a más de `AFK_MAX_STEP` (60) studs del patio, para que el teletransporte no cuente como movimiento.

### 3.2 Quitar skins
- Se quitan los 8 artículos de skin de `SHOP_ITEMS`/`SHOP_ORDER` y sus looks de `SkinLooks`. `SkinService` y los atributos de equipado se quedan funcionando con el catálogo vacío, listos para las skins de Blender.
- Lo que ya se haya comprado en las pruebas no se rompe: el ID desconocido se ignora.
- La pestaña Skins de la tienda muestra "Próximamente".

## Tanda 4 — Power-ups en el patio (PR 4)

Lo pidió Mayk el 2026-12-19 ("pequeños buffies"). Eligió los 4. Va después de la tanda 3 y antes de subir para probar.

**Por qué:** una recompensa sorpresa en el mapa engancha (curiosidad, carreras de "yo lo agarro primero") y obliga a moverse por todo el patio. El riesgo es el desbalance y el caos; por eso son pocos, cortos y fáciles de leer.

| Buff (`id`) | Quién lo puede tomar | Efecto |
|---|---|---|
| Rayo (`Energy`) | Todos | Llena la energía de sprint (usa la API de energía de la tanda 1) |
| Burbuja (`Shield`) | Humanos | `SHIELD_TIME` = 3 s sin poder ser agarrado. Burbuja visible alrededor del personaje |
| Recarga (`Recharge`) | Humanos | La habilidad equipada queda lista al instante (`SkillService.resetCooldown`) |
| Olfato (`Scent`) | Zombies | `SCENT_TIME` = 3 s viendo al humano Libre más cercano a través de las paredes (contorno visible solo para ese zombie) |

Reglas (llamadas de Claude, provisionales hasta el playtest):
- Solo en **Infección**, durante la fase de ronda (no en la ventaja ni en la Estampida, para no tocar sus zonas).
- **Puntos fijos**: partes invisibles con la etiqueta `BuffSpawn` en el patio. Se agregan a `construir-patio.luau` (8 puntos repartidos por las 3 rutas, `Version` "patio-4"). Si el mapa no tiene ninguno, no aparecen buffs y nada falla.
- Como máximo `BUFF_MAX_ACTIVE` = 3 a la vez. Cada `BUFF_SPAWN_INTERVAL` = 15 s aparece uno en un punto libre al azar, con un tipo al azar con el mismo peso. El primero sale 10 s después de soltar a los zombies.
- **Se toma al tocarlo.** El servidor valida que el jugador esté vivo, en estado `Libre`, a `BUFF_PICKUP_DISTANCE` = 6 studs o menos, y que su bando pueda usarlo. Si no puede (un humano toca Olfato), el buff no desaparece. Un buff tomado desaparece para todos.
- Burbuja: se guarda en un atributo del jugador (`ShieldUntil`), y `GrabService` rechaza agarrar a un humano con burbuja activa (el botón AGARRAR no brilla con él). Se cae al terminar el tiempo, al ser convertido o al acabar la ronda.
- Olfato: el servidor elige al objetivo y lo pone en un atributo del zombie (`ScentTarget` = UserId); el cliente de ese zombie dibuja un `Highlight` siempre visible. Se quita a los 3 s o si el objetivo deja de ser humano.
- Al terminar la ronda se borran todos los buffs y efectos.
- Lo visible: esfera flotante que gira y sube y baja, con el color y el ícono del buff (Rayo amarillo, Burbuja celeste, Recarga azul, Olfato verde). Al tomarla: sonido `BuffPickup` y texto grande con el nombre ("¡BURBUJA!"), respetando el límite de un texto grande a la vez de la tanda 2.
- Las reglas puras (elegir punto libre, quién puede tomar qué, vencimientos) van en un `BuffRules` compartido con pruebas en SelfTests.

## Documentos que se actualizan

- `docs/DECISIONES.md`: entrada nueva D-19 (botón AGARRAR, reemplaza la primera parte de D-15) y D-20 (sprint con energía para todos). Mayk lo pidió el 2026-12-19.
- `docs/CONCEPTO.md`: tabla de habilidades (Sprint deja de ser habilidad y pasa a ser control de todos) y botón de agarrar.
- `CHANGELOG.md` en cada tanda; `docs/mapas/lobby.md` en la tanda 3.

## Restricciones

- El servidor manda en agarres, energía y aciertos; el cliente solo pide y muestra. Se validan tipo, rango y frecuencia en los remotes nuevos.
- Móvil primero: botones de 64 px o más, sin tapar el joystick ni chocar con saltar o habilidad; se usan `CoreUISafeInsets` y el estilo de `UiTheme`.
- Una sola fuente de velocidad: `MovementService`. La limpieza (modelos en la mano, cámara, conexiones) va con Trove, también al morir o salir.
- APIs modernas (`task.*`); nada del Toolbox con scripts; los modelos de la pistola y el bate se hacen con partes.

## Aclaraciones tras la revisión (llamadas de Claude, provisionales hasta el playtest)

- **La pistola es la misma habilidad `Water`**, no un arma nueva: un disparo por uso y su recarga. Para que el cono angosto no la vuelva frustrante, `WATER_AIM_CONE` = 12° **reemplaza** a `WATER_CONE` (60°) y `WATER_COOLDOWN` baja de 8 a **4 s**. El bate sigue con su cono amplio (`PUSHER_CONE`).
- **Cuándo se activa el modo apuntar:** humano vivo con `Water` equipada, en fase de ventaja o de ronda (`Phase`). Si tiene el bate equipado, no hay cruz ni cámara al hombro. El modo apuntar no esconde los botones de SPRINT ni de habilidad.
- **Un solo dueño de `Humanoid.CameraOffset` en el cliente:** un módulo nuevo `CameraRig` guarda el desplazamiento base (hombro o cero) y le suma el temblor. `GrabEffects` deja de escribir `CameraOffset` directamente y le pide el temblor a `CameraRig`. Lo mismo pasa con "¡POR POCO!".
- **Sprint no existe hoy como habilidad:** no hay nada que quitar de la tienda ni de `SKILLS`. Solo existe el modificador de `MovementService`, que se reutiliza.
- **AGARRAR:** el servidor exige que el zombie esté en estado `Libre`. Se puede agarrar durante el salto o la preparación del rugido, porque saltar y agarrar es un combo divertido. `GRAB_COOLDOWN` y `GRAB_MISS_COOLDOWN` son **por zombie** y se aplican en el servidor, así que valen igual para la tecla E y para el botón. El tope de frecuencia de `Net` para `RequestGrab` es `NET_MAX_PER_SECOND`.
- **Animaciones vacías no bloquean el PR 1:** con el `id` vacío, el bate usa un tween del modelo y los demás no reproducen nada. Los IDs se pegan cuando Mayk los publique.
- **Regreso al caer de la isla:** las partes de regreso llevan la etiqueta `LobbyReturn` (CollectionService). Un controlador de cliente nuevo, `LobbyReturnController`, lleva al personaje local al `SpawnLocation` del lobby cuando toca una (el personaje propio lo mueve el cliente). El resto de la lógica de aparición no cambia.

## Queda a juicio de quien construye

- Posiciones exactas de los botones AGARRAR, SPRINT y habilidad alrededor de saltar, respetando las restricciones.
- La forma exacta de los modelos de la pistola y el bate, y de la isla.
- Detalles de las líneas de velocidad y del dibujo de la marca de impacto.
- Qué IDs de audio de la Creator Store usar (o dejarlos vacíos si no se puede buscar).
