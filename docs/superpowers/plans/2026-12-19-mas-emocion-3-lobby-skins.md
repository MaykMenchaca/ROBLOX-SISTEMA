# Más emoción — Tanda 3: lobby isla y quitar skins — Plan de implementación

> **Para agentes:** SUB-SKILL OBLIGATORIA: `superpowers:subagent-driven-development` (el orquestador ya eligió el método). Los pasos usan casillas (`- [ ]`).

**Goal:** cambiar el lobby escolar por una **isla flotante** colorida (`lobby-2`) de la que, si te caes, vuelves al punto de aparición sin morir. También se quitan las 8 skins provisionales (la pestaña Skins dice "Próximamente") sin romper los perfiles que ya compraron alguna.

**Architecture:** las skins se quitan **solo de los datos** (`Config.SHOP_ITEMS`/`SHOP_ORDER` y `SkinLooks.LOOKS`). `ShopRules`, `ShopService`, `DataService` y `SkinService` no cambian: ya ignoran un id que no esté en el catálogo (`findItem` → nil, `validEquipped` → `""`, `LOOKS[id]` → nil). `ShopPanel` muestra un letrero "PRÓXIMAMENTE" cuando la pestaña elegida no tiene tarjetas. El lobby lo sigue construyendo el script de Studio `scripts/map/construir-lobby.luau` (fuera de Rojo): todo sube a `BASE_Y`, se quitan las bardas y lo escolar y se agregan la isla, lo que cuelga debajo y una **parte de regreso** invisible con la etiqueta `LobbyReturn`. Un controlador de cliente nuevo, `LobbyReturnController` (mismo patrón que `TrampolineController`), mueve al personaje **propio** al punto de aparición cuando toca esa parte. No hay remotes nuevos ni estado del servidor.

**Tech Stack:** Luau `--!strict`, Rojo 7.7.1, Trove 1.8.0, StyLua 2.6.0, Selene 0.33.0. Sin Lune: las reglas puras se prueban con `SelfTests` en Studio.

**Spec:** `docs/superpowers/specs/2026-12-19-mas-emocion-design.md`, secciones "Tanda 3" y "Aclaraciones" (la última viñeta trata del regreso al caer). Formato: brief `.superpowers/orquestador/mas-emocion/brief-arquitecto-3.md`.

## Decisiones del arquitecto

1. **Requisito previo:** esta tanda se hace en `feat/mas-emocion` **después** de las tandas 1 y 2. Esas tandas ya tocaron `Config.luau` (entrada `Pusher`, Sprint, agua), `SelfTests.luau` y quizá `ShopPanel` (`SKILL_TEXT`). Aquí se editan **solo** los bloques que dice cada tarea.
2. **`SKIN_PRICES` se queda** en `Config` porque el GDD 10 lo usa como escalera de precios para las skins de Blender. Se le cambia el comentario a "sin uso hasta las skins de Blender".
3. **Los perfiles no se migran.** `Inventory.Skins.Uniform = true` puede quedar guardado: no estorba, porque `ShopController` solo dibuja lo que hay en `SHOP_ORDER`. Al cargar, `ShopService.applyLoadout` ya cambia una skin equipada que no exista por `""`.
4. **Isla:** centro (300, ·, 260), como antes. `BASE_Y = 59`: la cara de arriba del pasto queda en **Y = 60**. La parte de arriba es un cilindro de **160** de diámetro (radio 80), así que cabe el rectángulo viejo de 120 × 90. Se conservan las posiciones de lo que se queda.
5. **Borde:** un seto bajo (2.5 de alto, sólido) alrededor de toda la isla. Nadie se cae por accidente, pero se puede saltar y caer: así se prueba el regreso.
6. **Regreso:** una losa invisible con `CanTouch = true` y sin colisión, de 240 × 220 y 8 de grueso, en Y mundial 14–22, entre las nubes. Lleva la etiqueta `LobbyReturn` y el atributo `ReturnCFrame` (CFrame del punto de aparición + 3 de altura). El cliente usa ese atributo. Si falta, usa el primer `SpawnLocation` que no esté dentro de `Workspace.Mapa`.
7. **Lo escolar que se quita:** losetas a cuadros, bardas de ladrillo con remate y barreras, valla de barrotes, murales de confeti, mirador con telescopio y "VISTA AL PATIO", regalos o "mochilas" y guirnaldas (se quedaban flotando sin bardas). Las dos bancas del mirador se quedan como "mirador de nubes".
8. **Fuera de esta tanda:** cielo o `Lighting`, skins de Blender, letrero dinámico de "Siguiente ronda", migración de perfiles.

