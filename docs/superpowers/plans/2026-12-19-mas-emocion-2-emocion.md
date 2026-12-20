# Más emoción · Tanda 2 — Rachas, "¡POR POCO!", últimos 10 s, sensación del sprint y animaciones — Plan de implementación

> **Para agentes:** SUB-SKILL OBLIGATORIA: `superpowers:subagent-driven-development` (método ya elegido por el orquestador). Los pasos usan casillas (`- [ ]`).

**Goal:** cada momento importante tiene su propia respuesta corta (racha de rescates o conversiones, "¡POR POCO!", "¡CONVERTIDO!", cuenta 10…1, FOV y líneas al correr), con **un solo texto grande a la vez** y nada de más de 1.5 s; y queda lista la estructura de animaciones de Roblox (IDs vacíos).

**Architecture:** todo efecto visual vive en el cliente. El servidor solo avisa **qué pasó** por un remote nuevo `RoundMoment` (servidor → cliente, solo al afectado) desde `RoundStatsService` (rescates y conversiones, con su conteo) y `RescueService` (por poco). Reglas puras nuevas en **`MomentRules`**. En el cliente, **`MomentController`** las convierte en avisos usando **`HudController.announce`** (el único hueco de texto grande: el nuevo reemplaza al anterior), `CameraRig.shake`, `GrabFxController.confetti` y `GrabEffects.playUiSound`. La cuenta final la dibuja `HudController`. Las animaciones: **`Animations.luau`** (compartido) y **`AnimationPlayer`** (cliente).

**Tech Stack:** Luau `--!strict`, Rojo 7.7.1, Trove 1.8.0, StyLua 2.6.0, Selene 0.33.0. Sin Lune: pruebas puras con `SelfTests`.

**Spec:** `docs/superpowers/specs/2026-12-19-mas-emocion-design.md` (Tanda 2, 1.2 "FOV +8 y líneas de velocidad", 1.5 y "Aclaraciones tras la revisión").

**Orden:** último de los tres en `feat/mas-emocion`. Consume lo que producen los planes 1a y 1b (con estos nombres exactos): atributo `Sprinting` y `SprintController` (1a); `Net.fireClient`, `CameraRig.shake/setShoulder/reset/isReducedMotion`, `GrabEffects.playUiSound`, `AimController`, `HeldItemService.swing`, `SkillController.sendSkill` (1b); `GrabButtonController` (1a).

## Decisiones del arquitecto

1. **Un solo hueco de texto grande = `HudController.announce`.** Rachas, por poco, convertido y la cuenta 10…1 lo usan con `seconds = Config.MOMENT_TEXT_TIME` (1.2; + 0.3 de desvanecido = 1.5 s). Si llegan varios, gana el último (así ya funciona `announce`).
2. **Payload de `RoundMoment`: `(kind: MomentKind, count: number)`**, con `MomentKind = "Rescue" | "Converted" | "NearMiss"`. `"Rescue"` y `"Converted"` llevan el conteo de la ronda (desde 1); `"NearMiss"` lleva 0. El cliente decide el texto: rescate 1 → nada nuevo (ya hay efectos); rescate ≥ 2 → "¡x2 RESCATES!"; conversión 1 → "¡CONVERTIDO!"; conversión ≥ 2 → "¡x3 CONVERSIONES!". Las dos con confeti verde.
3. **"¡POR POCO!" solo con rescate.** El forcejeo nunca libera (D-11), así que no puede haber "liberarse por forcejeo". Lo calcula `RescueService` con la barra **antes** de llamar a `GrabService.tryRescue`; lo ven el rescatador y la víctima. Se manda **después** del aviso de racha, así gana "¡POR POCO!".
4. **Monedas que vuelan:** ya las anima `CoinsController` cuando sube `Coins`; no se agrega nada (con los topes `*_PAID_MAX` simplemente no vuelan).
5. **Cuenta 10…1** solo en `Phase == "Round"`, y en Estampida solo durante un cruce (`CrossTarget ~= ""`): el descanso entre cruces también usa `TimeLeft` y no debe contar.
6. **FOV:** `CameraRig` también es dueño de `Camera.FieldOfView` (guarda el valor base la primera vez). Con "reducir movimiento" no hay FOV ni líneas.
7. **Animaciones de acción las reproduce el cliente dueño** (se replican solas). Con `id == ""` no pasa nada. El giro con tween del bate (servidor, plan 1b) pasa a hacerse **solo si `Animations.BatSwing.id == ""`**.

