# Investigación — Cuaderno "Arquitectura y Desarrollo en Roblox"
> Fuente: NotebookLM (24 fuentes). Consultado el 2026-11-29. Respuestas resumidas; las cifras o comandos marcados *(sin cita)* no tienen fuente citada. Verificar versiones y comandos en la documentación oficial antes de usarlos.

**Nota de método.**
- Se hicieron 10 consultas: H1, la repetición H1b, H2 a H7, y los seguimientos F1 y F2.
- Cada consulta llevó una etiqueta única al inicio (p. ej. `[ArqDev-ConsultaH2-rojo-toolchain-vscode]`), el párrafo CONTEXTO, la línea "Responde SOLO a estas preguntas numeradas…" y las preguntas del lote.
- El cuaderno insiste en devolver el mismo "plan técnico general" (Rokit + Rojo + Wally + MCP + Trove + ProfileStore + cronograma de 4 semanas) aunque no se le pregunte. Por eso H1 se repitió una vez (H1b) con la instrucción explícita de no hablar de esas herramientas. La repetición tampoco respondió del todo.
- Varias fuentes del cuaderno parecen ser informes generados por IA. Las versiones de herramientas que aparecen (p. ej. `rojo@7.4.1`, `stylua@0.20.0`, `luau-lsp@1.30.0`) **probablemente están desactualizadas**: comprobar la última versión en cada repositorio antes de fijarla en `rokit.toml`.
- **Advertencia ⚠** marca lo que parece incorrecto, inconsistente o dudoso.

---

## Lote H1 — Ruta de aprendizaje, herramientas gratuitas, MVP y GDD (H-34, H-36, H-31, H-30)

### Respuesta
Dos consultas (H1 y H1b). En ambas, NotebookLM respondió sobre todo con su plan técnico general. Lo que aportó a cada pregunta:

- **H-34 (ruta de aprendizaje):** **no dio una ruta para aprender Studio ni Luau**: ni orden de temas, ni cursos, ni enlaces a Creator Hub. En su lugar propuso un **cronograma de proyecto de 4 semanas (≤ 5 h/semana por persona)**, gestionado en un tablero Kanban sencillo (Backlog → In Progress → Review/QA → Done):
  - Semana 1: setup técnico (Rokit, Rojo, VS Code, Claude Code conectado por MCP) y repositorio de GitHub con `.gitignore`.
  - Semana 2: módulo de agarre y rescate en el servidor (`ServerScriptService`), con Trove y validación por proximidad. Probarlo en Studio con **Test → Local Server, 2 jugadores**.
  - Semana 3: barra de conversión de 3 s (BillboardGui sobre el personaje), cancelación con aturdimiento si otro humano interviene y cambio de equipo a Zombie.
  - Semana 4: monedas guardadas con ProfileStore (por sobrevivir o por infectar) y pulido con `selene src/` y `stylua src/`.
  - El supuesto del cronograma es que Claude Code escribe el código; no dice cuánto Luau hace falta entender para revisarlo.
- **H-36 (herramientas gratuitas):** **no respondió** por categorías. Solo nombró de paso:
  - **Blender** para skins/avatares R15. Implica weight painting y mapas PBR (Albedo, Normal, Roughness, Metalness).
  - **Building Tools by F3X** o las piezas nativas de Studio para el bloqueo del mapa.
  - **Notion** (o el propio repositorio) para guardar el GDD.
  - No dijo nada de texturas, sonido, música ni edición de video.
- **H-31 (alcance del MVP):** el riesgo principal es estancarse por abarcar demasiados sistemas a la vez (modelado 3D, compras, animaciones y multijugador). Recomienda validar **solo el bucle central** antes de crecer:
  - **Fase 1 (MVP indispensable):**
    - Rondas básicas con un zombie inicial aleatorio.
    - Agarre e inmovilización mutua validados en el servidor.
    - Conversión de 3 s con cancelación por rescate (aturde al zombie).
    - Monedas persistentes otorgadas al final de la ronda.
  - **Fase 2 (posponer):**
    - Tienda de skins 3D: requiere Blender, weight painting en R15 y transacciones con MarketplaceService.
    - Compras con Robux: exigen flujos idempotentes con `ProcessReceipt`.
    - Habilidades con recarga.
- **H-30 (GDD):** dio una plantilla de GDD para el MVP. Solo la primera línea lleva cita; **todas las cifras son *(sin cita)***, propuestas del propio modelo. Secciones:
  1. **Visión general y core loop:**
     - Género: supervivencia asimétrica por rondas. Plataforma: PC y móvil (táctil).
     - Bucle: Lobby → selección del zombie alfa → fase de infección/supervivencia → recompensa en monedas → Lobby.
  2. **Parámetros cuantitativos** *(sin cita)*:
     - Jugadores y tiempos: 2–8 jugadores (2 clientes en las pruebas de Studio); ronda máxima de 120 s; lobby de 15 s.
     - Agarre: contacto a distancia ≤ 6 studs entre `HumanoidRootPart`; inmovilización con `WalkSpeed = 0` y `JumpPower = 0` en ambos; conversión de 3,0 s continuos.
     - Forcejeo: el atrapado pulsa espacio o toca la pantalla.
     - Rescate: otro humano a ≤ 5 studs del zombie interrumpe la conversión. El zombie queda aturdido 2,5 s y la víctima recibe 1,5 s de inmunidad al agarre.
  3. **Arquitectura del código (instrucciones para Claude Code):**
     - Un Trove por intento de captura.
     - Autoridad del servidor: los remotes `RequestGrab`/`RequestRescue` solo transmiten la intención del cliente.
     - ProfileStore con la plantilla `Coins`, `RoundsWon`, `InfectionsCount`.
     - Recompensas *(sin cita)*: +10 monedas a cada superviviente y +5 al zombie por cada infección.
  4. **UI/UX responsiva:**
     - Barra en un `BillboardGui` con `Adornee = HumanoidRootPart`, visible para los jugadores cercanos.
     - Tamaños solo en `Scale` (`UDim2.new(progress, 0, 1, 0)`) para que funcione igual en móvil y en escritorio.
- **Extra: reparto del equipo (H1b):**
  - Integrante A: construye el mapa en Studio con bloques (F3X o piezas nativas) y guarda el archivo base en `assets/base.rbxl`.
  - Integrantes B y C: programan con Claude Code. Usan `rojo serve`, piden **un módulo a la vez**, pasan `selene src/` y `stylua --check src/` antes de cada commit y abren un Pull Request hacia `main`.
  - ⚠ Guardar `assets/base.rbxl` contradice el `.gitignore` que el mismo cuaderno propone (`*.rbxl` ignorado). Ver Huecos.

### Implicaciones para "El Zombie"
- El cuaderno **no sirve para planificar el aprendizaje** ni para elegir herramientas de arte y audio. Hay que buscarlo en otro lado: Creator Hub, documentación de Roblox, otro cuaderno o búsqueda web.
- El recorte del MVP coincide con el del otro cuaderno: rondas + agarre + conversión + rescate + monedas. Tienda, skins y habilidades quedan fuera de la Fase 1 (confirmado).
- La plantilla del GDD sirve como **punto de partida**. Sus números (6 studs, 120 s, stun 2,5 s, +10/+5 monedas) son hipótesis para los playtests, no datos de las fuentes (inferencia).
- Inferencia propia: aunque Claude Code escriba el código, el equipo necesita al menos leer Luau básico para revisar los PR. Conviene reservar las primeras semanas para eso.

---

## Lote H2 — Rojo, Rokit, Wally, Selene, StyLua y VS Code (H-01, H-02, H-03, H-04)

### Respuesta
Esta respuesta sí fue concreta. Recomienda la metodología **Off-Studio**: los archivos en disco son la fuente única de verdad, y Studio queda como visor de render, física y simulación. Así Claude Code trabaja sobre texto, Git versiona y el editor da tipado y autocompletado.