## Global Constraints

Copiadas de `CLAUDE.md` (reglas técnicas) y del spec:

- **El servidor manda.** Esta tanda no agrega remotes. El regreso al caer solo mueve el personaje **propio** en el cliente (el cliente ya simula su personaje) y no cambia ningún estado del juego.
- **Nunca confíes en datos del cliente:** no hay datos nuevos del cliente. La tienda sigue validando en `ShopService` (id, catálogo, fase, saldo).
- **Datos del jugador con una sola capa de guardado:** no se toca `DataService` ni ProfileStore.
- **Arquitectura:** ModuleScripts sin Knit. Arranques únicos en `src/server/init.server.luau` y `src/client/init.client.luau`, que **no se modifican**: el controlador nuevo se carga solo desde `Controllers/`. `Init` no llama a otros módulos y `Start` no espera.
- **Lógica pura en `src/shared/`.** Los números del juego van en `Config.luau`. Los del lobby van como constantes locales del script de Studio, porque este se ejecuta sin Rojo.
- **Un solo dueño por cosa:** aspecto → SkinService (no se toca); catálogo → `Config`; velocidad → MovementService y estado → atributo `State` (no se tocan); el lobby → `construir-lobby.luau`.
- **Limpieza:** las conexiones por pieza etiquetada se desconectan cuando la pieza pierde la etiqueta (patrón de `TrampolineController`).
- **APIs modernas:** `task.wait`, `task.spawn`, `task.delay`; nunca `wait()`, `spawn()` ni `delay()`.
- **Móvil primero:** el letrero "Próximamente" es grande y legible en teléfono. **Apto para todas las edades.** Nada del Toolbox: la isla se hace con partes.
- **Nunca conectar Rojo al lugar de Team Create.** El script del lobby lo ejecuta el orquestador en la copia local, en modo edición y después de guardar una versión (Task 5). **Las tareas no lo ejecutan.**
- `--!strict` en todo archivo. Identificadores en inglés y comentarios en español para principiantes. El repo es público: nada de datos personales.
- Commits con Conventional Commits en español en la rama `feat/mas-emocion`. Las tareas no hacen push ni PR y no instalan nada.
- **No se tocan** (son de las tandas 1 y 2): `GrabService`, `SkillService`, `MovementService`, `SprintRules`, `CameraRig`, `Animations`, `Sounds`, `GrabEffects`, `Net.luau`, `RemoteNames.luau`, `Types.luau`, los arranques, `default.project.json` ni `wally.*`.
- **Verificación de cada tarea con código en `src`** (bash): `export PATH="$HOME/.rokit/bin:$PATH"; stylua --check src && selene src && rojo build -o build/test.rbxl` → sin errores. **Tareas del lobby:** `stylua --check scripts/map/construir-lobby.luau && selene scripts/map/construir-lobby.luau` → sin errores. Las pruebas puras se corren en Studio: Play → barra de comandos de la ventana **Server** → `game.ServerStorage.DevCommands:Invoke("selftest")` → `N/N`. No hay `rg`: para buscar se usa `grep -rnE`.

**Archivos de riesgo compartido:** `src/shared/Config.luau` (Task 1), `src/server/Dev/SelfTests.luau` (Task 1; también lo tocan las tandas 1 y 2), `CHANGELOG.md`, `docs/ARQUITECTURA.md` y `docs/GDD.md` (Task 6). No se tocan `Types.luau`, `Net*`, `RemoteNames.luau`, `default.project.json` ni `wally.*`.

## Review Focus

1. **Perfil con una skin vieja comprada o equipada** (`Uniform`): no hay errores en la consola, `HumanSkin` queda en `""` al cargar, el avatar se ve normal y `buy Player1 Uniform` responde `Unknown`. Casos "skin vieja" en Task 1; guion P3 en Task 5.
2. **Caer por cualquier lado, también desde el trampolín o el obby:** vuelves al punto de aparición vivo, **sin seguir cayendo** (la velocidad se pone en cero) y sin rebotar dos veces seguidas (espera de 1 s). Lo cubren la Task 2 (código), la Task 3 (tamaño de la losa y asserts) y el guion P5 de la Task 5.
3. **Tocar la losa de regreso muerto o anclado** (agarrado o atrapado): no pasa nada. Lo cubre la Task 2.
4. **Volver a ejecutar el script con un `SpawnLocation` que ya existe:** no se duplica nada y el punto de aparición sube a Y ≈ 60. `LoadCharacter` y el Paciente Cero aparecen en la isla, no en el suelo viejo. Cubren la Task 3 (asserts) y el guion P2 y P6 de la Task 5.
5. **Pestaña Skins vacía en el teléfono:** se ve "PRÓXIMAMENTE", no quedan tarjetas fantasma ni huecos y el brillo del botón TIENDA no se enciende por skins. Cubren la Task 1 y el guion P4 de la Task 5.