## Global Constraints

Las mismas del plan 1a (copiadas de `CLAUDE.md`), más:

- **El servidor solo avisa:** `RoundMoment` lo envía solo el servidor con `Net.fireClient`; tiene un sumidero `Net.on` vacío. El cliente valida tipo y rango del payload antes de usarlo.
- **Anti-meta del spec:** efectos cortos (≤ 1.5 s), solo en momentos importantes, nunca tapan el juego; máximo un texto grande a la vez.
- **Un solo dueño:** textos grandes → `HudController.announce`; `CameraOffset` y `FieldOfView` → `CameraRig`; contadores de la ronda → `RoundStatsService`; quién rescata → `RescueService`; remotes → `Net`.
- **Sonidos** `Streak`, `Tick`, `NearMiss`, `SprintStart` con `id = ""` (solo audio de la Creator Store; el orquestador pone los IDs). Animaciones con `id = ""`.
- `--!strict`, comentarios en español, `task.*`, móvil primero, números en `Config.luau`.
- **Verificación de cada tarea:** `export PATH="$HOME/.rokit/bin:$PATH"; stylua --check src && selene src && rojo build -o build/test.rbxl`. `selftest` en la prueba final. Búsquedas con `grep -rnE`.

**Archivos de riesgo compartido:** `src/shared/Config.luau`, `src/shared/Sounds.luau` (Task 1), `src/shared/RemoteNames.luau`, `src/shared/Types.luau` (Task 2), `CHANGELOG.md`, `docs/ARQUITECTURA.md` (Task 8). **No se tocan:** `Net.luau` (ya tiene `fireClient`), arranques, `default.project.json`, `wally.*`, `GrabService`, el lobby, `docs/superpowers/specs/`.

## Review Focus

1. **Lluvia de avisos** (rescate doble + por poco + tic en el mismo segundo): en pantalla solo uno, el último, y se va en ≤ 1.5 s (Task 3 Step 2; Task 7 P3).
2. **Payload falso de `RoundMoment`** (tipo raro, NaN, conteo enorme): el cliente lo ignora sin error (Task 1 casos `readMoment`).
3. **Descanso de la Estampida:** no aparece la cuenta 10…1 en los 5 s de descanso (Task 1 casos `countdownNumber`; Task 7 P4).
4. **FOV pegado:** morir o reaparecer corriendo, o que el servidor corte el sprint, devuelve el FOV normal (Task 5 Step 2; Task 7 P5).
5. **Por poco con la barra ya decidida:** si la barra se llenó, no hay rescate ni aviso (lo garantiza `tryRescue`; Task 2 Step 2).

---

### Task 1: `MomentRules` (TDD), números y sonidos nuevos

**Files:**
- Modify: `src/server/Dev/SelfTests.luau` (primero; bloque `-- Momentos (más emoción)`; la lista del bucle "Sonidos" suma `"Streak"`, `"Tick"`, `"NearMiss"`, `"SprintStart"`)
- Create: `src/shared/MomentRules.luau`
- Modify: `src/shared/Config.luau` (riesgo compartido)
- Modify: `src/shared/Sounds.luau` (riesgo compartido)