- **H-02 (Rokit y el resto de la cadena de herramientas):**
  - **Rokit** fija las versiones de las herramientas de línea de comandos para todo el equipo. Según el cuaderno sustituye a los antiguos **Aftman** y **Foreman**. Instalación en Windows (PowerShell), por cualquiera de estas dos vías:
    ```powershell
    winget install -e --id Rojo.Rokit
    # alternativa directa:
    Invoke-RestMethod https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.ps1 | Invoke-Expression
    ```
    ⚠ Antes de usarlos, comprobar ambos comandos (el ID de winget y la URL del script) en el README oficial de `rojo-rbx/rokit`.
  - Archivo `rokit.toml` en la raíz. ⚠ Las versiones probablemente están desactualizadas:
    ```toml
    [tools]
    rojo = "rojo-rbx/rojo@7.4.1"
    wally = "UpliftGames/wally@0.3.2"
    selene = "Kampfkarren/selene@0.27.1"
    stylua = "JohnnyMorganz/stylua@0.20.0"
    luau-lsp = "JohnnyMorganz/luau-lsp@1.30.0"
    ```
    Después se ejecuta `rokit install` en la raíz del proyecto, que descarga las versiones exactas.
    - **No mencionó** `rokit init` ni `rokit add`.
  - **Wally** es el gestor de paquetes. Genera `wally.lock` para que todos instalen lo mismo. Archivo `wally.toml`:
    ```toml
    [package]
    name = "equipo/el-zombie"
    version = "0.1.0"
    registry = "https://github.com/UpliftGames/wally-index"
    realm = "shared"

    [dependencies]
    Trove = "sleitnick/trove@1.1.0"
    Signal = "sleitnick/signal@2.0.1"
    Promise = "evaera/promise@4.0.0"

    [server-dependencies]
    ProfileStore = "mad-studio/profilestore@1.0.0"
    ```
    `wally install` crea `Packages/`, `ServerPackages/` y `wally.lock`.
    - ⚠ Verificar en wally.run el nombre y la versión exactos del paquete de ProfileStore.
    - **No mencionó** `wally init`.
  - **Selene** es el linter. Va en `selene.toml` y es imprescindible poner `std = "roblox"` para que no marque como errores `Instance.new`, `task.wait`, etc.:
    ```toml
    std = "roblox"
    [config]
    empty_loop = { comments_count = true }
    ```
    Se ejecuta con `selene src/`.
  - **StyLua** es el formateador. Archivo `stylua.toml`:
    - `column_width = 100`
    - `line_endings = "Windows"`
    - `indent_type = "Tabs"`
    - `quote_style = "AutoPreferDouble"`
    - `call_parentheses = "Always"`
    - `[sort_requires] enabled = true`

    `stylua --check src/` comprueba el formato y `stylua src/` lo corrige.
- **H-03 (VS Code + Luau Language Server):**
  - Extensiones:
    - **Luau Language Server** (`JohnnyMorganz.luau-lsp`)
    - **Rojo** (`evaera.vscode-rojo`)
    - **Selene** (`Kampfkarren.selene-vscode`)
    - **StyLua** (`JohnnyMorganz.stylua`)
  - `.luaurc` en la raíz activa el modo estricto: `{ "languageMode": "strict", "lint": { "*": true } }`.
  - `.vscode/settings.json`:
    ```json
    {
      "luau-lsp.sourcemap.sourcemapFile": "sourcemap.json",
      "luau-lsp.types.robloxSecurityLevel": "Plugin",
      "[luau]": { "editor.defaultFormatter": "JohnnyMorganz.stylua", "editor.formatOnSave": true }
    }
    ```
    ⚠ Verificar el valor de `robloxSecurityLevel` en la documentación de luau-lsp: suele ser `PluginSecurity`, no `Plugin`.
  - Sourcemap: debe quedar corriendo en una terminal aparte, `rojo sourcemap default.project.json --output sourcemap.json --watch`. Así luau-lsp reconoce los módulos nuevos que vaya creando Claude Code.
  - No mencionó `wally-package-types`.
- **H-01 (Rojo paso a paso y conexión con Studio):** la sesión de trabajo usa dos terminales y Studio:
  1. Terminal 1: `rojo sourcemap default.project.json --output sourcemap.json --watch`.
  2. Terminal 2: `rojo serve`. Escucha en el **puerto local 34872** por defecto.
  3. Studio: abrir el lugar base y pulsar **Plugins → Rojo → Connect**. Las carpetas `src/…` y `Packages` aparecen en sus servicios.
  4. Después: pedir a Claude Code cambios dentro de `src/`, pasar `selene src/` y `stylua --check src/`, hacer commit en una rama y abrir un Pull Request.
  - **No explicó** cómo instalar el plugin de Rojo en Studio (`rojo plugin install` o la tienda de Creator), ni `rojo init` ni `rojo build`.
- **H-04 (estructura de carpetas):**
  - Convenciones de nombres de Rojo:
    - `nombre.luau` → ModuleScript.
    - `nombre.server.luau` → Script de servidor.
    - `nombre.client.luau` → LocalScript (o Script con `RunContext = Client`).
    - `init.luau`, `init.server.luau` o `init.client.luau` convierten la carpeta en un script, y los demás archivos de la carpeta pasan a ser sus hijos.
    - `nombre.model.json` declara instancias en JSON, útil para crear RemoteEvents sin abrir Studio.
  - `default.project.json` propuesto:
    ```json
    {
      "name": "ElZombie",
      "tree": {
        "$className": "DataModel",
        "ReplicatedStorage": {
          "Shared":   { "$path": "src/shared" },
          "Packages": { "$path": "Packages" }
        },
        "ServerScriptService": {
          "Server":         { "$path": "src/server" },
          "ServerPackages": { "$path": "ServerPackages" }
        },
        "StarterPlayer": { "StarterPlayerScripts": { "$path": "src/client" } }
      }
    }
    ```
  - Qué va en cada carpeta:
    - `src/shared`: constantes y señales comunes a cliente y servidor.
    - `src/server`: rondas, zombie alfa, aturdimiento.
    - `src/client`: animación de forcejeo y UI local.
  - ⚠ En H1b el cuaderno mapeó `ReplicatedStorage` **directamente** a `src/shared`, sin la subcarpeta `Shared`. Hay que elegir una de las dos estructuras y mantenerla.
- **`.gitignore` propuesto:**
  - Incluye `Packages/`, `ServerPackages/`, `DevPackages/`, `sourcemap.json`, `build/`, `*.lock`, `*.rbxl`, `*.rbxlx`, `.vscode/` y `.env`.
  - ⚠ El propio cuaderno advierte que **`wally.lock` sí debe versionarse**. Hay que quitar `*.lock` del `.gitignore`.
  - ⚠ Ignorar `.vscode/` contradice el consejo de compartir `.vscode/settings.json`. Mejor ignorar solo lo personal y versionar `settings.json` (inferencia).

### Implicaciones para "El Zombie"
- La Fase 1 técnica queda casi definida: `rokit.toml`, `wally.toml`, `selene.toml`, `stylua.toml`, `.luaurc`, `.vscode/settings.json`, `default.project.json` y `.gitignore`, todo en la raíz del repositorio.
- Antes de fijar versiones, consultar las releases actuales de rojo, wally, selene, stylua y luau-lsp. Las del cuaderno son de 2024 o anteriores (inferencia).
- Faltan pasos que habrá que sacar de la documentación oficial: instalar el plugin de Rojo en Studio, `rojo init`, `rokit add` y `wally init`.
- El ritual de cada sesión (sourcemap → serve → Connect → Claude Code → selene/stylua → PR) conviene escribirlo como checklist en el README del repo (inferencia).

---

## Lote H3 — Organización del código, Knit, RemoteEvents y exploits (H-05, H-06, H-07, H-13)

### Respuesta
NotebookLM se centró en la seguridad de red y **no respondió** a las dos primeras preguntas (organización del código y Knit).

- **H-05 (organización del código):** no dio un árbol de servicios y controladores, ni el patrón de arranque con `Init`/`Start`. Solo dejó rutas sueltas:
  - `src/server/InfectionManager.server.luau`
  - `src/client/UIController.client.luau`
  - `ReplicatedStorage.Shared.Network` para los remotes, creados con Rojo
  - un ModuleScript de catálogo de precios en `ServerScriptService`