---

### Task 1: Quitar las 8 skins y pestaña Skins "Próximamente" (TDD)

**Files:**
- Modify: `src/server/Dev/SelfTests.luau` (primero; riesgo compartido: solo los bloques `-- Tienda (4.6)` y `-- Skins (4.7)`)
- Modify: `src/shared/Config.luau` (riesgo compartido: solo `SHOP_ITEMS`, `SHOP_ORDER` y el comentario de `SKIN_PRICES`)
- Modify: `src/server/SkinLooks.luau`
- Modify: `src/client/ShopPanel.luau`

**Interfaces:**
- Consumes: `ShopRules.*` (sin cambios); `Config.SHOP_ITEMS.Water/Pusher/Leap/Roar` tal como los dejó la Tanda 1 (no se edita su contenido).
- Produces (`Config`): `SHOP_ITEMS` solo con `Water`, `Pusher`, `Leap` y `Roar`; `SHOP_ORDER = { "Water", "Pusher", "Leap", "Roar" }`. `SKIN_PRICES` se queda, con el comentario `-- escalera de precios de skins (monedas); sin uso hasta las skins de Blender (GDD 10)`.
- Produces (`SkinLooks`): se conservan `Region`, `LookPart`, `Look`, `ZOMBIE_GREEN`, `regionOf` y el congelado. `LOOKS: { [string]: Look } = {}`. Se borran los ayudantes que quedan sin uso (`rgb`, `rotZ`, `at`, `ball`, `block`, `cylinder`, `GOLD`, `STEEL`, `NEON_BLUE`). El encabezado dice: "catálogo vacío hasta las skins de Blender; SkinService ignora ids que no estén aquí".
- Produces (`ShopPanel`): `Refs.comingSoon: Frame`. Lo crea `local function createComingSoon(face: Frame, scroll: ScrollingFrame): Frame`, con la misma `Position` y `Size` que `scroll`, `BackgroundTransparency = 1`, `ZIndex = 2` y `Visible = false`. Lleva un título `UiTheme.label("Title", "PRÓXIMAMENTE", Colors.Yellow, 48)` con `UiTheme.textOutline(title, Colors.Outline, 3)` en la mitad de arriba y un texto `UiTheme.label("Text", "Skins nuevas en camino", Colors.White, 28, UiTheme.Fonts.Body)` debajo. `ShopPanel.setTab(refs, tab)` cuenta las tarjetas visibles y pone `refs.comingSoon.Visible = visibles == 0`. `ShopController` no cambia.

- [ ] **Step 1: Cambiar las pruebas.** En el bloque `-- Tienda (4.6)`, después de `local items = Config.SHOP_ITEMS`, agregar un catálogo de prueba con skins inventadas para que las reglas de skins se sigan probando:

```lua
local function testSkin(side: ShopRules.Side, price: number): ShopRules.ItemInfo
	return { kind = "Skin", side = side, price = price, label = "Prueba", color = Color3.new(1, 1, 1) }
end
local testItems: { [string]: ShopRules.ItemInfo } = {
	Water = items.Water,
	Pusher = items.Pusher,
	TestHumanSkin = testSkin("Humano", 100),
	TestHumanSkin2 = testSkin("Humano", 250),
	TestZombieSkin = testSkin("Zombie", 250),
}
```

  - En los casos `findItem`, `canBuy`, `canEquip`, `nextSkin`, `validEquipped` y `cardState`, cambiar `"Uniform"`/`items.Uniform` por `"TestHumanSkin"`/`testItems.TestHumanSkin`, `Explorer` por `TestHumanSkin2` y `Clown` por `TestZombieSkin`. En los casos que reciben catálogo, pasar `testItems`. Renombrar `ownsUniform` a `ownsTestSkin`. Se mantienen los mismos valores esperados (precios 100 y 250, 99 → `NotEnough`, 249 → `CantAfford`). Los casos de `items.Water`/`items.Pusher` siguen con `items`. Los de `encodeOwned`/`decodeOwned` no cambian: son textos sueltos.
  - Catálogo: `"catálogo: orden e ids coinciden"` pasa a `#Config.SHOP_ORDER == 4 and itemCount == 4`. `"catálogo: precios de skins"` se **reemplaza** por `check("catálogo: sin skins (Próximamente)", noSkins)`, donde `noSkins` = ningún artículo de `items` tiene `kind == "Skin"`.
  - Caso nuevo, `check("catálogo: skin vieja se ignora", ShopRules.findItem("Uniform", items, 32) == nil and ShopRules.validEquipped(items, "Skin", "Humano", "Uniform", ownsAll, "") == "")`.
  - En el bloque `-- Skins (4.7)`, agregar `check("skins: catálogo de aspectos vacío", next(SkinLooks.LOOKS) == nil)`. Los demás casos de ese bloque no cambian: pasan con 0 skins.
- [ ] **Step 2: Comprobar que falla.** Verificación global y luego `selftest`. Deben fallar "orden e ids coinciden", "sin skins", "skin vieja se ignora" y "catálogo de aspectos vacío".
- [ ] **Step 3: Quitar las 8 entradas** de `Config` y sus looks de `SkinLooks` (dejar lo que dice Interfaces).
- [ ] **Step 4: Letrero "Próximamente"** en `ShopPanel` (`createComingSoon`, campo en `Refs` y `setTab`).
- [ ] **Step 5: Verificar.** Verificación global sin errores y `selftest` → `N/N`. `grep -rnE "Uniform|Explorer|Astronaut|Superhero|Skull|Clown|Wrestler|Robot" src` → solo puede salir `SelfTests.luau`, en el caso "skin vieja", y `DataRules`/`SelfTests` con `Uniforme` (prueba de limpieza de datos). `git diff --stat src/server/Services/SkinService.luau src/server/Services/ShopService.luau src/server/Services/DataService.luau src/shared/ShopRules.luau` → vacío.
- [ ] **Step 6: Commit.** `git add src/server/Dev/SelfTests.luau src/shared/Config.luau src/server/SkinLooks.luau src/client/ShopPanel.luau && git commit -m "feat: quitar las skins provisionales y mostrar Próximamente en la tienda"`

**Test commands:** verificación global + `selftest` + los dos comandos de Step 5.
**Skills:** `roblox-dev:roblox-testing`, `roblox-dev:roblox-ui`, `roblox-dev:luau-strict-typing`.

---

### Task 2: `LobbyReturnController` (regreso al caer de la isla)

**Files:**
- Create: `src/client/Controllers/LobbyReturnController.luau`

**Interfaces:**
- Consumes: piezas con la etiqueta `"LobbyReturn"` y el atributo opcional `"ReturnCFrame"` (CFrame). Las crea la Task 3, pero el controlador funciona con cualquier pieza que tenga la etiqueta.
- Produces: `LobbyReturnController.Start()`, sin `Init`. Constantes locales: `TAG = "LobbyReturn"`, `TARGET_ATTRIBUTE = "ReturnCFrame"`, `COOLDOWN = 1` (segundos), `LIFT = 3` (studs sobre el `SpawnLocation` cuando se usa el respaldo). Estado: `connections: { [Instance]: RBXScriptConnection }` y `lastReturn: number`.
  - `local function findTarget(pad: BasePart): CFrame?` usa el atributo si `typeof(value) == "CFrame"` y su `Position` es finita (`p.X == p.X` y `math.abs(p.X) < 1e6` en los tres ejes). Si no, usa el primer `SpawnLocation` de `Workspace:GetDescendants()` que no esté dentro de `Workspace:FindFirstChild("Mapa")`, con `spawn.CFrame + Vector3.new(0, LIFT, 0)`. Si no hay ninguno, devuelve `nil` y avisa con `warn` **una sola vez**.
  - `local function sendHome(pad: BasePart, hit: BasePart)`. Sale sin hacer nada en estos casos, en este orden: `hit` no es del `Players.LocalPlayer.Character`; no hay `Humanoid` o tiene `Health <= 0`; no hay `HumanoidRootPart` o está `Anchored`; no pasó `COOLDOWN` desde `lastReturn`; `findTarget` da nil. Si pasa todo: `lastReturn = os.clock()`, `root.AssemblyLinearVelocity = Vector3.zero` y `character:PivotTo(target)`.
  - `watch` y `unwatch` funcionan igual que en `TrampolineController` (`Touched` por pieza; se desconecta con `GetInstanceRemovedSignal`). `Start` conecta las señales Added y Removed y recorre `GetTagged`.