**Interfaces:**
- Produces (`MomentRules`, **sin `require`**):
  - `export type MomentKind = "Rescue" | "Converted" | "NearMiss"`
  - `MomentRules.readMoment(kind: unknown, count: unknown, maxCount: number): (MomentKind?, number)` — `kind` uno de los 3 textos (con `rawequal`/comparación directa) y `count` número entero, finito, `0 <= count <= maxCount`; si no, `(nil, 0)`.
  - `MomentRules.streakText(kind: MomentKind, count: number): string?` — `"Rescue"` con `count >= 2` → `` `¡x{count} RESCATES!` ``; `"Converted"` con `count >= 2` → `` `¡x{count} CONVERSIONES!` ``; lo demás → nil.
  - `MomentRules.streakColor(count: number, palette: { Color3 }): Color3` — `palette[math.clamp(count - 1, 1, #palette)]`.
  - `MomentRules.isNearMiss(progress: number, threshold: number): boolean` — `progress == progress and progress >= threshold`.
  - `MomentRules.countdownNumber(phase: string?, mode: string?, crossTarget: string?, timeLeft: number?, from: number): number?` — decisión 5; `timeLeft` entero entre 1 y `from`.
- Produces (`Config`, bloque `-- Momentos (más emoción; propuesta hasta el playtest)`): `NEAR_MISS_PROGRESS = 0.8` (fracción de la barra), `FINAL_COUNTDOWN_FROM = 10` (s), `MOMENT_TEXT_TIME = 1.2` (s), `MOMENT_MAX_COUNT = 999`, `SPRINT_FOV_BOOST = 8` (grados), `SPRINT_FOV_TIME = 0.2` (s).
- Produces (`Sounds`): `SoundName` suma `"Streak" | "Tick" | "NearMiss" | "SprintStart"`, cada uno con `id = ""` y volumen 0.6 (`Tick` 0.4).

- [ ] **Step 1: Escribir los casos** (`pal = { red, green, blue }`; 30 casos):
  - `readMoment(·, ·, 999)`: `("Rescue", 2)` → `("Rescue", 2)`; `("NearMiss", 0)` → `("NearMiss", 0)`; `("Nope", 2)`, `("Rescue", 0/0)`, `("Rescue", 2.5)`, `("Rescue", -1)`, `("Rescue", 1000)`, `(5, 2)`, `("Rescue", "2")`, `(nil, nil)` → kind nil (10).
  - `streakText`: `("Rescue", 1)` → nil; `("Rescue", 2)` → `"¡x2 RESCATES!"`; `("Converted", 3)` → `"¡x3 CONVERSIONES!"`; `("Converted", 1)` → nil; `("NearMiss", 5)` → nil (5).
  - `streakColor(n, pal)`: 1 → red; 2 → red; 3 → green; 4 → blue; 9 → blue (5).
  - `isNearMiss`: `(0.8, 0.8)` true; `(0.79, 0.8)` false; `(1, 0.8)` true; `(0/0, 0.8)` false (4).
  - `countdownNumber(·, 10)`: `("Round","Infection","",10)` → 10; `("Round","Infection","",11)` → nil; `("Round","Infection","",0)` → nil; `("HeadStart","Infection","",5)` → nil; `("Round","Stampede","ZonaA",3)` → 3; `("Round","Stampede","",3)` → nil (6).
- [ ] **Step 2: Comprobar que falla:** `src/shared/MomentRules.luau` no existe.
- [ ] **Step 3:** crear `MomentRules`, Config y Sounds.
- [ ] **Step 4: Verificar.** Comando global sin errores.
- [ ] **Step 5: Commit.** `git commit -m "feat: reglas puras de los momentos de emoción"`

**Test commands:** verificación global; `selftest` en la prueba final.
**Skills:** `roblox-dev:luau-strict-typing`, `roblox-dev:roblox-testing`.

---

### Task 2: Servidor — avisos `RoundMoment` (rachas, convertido, por poco)