- **H-06 (Knit o arquitectura propia):** **sin respuesta**. No mencionó Knit.
- **H-07 (RemoteEvents seguros):**
  - Principio **Zero-Trust**: hay que asumir que el cliente está comprometido. El cliente **solo envía intenciones** ("solicito agarrar a B"), nunca resultados ("ya infecté", "dame 50 monedas", "ya pasaron 3 s"). El servidor calcula distancias, revisa aturdimientos, controla los temporizadores y cambia los equipos.
  - Matriz de remotes propuesta para el MVP. Los límites numéricos son *(sin cita)*:

    | Remote | Dirección | Datos | Validación en servidor |
    |---|---|---|---|
    | `RequestGrab` | Zombie → Servidor | `targetUserId: number` | el emisor es Zombie, no está aturdido ni en cooldown, distancia ≤ 6 studs, la víctima es Humano libre y no inmune |
    | `RequestStruggle` | Víctima → Servidor | (vacío) | el emisor está atrapado; rate limit de máx. 4 pulsaciones/s contra macros *(sin cita)* |
    | `RequestRescue` | Humano → Servidor | `zombieUserId: number` | el emisor es Humano libre, distancia al zombie ≤ 5 studs, el zombie está capturando |
    | `SyncConversionState` | Servidor → todos | `stateData: table` | avisa inicio, interrupción o éxito, para la barra (BillboardGui) |
    | `CastSkill` | Cliente → Servidor | `skillId: string` | el jugador posee la habilidad y el cooldown expiró según la marca de tiempo del servidor |
  - **No comparó** RemoteEvent, RemoteFunction y UnreliableRemoteEvent. Todos los remotes propuestos son RemoteEvent.
  - **Esqueleto de servidor** (`InfectionManager.server.luau`, `--!strict`). Resumen de su estructura:
    - Constantes: `MAX_GRAB_DISTANCE = 6.5`, `MAX_RESCUE_DISTANCE = 5.5`, `CONVERSION_TIME = 3.0`, `STUN_DURATION = 2.5`, `RATE_LIMIT_WINDOW = 0.5` *(sin cita)*.
    - Estado solo en tablas del servidor: `activeGrabs[zombie] = {Victim, CleanTrove, StartTime}`, `lastRequestTime[player]` y `stunnedZombies[player]`.
    - Handler de `RequestGrab`, en este orden:
      1. `typeof(victimUserId) == "number"`
      2. rate limit
      3. el zombie no está aturdido ni ya agarrando
      4. `Players:GetPlayerByUserId`, y que la víctima no sea el propio zombie
      5. equipos (`Team.Name` igual a `"Zombie"` / `"Human"`)
      6. personajes, `HumanoidRootPart` y `Humanoid` existen
      7. distancia `Magnitude ≤ MAX_GRAB_DISTANCE`
      8. `WalkSpeed = 0` a ambos
      9. `Trove.new()`
      10. `SyncConversionState:FireAllClients({Action="Start", …})`
      11. `trove:Connect(player.AncestryChanged, trove:Clean)` para manejar desconexiones
      12. `task.delay(3, …)`: si el agarre sigue activo, cambia `victim.Team`, restaura `WalkSpeed = 16` y emite `"Converted"`.
    - Handler de `RequestRescue`: valida tipo, rate limit, que el emisor sea Humano y la distancia. Después llama a `CleanTrove:Clean()`, libera a la víctima, aturde al zombie (`WalkSpeed = 0` durante 2,5 s), emite `"Rescued"` y, con `task.delay`, quita el aturdimiento.
- **H-13 (exploits comunes):**
  - **Confiar en argumentos del cliente:** según el cuaderno, la IA tiende a escribir `FireServer(target, damage)` y luego `TakeDamage(damage)` en el servidor. Un exploit lo dispara en bucle con daño infinito.
  - **Spam de remotes y falta de rate limiting:** permite lag o una denegación de servicio.
  - **Tipos no validados:** recibir `nil` o una tabla donde se esperaba un Player rompe el script. Se evita con `typeof()`.
  - **Teletransporte o alcance falso:** se evita validando la distancia entre `HumanoidRootPart` en el servidor.
  - **Economía:**
    - Nunca un remote que reciba una cantidad de monedas. El servidor las da al cerrar la ronda (`profile.Data.Coins += 10`).
    - La tienda recibe solo el ID (`RequestBuySkin:FireServer("SkinZombieAlfa")`). El servidor consulta el precio en su catálogo, comprueba el saldo, descuenta y añade la skin.
    - Robux: `ProcessReceipt` con `PurchaseId` registrado para no entregar dos veces.
  - **No trató** speed hacks ni noclip.
  - **Reglas para `CLAUDE.md`** que propone el cuaderno:
    1. Zero-Trust.
    2. `typeof()` y rate limiting en todo remote.
    3. Proximidad siempre calculada en el servidor.
    4. Trove para estados temporales.
    5. ProfileStore solo en el servidor.

### Implicaciones para "El Zombie"
- La matriz de remotes (`RequestGrab`, `RequestStruggle`, `RequestRescue`, `SyncConversionState`, `CastSkill`, `RequestBuySkin`) es una buena primera especificación de red para el MVP. Conviene copiarla al GDD técnico.
- Las 5 reglas para `CLAUDE.md` merecen entrar ya en el `CLAUDE.md` del repo. Son baratas y evitan los errores típicos de la IA.
- Inferencia propia: el esqueleto tiene fallos que hay que pedir a Claude Code que corrija:
  - No maneja la **muerte** (`Humanoid.Died`), solo la desconexión.
  - El `task.delay` de 3 s no se cancela en el rescate. Si el mismo zombie vuelve a agarrar a la misma víctima antes de que venza, la conversión puede ocurrir antes de tiempo. Debería guardarse un ID de intento o cancelar el hilo.
  - Usa un único rate limit compartido entre todos los remotes.
  - Restaura `WalkSpeed = 16` fijo en vez del valor original.
  - No implementa el forcejeo.
- La distancia de servidor del código (6,5/5,5) es mayor que la del diseño (6/5). Parece una tolerancia por latencia, pero no está explicada (*sin cita*).
- Knit y la organización en servicios y controladores quedan como hueco (ver Huecos). La skill `roblox-architecture` del proyecto puede cubrirlo (inferencia).

---

## Lote H4 — Agarre con validación, ciclo de rondas y habilidades con recarga (H-33, H-40, H-41)

### Respuesta
⚠ **Sobre las citas:** en esta respuesta las citas salieron con el formato `[cite: 7, 14, 15]`, con números de hasta 270, en lugar de las citas normales de NotebookLM. Parece texto copiado de un informe generado por IA que está entre las fuentes. **Todo este lote debe tratarse como *(sin cita verificable)*.**

Devolvió código completo para tres módulos, pero dejó sin responder varias subpreguntas.

- **H-33 (tocar para atrapar):**
  - **Detección:** usa **solo distancia en el servidor** (`Magnitude` entre `HumanoidRootPart` ≤ 6,5 studs). **No comparó** `Touched` con `GetPartBoundsInRadius` y **no explicó** cómo compensar la latencia (ping) más allá de ese margen.
  - **Estados:** no guarda los estados en atributos. Usa tablas del servidor (`activeSessions[zombie]`, `stunnedZombies[zombie]`) y los equipos (`Team.Name` igual a `"Zombie"`, `"Human"` o `"Lobby"`). No definió los estados Libre, Agarrado, Aturdido e Inmune como tales.
  - **Inmovilización:** `freezeCharacter(char, frozen)` pone `WalkSpeed` en 0 o 16 y `JumpPower` en 0 o 50 a ambos personajes. **No trató** `Anchored`, `WeldConstraint`, `AlignPosition` ni la propiedad de red (`SetNetworkOwner`).
  - **Trove:** cada agarre crea un `sessionTrove`.
    - Conexiones a `AncestryChanged` de ambos jugadores, para cuando alguien sale.
    - `local conversionThread = task.delay(3, …)` seguido de `sessionTrove:Add(conversionThread)`: así el temporizador **se cancela al limpiar** (corrige el fallo del esqueleto de H3).
  - **Servicio:** `InfectionService` (`src/server/InfectionService.luau`) es un ModuleScript con `Init()` y señales internas `HumanInfected` y `ZombieStunned` (Signal), que conectan con el gestor de rondas.
  - **Barra en el cliente:**
    - Al recibir `SyncConversionState` con `Status = "Started"`, crea por código un `BillboardGui` con `Adornee = Head`.
    - Anima el relleno con `TweenService:Create(barFill, TweenInfo.new(3, Enum.EasingStyle.Linear), {Size = UDim2.new(1,0,1,0)})`.
    - Con `"Rescued"`, cancela el tween y destruye la barra.
  - **Forcejeo:** no se implementó. Solo existe el remote `RequestStruggle` de H3.
- **H-40 (ciclo de rondas):** `RoundManager` (`src/server/RoundManager.luau`) es una máquina de estados en un bucle `while true` dentro de `task.spawn`:
  1. **Intermission:** espera 15 s. Si hay menos de 2 jugadores, vuelve a empezar (`continue`).
  2. **Selección:** elige con `math.random` al zombie alfa y asigna los equipos `Teams.Zombie` y `Teams.Human`.
  3. **InGame:** dura 120 s. Termina antes si `HumanInfected` deja 0 humanos o si quedan menos de 2 jugadores.
  4. **RoundEnd:** gana "Humanos" si queda alguno vivo y si no "Zombies". Monedas con `DataService.AddCoins(...)`, que solo está como comentario. Todos vuelven a `Teams.Lobby` y espera 5 s.

  **No implementó:**
  - votación de mapa
  - carga o clonado del mapa desde `ServerStorage`
  - teletransporte (solo un comentario "SpawnPoints")
  - jugadores que entran a mitad de ronda
