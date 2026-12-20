# Más emoción · Tanda 4 — Power-ups en el patio (Rayo, Burbuja, Recarga, Olfato) — Plan de implementación

> **Para agentes:** SUB-SKILL OBLIGATORIA: `superpowers:subagent-driven-development` (método ya elegido por el orquestador). Los pasos usan casillas (`- [ ]`).

**Goal:** durante la ronda de Infección aparecen esferas de power-up en 8 puntos fijos del patio; quien la toca (y puede usarla) recibe un efecto corto: **Rayo** llena la energía, **Burbuja** protege 3 s del agarre, **Recarga** deja lista la habilidad y **Olfato** deja al zombie ver 3 s al humano más cercano a través de las paredes.

**Architecture:** el servidor manda. Un servicio nuevo **`BuffService`** lleva todo: lee los puntos con la etiqueta `BuffSpawn`, crea una parte invisible por buff en `Workspace.Buffs` (atributo `BuffId`), revisa cada 0.15 s quién está a ≤ 6 studs **con las posiciones del servidor** (no hay remote cliente → servidor) y aplica el efecto. Los efectos usan a sus dueños: energía → `SprintService.topUp` (nuevo), recarga → `SkillService.resetCooldown`, burbuja → atributo `ShieldUntil` (que `GrabService` lee con una regla pura), olfato → atributo `ScentTarget`. Reglas puras en **`BuffRules`**. En el cliente, **`BuffController`** dibuja las esferas y el aviso al tomar (remote servidor → cliente `BuffTaken`), y **`BuffFxController`** dibuja la burbuja y el contorno del Olfato.

**Tech Stack:** Luau `--!strict`, Rojo 7.7.1, Trove 1.8.0, StyLua 2.6.0, Selene 0.33.0. Sin Lune: pruebas puras con `SelfTests`.

**Spec:** `docs/superpowers/specs/2026-12-19-mas-emocion-design.md` (sección "Tanda 4").

**Orden:** se ejecuta en `feat/mas-emocion` **después** de los planes 1a, 1b, 2 y 3. Consume con estos nombres exactos: `SprintRules.SprintState`, `SprintService` (`applyState`, datos por jugador) y `GrabButtonController` (1a); `GrabService.tryGrab` y su filtro de candidatos (1a); `Net.fireClient`, `GrabEffects.playUiSound` (1b); `HudController.announce`, `Config.MOMENT_TEXT_TIME` (2).

## Decisiones del arquitecto (dentro de lo que el spec deja abierto)

1. **Tomar = estar a ≤ `BUFF_PICKUP_DISTANCE` del centro de la esfera**, revisado por el servidor cada `BUFF_PICKUP_TICK` = 0.15 s. No se usa `Touched` (un tramposo puede fingir toques) ni hay remote: el cliente no puede pedir nada. Si varios están en rango, gana el más cercano. El buff se quita de la lista **antes** de aplicar el efecto: nunca lo toman dos.
2. **Un solo hilo por ronda** en `BuffService`: revisa tomas en cada vuelta y, cuando toca (`nextSpawnAt`), intenta crear un buff. Si ya hay 3 o no hay punto libre, se salta ese intento y espera otros 15 s.
3. **Cuándo hay buffs:** `BuffRules.isActivePhase(Phase, Mode)` = `Phase == "Round"` y `Mode == "Infection"`. `BuffService` escucha los atributos `Phase` y `Mode` de `ReplicatedStorage` (como `SkillService`); no se toca `RoundService`. El primero sale `BUFF_FIRST_DELAY` = 10 s después de entrar a `Round` (es cuando se suelta a los zombies).
4. **Rayo no corta el sprint:** `SprintService.refill` (1a) para al jugador; por eso se agrega `SprintService.topUp`, que llena sin cambiar `sprinting`.
5. **Olfato sin humano Libre:** el buff se gasta igual y sale el aviso, pero no hay contorno (caso raro: casi fin de ronda).
6. **Burbuja la ven todos** (la dibuja cada cliente siguiendo el `HumanoidRootPart`; parte local anclada movida en `RenderStepped`, sin soldaduras a personajes ajenos). **Olfato solo lo ve ese zombie** (`Highlight` local).
7. **Aviso solo para quien toma:** remote `BuffTaken(buffId)` con `Net.fireClient`; texto grande por `HudController.announce` (un solo texto grande a la vez, regla de la tanda 2) y sonido `BuffPickup` (`id = ""`).
8. **Comandos de prueba** `buffnow [tipo]` (crea uno ya) y `buff <tipo> <jugador>` (aplica el efecto sin distancia) para que la prueba en Studio no espere 15 s.

## Global Constraints

Copiadas de `CLAUDE.md` (reglas técnicas) y del spec:

- **El servidor manda:** aparición, toma, efectos y vencimientos se deciden en el servidor. El cliente **solo muestra**. No hay remote cliente → servidor nuevo; `BuffTaken` es servidor → cliente con sumidero `Net.on` vacío, y el cliente valida su argumento con `BuffRules.isBuffId`.
- **Nunca confíes en datos del cliente:** la toma usa la posición que ve el servidor; atributos leídos con `typeof` y sin NaN.
- **Arquitectura:** ModuleScripts sin Knit; arranques únicos `src/server/init.server.luau` (Services: `Init()` y luego `Start()`) y `src/client/init.client.luau` (Controllers). **No se modifican los arranques.** `Start` no espera. Ningún servicio conecta `Players.PlayerAdded/PlayerRemoving` (usa `OnPlayerAdded`/`OnPlayerRemoving`).
- **Lógica pura en `src/shared/` sin `require`** (`BuffRules`, `SprintRules.topUp`), con sus casos en `src/server/Dev/SelfTests.luau` escritos **antes** del código.
- **Un solo dueño por cosa:** buffs, `ShieldUntil`, `ScentTarget` y la parte `Workspace.Buffs` → `BuffService` (una función privada escritora por atributo); energía → `SprintService`; recarga → `SkillService`; agarres → `GrabService` (solo **lee** `ShieldUntil`); velocidad → `MovementService` (aquí no se toca); `State` → `PlayerStateService` (solo se lee); textos grandes → `HudController.announce`; remotes → `Net`.
- **Limpieza con Trove:** Trove por jugador en `BuffService`; Trove por esfera, por burbuja y por contorno en el cliente. Al acabar la ronda se borran todos los buffs y efectos; también al salir el jugador.
- **APIs modernas:** `task.wait`, `task.spawn`, `task.delay`, `task.cancel`; nunca `wait()`, `spawn()` ni `delay()`.
- **Móvil primero y anti-meta:** esferas sencillas, una conexión de animación para todas, efectos cortos (3 s), un texto grande a la vez. Sin Neon en el mapa; sin modelos del Toolbox.
- **Apto para todas las edades.** Números del juego en `src/shared/Config.luau` con unidad en comentario; colores y tamaños visuales como constantes locales del controlador.
- `--!strict` en todo archivo nuevo; identificadores en inglés, comentarios en español para principiantes; `type TroveObject = typeof(Trove.new())`.
- Commits Conventional Commits en español en `feat/mas-emocion`. Nada de push ni PR desde las tareas.
- **Verificación de cada tarea** (bash): `export PATH="$HOME/.rokit/bin:$PATH"; stylua --check src && selene src && rojo build -o build/test.rbxl` → sin errores. Pruebas puras (en la prueba final): Play → barra **Server** → `game.ServerStorage.DevCommands:Invoke("selftest")` → `N/N`. **No hay `rg`:** búsquedas con `grep -rnE`.

**Archivos de riesgo compartido** (solo agregar o cambiar lo indicado): `src/shared/Config.luau`, `src/shared/Attributes.luau` (Task 1), `src/shared/RemoteNames.luau` (Task 2), `src/shared/Sounds.luau` (Task 4), `src/server/Dev/SelfTests.luau` (Tasks 1, 2 y 4), `CHANGELOG.md`, `docs/ARQUITECTURA.md`, `docs/GDD.md` (Task 7). También los tocan otros planes de la rama: `GrabService.luau`, `SprintService.luau`, `SkillService.luau`, `GrabButtonController.luau`, `scripts/map/construir-patio.luau`. **No se tocan:** `Net.luau`, `Types.luau`, `default.project.json`, `wally.*`, arranques, `RoundService`, `MovementService`, `PlayerStateService`, el lobby, `docs/superpowers/specs/`.

## Review Focus

1. **Dos jugadores llegan a la vez a la misma esfera:** solo uno la recibe; la esfera desaparece para todos (decisión 1; Task 2 Step 3; Task 6 P2).
2. **Humano parado sobre un Olfato (o zombie sobre una Burbuja):** la esfera no desaparece y la puede tomar después alguien del otro bando (Task 1 casos `canTake`/`canPickUp`; Task 6 P3).
3. **Fin de ronda con buffs en el mapa o burbuja/olfato activos:** no queda ninguna esfera, ni `ShieldUntil`, ni `ScentTarget`, ni contorno (Task 2 `clearAll`; Task 3 Step 3; Task 6 P6).
4. **Humano con burbuja es el más cercano y hay otro humano en rango:** AGARRAR agarra al otro; el botón no brilla si el único cerca tiene burbuja (Task 3 Step 2; Task 5 Step 3; Task 6 P4).
5. **Mapa sin puntos `BuffSpawn` (patio-3 o lugar de pruebas) y Estampida:** no aparece nada y la consola queda limpia (Task 1 casos `pickFreeSpot`/`isActivePhase`; Task 6 P7).

---

### Task 1: `BuffRules` (TDD), números, atributos y 8 puntos `BuffSpawn` en el patio