- Encabezado: "mueve solo a TU personaje al punto de aparición del lobby si te caes de la isla; corre en el cliente porque cada cliente mueve su personaje; no manda nada al servidor ni cambia el estado del juego".

- [ ] **Step 1: Crear el controlador** con lo de arriba.
- [ ] **Step 2: Verificar.** Verificación global sin errores y `selftest` → mismo `N/N` que en la Task 1. `grep -nE "FireServer|SetAttribute|Heartbeat|RenderStepped|wait\(" src/client/Controllers/LobbyReturnController.luau` → nada. `grep -n "LobbyReturn" src/client/Controllers/LobbyReturnController.luau` → la constante `TAG`.
- [ ] **Step 3: Commit.** `git add src/client/Controllers/LobbyReturnController.luau && git commit -m "feat: volver al punto de aparición al caer de la isla del lobby"`

**Test commands:** verificación global + `selftest` + greps de Step 2. El regreso se prueba en la Task 5.
**Skills:** `roblox-dev:roblox-architecture`, `roblox-dev:roblox-security`, `roblox-dev:roblox-performance`.

---

### Task 3: Lobby isla: estructura, borde, losa de regreso y punto de aparición

**Files:**
- Modify: `scripts/map/construir-lobby.luau`

**Interfaces:**
- Produces, para la Task 2 y el mapa: etiqueta `"LobbyReturn"` y atributo `"ReturnCFrame"` = `SPAWN_CFRAME + Vector3.new(0, RETURN_LIFT, 0)` en cada pieza de tipo `"Return"`. `Workspace.Lobby` con el atributo `Version = "lobby-2"`. `SpawnLocation` en `SPAWN_CFRAME`.
- Constantes nuevas o cambiadas: `VERSION = "lobby-2"`, `BASE_Y = 59`, `ISLAND_DIAMETER = 160` y `ISLAND_RADIUS = ISLAND_DIAMETER / 2`, `RETURN_TAG = "LobbyReturn"`, `RETURN_ATTRIBUTE = "ReturnCFrame"`, `RETURN_LIFT = 3`. Se copian de otros lugares, con un comentario de dónde: `PATIO_EDGE_Z = 117` (barda norte del patio, `docs/mapas/patio.md`) y `AFK_MAX_STEP = 60` (`Config`). `SPAWN_CFRAME = CFrame.new(CENTER_X + SPAWN_LOCAL.X, BASE_Y + 1.2, CENTER_Z + SPAWN_LOCAL.Z) * CFrame.Angles(0, math.pi, 0)`, definido **antes** de construir las piezas.

- [ ] **Step 1: Subir todo.** `add()` suma `Vector3.new(CENTER_X, BASE_Y, CENTER_Z)`. Así las Y locales de lo que se queda (cara del suelo en Y local 1) no cambian. Actualizar el encabezado: isla flotante `lobby-2`, cara de arriba en Y mundial 60, la losa de regreso y que se quitó lo escolar.
- [ ] **Step 2: Quitar lo escolar** (decisión 7): la sección 3.1 completa, `MiradorBase`/`Cinta`/`Letrero`/`Texto`, barandales, escalera, telescopio, `Regalo*` y guirnaldas. Las bancas `bench(side * 28, -41, "X", MADERA, -1)` se quedan bajo el título `3.7 Mirador de nubes`. Borrar las funciones y colores que queden sin uso (`stairs`, `rail`, `LADRILLO`, `CEMENTO`… lo que marque selene).
- [ ] **Step 3: Nueva sección 3.1 "Isla"** (Y locales):

