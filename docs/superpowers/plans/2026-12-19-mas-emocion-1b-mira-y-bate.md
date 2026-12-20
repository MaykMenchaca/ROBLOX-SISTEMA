# Más emoción · Tanda 1b — Cruz, pistola de agua con mira y bate inflable — Plan de implementación

> **Para agentes:** SUB-SKILL OBLIGATORIA: `superpowers:subagent-driven-development` (método ya elegido por el orquestador). Los pasos usan casillas (`- [ ]`).

**Goal:** el humano con la pistola de agua apunta con una cruz al centro de la pantalla y cámara al hombro; el agua va a donde apunta (con una ayuda pequeña) y, si acierta, ve una X y oye un sonido. El empujador pasa a ser un **bate inflable** con modelo en la mano, arco de golpe y "¡BONK!".

**Architecture:** el cliente manda solo la **dirección de la cruz** como argumento de `RequestSkill`; `SkillService` la valida con reglas puras nuevas (**`AimRules`**), elige al zombie en un cono angosto con línea de vista y avisa **solo al tirador** por el remote nuevo `SkillFeedback`. En el cliente, **`CameraRig`** pasa a ser el único dueño de `Humanoid.CameraOffset` (hombro + temblor), **`AimController`** lleva el modo apuntar y **`SkillFeedbackController`** dibuja la X y el "¡BONK!". En el servidor, **`HeldItemService`** pone en la mano el modelo hecho con partes por **`ToolModels`**.

**Tech Stack:** Luau `--!strict`, Rojo 7.7.1, Trove 1.8.0, StyLua 2.6.0, Selene 0.33.0. Sin Lune: pruebas puras con `SelfTests`.

**Spec:** `docs/superpowers/specs/2026-12-19-mas-emocion-design.md` (secciones 1.3, 1.4 y "Aclaraciones tras la revisión").

**Orden:** se ejecuta después de `2026-12-19-mas-emocion-1-controles.md` y antes de `2026-12-19-mas-emocion-2-emocion.md`, en `feat/mas-emocion`. La estructura de animaciones (1.5) va en el plan 2; aquí el bate usa siempre su respaldo (giro con tween) y el plan 2 lo condiciona a `Animations.BatSwing.id == ""`.

## Decisiones del arquitecto

1. **Ayuda pequeña = cono de 12° o 1.5 studs de costado.** Con solo 12°, de cerca (3 studs) habría que apuntar al centro exacto del cuerpo. Un objetivo cuenta si su ángulo horizontal con la mira es ≤ 6° **o** su distancia de costado a la línea de la mira es ≤ `WATER_AIM_RADIUS` (1.5, medio cuerpo). En vertical basta estar a ≤ `WATER_AIM_VERTICAL_SLACK` (4 studs, un cuerpo) de la altura de la mira a esa distancia. Todo *(propuesta)*.
2. **Validación de la dirección:** `Vector3`, los 3 componentes finitos, largo entre 0.9 y 1.1 (`AIM_UNIT_TOLERANCE = 0.1`) y `Y >= WATER_AIM_MIN_Y` (−0.8). Si no pasa, se usa la mirada del personaje (como hoy).
3. **Origen del disparo = `HumanoidRootPart.Position`** en los dos lados: el cliente convierte el punto apuntado en una dirección desde la raíz.
4. **La cruz ignora la barra de Roblox:** su ScreenGui usa `IgnoreGuiInset = true` y `ScreenInsets = None`, para que su centro sea el mismo que el de `Camera:ViewportPointToRay`.
5. **Girar con la cámara:** `UserGameSettings.RotationType = CameraRelative` mientras se apunta (se guarda y se restaura el valor anterior). En PC, además, `MouseBehavior = LockCenter` reaplicado con `RunService:BindToRenderStep("AimMouseLock", Enum.RenderPriority.Camera.Value + 1, …)`. Disparar sigue siendo Q / botón de habilidad (clic izquierdo para disparar queda para el playtest: va a `docs/IDEAS.md`).
6. **`SkillFeedback` sin IDs de jugador:** manda `(kind, position)`. "Hit" = acierto del agua (X en la cruz); "Bonk" = cada zombie golpeado por el bate ("¡BONK!" flotando en esa posición, solo lo ve el tirador).
7. **El modelo en la mano se ve si `Rol == "Humano"`** y la habilidad humana equipada es `Water` o `Pusher`. Partes con `Massless`, sin colisión, sin consultas ni toques; soldado a `RightHand` (R15) o `Right Arm` (R6) con un `Weld` (su `C0` permite el giro). El giro del bate lo hace el **servidor** con un tween del `C0`, así lo ven todos.
8. **Arco de golpe:** 5 piezas de neón pequeñas en un arco de `PUSHER_CONE` grados a `PUSHER_RANGE * 0.6` studs frente al personaje, 0.2 s (reemplaza la esfera rosa).

