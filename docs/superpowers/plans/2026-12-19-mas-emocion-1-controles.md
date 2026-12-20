# Más emoción · Tanda 1a — Botón AGARRAR y sprint con energía — Plan de implementación

> **Para agentes:** SUB-SKILL OBLIGATORIA: `superpowers:subagent-driven-development` (método ya elegido por el orquestador). Los pasos usan casillas (`- [ ]`).

**Goal:** el zombie agarra **solo al pulsar AGARRAR** (o E) y todos (humanos y zombies) pueden **correr con Shift o un botón** gastando una barra de energía que se recarga sola.

**Architecture:** el servidor manda. `GrabService` pierde el bucle automático `checkGrabs` y gana `tryGrab(zombie)`, que valida con una regla pura nueva (`GrabRules.checkGrabRequest`) y elige al humano con `GrabRules.nearestInRange`. Un servicio nuevo **`SprintService`** lleva la energía con reglas puras (**`SprintRules`**), aplica el modificador `Sprint` de `MovementService` y publica `Stamina` y `Sprinting`. En el cliente, **`GrabButtonController`** y **`SprintController`** solo piden y muestran; un módulo de apoyo **`TouchLayout`** calcula dónde van los botones táctiles alrededor del salto.

**Tech Stack:** Luau `--!strict`, Rojo 7.7.1, Trove 1.8.0 (`ReplicatedStorage.Packages.Trove`), StyLua 2.6.0, Selene 0.33.0. Sin Lune: las reglas puras se prueban con `SelfTests` en Studio.

**Spec:** `docs/superpowers/specs/2026-12-19-mas-emocion-design.md` (secciones 1.1, 1.2 y "Aclaraciones tras la revisión").

**Orden de los planes en la rama `feat/mas-emocion`:** este plan (1a) → `2026-12-19-mas-emocion-1b-mira-y-bate.md` → `2026-12-19-mas-emocion-2-emocion.md`. Tanda 1 no cabía en 8 tareas de ≤150 líneas, así que se partió en 1a y 1b. **FOV y líneas de velocidad del sprint (1.2) y la estructura de animaciones (1.5) se movieron al plan 2** (necesitan `CameraRig`, que nace en 1b; con IDs vacíos no cambian nada visible).

## Decisiones del arquitecto (dentro de lo que el spec deja abierto)

1. **AGARRAR falla barato:** si no hay humano en rango o `tryStart` dice que no (pared, zona segura), se aplica `GRAB_MISS_COOLDOWN` (0.5 s) en la misma tabla `cooldownUntil` (se queda el valor mayor). Las demás negativas (no es zombie, no está Libre, fuera de ronda) no castigan.
2. **Sprint en todas partes** (también en el lobby), solo si el jugador está vivo y su `State` es `Libre` o `Inmune`. Si pasa a `Agarrando`, `Atrapado` o `Aturdido`, el servidor lo para (los estados mandan).
3. **La energía se llena al cambiar `Phase`** (cubre "al empezar ronda" y el `MovementService.clearAll` del cierre), al reaparecer y al cambiar `Rol`. Así el modificador `Sprint` nunca queda desfasado.
4. **Atributo extra `Sprinting` (bool)**, escrito solo por `SprintService`: el plan 2 lo usa para el FOV y las líneas de velocidad sin adivinar.
5. **Botón AGARRAR en el sitio de ¡RESCATAR!** (`UDim2.fromScale(0.95, 0.6)`, lado 0.24 del alto): el zombie nunca ve RESCATAR, así que no chocan. "Brilla" = fondo verde vivo + borde amarillo grueso + un rebote al encenderse.
6. **Botón CORRER** (texto en español, D-02) solo en pantallas táctiles, a la izquierda del botón de habilidad, misma línea de abajo; lado 72 px (pantalla chica) o 100 px (grande). La barra de energía va **bajo el personaje** (sirve para PC y celular) y solo se ve si no está llena.
7. Sin Studio en esta fase: el ciclo rojo→verde de `selftest` se cierra en la prueba final (Task 7). En cada tarea se verifica con stylua/selene/rojo build y con `grep` que los casos estén registrados.

## Global Constraints

Copiadas de `CLAUDE.md` (reglas técnicas) y del spec:

- **El servidor manda:** agarres, energía y velocidad se deciden en el servidor. El cliente **solo pide y muestra**.
- **Nunca confíes en datos del cliente:** `RequestGrab` ignora todo argumento; `RequestSprint(on)` exige `typeof(on) == "boolean"`. Frecuencia limitada con `Net.on` (`NET_MAX_PER_SECOND` para `RequestGrab`, `SPRINT_MAX_PER_SECOND` para `RequestSprint`).
- **Arquitectura:** ModuleScripts sin Knit; arranques únicos `src/server/init.server.luau` (Services: `Init()` y luego `Start()`) y `src/client/init.client.luau` (Controllers). **No se modifican los arranques.** `Start` no espera. Ningún servicio conecta `Players.PlayerAdded/PlayerRemoving` (usa `OnPlayerAdded`/`OnPlayerRemoving`).
- **Lógica pura en `src/shared/` sin `require`** (`SprintRules`, funciones nuevas de `GrabRules`), con sus casos en `src/server/Dev/SelfTests.luau` escritos **antes** del código.
- **Un solo dueño por cosa:** velocidad → solo `MovementService` (`add`/`remove` con id `"Sprint"`); `State` → `PlayerStateService` (aquí solo se **lee**); sesiones y cooldown de agarre → `GrabService`; `Stamina` y `Sprinting` → `SprintService` (una función privada por atributo); remotes → `Net`.
- **Limpieza con Trove:** Trove por jugador en `SprintService` (CharacterAdded, `Rol`, `State`) y Trove "visible" en cada controlador; todo se borra al salir, morir o esconderse.
- **APIs modernas:** `task.wait`, `task.spawn`, `task.delay`, `task.cancel`; nunca `wait()`, `spawn()` ni `delay()`.
- **Móvil primero:** botones de 64 px o más, sin tapar el joystick, saltar, habilidad, RESCATAR ni FORCEJEAR; ScreenGuis con `UiTheme.screenGui` (`CoreUISafeInsets`) y estilo de `UiTheme`.
- **Apto para todas las edades;** sin modelos del Toolbox.
- **Números del juego en `src/shared/Config.luau`** con unidad en comentario; colores y tamaños de UI como constantes locales.
- `--!strict` en todo archivo nuevo; identificadores en inglés, comentarios en español para principiantes; `type TroveObject = typeof(Trove.new())`.
- Commits Conventional Commits en español en `feat/mas-emocion`. Nada de push ni PR desde las tareas.
- **Verificación de cada tarea** (bash): `export PATH="$HOME/.rokit/bin:$PATH"; stylua --check src && selene src && rojo build -o build/test.rbxl` → sin errores. Pruebas puras (en la prueba final): Play → barra de comandos **Server** → `game.ServerStorage.DevCommands:Invoke("selftest")` → `N/N`. **No hay `rg`:** búsquedas con `grep -rnE`.

**Archivos de riesgo compartido** (solo agregar o cambiar lo indicado): `src/shared/Config.luau` (Tasks 1 y 3), `src/shared/RemoteNames.luau` (Tasks 1 y 4), `src/shared/Attributes.luau` (Task 4), `CHANGELOG.md`, `docs/ARQUITECTURA.md`, `docs/DECISIONES.md`, `docs/CONCEPTO.md`, `docs/GDD.md` (Task 8). **No se tocan:** `Net.luau`, `Types.luau`, `default.project.json`, `wally.*`, arranques, `MovementService`, `PlayerStateService`, el lobby (`scripts/map/`) ni `docs/superpowers/specs/`.

## Review Focus

1. **Spam de AGARRAR o tecla E mantenida:** `Net` corta a 15/s y cada fallo deja 0.5 s sin poder agarrar; un agarre real sigue con `GRAB_COOLDOWN` (Task 1 casos `Cooldown`; Task 7 P2).
2. **Agarre automático residual:** ningún humano queda agarrado solo por acercarse; en Estampida (cada cruce llama `enable`) tampoco (Task 1 Step 5 `grep`; Task 7 P1).
3. **Sprint mientras te agarran o te aturden:** la velocidad la mandan los estados y la energía deja de gastarse (Task 3 casos `canSprint`; Task 4 Step 3; Task 7 P5).
4. **`RequestSprint` con basura** (`nil`, `"true"`, `1`, tabla, spam on/off): se ignora o no da ventaja (sin recarga mientras alternas) (Task 3 casos `press`; Task 4 Step 4).
5. **Morir, reaparecer o cambiar de bando corriendo:** el modificador `Sprint` no sobrevive y la energía vuelve a 1 (Task 4 Step 2; Task 7 P6).

---

### Task 1: AGARRAR en el servidor — `GrabRules.checkGrabRequest`, `GrabService.tryGrab` y `RequestGrab`

**Files:**
- Modify: `src/server/Dev/SelfTests.luau` (primero; bloque `-- Botón AGARRAR (más emoción)` antes del resumen final)
- Modify: `src/shared/GrabRules.luau`
- Modify: `src/server/Services/GrabService.luau` (quitar `checkGrabs`, `loopThread` y el bucle de `enable`)
- Modify: `src/shared/Config.luau` (riesgo compartido: quitar `GRAB_CHECK_INTERVAL`; agregar `GRAB_MISS_COOLDOWN = 0.5, -- espera tras un AGARRAR fallido (segundos)`)
- Modify: `src/shared/RemoteNames.luau` (riesgo compartido: `REQUEST_GRAB = "RequestGrab"`, también en `ALL`)
- Modify: `src/server/Services/DevCommandsService.luau` (comando `grabnow`)