**Files:**
- Modify: `src/shared/RemoteNames.luau` (riesgo compartido: `ROUND_MOMENT = "RoundMoment"` -- servidor → cliente, en `ALL`)
- Modify: `src/shared/Types.luau` (riesgo compartido: `export type MomentKind = MomentRules.MomentKind`)
- Modify: `src/server/Services/RoundStatsService.luau`
- Modify: `src/server/Services/RescueService.luau`

**Interfaces:**
- Consumes: `Net.fireClient(name, player, ...)` (plan 1b); `MomentRules.isNearMiss`, `Config.NEAR_MISS_PROGRESS` (Task 1); `GrabRules.progress(endsAt, now, conversionTime)` (existe).
- Produces:
  - `RoundStatsService.recordRescue`: tras sumar, `Net.fireClient(RemoteNames.ROUND_MOMENT, rescuer, "Rescue", counter.rescues)`.
  - `RoundStatsService.recordConversion`: si hay `zombie` con contador, tras sumar, `Net.fireClient(RemoteNames.ROUND_MOMENT, zombie, "Converted", counter.conversions)`. Sin zombie (Estampida) no se avisa.
  - `RoundStatsService.Start`: sumidero `Net.on(RemoteNames.ROUND_MOMENT, Config.NET_MAX_PER_SECOND, function() end)`.
  - `RescueService.tryRescue`: antes del paso 6, `local progress = GrabRules.progress(info.endsAt, workspace:GetServerTimeNow(), Config.GRAB_CONVERSION_TIME)`; tras `recordRescue`, si `MomentRules.isNearMiss(progress, Config.NEAR_MISS_PROGRESS)` → `Net.fireClient(ROUND_MOMENT, rescuer, "NearMiss", 0)` y lo mismo a `victim`.

- [ ] **Step 1:** remote y tipo.
- [ ] **Step 2:** cambios en los dos servicios (no ceden; los avisos van después de que el servidor decidió).
- [ ] **Step 3: Verificar.** Comando global. `grep -rn "ROUND_MOMENT" src/server` → `RoundStatsService` (2) y `RescueService`.
- [ ] **Step 4: Commit.** `git commit -m "feat: el servidor avisa rachas, conversiones y rescates por poco"`

**Test commands:** verificación global + `grep` del Step 3.
**Skills:** `roblox-dev:roblox-security`.

---

### Task 3: `MomentController` — rachas, "¡CONVERTIDO!" y "¡POR POCO!"

**Files:**
- Create: `src/client/Controllers/MomentController.luau`
- Modify: `src/client/Controllers/GrabFxController.luau` (`confetti` público)

**Interfaces:**
- Consumes: `RemoteNames.ROUND_MOMENT` (Task 2); `MomentRules.readMoment`, `streakText`, `streakColor`; `HudController.announce(text, color, seconds)`; `CameraRig.shake(strength, duration)`; `GrabEffects.playUiSound(name)`.
- Produces:
  - `GrabFxController.confetti(player: Player, color: Color3)` — `getRig(watchedByPlayer[player])` y `GrabEffects.burst(rig, color)`; sin rig, nada.
  - `MomentController.Start()` — `OnClientEvent(kind, count)` → `readMoment(kind, count, Config.MOMENT_MAX_COUNT)`; nil → ignora. Paleta local de racha: amarillo, naranja, rojo, morado (`UiTheme.Colors.Yellow`, `Orange`, `Red`, `Color3.fromRGB(190, 90, 255)`).
    - `"Rescue"`: solo si hay texto de racha → `announce(texto, streakColor(count, pal), Config.MOMENT_TEXT_TIME)` + `playUiSound("Streak")`.
    - `"Converted"`: `announce(streakText(...) or "¡CONVERTIDO!", si count ≥ 2 color de racha, si no Colors.Zombie, MOMENT_TEXT_TIME)` + `GrabFxController.confetti(LocalPlayer, GrabEffects.COLORS.convert)` + `playUiSound(if count >= 2 then "Streak" else "Convert")`.
    - `"NearMiss"`: `announce("¡POR POCO!", Colors.Orange, MOMENT_TEXT_TIME)` + `CameraRig.shake(Config.CAMERA_SHAKE_STRENGTH, Config.CAMERA_SHAKE_TIME)` + `playUiSound("NearMiss")`.