## Global Constraints

Las mismas del plan 1a (copiadas de `CLAUDE.md`), más:

- **El servidor manda:** aciertos, objetivos y empujes se deciden en el servidor; la dirección del cliente solo orienta el disparo y se valida (tipo, NaN, infinito, largo, ángulo). `RequestSkill` sigue limitado por `SKILL_MAX_PER_SECOND`.
- **Un solo dueño:** `Humanoid.CameraOffset` → solo `CameraRig` (cliente); `RotationType` y `MouseBehavior` → solo `AimController`; modelo en la mano y su `Weld` → solo `HeldItemService`; piezas de efectos → `SkillPhysics`; remotes → `Net` (con `Net.fireClient` nuevo); velocidad → `MovementService` (aquí no se toca).
- **Limpieza con Trove:** Trove "apuntando" en `AimController` (cruz, cámara, rotación, mouse) que se limpia al salir del modo, morir o reaparecer; Trove por jugador en `HeldItemService`.
- **Sin assets externos ni Toolbox:** pistola, bate y arco con `Instance.new("Part")`. Sonidos `Hit` y `Bonk` con `id = ""` (el orquestador pone los IDs).
- `--!strict`, comentarios en español, `task.*`, móvil primero (la cruz no tapa botones), números en `Config.luau`.
- **Verificación de cada tarea:** `export PATH="$HOME/.rokit/bin:$PATH"; stylua --check src && selene src && rojo build -o build/test.rbxl`. `selftest` en la prueba final. Búsquedas con `grep -rnE`.

**Archivos de riesgo compartido:** `src/shared/Config.luau` (Task 1), `src/shared/Types.luau`, `src/shared/RemoteNames.luau`, `src/server/Net.luau` (Task 2), `src/shared/Sounds.luau` (Task 5), `CHANGELOG.md`, `docs/ARQUITECTURA.md`, `docs/GDD.md` (Task 8). **No se tocan:** arranques, `default.project.json`, `wally.*`, `MovementService`, `GrabService`, el lobby, `docs/superpowers/specs/`.

## Review Focus

1. **Dirección hostil en `RequestSkill`** (`nil`, NaN, `math.huge`, `Vector3.zero`, largo 50, hacia el suelo, tabla): nunca da error y cae a la mirada del personaje (Task 1 casos `sanitizeAim`; Task 7 P5).
2. **Zombie detrás de una pared en la mira:** no lo moja ni aparece la X (Task 2 Step 2; Task 7 P2).
3. **Cámara desviada para siempre:** tras un temblor durante el modo apuntar, o al morir apuntando, `CameraOffset` vuelve a hombro o a cero (Task 3 Step 3; Task 7 P3).
4. **Mouse bloqueado fuera de la ronda:** al pasar a `Results`/lobby o cambiar al bate, el mouse se libera y el personaje vuelve a girar normal (Task 4 Step 3; Task 7 P4).
5. **Modelo en la mano huérfano:** al convertirse en zombie, cambiar de habilidad, reaparecer o salir, el modelo desaparece y no se duplica (Task 6 Step 2; Task 7 P6).

---

### Task 1: `AimRules` (TDD) y números de la mira