- **H-41 (habilidades con recarga):**
  - **Servidor:** `SkillService` (`src/server/SkillService.luau`) usa la tabla `SKILL_CONFIG = { Sprint = { Cooldown = 12, Duration = 3, Speed = 24 } }` *(sin cita)* y `playerCooldowns[player][skillName] = os.clock() + Cooldown`. Al recibir `CastSkill`:
    1. `typeof(skillName) == "string"`
    2. la habilidad existe en `SKILL_CONFIG`
    3. el jugador es del equipo Zombie
    4. el cooldown expiró
    5. aplica `WalkSpeed = 24` y, con `task.delay(3)`, lo devuelve a 16.
  - **Cliente:** `FireServer("Sprint")` y, sin esperar respuesta, desactiva el botón y anima un marco oscuro de `Size` 1 a 0 durante 12 s.
  - **No cubrió** empujón con knockback (`ApplyImpulse` o `LinearVelocity`), trampas ni aturdimiento como habilidad.
- **Prompt recomendado para Claude Code** (resumen):
  - "Implementa `src/server/InfectionService.luau` siguiendo la metodología Off-Studio con Rojo."
  - Trove para la inmovilización y el temporizador de 3 s.
  - Zero-Trust con distancia ≤ 6,5 studs y validación de `typeof` y `nil`.
  - Rescate a ≤ 5,5 studs con `trove:Clean()` y aturdimiento de 2,5 s.
  - "**No uses frameworks externos como Knit**; usa ModuleScripts estructurados", y pasarlo por Selene.
- **Prueba:** Test → Local Server con 2 Players para validar forcejeo, conversión y rescate.

### Implicaciones para "El Zombie"
- Ya hay una estructura base del MVP con tres módulos de servidor: `InfectionService`, `RoundManager` y `SkillService`. Se comunican por Signals, y `SyncConversionState` alimenta la barra en el cliente. Sirve como especificación para pedirle a Claude Code la primera versión.
- Respuesta indirecta a H-06: el cuaderno recomienda **ModuleScripts propios sin Knit**, aunque no da pros ni contras.
- Inferencia propia: fallos que hay que corregir antes de usar este código.
  - **Sprint y agarre:** el `task.delay` del Sprint restaura `WalkSpeed = 16` aunque el zombie esté agarrando o aturdido, y eso **rompe la inmovilización**. Conviene que un solo módulo controle la velocidad (estado del jugador + modificadores), en lugar de que cada sistema escriba `WalkSpeed`.
  - **Desconexión:** al desconectarse alguien se limpia el Trove, pero **no** se borra `activeSessions[zombie]` ni se descongela al otro jugador.
  - **Muerte:** no se maneja (`Humanoid.Died`).
  - **Saltos:** `JumpPower` solo tiene efecto si `UseJumpPower = true`. En lugares nuevos se usa `JumpHeight`.
  - **Memoria:** `playerCooldowns` no se limpia en `PlayerRemoving`.
  - **Rondas:** el fin anticipado solo se comprueba cuando hay una infección, así que si el último humano se va, la ronda no termina.
- Faltan para el diseño: votación y carga de mapas, teletransporte, forcejeo, knockback y trampas. Van a la lista de huecos.
- El estado de cada jugador (Libre, Agarrado, Aturdido, Inmune, Zombie) debería ser explícito, por ejemplo con un atributo `State` replicado más una tabla en el servidor. El cuaderno no lo propuso (inferencia).

---

## Lote H5 — ProfileStore, pérdida/duplicación de datos y ProcessReceipt (H-10, H-11, H-14)

### Respuesta
⚠ Las citas volvieron a salir con el formato `[cite: N]` (números hasta 203). Hay que tratarlas como poco fiables, y **el código mezcla dos APIs distintas** (ver abajo).

- **H-10 (ProfileStore):**
  - **Por qué usarlo:** con `GetAsync` al entrar y `SetAsync` al salir hay **condiciones de carrera** por *server hopping*. Si el jugador sale y entra enseguida a otro servidor, ese servidor puede cargar los datos antes de que el primero termine de guardar, y se pierden o se duplican monedas.
  - **Bloqueo de sesión:**
    1. Al entrar, el servidor toma un bloqueo exclusivo del perfil.
    2. Mientras el jugador juega, lo refresca periódicamente.
    3. Si el jugador entra a otro servidor, ese servidor espera o deniega el acceso.
    4. Al salir, `EndSession` guarda y libera el bloqueo.
  - **ProfileStore2:** el cuaderno menciona una "refactorización ProfileStore2", asíncrona con promesas LeanPromise y `--!strict`. ⚠ **Dudoso:** verificar si existe y si es oficial antes de considerarlo.
  - **ProfileStore frente a ProfileService:** **no explicó** las diferencias.
  - **Plantilla** (`src/server/Data/ProfileTemplate.luau`), con tipo exportado `PlayerData`:
    ```luau
    local ProfileTemplate: PlayerData = {
        Coins = 0, RoundsWon = 0, Infections = 0,
        EquippedSkin = "Default",
        Inventory = { ["Default"] = true },
        SchemaVersion = 1,
    }
    ```
  - **Versiones del esquema:**
    - `profile:Reconcile()` rellena las claves nuevas (p. ej. `RoundsWon = 0`) sin tocar las existentes.
    - Para cambios grandes de estructura, una migración condicionada: `if data.SchemaVersion < 2 then … end` antes de usar el perfil.
  - **`DataService`** (`src/server/DataService.luau`), con `Init()`, `GetProfile(player)` y `AddCoins(player, amount)`:
    - `ProfileStore.New("PlayerProfiles_v1", ProfileTemplate)`
    - Al entrar el jugador, carga el perfil con la clave `` `Player_{UserId}` ``.
    - Si el jugador ya se fue mientras cargaba: `EndSession()`.
    - Después: `profile:AddUserId(UserId)` (para GDPR/borrado), `profile:Reconcile()` y `profile.OnSessionEnd:Connect(→ Kick)`.
    - Crea `leaderstats` con `Coins` y `Wins`.
    - Si el perfil no carga, expulsa al jugador con `Kick`.
  - ⚠ **Error de API:** el código usa `PlayerStore:LoadProfileAsync(...)`, que es la función de **ProfileService**. En ProfileStore la función equivalente es `StartSessionAsync` (inferencia: comprobar en la documentación de ProfileStore de MAD Studio). Pedir a Claude Code que lo escriba contra la documentación oficial.
- **H-11 (evitar pérdida y duplicación):**
  - **Al salir:** `PlayerRemoving` llama a `profile:EndSession()`.
  - **Al cerrar el servidor:** `game:BindToClose` hace `EndSession()` de todos los perfiles en paralelo con `task.spawn`. En Studio se salta con `if RunService:IsStudio() then return end`.
  - **Paquetes:** ProfileStore se instala como dependencia de servidor en Wally (`[server-dependencies]`). `ServerPackages` se monta en `ServerScriptService` para que el cliente no reciba el código de persistencia.
  - **Pruebas en Studio:** activar **Game Settings → Security → Enable Studio Access to API Services**.
  - **No trató:** autoguardado, límites de DataStore ni usar un DataStore distinto para pruebas.
- **Tienda de monedas** (`src/server/ShopService.luau`):
  - Catálogo de precios solo en el servidor *(sin cita)*: `ZombieVerde` = 50, `ZombieCazador` = 120, `HumanoCamuflaje` = 80.
  - `RequestBuySkin(skinId)`: valida que sea `string`, que exista en el catálogo y que haya perfil. Rechaza si el jugador ya la tiene o si `Coins < price`. Si no, descuenta, añade la skin al inventario y actualiza `leaderstats`.
  - `RequestEquipSkin(skinId)`: solo equipa si la skin está en el inventario.
- **H-14 (ProcessReceipt)** (`src/server/MonetizationService.luau`):
  - **Idempotencia:** si el servidor entrega las monedas y se cae antes de responder a Roblox, Roblox **reenvía el recibo**. Sin revisar el `PurchaseId`, el jugador recibiría las monedas dos veces.
  - **Flujo del código:**
    1. Si el jugador no está en el servidor → `NotProcessedYet` (Roblox reintenta en su próxima sesión).
    2. Clave `` `Trans_{PlayerId}_{PurchaseId}` `` en un DataStore aparte, `PurchaseHistory_v1`. Si ya existe → `PurchaseGranted` sin volver a entregar.
    3. Busca la recompensa en `PRODUCT_REWARDS[ProductId]`. Si no existe → `NotProcessedYet`.
    4. Entrega con `DataService.AddCoins`, guarda la clave con `SetAsync` dentro de `pcall` y devuelve `PurchaseGranted`.
  - ⚠ El código llegó **roto**: las claves de `PRODUCT_REWARDS` (los ProductId) salieron vacías (`= function(player)`).
  - ⚠ Inferencia propia, problemas de diseño:
    - Si `GetAsync` falla, el código **sigue y entrega**, con riesgo de duplicado. Debería devolver `NotProcessedYet`.
    - El registro de la compra y las monedas se guardan en lugares distintos (DataStore aparte frente al perfil), así que no se escriben a la vez.
    - El patrón habitual con ProfileStore es guardar los `PurchaseId` procesados **dentro del propio perfil** y confirmar la compra solo después de que el perfil se guarde. Verificar en la documentación de ProfileStore y de Roblox.