- [ ] **Step 1:** `GrabFxController.confetti`.
- [ ] **Step 2:** controlador nuevo (remote buscado en `task.spawn` con `WaitForChild`). No crea etiquetas de texto propias: todo texto grande pasa por `announce` (decisión 1).
- [ ] **Step 3: Verificar.** Comando global. `grep -n "TextLabel" src/client/Controllers/MomentController.luau` → nada.
- [ ] **Step 4: Commit.** `git commit -m "feat: avisos de rachas, convertido y ¡POR POCO!"`

**Test commands:** verificación global + `grep` del Step 3.
**Skills:** `roblox-dev:roblox-ui`.

---

### Task 4: Últimos 10 segundos — número grande, tic y tarjeta que late en rojo

**Files:**
- Modify: `src/client/Controllers/HudController.luau`

**Interfaces:**
- Consumes: `MomentRules.countdownNumber` y `Config.FINAL_COUNTDOWN_FROM`, `MOMENT_TEXT_TIME` (Task 1); `GrabEffects.playUiSound("Tick")`; `UiTheme.Tweens.Pulse`, `UiTheme.play`.
- Produces: `CardRefs` suma `face: Frame` (el `panel.face`). Privada `updateCountdown()` llamada al final de `render()`.
  - `n = countdownNumber(Phase, Mode, CrossTarget, TimeLeft, FINAL_COUNTDOWN_FROM)`. Si `n` y `n ~= lastCountdown` → `HudController.announce(tostring(n), Colors.Red, math.min(0.8, Config.MOMENT_TEXT_TIME))` + `playUiSound("Tick")`.
  - Al empezar (`lastCountdown == nil` y `n`): `UiTheme.play(face, UiTheme.Tweens.Pulse, { BackgroundColor3 = UiTheme.darken(Colors.Red, 0.3) })`. Al terminar (`n == nil` y había): `UiTheme.play(face, UiTheme.Tweens.Fast, { BackgroundColor3 = Colors.Panel })` (cancela el latido).
  - `lastCountdown = n`.

- [ ] **Step 1:** cambios en `HudController`.
- [ ] **Step 2: Verificar.** Comando global sin errores.
- [ ] **Step 3: Commit.** `git commit -m "feat: cuenta regresiva de los últimos 10 segundos"`

**Test commands:** verificación global.
**Skills:** `roblox-dev:roblox-ui`.

---

### Task 5: Sensación del sprint — FOV +8, líneas de velocidad y sonido

**Files:**
- Modify: `src/client/CameraRig.luau` (`setFovBoost`)
- Modify: `src/client/Controllers/SprintController.luau`

**Interfaces:**
- Consumes: atributo `Sprinting` (plan 1a); `CameraRig.isReducedMotion` (plan 1b); `Config.SPRINT_FOV_BOOST`, `SPRINT_FOV_TIME` (Task 1); `GrabEffects.playUiSound("SprintStart")`.
- Produces:
  - `CameraRig.setFovBoost(delta: number)` — tween de `workspace.CurrentCamera.FieldOfView` a `baseFov + delta` en `SPRINT_FOV_TIME` s; `baseFov` se lee la primera vez. Con `isReducedMotion()`, `delta` cuenta como 0. `CameraRig.reset()` también vuelve el FOV a `baseFov`.
  - `SprintController`: al cambiar `Sprinting` del jugador local → `on`: `setFovBoost(SPRINT_FOV_BOOST)`, líneas encendidas, `playUiSound("SprintStart")`; `off`: `setFovBoost(0)`, líneas apagadas. Al reaparecer, apagar todo.
  - Líneas de velocidad: ScreenGui "SpeedLines" (`IgnoreGuiInset = true`, `DisplayOrder = 0`, `Enabled = false`) con 6 `Frame` blancos de 2 px × 18 % del alto, `BackgroundTransparency = 0.75`, 3 en cada borde (entre 3 % y 8 % del ancho); un tween que se repite (`TweenInfo.new(0.35, Linear, In, -1)`) que las baja de `Y = -0.2` a `Y = 1.0`, desfasadas. Solo corren mientras `Enabled`; con "reducir movimiento" no se encienden.