**Files:**
- Modify: `src/server/Dev/SelfTests.luau` (primero; bloque `-- Mira (más emoción)`; `local AimRules = require(ReplicatedStorage.Shared.AimRules)`)
- Create: `src/shared/AimRules.luau`
- Modify: `src/shared/Config.luau` (riesgo compartido)

**Interfaces:**
- Produces (`AimRules`, **sin `require`**):
  - `export type Candidate = { id: number, position: Vector3 }`
  - `export type AimTuning = { range: number, coneDegrees: number, radius: number, verticalSlack: number }`
  - `AimRules.sanitizeAim(value: unknown, minY: number, tolerance: number): Vector3?` — decisión 2; devuelve `value.Unit` o nil.
  - `AimRules.isAimMode(phase: string?, rol: string?, humanSkill: string?, state: string?): boolean` — `(phase == "HeadStart" or phase == "Round") and rol == "Humano" and humanSkill == "Water" and state ~= "Atrapado"`.
  - `AimRules.pickAimTargets(origin: Vector3, aim: Vector3, candidates: { Candidate }, tuning: AimTuning): { number }` — decisión 1, en el plano horizontal: distancia horizontal `d ≤ range`; `d < 0.01` cuenta; mira horizontal de largo < 0.01 → nadie; `along = flatAim.Unit:Dot(flatOffset)`, `along <= 0` → no (detrás); `lateral = sqrt(max(0, d² − along²))`; pasa si `deg(atan2(lateral, along)) <= coneDegrees / 2 or lateral <= radius`; y en vertical `|pos.Y − (origin.Y + aim.Y / |flatAim| * along)| <= verticalSlack`. Orden: distancia horizontal, empate → id menor.
- Produces (`Config`):
  - Cambiar `local WATER_COOLDOWN = 8` → `4`; **quitar** `WATER_CONE`; agregar `WATER_AIM_CONE = 12` (grados), `WATER_AIM_RADIUS = 1.5` (studs), `WATER_AIM_VERTICAL_SLACK = 4` (studs), `WATER_AIM_MIN_Y = -0.8` (componente Y mínima de la dirección), `AIM_UNIT_TOLERANCE = 0.1`, `AIM_SHOULDER_OFFSET = Vector3.new(1.75, 0.5, 0)` (studs), `AIM_RAY_LENGTH = 300` (studs, rayo de la cruz).
  - `SKILLS.Pusher.label = "BATE"`; `SHOP_ITEMS.Pusher.label = "Bate inflable"` (el id `Pusher` y el precio no cambian).

- [ ] **Step 1: Escribir los casos** (`look = Vector3.new(0, 0, -1)`, `tuning = { range = 30, coneDegrees = 12, radius = 1.5, verticalSlack = 4 }`, `c(id, x, y, z)`; 27 casos):
  - `sanitizeAim(·, -0.8, 0.1)`: `(0,0,-1)` → `(0,0,-1)`; `(0,0,-1.05)` → unidad; `(0,0,-2)`, `Vector3.zero`, `(0/0,0,-1)`, `(math.huge,0,0)`, `(0,-1,0)` (Y < −0.8), `"x"`, `nil`, `{}` → nil (10).
  - `isAimMode`: `("Round","Humano","Water","Libre")`, `("HeadStart","Humano","Water","Inmune")` → true; `("Round","Humano","Pusher","Libre")`, `("Round","Zombie","Water","Libre")`, `("Lobby","Humano","Water","Libre")`, `("Round","Humano","Water","Atrapado")` → false (6).
  - `pickAimTargets(zero, look, ·, tuning)`: `c(1,0,0,-20)` → `{1}`; `c(1,3,0,-20)` (8.5°, costado 3) → `{}`; `c(1,1,0,-3)` (18°, costado 1) → `{1}` (radio); `c(1,0,0,10)` (detrás) → `{}`; `c(1,0,0,-31)` → `{}`; `c(1,0,6,-10)` con mira plana (fuera de vertical) → `{}`; mira `(0,0.5,-1).Unit` y `c(1,0,10,-20)` → `{1}`; `{ c(2,0,0,-15), c(1,0,0,-5) }` → `{1, 2}`; `{ c(2,0,0,-5), c(1,0,0,-5) }` → `{1, 2}`; mira `(0,1,0)` → `{}`; `c(1,0,0,0)` → `{1}` (11).