**Files:**
- Modify: `src/server/Dev/SelfTests.luau` (primero; bloque `-- Power-ups (más emoción)`; `local BuffRules = require(ReplicatedStorage.Shared.BuffRules)` arriba)
- Create: `src/shared/BuffRules.luau`
- Modify: `src/shared/Config.luau` (riesgo compartido; `local BUFFS` arriba como `SKILLS` y bloque `-- Power-ups (más emoción; propuesta hasta el playtest)`)
- Modify: `src/shared/Attributes.luau` (riesgo compartido)
- Modify: `scripts/map/construir-patio.luau`, `docs/mapas/patio.md`

**Interfaces:**
- Produces (`BuffRules`, **sin `require`**):
  - `export type BuffId = "Energy" | "Shield" | "Recharge" | "Scent"`
  - `export type Takers = "All" | "Humano" | "Zombie"`
  - `export type BuffDef = { takers: Takers }`
  - `export type PickupInfo = { alive: boolean, state: string?, rol: string?, distance: number, maxDistance: number }`
  - `BuffRules.isBuffId(value: unknown, defs: { [string]: BuffDef }): boolean` — `typeof(value) == "string"` y `defs[value] ~= nil`.
  - `BuffRules.canTake(def: BuffDef?, rol: string?): boolean` — `def` nil → false; `"All"` → `rol == "Humano" or rol == "Zombie"`; si no, `rol == def.takers`.
  - `BuffRules.canPickUp(info: PickupInfo, def: BuffDef?): boolean` — `alive`, `state == "Libre"`, `distance == distance and distance <= maxDistance` y `canTake(def, rol)`.
  - `BuffRules.pickFreeSpot(total: number, occupied: { [number]: boolean }, roll: number): number?` — libres = índices `1..total` sin `occupied`, en orden; ninguno → nil; `roll` NaN → 0; índice = `free[math.clamp(math.floor(roll * #free) + 1, 1, #free)]`.
  - `BuffRules.pickKind(order: { BuffId }, roll: number): BuffId?` — misma cuenta de índice; lista vacía → nil.
  - `BuffRules.isShielded(value: unknown, now: number): boolean` — número, no NaN y `value > now`.
  - `BuffRules.isActivePhase(phase: string?, mode: string?): boolean` — decisión 3.
- Produces (`Config`): `BUFFS` (`{ [string]: BuffRules.BuffDef }`, congelada: `Energy = All`, `Shield = Humano`, `Recharge = Humano`, `Scent = Zombie`), `BUFF_ORDER = { "Energy", "Shield", "Recharge", "Scent" }` (mismo peso), `BUFF_MAX_ACTIVE = 3` (buffs), `BUFF_SPAWN_INTERVAL = 15` (s), `BUFF_FIRST_DELAY = 10` (s), `BUFF_PICKUP_DISTANCE = 6` (studs), `BUFF_PICKUP_TICK = 0.15` (s), `SHIELD_TIME = 3` (s), `SCENT_TIME = 3` (s), `BUFF_SPAWN_TAG = "BuffSpawn"`, `BUFF_FOLDER = "Buffs"`.
- Produces (`Attributes`): `SHIELD_UNTIL = "ShieldUntil"` (Player; hora de `GetServerTimeNow`), `SCENT_TARGET = "ScentTarget"` (Player zombie; UserId), `BUFF_ID = "BuffId"` (parte del buff), con el comentario "solo los escribe BuffService".

- [ ] **Step 1: Escribir los casos en `SelfTests`** (`defs = Config.BUFFS`, `order = Config.BUFF_ORDER`, `base = { alive = true, state = "Libre", rol = "Humano", distance = 5, maxDistance = 6 }` con un `with(over)`; 41 casos):
  - `isBuffId`: `"Energy"` true; `"Nope"`, `5`, `nil` false (4).
  - `canTake`: `(Energy, "Humano")`, `(Energy, "Zombie")`, `(Shield, "Humano")`, `(Scent, "Zombie")` true; `(Energy, nil)`, `(Shield, "Zombie")`, `(Recharge, "Zombie")`, `(Scent, "Humano")`, `(nil, "Humano")` false (9).
  - `canPickUp(·, defs.Shield)`: `base` true; `distance = 6` true; `distance = 6.1`, `distance = 0/0`, `alive = false`, `state = "Inmune"`, `state = "Atrapado"`, `rol = "Zombie"` false (8).
  - `pickFreeSpot`: `(0, {}, 0.5)` nil; `(3, {}, 0)` 1; `(3, {}, 0.99)` 3; `(3, {[1]=true,[3]=true}, 0.7)` 2; `(2, {[1]=true,[2]=true}, 0.3)` nil; `(3, {}, 0/0)` 1; `(3, {}, 1)` 3 (7).
  - `pickKind`: `({}, 0.5)` nil; `(order, 0)` `"Energy"`; `(order, 0.5)` `"Recharge"`; `(order, 0.999)` `"Scent"` (4).
  - `isShielded(·, 10)`: `10.5` true; `10`, `nil`, `"11"`, `0/0` false (5).
  - `isActivePhase`: `("Round", "Infection")` true; `("HeadStart", "Infection")`, `("Round", "Stampede")`, `(nil, nil)` false (4).