**Interfaces:**
- Consumes: `GrabRules.nearestInRange(origin, candidates, maxDistance): number?` y `GrabRules.Candidate` (existen); `GrabService.tryStart(zombie, human): boolean` (existe).
- Produces (`GrabRules`, sin `require`):
  - `export type GrabRequestInfo = { active: boolean, rol: string?, state: string?, busy: boolean, cooldownUntil: number?, now: number, safe: boolean }`
  - `export type GrabRequestResult = "Ok" | "NotActive" | "NotZombie" | "BadState" | "Busy" | "Cooldown" | "Safe" | "Dead" | "Miss"`
  - `GrabRules.checkGrabRequest(info: GrabRequestInfo): GrabRequestResult` — en este orden: `not active` → `"NotActive"`; `rol ~= "Zombie"` → `"NotZombie"`; `state ~= "Libre"` → `"BadState"`; `busy` → `"Busy"`; `cooldownUntil ~= nil and cooldownUntil > now` → `"Cooldown"`; `safe` → `"Safe"`; si no, `"Ok"`. (`"Dead"` y `"Miss"` los pone el servicio.)
- Produces (`GrabService`):
  - `GrabService.tryGrab(zombie: Player): GrabRules.GrabRequestResult` — **no cede**. (1) `zombie.Parent == Players` y `CharacterQuery.getAlive` → si no, `"Dead"`; (2) `checkGrabRequest({ active, rol = InfectionService.getRol(zombie), state = PlayerStateService.get(zombie), busy = GrabService.isInSession(zombie), cooldownUntil = cooldownUntil[zombie], now = os.clock(), safe = safeArea ~= nil and safeArea(root.Position) })`, si no es `"Ok"` lo devuelve sin castigo; (3) candidatos = otros jugadores con `isCandidate` y `Rol == "Humano"` y fuera de zona segura (ids = índice en la lista, como hacía `checkGrabs`); (4) `nearestInRange(root.Position, candidates, Config.GRAB_DISTANCE)` y `tryStart`; si hay agarre → `"Ok"`; si no → `cooldownUntil[zombie] = math.max(cooldownUntil[zombie] or 0, os.clock() + Config.GRAB_MISS_COOLDOWN)` y `"Miss"`.
  - `GrabService.enable()` queda en: `GrabService.endRound()` y `active = true`. `endRound` ya no cancela ningún hilo.
  - En `Start`: `Net.on(RemoteNames.REQUEST_GRAB, Config.NET_MAX_PER_SECOND, function(player: Player) GrabService.tryGrab(player) end)` (ignora argumentos).
  - `DevCommands`: `grabnow <zombie>` → devuelve el texto de `GrabService.tryGrab(player)`; agregar a `HELP`. `grab <zombie> <humano>` se queda.

- [ ] **Step 1: Escribir los casos en `SelfTests`** con `base = { active = true, rol = "Zombie", state = "Libre", busy = false, cooldownUntil = nil, now = 10, safe = false }` y un `with(over)` que copia `base` y pisa campos (11 casos):
  - `base` → `"Ok"`; `active = false` → `"NotActive"`; `rol = "Humano"` → `"NotZombie"`; `rol = nil` → `"NotZombie"`; `state = "Aturdido"` → `"BadState"`; `state = "Agarrando"` → `"BadState"`; `busy = true` → `"Busy"`; `cooldownUntil = 10.4` → `"Cooldown"`; `cooldownUntil = 10` → `"Ok"` (el borde ya pasó); `safe = true` → `"Safe"`; `active = false, rol = "Humano"` → `"NotActive"` (el orden manda).
- [ ] **Step 2: Comprobar que no compila la llamada.** `selene src` o `rojo build` pasan, pero `grep -n "checkGrabRequest" src/shared/GrabRules.luau` → nada (la función aún no existe; el `selftest` de la prueba final fallaría con "attempt to call a nil value").
- [ ] **Step 3: Implementar `GrabRules.checkGrabRequest`** y sus dos tipos.
- [ ] **Step 4: Implementar `GrabService.tryGrab`**, el `Net.on`, el nuevo `enable`, y borrar `checkGrabs`/`loopThread`. Actualizar el comentario de cabecera ("el agarre lo pide el zombie con RequestGrab; ya no hay bucle"). Config, RemoteNames y `grabnow`.
- [ ] **Step 5: Verificar.** Comando global sin errores. `grep -rnE "GRAB_CHECK_INTERVAL|checkGrabs|loopThread" src` → nada. `grep -rn "RequestGrab" src` → solo `RemoteNames` (y el controlador de la Task 2 cuando exista).
- [ ] **Step 6: Commit.** `git add src/shared/GrabRules.luau src/server/Services/GrabService.luau src/shared/Config.luau src/shared/RemoteNames.luau src/server/Services/DevCommandsService.luau src/server/Dev/SelfTests.luau && git commit -m "feat: el zombie agarra con el botón AGARRAR (validado en el servidor)"`

**Test commands:** verificación global + `grep` del Step 5; en la prueba final `selftest` y `grabnow Player1`.
**Skills:** `roblox-dev:roblox-security`, `roblox-dev:roblox-testing`.

---

### Task 2: `GrabButtonController` — botón AGARRAR que brilla y tecla E