| Pieza | Forma y medida | Y local | Tipo |
|---|---|---|---|
| `IslaPasto` | `pole`, diámetro 160 | −1 a 1 | Solid, pasto `look(104, 178, 92, Grass)` |
| `IslaOrilla` | `pole`, diámetro 161 | −3 a −1 | Deco, tierra |
| `IslaRoca` ×5 | `pole`, diámetros 150, 124, 94, 60, 28 | tramos de 8 desde −3 hacia abajo (−3/−11, −11/−19, −19/−27, −27/−35, −35/−43) | Deco, alternar `PIEDRA` y una roca más oscura |
| `Seto` ×48 | caja 1.6 × 2.5 × 10.6 en radio 78, Y 1 a 3.5 | — | Solid, `SETO` |
| `SetoFlor` ×24 | `ball` 1.2 encima de cada seto par | 3.9 | Deco, `color(i)` |

  Cada seto `i` (0–47) tiene ángulo `a = i * 2π / 48`, posición `(cos a * 78, 2.25, sin a * 78)` y `rotation = v(0, -math.deg(a), 0)`: su largo, en Z, queda tangente al borde.
- [ ] **Step 4: Soportes de lo que estaba pegado a las bardas.** `EL ZOMBIE`: dos `LetreroPilar`, cajas sólidas 4 × 14 × 3 (Y 1–15) centradas en X ±52 y Z 44.3, color `MORADO`, más `LetreroBase` deco (X −57 a 57, Y 13–15, Z 43.6–45). Tablero "Siguiente ronda": dos postes `pole` de 1 en X −59.5, Z ±17.5, Y 1–23, `NEGRO`. La tienda ya tiene `TiendaFondo` y postes: no cambia.
- [ ] **Step 5: Losa de regreso.** `box("Regreso", -120, 120, -45, -37, -110, 110, INVISIBLE, "Return")` (Y mundial 14–22, Z mundial 150–370). En `build()`, el tipo `"Return"` lleva `CanCollide = false`, `CanQuery = false`, **`CanTouch = true`**, `Transparency = 1`, `CastShadow = false`, `CollectionService:AddTag(part, RETURN_TAG)` y `part:SetAttribute(RETURN_ATTRIBUTE, SPAWN_CFRAME + Vector3.new(0, RETURN_LIFT, 0))`. La rama general `kind ~= "Solid"` no debe dejarle `CanTouch = false`.
- [ ] **Step 6: Revisiones** (sección 4; cada una con `assert` y un mensaje en español):
  - `#pieces <= MAX_PIECES`, como antes.
  - Punto de aparición libre: `p = SPAWN_LOCAL + Vector3.new(CENTER_X, BASE_Y, CENTER_Z)`, alturas `high.Y > BASE_Y + 1.2 and low.Y < BASE_Y + 8`.
  - Toda pieza `"Solid"` tiene su centro a ≤ `ISLAND_RADIUS` del centro en horizontal.
  - Hay al menos una pieza `"Return"` y la parte de arriba de todas está por debajo de `BASE_Y - 20`.
  - `CENTER_Z - ISLAND_RADIUS - PATIO_EDGE_Z > AFK_MAX_STEP` (65 > 60) y el borde norte de la losa de regreso queda a más de `PATIO_EDGE_Z + 20`.
- [ ] **Step 7: Punto de aparición** (sección 5): `pad.CFrame = SPAWN_CFRAME`. Lo demás no cambia: se respeta el `SpawnLocation` que ya exista fuera de `Mapa` y `Lobby`.
- [ ] **Step 8: Verificar.** Comandos del lobby sin errores. `grep -nE "Loseta|Barda|Valla|Mirador(Base|Texto)|Telescopio|Regalo|Guirnalda|PATIO\"" scripts/map/construir-lobby.luau` → nada. `grep -c "lobby-2" scripts/map/construir-lobby.luau` → 1 o más. **No se ejecuta el script** (lo hace el orquestador en la Task 5).
- [ ] **Step 9: Commit.** `git add scripts/map/construir-lobby.luau && git commit -m "feat: lobby isla flotante con borde y regreso al caer"`

**Test commands:** `stylua --check scripts/map/construir-lobby.luau && selene scripts/map/construir-lobby.luau` + greps de Step 8.
**Skills:** `roblox-dev:roblox-performance` (presupuesto de piezas, piezas deco sin colisión ni sombra).

---

### Task 4: Lobby isla: rocas colgantes, cascadas, nubes e islotes

**Files:**
- Modify: `scripts/map/construir-lobby.luau` (nueva sección `3.10 Debajo y alrededor de la isla`, antes de `SPAWN_LOCAL`)

**Interfaces:**
- Consumes: `BASE_Y`, `ISLAND_RADIUS`, `pole`, `ball`, `box`, `add`, `look`, `color` y `v` (Task 3). Todo lo de esta tarea es **Deco** (sin colisión ni sombra y con `CanTouch = false`), así que no activa el regreso ni estorba.
- Presupuesto de esta sección: **≤ 160 piezas**. El total debe seguir ≤ 1200 (lo comprueba el `assert`).