- [ ] **Step 1:** `CameraRig.setFovBoost`.
- [ ] **Step 2:** cambios en `SprintController` (las conexiones y tweens de las líneas viven en un Trove que se limpia al apagar).
- [ ] **Step 3: Verificar.** Comando global. `grep -rn "FieldOfView" src/client` → solo `CameraRig.luau`.
- [ ] **Step 4: Commit.** `git commit -m "feat: FOV y líneas de velocidad al correr"`

**Test commands:** verificación global + `grep` del Step 3.
**Skills:** `roblox-dev:roblox-ui`, `roblox-dev:roblox-performance`.

---

### Task 6: Animaciones (estructura) — `Animations.luau`, `AnimationPlayer` y enganches

**Files:**
- Modify: `src/server/Dev/SelfTests.luau` (primero; bloque `-- Animaciones (más emoción)`)
- Create: `src/shared/Animations.luau`
- Create: `src/client/AnimationPlayer.luau` (módulo de apoyo)
- Modify: `src/client/Controllers/SkillController.luau`, `src/client/Controllers/GrabButtonController.luau`, `src/client/Controllers/AimController.luau`, `src/server/Services/HeldItemService.luau`

**Interfaces:**
- Produces (`Animations`, como `Sounds.luau`):
  - `export type AnimationName = "WaterAim" | "WaterShoot" | "BatSwing" | "ZombieGrab" | "ZombieLeap" | "ZombieRoar"`
  - `export type AnimationInfo = { id: string }`; las 6 con `id = ""` (forma `"rbxassetid://…"` cuando se llenen), congeladas.
- Produces (`AnimationPlayer`):
  - `AnimationPlayer.play(name: Animations.AnimationName, looped: boolean?): AnimationTrack?` — `id == ""` → nil. Busca el `Animator` del Humanoid local; un track por `Animator` y nombre (tabla con claves débiles); `LoadAnimation` dentro de `pcall`; `Priority = Action`; `Looped = looped == true`; `:Play()`.
  - `AnimationPlayer.stop(name: Animations.AnimationName)` — para el track si existe.
- Enganches:
  - `SkillController.sendSkill`, tras `FireServer`: `Water` → `"WaterShoot"`, `Pusher` → `"BatSwing"`, `Leap` → `"ZombieLeap"`, `Roar` → `"ZombieRoar"` (tabla local con la habilidad equipada del bando).
  - `GrabButtonController`: al cambiar el `State` local a `"Agarrando"` → `play("ZombieGrab")`.
  - `AimController`: al entrar → `play("WaterAim", true)`; al salir (en el Trove) → `stop("WaterAim")`.
  - `HeldItemService.swing`: el tween solo si `Animations.BatSwing.id == ""` (decisión 7).

- [ ] **Step 1: Casos en `SelfTests`** (6): para cada nombre, `typeof(info) == "table"`, `typeof(info.id) == "string"` y `info.id == "" or string.sub(info.id, 1, 13) == "rbxassetid://"`.
- [ ] **Step 2: Comprobar que falla:** `src/shared/Animations.luau` no existe.
- [ ] **Step 3:** crear los dos módulos y los cuatro enganches.
- [ ] **Step 4: Verificar.** Comando global. `grep -rn "LoadAnimation" src` → solo `AnimationPlayer.luau`.
- [ ] **Step 5: Commit.** `git commit -m "feat: estructura de animaciones (IDs vacíos no rompen nada)"`