**Files:**
- Create: `src/client/Controllers/GrabButtonController.luau`

**Interfaces:**
- Consumes: `RemoteNames.REQUEST_GRAB` (Task 1); `ActionButton.create(parent, options)` y `ActionButton.bind(trove, button, actionName, keys, onPress)`; `GrabRules.nearestInRange`; `Config.GRAB_DISTANCE`; `UiTheme` (`screenGui`, `Colors`, `darken`, `bounce`).
- Produces: `GrabButtonController.Init()` y `GrabButtonController.Start()` (los carga el arranque del cliente). Nada público más.

- [ ] **Step 1: `Init`.** `UiTheme.screenGui("GrabHud", 1)`, `Enabled = false`. `ActionButton.create` con `name = "GrabButton"`, `title = "AGARRAR"`, `color = UiTheme.darken(Colors.Zombie, 0.35)`, `position = UDim2.fromScale(0.95, 0.6)`, `sizeFraction = 0.24`, `keyHint = "E"`. Guardar la `UIStroke` del botón (`FindFirstChildOfClass("UIStroke")`) y el `BounceScale`.
- [ ] **Step 2: `Start`.** Remote con `WaitForChild` dentro de `task.spawn` (igual que `RescueController`). Un `RunService.Heartbeat`:
  - **Visible** solo si `Rol == "Zombie"`, `Phase == "Round"` y el personaje local tiene Humanoid con `Health > 0` (así se esconde en `Results`, durante los premios). Al mostrarse: Trove nuevo, `ActionButton.bind(trove, button, "Grab", { Enum.KeyCode.E, Enum.KeyCode.ButtonX }, sendGrab)` y `gui.Enabled = true` (se apaga al limpiar). Al esconderse: `trove:Clean()`.
  - **Brillo** (solo visual): si el `State` local es `Libre`, buscar con `nearestInRange(miRaíz, candidatos, Config.GRAB_DISTANCE)` entre otros jugadores con `Rol == "Humano"` y `State == "Libre"` (ids = índice, como `RescueController.findTarget`). Con objetivo: fondo `Colors.Zombie`, borde `Colors.Yellow` grosor 5 y `UiTheme.bounce(bounceScale, 1.12)` **solo al encenderse**. Sin objetivo: fondo oscuro y borde normal (`Colors.Outline`, `UiTheme.STROKE`). Si el `State` no es `Libre`: fondo `Colors.Gray`. Escribir propiedades solo cuando cambian.
  - `sendGrab()`: `remote:FireServer()` sin argumentos (el servidor elige a quién).
- [ ] **Step 3: Verificar.** Comando global sin errores. `grep -n "FireServer(" src/client/Controllers/GrabButtonController.luau` → una sola llamada y sin argumentos.
- [ ] **Step 4: Commit.** `git commit -m "feat: botón AGARRAR que brilla con un humano al alcance (E en PC)"`

**Test commands:** verificación global + `grep` del Step 3.
**Skills:** `roblox-dev:roblox-ui`.

---

### Task 3: `SprintRules` (TDD) y números del sprint

**Files:**
- Modify: `src/server/Dev/SelfTests.luau` (primero; bloque `-- Sprint (más emoción)`; `local SprintRules = require(ReplicatedStorage.Shared.SprintRules)` arriba)
- Create: `src/shared/SprintRules.luau`
- Modify: `src/shared/Config.luau` (riesgo compartido; bloque nuevo `-- Sprint con energía (más emoción; D-20, propuesta hasta el playtest)`)

**Interfaces:**
- Produces (`SprintRules`, **sin `require`**, funciones que **no modifican** la tabla que reciben: devuelven una nueva):
  - `export type SprintState = { stamina: number, sprinting: boolean, waitLeft: number, locked: boolean }` — `stamina` 0–1; `waitLeft` = segundos de espera antes de recargar; `locked` = se vació y hay que soltar.
  - `export type SprintTuning = { drainTime: number, regenDelay: number, regenTime: number }`
  - `SprintRules.full(): SprintState` → `{ stamina = 1, sprinting = false, waitLeft = 0, locked = false }`.
  - `SprintRules.press(state: SprintState, on: boolean, tuning: SprintTuning): SprintState` — `on`: si ya corre, está `locked` o `stamina <= 0`, sin cambios; si no, `sprinting = true`. `off`: `locked = false`; si corría, `sprinting = false` y `waitLeft = tuning.regenDelay`.
  - `SprintRules.step(state: SprintState, dt: number, tuning: SprintTuning): SprintState` — `dt` no número, NaN o `<= 0` → copia igual. Corriendo: `stamina -= dt / drainTime` (con `drainTime <= 0`, se vacía); al llegar a 0 → `stamina = 0`, `sprinting = false`, `locked = true`, `waitLeft = regenDelay`. Sin correr: si `waitLeft > 0` → `waitLeft = math.max(0, waitLeft - dt)` (lo que sobra no recarga); si no → `stamina = math.min(1, stamina + dt / regenTime)` (con `regenTime <= 0`, se llena). Recarga aunque siga `locked`.
  - `SprintRules.canSprint(state: string?, alive: boolean): boolean` — `alive and (state == "Libre" or state == "Inmune")`.
  - `SprintRules.rounded(stamina: number, step: number): number` — `math.clamp(math.floor(stamina / step + 0.5) * step, 0, 1)`; `step <= 0` → `math.clamp(stamina, 0, 1)`.