- [ ] **Step 2: Comprobar que falla:** `src/shared/BuffRules.luau` no existe (en Studio, `selftest` fallaría con "BuffRules is not a valid member of Folder").
- [ ] **Step 3: Crear `BuffRules`**, Config y Attributes (`Config` ya hace `require` de `SkillRules` para tipar; igual con `BuffRules`).
- [ ] **Step 4: Puntos en el mapa** (`construir-patio.luau`): `VERSION = "patio-4"` (y la cabecera); `local BUFF_TAG = "BuffSpawn"` junto a `TRAMPOLINE_TAG`; sección nueva `-- 3.9b Puntos de power-up (8): 3 en el callejón norte, 2 en la plaza norte y 3 en el callejón sur` con `box("B" .. i, x - 1, x + 1, 2, 4, z - 1, z + 1, INVISIBLE, "Buff")` en `(-70, -106)`, `(0, -106)`, `(70, -106)`, `(-24, -52)`, `(24, -52)`, `(-70, 106)`, `(0, 106)`, `(70, 106)`. En `build`: `if piece.kind == "Buff" then CollectionService:AddTag(part, BUFF_TAG) end` (el resto ya lo hace la rama de no sólidos). Carpeta `BuffSpawns` en el paso 1) igual que `Spawns`. La revisión de choques de la sección 4 también revisa `kind == "Buff"`. Si un punto choca, moverlo ≤ 6 studs por la misma ruta y anotarlo en `patio.md`.
- [ ] **Step 5: `docs/mapas/patio.md`:** versión patio-4 y una fila/línea "Puntos de power-up: 8 partes invisibles `BuffSpawn` (carpeta `Mapa.BuffSpawns`) repartidas por las 3 rutas". (El orquestador corre el script en Studio en la prueba final.)
- [ ] **Step 6: Verificar.** Comando global sin errores. `grep -c "BuffRules\." src/server/Dev/SelfTests.luau` → 20 o más. `grep -c "\"Buff\")" scripts/map/construir-patio.luau` → 1 (el `box` del bucle).
- [ ] **Step 7: Commit.** `git add src/shared/BuffRules.luau src/shared/Config.luau src/shared/Attributes.luau src/server/Dev/SelfTests.luau scripts/map/construir-patio.luau docs/mapas/patio.md && git commit -m "feat: reglas de los power-ups y 8 puntos en el patio"`

**Test commands:** verificación global + `grep` del Step 6; `selftest` en la prueba final.
**Skills:** `roblox-dev:luau-strict-typing`, `roblox-dev:roblox-testing`.

---

### Task 2: `BuffService` — aparición, toma validada, Rayo y Recarga

**Files:**
- Modify: `src/server/Dev/SelfTests.luau` (primero; 3 casos de `SprintRules.topUp` en el bloque `-- Sprint (más emoción)`)
- Modify: `src/shared/SprintRules.luau` (`topUp`)
- Modify: `src/server/Services/SprintService.luau` (`topUp`)
- Modify: `src/server/Services/SkillService.luau` (solo el comentario de `resetCooldown`: "DevCommands y BuffService")
- Modify: `src/shared/RemoteNames.luau` (riesgo compartido: `BUFF_TAKEN = "BuffTaken"` -- servidor → cliente, en `ALL`)
- Create: `src/server/Services/BuffService.luau`