### Implicaciones para "El Zombie"
- Estructura de datos de partida: `Coins`, `RoundsWon`, `Infections`, `EquippedSkin`, `Inventory` (diccionario `id → true`) y `SchemaVersion`. Vale para el MVP y deja sitio para la tienda.
- Archivos de datos: `DataService`, `ShopService` y `MonetizationService` en `src/server/`, y la plantilla en `src/server/Data/`.
- **No copiar el código tal cual:** la API mezcla ProfileService y ProfileStore, y `ProcessReceipt` tiene errores. Para escribirlo correctamente conviene usar la skill `roblox-datastores` del proyecto junto con la documentación oficial (inferencia).
- `ProcessReceipt` es Fase 2 o posterior, porque los Developer Products no están en el MVP (coincide con H1).
- Inferencia propia: usar un nombre de store distinto para Studio y staging (p. ej. `PlayerProfiles_dev`) que para producción, aunque el cuaderno no lo dijo.

---

## Lote H6 — Trabajo en equipo, staging vs producción, Git y mapas, pruebas multijugador (H-35, H-24, H-26, H-21)

### Respuesta
⚠ Las citas vuelven a usar el formato `[cite: N]`, con números de hasta 318. La respuesta es detallada, pero trae herramientas que hay que verificar.

- **H-35 (equipo de 2–3 personas):**
  - **Riesgo de conectar Rojo a Team Create:** el error más grave es conectar `rojo serve` a una sesión compartida de Team Create.
    - Rojo **borra del juego toda instancia** que esté bajo una ruta sincronizada (`$path`) y que no exista en el disco de quien conecta.
    - Si varios editan a la vez el mismo script sincronizado, salen sufijos numéricos o se pisan los cambios.
  - **Reparto de responsabilidades:**
    - **Constructores:** trabajan en Studio, en un *build place* con Team Create activo. Tienen permisos de edición solo ahí y **nunca** permiso para publicar en producción.
    - **Programadores:** trabajan en local (Off-Studio, con Git) y conectan `rojo serve` **solo a su propia copia local o a un lugar en blanco**, nunca al mapa compartido.
  - **Entrega del mapa del constructor al repositorio:**
    1. Comprobar que nadie más está editando.
    2. **File → Save to Roblox with Notes** (p. ej. "mapa base v1.2").
    3. Anotar el número de versión en **Window → Version History**.
    4. **File → Save to File** hacia `assets/<place>.rbxl` en el repositorio, de preferencia con **Git LFS**.
    5. Abrir un PR con el archivo y la referencia de versión.
  - **No habló** de Collaborative Editing ni de los Drafts de scripts.
- **Ramas de Git:**
  - **GitHub Flow** simplificado; GitFlow es demasiado para principiantes.
  - `main` protegida: solo se cambia por PR, con revisión y CI en verde.
  - Ramas cortas `feature/*`, `fix/*` y `assets/mapa-base`.
- **H-26 (qué va a Git):**
  - **No se suben:** `Packages/`, `ServerPackages/`, `sourcemap.json`, `build/`, `.vscode/`, `.env`, `*.rbxlx`.
  - **Sí se sube:** `wally.lock`, que debe versionarse.
  - **Mapa:** `assets/*.rbxl` "solo si se usa como baseplace en Git LFS".
  - ⚠ Esto **contradice** H1 y H2, donde se ignoraba todo `*.rbxl`.
  - **No mencionó** exportar modelos `.rbxm` ni usar Packages de Roblox para los mapas.
- **H-24 (staging y producción):** dos **universos (experiencias) separados**:

  | | Staging | Producción |
  |---|---|---|
  | Acceso | solo los 2–3 integrantes | público |
  | Datos | Enable Studio Access to API Services activado, DataStores de prueba (`PlayerProfiles_v1_DEV`) | datos reales |
  | Despliegue | automático en cada PR o merge | solo con etiquetas de versión `v*` aprobadas |
  | Clave de API (Open Cloud) | restringida a staging (`ROBLOX_TEST_API_KEY`) | secreto en un GitHub Environment protegido (`ROBLOX_PUBLISH_API_KEY`) con revisores |

  **No habló** de IDs de productos distintos por entorno ni de `rojo upload`.
- **H-21 (pruebas):**
  - **Multijugador en Studio:** **Test → Clients and Servers → 2 Players → Start (Local Server)**. Abre un servidor local y 2 ventanas de cliente.
    - ⚠ El cuaderno dice que esto "emula la latencia de red". **Dudoso:** según la documentación de Studio, la latencia se simula aparte (ajuste de lag de replicación en la configuración de red). Verificar.
  - **Rendimiento:**
    - **MicroProfiler** con **Ctrl + F6**: muestra si el costo viene de scripts, de la física o del render.
    - **Developer Console** con **F9**: errores del servidor y memoria.
  - **Pruebas unitarias sin Studio** con **Lune** + TestEZ/Jest-Lua:
    - Archivos `*.spec.luau`, p. ej. `tests/InfectionMath.spec.luau`, que valida la distancia de agarre.
    - Se ejecutan con `lune run tools/test src`.
    - ⚠ El script `tools/test` no existe: habría que escribirlo. Además, la sintaxis del ejemplo (`t:test`, `expect(...).toBe`) no es la de TestEZ. Ver qué runner se usa realmente.
  - **No cubrió:** el emulador de dispositivos móviles ni las pruebas con amigos en un lugar privado.
- **Extra: CI en GitHub Actions** (`.github/workflows/ci.yml`). En cada PR o push a `main`:
  1. `actions/checkout@v4`
  2. `rojo-rbx/setup-rokit@v2`
  3. `rokit install`
  4. `wally install`
  5. `stylua --check src/`
  6. `selene src/`
  7. `rojo sourcemap default.project.json --output sourcemap.json --include-non-scripts`
  8. `lune run tools/test src`
  9. `rojo build default.project.json --output build/staging.rbxl`
  10. Opcional, solo en `main`: publicar en staging con `rbxoc place publish --universe-id … --place-id … --file build/staging.rbxl`, usando `secrets.ROBLOX_STAGING_API_KEY`.

  ⚠ Verificar que existan la acción `rojo-rbx/setup-rokit@v2` y la CLI `rbxoc` (pueden ser inventadas). Lune no está en el `rokit.toml` de H2.
- **Extra: seguridad con Claude Code + MCP:**
  - Si hay varios Studio abiertos, la IA debe llamar primero a `list_roblox_studios` y vincularse al `studio_id` de la sesión de pruebas, para no tocar el mapa equivocado.
  - Propone preaprobar en `.claude/settings.json` solo herramientas de lectura y de playtest (`mcp__Roblox_Studio__list_roblox_studios`, `script_read`, `search_game_tree`, `inspect_instance`, `start_stop_play`, `get_console_output`).
  - `multi_edit`, `execute_luau` y Open Cloud deben pedir confirmación siempre.
  - No fiarse de Ctrl + Z: guardar antes con **Ctrl + Alt + S** (Save to Roblox with Notes).

### Implicaciones para "El Zombie"
- **Regla clave para el equipo:** nunca conectar Rojo al lugar compartido de Team Create.
  - Constructor: trabaja en Team Create, dentro de un *build place*.
  - Programadores: cada uno con `rojo serve` contra su copia local.
  - El mapa entra al repo como `.rbxl` versionado, con Git LFS o como asset aparte. Hay que decidir cuál de las dos contradicciones se adopta.
- Inferencia propia: lo más simple para el MVP es que Rojo **solo** sincronice `src/` (servicios de código) y que el mapa viva en Workspace/ServerStorage del place, fuera de cualquier `$path`. Así Rojo no puede borrarlo. Verificar el comportamiento de Rojo con la documentación.
- Dos experiencias desde el principio: "El Zombie [DEV]", privada, y la pública más adelante. Usan stores con sufijo `_DEV`.
- La CI con selene, stylua y `rojo build` en cada PR se puede montar gratis en la Fase 1. La publicación automática con Open Cloud puede esperar.
- Probar siempre con Local Server de 2–3 jugadores; es el único modo de validar el agarre y el rescate.