- [ ] **Step 2: Comprobar que falla:** el archivo `src/shared/AimRules.luau` no existe.
- [ ] **Step 3: Crear `AimRules.luau`** y cambiar `Config.luau`. `SkillService` sigue compilando: en esta tarea cambiar su línea `Config.WATER_CONE` por `Config.WATER_AIM_CONE` (la Task 2 la reemplaza del todo).
- [ ] **Step 4: Verificar.** Comando global; `grep -rn "WATER_CONE\b" src` → nada.
- [ ] **Step 5: Commit.** `git commit -m "feat: reglas puras de la mira de la pistola de agua"`

**Test commands:** verificación global + `grep` del Step 4.
**Skills:** `roblox-dev:luau-strict-typing`, `roblox-dev:roblox-testing`.

---

### Task 2: Servidor — agua con mira, `SkillFeedback` y arco del bate

**Files:**
- Modify: `src/server/Net.luau` (riesgo compartido: `Net.fireClient`)
- Modify: `src/shared/RemoteNames.luau` (riesgo compartido: `SKILL_FEEDBACK = "SkillFeedback"` -- servidor → cliente, en `ALL`)
- Modify: `src/shared/Types.luau` (riesgo compartido: `export type SkillFeedbackKind = "Hit" | "Bonk"`)
- Modify: `src/server/CharacterQuery.luau` (`firstHit`)
- Modify: `src/server/SkillPhysics.luau` (`arc`)
- Modify: `src/server/Services/SkillService.luau`

**Interfaces:**
- Consumes: `AimRules.sanitizeAim`, `AimRules.pickAimTargets` y las constantes de la Task 1.
- Produces:
  - `Net.fireClient(name: string, player: Player, ...: any)` — igual que `fireAll` (error si el nombre no está en `ALL`); no hace nada si `player.Parent ~= Players`.
  - `CharacterQuery.firstHit(from: Vector3, offset: Vector3, ignore: { Instance }): Vector3?` — mismo `RaycastParams` que `isBlocked`; devuelve el punto del choque.
  - `SkillPhysics.arc(origin: Vector3, look: Vector3, radius: number, degrees: number, color: Color3, duration: number)` — decisión 8 (piezas con `fxPart`, 0.4 × 0.4 × 1.6, tangentes al arco).
  - `SkillService.tryUse(player: Player, aim: unknown?): SkillRules.SkillResult` — igual que hoy; además `aimDir = AimRules.sanitizeAim(aim, Config.WATER_AIM_MIN_Y, Config.AIM_UNIT_TOLERANCE)` y se pasa al efecto. `type Effect = (player, parts, aim: Vector3?) -> ()`. El `Net.on` de `REQUEST_SKILL` pasa el primer argumento: `function(player: Player, aim: unknown) SkillService.tryUse(player, aim) end`. `DevCommands` sigue llamando `tryUse(player)`.
  - Privada `zombieTargets(shooter: Player): ({ Player }, { AimRules.Candidate })` — los filtros de hoy (zombie vivo, no `Agarrando`, sin protección), sacada de `findPushTargets` para que agua y bate la compartan.
  - `useWater`: `dir = aim or flat look`; ids = `pickAimTargets(origin, dir, candidates, { range = WATER_RANGE, coneDegrees = WATER_AIM_CONE, radius = WATER_AIM_RADIUS, verticalSlack = WATER_AIM_VERTICAL_SLACK })`; el primero **sin pared** (`isBlocked` ignorando todos los personajes) recibe `pushZombie(..., WATER_PUSH)` con dirección `flatDirection(origin, target, dir)`, el chorro va hasta él y `Net.fireClient(SKILL_FEEDBACK, player, "Hit", targetRoot.Position)`. Sin acierto: el chorro va hasta `firstHit(origin, dir * WATER_RANGE, todos)` o hasta `origin + dir * WATER_RANGE`.
  - `usePusher`: mismos objetivos que hoy; por cada golpeado, `Net.fireClient(SKILL_FEEDBACK, player, "Bonk", targetRoot.Position)`; `SkillPhysics.arc(origin, look, PUSHER_RANGE * 0.6, PUSHER_CONE, PUSHER_COLOR, 0.2)` en lugar de la esfera.
  - `Start`: sumidero `Net.on(RemoteNames.SKILL_FEEDBACK, Config.NET_MAX_PER_SECOND, function() end)`.