**Test commands:** verificación global + `grep` del Step 4.
**Skills:** `roblox-dev:roblox-architecture`.

---

### Task 7: Prueba en Studio (y creación opcional de animaciones)

**Files:** ninguno en el paso de prueba; `src/shared/Animations.luau` solo si llegan IDs. **La coordina el orquestador, una sola vez al final de las 3 tandas.**

- [ ] **Step 1:** copia local, `rojo build`, Play → `selftest` → `N/N` (incluye los casos de los planes 1a, 1b y 2).
- [ ] **Step 2:** Local Server con **3 jugadores**, `zombie Player1`:
  - **P1** Player2 rescata a Player3 dos veces en la ronda → la 2.ª muestra "¡x2 RESCATES!" (amarillo → naranja con la 3.ª). Rescatar con la barra en ≥ 80 % → los dos ven "¡POR POCO!" y un temblor corto.
  - **P2** Player1 convierte → "¡CONVERTIDO!" con confeti verde; la 2.ª conversión → "¡x2 CONVERSIONES!".
  - **P3** Provocar dos avisos casi juntos → en pantalla solo uno, el último; ninguno dura más de 1.5 s.
  - **P4** Últimos 10 s de Infección: 10…1 en el centro con tic y la tarjeta late en rojo; en Estampida, durante cada cruce sí y en el descanso no (`mode stampede`).
  - **P5** Correr: el FOV sube un poco y aparecen líneas sutiles en los bordes; al soltar, al vaciarse o al morir corriendo, todo vuelve a la normalidad. Con "reducir movimiento" no hay FOV ni líneas.
  - **P6** Barra del cliente: `RoundMoment` no se puede enviar de vuelta con efecto (sumidero) y la consola queda limpia.
- [ ] **Step 3 (opcional, la coordina el orquestador):** crear en la **copia local** de Studio las 6 animaciones (editor de animaciones o `generate_animation`) y dejar instrucciones para que **Mayk las publique desde su cuenta** (una animación solo funciona en juegos del mismo dueño) y pegue los IDs en `Animations.luau` o se los pase a Claude. Antes de cambios grandes en Studio, pedir guardar una versión del lugar. Con IDs: repetir P1/P2 con el bate, el agua y el agarre y ver que se animan en las 3 ventanas; el bate ya no gira con tween.
- [ ] **Step 4:** anotar P1–P6 (y el paso 3, si se hizo) en el PR.

**Test commands:** los de arriba.
**Skills:** `roblox-dev:roblox-testing`.

---

### Task 8: CHANGELOG y documentos

**Files:** `CHANGELOG.md`, `docs/ARQUITECTURA.md` (riesgo compartido)

- [ ] **Step 1: `CHANGELOG.md`** `## [Sin publicar]` → `### Agregado`: "Más emoción: avisos de racha (¡x2 RESCATES!, ¡x3 CONVERSIONES!), ¡CONVERTIDO! con confeti para el zombie, ¡POR POCO! al rescatar en el último momento, cuenta regresiva de los últimos 10 segundos y efecto de velocidad al correr. Solo un aviso grande a la vez." Y: "Estructura para animaciones de Roblox (pistola, bate y zombie); se activan cuando se publiquen."
- [ ] **Step 2: `docs/ARQUITECTURA.md`:** `RoundMoment` (servidor → cliente, `(kind, count)`, `Net.fireClient`, sumidero); filas `MomentController`, `MomentRules`, `Animations` (shared), `AnimationPlayer` (apoyo); `CameraRig` también dueño de `Camera.FieldOfView`; "textos grandes → `HudController.announce`" en la tabla de dueños; `RoundStatsService` y `RescueService` envían `RoundMoment`.
- [ ] **Step 3: Commit.** `git commit -m "docs: momentos de emoción y animaciones"`

**Test commands:** `grep -nE "RoundMoment|MomentController" docs/ARQUITECTURA.md` → aparecen.
**Skills:** —