---

## Lote H7 — Claude + MCP en Studio, buenas prácticas con IA y flujo Blender → Roblox (H-27, H-29, H-16)

### Respuesta
Citas otra vez con el formato `[cite: N]`.

- **H-27 (Claude conectado a Studio por MCP):**
  - **Qué es:** Studio trae un **servidor MCP integrado** que se comunica por *stdio* mediante un proceso local. Con él, Claude Code puede leer la jerarquía, crear y editar scripts, ejecutar Luau e iniciar playtests.
  - **Activarlo:** Studio actualizado → panel **Assistant** (arriba a la derecha) → **… → Settings** (o *Manage MCP Servers*) → pestaña **MCP Servers** → **Enable Studio as MCP server**.
  - **Conectar Claude Code**, tres vías:
    1. **Quick connect**: activar Claude Code en el desplegable. Studio lo detecta si está instalado.
    2. Por línea de comandos: `claude mcp add robloxstudio -- cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat`
    3. Servidor comunitario: `claude mcp add robloxstudio -- npx -y @chrrxs/robloxstudio-mcp@latest --auto-install-plugin`

    La conexión se confirma con un **indicador verde** en los ajustes. ⚠ `%LOCALAPPDATA%` solo se expande en CMD. En PowerShell sería `$env:LOCALAPPDATA` (inferencia). ⚠ El paquete comunitario `@chrrxs/...` es de terceros: revisar quién lo publica antes de ejecutarlo con `npx`.
  - **Herramientas del servidor integrado:**
    - **Scripts:** `script_read` (por rangos de líneas), `multi_edit` (ediciones en lote o scripts nuevos), `script_search` y `script_grep`.
    - **Jerarquía:** `search_game_tree` (en JSON con filtros) e `inspect_instance` (propiedades y atributos).
    - **Ejecución:** `execute_luau` (contextos Edit, Client o Server), `start_stop_play`, `get_console_output` y `screen_capture`.
    - **Simulación de entrada:** `character_navigation`, `user_keyboard_input` y `user_mouse_input`, útiles para probar forcejeo y rescate.
    - **Guardado:** `save_place`, que guarda una versión en la nube con notas.
    - **Varias ventanas de Studio:** todas las herramientas piden `studio_id`. Primero hay que llamar a `list_roblox_studios`.
  - **No explicó** cómo convive con Rojo ni si la IA debe editar en disco o en Studio (ver Seguimiento F1).
- **H-29 (buenas prácticas con IA):**
  - **Ctrl + Z no es fiable:** los `multi_edit` de la IA no siempre entran en el historial de deshacer.
    - **Antes de cada sesión**, guardar con **Ctrl + Alt + S** (Save to Roblox with Notes).
    - Para recuperar: **Window → Version History** → abrir la versión anterior → **Save to Roblox As**.
  - **Permisos de Claude Code:**
    - En `.claude/settings.json`, preaprobar solo las herramientas de lectura y playtest: `list_roblox_studios`, `script_read`, `script_grep`, `search_game_tree`, `inspect_instance`, `start_stop_play` y `get_console_output`.
    - `multi_edit`, `execute_luau` e `insert_asset` siempre con confirmación.
  - **Auditoría del código de la IA:**
    - Zero-Trust: la IA suele aceptar daño o cambios de equipo enviados por el cliente.
    - `selene src/` con `std = "roblox"`, para detectar llamadas obsoletas o inventadas.
    - **Bloquear** código que use `getfenv`, `setfenv`, `string.char` en masa o `HttpService` sin autorización.
  - **No trató:** qué poner en `CLAUDE.md` (se cubrió en parte en H3), pedir un módulo a la vez (lo dijo en H1b) ni las APIs deprecadas (`wait()`, `spawn()`, `delay()`).
- **H-16 (Blender → Roblox):**
  - **Presupuesto de polígonos** *(cifras a verificar)*:
    - Props: 500–5.000 polígonos.
    - Personajes y avatares R15: **10.000–20.000 triángulos como máximo**. Más que eso baja mucho los FPS en móvil.
  - **PBR:** una `SurfaceAppearance` como hija del `MeshPart`, con 4 mapas PNG o TGA:
    - ColorMap (albedo, sin sombras horneadas)
    - NormalMap (espacio tangente)
    - RoughnessMap
    - MetalnessMap (0 dieléctrico, 1 metal)

    Texturas de **1024×1024 como máximo**: Roblox reduce las mayores y desperdicia memoria. ⚠ Verificar el límite actual.
  - **Skins R15:** 15 partes unidas por `Motor6D`. Hay que usar un rig R15 estándar y ajustar el **weight painting** para que la malla no se rompa en las articulaciones.
  - **Ropa en capas (Layered Clothing):** usa jaulas de deformación. La **Inner Cage** calca el cuerpo; la **Outer Cage** define el volumen exterior sobre el que se apilan otras capas.
  - **Importación:**
    1. Exportar en **FBX** "con escala métrica 0.01" o en **GLTF**. ⚠ Verificar la escala en la guía oficial de exportación desde Blender.
    2. Ajustar attachments (`HatAttachment`, `BodyBackAttachment`) con el plugin **Accessory Fitting Tool**.
    3. Validar con la **UGC Validation Tool**: vértices, caja delimitadora y tamaño de texturas.
    - **No mencionó** el importador 3D ni la moderación de assets.
  - **Miniaturas e iconos:** render en Blender con **Cycles** e iluminación de tres puntos, PNG con fondo transparente, y retoque en **Photopea** (gratuito, web).
  - **Mapa en Studio** (complementa H-36):
    - Plugins gratuitos: **Building Tools by F3X**, **Archimedes** (arcos y curvas) y **Brushtool** (vegetación y rocas con rotación aleatoria).
    - **Terrain Editor**: importar heightmaps de 16 bits y usar el auto-material por pendiente.
  - **Toolbox y backdoors:** revisar los scripts de cada modelo y buscar en el proyecto con **Ctrl + Shift + F** `getfenv`, `setfenv`, `string.char` y `require(<número>)`. A los modelos decorativos se les borran todos los scripts.
  - **Reparto semanal propuesto:**
    - Integrante 1, arte y mapa: greybox, props de 500–2.000 polígonos e icono. Studio con F3X y Brushtool, Blender y Photopea.
    - Integrante 2, lógica con IA: servicios de infección, agarre y temporizadores. VS Code, Rojo, Claude Code y MCP.
    - Integrante 3, economía y testing: ProfileStore, UI responsiva y playtests con 2 jugadores.

### Implicaciones para "El Zombie"
- **Herramientas gratuitas confirmadas:**
  - Modelado y render: Blender (con Cycles).
  - Imagen: Photopea.
  - Construcción: F3X, Archimedes, Brushtool y Terrain Editor.
  - **Siguen faltando** sonido, música y edición de video (ver Huecos).
- **Protocolo de sesión con IA para el `CLAUDE.md`:**
  1. Ctrl + Alt + S antes de empezar.
  2. Solo lectura y playtest preaprobados.
  3. Selene después de cada cambio.
  4. Búsqueda de backdoors al insertar algo de la Toolbox.
- **Permisos:** cambiar `.claude/settings.json` lo decide el usuario. El cuaderno solo lo sugiere (inferencia).
- **Skins:** para el MVP basta con colores o accesorios simples. Las skins R15 con weight painting son trabajo de Fase 2, que coincide con H1.
- **Equipo de 3:** el reparto arte/mapa, lógica con IA y economía/testing es aplicable tal cual. Con 2 personas, la tercera función (economía/testing) se reparte (inferencia).

---

## Seguimiento F1 — Comandos de instalación, patrón de arranque y Knit (completa H-01, H-02, H-05, H-06)

### Respuesta
Las citas vuelven a usar el formato `[cite: N]`.

- **Instalación desde cero en PowerShell** (como la dio el cuaderno):
  ```powershell
  winget install -e --id Rojo.Rokit
  rokit init
  rokit add rojo-rbx/rojo@7.7.1
  rokit add UpliftGames/wally@0.3.2
  rokit add Kampfkarren/selene@0.27.1
  rokit add JohnnyMorganz/stylua@0.20.0
  rokit add JohnnyMorganz/luau-lsp@1.70.1
  rokit add lune-org/lune@0.11.0
  rokit install
  wally init
  wally install
  ```
  - ⚠ Las versiones **no coinciden con H2**: rojo 7.7.1 frente a 7.4.1, luau-lsp 1.70.1 frente a 1.30.0, y aquí se añade Lune. Antes de fijarlas, consultar las releases actuales.
  - ⚠ El nombre del paquete de Promise **cambia entre respuestas**: aquí `evaera/roblox-lua-promise@4.0.0`, en H1/H2 `evaera/promise@4.0.0`. Verificar en wally.run.
  - **No respondió:** `rokit --version`, `rokit trust`, `rojo init`, la instalación del plugin de Rojo en Studio, `rojo build -o` ni los errores típicos de Windows (PATH, reiniciar la terminal).