- Produces (`Config`): `SPRINT_MULTIPLIER = 1.5` (×), `SPRINT_DRAIN_TIME = 4` (s, de llena a vacía), `SPRINT_REGEN_DELAY = 1` (s), `SPRINT_REGEN_TIME = 5` (s, de vacía a llena), `SPRINT_TICK = 0.1` (s, cada cuánto se recalcula), `STAMINA_STEP = 0.05` (redondeo del atributo), `SPRINT_MAX_PER_SECOND = 10` (mensajes/segundo).

- [ ] **Step 1: Escribir los casos en `SelfTests`** con `t = { drainTime = 4, regenDelay = 1, regenTime = 5 }`, `near(a, b)` = `math.abs(a - b) < 1e-6` y `same(a, b)` que compara los 4 campos (28 casos):
  - `full()` = `{1, false, 0, false}` (1).
  - `press(full, true)` → `sprinting`; el original sigue `sprinting == false` (no se modifica) (2).
  - `step(corriendo, 1, t)` → `stamina` 0.75 (1).
  - `step(corriendo, 4, t)` → `stamina 0`, `sprinting false`, `locked true`, `waitLeft 1` (4).
  - Vaciado: `press(vacío, true)` sigue sin correr; `press(vacío, false)` → `locked false` y `waitLeft` sigue 1 (2).
  - `press(corriendo a 0.5, false)` → `sprinting false`, `waitLeft 1` (1).
  - Tras soltar a 0.5: `step 0.5` → `stamina 0.5`, `waitLeft 0.5`; otro `step 0.5` → `waitLeft 0`, `stamina 0.5`; `step 2.5` → `stamina 1.0`; desde 0.9, `step 10` → `stamina 1` (tope) (4).
  - `press({stamina = 0, sprinting = false, waitLeft = 0, locked = false}, true)` → no corre (1).
  - `step(x, 0, t)` y `step(x, 0/0, t)` → iguales a `x` (2).
  - `canSprint`: `("Libre", true)` y `("Inmune", true)` → true; `("Aturdido", true)`, `("Atrapado", true)`, `("Agarrando", true)`, `("Libre", false)`, `(nil, true)` → false (7).
  - `rounded(0.737, 0.05)` = 0.75; `rounded(1.02, 0.05)` = 1; `rounded(-0.1, 0.05)` = 0 (3).
- [ ] **Step 2: Comprobar que falla.** `grep -n "SprintRules" src/shared/SprintRules.luau` → el archivo no existe (en Studio, `selftest` fallaría con "SprintRules is not a valid member of Folder").
- [ ] **Step 3: Crear `src/shared/SprintRules.luau`** con las firmas de arriba (`--!strict`, comentarios para principiantes).
- [ ] **Step 4: Agregar las constantes a `Config.luau`.**
- [ ] **Step 5: Verificar.** Comando global sin errores. `grep -c "SprintRules\." src/server/Dev/SelfTests.luau` → 15 o más líneas.
- [ ] **Step 6: Commit.** `git add src/shared/SprintRules.luau src/shared/Config.luau src/server/Dev/SelfTests.luau && git commit -m "feat: reglas puras de la energía del sprint"`

**Test commands:** verificación global + `grep` del Step 5; `selftest` en la prueba final.
**Skills:** `roblox-dev:luau-strict-typing`, `roblox-dev:roblox-testing`.

---

### Task 4: `SprintService` — energía en el servidor, `RequestSprint` y atributos

**Files:**
- Create: `src/server/Services/SprintService.luau`
- Modify: `src/shared/Attributes.luau` (riesgo compartido: `STAMINA = "Stamina"`, `SPRINTING = "Sprinting"`, con comentario "solo los escribe SprintService")
- Modify: `src/shared/RemoteNames.luau` (riesgo compartido: `REQUEST_SPRINT = "RequestSprint"`, también en `ALL`)

