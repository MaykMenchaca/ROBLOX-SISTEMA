Versión 1 · verificado el 2026-12-03 · subfase 1.2

# Entorno de desarrollo de "Atrapa al Humano"

Datos verificados en fuentes oficiales. Todas las consultas son del **2026-12-03**. Lo que no se pudo confirmar va marcado *(sin verificar)* y no debe usarse en pasos de instalación. Las versiones de `docs/investigacion/` eran hipótesis: **esta página manda sobre ellas**.

## 1. Versiones actuales (última release estable)

| Herramienta | Versión | Release (GitHub) | Fecha | Línea para `rokit.toml` |
|---|---|---|---|---|
| Rokit | 1.2.0 | [v1.2.0](https://github.com/rojo-rbx/rokit/releases/tag/v1.2.0) | 2025-09-30 | (no va en el archivo: es el instalador) |
| Rojo | 7.7.1 | [v7.7.1](https://github.com/rojo-rbx/rojo/releases/tag/v7.7.1) | 2026-10-02 | `rojo = "rojo-rbx/rojo@7.7.1"` |
| Wally | 0.3.2 | [v0.3.2](https://github.com/UpliftGames/wally/releases/tag/v0.3.2) | 2023-06-05 | `wally = "UpliftGames/wally@0.3.2"` |
| Selene | 0.33.0 | [0.33.0](https://github.com/Kampfkarren/selene/releases/tag/0.33.0) | 2026-11-30 | `selene = "Kampfkarren/selene@0.33.0"` |
| StyLua | 2.6.0 | [v2.6.0](https://github.com/JohnnyMorganz/StyLua/releases/tag/v2.6.0) | 2026-10-10 | `stylua = "JohnnyMorganz/stylua@2.6.0"` |
| luau-lsp | 1.70.1 | [1.70.1](https://github.com/JohnnyMorganz/luau-lsp/releases/tag/1.70.1) | 2026-09-27 | `luau-lsp = "JohnnyMorganz/luau-lsp@1.70.1"` |
| Lune | 0.11.2 | [v0.11.2](https://github.com/lune-org/lune/releases/tag/v0.11.2) | 2026-11-30 | `lune = "lune-org/lune@0.11.2"` |

Fuente: API pública de releases de cada repositorio (`/releases/latest`), consultada el 2026-12-03. Formato `nombre = "dueño/repo@versión"` (versión **sin** la "v"): ejemplo oficial `rojo-rbx/rojo@7.7.1` en [Creator Hub: Rojo](https://create.roblox.com/docs/en-us/projects/rojo). Detalles: en `rokit.toml` los nombres van bajo `[tools]` *(estructura de la tabla `[tools]` tomada de la investigación previa; `rokit add` la escribe sola, así que no la edites a mano)*. Wally lleva 3 años sin release nueva: es normal, sigue siendo la última estable.

Nota: `rokit add rojo-rbx/rojo@7.7.1` (con versión) instala esa versión; sin versión instala la última no-prerelease ([add.rs](https://raw.githubusercontent.com/rojo-rbx/rokit/main/src/cli/add.rs)).

## 2. Instalación en Windows

**Instalar Rokit** (fuente: [README de Rokit](https://github.com/rojo-rbx/rokit#installation)):
1. Opción recomendada, PowerShell: `Invoke-RestMethod https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.ps1 | Invoke-Expression`. **El script existe** en el README oficial.
2. Opción manual: bajar `rokit.exe` de la [última release](https://github.com/rojo-rbx/rokit/releases/latest) y abrirlo con doble clic. Desde una terminal se usa `rokit.exe self-install`.
3. **winget:** el paquete `Rojo.Rokit` **existe** en el repositorio oficial de Microsoft ([winget-pkgs, carpeta Rojo/Rokit](https://github.com/microsoft/winget-pkgs/tree/master/manifests/r/Rojo/Rokit), versión 1.2.0), pero el README de Rokit **no lo menciona**. Es válido: `winget install -e --id Rojo.Rokit`; la vía del script es la que documenta el proyecto.

**Comandos** (README de Rokit y su código fuente en [src/cli](https://github.com/rojo-rbx/rokit/tree/main/src/cli)):
- `rokit init`: crea el archivo de herramientas del proyecto en la carpeta actual.
- `rokit add dueño/repo@versión`: agrega **y** instala una herramienta (se niega si no hay `rokit.toml`; con `--global` la agrega para todo el equipo/PC).
- `rokit install`: instala todo lo que lista el proyecto.
- `rokit update`, `rokit list`, `rokit self-install`: existen.
- `rokit trust dueño/repo`: **existe** ([trust.rs](https://raw.githubusercontent.com/rojo-rbx/rokit/main/src/cli/trust.rs)): marca herramientas como de confianza. Al hacer `rokit add` de una herramienta nueva, Rokit pregunta si confías en ella; contestar que no cancela la instalación. `--force` salta la pregunta.
- `rokit --help` da la lista completa.

**Errores típicos de PATH:** el README de Rokit **no los documenta** *(sin verificar)*. Regla práctica no oficial: tras instalar, cierra y abre la terminal; si `rokit` no se reconoce, avisa al equipo.

**Otros comandos verificados:**
- `rojo init <nombre>`, `rojo build -o <archivo>.rbxl`, `rojo serve` ([Creator Hub](https://create.roblox.com/docs/en-us/projects/rojo)).
- `wally init` ("Create a new, empty package") y `wally install` ([README de Wally](https://raw.githubusercontent.com/UpliftGames/wally/main/README.md)). Wally recomienda Rokit (`rokit add wally`).
- `rokit --version`: *(sin verificar en documentación; `rokit --help` sí está documentado)*.

## 3. Plugin de Rojo en Studio

Tres vías oficiales ([rojo.space: instalación](https://rojo.space/docs/v7/getting-started/installation/) y [Creator Hub](https://create.roblox.com/docs/en-us/projects/rojo)):
1. **Recomendada:** `rojo plugin install` (instala o actualiza el plugin; requiere Rojo ya instalado).
2. Creator Store / roblox.com: <https://www.roblox.com/library/13916111004/Rojo> (plugin de Rojo 7), botón **Install**.
3. Descargar el `.rbxm` de las [releases de Rojo](https://github.com/rojo-rbx/rojo/releases) y ponerlo en la carpeta de plugins de Studio (Plugins → *Plugins Folder*).

El plugin es por versión mayor: usa el de Rojo **7**. Para conectar: `rojo serve` en la terminal y, en Studio, abrir el plugin de Rojo y pulsar conectar ([Creator Hub](https://create.roblox.com/docs/en-us/projects/rojo)). El puerto 34872 de la investigación previa: *(sin verificar)*.

**Importante (regla del proyecto):** conectar Rojo solo en una copia local, nunca en el lugar compartido de Team Create.

## 4. Paquetes de Wally

Versiones leídas de la API del registro (`api.wally.run/v1/package-metadata/…`), 2026-12-03. Buscador: <https://wally.run>.

| Paquete | Línea de `wally.toml` | Notas |
|---|---|---|
| Trove | `Trove = "sleitnick/trove@1.8.0"` | Última 1.8.0. |
| Signal | `Signal = "sleitnick/signal@2.0.3"` | Última 2.0.3, realm `shared`. Es el de sleitnick (autor de Trove). *Cuál es "el más usado"*: *(sin verificar)*, el registro no muestra descargas. |
| Promise | `Promise = "evaera/promise@4.0.0"` | **Nombre correcto: `evaera/promise`.** El repo se llama `roblox-lua-promise`, pero el paquete de Wally es `evaera/promise` ([wally.toml del repo](https://raw.githubusercontent.com/evaera/roblox-lua-promise/master/wally.toml): `name = "evaera/promise"`, versión 4.0.0). `evaera/roblox-lua-promise` no se pudo consultar (error 500) *(sin verificar)*; no usarlo. |
| ProfileStore | `ProfileStore = "lm-loleris/profilestore@1.0.3"` en `[server-dependencies]` | Ver abajo. |

**ProfileStore:** `mad-studio/profilestore` **no apareció** en el registro; ese nombre de la investigación previa es inválido. El `wally.toml` del [repositorio oficial de MadStudio](https://github.com/MadStudioRoblox/ProfileStore) declara `lm-loleris/profilestore` versión 1.0.3, realm `server`. El registro tiene decenas de copias ("forks") de terceros: **usa solo `lm-loleris/profilestore`**. Alternativa oficial: copiar el ModuleScript desde la [Creator Store](https://create.roblox.com/store/asset/109379033046155/ProfileStore). Documentación: <https://madstudioroblox.github.io/ProfileStore/>. Último commit del repo: 2025-07-31. Licencia Apache-2.0. Que el autor del repositorio y el dueño del scope `lm-loleris` sean la misma persona: la coincidencia de nombre lo sugiere, pero la página no lo afirma *(sin verificar)*.

## 5. Configuración que choca en la investigación

- **¿`wally.lock` se versiona?** Sí. El README de Wally dice que el lockfile asegura "que todos reciban la misma versión de cada paquete" (no da la orden literal de subirlo a Git; la conclusión es directa de ese propósito). No ignores `*.lock`; ignora `Packages/` y `ServerPackages/`. Fuente: [README de Wally](https://raw.githubusercontent.com/UpliftGames/wally/main/README.md).
- **`.vscode/settings.json`:** versionarlo es una decisión del equipo (la investigación previa lo sugería como inferencia). No hay regla oficial. `luau-lsp.types.robloxSecurityLevel` acepta **`None`, `LocalUserSecurity`, `PluginSecurity`, `RobloxScriptSecurity`**; el valor por defecto es `PluginSecurity`. **`"Plugin"` es inválido.** Fuente: [package.json de luau-lsp](https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/editors/code/package.json).
- **Sourcemap:** luau-lsp trae `luau-lsp.sourcemap.autogenerate = true` por defecto (ejecuta `rojo sourcemap` solo), con `sourcemapFile = "sourcemap.json"`, `rojoProjectFile = "default.project.json"` e `includeNonScripts = true`. O sea, **no hace falta una terminal aparte** con `--watch` si usas la extensión. Misma fuente.
- **`wally-package-types`:** herramienta de [JohnnyMorganz](https://github.com/JohnnyMorganz/wally-package-types) (release v1.7.0, 2026-09-24) que arregla que los paquetes de Wally no reexportan sus tipos; se ejecuta sobre `Packages/` con un sourcemap. **¿Hace falta?** *(sin verificar)*: la página no dice si Wally ya lo resuelve. No es necesaria para empezar; se puede añadir si aparecen errores de tipos con Trove/Signal. No agregar a la 1.3.
- **`selene.toml`:** `std = "roblox"` es correcto ([guía de Selene para Roblox](https://raw.githubusercontent.com/Kampfkarren/selene/main/docs/src/roblox.md)). Selene genera la librería sola la primera vez y la refresca cada 6 horas; `selene update-roblox-std` fuerza la actualización; `roblox-std-source = "pinned"` la fija sin internet. El archivo va en la carpeta donde ejecutas selene ([configuración](https://raw.githubusercontent.com/Kampfkarren/selene/main/docs/src/usage/configuration.md)). Con TestEZ sería `std = "roblox+testez"` (no lo usaremos).

## 6. Runner de pruebas fuera de Studio

| Opción | Qué es | Estado verificado |
|---|---|---|
| **Lune + frktest** | Lune ([docs](https://lune-org.github.io/docs)) ejecuta Luau fuera de Roblox con `lune run nombre` ([uso](https://lune-org.github.io/docs/getting-started/2-command-line-usage/)). [frktest](https://github.com/itsfrank/frktest) es un marco de pruebas sencillo, MIT, que se corre con `lune run _run.luau`. | frktest es pequeño (14 estrellas, versión 0.0.2) pero activo. Solo prueba lógica pura: **Lune no tiene `Workspace` ni 3D**, ni recrea toda la API de Roblox ([DevForum](https://devforum.roblox.com/t/run-roblox-code-without-studio-for-unit-and-other-testing/3215695)). |
| Jest-Lua | Port de Jest ([repo](https://github.com/jsdotlua/jest-lua), docs: <https://jsdotlua.github.io/jest-lua/>). Paquete Wally `jsdotlua/jest-globals`. | "Solo puede correr dentro de Roblox" según su README; no documenta cómo ejecutarlo. Más pesado para principiantes. |
| TestEZ | Marco clásico de Roblox. | **Archivado** el 2024-09-14, solo lectura ([repo](https://github.com/Roblox/testez)). No usar. |

**Recomendación: Lune + frktest**, para la lógica pura (reglas de agarre, tiempos, cálculos de rondas), porque corre en segundos desde la terminal, sin abrir Studio, y es lo bastante simple para aprender. Las pruebas con personajes reales se hacen a mano en Studio. Pendiente: comando exacto de `lune` para una carpeta de pruebas *(sin verificar)*; la 1.3 solo instala `lune`. La afirmación de H6 de que `lune run tools/test src` funciona sin escribir el runner es falsa: hay que escribir el archivo de entrada.

## 7. Herramientas gratuitas (H-36)

Audio en Roblox ([reglas oficiales](https://create.roblox.com/docs/en-us/audio/assets)): formatos mp3/ogg/wav/flac, máx. 20 MB y 7 minutos, 48 kHz o menos; hay que tener los derechos legales; 100 subidas gratis cada 30 días sin verificar identidad, 2.000 con ID verificado; el audio pasa moderación. Creator Store ofrece audio gratuito (+100.000 efectos y pistas) ([Creator Hub: audio](https://create.roblox.com/docs/en-us/audio)).

| Categoría | Herramienta | Licencia / precio | Windows |
|---|---|---|---|
| Efectos de sonido | [jsfxr](https://sfxr.me/) (en el navegador) | Gratis, uso comercial libre, exporta WAV (MP3/OGG es de pago) | Sí (navegador) |
| Efectos / edición de audio | [Audacity](https://www.audacityteam.org/) 4.0.2 | Gratis, GPLv3 | Sí |
| Música | [LMMS](https://lmms.io/) | Gratis, GPL-2.0 | Sí |
| Música / efectos listos | Creator Store: audio gratuito (enlace arriba) | Gratis, usable en Roblox; **no para TikTok** *(sin verificar)* | Sí (web) |
| Video TikTok | [DaVinci Resolve](https://www.blackmagicdesign.com/products/davinciresolve) | Versión gratis hasta 4K UHD/60 fps; Studio $295 | Sí |
| Video TikTok | [Clipchamp](https://clipchamp.com/en/pricing/) | Plan gratis: exporta hasta 1080p sin marca de agua si no usas material premium (según [Microsoft](https://support.microsoft.com/en-us/clipchamp/what-clipchamp-products-are-there-and-what-s-their-cost), página con ~2 años: confirmar) | Sí (viene en Windows 11) |
| Video TikTok | [CapCut](https://www.capcut.com/) | "Prueba gratis"; planes, marca de agua y límites: *(sin verificar)* | Versión de escritorio *(Windows sin verificar)* |

Modelado: **Blender 5.3** (gratis), usado para las skins con los pasos de [SKINS.md](SKINS.md). Los programas de [SKINS-DESDE-DIBUJO.md](SKINS-DESDE-DIBUJO.md) y la skill `cabellos-ugc` piden además Python con `numpy` y `Pillow`. Photopea y otros editores de texturas: *(sin verificar)*.

## 8. Ruta de aprendizaje corta (H-34)

Orden sugerido (todo en Creator Hub, la ruta completa la hace la subfase 1.1):
1. [Instalar Roblox Studio](https://create.roblox.com/docs/en-us/studio/setup) (Windows 10 o 11; 3 GB de RAM mínimo, 8 GB recomendado).
2. [Intro to coding](https://create.roblox.com/docs/tutorials/curriculums/coding) (nunca programaste).
3. [Coding fundamentals](https://create.roblox.com/docs/en-us/tutorials/fundamentals/coding-1/coding-fundamentals): 6 cursos (variables, funciones y eventos, condicionales, bucles, diccionarios y arreglos, organizar código).
4. [Core curriculum](https://create.roblox.com/docs/en-us/tutorials/curriculums/core): 10 lecciones, tu primer juego (monedas, peligros, botón de mejora).
5. [Luau](https://create.roblox.com/docs/en-us/scripting/luau): referencia del lenguaje (tablas, funciones, tipos).
6. [Client-server runtime](https://create.roblox.com/docs/en-us/projects/client-server): el servidor manda; recomienda probar con 50–150 ms de latencia simulada.
7. [Remote events](https://create.roblox.com/docs/en-us/scripting/events/remote): comunicar cliente y servidor; el servidor valida.
8. [Gameplay scripting curriculum](https://create.roblox.com/docs/en-us/tutorials/curriculums/gameplay-scripting): equipos, rondas, detección de golpes.

Duración de los cursos: las páginas no la indican *(sin verificar)*; con menos de 5 h/semana, planifica por lecciones, no por fechas.

## 9. Contradicciones resueltas

| Contradicción | Qué es verdad | Fuente |
|---|---|---|
| Versiones: rojo 7.4.1 vs 7.7.1; luau-lsp 1.30.0 vs 1.70.1 | Las actuales son las de la sección 1 (selene 0.33.0 y stylua 2.6.0 también subieron; las del cuaderno eran viejas). Atención: StyLua pasó a 2.x, así que su `stylua.toml` conviene revisarlo contra su doc *(sin verificar)*. | Releases de GitHub |
| Promise: `evaera/promise` vs `evaera/roblox-lua-promise` | `evaera/promise@4.0.0` | [wally.toml del repo](https://raw.githubusercontent.com/evaera/roblox-lua-promise/master/wally.toml) |
| `*.lock` en `.gitignore` | No ignorarlo; `wally.lock` se versiona | [README de Wally](https://raw.githubusercontent.com/UpliftGames/wally/main/README.md) |
| `.vscode/` ignorado vs compartido | Decisión del equipo; no hay regla oficial. `"Plugin"` es inválido, usar `PluginSecurity` | [luau-lsp](https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/editors/code/package.json) |
| `install.ps1` / `winget Rojo.Rokit` | Ambos existen; el script lo documenta el README, winget solo está en winget-pkgs | Sección 2 |
| `mad-studio/profilestore@1.0.0` | No existe. Usar `lm-loleris/profilestore@1.0.3` | Sección 4 |
| `rojo-rbx/setup-rokit@v2` | **No existe** (404). Hay acciones de terceros, p. ej. [CompeyDev/setup-rokit](https://github.com/CompeyDev/setup-rokit) (v0.2.1 en sus ejemplos). No hace falta hasta que haya CI. | GitHub |
| `rbxoc` | No se encontró ninguna herramienta con ese nombre; lo más parecido es `rbxcloud` (CLI de Open Cloud). Descartar. | Búsqueda web |
| "ProfileStore2", `kashtheking/init`, `@chrrxs/robloxstudio-mcp` | *(sin verificar)*; no usar. | (no investigado) |
| Puerto 34872 / `rojo sourcemap --watch` | Puerto: *(sin verificar)*. Sourcemap: luau-lsp lo autogenera. | Sección 5 |

Aviso de seguridad: ninguna página consultada contenía instrucciones dirigidas a mí.

## 10. Instalación paso a paso (probada el 2026-12-03 en Windows 11)

Estos pasos se usaron en la subfase 1.3. El repo ya trae `rokit.toml`, `wally.toml`, `selene.toml`, `stylua.toml`, `.luaurc` y `.vscode/`.

1. **Instalar Rokit con winget** (en PowerShell):
   ```powershell
   winget install -e --id Rojo.Rokit
   ```
   winget lo deja en su carpeta de paquetes. Después corre una vez `rokit self-install` (si `rokit` no se reconoce, búscalo en `%LOCALAPPDATA%\Microsoft\WinGet\Packages\Rojo.Rokit_…\rokit.exe` y corre ese). Eso crea `%USERPROFILE%\.rokit\bin` y lo agrega al PATH. **Cierra y abre la terminal** (y VS Code).
2. **En la carpeta del repo, instalar las herramientas del proyecto:**
   ```powershell
   rokit install
   ```
   La primera vez Rokit pregunta si confías en cada herramienta: contesta que sí (son las de la sección 1).
3. **Descargar los paquetes de Wally:** `wally install`. Baja Trove y, desde la subfase 4.4, también ProfileStore. Crea `Packages/` y `ServerPackages/` (no se suben a Git; `wally.lock` sí). **Desde la 4.4 hace falta correr `wally install`** después de cada cambio de `wally.toml` o de traer código nuevo.
   - Estado: la 4.4 y las monedas de la 4.5 **no se han probado todavía en Studio**. El guion está en [docs/pruebas/4.4-guion.md](pruebas/4.4-guion.md).
   - En Studio sin acceso a las APIs de Roblox los datos no se guardan: ProfileStore entra en modo de prueba (`mock=true`) y las monedas viven solo en esa sesión.
4. **Instalar el plugin de Rojo en Studio:** `rojo plugin install`. Reinicia Studio si estaba abierto.
5. **Comprobar que todo funciona:**
   ```powershell
   stylua --check src
   selene src
   rojo build -o build/test.rbxl
   ```
6. **VS Code:** al abrir el repo, acepta instalar las extensiones recomendadas (luau-lsp, StyLua, Selene). luau-lsp descarga solo los tipos de Roblox y genera `sourcemap.json`.

**Para programar** (cada sesión): abre tu **copia local** de Studio (un archivo `.rbxl`, nunca el lugar de Team Create), corre `rojo serve` en la terminal y en Studio pulsa **Rojo → Connect**.

## 11. Lugares en Roblox (subfase 1.6, en curso)

Los IDs no son secretos. Creado el 2026-12-06.

| Lugar | Dueño | Universe ID | Place ID | Notas |
|---|---|---|---|---|
| **El Zombie [DEV]** | cuenta de MaykMenchaca | 10782036987 | 86757875111416 | Privado (solo dueño y colaboradores). **Team Create activo**. Intercambio de datos con Roblox apagado. Copia local de origen: `ElZombie-equipo.rbxl`. |
| Producción | *(pendiente, N1)* | — | — | Se reserva sin publicar. |

**Cómo jugar con otra persona:** agrégala en **Archivo → Configuración de experiencia → Permisos** con permiso de editar; ella abre **El Zombie [DEV]** desde su Studio y uno de los dos usa **Prueba → Prueba de equipo**.

**Reglas:**
- **Nunca conectes Rojo** a El Zombie [DEV]: es un lugar de Team Create y Rojo borraría lo que no esté en tu disco. Se programa en la copia local (`ElZombie-pruebas.rbxl`) con Rojo.
- Para llevar código nuevo a DEV, sigue la guía de abajo: se inserta un archivo con el código, nunca con Rojo.
- Falta de la 1.6: activar *Enable Studio Access to API Services* en DEV y reservar la experiencia de producción.

### Probar solo, con jugadores de prueba (Studio)

Una ronda necesita al menos 2 jugadores. Para probar sin amigos, Studio crea jugadores de prueba: cada uno abre su propia ventana y tú los manejas a todos. Esto solo funciona dentro de Studio, no entrando por el enlace.

1. Abre tu copia local `ElZombie-pruebas.rbxl`.
2. En la barra de arriba, en el menú de prueba, elige **Servidor y clientes** (en inglés, *Server & Clients*). Pon **2** jugadores en la casilla de al lado y pulsa ▶.
3. Se abren 3 ventanas: el **Servidor** y los jugadores `Player1` y `Player2`.
4. **Para ser siempre zombie:** en la ventana del **Servidor**, escribe esto en la barra de comandos de abajo y pulsa Enter:
   ```lua
   game.ServerStorage.DevCommands:Invoke("zombie", "Player1")
   ```
   Desde la **siguiente** ronda, `Player1` empieza siempre como zombie (con pocos jugadores hay 1 solo zombie, así que los demás son humanos). Para volver al sorteo normal: `game.ServerStorage.DevCommands:Invoke("zombie", "off")`.
5. Para terminar, pulsa el botón rojo ■ de la ventana principal.

### Pasar el código de `main` a El Zombie [DEV]

Hazlo después de fusionar un PR con código, para que el equipo lo pruebe junto en DEV. Toma unos 5 minutos. También se lo puedes pedir a Claude («pasa el código a DEV»): lo hace por el MCP de Studio y corre las pruebas.

1. **Trae lo último de `main`** (en la terminal, dentro del repo):
   ```powershell
   git switch main
   git pull
   ```
2. **Crea el archivo con el código.** Queda en `build/ElZombieCodigo.rbxm`; esa carpeta no se sube a Git.
   ```powershell
   rojo build scripts/dev/codigo.project.json -o build/ElZombieCodigo.rbxm
   ```
3. **Abre El Zombie [DEV]** en Studio y **guarda un respaldo** con **Archivo → Guardar en Roblox** (*File → Save to Roblox*). Si algo sale mal, puedes volver a esa versión desde el historial de versiones.
4. **Inserta el archivo:** en el Explorador, clic derecho en **ServerStorage** → **Insertar desde archivo…** (en inglés, *Insert from File…*) → elige `build/ElZombieCodigo.rbxm`. Aparece una carpeta `ElZombieCodigo` con 5 cosas dentro. En ServerStorage los scripts no corren, así que ahí no hacen nada todavía.
5. **Cambia las carpetas viejas por las nuevas.** Para cada una, borra la vieja y arrastra la nueva desde `ElZombieCodigo`:

   | Nueva (dentro de `ElZombieCodigo`) | Va en | Borra antes la vieja |
   |---|---|---|
   | `Shared` | ReplicatedStorage | `ReplicatedStorage.Shared` |
   | `Packages` | ReplicatedStorage | `ReplicatedStorage.Packages` |
   | `Server` | ServerScriptService | `ServerScriptService.Server` |
   | `ServerPackages` | ServerScriptService | `ServerScriptService.ServerPackages` (no existe antes: no borres nada) |
   | `Client` | StarterPlayer → StarterPlayerScripts | `StarterPlayerScripts.Client` |

   Al final, borra la carpeta `ElZombieCodigo`, que ya quedó vacía. **No toques el Workspace ni el mapa.**
6. **Prueba:** pulsa **Probar**. En la Salida deben aparecer `[Atrapa al Humano] servidor iniciado` y `[Atrapa al Humano] cliente iniciado`, sin errores rojos nuevos. El error `ContentId 203785492` es del mapa y ya existía. Detén la prueba.
7. **Guarda** con **Archivo → Guardar en Roblox** y avisa al equipo: quien tenga DEV abierto debe cerrarlo y volver a abrirlo.
