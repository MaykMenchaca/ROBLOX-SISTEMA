# Arquitectura de "Atrapa al Humano"

**Versión 1 · 2026-12-05 · borrador hasta aprobación** (subfase 2.1, issue #17)

Este documento dice **dónde vive cada pieza de código y quién es dueño de cada cosa**. Si dudas dónde poner algo nuevo, empieza aquí. Lo marcado *(previsto)* todavía no existe: es el plan para las Fases 3 y 4 y se confirma en el plan técnico de cada subfase.

## 1. La idea en 30 segundos

- **El servidor manda.** Decide fases, bandos, agarres, monedas y compras. El cliente solo **pide** (remotes de intención) y **muestra** (lee atributos).
- **Un arranque por lado.** Un solo `Script` en el servidor y un solo `LocalScript` en el cliente. Todo lo demás son ModuleScripts. Sin Knit.
- **Un solo dueño por cosa.** Cada dato (fase, rol, estado, velocidad, monedas) lo escribe **un único** servicio. Los demás le piden que lo cambie.
- **Rojo sincroniza solo el código.** Los mapas viven en Roblox (Studio), fuera de las carpetas de Rojo.

## 2. Carpetas y qué hace Rojo con ellas

```
repo/                                   Studio (lo que ves en el Explorer)
├── src/shared/        ───────────────► ReplicatedStorage.Shared      (lo ven servidor y cliente)
│   ├── Config.luau        números ajustables (el cliente también los lee: nada secreto)
│   ├── Types.luau         tipos compartidos (Phase, Rol, Winner…)
│   ├── Attributes.luau    nombres de los atributos replicados
│   ├── RoundRules.luau    lógica pura de la ronda (se puede probar sin Studio)
│   ├── PlayerStateRules.luau  transiciones permitidas del `State` (lógica pura)
│   ├── MovementRules.luau     cálculo puro de velocidad y salto con modificadores
│   ├── GrabRules.luau         lógica pura del agarre (se prueba con `selftest` en Studio)
│   ├── GrabFxRules.luau       reglas puras: qué efecto toca
│   ├── AwardRules.luau        reglas puras de los premios de la ronda
│   ├── Sounds.luau            IDs y volúmenes de los sonidos
│   ├── RemoteNames.luau       nombres de todos los remotes (una sola lista)
│   ├── SkillRules.luau        lógica pura de las habilidades (4.8)
│   ├── SprintRules.luau       lógica pura del sprint con energía (D-20)
│   ├── StickRules.luau        lógica pura de correr con la palanca (caminar, correr, candado)
│   ├── BuffRules.luau         lógica pura de los power-ups
│   ├── MomentRules.luau       lógica pura de rachas y avisos
│   ├── Animations.luau        ids, prioridad y entrada de las animaciones del cuerpo (vacío = no se reproduce)
│   ├── DataRules.luau         lógica pura de los datos del jugador (4.4)
│   ├── RewardRules.luau       lógica pura de las monedas por hito (4.5)
│   └── HudText.luau       lógica pura del texto del HUD
├── src/server/        ───────────────► ServerScriptService.Server    (el cliente NO lo ve)
│   ├── init.server.luau   ARRANQUE ÚNICO del servidor
│   ├── Services/          un ModuleScript por servicio
│   ├── Net.luau           remotes del servidor: los crea desde RemoteNames y limita la frecuencia
│   ├── GrabPhysics.luau   dueño de `Anchored` y de la soldadura del agarre
│   ├── SkillPhysics.luau  dueño de la LinearVelocity "SkillPush" (4.8)
│   ├── CharacterQuery.luau  módulo de apoyo: `getAlive` y prueba de pared (lo usan GrabService y RescueService)
│   └── Dev/               herramientas solo de desarrollo (SelfTests); nadie las carga al arrancar
├── src/client/        ───────────────► StarterPlayer.StarterPlayerScripts.Client
│   ├── init.client.luau   ARRANQUE ÚNICO del cliente
│   ├── UiTheme.luau       tema visual común: colores, fuentes, bordes, sombras, botones y animaciones (pantalla v2)
│   ├── UiIcons.luau       íconos dibujados con Frames (moneda, bolsa, personas, habilidades)
│   ├── ActionButton.luau  botón de acción común (FORCEJEAR y RESCATAR)
│   ├── ConversionBar.luau barra con tween
│   ├── GrabEffects.luau   dibujos y sonidos de los efectos
│   ├── HitFx.luau         efectos de un golpe: estela, destello, onda, chispas, humo, luz, texto y sonido
│   ├── SkillFx.luau       efectos del chorro de agua, el salto y el rugido
│   ├── FxKit.luau         piezas que comparten HitFx y SkillFx (emisores, líneas de luz, sonidos, piso)
│   ├── CameraRig.luau     dueño de `Humanoid.CameraOffset` (temblor y hombro) y de `Camera.FieldOfView`
│   ├── AwardsPanel.luau   dibujo del panel de premios
│   │                      (módulos de apoyo del cliente: el arranque no los carga)
│   └── Controllers/       un ModuleScript por controlador
├── Packages/ (Wally)  ───────────────► ReplicatedStorage.Packages    (Trove; no se sube a Git)
└── ServerPackages/ (Wally) ► ServerScriptService.ServerPackages (ProfileStore; no se sube a Git)

Fuera de Rojo (viven solo en Studio):  Workspace (Mapa, lobby, SpawnLocation), Lighting, ServerStorage
```

- **Regla de oro de Rojo:** Rojo borra lo que esté dentro de una carpeta sincronizada y no exista en tu disco. Por eso **nunca** se conecta Rojo al lugar de Team Create, y **nunca** se agrega un `$path` a `Workspace` o `ServerStorage` sin `"$ignoreUnknownInstances": true` (lo revisa el arquitecto).
- `default.project.json` es **archivo de riesgo compartido**: cambiarlo afecta a todo el equipo. Igual `Config.luau`, `Types.luau`, `Attributes.luau`, `wally.toml` y el futuro módulo de remotes.
- Lógica pura (sin `game`, sin `Instance`) va en `src/shared/` para poder probarla sin abrir Studio.

## 3. Cómo arranca el juego (Init → Start)

`src/server/init.server.luau` (el cliente hace lo mismo con `Controllers/`):

1. Hace `require` de cada módulo de `Services/`, **ordenados por nombre** (siempre igual).
2. Llama `Init()` de todos: cada servicio se prepara solo (pone atributos iniciales, lee Config). **En `Init` no se llama a otros servicios.**
3. Llama `Start()` de todos: ya pueden usarse entre sí. **`Start` no espera**: lo largo (bucles) va dentro de `task.spawn`.
4. Reparte `OnPlayerAdded(player)` y `OnPlayerRemoving(player)` a quien los tenga. **Ningún servicio conecta `Players.PlayerAdded` por su cuenta.**

Servicios **pasivos** (sin `Init`/`Start`, p. ej. `MapService`) solo responden cuando otro los llama.
Para hablar entre servicios: `require(script.Parent.OtroService)` directo, nunca `_G`. Las flechas van **en un solo sentido** (de arriba abajo, sin ciclos):

```
RoundService ──► GrabService ──► InfectionService ──► MovementService
      │               │
      │               └──► PlayerStateService ──► MovementService
      ├──► InfectionService
      └──► MapService

RescueService ──► GrabService
      ├──► InfectionService
      ├──► PlayerStateService
      └──► MovementService

DevCommandsService ──► RescueService
DevCommandsService ──► SkillService
DevCommandsService ──► ShopService

SkillService ──► GrabService, InfectionService, PlayerStateService, MovementService
SkillService ──► HeldItemService
TrainingService ──► SkillService, InfectionService

SprintService ──► MovementService, PlayerStateService
MapEventService ──► SprintService (susto del apagón)
BuffService ──► SprintService, SkillService, InfectionService, PlayerStateService

ShopService ──► DataService, SkillService, SkinService
SkinService ──► DataService, InfectionService

RoundService ──► RoundStatsService
GrabService ──► RoundStatsService
RescueService ──► RoundStatsService
RoundStatsService ──► RewardService ──► DataService, InfectionService
RoundStatsService ──► LeaderboardService ──► DataService (solo el nombre del almacén)
DevCommandsService ──► DataService, RewardService
```

`RoundStatsService.recordCross` (4.4/4.5) lo llama `StampedeService` al lograr un cruce.

Si un servicio "de abajo" necesita avisar a uno "de arriba", expone una señal o recibe un callback; no hace `require` hacia arriba.

## 4. Servicios y controladores

| Módulo | Estado | Subfase | Es dueño de |
|---|---|---|---|
| `RoundService` | existe | 2.2 | Ciclo de fases (Lobby → Intermission → HeadStart → Round → Results), lista de participantes, atributos de ronda en `ReplicatedStorage` |
| `MapService` | existe (pasivo) | 2.2 / 2.4 | Puntos de aparición y teletransporte (`PivotTo`), volver al lobby (`LoadCharacter`) |
| `InfectionService` | existe (pasivo) | 2.3 | Atributo `Rol` (Humano/Zombie), brillo del zombie, conversión (`convert` devuelve si convirtió). Ya no convierte por cercanía: la conversión la pide `GrabService` |
| `HudController` (cliente) | existe | 2.2 / v2 | Tarjeta arriba al centro (fase, tiempo, humanos y zombies, con `HudText.card`) y avisos grandes centrados (`HudController.announce`, también para el silbato de la Estampida) |
| `Net` (servidor) + `RemoteNames` (shared) | existe | 3.3 | Crear **todos** los remotes desde una sola lista y pasar cada mensaje por la validación común (frecuencia, tipo) |
| `PlayerStateService` | existe | 3.2 | Atributo `State` (Libre, Agarrando, Atrapado, Aturdido, Inmune) y sus transiciones permitidas |
| `MovementService` | existe | 3.2 | **Única** que escribe `WalkSpeed` y `JumpHeight`; los demás piden `add`/`remove` modificadores con id (y `setBase` para la base) |
| `DevCommandsService` | existe (solo Studio) | 3.2 | Comandos de prueba (`state`, `mod`, `freeze`, `speed`, `selftest`, `grab`, `grabnow`, `struggle`, `grabs`, `rescue`, `zombie`, `stats`, `skill`, `skillready`, `mode` (5.2), `coins`, `data`, `datareload` (4.4), `buy` y `equip` (4.6)) vía `ServerStorage.DevCommands`; no hace nada fuera de Studio |
| `GrabService` | existe | 3.3 / 3.4 | Ya no detecta agarres solo (D-19): `tryGrab` responde a `RequestGrab` (zombie Libre y humano Libre más cercano a `GRAB_DISTANCE`, sin pared sólida en medio; si falla, espera `GRAB_MISS_COOLDOWN`), una sesión por víctima con Trove, forcejeo y un único fin (`finish`). Motivos: conversión, `ZombieGone`, `VictimGone`, `RoundEnd`, `Aborted` (si falla la apertura, ambos quedan Libres). Rescate: `tryRescue` → `finish("Rescued")` (3.4) |
| `SprintService` | existe | D-20 | Dueño de la energía del sprint y de los atributos `Stamina` y `Sprinting`; atiende `RequestSprint`; usa `MovementService` (modificador de velocidad) y `PlayerStateService` (solo corre quien está `Libre`) |
| `TrainingService` + `TrainingDummies` | existe | Más emoción | Zona del lobby para probar habilidades: mira en el servidor quién pisa un pedestal (`TrainingPad`) y pide a `SkillService` que se la preste (`setTrial`); la quita al alejarse. `TrainingDummies` arma los muñecos en las marcas `TrainingDummy`. No toca lo comprado ni lo equipado |
| `BuffService` | existe | Más emoción T4 | Dueño de los power-ups (`Workspace.Buffs`) y de `ShieldUntil` y `ScentTarget`. En la ronda de Infección crea uno cada `BUFF_SPAWN_INTERVAL` en las piezas `BuffSpawn`; en el lobby mantiene uno en cada pedestal `BuffPractice`, solo para quien no tiene bando. Revisa la distancia en el servidor (sin `Touched` ni pedidos del cliente) |
| `RescueService` | existe | 3.4 | Quién puede rescatar (Humano `Libre`, vivo), a quién (el atrapado más cercano, con la barra sin llenar y sin pared en medio) y el impulso de velocidad `"RescueBoost"` para rescatador y rescatado. El fin del agarre lo hace GrabService |
| `RoundStatsService` | existe | 3.6 | Contadores de la ronda (rescates, conversiones, orden de conversión) y premios; envía `RoundAwards` |
| `LeaderboardService` | existe | 4.28 | **Único** que usa `OrderedDataStore`: mejores de la semana. Junta los puntos en memoria y los guarda por semana; escribe `WeeklyTop`, `WeekRescues` y `WeekCatches`. Reglas puras en `WeeklyRules`. Comando `week` |
| `SpectateService` | existe | 4.28 | Atiende `RequestSpectate`: revisa quién puede ver la ronda y le manda la zona del mapa (`AddReplicationFocus`). La cámara la mueve `SpectateController`. Reglas puras en `SpectateRules` |
| `DataService` | existe | 4.4 | Perfiles con ProfileStore: **el único que carga y guarda datos** (`_DEV` en pruebas); monedas (`addCoins`) y la bienvenida (`WelcomeClaimed`); comandos `coins`, `data`, `datareload` |
| `RewardService` | existe | 4.5 | Cuántas monedas da cada hito y el bono de grupo (`GROUP_ID = 0` lo apaga); las entrega pidiéndoselo a `DataService`; comando `group` |
| `ShopService` | existe | 4.6 | Compra y equipa skins y habilidades con monedas (`tryBuy`, `tryEquip`); valida fase, catálogo de Config, datos, propiedad y saldo; la habilidad equipada la decide ShopService y la aplica SkillService |
| `SkinService` | existe | 4.7 | Aspecto del personaje: pone y quita las piezas de la skin (`SkinPart` con `WeldConstraint`). Si la skin tiene modelo, pone antes el cuerpo clásico de bloques y al quitarla devuelve el avatar: Roblox reemplaza las partes del cuerpo menos `HumanoidRootPart`. Se reaplica al reaparecer y al cambiar de bando; usa `DataService` e `InfectionService` |
| `SkinLooks` (servidor, apoyo) | existe | 4.7 | Qué lleva cada skin: colores, piezas simples o un modelo de `ServerStorage.SkinModels` (cómo hacerlo: [SKINS.md](SKINS.md)); no decide nada de juego |
| `ShopRules` (shared) | existe | 4.6 | Lógica pura de la tienda: buscar un objeto, si ya es propio, resultado de compra y equipar, y codificar lo comprado |
| `SkillService` | existe | 4.8 | Habilidades equipadas por bando, uso y recargas (atributo `SkillReadyAt`), empuje y salto con Trove por empuje; usa `GrabService`, `InfectionService`, `PlayerStateService` y `MovementService` |
| `SkillPhysics` (módulo de apoyo) | existe | 4.8 | LinearVelocity "SkillPush" (empujones y salto); no decide nada de juego ni dibuja: los efectos son del cliente |
| `SkillRules` (shared) | existe | 4.8 | Lógica pura: qué habilidad es válida, si se puede usar, recarga, cono y velocidad del empuje |
| `StampedeRules` (shared) | existe | 5.2 | Lógica pura del modo Estampida: elegir modo, duración de cada cruce, zona a la que se llega, prórroga, ganador, si una posición está dentro de una zona y puntos de expulsión o aparición |
| `StampedeService` | existe | 5.2 | Zonas, cruces, llegada, conversión al fallar y zombies fuera de las zonas. Es el ÚNICO que escribe los atributos `CrossNumber`, `CrossTarget` y `CrossTargetPosition`; usa `GrabService`, `InfectionService`, `PlayerStateService`, `RoundStatsService` y `MapService` |
| `HumanNpcService` | existe | 4.14 | Humanos extra del mapa: los crea, los mueve (un solo bucle cada `NPC_TICK`) y los quita al acabar la ronda. **Único** que da zombies coleccionables (`award`), con tope por ronda, y que escribe `NpcPrizes` y `Carrying`. Se conecta a `GrabService` (`setNpcGrabber`), `RescueService` (`setNpcRescuer`) y `RoundStatsService` (`setPrizeGiver`), que no dependen de él. Comandos `npcs` y `solo` |
| `HumanDolls`, `NpcWalker` (servidor, apoyo) | existe | 4.14 | `HumanDolls` arma lo que se ve: muñecos, refugio y el zombie que sale. `NpcWalker` hace caminar a un muñeco con `PathfindingService`; no sabe del juego y lo reutilizarán los bots (4.18) |
| `Collectibles`, `HumanNpcRules` (shared) | existe | 4.12 / 4.14 | Catálogo de zombies, rarezas, sorteo y versiones (dorado, neón); cuántos humanos salen, hacia dónde huyen y el tope por ronda |
| `HumanNpcController` | existe | 4.14 | Línea al refugio, tarjeta del zombie que ganaste (`ZombieWonCard`) y giro del que sale. `HumanNpcTargets` dice a qué humano marcar en los botones AGARRAR y RESCATAR |
| `GrabController` | existe | 3.3 / 3.5 | Barra y forcejeo: Espacio/mando por `ContextActionService`; barra con `ConversionBar` (sin trabajo por cuadro) y botón con `ActionButton` ("¡FORCEJEAR!" en pantallas táctiles) |
| `RescueController` | existe | 3.4 / 3.5 | Botón ¡RESCATAR! cuando eres Humano `Libre` y hay un atrapado cerca; también E en PC y `ButtonX` en mando. Solo pide (`RequestRescue`) y muestra; botón con `ActionButton` + aro amarillo (único `Highlight` local) |
| `GrabButtonController` | existe | D-19 | Botón AGARRAR (E en PC) para el zombie Libre; brilla y marca al humano que está al alcance (dibujo y efectos en `ActionButtonFx`, que comparte con ¡RESCATAR!). Solo pide (`RequestGrab`) y muestra |
| `SprintStick` (módulo de apoyo del cliente) | existe | D-20 | Celular: sigue el dedo de la palanca de Roblox, avisa a `SprintController` cuando sube y dibuja el candado para seguir corriendo; no decide nada de juego |
| `SprintController` | existe | D-20 | Shift (PC) o subir la palanca (celular, `SprintStick`) y barra de energía bajo el personaje; solo pide (`RequestSprint`) y lee `Stamina` y `Sprinting` |
| `BuffController` | existe | Más emoción T4 | Dibuja la esfera de cada power-up y avisa cuál tomaste (`BuffTaken`) |
| `BuffFxController` | existe | Más emoción T4 | Dibuja la burbuja (la ven todos) y el contorno del Olfato (solo quien lo tomó) |
| `MomentController` | existe | Más emoción T2 | Muestra rachas, ¡CONVERTIDO! y ¡POR POCO! al recibir `RoundMoment` |
| `LobbyReturnController` | existe | Más emoción T3 | Regresa tu personaje al punto de aparición al tocar una pieza `LobbyReturn`; no manda nada al servidor |
| `TouchLayout` (módulo de apoyo del cliente) | existe | D-19 / D-20 | Coloca los botones táctiles para que no se encimen; no decide nada de juego |
| `GrabFxController` | existe | 3.5 | Barras sobre la cabeza de cada atrapado, efectos y sonidos; solo lee `State`, `Rol` y `GrabEndsAt` |
| `AwardsController` | existe | 3.6 | Dibuja los premios con `AwardsPanel`; oculta el texto del HUD mientras se ve el panel |
| `AimController` | existe | 1b | A quién le va lo que usas: busca al zombie más cercano (con `SkillTargets`), voltea al personaje hacia allá al usarlo (dueño de `Humanoid.AutoRotate`) y mantiene la pose de la pistola de agua. Ya no hay cruz ni cámara al hombro |
| `WaterTargetController` | existe | 4.8 | Aro sobre el zombie al que se iría el agua; con la niebla no se dibuja |
| `BatRangeController` + `BatRange` | existe | 4.8 | Abanico en el piso con el alcance del bate y hacia dónde pegaría |
| `DragAim` (módulo de apoyo del cliente) | existe | 4.8 | Convierte un botón en palanca: arrastrar apunta, soltar usa, regresar al centro cancela. Dedo y ratón |
| `SkillTargets` (módulo de apoyo del cliente) | existe | 4.8 | Lista de objetivos del bate y del agua con las reglas del servidor (solo para apuntar y dibujar) |
| `SkillFeedbackController` | existe | 1b | Recibe `SkillFeedback` del servidor (`Hit`, `Swing`, `Bonk`, `Water`, `Leap`, `RoarWarn`, `Roar`) y llama al efecto: el sonido de acierto, `HitFx` (bate) o `SkillFx` (agua, salto y rugido) |
| `HitFx` (módulo de apoyo del cliente) | existe | 4.8 | Efectos de golpe reutilizables (3 a la vez; sin partículas nuevas por golpe). Texturas animadas 4x4 hechas en Blender (`scripts/arte/`), en gris para teñirlas por habilidad; no dibuja más lejos de `HIT_FX_MAX_DISTANCE` |
| `SkillFx` (módulo de apoyo del cliente) | existe | 4.8 | Efectos del agua, el salto y el rugido, con piezas que se reutilizan. El aviso del rugido dibuja en el piso el radio real (`ROAR_RADIUS`) y dura lo mismo que `ROAR_WINDUP` |
| `FxKit` (módulo de apoyo del cliente) | existe | 4.8 | Emisores, líneas de luz, sonidos en un punto del mapa, búsqueda del piso y animaciones cortas que usan `HitFx` y `SkillFx` |
| `HeldItemService` + `ToolModels` | existe | 1b | Servidor: pone la pistola o el bate en la mano del personaje (modelos de `ToolModels`); lo llama `SkillService`; se limpia con Trove al morir o salir |
| `AimRules` (en `src/shared`) | existe | 1b | Lógica pura de la mira: valida dirección (largo unitario, `WATER_AIM_MIN_Y`, `WATER_AIM_MIN_FACING`) y el acierto por cono (`WATER_AIM_CONE`, `WATER_AIM_RADIUS`, `WATER_AIM_VERTICAL_SLACK`) |
| `CameraRig` | existe | 1b | Cliente: único dueño de `Humanoid.CameraOffset` (temblor y hombro) y de `Camera.FieldOfView` |
| `SkillController` | existe | 4.8 | Botón de habilidad con recarga visible; solo pide (`RequestSkill`) y muestra. Ya no tiene "cambiar": la habilidad se elige en la tienda (4.6) |
| `HotbarController` | existe | A oscuras | Barra de abajo del humano: elige herramienta (`RequestSelectSkill`) y prende o apaga la linterna (`RequestLamp`); solo pide y muestra |
| `LampService` | existe | A oscuras | Dueño del atributo `LampOff`; lo borra al cambiar de bando |
| `FlashlightController` + `LampModel` | existe | A oscuras | Dibuja la linterna en la mano, su luz y los ojos de los zombies, en mapas de noche y durante el apagón |
| `SilhouetteController` | existe | A oscuras | Solo para el zombie: siluetas de los humanos al empezar (`Revealing`) y destellos a oscuras |
| `NameTagController` | existe | A oscuras | Dueño de `Humanoid.DisplayDistanceType`: sin nombres en los mapas |
| `SightRules` (en `src/shared`) | existe | A oscuras | Reglas puras: cuándo está oscuro, cuándo hay linternas y cuándo se ven las siluetas |
| `StampedeController` (cliente) | existe | 5.2 | Silbato, aviso del cruce (con `HudController.announce`) y flecha "¡AQUÍ!" (solo humanos); solo lee `CrossNumber`, `CrossTarget` y `CrossTargetPosition` y muestra |
| `CoinsController` (cliente) | existe | 4.5 / v2 | Píldora de monedas arriba al centro (fila compartida `UiTheme.topRow`), con "+N" que vuela hacia ella; solo lee el atributo `Coins` |
| `ShopController` | existe | 4.6 | Muestra la tienda y pide comprar o equipar (`RequestBuyItem`, `RequestEquipItem`); solo pide y muestra |
| `ShopPanel` (módulo de apoyo del cliente) | existe | 4.6 / v2 | Dibuja el botón TIENDA (con brillo si alcanza para algo nuevo), pestañas Habilidades/Skins, tarjetas en cuadrícula adaptable (2 a 4 columnas) y la confirmación; no decide nada de juego |
| `UiTheme` / `UiIcons` (módulos de apoyo del cliente) | existe | v2 | Tema visual común y íconos hechos con Frames. **Toda UI nueva los usa**; todas las ScreenGui se crean con `UiTheme.screenGui` (`ScreenInsets = CoreUISafeInsets`, respeta la barra de Roblox), salvo el destello de `GrabEffects`, que cubre a propósito toda la pantalla |

**Flujo de la Estampida (5.2):** `RoundService ──► StampedeService ──► GrabService, InfectionService, PlayerStateService, RoundStatsService, MapService`. `RoundService` guarda el atributo `Mode` y decide el modo; `StampedeService` lleva los cruces. `GrabService.setSafeArea` recibe la regla de zona segura (ningún agarre empieza dentro de una zona). `MapService.getZones` lee `Mapa.Zonas` y `MapService.teleportTo` manda a un jugador a su zona. **Sin remotes nuevos:** la Estampida usa solo atributos replicados.

Compras con Robux (Fase 5) irán en un único `MonetizationService` con `ProcessReceipt`; fuera del alcance de esta versión.

## 5. Dueños del estado

**Atributos en `ReplicatedStorage`** (estado de la ronda, todos los clientes lo ven):

| Atributo | Tipo | Lo escribe | Lo lee |
|---|---|---|---|
| `Phase` | string (`Types.Phase`) | RoundService | HudController |
| `TimeLeft` | number (s) | RoundService | HudController |
| `PlayerCount` | number | RoundService | HudController |
| `HumansLeft` | number | RoundService | HudController |
| `Revealing` | boolean o nil (los zombies, quietos, ven las siluetas) | RoundService | SilhouetteController, HudController |
| `Winner` | string (`""`, Humanos, Zombies) | RoundService | HudController |
| `LastSurvivor` | string (DisplayName) | RoundService | HudController |
| `Mode` | string (`Types.Mode`: Infection, Stampede) | RoundService | HudController, StampedeController (5.2) |
| `CrossNumber` | number (número del cruce) | StampedeService | StampedeController (5.2) |
| `CrossTarget` | string (`ZonaA`, `ZonaB`) | StampedeService | StampedeController (5.2) |
| `CrossTargetPosition` | Vector3 o nil (posición de llegada; puede ser nil) | StampedeService | StampedeController (5.2) |

**Atributos en cada `Player`:**

| Atributo | Tipo | Lo escribe | Lo lee | Estado |
|---|---|---|---|---|
| `Rol` | string o nil (`Types.Rol`) | InfectionService | RoundService (vía `getRol`), controladores, GrabFxController | existe |
| `State` | string (`Types.PlayerState`) | PlayerStateService | GrabService, SkillService, controladores, GrabFxController | existe |
| `GrabEndsAt` | number (hora del servidor) | GrabService | GrabController (dibuja la barra con `workspace:GetServerTimeNow()`, sin mandar datos cada frame), GrabFxController, RescueController | existe |
| `Stamina` | number (energía del sprint, 0 a 1) | SprintService | SprintController | existe (D-20) |
| `Sprinting` | boolean | SprintService | SprintController | existe (D-20) |
| `LampOff` | boolean o nil (`true` = apagó su linterna) | LampService | FlashlightController, HotbarController | existe |
| `ShieldUntil` | number (hora de `GetServerTimeNow` hasta la que hay burbuja) | BuffService | GrabService, GrabButtonController, BuffFxController | existe |
| `ScentTarget` | number (UserId marcado por el Olfato) | BuffService | BuffFxController | existe |
| `HumanSkill` | string (id de habilidad) | SkillService | SkillController, HotbarController | existe (4.8) |
| `ZombieSkill` | string (id de habilidad) | SkillService | SkillController | existe (4.8) |
| `TrialSkill` | string o nil (habilidad prestada en el lobby; siempre nil con bando) | SkillService | SkillController, AimController, HeldItemService | existe |
| `SkillReadyAt` | number (hora del servidor) | SkillService | SkillController (dibuja la recarga con `workspace:GetServerTimeNow()`) | existe (4.8) |
| `PushSafeUntil` | number (hora del servidor) o nil: hasta cuándo no se puede volver a empujar a ese zombie | SkillService | SkillTargets (para no apuntarle) | existe (4.8) |
| `Coins` | number | DataService | CoinsController (HUD de monedas), ShopController | existe (4.4) |
| `Owned` | string (lo comprado, codificado con `ShopRules`) | DataService | ShopController (dibuja "QUITAR"/"EQUIPAR" y el borde) | existe (4.6) |
| `HumanSkin` | string (id de skin; `""` = sin skin) | DataService (a pedido de ShopService) | SkinService, controladores | existe (4.6) |
| `ZombieSkin` | string (id de skin; `""` = sin skin) | DataService (a pedido de ShopService) | SkinService, controladores | existe (4.6) |

Los atributos `HumanSkin` y `ZombieSkin` reemplazan la fila que estaba prevista como `EquippedSkin`.

**Estado solo del servidor (nunca se replica):** `participants` (RoundService), tabla de roles (InfectionService), sesiones de agarre (GrabService), contadores de la ronda (RoundStatsService), modificadores de velocidad (MovementService), perfiles (DataService), recargas (SkillService).

Reglas: los nombres de atributos van en `Attributes.luau`; cada atributo tiene **una** función privada que lo escribe (como `setPhase` y `setRol` hoy); el cliente nunca escribe atributos que importen (y aunque lo hiciera, no llegan al servidor).

## 6. Matriz de remotes

**Hoy: `RequestGrab`, `RequestSprint`, `RequestStruggle`, `RequestRescue`, `RoundAwards`, `RequestSkill`, `RequestBuyItem` y `RequestEquipItem`.** El resto del estado llega al cliente con atributos replicados.

**Monedas (4.4/4.5): sin remotes nuevos.** El cliente solo lee el atributo `Coins`.

Todos los remotes del cliente al servidor son **de intención** ("quiero agarrar"), nunca de resultado ("agarré a X"). El servidor elige el objetivo: así el cliente no puede mentir sobre a quién toca. Los números van en `Config.luau` (los fija el GDD 3.1).

| Remote | Dirección | Argumentos | Validación en el servidor |
|---|---|---|---|
| `RequestStruggle` (existe) | cliente → servidor | ninguno | `Net.on`: máx. `NET_MAX_PER_SECOND` por jugador; quien pide debe ser la víctima de una sesión abierta con la barra sin llenar; cuenta como máximo 1 toque cada `STRUGGLE_MIN_INTERVAL` (0.2 s); los extra se ignoran (no castigan). |
| `RequestGrab` (existe; D-19) | cliente → servidor | ninguno (se ignora cualquier argumento) | `Net.on`: máx. `NET_MAX_PER_SECOND` (15/s) por jugador; `checkGrabRequest`: quien pide está en el juego y vivo, es Zombie y `Libre`, y no está en espera (`GRAB_COOLDOWN` o `GRAB_MISS_COOLDOWN`); el servidor elige al humano `Libre` más cercano a ≤ `GRAB_DISTANCE`, sin pared sólida en medio; `GrabService.tryGrab` revisa todo otra vez |
| `RequestSprint` (existe; D-20) | cliente → servidor | `on: boolean` | `Net.on`: máx. `SPRINT_MAX_PER_SECOND` (10) por jugador; el tipo debe ser booleano; solo corre quien está vivo y `Libre` y con energía; el servidor lleva la energía y quita el sprint al vaciarse |
| `RequestRescue` (existe) | cliente → servidor | ninguno (se ignora cualquier argumento) | `Net.on`: máx. `NET_MAX_PER_SECOND` por jugador; quien pide está en el juego y vivo; es Humano y `Libre` (Inmune, Atrapado o Agarrando no rescatan; D-16); el servidor elige al atrapado más cercano a ≤ `RESCUE_DISTANCE + RESCUE_DISTANCE_MARGIN` con la barra sin llenar; sin pared sólida en medio; `GrabService.tryRescue` revisa otra vez la sesión antes de terminarla |
| `RoundAwards` (existe) | servidor → cliente | tabla de premios | Solo el servidor la envía, con `Net.fireAll` al pasar a Results; en el servidor hay un sumidero (`Net.on` vacío) que descarta lo que mande un cliente |
| `RequestBuyItem` (existe 4.6; reemplaza `RequestBuySkin`) | cliente → servidor | `itemId: string` | `Net.on`: máx. `SHOP_BUY_MAX_PER_SECOND` (1) por segundo; `ShopRules.findItem` revisa tipo y largo (`SHOP_ID_MAX_LENGTH`) y que exista en `Config.SHOP_ITEMS`; la tienda está abierta (fase Lobby, Intermission o Results); no lo tiene ya; saldo suficiente (todo en DataService) |
| `RequestEquipItem` (existe 4.6; reemplaza `RequestEquipSkin`) | cliente → servidor | `itemId: string` | `Net.on`: máx. `SHOP_EQUIP_MAX_PER_SECOND` (2) por segundo; mismas revisiones de id; lo tiene en el inventario; si es una skin, la pone o la quita si ya estaba puesta |
| `SkillFeedback` (existe 1b) | servidor → cliente (`Net.fireClient` para "Hit"; `Net.fireAll` para "Swing" y "Bonk"; sumidero) | acierto, estela o golpe de la habilidad: posición, dirección y quién golpeó | el cliente solo lo muestra; no responde nada |
| `RoundMoment` (existe) | servidor → cliente (`Net.fireClient`, sumidero) | `(kind, count)`: racha, conversión o rescate en el último momento | lo envían `RoundStatsService` y `RescueService`; el cliente solo lo muestra |
| `ZombieWon` (existe) | servidor → cliente (`Net.fireClient`, sumidero) | `(id, copies)`: el zombie que ganaste y cuántos llevas | lo envía `HumanNpcService`; el cliente solo lo muestra |
| `BuffTaken` (existe) | servidor → cliente (`Net.fireClient`, sumidero) | `(buffId)`: power-up que acabas de tomar | el cliente solo lo muestra |
| `RequestSkill(aim: Vector3?)` (existe 4.8; `aim` desde 1b) | cliente → servidor | `aim` opcional: hacia dónde pega el bate | `aim` debe ser Vector3 finito, de largo ≈1 (`AIM_UNIT_TOLERANCE`) y con Y ≥ `AIM_MIN_Y`; si no vale, se usa hacia donde mira el personaje. Vale en los 360°. El agua no la usa: el servidor elige al zombie visible más cercano. Además `Net.on`: máx. por segundo por jugador; el servidor usa la habilidad equipada de su bando; `SkillRules.canUse` revisa fase `Round`, bando con habilidad y `State` (los humanos, si están Libres o Inmunes; los zombies, solo Libres); `SkillRules.isReady` revisa la recarga del servidor (`SkillReadyAt`) |
| `RequestSelectSkill` (existe) | cliente → servidor | `itemId: string` | `Net.on`: máx. `SKILL_SELECT_MAX_PER_SECOND` (6); mismas revisiones de id; solo habilidades de humano que ya son suyas; vale en plena ronda y no toca la recarga |
| `RequestLamp` (existe) | cliente → servidor | `on: boolean` | `Net.on`: máx. `LAMP_MAX_PER_SECOND` (5); tipo booleano y bando Humano |

Se borró `RequestEquipSkill` (4.8) en la 4.6. En la tienda se equipa con `RequestEquipItem`; durante la ronda, el humano cambia de herramienta con `RequestSelectSkill`.

Validación común (en `Net`): si el tipo no es el esperado o pasa el límite de frecuencia, se ignora el mensaje y se anota un `warn` limitado. Nunca se usa `RemoteFunction` del servidor al cliente (el cliente podría no responder nunca). Los remotes se conectan en `Start()`, no en `Init()`.

## 7. Limpieza con Trove

Todo lo temporal se guarda en un Trove para poder borrarlo de un golpe:

- **Trove por jugador** (existe en RoundService e InfectionService): conexiones de `CharacterAdded`. Se destruye en `OnPlayerRemoving`.
- **Trove por ronda** (existe en InfectionService): brillos y el hilo que revisa contactos. Se limpia en `endRound()`, que se puede llamar dos veces sin fallar.
- **Trove por sesión de agarre** (existe en GrabService): `WeldConstraint`, `Anchored`, temporizador y conexiones. Se limpia si el agarre termina, hay rescate, alguien muere (`Humanoid.Died`), alguien sale del juego o termina la ronda. **Nadie debe quedar congelado.**
- **Trove por jugador, por personaje, por estado y por barra en `GrabFxController` (3.5)**: conexiones de atributos, efectos colgados del personaje, estrellitas y burbuja, y la barra sobre la cabeza. Se limpian al cambiar de estado, al reaparecer o al salir del juego, y la barra, cuando el servidor quita `GrabEndsAt`.
- **RescueService no guarda nada por jugador**; el impulso es un modificador con duración de MovementService, que se borra solo.
- **RoundStatsService (3.6)**: sus contadores son tablas simples; se borran en `reset()` y los del jugador que se va, en `OnPlayerRemoving`.
- **Trove por panel en `AwardsController` (3.6)**: panel, animación, conexiones y temporizador de cierre; se destruye al cerrar.
- **Trove por jugador en SkillService (4.8):** guarda lo temporal de las habilidades del jugador; se borra en `OnPlayerRemoving`.
- **Trove por empuje (4.8):** cada empuje o salto tiene su propio Trove, que guarda la LinearVelocity "SkillPush" y el temporizador. Se destruye al terminar el empuje y al salir del juego; el empuje no cambia de dueño de red (decisión 1 de la subfase 4.8: se usa `LinearVelocity` en el `HumanoidRootPart`, no se escribe la posición ni la velocidad a mano).

Regla: si un servicio guarda algo por jugador, tiene `OnPlayerRemoving` y lo borra ahí. Los bucles largos van en `task.spawn` y dentro de `pcall`, para que un error no mate el hilo (como hace hoy RoundService).

## 8. Reglas de "un solo dueño"

| Cosa | Único dueño | Los demás… |
|---|---|---|
| Fase de la ronda | RoundService | leen el atributo `Phase` |
| Bando (`Rol`) y conversión | InfectionService | llaman `InfectionService.convert(player)` (público; hoy solo lo usa GrabService) |
| `GrabEndsAt` y sesiones de agarre | GrabService | leen el atributo; terminan una sesión con `GrabService.cancel` |
| Quién puede rescatar e impulso | RescueService (fin del agarre → GrabService) | piden rescatar con `RequestRescue`; DevCommandsService llama `RescueService.tryRescue` |
| Contadores y premios de la ronda | RoundStatsService | GrabService y RescueService llaman `record*`; RoundService, `startRound`/`finishRound`/`reset` |
| `Anchored` y soldadura del agarre | GrabPhysics | GrabService llama `pin` y su limpieza |
| Estado del jugador (`State`) | PlayerStateService | piden la transición; si no es válida, se rechaza |
| Energía del sprint (`Stamina`, `Sprinting`) | SprintService | piden correr con `RequestSprint`; la velocidad la aplica MovementService |
| Power-ups (`ShieldUntil`, `ScentTarget`) | BuffService | GrabService solo lee la burbuja con `BuffRules.isShielded` |
| Textos grandes en el centro | `HudController.announce` (cliente) | piden el aviso; no crean textos propios |
| `WalkSpeed` / `JumpHeight` | MovementService | agregan o quitan modificadores con nombre (`add`/`remove`) |
| Posición al aparecer / teletransporte | MapService | llaman `teleportToMap` / `sendToLobby` |
| Habilidades, recargas (`SkillReadyAt`) y empuje o salto | SkillService (la física visual, SkillPhysics) | `SkillController` solo pide con `RequestSkill` y muestra |
| Habilidad equipada | ShopService decide (compra y equipa) | SkillService la aplica (atributos `HumanSkill` / `ZombieSkill`) |
| Aspecto del personaje (skin) | SkinService | aplica las piezas de `SkinLooks`; DataService guarda `HumanSkin` / `ZombieSkin` |
| Remotes | `Net` | registran su manejador con `Net.on` |
| `Humanoid.CameraOffset` | `CameraRig` (cliente; `GrabEffects.shakeCamera` ya no lo toca, pide el temblor a CameraRig) | no lo tocan |
| `Humanoid.AutoRotate` | `AimController` (cliente, un momento al usar el bate o el agua) | no lo tocan |
| Qué efecto toca | `GrabFxController` con `GrabFxRules` | cómo se dibuja → `ConversionBar` / `GrabEffects` |
| Guardar datos y monedas | DataService | usan su API (`addCoins`, `trySpend`…); nunca DataStore directo |
| Entrada y salida de jugadores | `init.server.luau` | implementan `OnPlayerAdded` / `OnPlayerRemoving` |

Si dos servicios necesitan escribir lo mismo, la arquitectura está mal: se habla antes de programar.

## 9. Flujo del mapa: construcción → DEV (D-10)

Decidido en D-10: el mapa es un **Package de Roblox** (falta la prueba de 15 min con el mapa gris).

1. **Lugar de construcción** (Team Create, sin Rojo): el mapa es el Model `Mapa` con una carpeta `Spawns`.
2. Al terminar un cambio: clic derecho en `Mapa` → **Publish Changes to Package**, guardar con **Save to Roblox with Notes** y anotar el número de versión en el PR o issue.
3. **Lugar DEV / copia local de pruebas** (donde sí se conecta Rojo): tiene una copia del Package en `Workspace.Mapa` con **AutoUpdate** activado; al abrir el lugar en Studio se actualiza solo.
4. Probar con Local Server y que una persona publique DEV.

Rojo no toca `Workspace`, así que no puede borrar el mapa. Si los Packages dan problemas de permisos, el respaldo es copiar y pegar el Model entre lugares, anotando la versión.

**Contrato entre el mapa y el código** (lo que `MapService` espera encontrar; cambiarlo rompe el juego):
- `Workspace.Mapa` (Model) con `Spawns` (Folder) de Parts: anclados, `Transparency = 1`, `CanCollide = false`, `CanQuery = false`.
- `Mapa.Zonas` (Folder) con `ZonaA` y `ZonaB` (BaseParts invisibles, `CanCollide = false`, `CanQuery = false`) para el modo Estampida (5.2). Sin ellas se juega Infección.
- El lobby y su `SpawnLocation` quedan **fuera** de `Mapa`.
- Sin scripts dentro del mapa (y nunca modelos del Toolbox con scripts sin revisar).
- Si falta `Mapa.Spawns`, MapService usa un anillo alrededor del `Baseplate` (respaldo del prototipo).