**Interfaces:**
- Consumes: todo `BuffRules` y `Config.BUFF_*` (Task 1); `SprintRules.SprintState` y `applyState` (1a); `SkillService.resetCooldown(player)` (existe); `Net.on`, `Net.fireClient` (1b); `CharacterQuery.getAlive`; `InfectionService.getRol`; `PlayerStateService.get`.
- Produces:
  - `SprintRules.topUp(state: SprintState): SprintState` — copia nueva con `stamina = 1`, `waitLeft = 0`, `locked = false` y el mismo `sprinting`.
  - `SprintService.topUp(player: Player)` — si el jugador tiene datos: `applyState(player, data, SprintRules.topUp(<estado actual guardado>))`, con la misma forma de datos que ya usa `tick` (1a). Sin datos, nada.
  - `BuffService` (privado): `type ActiveBuff = { id: BuffRules.BuffId, part: BasePart, spot: BasePart }`; `active: { ActiveBuff }`; `roundThread: thread?`; `nextSpawnAt: number`.
  - `EFFECTS: { [BuffRules.BuffId]: (player: Player) -> () }` con `Energy = SprintService.topUp` y `Recharge = SkillService.resetCooldown` (la Task 3 suma `Shield` y `Scent`).
  - `getSpots(): { BasePart }` — `CollectionService:GetTagged(Config.BUFF_SPAWN_TAG)` filtrado a `BasePart` descendientes de `Workspace`; se lee en cada intento.
  - `trySpawn(forcedId: BuffRules.BuffId?): BuffRules.BuffId?` — si `#active >= BUFF_MAX_ACTIVE` → nil; `occupied` = índices de `getSpots()` que ya tienen buff; `pickFreeSpot(#spots, occupied, rng:NextNumber())`; tipo = `forcedId or pickKind(Config.BUFF_ORDER, rng:NextNumber())` (`rng = Random.new()` del módulo). Crea una `Part` `Ball` de 2 studs en `spot.Position`: `Anchored`, `Transparency = 1`, `CanCollide/CanTouch/CanQuery = false`, `CastShadow = false`, `Name = id`, atributo `BuffId`, en la carpeta `Workspace[Config.BUFF_FOLDER]`.
  - `take(player: Player, buff: ActiveBuff)` — **primero** lo quita de `active` y destruye la parte; luego `pcall(EFFECTS[buff.id], player)` (con `warn` si falla) y `Net.fireClient(RemoteNames.BUFF_TAKEN, player, buff.id)`; `print` en Studio.
  - `checkPickups()` — por cada buff (copia de la lista), el jugador más cercano con `BuffRules.canPickUp({ alive = parts ~= nil, state = PlayerStateService.get(p), rol = InfectionService.getRol(p), distance = (root.Position - buff.part.Position).Magnitude, maxDistance = Config.BUFF_PICKUP_DISTANCE }, Config.BUFFS[buff.id])` → `take`.
  - `startRound()` / `clearAll()` — `startRound`: `clearAll()`, `nextSpawnAt = os.clock() + BUFF_FIRST_DELAY`, `roundThread = task.spawn(loop)`; `loop`: `task.wait(BUFF_PICKUP_TICK)`, `pcall(tick)` con `warn` (como `RoundService`); `tick`: si `os.clock() >= nextSpawnAt` → `trySpawn()` y `nextSpawnAt = os.clock() + BUFF_SPAWN_INTERVAL`; después `checkPickups()`. `clearAll`: `task.cancel(roundThread)`, destruye todas las partes, vacía `active` (la Task 3 suma los efectos).
  - Públicas para DevCommands (Task 3): `BuffService.forceSpawn(id: BuffRules.BuffId?): BuffRules.BuffId?` (nil si no hay ronda activa o no hay punto libre) y `BuffService.isRunning(): boolean`.
  - `Init`: crea la carpeta `Workspace.Buffs` si no existe. `Start`: sumidero `Net.on(RemoteNames.BUFF_TAKEN, Config.NET_MAX_PER_SECOND, function() end)`; `refresh()` al cambiar `Phase` o `Mode` de `ReplicatedStorage`: `isActivePhase` y sin hilo → `startRound()`; no activa y con hilo → `clearAll()`.

- [ ] **Step 1: Casos de `topUp`** (3): `{0.2, true, 0, false}` → `{1, true, 0, false}`; `{0, false, 1, true}` → `{1, false, 0, false}`; el original sigue con `stamina == 0.2`.
- [ ] **Step 2: Comprobar que falla:** `grep -n "function SprintRules.topUp" src/shared/SprintRules.luau` → nada.
- [ ] **Step 3: Implementar** `SprintRules.topUp`, `SprintService.topUp`, el remote y `BuffService` (no cede salvo el hilo de la ronda; `take` quita antes de aplicar: decisión 1). Comentario de cabecera para principiantes.
- [ ] **Step 4: Verificar.** Comando global sin errores. `grep -rnE "Touched|OnServerEvent" src/server/Services/BuffService.luau` → nada. `grep -rn "BUFF_TAKEN" src/server` → `BuffService` (sumidero y `fireClient`).
- [ ] **Step 5: Commit.** `git commit -m "feat: BuffService hace aparecer power-ups y valida quién los toma"`

**Test commands:** verificación global + `grep` del Step 4; `selftest` en la prueba final.
**Skills:** `roblox-dev:roblox-security`, `roblox-dev:roblox-architecture`, `roblox-dev:roblox-performance`.

---

### Task 3: Burbuja y Olfato en el servidor, `GrabService` respeta la burbuja y comandos de prueba

**Files:**
- Modify: `src/server/Services/BuffService.luau`
- Modify: `src/server/Services/GrabService.luau` (`tryStart` y filtro de candidatos de `tryGrab`)
- Modify: `src/server/Services/DevCommandsService.luau` (`buffnow`, `buff`)