- [ ] **Step 1: Rocas colgantes** (≤ 50 piezas): 10 a 12 grupos bajo la isla, con centro a 15–70 del eje. Cada uno tiene 1 `ball` de roca (diámetro 6–14) pegada bajo el tramo de `IslaRoca` que le toque, más 2–3 discos `pole` cada vez más angostos hacia abajo (estalactita), entre Y local −8 y −55. Usar `PIEDRA` y la roca oscura de la Task 3; algún grupo puede llevar un `ball` de musgo verde.
- [ ] **Step 2: Cascadas** (≤ 30 piezas): tres en el lado norte (ángulos `a` = 245°, 270° y 295°; norte = Z negativa = 270°), lejos del letrero, de la tienda, del tablero, del obby y de los trampolines. Cada una tiene:
  - Estanque arriba: disco deco de agua `look(110, 190, 245, Glass, 0.3)`, diámetro 9, en radio 68, Y 1–1.12, con un arroyo plano (caja deco de 3 de ancho y 0.1 de alto) hasta el borde.
  - Cortina: caja de 7 × 40 × 1 en radio 80.8, Y local de 1 a −39, con el mismo color de agua y `rotation = v(0, -(math.deg(a) + 90), 0)`, para que el ancho quede tangente al borde.
  - Espuma: 2 o 3 `ball` blancas de 5–8 al pie, en Y local −39.
- [ ] **Step 3: Nubes** (≤ 55 piezas): 10 grupos de 4–5 `ball` blancas `look(245, 246, 252)` (diámetro 10–22) en Y local −44 a −32, con centro a 30–110 del eje y su Z local ≥ −105 (sin salirse de la losa de regreso). Tapan la losa y el suelo viejo.
- [ ] **Step 4: Islotes flotantes** (opcional, si queda presupuesto; ≤ 25 piezas): 3 islotes de adorno a 100–120 del centro, en Y local −6 a 12. Cada uno lleva un disco de pasto de 10–14, uno de roca más angosto debajo, una roca colgante y una flor o un globo encima. No se puede llegar a ellos, pero se ven desde la isla.
- [ ] **Step 5: Verificar.** Comandos del lobby sin errores. `grep -nE "\"(Solid|Return)\"" scripts/map/construir-lobby.luau` → ninguna línea nueva de esta sección. Contar a mano las piezas de la sección por bucles: ≤ 160. Anotar el estimado en el mensaje del commit.
- [ ] **Step 6: Commit.** `git add scripts/map/construir-lobby.luau && git commit -m "feat: rocas colgantes, cascadas y nubes bajo la isla del lobby"`

**Test commands:** `stylua --check scripts/map/construir-lobby.luau && selene scripts/map/construir-lobby.luau` + grep de Step 5.
**Skills:** `roblox-dev:roblox-performance`.

---

### Task 5: Prueba en Studio (la hace el orquestador)

**Files:** ninguno (si algo falla se corrige en la tarea dueña y se repite).

**Antes:** copia local de pruebas, **nunca** el lugar de Team Create. Pedir a la persona que **guarde una versión** del lugar. `rojo build`/`rojo serve` con la rama al día. Sin pruebas largas: unos 10 minutos.