- [ ] **Step 1:** `Net.fireClient`, remote, tipo, `firstHit`, `arc`.
- [ ] **Step 2:** cambios de `SkillService` de arriba (agua, bate, `tryUse` con `aim`, sumidero).
- [ ] **Step 3: Verificar.** Comando global. `grep -n "WATER_AIM_CONE" src/server/Services/SkillService.luau` → aparece; `grep -n "sphere(origin + flatLook" src/server/Services/SkillService.luau` → nada.
- [ ] **Step 4: Commit.** `git commit -m "feat: el agua va a donde apunta la cruz y avisa al tirador si acierta"`

**Test commands:** verificación global + `grep` del Step 3.
**Skills:** `roblox-dev:roblox-security`, `roblox-dev:roblox-performance`.

---

### Task 3: `CameraRig` — único dueño de `CameraOffset` (hombro + temblor)

**Files:**
- Create: `src/client/CameraRig.luau` (módulo de apoyo)
- Modify: `src/client/GrabEffects.luau` (quitar `stopShake`, el estado del temblor e `isReducedMotion`; `shakeCamera` delega)

**Interfaces:**
- Produces (`CameraRig`; sin trabajo por cuadro: escribe en los `Changed` de dos `Vector3Value`, `base` y `shake`):
  - `CameraRig.setShoulder(offset: Vector3)` — tween de 0.2 s de `base` hacia `offset` (`Vector3.zero` = normal).
  - `CameraRig.shake(strength: number, duration: number)` — los 4 pasos que hoy hace `GrabEffects.shakeCamera` sobre `shake`, terminando en cero; no hace nada con "reducir movimiento".
  - `CameraRig.reset()` — `base` y `shake` a cero al instante, cancela tweens.
  - `CameraRig.isReducedMotion(): boolean` — la función de hoy de `GrabEffects` (pcall de `GuiService.ReducedMotionEnabled`).
  - Escritura única: `humanoid.CameraOffset = base.Value + shake.Value` sobre el Humanoid del personaje local de ese momento.
  - `GrabEffects.shakeCamera()` queda en `CameraRig.shake(Config.CAMERA_SHAKE_STRENGTH, Config.CAMERA_SHAKE_TIME)`.
- El plan 2 agrega `CameraRig.setFovBoost`.

- [ ] **Step 1:** crear `CameraRig`; `CameraRig.reset()` en `Players.LocalPlayer.CharacterAdded` (lo conecta el propio módulo la primera vez que se usa).
- [ ] **Step 2:** cambiar `GrabEffects`.
- [ ] **Step 3: Verificar.** Comando global. `grep -rn "CameraOffset" src/client` → solo `CameraRig.luau`.
- [ ] **Step 4: Commit.** `git commit -m "refactor: CameraRig es el único dueño del desplazamiento de cámara"`

**Test commands:** verificación global + `grep` del Step 3.
**Skills:** `roblox-dev:roblox-ui`, `roblox-dev:roblox-performance`.

---

### Task 4: `AimController` — modo apuntar, cruz y dirección del disparo

**Files:**
- Create: `src/client/Controllers/AimController.luau`
- Modify: `src/client/Controllers/SkillController.luau` (`sendSkill` manda la dirección)