**Interfaces:**
- Consumes: `BuffRules.isShielded`, `Attributes.SHIELD_UNTIL/SCENT_TARGET`, `Config.SHIELD_TIME/SCENT_TIME` (Task 1); `EFFECTS`, `clearAll`, `forceSpawn` (Task 2); `GrabRules.nearestInRange(origin, candidates, maxDistance)` (existe).
- Produces (`BuffService`):
  - Privadas **únicas escritoras**: `setShieldUntil(player: Player, value: number?)` y `setScentTarget(zombie: Player, userId: number?)`.
  - `shieldToken`/`scentToken: { [Player]: number }` — cada efecto nuevo o limpieza suma 1; el `task.delay` del vencimiento solo borra si el token sigue igual.
  - `EFFECTS.Shield(player)` — `setShieldUntil(player, GetServerTimeNow() + SHIELD_TIME)` y vence a los `SHIELD_TIME` s.
  - `EFFECTS.Scent(zombie)` — objetivo = humano (`Rol == "Humano"`, `State == "Libre"`, vivo, distinto del zombie) más cercano con `nearestInRange(root.Position, candidatos, math.huge)` (ids = índice); con objetivo, `setScentTarget(zombie, target.UserId)` y vence a los `SCENT_TIME` s; sin objetivo, nada (decisión 5).
  - `clearEffects(player: Player)` — burbuja y olfato a nil, tokens +1; además, todo zombie cuyo `ScentTarget == player.UserId` pierde su olfato.
  - `clearAll` (Task 2) suma `clearEffects` de todos los jugadores.
  - `OnPlayerAdded`: Trove por jugador con `GetAttributeChangedSignal(Attributes.ROL)` → `clearEffects(player)` (convertido = sin burbuja; objetivo que deja de ser humano = sin olfato). `OnPlayerRemoving`: `clearEffects` sin escribir atributos del que sale (solo los de los zombies que lo olían), destruir Trove, borrar tokens.
  - `BuffService.give(player: Player, id: unknown): boolean` — `isBuffId` y `canTake(Config.BUFFS[id], rol)`; aplica `EFFECTS[id]` y `fireClient(BUFF_TAKEN)` sin distancia (solo DevCommands).
- Produces (`GrabService`, sin `require` de `BuffService`):
  - `tryStart`: tras revisar estados, `if BuffRules.isShielded(human:GetAttribute(Attributes.SHIELD_UNTIL), workspace:GetServerTimeNow()) then return false end`.
  - `tryGrab`: el humano con burbuja **no entra** a los candidatos (así no tapa a otro humano en rango ni causa "Miss").
- Produces (`DevCommands`, también en `HELP`): `buffnow [tipo]` → texto de `BuffService.forceSpawn(id)` o "sin ronda o sin punto libre"; `buff <tipo> <jugador>` → `"ok"` o `"no puede"`.

- [ ] **Step 1: Burbuja y Olfato** en `BuffService` (escritoras, tokens, vencimientos, Trove por jugador, `clearEffects`, `give`).
- [ ] **Step 2: `GrabService`** (`require` de `BuffRules`; los dos cambios; comentario "la burbuja la pone BuffService; aquí solo se lee").
- [ ] **Step 3: Comandos de prueba.**
- [ ] **Step 4: Verificar.** Comando global sin errores. `grep -rnE "SetAttribute\(Attributes\.(SHIELD_UNTIL|SCENT_TARGET)" src` → solo dentro de `setShieldUntil`/`setScentTarget` de `BuffService`. `grep -n "BuffService" src/server/Services/GrabService.luau` → nada.
- [ ] **Step 5: Commit.** `git commit -m "feat: burbuja que evita el agarre y olfato del zombie"`

**Test commands:** verificación global + `grep` del Step 4; en la prueba final `buffnow Shield` y `buff Scent Player1`.
**Skills:** `roblox-dev:roblox-security`, `roblox-dev:roblox-testing`.

---

### Task 4: `BuffController` — esferas que giran y aviso al tomar

**Files:**
- Modify: `src/shared/Sounds.luau` (riesgo compartido: `SoundName` suma `"BuffPickup"`, `id = ""`, volumen 0.7)
- Modify: `src/server/Dev/SelfTests.luau` (la lista del bucle "Sonidos" suma `"BuffPickup"`)
- Create: `src/client/Controllers/BuffController.luau`