- **Configuración:**
  - **`.luaurc`:** `{"languageMode": "strict"}`.
  - **`default.project.json`:** igual que en H2, pero ahora con `$className` explícito en cada servicio (`ReplicatedStorage`, `ServerScriptService`, `StarterPlayer`, `StarterPlayerScripts`).
  - **Sourcemap:** ahora con `--include-non-scripts`:
    `rojo sourcemap default.project.json --output sourcemap.json --watch --include-non-scripts`
- **H-05 (patrón de arranque):**
  - **Por qué un único script de servidor:** Roblox no garantiza el orden en que se ejecutan muchos scripts sueltos. Por eso todo arranca desde **un solo script de servidor** en dos fases:
    - **Init:** cada servicio prepara su estado y **no llama a otros servicios**.
    - **Start:** se ejecuta cuando todos terminaron Init. Aquí se conectan eventos, bucles y llamadas entre módulos.
  - **Cargador `src/server/init.server.luau`:**
    1. Recorre `ServerScriptService.Server.Services` y hace `pcall(require, child)` de cada ModuleScript. Si alguno falla, lo avisa con `warn`.
    2. Llama a `service:Init()` en todos.
    3. Llama a `task.spawn(service.Start, service)` en todos.
    4. Reparte los eventos de jugador: `PlayerAdded` (incluidos los jugadores que ya estaban) y `PlayerRemoving` llaman a los métodos `OnPlayerAdded` y `OnPlayerRemoving` de cada servicio.
    - Tipo `GameService` con `Init`, `Start`, `OnPlayerAdded` y `OnPlayerRemoving`, todos opcionales.
    - Alternativa citada: un cargador ligero `kashtheking/init` (⚠ verificar que existe).
  - **Servicio de ejemplo:** `src/server/Services/CoinService.luau`, una tabla con `Init`, `Start`, `OnPlayerAdded` y `OnPlayerRemoving`.
  - **No dio** el árbol de controladores del cliente. Por analogía sería `src/client/init.client.luau` + `Controllers/` (inferencia).
- **H-06 (Knit):**
  - **Estado:** según las fuentes, **Knit está oficialmente deprecado por su creador, Sleitnick**.
  - **Críticas:**
    - `Knit.GetService("ShopService")`, por nombre en texto, rompe la inferencia de tipos y el autocompletado de luau-lsp, y oculta los errores de escritura hasta la ejecución.
    - Obliga a meter todo el juego dentro de su API.
    - Muchos lo usaban solo como cargador de Init/Start.
  - **Recomendación para principiantes con Claude Code:** **no usar Knit**. Usar ModuleScripts con `require()` directo, que dan tipos y autocompletado, más librerías sueltas de Wally:
    - Trove para limpieza.
    - Signal para eventos internos.
    - Promise para asincronía.
    - ProfileStore para datos.

### Implicaciones para "El Zombie"
- **Arquitectura decidida:** ModuleScripts propios sin Knit, con un bootstrapper Init/Start en el servidor (y su equivalente en el cliente).
  - Estructura: `src/server/init.server.luau` + `src/server/Services/*.luau`, donde van `InfectionService`, `RoundService` (el `RoundManager` de H4), `SkillService`, `DataService` y `ShopService`.
  - Va en el `CLAUDE.md` del repo.
- Inferencia propia:
  - Si el bootstrapper reparte `PlayerAdded`, `DataService` **no debe** conectar su propio `PlayerAdded` como en H5. Hay que elegir un solo mecanismo.
  - `Start` se lanza con `task.spawn`, así que un servicio no puede suponer que otro ya terminó su `Start`.
- **Comandos de instalación:** la secuencia `rokit init` → `rokit add …` → `rokit install` → `wally init` → `wally install` es la base de la Fase 1, pero las versiones deben salir de las releases actuales y no del cuaderno.

---

## Seguimiento F2 — Estados del jugador, inmovilización, forcejeo y Rojo + MCP (completa H-33, H-27)

### Respuesta
Las citas vuelven a usar el formato `[cite: N]`, con números de hasta 345. Todas las cifras del código son *(sin cita)*.

- **Máquina de estados:**
  - **Estados:**
    - **Libre**
    - **Agarrando** (zombie inmóvil mientras dura la conversión)
    - **Atrapado** (víctima: no se mueve ni usa habilidades, pero puede forcejear)
    - **Aturdido** (≈2,5 s, sin poder agarrar ni saltar)
    - **Inmune** (≈1,5–2 s tras ser rescatado)
    - **Zombie / Humano**, que es el rol base y va en `Player.Team`.

    No mencionó un estado Lobby ni dio una tabla de transiciones.
  - **Dónde se guarda el estado:**
    - La fuente de verdad es una tabla del servidor: `local playerStates: { [Player]: string } = {}`.
    - El servidor replica el estado con `character:SetAttribute("State", estado)`, **en el modelo del personaje** y no en el Player.
    - El cliente escucha con `character:GetAttributeChangedSignal("State")` para mostrar prompts y animaciones, sin necesitar remotes de consulta.
  - **Velocidad:** **no respondió** cómo evitar que sprint, stun y agarre se pisen al escribir `WalkSpeed`. El código sigue restaurando valores fijos (16 y 50).
- **Inmovilización:**
  - Por qué no basta con `WalkSpeed = 0`: la física del avatar la simula su propio cliente (propiedad de red). Un exploit puede restaurar la velocidad o saltar.
  - Recomienda **combinar tres medidas en el servidor**:
    1. `HumanoidRootPart.Anchored = true` en ambos personajes.
    2. Un `WeldConstraint` temporal entre los dos `HumanoidRootPart`, para que queden cara a cara.
    3. `WalkSpeed = 0` y `JumpPower = 0`.

    El weld se añade al Trove para que se destruya al limpiar.
- **Forcejeo y limpieza** (`src/server/Services/InfectionService.luau`, versión con tres remotes):
  - **Sesión compartida:** `currentGrabs[zombie]` y `currentGrabs[victim]` apuntan a la misma sesión `{Zombie, Victim, Trove, TimeRemaining, LastStruggleTime}`, y además se lleva una tabla `immunePlayers[victim] = os.clock() + 2.0`.
  - **`RequestGrab`:** agrega a las validaciones anteriores la inmunidad de la víctima y comprobar que ninguno de los dos esté ya en un agarre. Distancia ≤ **7,0** studs. Bloquea el movimiento, pone los estados `"Atrapado"` y `"Agarrando"` y crea el weld. Lanza la conversión con `task.delay(3)` y añade ese hilo al Trove (`trove:Add(thread)`).
  - **`RequestStruggle`:**
    - Solo la víctima puede enviarlo.
    - Rate limit de **0,25 s** entre pulsaciones.
    - Cada pulsación resta **0,25 s** a `TimeRemaining`. Al llegar a 0, la víctima se libera, recibe 2 s de inmunidad y se emite `"Broken"`.
  - **`RequestRescue`:** distancia ≤ **6,0** studs. Limpia el Trove, deja a la víctima en estado `"Inmune"` y al zombie en `"Aturdido"` con movimiento bloqueado. Con `task.delay(2.5)` lo vuelve a `"Libre"`, pero **solo si su estado sigue siendo `"Aturdido"`**: así el temporizador no pisa un estado que otro sistema haya cambiado.
  - **Muerte y desconexión:** se siguen detectando solo con `AncestryChanged` del Player, que llama a `trove:Clean()`. **No** usa `Humanoid.Died`.
  - **`SyncConversionState`:** ahora manda argumentos posicionales, `(action, zombie, victim, duration)`.
- **Barra y forcejeo en el cliente** (`src/client/Controllers/InfectionController.luau`):
  - Con `"Start"`: crea un `BillboardGui` sobre la cabeza (`Size` 4×0,6, `StudsOffset` 0, 2,5, 0 y `AlwaysOnTop`), con fondo oscuro y relleno rojo, y lo anima con un tween lineal.
  - Si la víctima es el jugador local, enlaza el forcejeo con `ContextActionService:BindAction("StruggleAction", fn, true, Enum.KeyCode.Space)`. El `true` **crea un botón táctil automático en móvil**, con el título "¡FORCEJEAR!".
  - Con cualquier otro mensaje (`Completed`, `Rescued`, `Broken`) destruye la barra y desenlaza la acción.