- [ ] **P1 Construir:** en modo edición, ejecutar `scripts/map/construir-lobby.luau` (barra de comandos o `execute_luau`). Debe imprimir `Lobby construido (lobby-2): N piezas en Workspace.Lobby.` con N ≤ 1200 y sin `assert` fallidos. `Workspace.Lobby` tiene `Version = "lobby-2"`. Se ejecuta **otra vez**: el N es el mismo y no hay duplicados ni un segundo `SpawnLocation`. Anotar N.
- [ ] **P2 Aparecer (Local Server, 2 jugadores):** los dos aparecen sobre la isla, en Y ≈ 60, mirando al letrero "EL ZOMBIE". No hay errores en la consola del servidor ni de los clientes.
- [ ] **P3 Pruebas puras y skin vieja:** `selftest` → `N/N`. `buy Player1 Uniform` → `Unknown`. `data Player1` no falla. Si el perfil de prueba tenía `Uniform` equipada, `HumanSkin` queda en `""` y el avatar se ve normal.
- [ ] **P4 Tienda:** pestaña HABILIDADES con 4 tarjetas; pestaña SKINS con "PRÓXIMAMENTE" grande y ninguna tarjeta. Con el emulador de teléfono el letrero se lee y no tapa la X. El brillo del botón TIENDA solo se enciende si alcanza para una habilidad.
- [ ] **P5 Caer y volver:** Player1 salta el seto por el norte (cascadas), el sur, el este y el oeste, y desde el trampolín hacia afuera. Cada vez vuelve al punto de aparición **vivo**, sin seguir cayendo, y la consola no se llena de mensajes. Con `zombie Player1` y una ronda empezada, el Paciente Cero espera en la isla durante la ventaja y luego va al patio.
- [ ] **P6 Ronda completa:** al pasar a Results/Lobby todos reaparecen en la isla (no en el suelo viejo). El HUD de monedas no se rompe por el teletransporte (`AFK_MAX_STEP`).
- [ ] **P7 Vista:** desde la isla se ven las cascadas, las rocas colgantes y las nubes, y no queda nada escolar (losetas, bardas, mochilas, telescopio). Tomar una captura para el PR.

**Test commands:** los de cada punto. El resultado (N, pasa o no pasa, captura) se anota en el PR.
**Skills:** `roblox-dev:roblox-testing`.

---

### Task 6: CHANGELOG y documentos

**Files:**
- Modify: `CHANGELOG.md`, `docs/mapas/lobby.md`, `docs/ARQUITECTURA.md`, `docs/GDD.md` (riesgo compartido)

- [ ] **Step 1: `CHANGELOG.md`**, bajo `## [Sin publicar]`. En `### Cambiado`: "Lobby nuevo: isla flotante en el cielo con cascadas, rocas colgantes y nubes; conserva el letrero 'EL ZOMBIE', el arco de arcoíris, el tablero, la tienda, los trampolines y el mini obby, sin cosas de escuela. Si te caes, vuelves al punto de aparición." En `### Eliminado` (crear la sección si no existe): "Las 8 skins provisionales se quitaron (se rehacen más adelante); la pestaña Skins de la tienda dice 'Próximamente'." No se borran las entradas viejas.
- [ ] **Step 2: Reescribir `docs/mapas/lobby.md` para `lobby-2`.** Título "Isla flotante (`lobby-2`)". Explicar cómo construirlo (igual que antes y "lo ejecuta una persona o el orquestador en modo edición") y dónde está: centro (300, ·, 260), cara de arriba en Y = 60, isla de 160 de diámetro, más de 60 studs del patio. Incluir una tabla de zonas (centro, sur, oeste, este, norte, esquinas y debajo de la isla), el regreso (losa invisible en Y 14–22 con la etiqueta `LobbyReturn` y el atributo `ReturnCFrame`, que usa `LobbyReturnController`), las etiquetas que espera el código (`Trampoline` + `BouncePower`, `LobbyReturn` + `ReturnCFrame`) y el número N de piezas de la Task 5 (máximo 1200).
- [ ] **Step 3: `docs/ARQUITECTURA.md`.**
  - Tabla de la sección 4: fila nueva `LobbyReturnController` (cliente, existe, Más emoción T3): "lleva tu personaje al punto de aparición del lobby al tocar una pieza `LobbyReturn`; no manda nada al servidor". En la fila de `SkinLooks`: "catálogo vacío hasta las skins de Blender".
  - Sección 9: agregar al contrato que el lobby (`Workspace.Lobby`, fuera de `Mapa`) tiene piezas `LobbyReturn` con `ReturnCFrame`.
- [ ] **Step 4: `docs/GDD.md` sección 10:** bajo "8 skins", nota *(2026-12-19)*: "Las 8 skins se quitaron del juego; se rehacen con Blender. `SKIN_PRICES` se conserva como escalera de precios."
- [ ] **Step 5: Verificar.** `grep -n "lobby-2" docs/mapas/lobby.md` → aparece. `grep -n "LobbyReturnController" docs/ARQUITECTURA.md` → aparece. `grep -n "Próximamente" CHANGELOG.md` → aparece.
- [ ] **Step 6: Commit.** `git add CHANGELOG.md docs/mapas/lobby.md docs/ARQUITECTURA.md docs/GDD.md && git commit -m "docs: lobby isla y skins quitadas en CHANGELOG, mapa, arquitectura y GDD"`

**Test commands:** greps de Step 5.
**Skills:** ninguna especial (documentación para principiantes).