**Interfaces:**
- Consumes: `SprintRules.*` y las constantes `SPRINT_*`/`STAMINA_STEP` (Task 3); `MovementService.add(player, "Sprint", { walkMultiplier = Config.SPRINT_MULTIPLIER })` (sin duración) y `MovementService.remove(player, "Sprint")`; `PlayerStateService.get`; `CharacterQuery.getAlive`; `Net.on`.
- Produces (`SprintService`):
  - `SprintService.request(player: Player, on: unknown)` — `typeof(on) ~= "boolean"` → ignora. `on == true` solo si `SprintRules.canSprint(PlayerStateService.get(player), CharacterQuery.getAlive(player) ~= nil)`. Aplica `SprintRules.press`.
  - `SprintService.refill(player: Player)` — estado `SprintRules.full()`, quita `Sprint` y publica.
  - Privadas, **únicas escritoras**: `setStamina(player, value: number)` (atributo `Stamina`, solo si cambió el valor redondeado con `STAMINA_STEP`) y `setSprinting(player, on: boolean)` (atributo `Sprinting` + `MovementService.add/remove` del id `"Sprint"`; solo actúa si cambia).
  - Privada `applyState(player, data, newState)`: guarda el estado, llama `setSprinting(newState.sprinting)` y `setStamina(newState.stamina)`.
  - Privada `tick(dt: number)`: para cada jugador con datos — si corre y ya no `canSprint` → `press(false)`; si corre, o `stamina < 1`, o `waitLeft > 0` → `step(dt)`; luego `applyState`. Los llenos y quietos se saltan.
- Atributos: `Stamina` (number 0–1, pasos de 0.05) y `Sprinting` (boolean), ambos en el `Player`.

- [ ] **Step 1: Atributos y remote** en `Attributes.luau` y `RemoteNames.luau`.
- [ ] **Step 2: Crear `SprintService`.**
  - `OnPlayerAdded`: datos con `SprintRules.full()`, Trove por jugador con: `player.CharacterAdded` → `refill`; `player:GetAttributeChangedSignal(Attributes.ROL)` → `refill`; `player:GetAttributeChangedSignal(Attributes.STATE)` → si corre y ya no `canSprint`, `press(false)` + `applyState`. Publicar `Stamina = 1` y `Sprinting = false`.
  - `OnPlayerRemoving`: destruir el Trove y borrar los datos (sin escribir atributos).
  - `Start`: `Net.on(RemoteNames.REQUEST_SPRINT, Config.SPRINT_MAX_PER_SECOND, function(player: Player, on: unknown) SprintService.request(player, on) end)`; `ReplicatedStorage:GetAttributeChangedSignal(Attributes.PHASE)` → `refill` de todos (decisión 3); bucle en `task.spawn`: `task.wait(Config.SPRINT_TICK)`, `dt` medido con `os.clock()`, `pcall(tick, dt)` con `warn` si falla (como `RoundService`).
- [ ] **Step 3: Revisar el dueño de la velocidad.** `grep -rnE "WalkSpeed|JumpHeight" src/server/Services/SprintService.luau` → nada. `grep -rn "\"Sprint\"" src/server` → solo `SprintService`.
- [ ] **Step 4: Verificar.** Comando global sin errores. En la prueba final (Task 7) se lanzan desde la barra del cliente `game.ReplicatedStorage.Remotes.RequestSprint:FireServer(x)` con `x = nil`, `"true"`, `1`, `{}` → nada cambia y la consola del servidor sin errores.
- [ ] **Step 5: Commit.** `git commit -m "feat: SprintService con energía llevada por el servidor"`

**Test commands:** verificación global + `grep` del Step 3.
**Skills:** `roblox-dev:roblox-security`, `roblox-dev:roblox-architecture`.

---

### Task 5: `TouchLayout` y `SprintController` — botón CORRER mantenido y Shift

**Files:**
- Create: `src/client/TouchLayout.luau` (módulo de apoyo; el arranque no lo carga)
- Modify: `src/client/Controllers/SkillController.luau` (mover `jumpRect` y la cuenta de `place` a `TouchLayout`; mismo resultado en pantalla)
- Create: `src/client/Controllers/SprintController.luau`

**Interfaces:**
- Consumes: `RemoteNames.REQUEST_SPRINT`, `Attributes.STATE`, `Attributes.PHASE` (Task 4); `ActionButton.create`; `UiTheme`.
- Produces (`TouchLayout`, rectángulos en píxeles relativos a la `ScreenGui` que se pasa; todas las ScreenGuis usan `UiTheme.screenGui`):
  - `TouchLayout.jumpRect(screenGui: ScreenGui): (Vector2, Vector2)` — la función actual de `SkillController`, sin cambios.
  - `TouchLayout.skillRect(screenGui: ScreenGui): (Vector2, Vector2)` — (esquina de arriba a la izquierda, tamaño) del botón de habilidad, con la misma cuenta que hoy hace `place` (borde derecho en `jumpPos.X - GAP`, abajo en `top + side`). Las constantes (`SMALL_SCREEN`, `JUMP_*`, `BUTTON_*`, `GAP`, `EDGE`, `RESCUE_BOTTOM`) se mudan aquí.
  - `TouchLayout.sprintRect(screenGui: ScreenGui): (Vector2, Vector2)` — cuadrado de lado `SPRINT_SMALL = 72` o `SPRINT_LARGE = 100` (pantalla chica si el lado corto ≤ `SMALL_SCREEN`), borde derecho en `skillPos.X - GAP`, misma línea de abajo que el botón de habilidad.
  - `SkillController.place` queda en: `pos, size = TouchLayout.skillRect(gui)`; `root.Size = UDim2.fromOffset(size.X, size.Y)`; `root.Position = UDim2.fromOffset(pos.X + size.X, pos.Y + size.Y)` (ancla 1,1, igual que hoy).