**Interfaces:**
- Consumes: `AimRules.isAimMode`, `Config.AIM_SHOULDER_OFFSET`, `Config.AIM_RAY_LENGTH`; `CameraRig.setShoulder` (Task 3).
- Produces (`AimController`):
  - `AimController.isAiming(): boolean`
  - `AimController.getAimDirection(): Vector3?` — nil si no apunta. Rayo `camera:ViewportPointToRay(viewport.X / 2, viewport.Y / 2)`; empieza en `ray.Origin + ray.Direction * math.max(0, (root.Position - ray.Origin):Dot(ray.Direction))` (no choca con nada entre la cámara y el personaje); largo `AIM_RAY_LENGTH`; excluye el personaje local; punto = choque o final; dirección = `(punto - root.Position).Unit` (nil si mide < 0.01).
  - `SkillController.sendSkill` → `remote:FireServer(AimController.getAimDirection())`.
  - La Task 5 agrega `AimController.showHitMarker()`.

- [ ] **Step 1: Cruz** (en `Init`): ScreenGui "Crosshair" con `ResetOnSpawn = false`, `IgnoreGuiInset = true`, `ScreenInsets = Enum.ScreenInsets.None`, `DisplayOrder = 4`, `Enabled = false`; centro con 4 rayitas blancas (2 × 8 px) y un punto, con borde oscuro, en una caja de 28 px anclada en `(0.5, 0.5)`.
- [ ] **Step 2: Entrar y salir.** `refresh()` al cambiar `Phase`, `Rol`, `HumanSkill`, `State` y el personaje (y `Humanoid.Died`): debe apuntar si `isAimMode(...)` y el personaje está vivo. Entrar (Trove "aiming"): `CameraRig.setShoulder(AIM_SHOULDER_OFFSET)`; guardar y poner `UserGameSettings.RotationType = CameraRelative`; cruz encendida; si `UserInputService.MouseEnabled`, `BindToRenderStep` de la decisión 5. Salir = limpiar el Trove: hombro a cero, `RotationType` restaurado, `UnbindFromRenderStep` y `MouseBehavior = Default`, cruz apagada.
- [ ] **Step 3: Verificar.** Comando global. `grep -rnE "RotationType|MouseBehavior" src/client` → solo `AimController.luau`.
- [ ] **Step 4: Commit.** `git commit -m "feat: cruz en el centro y cámara al hombro con la pistola de agua"`

**Test commands:** verificación global + `grep` del Step 3.
**Skills:** `roblox-dev:roblox-ui`.

---

### Task 5: Aviso de acierto en el cliente — X en la cruz, "¡BONK!" y sonidos

**Files:**
- Modify: `src/shared/Sounds.luau` (riesgo compartido: `SoundName` suma `"Hit" | "Bonk"`; entradas con `id = ""`, volumen 0.7)
- Modify: `src/server/Dev/SelfTests.luau` (la lista del bucle "Sonidos" suma `"Hit"`, `"Bonk"`)
- Modify: `src/client/GrabEffects.luau` (`playUiSound`, `floatTextAt`, `COLORS.bonk`)
- Modify: `src/client/Controllers/AimController.luau` (`showHitMarker`)
- Create: `src/client/Controllers/SkillFeedbackController.luau`

**Interfaces:**
- Consumes: `RemoteNames.SKILL_FEEDBACK`, `Types.SkillFeedbackKind` (Task 2).
- Produces:
  - `GrabEffects.playUiSound(name: Sounds.SoundName)` — sonido 2D (sin `RollOff`), un `Sound` por nombre en `SoundService`, `SoundGroup` "GrabFx"; `id == ""` → no hace nada.
  - `GrabEffects.floatTextAt(position: Vector3, text: string, color: Color3)` — como `floatText`, pero en un `Attachment` de `workspace.Terrain` con `WorldPosition = position`; se borra a los `FX_TEXT_TIME` s.
  - `GrabEffects.COLORS.bonk = Color3.fromRGB(255, 110, 190)`.
  - `AimController.showHitMarker()` — X (dos barras giradas ±45°) en la cruz: aparece en escala 0.6 → 1.2 y se desvanece en 0.3 s; si llega otra, reinicia.
  - `SkillFeedbackController.Start()` — `OnClientEvent(kind: unknown, position: unknown)`: valida `kind == "Hit" or kind == "Bonk"` y `typeof(position) == "Vector3"`; `"Hit"` → `AimController.showHitMarker()` + `playUiSound("Hit")`; `"Bonk"` → `floatTextAt(position + Vector3.new(0, 3, 0), "¡BONK!", COLORS.bonk)` + `playUiSound("Bonk")`.