- **Rojo + MCP (respuesta clave a H-27):**
  - **Claude Code escribe solo en los archivos del disco (`src/**/*.luau`)**. Rojo los envía a Studio.
  - **No se debe usar `multi_edit` sobre scripts que controla Rojo**:
    - Rojo **sobrescribe** esos cambios con el contenido del disco en cuanto se guarda un archivo o se reconecta.
    - Además, esas ediciones se saltan Git, selene y stylua.
  - El MCP se usa **solo para inspeccionar y probar**:
    - `search_game_tree` e `inspect_instance` para comprobar instancias y atributos (p. ej. que el `State` pase a `"Atrapado"`).
    - `start_stop_play` y `get_console_output` para ejecutar la prueba y leer los errores.
    - `user_keyboard_input` para simular pulsaciones de Espacio y probar el forcejeo.
- **Plugin de Rojo:** **no respondió** cómo instalarlo en Studio.

### Implicaciones para "El Zombie"
- **Regla para el `CLAUDE.md`:** "edita solo en disco; usa MCP solo para inspeccionar y hacer playtests". Es la decisión de flujo más importante del lote.
- **Estructura base del sistema de agarre:**
  - Servidor: tabla de sesiones compartida por zombie y víctima, Trove por sesión, atributo `State` en el personaje y tres remotes de entrada (`RequestGrab`, `RequestStruggle`, `RequestRescue`) más uno de salida (`SyncConversionState`).
  - Cliente: `InfectionController` con `ContextActionService`, que funciona en PC y en móvil.
- **Inmovilización:** `Anchored` + weld + `WalkSpeed`/`JumpPower` en el servidor resuelve el problema de exploits de H4. Hay que probar en Local Server que no cause tirones visuales (inferencia).
- Inferencia propia: fallos que hay que pedir a Claude Code que corrija:
  - **Desconexión o muerte:** `AncestryChanged` limpia el Trove, pero **no** borra `currentGrabs` ni desancla al otro jugador, que quedaría congelado para siempre. Además falta `Humanoid.Died`.
  - **Zombie aturdido:** `RequestGrab` no comprueba que el zombie no esté `"Aturdido"`, así que podría agarrar estando aturdido.
  - **Forcejeo:** **no retrasa la barra**, porque la conversión sigue saliendo a los 3 s fijos. Con 4 pulsaciones/s la víctima llega a 0 justo al final. Hay que decidir el diseño: que el forcejeo alargue la conversión, o que sea una carrera contra ella.
  - **Inmunidad:** el estado `"Inmune"` nunca vuelve a `"Libre"`.
  - **Barra con varios agarres:** el cliente guarda una sola barra (`activeGui`), así que un `"Completed"` de otro agarre borra la barra equivocada. Hace falta una barra por víctima.
  - **Velocidad:** sigue sin haber un único dueño de `WalkSpeed`. Conviene un `MovementService` con modificadores (stun, sprint, agarre) que calcule la velocidad final.
- Las distancias cambiaron otra vez (7/6 aquí; 6,5/5,5 en H3/H4; 6/5 en el GDD). Deben ser constantes en un módulo `src/shared/Config` y ajustarse en los playtests (inferencia).

---

## Huecos y contradicciones

**Preguntas sin respuesta del cuaderno (buscar en documentación oficial u otras fuentes):**
- **H-34:** ruta de aprendizaje de Studio y Luau para principiantes (orden de temas, cursos, Creator Hub). Solo dio un cronograma de proyecto.
- **H-36:** herramientas gratuitas de **sonido, música y edición de video**. Sí nombró Blender, Photopea, F3X, Archimedes y Brushtool.
- **H-01/H-02:**
  - La **instalación del plugin de Rojo en Studio**, preguntada dos veces sin respuesta.
  - `rojo init`, `rojo build -o`, `rokit trust` y `rokit --version`.
  - Los errores típicos de PATH en Windows.
- **H-03:** `wally-package-types`, y si conviene versionar `.vscode/settings.json`.
- **H-07:** cuándo usar RemoteFunction o UnreliableRemoteEvent.
- **H-13:** speed hacks y noclip, más allá de anclar en el servidor durante el agarre.
- **H-33:**
  - `Touched` frente a `GetPartBoundsInRadius`.
  - Compensación de latencia explicada (solo hay márgenes de studs sin justificar).
  - Un único dueño de `WalkSpeed`.
- **H-40:** votación de mapa, carga y clonado desde `ServerStorage`, teletransporte y jugadores que entran a mitad de ronda.
- **H-41:** empujón con knockback (`ApplyImpulse` o `LinearVelocity`), trampas y aturdimiento como habilidad.
- **H-10/H-11:**
  - Diferencias entre ProfileStore y ProfileService.
  - Autoguardado y límites de DataStore.
- **H-24:** IDs de Developer Products por entorno y `rojo upload`.
- **H-26:** `.rbxm` frente a Packages de Roblox para los mapas.
- **H-21:** emulador de dispositivos, simulación de latencia y pruebas con amigos.
- **H-29:**
  - APIs deprecadas que suele usar la IA (`wait()`, `spawn()`, `delay()` frente a `task.*`).
  - Cómo revisar código siendo principiantes.
- **H-16:** importador 3D de Studio y moderación de assets.

**Contradicciones entre respuestas:**
- **Mapas `.rbxl` en Git:**
  - H1 y H2 ignoran todo `*.rbxl`.
  - H1b propone `assets/base.rbxl`.
  - H6 lo admite solo con **Git LFS**.
- **`*.lock` en `.gitignore`:** ignorarlo choca con el aviso del propio cuaderno de que **`wally.lock` debe versionarse**.
- **`.vscode/`:** se ignora en `.gitignore`, pero se recomienda compartir `.vscode/settings.json`.
- **Estructura de Rojo:** H1b mapea `ReplicatedStorage` directamente a `src/shared`. H2 y F1 usan la subcarpeta `ReplicatedStorage.Shared`, y el código usa `ReplicatedStorage.Shared.Network`.
- **Versiones de herramientas:**
  - H1 y H2: `rojo@7.4.1` y `luau-lsp@1.30.0`.
  - F1: `rojo@7.7.1`, `luau-lsp@1.70.1` y `lune@0.11.0`.
- **Paquete de Promise en Wally:** `evaera/promise@4.0.0` (H1/H2) frente a `evaera/roblox-lua-promise@4.0.0` (F1).
- **Distancias de agarre y rescate:** 6/5 studs (GDD y matriz de H3), 6,5/5,5 (código de H3 y H4) y 7/6 (F2).
- **Inmunidad tras el rescate:** 1,5 s (GDD) frente a 2,0 s (F2).
- **Inmovilización:** solo `WalkSpeed`/`JumpPower` (H3, H4) frente a `Anchored` + `WeldConstraint` (F2). F2 explica por qué lo primero no basta.
- **Arranque:** `DataService` conecta su propio `PlayerAdded` (H5), mientras que el bootstrapper de F1 reparte `OnPlayerAdded` a todos los servicios.

**Datos dudosos o posiblemente inventados (verificar antes de usar):**
- **Instalación de Rokit:** `winget install -e --id Rojo.Rokit` y la URL del script `install.ps1`.
- **Configuración:**
  - Valor `"Plugin"` de `luau-lsp.types.robloxSecurityLevel`.
  - Nombre y versión `mad-studio/profilestore@1.0.0` en Wally.
- **Herramientas mencionadas:**
  - "ProfileStore2" con LeanPromise.
  - El cargador `kashtheking/init`.
  - La acción `rojo-rbx/setup-rokit@v2`.
  - La CLI `rbxoc`.
  - El paquete MCP comunitario `@chrrxs/robloxstudio-mcp`.
- **Código con errores:**
  - **API mezclada en H5:** `ProfileStore.New` con `LoadProfileAsync` (función de ProfileService), cuando en ProfileStore sería `StartSessionAsync`.
  - **`ProcessReceipt` (H5):** claves de `PRODUCT_REWARDS` vacías, y entrega aunque falle `GetAsync`.
- **Afirmaciones de H6:**
  - Que "Local Server emula la latencia de red".
  - Que `lune run tools/test src` funciona sin escribir antes el runner, con una sintaxis que no es la de TestEZ.
- **Límites y escalas de Blender (H7):**
  - Texturas de 1024×1024 como máximo.
  - 10.000–20.000 triángulos por personaje.
  - FBX "con escala 0.01".
- **Origen de las citas:** desde H4, las citas salieron como `[cite: N]` con números de hasta 345. Indica que la respuesta copia un informe generado por IA que está entre las fuentes, no documentación primaria. Las cifras de juego (120 s de ronda, 15 s de lobby, stun de 2,5 s, sprint 24/3 s/12 s, precios de skins, +10/+5 monedas) son **propuestas del modelo, no datos**.