- Produces (`SprintController`): `Init()` y `Start()`; nada público.

- [ ] **Step 1: Crear `TouchLayout`** y cambiar `SkillController.place` para usarlo (borrar de `SkillController` lo que se mudó).
- [ ] **Step 2: `SprintController.Init`.** `UiTheme.screenGui("SprintHud", 3)`. Botón con `ActionButton.create` (`name = "SprintButton"`, `title = "CORRER"`, `color = Colors.Orange`, `position`/`sizeFraction` cualquiera, `touchOnly = true`) y después pisar `SizeConstraint = RelativeXY`, `Size` y `Position` con `TouchLayout.sprintRect` (ancla 1,1, como la habilidad). Recolocar al cambiar `AbsoluteSize` de la ScreenGui.
- [ ] **Step 3: Mantener presionado.** Un solo `setHeld(on: boolean)` que, si cambia, hace `remote:FireServer(on)`.
  - Botón: `button.InputBegan` con `UserInputType.Touch` o `MouseButton1` y estado `Begin` → `setHeld(true)` y guardar ese `InputObject`; su `input.Changed` → cuando `input.UserInputState == Enum.UserInputState.End` → `setHeld(false)` (funciona aunque el dedo salga del botón).
  - PC/mando: `ContextActionService:BindActionAtPriority("Sprint", handler, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)`; `Begin` → `setHeld(true)`; `End` o `Cancel` → `setHeld(false)`; devuelve `Sink` (Shift ya no activa el bloqueo de mouse de Roblox mientras se corre: aceptado).
  - Al reaparecer (`CharacterAdded`) o al esconder el botón: `held = false` sin mandar nada (el servidor ya llenó y paró).
- [ ] **Step 4: Visibilidad del botón** (solo táctil): `gui.Enabled` si hay personaje vivo, `State ~= "Atrapado"` y `Phase ~= "Results"`. Se revisa al cambiar `State`, `Phase` o el personaje (sin trabajo por cuadro). La tecla Shift se enlaza siempre (en el lobby también se corre).
- [ ] **Step 5: Verificar.** Comando global sin errores. `grep -n "jumpRect" src/client/Controllers/SkillController.luau` → nada (vive en `TouchLayout`). `grep -n "FireServer" src/client/Controllers/SprintController.luau` → una sola llamada, con un booleano.
- [ ] **Step 6: Commit.** `git commit -m "feat: botón CORRER (mantener) y Shift para correr"`

**Test commands:** verificación global + `grep` del Step 5.
**Skills:** `roblox-dev:roblox-ui`.

---

### Task 6: Barra de energía bajo el personaje

**Files:**
- Modify: `src/client/Controllers/SprintController.luau`

**Interfaces:**
- Consumes: atributos `Stamina` y `Sprinting` (Task 4); `UiTheme.Colors`, `UiTheme.corner`, `UiTheme.stroke`.
- Produces: nada público.

- [ ] **Step 1: Crear la barra** (una vez, en `Init`): `BillboardGui` "StaminaBar" en `PlayerGui` (`ResetOnSpawn = false`, `AlwaysOnTop = true`, `LightInfluence = 0`, `Size = UDim2.fromScale(3, 0.35)` en studs, `StudsOffset = Vector3.new(0, -3.3, 0)`, `Enabled = false`); fondo `Colors.Panel` con esquinas y borde; relleno `Colors.Yellow` de ancho = energía.
- [ ] **Step 2: Conectar.** En `CharacterAdded` (y el personaje actual) se pone `Adornee` = `HumanoidRootPart` (con `WaitForChild` de 5 s dentro de `task.spawn`). Al cambiar `Stamina`: leer con `typeof == "number"` y sin NaN; relleno con tween lineal de `SPRINT_TICK` s; color `Colors.Red` si `< 0.25`, si no `Colors.Yellow`; `Enabled` solo si `< 0.999` y hay `Adornee`.
- [ ] **Step 3: Verificar.** Comando global sin errores.
- [ ] **Step 4: Commit.** `git commit -m "feat: barra de energía del sprint bajo el personaje"`

**Test commands:** verificación global.
**Skills:** `roblox-dev:roblox-ui`.

---

### Task 7: Prueba en Studio

**Files:** ninguno (si algo falla se arregla en la tarea dueña y se repite). **Se ejecuta una sola vez al final de las 3 tandas, coordinada por el orquestador** (sin pruebas largas por tanda); esta tarea deja la lista.