- [ ] **Step 1:** Sounds y la lista de `SelfTests` (2 casos nuevos).
- [ ] **Step 2:** `GrabEffects`, `showHitMarker` y el controlador nuevo.
- [ ] **Step 3: Verificar.** Comando global. `grep -n "\"Hit\"" src/server/Dev/SelfTests.luau` → aparece.
- [ ] **Step 4: Commit.** `git commit -m "feat: marca de acierto en la cruz y ¡BONK! al golpear con el bate"`

**Test commands:** verificación global + `grep` del Step 3.
**Skills:** `roblox-dev:roblox-ui`.

---

### Task 6: Modelos en la mano — `ToolModels` y `HeldItemService` (con giro del bate)

**Files:**
- Create: `src/server/ToolModels.luau` (módulo de apoyo, sin `require` de servicios)
- Create: `src/server/Services/HeldItemService.luau`
- Modify: `src/server/Services/SkillService.luau` (`usePusher` llama `HeldItemService.swing`)

**Interfaces:**
- Produces (`ToolModels`):
  - `export type ToolKind = "Water" | "Pusher"`
  - `ToolModels.build(kind: ToolKind): (Model, BasePart)` — modelo "HeldItem" y su pieza `Handle`. Las piezas salen de una tabla local `{ size, color, shape, offset }` y se unen al `Handle` con `WeldConstraint`; todas con `Massless`, `CanCollide`/`CanQuery`/`CanTouch = false`, `CastShadow = false`. Pistola: cuerpo azul, tanque naranja (bola) y boquilla amarilla. Bate: mango amarillo delgado y cabeza rosa gruesa (~3 studs en total).
  - `ToolModels.GRIPS: { [ToolKind]: CFrame }` — `C0` inicial respecto a la mano (punto de partida: pistola `CFrame.new(0, -0.3, -0.5) * CFrame.Angles(math.rad(-90), 0, 0)`, bate `CFrame.new(0, -0.2, 0) * CFrame.Angles(math.rad(-60), 0, 0)`); con `Right Arm` (R6) se suma `CFrame.new(0, -0.8, 0)`.
- Produces (`HeldItemService`, único dueño del modelo y su `Weld`):
  - Privada `refresh(player: Player)` — lo que debe tener: `ToolKind` si `player:GetAttribute(Attributes.ROL) == "Humano"`, vivo y `HumanSkill` es `Water` o `Pusher`; si no, nada. Si cambió: destruye el anterior; construye, crea `Weld` (`Part0` = mano, `Part1` = `Handle`, `C0` = grip) y pone el modelo en el personaje.
  - `HeldItemService.swing(player: Player)` — si tiene el bate: tween del `C0` hacia `grip * CFrame.Angles(math.rad(-100), 0, 0)` y vuelta (`TweenInfo.new(0.12, Quad, Out, 0, true)`).
  - `OnPlayerAdded`: Trove por jugador con `CharacterAdded`, cambios de `Rol` y de `HumanSkill` → `refresh`. `OnPlayerRemoving`: destruye modelo y Trove.
- Flecha nueva: `SkillService ──► HeldItemService`.

- [ ] **Step 1:** crear `ToolModels`.
- [ ] **Step 2:** crear `HeldItemService` (al reaparecer, el modelo del personaje viejo muere con él; se borra la referencia antes de crear el nuevo).
- [ ] **Step 3:** `usePusher` → `HeldItemService.swing(player)` antes de buscar objetivos.
- [ ] **Step 4: Verificar.** Comando global. `grep -rn "HeldItem" src/server` → solo `ToolModels`, `HeldItemService` y la llamada de `SkillService`.
- [ ] **Step 5: Commit.** `git commit -m "feat: la pistola y el bate inflable se ven en la mano"`