**Interfaces:**
- Consumes: `Config.BUFF_FOLDER`, `Config.BUFFS`, `Config.MOMENT_TEXT_TIME`, `Attributes.BUFF_ID`, `BuffRules.isBuffId` (Task 1); `RemoteNames.BUFF_TAKEN` (Task 2); `HudController.announce(text, color, seconds)` (2); `GrabEffects.playUiSound(name)` (1b).
- Produces: `BuffController.Init()` y `BuffController.Start()`; nada público.
  - Constantes locales `LOOKS: { [string]: { name: string, label: string, color: Color3 } }`: `Energy` = "¡RAYO!" / "RAYO" / amarillo `(255, 220, 60)`; `Shield` = "¡BURBUJA!" / "BURBUJA" / celeste `(120, 210, 255)`; `Recharge` = "¡RECARGA!" / "RECARGA" / azul `(60, 120, 255)`; `Scent` = "¡OLFATO!" / "OLFATO" / verde `(90, 220, 110)`.
  - Por cada `BasePart` hija de `Workspace.Buffs` con `BuffId` válido (al arrancar y en `ChildAdded`; sirve con streaming): Trove por esfera con una `Part` local `Ball` de 2.5 studs (`Anchored`, sin choque ni consultas ni sombra, `SmoothPlastic`, `Transparency = 0.15`, color del buff), hija de la parte del servidor (se va sola cuando el servidor la borra), y un `BillboardGui` encima con el `label` (`MaxDistance = 80`, `AlwaysOnTop = false`). Limpieza en `ChildRemoved`/`AncestryChanged`.
  - **Una sola** conexión `RunService.RenderStepped` mientras haya esferas: `CFrame = CFrame.new(base) * CFrame.new(0, math.sin(t * 2) * 0.5, 0) * CFrame.Angles(0, t * 1.5, 0)` (`t = os.clock()`); se desconecta con 0 esferas.
  - `OnClientEvent(id)` de `BuffTaken`: `isBuffId(id, Config.BUFFS)`, si no ignora; `announce(LOOKS[id].name, LOOKS[id].color, Config.MOMENT_TEXT_TIME)` + `playUiSound("BuffPickup")`. Remote buscado con `WaitForChild` dentro de `task.spawn`.

- [ ] **Step 1:** Sounds y la lista de `SelfTests` (1 caso nuevo).
- [ ] **Step 2:** controlador nuevo. No crea textos grandes propios: el aviso pasa por `announce`.
- [ ] **Step 3: Verificar.** Comando global sin errores. `grep -n "FireServer" src/client/Controllers/BuffController.luau` → nada. `grep -c "RenderStepped" src/client/Controllers/BuffController.luau` → 1.
- [ ] **Step 4: Commit.** `git commit -m "feat: esferas de power-up visibles y aviso al tomarlas"`

**Test commands:** verificación global + `grep` del Step 3.
**Skills:** `roblox-dev:roblox-ui`, `roblox-dev:roblox-performance`.

---

### Task 5: `BuffFxController` — burbuja visible, contorno del Olfato y botón AGARRAR sin brillo con burbuja

**Files:**
- Create: `src/client/Controllers/BuffFxController.luau`
- Modify: `src/client/Controllers/GrabButtonController.luau` (filtro del brillo)

**Interfaces:**
- Consumes: `Attributes.SHIELD_UNTIL`, `Attributes.SCENT_TARGET`, `BuffRules.isShielded` (Task 1).
- Produces: `BuffFxController.Init()` y `BuffFxController.Start()`; nada público.
  - **Burbuja (todos los jugadores):** por cada jugador (los que están y `Players.PlayerAdded`; limpiar en `PlayerRemoving`) se escucha `ShieldUntil`. Si `isShielded(valor, workspace:GetServerTimeNow())`: crear (si no hay) una `Part` local `Ball` de 7 studs, `Material = ForceField`, color celeste `(120, 210, 255)`, `Transparency = 0.3`, `Anchored`, sin choque/consultas/toques/sombra, en `workspace`; un `task.delay` hasta el vencimiento como respaldo. Si no: quitarla. Una sola conexión `RenderStepped` mientras haya burbujas pone `CFrame = HumanoidRootPart.CFrame` del dueño; sin raíz, se esconde.
  - **Olfato (solo el jugador local):** al cambiar `ScentTarget` del `LocalPlayer`: valor número entero → `Players:GetPlayerByUserId`; con objetivo, `Highlight` local con `Adornee` y `Parent` = personaje del objetivo, `DepthMode = AlwaysOnTop`, `FillColor`/`OutlineColor` verde `(90, 220, 110)`, `FillTransparency = 0.75`, `OutlineTransparency = 0`; se vuelve a poner en `target.CharacterAdded`. Todo en un Trove que se limpia cuando `ScentTarget` es nil o inválido.
  - `GrabButtonController`: el humano con `isShielded(otro:GetAttribute(Attributes.SHIELD_UNTIL), workspace:GetServerTimeNow())` no entra a los candidatos del brillo.

- [ ] **Step 1:** controlador nuevo (Trove por burbuja y por contorno).
- [ ] **Step 2:** filtro en `GrabButtonController`.
- [ ] **Step 3: Verificar.** Comando global sin errores. `grep -rn "SHIELD_UNTIL" src/client` → `BuffFxController` y `GrabButtonController`. `grep -n "WeldConstraint" src/client/Controllers/BuffFxController.luau` → nada (decisión 6).
- [ ] **Step 4: Commit.** `git commit -m "feat: burbuja visible y contorno del olfato"`