- [ ] **Step 1:** `rojo build -o build/test.rbxl`, abrir en una **copia local** (nunca Team Create), Play → `selftest` → `N/N`.
- [ ] **Step 2:** Local Server con **3 jugadores**, `zombie Player1`, en `Round`:
  - **P1** Player1 camina hasta pegarse a Player2 sin pulsar nada → **no** hay agarre. Con Player2 a ≤ 6 studs el botón AGARRAR brilla; al pulsarlo (o E) hay agarre normal (barra, FORCEJEAR, rescate como siempre).
  - **P2** Pulsar AGARRAR sin nadie cerca y enseguida acercarse y volver a pulsar en < 0.5 s → no agarra; después de 0.5 s sí. Mantener E apretada no dispara agarres en ráfaga.
  - **P3** Repetir P1 en Estampida (`mode stampede`): agarra solo con el botón y nunca dentro de una zona.
  - **P4** Sprint: Player2 mantiene Shift → corre a ×1.5 (`speed Player2` → 24) y la barra baja en ~4 s; al vaciarse deja de correr aunque siga apretado; hay que soltar y volver a apretar. Tras soltar, 1 s quieta y se llena en ~5 s.
  - **P5** Player2 corriendo es agarrado → queda quieto (`speed` → 0) y la energía deja de bajar; Player1 (zombie) también corre con Shift; aturdido no corre.
  - **P6** Morir/resetear corriendo y cambiar de bando corriendo → al volver, barra llena y velocidad normal.
  - **P7** Emulador de teléfono horizontal (iPhone SE y una tablet): CORRER no tapa saltar, habilidad, RESCATAR ni FORCEJEAR; se mantiene con el dedo y suelta al levantarlo aunque se deslice fuera.
  - **P8** Barra del cliente: `RequestSprint:FireServer(nil)`, `("true")`, `(1)`, `({})` y `RequestGrab:FireServer({}, 5)` → sin errores en el servidor.
- [ ] **Step 3:** Anotar en el PR qué pasó en P1–P8.

**Test commands:** los de arriba.
**Skills:** `roblox-dev:roblox-testing`.

---

### Task 8: CHANGELOG y documentos (D-19, D-20, CONCEPTO, ARQUITECTURA, GDD)

**Files:**
- Modify: `CHANGELOG.md`, `docs/DECISIONES.md`, `docs/CONCEPTO.md`, `docs/ARQUITECTURA.md`, `docs/GDD.md` (riesgo compartido)

- [ ] **Step 1: `CHANGELOG.md`** bajo `## [Sin publicar]`:
  - `### Cambiado`: "El zombie ya no agarra solo al acercarse: ahora pulsa el botón AGARRAR (E en PC), que brilla cuando tiene un humano al alcance. Si falla, espera medio segundo."
  - `### Agregado`: "Correr: todos pueden correr más rápido manteniendo Shift (PC) o el botón CORRER (celular), con una barra de energía que se gasta en 4 s y se recarga sola."
- [ ] **Step 2: `docs/DECISIONES.md`:** nueva **D-19 · 2026-12-19 · El agarre empieza con el botón AGARRAR** (reemplaza la primera parte de D-15; distancia `GRAB_DISTANCE`, fallo con `GRAB_MISS_COOLDOWN` 0.5 s; "Reset o muerte del atrapado cuenta como conversión" sigue; lo pidió Mayk) y **D-20 · 2026-12-19 · Sprint con energía para humanos y zombies** (mantener, ×1.5, 4 s de gasto, 1 s de espera, 5 s de recarga; deja de ser habilidad). En D-15, agregar al título "*(primera parte reemplazada por D-19)*".
- [ ] **Step 3: `docs/CONCEPTO.md`:** paso 1 de la mecánica ("El zombie se acerca a un humano y pulsa AGARRAR"); en la tabla de habilidades, quitar la fila **Sprint** y agregar debajo: "Correr con energía es un control de todos (D-20), no una habilidad."
- [ ] **Step 4: `docs/ARQUITECTURA.md`:** `GrabService` (ya no detecta solo: `tryGrab` por `RequestGrab`; `GRAB_MISS_COOLDOWN`); fila nueva `SprintService` (dueño de la energía, `Stamina` y `Sprinting`; usa `MovementService`, `PlayerStateService`) y su flecha; filas `GrabButtonController`, `SprintController` y `TouchLayout` (apoyo); `SprintRules` en el árbol de `src/shared`; atributos `Stamina` y `Sprinting`; matriz de remotes con `RequestGrab` (sin argumentos; `Net` 15/s; reglas de `checkGrabRequest`; elige al humano Libre más cercano) y `RequestSprint(on: boolean)`; quitar "No hay `RequestGrab`" de la fila de `RequestStruggle`; comando `grabnow`; tabla de un solo dueño: "Energía del sprint → SprintService".
- [ ] **Step 5: `docs/GDD.md`:** sección 7 paso 1 (agarrar con botón); tabla: quitar `GRAB_CHECK_INTERVAL`, agregar `GRAB_MISS_COOLDOWN` 0.5 s y los números `SPRINT_*` *(propuesta)*.
- [ ] **Step 6: Commit.** `git commit -m "docs: botón AGARRAR y sprint con energía (D-19, D-20)"`

**Test commands:** `grep -nE "D-19|D-20" docs/DECISIONES.md` y `grep -nE "RequestGrab|SprintService" docs/ARQUITECTURA.md` → aparecen.
**Skills:** —