**Test commands:** verificación global + `grep` del Step 4.
**Skills:** `roblox-dev:roblox-architecture`, `roblox-dev:roblox-performance`.

---

### Task 7: Prueba en Studio

**Files:** ninguno. **Se ejecuta una sola vez al final de las 3 tandas, coordinada por el orquestador**; aquí queda la lista.

- [ ] **Step 1:** copia local, `rojo build`, Play → `selftest` → `N/N`.
- [ ] **Step 2:** Local Server con **3 jugadores**, `zombie Player1`, en `Round`:
  - **P1** Player2 (Water): cruz al centro, cámara al hombro, el personaje gira con la cámara (PC y emulador de teléfono). Apuntar a Player1 a 5, 15 y 28 studs y disparar → lo moja, X en la cruz y sonido (si hay id). Apuntar 2 cuerpos al lado → no acierta. La recarga es de 4 s.
  - **P2** Player1 detrás de una pared en la mira → no lo moja; el chorro termina en la pared.
  - **P3** Recibir un temblor apuntando (que te agarren) y morir apuntando → la cámara vuelve a su sitio.
  - **P4** Pasar a `Results`, al lobby o equipar el bate → sin cruz, mouse libre y giro normal.
  - **P5** Barra del cliente: `RequestSkill:FireServer(Vector3.new(0/0, 0, 0))`, `(Vector3.new(0, 0, -50))`, `(Vector3.new(0, -1, 0))`, `({})`, `("x")` → sin errores; dispara hacia donde mira.
  - **P6** Bate equipado (`skill Player3 Pusher`): se ve en la mano en las 3 ventanas; al usarlo gira, arco rosa, "¡BONK!" sobre cada zombie golpeado. Convertir a Player3, cambiarle la habilidad y resetearlo → el modelo desaparece o cambia sin duplicarse.
- [ ] **Step 3:** anotar P1–P6 en el PR.

**Test commands:** los de arriba.
**Skills:** `roblox-dev:roblox-testing`.

---

### Task 8: CHANGELOG y documentos

**Files:** `CHANGELOG.md`, `docs/ARQUITECTURA.md`, `docs/GDD.md`, `docs/IDEAS.md` (riesgo compartido)

- [ ] **Step 1: `CHANGELOG.md`** `## [Sin publicar]`:
  - `### Agregado`: "Mira con cruz para la pistola de agua: cámara al hombro, el agua va a donde apuntas y una X te avisa si le diste. La pistola y el bate se ven en la mano."
  - `### Cambiado`: "El empujador inflable ahora es el bate inflable (mismo efecto): arco de golpe y ¡BONK! sobre el zombie. La pistola de agua apunta en un cono más angosto y recarga en 4 s (antes 8)."
- [ ] **Step 2: `docs/ARQUITECTURA.md`:** filas `CameraRig` (dueño de `Humanoid.CameraOffset`; reemplaza a `GrabEffects.shakeCamera` en la tabla de dueños), `AimController` (dueño de `RotationType` y `MouseBehavior`), `SkillFeedbackController`, `HeldItemService` + `ToolModels`, `AimRules` en `src/shared`; `RequestSkill(aim: Vector3?)` con su validación; `SkillFeedback` servidor → cliente (`Net.fireClient`, sumidero); flecha `SkillService ──► HeldItemService`.
- [ ] **Step 3: `docs/GDD.md`** sección 10: `WATER_AIM_CONE` 12° reemplaza a `WATER_CONE`; `WATER_COOLDOWN` 4 s; `WATER_AIM_RADIUS`, `WATER_AIM_VERTICAL_SLACK` *(propuesta)*; "Bate inflable" en la tabla de precios y habilidades.
- [ ] **Step 4: `docs/IDEAS.md`:** "Disparar con clic izquierdo en modo apuntar (PC) — evaluar en el playtest."
- [ ] **Step 5: Commit.** `git commit -m "docs: mira, bate inflable y CameraRig"`

**Test commands:** `grep -nE "CameraRig|SkillFeedback" docs/ARQUITECTURA.md` → aparecen.
**Skills:** —