**Test commands:** verificación global + `grep` del Step 3.
**Skills:** `roblox-dev:roblox-ui`, `roblox-dev:roblox-performance`.

---

### Task 6: Prueba en Studio

**Files:** ninguno (si algo falla se arregla en la tarea dueña y se repite). **La coordina el orquestador, una sola vez al final de las 4 tandas** (sin pruebas largas por tanda); esta tarea deja la lista.

- [ ] **Step 1:** en la **copia local** (nunca Team Create), pedir guardar una versión del lugar, correr `scripts/map/construir-patio.luau` en modo edición → `Mapa` con `Version = "patio-4"` y 8 partes en `Mapa.BuffSpawns` con la etiqueta `BuffSpawn`. `rojo build -o build/test.rbxl`, Play → `selftest` → `N/N`.
- [ ] **Step 2:** Local Server con **3 jugadores**, `zombie Player1`, modo Infección:
  - **P1** A los ~10 s de soltar a los zombies aparece una esfera; luego una cada ~15 s, nunca más de 3, cada una en un punto distinto, girando y subiendo y bajando, con su color y nombre.
  - **P2** Player2 toma un **Rayo** corriendo con la barra baja → la barra se llena y **sigue corriendo**; ve "¡RAYO!" (solo él); la esfera desaparece para los 3. Dos jugadores llegando juntos → solo uno la recibe.
  - **P3** Player2 (humano) pisa un **Olfato** → no pasa nada y la esfera sigue; Player1 (zombie) la toma → ve "¡OLFATO!" y el contorno verde de Player2 o Player3 a través de las paredes durante ~3 s; los humanos no ven contorno.
  - **P4** Player2 toma **Burbuja** (`buffnow Shield` para no esperar) → los 3 ven la burbuja ~3 s; Player1 pulsa AGARRAR pegado a Player2 → no agarra y el botón no brilla; si Player3 también está en rango, agarra a Player3. Al vencer, se agarra normal.
  - **P5** **Recarga**: Player2 usa la habilidad, toma Recarga (`buff Recharge Player2` sirve) → la habilidad queda lista al instante.
  - **P6** Terminar la ronda con esferas en el mapa, una burbuja y un olfato activos → no queda nada (`Workspace.Buffs` vacía, sin `ShieldUntil` ni `ScentTarget` en ningún jugador, sin contornos). Convertir a un humano con burbuja → la burbuja se va.
  - **P7** `mode stampede` → no aparecen esferas en ninguna fase. En un lugar sin `BuffSpawn` (patio-3) → no aparecen y la consola queda limpia.
  - **P8** Emulador de teléfono: las esferas y la burbuja no bajan los FPS de forma notable; el aviso no tapa los botones.
- [ ] **Step 3:** anotar P1–P8 en el PR.

**Test commands:** los de arriba.
**Skills:** `roblox-dev:roblox-testing`.

---

### Task 7: CHANGELOG y documentos

**Files:**
- Modify: `CHANGELOG.md`, `docs/ARQUITECTURA.md`, `docs/GDD.md` (riesgo compartido)

- [ ] **Step 1: `CHANGELOG.md`** bajo `## [Sin publicar]` → `### Agregado`: "Power-ups en el patio (solo en Infección): esferas que aparecen cada 15 s en puntos fijos, máximo 3 a la vez. Rayo (todos) llena la energía; Burbuja (humanos) protege 3 s del agarre; Recarga (humanos) deja lista la habilidad; Olfato (zombies) muestra 3 s al humano más cercano a través de las paredes. Se toman al tocarlas." Y en `### Cambiado`: "El patio pasa a la versión patio-4 con 8 puntos de power-up."
- [ ] **Step 2: `docs/ARQUITECTURA.md`:** fila `BuffService` (dueño de los buffs, `Workspace.Buffs`, `ShieldUntil`, `ScentTarget`; usa `SprintService.topUp`, `SkillService.resetCooldown`, `InfectionService`, `PlayerStateService`) y sus flechas; `GrabService` lee `ShieldUntil` con `BuffRules.isShielded`; filas `BuffController` y `BuffFxController`; `BuffRules` en el árbol de `src/shared`; atributos `ShieldUntil`, `ScentTarget`, `BuffId`; etiqueta `BuffSpawn`; remote `BuffTaken(buffId)` servidor → cliente (`Net.fireClient`, sumidero); comandos `buffnow` y `buff`; tabla de un solo dueño: "Power-ups → BuffService".
- [ ] **Step 3: `docs/GDD.md`:** tabla de números con `BUFF_*`, `SHIELD_TIME`, `SCENT_TIME` *(propuesta)* y una línea de los 4 power-ups.
- [ ] **Step 4: Commit.** `git commit -m "docs: power-ups en el patio"`

**Test commands:** `grep -nE "BuffService|BuffTaken" docs/ARQUITECTURA.md` y `grep -n "Power-ups" CHANGELOG.md` → aparecen.
**Skills:** —
