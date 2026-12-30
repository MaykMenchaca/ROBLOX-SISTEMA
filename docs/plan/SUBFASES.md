# Subfases del proyecto — fuente de verdad

Este archivo define las **82 subfases** de "Atrapa al Humano" y es de donde salen los issues del [tablero](https://github.com/users/MaykMenchaca/projects/1).
- Para crear o completar issues: `/orquestador tablero` (o `bash scripts/tablero/crear-issues.sh`). El script **no borra ni reescribe** nada: solo crea lo que falta y completa etiquetas, milestone y tablero.
- Si cambias una subfase, hazlo por PR como cualquier cambio. El resumen por fase está en [../PLAN.md](../PLAN.md).

## Formato de cada sección (no cambies los nombres de los campos)

```markdown
### X.Y · Título corto
- **Fase:** X
- **Tipo:** código | código-pequeño | diseño | investigación | mapa | playtest | aprender | personas
- **Etiquetas:** tarea, <área>
- **Área:** Producción | Programación | Mundo y arte | Pruebas y comunidad | Todos
- **Semanas:** S# (fechas)
- **Depende de:** X.Y, X.Y | —
- **Decisión pendiente:** P# / N# | —
- **Agentes:** …
- **Skills:** …
- **Issue:** #N   ← vacío = el script lo crea
```
Después van **Objetivo**, **Entregables** y **Criterio de salida** (casillas).

**Tipo → ruta del orquestador:** `código` = compuertas 1 y 2 + implementación con revisión; `código-pequeño` = compuertas juntas; `diseño` = propuesta → decisión del equipo; `investigación` = investigador; `mapa` = layout → personas construyen → auditoría; `playtest` = guion → personas juegan → resultados; `aprender` = tutor; `personas` = guía y lo hace una persona. Detalle en [`.claude/skills/orquestador/references/rutas.md`](../../.claude/skills/orquestador/references/rutas.md).

**Ruta de código** (abreviada en las secciones): arquitecto (opus) → programador-luau (sonnet) → roblox-dev:roblox-reviewer (sonnet; opus en la revisión final) → probador (sonnet).

## Calendario

**Las semanas desde la 4.10 son *(propuesta)* del plan v4** (26 dic 2026): se mueven si una condición de salida no se cumple.

S1 = semana del 30 nov 2026; cada semana suma 7 días. Referencias: S3 = 14 dic · S8 = 18 ene · S12 = 15 feb · S17 = 22 mar · S22 = 26 abr · S27 = 31 may · S31 = 28 jun 2027.
Las fiestas de diciembre caen en la Fase 1: ritmo más lento esperado.

## Decisiones que bloquean subfases

| Código | Decisión | Se decide en | Bloquea |
|---|---|---|---|
| P1 | Nombre: *Atrapa al Humano* ([D-23](../DECISIONES.md)); falta confirmar el de inglés | 4.10 | 4.10 |
| P2 | Duración del agarre y efecto del forcejeo | 0.7 o 3.1 | 3.3 |
| P3 | ¿Los convertidos son más lentos? | 3.1 | 3.2 |
| P4 | Pistola de agua, empujador o ambos | 4.1 | 4.7, 4.8 |
| P5 | ¿Estampida entra al MVP? | 0.7 o 4.1 | 5.2, 5.3 |
| P6 | ¿Cajas con rareza o solo compra directa? | 5.1 | 5.4 |
| P7 | ¿Vender monedas por Robux? | 5.1 | 5.4 |
| P8 | Inmunidad tras el rescate: 1.5 o 2 s | 3.1 | 3.4 |
| P9 | Zombies iniciales según el número de jugadores | 2.1 | 2.2 |
| N1 | Dueño de la experiencia (cuenta o grupo) y quién cobra DevEx (13+, identidad verificada) | 0.7 | 1.6, 5.4 |
| N2 | Cómo pasa el mapa del lugar de construcción al de pruebas (Package, `.rbxm` o LFS) | 2.1 | entregas de 2.4, 4.2, 5.3 |

---

## Fase 0 — Arranque

### 0.1 · Llamada de arranque del equipo
- **Fase:** 0
- **Tipo:** personas
- **Etiquetas:** tarea, docs
- **Área:** Producción
- **Semanas:** S1 (30 nov – 6 dic 2026)
- **Depende de:** —
- **Decisión pendiente:** —
- **Agentes:** tutor (agenda y explicaciones)
- **Skills:** —
- **Issue:** #1

**Objetivo:** presentar la idea y la forma de trabajo, repartir áreas y fijar la llamada semanal.

**Entregables:**
- Áreas repartidas (tabla de roles de `docs/PLAN.md`)
- Lluvia de ideas en `docs/IDEAS.md`
- Día y hora de la llamada semanal

**Criterio de salida:**
- [ ] Cada persona sabe su área y su primera tarea
- [ ] Día de la llamada semanal acordado

### 0.2 · Cuentas: GitHub, Roblox y Claude
- **Fase:** 0
- **Tipo:** personas
- **Etiquetas:** tarea
- **Área:** Todos
- **Semanas:** S1 (30 nov – 6 dic 2026)
- **Depende de:** —
- **Decisión pendiente:** —
- **Agentes:** tutor (guía paso a paso)
- **Skills:** —
- **Issue:** #2

**Objetivo:** que cada persona tenga sus cuentas listas.

**Entregables:**
- Cuenta de GitHub por persona
- Cuenta de Roblox con correo verificado
- Cuenta de Claude con Claude Code (opcional para empezar)

**Criterio de salida:**
- [ ] Las 3 personas tienen GitHub y Roblox verificados

### 0.3 · Instalar programas y clonar el repositorio
- **Fase:** 0
- **Tipo:** personas
- **Etiquetas:** tarea
- **Área:** Todos
- **Semanas:** S1 (30 nov – 6 dic 2026)
- **Depende de:** 0.2
- **Decisión pendiente:** —
- **Agentes:** tutor
- **Skills:** —
- **Issue:** #3

**Objetivo:** que cada persona abra el repo con Claude y tenga los plugins del proyecto.

**Entregables:**
- Git, Roblox Studio y la app de Claude instalados (README, pasos 2–5)
- Repo clonado y abierto en Claude, plugins aceptados

**Criterio de salida:**
- [ ] Cada persona abrió el repo en Claude y ve `/orquestador` en el menú `/`

### 0.4 · Primer PR de cada persona
- **Fase:** 0
- **Tipo:** aprender
- **Etiquetas:** tarea, docs
- **Área:** Todos
- **Semanas:** S1–S2 (30 nov – 13 dic 2026)
- **Depende de:** 0.3, 0.5
- **Decisión pendiente:** —
- **Agentes:** tutor (`/orquestador aprender git`)
- **Skills:** —
- **Issue:** #4

**Objetivo:** practicar el flujo de CONTRIBUTING.md agregándose a la tabla de roles.

**Entregables:**
- Un PR por persona que agrega su nombre, usuario y área a `docs/PLAN.md`

**Criterio de salida:**
- [ ] 3 PRs fusionados, cada uno revisado por otra persona

### 0.5 · Colaboradores en el repo y el tablero
- **Fase:** 0
- **Tipo:** personas
- **Etiquetas:** tarea
- **Área:** Producción
- **Semanas:** S1 (30 nov – 6 dic 2026)
- **Depende de:** 0.2
- **Decisión pendiente:** —
- **Agentes:** — (lo hace una persona)
- **Skills:** —
- **Issue:** #5

**Objetivo:** que todo el equipo pueda subir cambios y mover tarjetas.

**Entregables:**
- Colaboradores agregados en *Settings → Collaborators*
- Acceso al tablero en *Projects → Settings → Manage access*
- Después: activar *Do not allow bypassing* en la protección de `main`

**Criterio de salida:**
- [ ] Todos aparecen como colaboradores y ven el tablero

### 0.6 · Preguntas P1 con los cuadernos de NotebookLM
- **Fase:** 0
- **Tipo:** investigación
- **Etiquetas:** tarea, diseño
- **Área:** Producción
- **Semanas:** S1 (30 nov – 6 dic 2026)
- **Depende de:** —
- **Decisión pendiente:** —
- **Agentes:** investigador
- **Skills:** notebooklm (personal)
- **Issue:** #6

**Objetivo:** responder las preguntas P1. ✔ Terminada en el PR #8.

**Entregables:**
- `docs/investigacion/` y plan v2

**Criterio de salida:**
- [x] Investigación fusionada

### 0.7 · Decisiones de arranque
- **Fase:** 0
- **Tipo:** diseño
- **Etiquetas:** tarea, diseño
- **Área:** Producción
- **Semanas:** S2 (7–13 dic 2026)
- **Depende de:** 0.1
- **Decisión pendiente:** P1, P5, N1 (P2 opcional)
- **Agentes:** disenador-juego, investigador (briefs de decisión)
- **Skills:** roblox-game-design
- **Issue:** #7

**Objetivo:** cerrar las decisiones que frenan las primeras fases.

**Entregables:**
- Brief de decisión por tema (opciones, pros y contras, recomendación)
- Entradas D-08 en adelante en `docs/DECISIONES.md`

**Criterio de salida:**
- [ ] P1 (nombre), P5 (Estampida) y N1 (dueño y DevEx) decididas y registradas

### 0.8 · Sistema de agentes y orquestador
- **Fase:** 0
- **Tipo:** código-pequeño
- **Etiquetas:** tarea, docs
- **Área:** Producción
- **Semanas:** S2 (7–13 dic 2026)
- **Depende de:** —
- **Decisión pendiente:** —
- **Agentes:** sesión principal
- **Skills:** superpowers:writing-skills
- **Issue:** #9

**Objetivo:** dejar listo el sistema de agentes y el orquestador para trabajar por subfases.

**Entregables:**
- Este archivo, `docs/PLAN.md` v3, `docs/AGENTES.md`
- 9 agentes en `.claude/agents/` y la skill `/orquestador`
- Scripts en `scripts/tablero/` e issues de todas las subfases

**Criterio de salida:**
- [ ] `/orquestador estado` funciona y los 9 agentes aparecen con su modelo
- [ ] Una segunda corrida de `crear-issues.sh` crea 0 issues

---

## Fase 1 — Aprender y entorno

### 1.1 · Lecciones 01–03: Studio, Luau y cliente/servidor
- **Fase:** 1
- **Tipo:** aprender
- **Etiquetas:** tarea, aprender
- **Área:** Todos
- **Semanas:** S3–S5 (14 dic 2026 – 3 ene 2027)
- **Depende de:** 0.3
- **Decisión pendiente:** —
- **Agentes:** tutor
- **Skills:** —
- **Issue:** #10

**Objetivo:** que cada persona entienda lo básico antes de tocar el proyecto.

**Entregables:**
- `docs/aprendizaje/01-studio.md`, `02-luau.md`, `03-cliente-servidor.md`, cada una con ejercicio

**Criterio de salida:**
- [ ] Cada persona hizo los 3 ejercicios (en su copia local, sin publicar)

### 1.2 · Verificar herramientas, versiones y paquetes
- **Fase:** 1
- **Tipo:** investigación
- **Etiquetas:** tarea, entorno, docs
- **Área:** Producción
- **Semanas:** S3 (14–20 dic 2026)
- **Depende de:** —
- **Decisión pendiente:** —
- **Agentes:** investigador
- **Skills:** —
- **Issue:** #11

**Objetivo:** resolver las contradicciones de la investigación (H-01, H-02, H-34, H-36) con fuentes oficiales.

**Entregables:**
- `docs/ENTORNO.md` v1: versiones actuales de Rokit, rojo, wally, selene, stylua, luau-lsp y lune, cada una con enlace a su release
- Nombres exactos de los paquetes de Wally (Trove, Signal, Promise, ProfileStore)
- Recomendación de runner de pruebas fuera de Studio
- Herramientas gratuitas de sonido, música y edición de video

**Criterio de salida:**
- [ ] Cada versión y comando tiene enlace oficial; nada *(sin verificar)* en lo que usa 1.3

### 1.3 · Toolchain con Rokit
- **Fase:** 1
- **Tipo:** código
- **Etiquetas:** tarea, código, entorno
- **Área:** Programación
- **Semanas:** S4–S5 (21 dic 2026 – 3 ene 2027)
- **Depende de:** 1.2
- **Decisión pendiente:** —
- **Agentes:** ruta de código
- **Skills:** roblox-dev:setup (adaptado a CLAUDE.md), roblox-dev:luau-strict-typing
- **Issue:** #12

**Objetivo:** instalar las herramientas del proyecto de forma reproducible.

**Entregables:**
- `rokit.toml` (rojo, wally, selene, stylua, luau-lsp), `wally.toml` (+ `wally.lock` versionado)
- `selene.toml` (`std = "roblox"`), `stylua.toml`, `.luaurc` (`languageMode: strict`), `.vscode/settings.json`
- Pasos de instalación en `docs/ENTORNO.md`

**Criterio de salida:**
- [ ] En un clon limpio pasan `rokit install`, `wally install`, `selene src` y `stylua --check src`

### 1.4 · Estructura de Rojo y arranque único
- **Fase:** 1
- **Tipo:** código
- **Etiquetas:** tarea, código, entorno
- **Área:** Programación
- **Semanas:** S5–S6 (28 dic 2026 – 10 ene 2027)
- **Depende de:** 1.3
- **Decisión pendiente:** —
- **Agentes:** ruta de código
- **Skills:** roblox-dev:roblox-architecture
- **Issue:** #13

**Objetivo:** tener el esqueleto del juego que todo lo demás usa.

**Entregables:**
- `default.project.json`: `src/shared` → `ReplicatedStorage.Shared`, `Packages` → `ReplicatedStorage.Packages`, `src/server` → `ServerScriptService.Server`, `ServerPackages` → `ServerScriptService`, `src/client` → `StarterPlayerScripts` (sin mapear Workspace ni ServerStorage)
- `src/server/init.server.luau`: carga `Services/*`, llama `Init()` y luego `Start()`, reparte `OnPlayerAdded/OnPlayerRemoving`
- `src/client/init.client.luau` con `Controllers/`, `src/shared/Config.luau`, `Services/HelloService.luau`

**Criterio de salida:**
- [ ] `rojo build` funciona y en Studio aparece el "hola" del servidor y del cliente

### 1.5 · Pruebas y CI
- **Fase:** 1
- **Tipo:** código
- **Etiquetas:** tarea, código, entorno
- **Área:** Programación
- **Semanas:** S6–S7 (4–17 ene 2027)
- **Depende de:** 1.4
- **Decisión pendiente:** —
- **Agentes:** ruta de código
- **Skills:** roblox-dev:roblox-testing
- **Issue:** #14

**Objetivo:** que cada PR se revise solo con formato, lint, build y pruebas.

**Entregables:**
- Runner de pruebas para módulos puros de `src/shared` y un primer test
- `.github/workflows/ci.yml`: `stylua --check`, `selene`, `rojo build` y pruebas

**Criterio de salida:**
- [ ] La CI pasa en un PR y un test roto la pone en rojo

### 1.6 · Lugares en Roblox
- **Fase:** 1
- **Tipo:** personas
- **Etiquetas:** tarea, entorno
- **Área:** Producción
- **Semanas:** S5–S6 (28 dic 2026 – 10 ene 2027)
- **Depende de:** 0.7
- **Decisión pendiente:** N1
- **Agentes:** tutor (guía paso a paso)
- **Skills:** —
- **Issue:** #15

**Objetivo:** separar pruebas, construcción y producción desde el inicio.

**Entregables:**
- Experiencia **[DEV]** privada con *Enable Studio Access to API Services*
- Experiencia de **producción** reservada (sin publicar)
- **Lugar de construcción** con Team Create
- IDs (no son secretos) anotados en `docs/ENTORNO.md`; DataStores de DEV con sufijo `_DEV`

**Criterio de salida:**
- [ ] Los 3 lugares existen y todo el equipo tiene acceso a DEV y al de construcción

### 1.7 · Ejercicio final: Rojo, MCP y "hola mundo"
- **Fase:** 1
- **Tipo:** aprender
- **Etiquetas:** tarea, aprender, entorno
- **Área:** Todos
- **Semanas:** S7 (11–17 ene 2027)
- **Depende de:** 1.4, 1.6
- **Decisión pendiente:** —
- **Agentes:** tutor, probador (prueba rápida del MCP)
- **Skills:** —
- **Issue:** #16

**Objetivo:** que cada persona complete el ciclo repo → Studio → PR.

**Entregables:**
- `/mcp` muestra Roblox_Studio en cada computadora (y se confirman los nombres reales de sus herramientas)
- `rojo serve` en la copia local y un PR "hola mundo" por persona (lección `05-rojo.md`)

**Criterio de salida:**
- [ ] 3 PRs fusionados → cerrar la fase como **v0.1.0**

---

## Fase 2 — Prototipo gris

### 2.1 · GDD v1 y arquitectura v1
- **Fase:** 2
- **Tipo:** diseño
- **Etiquetas:** tarea, diseño, docs
- **Área:** Producción
- **Semanas:** S8 (18–24 ene 2027)
- **Depende de:** 1.4
- **Decisión pendiente:** P9, N2
- **Agentes:** disenador-juego, arquitecto (opus), investigador
- **Skills:** roblox-game-design, roblox-dev:roblox-architecture
- **Issue:** #17

**Objetivo:** acordar qué se construye en el prototipo y cómo se organiza el código.

**Entregables:**
- `docs/GDD.md` v1: ronda, Paciente Cero, victoria y tabla de Config
- `docs/ARQUITECTURA.md` v1: servicios, matriz de remotes, dueños del estado, flujo del mapa construcción → DEV
- Decisiones P9 y N2 registradas

**Criterio de salida:**
- [ ] GDD y ARQUITECTURA aprobados por el equipo

### 2.2 · RoundService y MapService
- **Fase:** 2
- **Tipo:** código
- **Etiquetas:** tarea, código, ui
- **Área:** Programación
- **Semanas:** S9–S10 (25 ene – 7 feb 2027)
- **Depende de:** 2.1
- **Decisión pendiente:** —
- **Agentes:** ruta de código
- **Skills:** roblox-dev:roblox-security, roblox-dev:roblox-ui
- **Issue:** #18

**Objetivo:** que las rondas empiecen y terminen solas.

**Entregables:**
- Ciclo lobby → intermedio (15–20 s) → cuenta (3–5 s) → ronda (120–180 s) → resultados *(tiempos en Config, propuesta)*
- MapService: clona el mapa, teletransporta (`PivotTo`), maneja a quien entra a mitad de ronda
- HUD con el tiempo restante

**Criterio de salida:**
- [ ] Local Server con 2 jugadores: 3 ciclos sin errores, con pruebas del ciclo

### 2.3 · InfectionService simple
- **Fase:** 2
- **Tipo:** código
- **Etiquetas:** tarea, código
- **Área:** Programación
- **Semanas:** S10–S11 (1–14 feb 2027)
- **Depende de:** 2.2
- **Decisión pendiente:** —
- **Agentes:** ruta de código
- **Skills:** roblox-dev:roblox-security
- **Issue:** #19

**Objetivo:** probar la persecución antes del agarre.

**Entregables:**
- Tocar = zombie, validado en el servidor (distancia entre `HumanoidRootPart`)
- Condiciones de victoria; la ronda termina si sale el último humano

**Criterio de salida:**
- [ ] Pruebas de victoria y Local Server con 2 jugadores

### 2.4 · Mapa gris con circuito
- **Fase:** 2
- **Tipo:** mapa
- **Etiquetas:** tarea, mapa
- **Área:** Mundo y arte
- **Semanas:** S8–S10 (18 ene – 7 feb 2027)
- **Depende de:** 2.1
- **Decisión pendiente:** —
- **Agentes:** disenador-juego (layout en `docs/mapas/gris.md`), auditor-mundo
- **Skills:** roblox-dev:roblox-performance
- **Issue:** #20

**Objetivo:** un mapa simple para probar si correr y atrapar es divertido.

**Entregables:**
- Layout con rutas en circuito, spawns (Parts anclados) y lobby
- Mapa en el lugar de construcción, versión guardada con notas

**Criterio de salida:**
- [ ] Auditoría sin hallazgos altos y número de versión anotado en el PR

### 2.5 · Lección: leer un Service y revisar un PR
- **Fase:** 2
- **Tipo:** aprender
- **Etiquetas:** tarea, aprender
- **Área:** Todos
- **Semanas:** S9–S10 (25 ene – 7 feb 2027)
- **Depende de:** 2.2
- **Decisión pendiente:** —
- **Agentes:** tutor (`/orquestador revisar #PR`)
- **Skills:** —
- **Issue:** #21

**Objetivo:** que todos puedan revisar código aunque no lo hayan escrito.

**Entregables:**
- `docs/aprendizaje/06-revisar-un-pr.md`

**Criterio de salida:**
- [ ] Cada persona revisó al menos 1 PR con la guía

### 2.6 · Playtest 1: ¿es divertido?
- **Fase:** 2
- **Tipo:** playtest
- **Etiquetas:** tarea, diseño
- **Área:** Pruebas y comunidad
- **Semanas:** S11 (8–14 feb 2027)
- **Depende de:** 2.3, 2.4
- **Decisión pendiente:** —
- **Agentes:** probador (guion), documentador (resultados)
- **Skills:** —
- **Issue:** #22

**Objetivo:** comprobar con personas reales que la persecución engancha.

**Entregables:**
- `docs/pruebas/2.6-guion.md` y encuesta corta
- `docs/pruebas/2.6-resultados.md`

**Criterio de salida:**
- [ ] La mayoría quiere jugar "otra ronda" → cerrar la fase como **v0.2.0**

---

## Fase 3 — Agarre y rescate

### 3.1 · Diseño del agarre
- **Fase:** 3
- **Tipo:** diseño
- **Etiquetas:** tarea, diseño
- **Área:** Producción
- **Semanas:** S12 (15–21 feb 2027)
- **Depende de:** 2.6
- **Decisión pendiente:** P2, P3, P8
- **Agentes:** disenador-juego, arquitecto
- **Skills:** roblox-game-design, roblox-player-psychology
- **Issue:** #23

**Objetivo:** fijar los números de la mecánica que hace único al juego.

**Entregables:**
- Sección "Agarre" del GDD con tabla de Config: duración (3 s), forcejeo (0.2–0.25 s entre toques), distancias de agarre y rescate, aturdido, inmunidad, velocidad de los convertidos
- Decisiones P2, P3 y P8 registradas

**Criterio de salida:**
- [ ] Tabla aprobada por el equipo

### 3.2 · PlayerStateService y MovementService
- **Fase:** 3
- **Tipo:** código
- **Etiquetas:** tarea, código
- **Área:** Programación
- **Semanas:** S12–S13 (15–28 feb 2027)
- **Depende de:** 3.1
- **Decisión pendiente:** P3
- **Agentes:** ruta de código
- **Skills:** roblox-dev:luau-strict-typing
- **Issue:** #24

**Objetivo:** un solo dueño del estado y de la velocidad de cada jugador.

**Entregables:**
- Atributo `State` puesto por el servidor: Libre, Agarrando, Atrapado, Aturdido, Inmune
- MovementService con modificadores (único que cambia `WalkSpeed` y `JumpPower`)

**Criterio de salida:**
- [ ] Pruebas: sprint, agarre y aturdido no se pisan

### 3.3 · Agarre y forcejeo
- **Fase:** 3
- **Tipo:** código
- **Etiquetas:** tarea, código, ui
- **Área:** Programación
- **Semanas:** S13–S14 (22 feb – 7 mar 2027)
- **Depende de:** 3.2
- **Decisión pendiente:** P2
- **Agentes:** ruta de código (revisión final en opus)
- **Skills:** roblox-dev:roblox-security, roblox-dev:roblox-performance
- **Issue:** #25

**Objetivo:** el agarre de 3 s con forcejeo, seguro contra trampas.

**Entregables:**
- GrabService: sesión por agarre con Trove, `Anchored` + `WeldConstraint`, temporizador cancelable
- Agarre automático al acercarse, decidido en el servidor (D-15); remote de intención `RequestStruggle`, validado (tipo, frecuencia, equipo, estado, distancia)
- Forcejeo con `ContextActionService` (botón táctil en móvil); limpieza al morir o salir

**Criterio de salida:**
- [ ] Local Server con 2: agarre completo; nadie queda congelado si alguien sale o muere

### 3.4 · Rescate
- **Fase:** 3
- **Tipo:** código
- **Etiquetas:** tarea, código
- **Área:** Programación
- **Semanas:** S14–S15 (1–14 mar 2027)
- **Depende de:** 3.3
- **Decisión pendiente:** P8
- **Agentes:** ruta de código
- **Skills:** roblox-dev:roblox-security
- **Issue:** #26

**Objetivo:** que otro humano pueda salvar al atrapado.

**Entregables:**
- `RequestRescue` validado; aturde al zombie, impulso de velocidad e inmunidad breve
- Un zombie aturdido no puede agarrar

**Criterio de salida:**
- [ ] Local Server con 3: rescate y limpieza correctos, con pruebas

### 3.5 · Barra, efectos y sonido del agarre
- **Fase:** 3
- **Tipo:** código-pequeño
- **Etiquetas:** tarea, ui, arte, sonido
- **Área:** Mundo y arte
- **Semanas:** S15 (8–14 mar 2027)
- **Depende de:** 3.3
- **Decisión pendiente:** —
- **Agentes:** programador-luau, roblox-dev:roblox-reviewer
- **Skills:** roblox-dev:roblox-ui
- **Issue:** #27

**Objetivo:** que el agarre y el rescate se vean y escuchen bien (son los clips de TikTok).

**Entregables:**
- Barra de conversión por víctima, efectos de agarre y rescate
- Sonidos de la biblioteca de Roblox

**Criterio de salida:**
- [ ] 2 agarres a la vez muestran sus barras correctas

### 3.6 · Pantalla de premios
- **Fase:** 3
- **Tipo:** código
- **Etiquetas:** tarea, código, ui
- **Área:** Programación
- **Semanas:** S15–S16 (8–21 mar 2027)
- **Depende de:** 3.4
- **Decisión pendiente:** —
- **Agentes:** ruta de código + disenador-juego
- **Skills:** roblox-dev:roblox-ui
- **Issue:** #28

**Objetivo:** premiar al Héroe de la ronda, Mejor zombie y Último sobreviviente.

**Entregables:**
- Estadísticas por ronda en el servidor y pantalla de premios

**Criterio de salida:**
- [ ] Premios correctos en 3 rondas seguidas

### 3.7 · Lecciones: validar remotes y low poly
- **Fase:** 3
- **Tipo:** aprender
- **Etiquetas:** tarea, aprender
- **Área:** Todos
- **Semanas:** S13–S14 (22 feb – 7 mar 2027)
- **Depende de:** 3.3
- **Decisión pendiente:** —
- **Agentes:** tutor
- **Skills:** —
- **Issue:** #29

**Objetivo:** dos rutas de aprendizaje según el área de cada persona.

**Entregables:**
- `docs/aprendizaje/07-validar-remotes.md` (programación) y `08-low-poly.md` (mundo y arte)

**Criterio de salida:**
- [ ] Cada persona hizo el ejercicio de su ruta

### 3.8 · Playtest 2: agarre y rescate
- **Fase:** 3
- **Tipo:** playtest
- **Etiquetas:** tarea, diseño
- **Área:** Pruebas y comunidad
- **Semanas:** S16 (15–21 mar 2027)
- **Depende de:** 3.4, 3.5, 3.6
- **Decisión pendiente:** —
- **Agentes:** probador, documentador
- **Skills:** —
- **Issue:** #30

**Objetivo:** probar con 6+ personas y ajustar los números.

**Entregables:**
- Guion, resultados en `docs/pruebas/3.8-resultados.md` y PR de ajuste de Config

**Criterio de salida:**
- [ ] Al menos 1 rescate épico por partida → cerrar la fase como **v0.3.0**

---

## Fase 4 — Contenido y progresión

### 4.1 · Diseño de progresión
- **Fase:** 4
- **Tipo:** diseño
- **Etiquetas:** tarea, diseño
- **Área:** Producción
- **Semanas:** S17 (22–28 mar 2027)
- **Depende de:** 3.8
- **Decisión pendiente:** P4, P5
- **Agentes:** disenador-juego, growth-liveops
- **Skills:** roblox-game-design, roblox-monetization, roblox-player-psychology
- **Issue:** #31

**Objetivo:** darle al jugador motivos para volver.

**Entregables:**
- Sección "Progresión" del GDD: monedas por hitos (fuentes y sumideros), precios en monedas, 6–10 skins, 2 habilidades por bando
- Decisiones P4 y P5 registradas

**Criterio de salida:**
- [ ] Aprobado por el equipo

### 4.2 · Patio: layout y construcción
- **Fase:** 4
- **Tipo:** mapa
- **Etiquetas:** tarea, mapa
- **Área:** Mundo y arte
- **Semanas:** S17–S19 (22 mar – 11 abr 2027)
- **Depende de:** 2.4, 3.7
- **Decisión pendiente:** —
- **Agentes:** disenador-juego (layout en `docs/mapas/patio.md`), auditor-mundo
- **Skills:** roblox-dev:roblox-performance
- **Issue:** #32

**Objetivo:** el mapa principal: el patio de la escuela.

**Entregables:**
- Layout aprobado y patio construido en Team Create, versión guardada con notas

**Criterio de salida:**
- [ ] Recorrido completo del circuito y auditoría sin hallazgos altos

### 4.3 · Patio: arte low poly y optimización
- **Fase:** 4
- **Tipo:** mapa
- **Etiquetas:** tarea, mapa, arte
- **Área:** Mundo y arte
- **Semanas:** S19–S21 (5–25 abr 2027)
- **Depende de:** 4.2
- **Decisión pendiente:** —
- **Agentes:** auditor-mundo
- **Skills:** roblox-dev:roblox-performance
- **Issue:** #33

**Objetivo:** que el patio se vea bien y corra en celulares.

**Entregables:**
- Arte low poly, iluminación y optimización (partes, colisiones, StreamingEnabled)

**Criterio de salida:**
- [ ] Auditoría sin hallazgos altos y prueba en el emulador de celular

### 4.4 · DataService con ProfileStore
- **Fase:** 4
- **Tipo:** código
- **Etiquetas:** tarea, código
- **Área:** Programación
- **Semanas:** S17–S18 (22 mar – 4 abr 2027)
- **Depende de:** 4.1, 1.6
- **Decisión pendiente:** —
- **Agentes:** ruta de código (revisión final en opus)
- **Skills:** roblox-dev:roblox-datastores
- **Issue:** #34

**Objetivo:** guardar el progreso sin perder ni duplicar datos.

**Entregables:**
- Perfil: `Coins`, `RoundsWon`, `Infections`, `EquippedSkin`, `Inventory`, `SchemaVersion`
- Sesión con bloqueo, `Reconcile`, guardado al salir y en `BindToClose`; stores `_DEV` en pruebas
- **No copiar** el código de ejemplo de la investigación (tiene errores)

**Criterio de salida:**
- [ ] Pruebas del esquema; salir y volver conserva los datos en DEV

### 4.5 · Monedas por hitos, HUD y bono de grupo
- **Fase:** 4
- **Tipo:** código
- **Etiquetas:** tarea, código, ui
- **Área:** Programación
- **Semanas:** S18–S19 (29 mar – 11 abr 2027)
- **Depende de:** 4.4
- **Decisión pendiente:** —
- **Agentes:** ruta de código
- **Skills:** roblox-dev:roblox-ui
- **Issue:** #35

**Objetivo:** ganar monedas jugando.

**Entregables:**
- Recompensas por sobrevivir, rescatar, convertir y ganar; HUD de monedas
- Bono por unirse al grupo de Roblox *(+10 %, propuesta)*

**Criterio de salida:**
- [ ] Pruebas de recompensas y HUD actualizado en Local Server

### 4.6 · Tienda y equipar skins
- **Fase:** 4
- **Tipo:** código
- **Etiquetas:** tarea, código, ui
- **Área:** Programación
- **Semanas:** S19–S20 (5–18 abr 2027)
- **Depende de:** 4.5, 4.7
- **Decisión pendiente:** —
- **Agentes:** ruta de código
- **Skills:** roblox-dev:new-system (con las convenciones de CLAUDE.md), roblox-dev:roblox-security
- **Issue:** #36

**Objetivo:** gastar monedas en skins y equiparlas.

**Entregables:**
- ShopService validado en el servidor; UI de tienda y de equipar

**Criterio de salida:**
- [ ] Rechaza saldo insuficiente y la skin equipada se guarda

### 4.7 · Arte de 6–10 skins
- **Fase:** 4
- **Tipo:** mapa
- **Etiquetas:** tarea, arte
- **Área:** Mundo y arte
- **Semanas:** S17–S20 (22 mar – 18 abr 2027)
- **Depende de:** 4.1
- **Decisión pendiente:** P4
- **Agentes:** disenador-juego, auditor-mundo
- **Skills:** —
- **Issue:** #37

**Objetivo:** las primeras skins de humano, zombie y efectos.

**Entregables:**
- 6–10 skins simples en DEV con sus nombres en Config, hechas con los pasos de [SKINS.md](../SKINS.md)

**Criterio de salida:**
- [ ] Auditoría sin scripts del Toolbox ni modelos pesados
- [ ] Cada skin pasa la lista de revisión de [SKINS.md](../SKINS.md)

### 4.8 · SkillService: habilidades con recarga
- **Fase:** 4
- **Tipo:** código
- **Etiquetas:** tarea, código
- **Área:** Programación
- **Semanas:** S20–S21 (12–25 abr 2027)
- **Depende de:** 4.1, 3.2
- **Decisión pendiente:** P4
- **Agentes:** ruta de código
- **Skills:** roblox-dev:roblox-security
- **Issue:** #38

**Objetivo:** 2 habilidades por bando (si hay atraso: 1).

**Entregables:**
- SkillService con recarga validada en el servidor (usa MovementService)

**Criterio de salida:**
- [ ] Las habilidades no rompen el agarre y la recarga no se puede saltar

### 4.9 · Gran prueba con amigos
- **Fase:** 4
- **Tipo:** playtest
- **Etiquetas:** tarea, diseño
- **Área:** Pruebas y comunidad
- **Semanas:** S12 (15–21 feb 2027)
- **Depende de:** 4.3, 4.6, 4.8, 4.18, 4.29
- **Decisión pendiente:** —
- **Agentes:** probador, documentador
- **Skills:** —
- **Issue:** #39

**Objetivo:** probar todo junto con 6 a 12 personas y decidir si el juego divierte. Cubre también lo pendiente de 2.6 y 3.8.

**Entregables:**
- Guion y resultados en `docs/pruebas/4.9-resultados.md`

**Criterio de salida:**
- [ ] La mayoría pide otra ronda **sin que se la ofrezcas**. Si no pasa, se arregla eso antes de seguir con la Fase 5
- [ ] Atrapar un humano → recibir tu zombie → salir → volver funciona → cerrar la fase como **v0.4.0**

**Bloque 4A · Identidad**

### 4.10 · Cambiar el nombre a "Atrapa al Humano"
- **Fase:** 4
- **Tipo:** código-pequeño
- **Etiquetas:** tarea, código, ui, docs
- **Área:** Programación
- **Semanas:** S5 (28 dic 2026 – 3 ene 2027)
- **Depende de:** —
- **Decisión pendiente:** —
- **Agentes:** programador-luau, documentador
- **Skills:** —
- **Issue:**

**Objetivo:** que el juego, los letreros y los documentos digan el nombre nuevo.

**Entregables:**
- El nombre en un solo lugar del código (`Config`), usado por el HUD, la bienvenida y el letrero del lobby
- Documentos y agentes con el nombre nuevo; el historial (CHANGELOG, decisiones viejas) no se reescribe
- Nombre en inglés: *Grab the Human!* (D-28)

**Criterio de salida:**
- [x] Buscar "El Zombie" solo encuentra historial, notas del nombre anterior, una maquinita del arcade (se cambia en 4.11) y el lugar **El Zombie [DEV]**, que una persona renombra en Roblox
- [x] Buscado en Roblox en español e inglés (26 dic 2026): no salió otro juego con ese nombre

### 4.11 · Boceto de ícono y miniatura
- **Fase:** 4
- **Tipo:** diseño
- **Etiquetas:** tarea, arte, marketing
- **Área:** Mundo y arte
- **Semanas:** S12–S13 (15–28 feb 2027)
- **Depende de:** 4.10
- **Decisión pendiente:** —
- **Agentes:** growth-liveops
- **Skills:** roblox-liveops
- **Issue:**

**Objetivo:** comprobar que la promesa se entiende. Va al final, con las demás imágenes (lo pidió Mayk el 26 dic 2026).

**Entregables:**
- 2 o 3 bocetos hechos en Blender con personajes propios: un zombie, un humano atrapado y su rescate
- Una frase de 5 palabras que diga qué se hace
- La maquinita del arcade que todavía dice "EL ZOMBIE" (es una imagen: `scripts/arte/arcade/pintar.py`)

**Criterio de salida:**
- [ ] 3 personas que no conocen el juego ven la imagen 5 segundos y dicen qué se hace
- [ ] Se eligió uno; el final se hace en 6.1

**Bloque 4B · Zombies coleccionables (el gancho)**

### 4.12 · Diseño de los zombies coleccionables
- **Fase:** 4
- **Tipo:** diseño
- **Etiquetas:** tarea, diseño
- **Área:** Programación
- **Semanas:** S5–S6 (28 dic 2026 – 10 ene 2027)
- **Depende de:** 4.1
- **Decisión pendiente:** —
- **Agentes:** disenador-juego
- **Skills:** roblox-game-design, roblox-player-psychology
- **Issue:**

**Objetivo:** reglas claras antes de programar.

**Entregables:**
- Sección nueva en el GDD: cuántos humanos del juego aparecen, dónde y cómo huyen
- Los dos caminos: si eres zombie, lo atrapas y **se convierte en un zombie nuevo que te quedas**; si eres humano, lo rescatas y ganas una cápsula que se abre en el Laboratorio y también trae un zombie
- 10 zombies en 4 rarezas *(propuesta: 4 comunes, 3 raros, 2 épicos, 1 legendario)*, con nombre y personalidad
- Probabilidades a la vista. Es gratis y no se compra, así que no es una caja pagada (P6)
- Economía: monedas por hora, tope mientras no estás y cuántos caben *(propuesta: máximo 8 horas guardadas y 25 % de lo que se gana jugando)*
- Regla de tono: caricatura juvenil, sin sangre ni heridas (D-02)

**Criterio de salida:**
- [x] Un jugador de cualquier bando puede llevarse al menos 1 por ronda sin dejar de jugar la ronda
- [x] No da ventaja en la ronda ni se vende con Robux (D-04)
- [x] Probado con números en papel: ni regala todo en un día ni tarda semanas (GDD, sección 12)

**Pendiente:** elegir los otros 8 zombies (4.13).

### 4.13 · Modelos 3D de los 10 zombies
- **Fase:** 4
- **Tipo:** mapa
- **Etiquetas:** tarea, arte
- **Área:** Mundo y arte
- **Semanas:** S11–S13 (8–28 feb 2027)
- **Depende de:** 4.12
- **Decisión pendiente:** —
- **Agentes:** disenador-juego, auditor-mundo
- **Skills:** —
- **Issue:**

**Objetivo:** zombies que den ganas de tenerlos y se reconozcan de lejos por su silueta.

**Entregables:**
- **Los 2 primeros ya están hechos** y se usan tal como están (lo decidió Mayk el 26 dic 2026). Los otros 8 van al final, con las demás imágenes
- Un cuerpo base compartido en Blender; cambian cabeza, ropa y un accesorio
- Los humanos del mapa son sencillos: 1 cuerpo con 3 cambios de ropa
- Archivo del modelo, foto de los 4 lados y foto dentro de Studio

**Criterio de salida:**
- [ ] De los otros 8, se enseña 1 o 2 y se aprueban antes de hacer el resto
- [ ] Cada uno: máximo 3,000 triángulos *(propuesta)*, 1 textura, sin huecos ni piezas flotando
- [ ] Antes de abrir al público (6.6), todos originales: nada de series, marcas ni personas reales

### 4.14 · Humanos del juego dentro de la ronda
- **Fase:** 4
- **Tipo:** código
- **Etiquetas:** tarea, código
- **Área:** Programación
- **Semanas:** S6–S7 (4 ene – 17 ene 2027)
- **Depende de:** 4.12, 3.4
- **Decisión pendiente:** —
- **Agentes:** ruta de código
- **Skills:** roblox-dev:roblox-security, roblox-dev:roblox-performance
- **Issue:**

**Objetivo:** humanos que caminan por el mapa, huyen y, al atraparlos o rescatarlos, dan un zombie.

**Entregables:**
- `HumanNpcService`: los crea, los mueve y los quita al acabar la ronda; todo lo decide el servidor
- Zombie: los atrapa con el mismo botón AGARRAR y ve la conversión con la sorpresa. Humano: los rescata, lo siguen hasta la zona segura y recibe la cápsula
- El servidor sortea qué zombie sale
- Al principio con muñecos simples; los modelos de 4.13 entran después sin tocar el código
- Límite por ronda y por jugador, para que dos amigos no abusen

**Criterio de salida:**
- [x] Una ronda completa en cada mapa sin errores en consola y sin humanos atorados
- [x] El cliente no puede inventar una captura (prueba con mensajes falsos)
- [ ] Con 12 jugadores y todos los humanos a la vez, el servidor sigue fluido (con 1 jugador y los 7 humanos va fluido; con 12 se ve en 4.9)

### 4.15 · Colección guardada y monedas mientras no estás
- **Fase:** 4
- **Tipo:** código
- **Etiquetas:** tarea, código
- **Área:** Programación
- **Semanas:** S7–S8 (11 ene – 24 ene 2027)
- **Depende de:** 4.14, 4.4
- **Decisión pendiente:** —
- **Agentes:** ruta de código (revisión final en opus)
- **Skills:** roblox-dev:roblox-datastores
- **Issue:**

**En pausa por D-27.**

**Objetivo:** que tus zombies se queden contigo y den razón para volver mañana.

**Entregables:**
- `ZombieCollectionService` sobre `DataService` (así no se confunde con el `CollectionService` de Roblox)
- Datos nuevos con versión de esquema 2 y migración de los datos viejos
- Monedas acumuladas calculadas con la hora del servidor, con tope

**Criterio de salida:**
- [ ] Salir y volver conserva la colección y paga lo correcto
- [ ] Un jugador con datos viejos entra sin perder nada
- [ ] Cambiar la hora del teléfono no da monedas

### 4.16 · Tu espacio y el álbum
- **Fase:** 4
- **Tipo:** código
- **Etiquetas:** tarea, código, ui
- **Área:** Programación
- **Semanas:** S8 (18–24 ene 2027)
- **Depende de:** 4.15
- **Decisión pendiente:** —
- **Agentes:** ruta de código + disenador-juego
- **Skills:** roblox-dev:roblox-ui
- **Issue:**

**En pausa por D-27.**

**Objetivo:** presumir lo que tienes y ver lo que te falta.

**Entregables:**
- Un espacio por jugador donde se ven sus zombies (primero en el lobby actual; se muda en 4.26)
- Álbum: los que faltan salen en silueta
- Aviso grande al conseguir uno, con más fiesta si es raro

**Criterio de salida:**
- [ ] Otro jugador puede ver tu espacio y tu mejor zombie
- [ ] Todo se usa bien con el pulgar en un teléfono

### 4.17 · Primera captura en el primer minuto
- **Fase:** 4
- **Tipo:** código-pequeño
- **Etiquetas:** tarea, código, diseño
- **Área:** Programación
- **Semanas:** S8 (18–24 ene 2027)
- **Depende de:** 4.16, 5.5
- **Decisión pendiente:** —
- **Agentes:** programador-luau, disenador-juego
- **Skills:** roblox-player-psychology
- **Issue:**

**En pausa por D-27.**

**Objetivo:** que nadie se vaya sin haber ganado su primer zombie.

**Entregables:**
- Un humano fácil para quien entra por primera vez, conectado al tutorial que ya existe
- Al terminar la ronda: qué ganaste y qué te falta para el siguiente

**Criterio de salida:**
- [ ] Un jugador nuevo consigue su primer zombie antes de 60 segundos de empezar a moverse

### 4.18 · Bots de prueba
- **Fase:** 4
- **Tipo:** código-pequeño
- **Etiquetas:** tarea, código
- **Área:** Programación
- **Semanas:** S7 (11–17 ene 2027)
- **Depende de:** 4.14
- **Decisión pendiente:** —
- **Agentes:** programador-luau
- **Skills:** roblox-dev:roblox-testing
- **Issue:**

**Objetivo:** poder probar rondas completas estando solo (idea 20 de Mayk).

**Entregables:**
- Muñecos que hacen de zombie y de humano en Studio, con el mismo movimiento de 4.14
- Solo existen en las pruebas: el juego publicado no los puede encender

**Criterio de salida:**
- [ ] Una ronda completa con 1 persona y 5 bots: agarre, rescate y premios

**Bloque 4C · Mapas vivos**

### 4.19 · Sistema de eventos y piezas interactivas
- **Fase:** 4
- **Tipo:** código
- **Etiquetas:** tarea, código
- **Área:** Programación
- **Semanas:** S8–S9 (18 ene – 31 ene 2027)
- **Depende de:** 2.2
- **Decisión pendiente:** —
- **Agentes:** ruta de código
- **Skills:** roblox-dev:roblox-security, roblox-dev:roblox-performance
- **Issue:**

**Objetivo:** un solo sistema para los eventos y las piezas interactivas de todos los mapas, según [interactivo.md](../mapas/interactivo.md).

**Entregables:**
- `MapEventService`: elige el momento, avisa 3 segundos antes *(propuesta)*, corre el evento y deja todo como estaba
- Piezas con etiquetas (metro, tirolesa, lanzador, palanca y puerta, luces, agua), validadas en el servidor
- Agregar un evento a un mapa = datos en `Maps.luau` + piezas con etiqueta

**Criterio de salida:**
- [ ] Un evento de prueba corre 20 veces seguidas sin dejar piezas perdidas ni jugadores atorados
- [ ] Nadie se vuelve zombie por culpa de un evento

### 4.20 · Piezas 3D de los mapas
- **Fase:** 4
- **Tipo:** mapa
- **Etiquetas:** tarea, arte, mapa
- **Área:** Mundo y arte
- **Semanas:** S8–S9 (18 ene – 31 ene 2027)
- **Depende de:** 4.19
- **Decisión pendiente:** —
- **Agentes:** disenador-juego, auditor-mundo
- **Skills:** roblox-dev:roblox-performance
- **Issue:**

**Objetivo:** las piezas grandes que hacen memorable cada mapa.

**Entregables:**
- Las piezas grandes de la Ciudad, la Esmeralda y el Arcade, en el estilo de [D-27](../DECISIONES.md), con las marcas de [interactivo.md](../mapas/interactivo.md)
- Herramienta para cada pieza según la tabla de [PLAN.md](../PLAN.md#con-qué-se-hace-cada-diseño-3d): primero boceto, luego muestra, luego final
- Choques simples aparte del modelo

**Criterio de salida:**
- [ ] **Foto de muestra aprobada** de cada mapa antes de hacer las demás piezas
- [ ] Por mapa, máximo 300,000 triángulos, 60 mallas distintas y 350 piezas *(propuesta)*
- [ ] Vista en Studio con la luz de su mapa, no solo en Blender

### 4.21 · Ciudad invadida
- **Fase:** 4
- **Tipo:** mapa
- **Etiquetas:** tarea, mapa
- **Área:** Mundo y arte
- **Semanas:** S9 (25–31 ene 2027)
- **Depende de:** 4.19, 4.20
- **Decisión pendiente:** —
- **Agentes:** disenador-juego, auditor-mundo
- **Skills:** roblox-game-design
- **Issue:**

**Objetivo:** un mapa de ciudad grande que reemplace al Patio y cambie a media ronda.

**Entregables:**
- Mapa de unos 400 × 400 con el estilo de [D-27](../DECISIONES.md)
- Metro entre paradas
- Evento: apagón; brillan ventanas y letreros y se abren puertas

**Criterio de salida:**
- [ ] Rutas revisadas: ningún rincón sin salida y ningún escondite invencible
- [ ] Fluido en el teléfono de prueba

### 4.22 · Esmeralda grande con marea
- **Fase:** 4
- **Tipo:** mapa
- **Etiquetas:** tarea, mapa, arte
- **Área:** Mundo y arte
- **Semanas:** S10 (1–7 feb 2027)
- **Depende de:** 4.21
- **Decisión pendiente:** —
- **Agentes:** disenador-juego, auditor-mundo
- **Skills:** roblox-game-design
- **Issue:**

**Objetivo:** que la marea cambie el mapa, y alejarlo de cualquier anime conocido.

**Entregables:**
- Mapa más grande, de unos 400 × 400, con el estilo de [D-27](../DECISIONES.md)
- Evento: sube la marea y tapa las islas bajas
- Activable: palanca que levanta o hunde un puente
- Secreto: cueva detrás de la cascada
- Colores y casas cambiados para que sea claramente nuestro

**Criterio de salida:**
- [ ] Comparado lado a lado con las referencias: no se confunde con ninguna serie
- [ ] Con la marea arriba siempre quedan 2 rutas de escape

### 4.23 · Arcade pinball
- **Fase:** 4
- **Tipo:** mapa
- **Etiquetas:** tarea, mapa
- **Área:** Mundo y arte
- **Semanas:** S10–S11 (1 feb – 14 feb 2027)
- **Depende de:** 4.21
- **Decisión pendiente:** —
- **Agentes:** disenador-juego, auditor-mundo
- **Skills:** roblox-game-design
- **Issue:**

**Hecha (28 dic 2026).** Probada con 1 jugador; falta un teléfono de verdad.

**Objetivo:** un momento de clip en cada cruce.

**Entregables:**
- El mapa rehecho como un pinball gigante, de unos 400 × 400; sigue de neón
- Cerrar el cruce antes si ya llegaron todos (idea 26)

**Criterio de salida:**
- [x] Ninguna pieza del pinball convierte ni deja atorado a nadie
- [x] Tiempos de cruce medidos otra vez, como en [arcade.md](../mapas/arcade.md)

### 4.24 · Votación de mapa
- **Fase:** 4
- **Tipo:** código-pequeño
- **Etiquetas:** tarea, código, ui
- **Área:** Programación
- **Semanas:** S5 (28 dic 2026 – 3 ene 2027)
- **Depende de:** 4.19
- **Decisión pendiente:** —
- **Agentes:** programador-luau
- **Skills:** roblox-dev:roblox-ui
- **Issue:**

**Hecha (28 dic 2026).** Probada con 1 jugador.

**Objetivo:** que los jugadores escojan (idea 25).

**Entregables:**
- 3 portales en el lobby y tarjetas con foto: entras a uno o tocas una y ese es tu voto
- Espera de 20 s; la votación cierra cuando quedan 6. Sin votos, sale al azar

**Criterio de salida:**
- [ ] Funciona con 1 y con 12 jugadores, y si alguien se va a media votación

**Bloque 4D · Lobby "La Plaza"**

### 4.25 · Diseño de La Plaza
- **Fase:** 4
- **Tipo:** diseño
- **Etiquetas:** tarea, diseño, mapa
- **Área:** Mundo y arte
- **Semanas:** S5 (28 dic 2026 – 3 ene 2027)
- **Depende de:** 4.12
- **Decisión pendiente:** —
- **Agentes:** disenador-juego
- **Skills:** roblox-game-design
- **Issue:**

**Hecha (28 dic 2026).**

**Objetivo:** ver el lobby antes de construirlo.

**Entregables:**
- [lobby.md](../mapas/lobby.md): portales de votación, tienda, práctica, poderes y circuito
- Estilo de [D-27](../DECISIONES.md): de día y colorido, formas gorditas, sin texturas

**Criterio de salida:**
- [x] Diseño de La Plaza definido

### 4.26 · Construir La Plaza
- **Fase:** 4
- **Tipo:** mapa
- **Etiquetas:** tarea, mapa, arte
- **Área:** Mundo y arte
- **Semanas:** S5 (28 dic 2026 – 3 ene 2027)
- **Depende de:** 4.25, 4.24
- **Decisión pendiente:** —
- **Agentes:** auditor-mundo
- **Skills:** roblox-dev:roblox-performance
- **Issue:**

**Hecha (28 dic 2026).** Falta probar en teléfono y con varios jugadores.

**Objetivo:** el lobby nuevo funcionando.

**Entregables:**
- Constructor en [`scripts/map/plaza/`](../../scripts/map/plaza/README.md), repetible sin duplicar
- Se conservan la práctica de habilidades, los power-ups y el regreso si te caes

**Criterio de salida:**
- [x] En Studio con 1 jugador: portales, tienda, trampolín, lanzador y regreso al caer funcionan
- [ ] Fluido en un teléfono y bien con varios jugadores

### 4.27 · Circuito de espera
- **Fase:** 4
- **Tipo:** código
- **Etiquetas:** tarea, código
- **Área:** Programación
- **Semanas:** S5 (28 dic 2026 – 3 ene 2027)
- **Depende de:** 4.26
- **Decisión pendiente:** —
- **Agentes:** ruta de código
- **Skills:** roblox-dev:roblox-security
- **Issue:**

**Hecha (28 dic 2026), sin monedas.**

**Objetivo:** que nadie se quede parado entre rondas.

**Entregables:**
- Circuito de obstáculos en La Plaza: plataformas, barra que gira, empujadores, pisos que se apagan y torre con lanzador a una nube con trofeo

**Criterio de salida:**
- [ ] Entrar y salir a media partida no rompe nada

### 4.28 · Mejores de la semana y ronda en vivo
- **Fase:** 4
- **Tipo:** código
- **Etiquetas:** tarea, código, ui
- **Área:** Programación
- **Semanas:** S11 (8–14 feb 2027)
- **Depende de:** 4.26
- **Decisión pendiente:** —
- **Agentes:** ruta de código
- **Skills:** roblox-dev:roblox-datastores, roblox-dev:roblox-ui
- **Issue:**

**Hecha (28 dic 2026).** Probada en Studio con 2 jugadores simulados. Falta ver la tabla en el juego publicado: Studio no guarda datos reales.

**Objetivo:** metas para presumir y algo que ver mientras esperas.

**Entregables:**
- Tabla semanal: más rescates y más capturas, con la tabla ordenada de Roblox
- Botón para ver la ronda desde el lobby

**Criterio de salida:**
- [x] La tabla se reinicia sola cada semana
- [x] Ver la ronda no deja la cámara atorada al empezar la siguiente

**Bloque 4E · Probar todo junto**

### 4.29 · Revisión en teléfono
- **Fase:** 4
- **Tipo:** playtest
- **Etiquetas:** tarea, código, mapa
- **Área:** Pruebas y comunidad
- **Semanas:** S12 (15–21 feb 2027)
- **Depende de:** 4.17, 4.22, 4.23, 4.27, 4.28
- **Decisión pendiente:** —
- **Agentes:** auditor-mundo, probador
- **Skills:** roblox-dev:roblox-performance
- **Issue:**

**Objetivo:** que corra bien donde juega la mayoría.

**Entregables:**
- Medición en cada mapa y en el lobby con el simulador de Studio y con un teléfono de verdad
- Lista de lo que se tuvo que aligerar

**Criterio de salida:**
- [ ] 30 cuadros por segundo o más en el teléfono de prueba *(propuesta)*
- [ ] Todos los botones se alcanzan con el pulgar

**Bloque 4F · Mapas después de los tres**

### 4.30 · Pueblo de la Niebla
- **Fase:** 4
- **Tipo:** mapa
- **Etiquetas:** tarea, mapa, código
- **Área:** Mapas y arte
- **Semanas:** —
- **Depende de:** 4.19, 4.24
- **Decisión pendiente:** ¿entra al lanzamiento como cuarto mapa?
- **Agentes:** programador-luau, auditor-mundo, probador
- **Skills:** roblox-dev:roblox-performance
- **Issue:**

**Objetivo:** un mapa de zombies serio, de noche, sin dejar de ser para todas las edades.

**Entregables:**
- Mapa grande con calle, iglesia, panteón, gasolinera, milpa, granero y casas que se atraviesan
- Evento de niebla con campana, linternas para los humanos y ojos que brillan en los zombies
- `docs/mapas/pueblo.md`

**Criterio de salida:**
- [x] Se llega a todas las apariciones, power-ups, palancas y tirolesas
- [x] Durante la niebla solo se distinguen los ojos de los zombies y las linternas
- [ ] En un teléfono de verdad se ve el camino y no va lento

### 4.31 · Hospital en Cuarentena
- **Fase:** 4
- **Tipo:** mapa
- **Etiquetas:** tarea, mapa, código
- **Área:** Mapas y arte
- **Semanas:** —
- **Depende de:** 4.19, 4.24
- **Decisión pendiente:** ¿entra al lanzamiento?
- **Agentes:** programador-luau, auditor-mundo, probador
- **Skills:** roblox-dev:roblox-performance
- **Issue:**

**Objetivo:** un segundo mapa serio de noche, bajo techo y con varios pisos.

**Entregables:**
- Hospital de dos pisos con azotea y patio, elevador que se mueve, ductos y puertas que se abren con el apagón
- `docs/mapas/hospital.md`

**Criterio de salida:**
- [x] Se llega a todas las apariciones, power-ups, palancas y tirolesas
- [x] El elevador lleva al jugador sin aplastarlo ni dejarlo caer al hueco
- [ ] Una partida con varias personas usa los dos pisos y la azotea
- [ ] En un teléfono de verdad se ve el camino en el apagón y no va lento

### 4.32 · Salón Gigante
- **Fase:** 4
- **Tipo:** mapa
- **Etiquetas:** tarea, mapa, código
- **Área:** Mapas y arte
- **Semanas:** —
- **Depende de:** 4.19, 4.24
- **Decisión pendiente:** ¿entra al lanzamiento?
- **Agentes:** programador-luau, auditor-mundo, probador
- **Skills:** roblox-dev:roblox-performance
- **Issue:**

**Objetivo:** un mapa de día y colorido en el que el jugador es del tamaño de un lápiz.

**Entregables:**
- Salón de clases completo con mesas, librero, repisa y túneles, y evento del viento
- `docs/mapas/salon.md`

**Criterio de salida:**
- [ ] Se llega a todas las apariciones, power-ups, palancas y tirolesas (falta subir jugando a la repisa de juguetes)
- [x] El viento lleva al jugador de una mesa a otra y lo suelta al terminar
- [ ] Una partida con varias personas usa el piso, las mesas y las repisas
- [ ] En un teléfono de verdad no va lento

---

## Fase 5 — Pulido, monetización y beta

### 5.1 · Diseño de monetización y verificación de DevEx
- **Fase:** 5
- **Tipo:** diseño
- **Etiquetas:** tarea, diseño, marketing
- **Área:** Producción
- **Semanas:** S12–S13 (15 feb – 28 feb 2027)
- **Depende de:** 0.7
- **Decisión pendiente:** P6, P7, N1
- **Agentes:** growth-liveops, investigador
- **Skills:** roblox-monetization, roblox-player-psychology
- **Issue:** #40

**Objetivo:** un catálogo sin pay to win y cifras de DevEx verificadas.

**Entregables:**
- Catálogo: VIP cosmético, x2 monedas, paquetes de aspecto, gestos y espacio extra para lucir la colección, con precios *(propuesta)*. Los zombies coleccionables no se venden
- Requisitos para cobrar, ya verificados el 26 dic 2026: 30,000 Robux ganados, 13 años o más y 0.0038 USD por Robux ([DevEx](https://create.roblox.com/docs/production/monetization/developer-exchange))
- Decisiones P6 y P7 registradas (nada de cajas pagadas en el MVP)

**Criterio de salida:**
- [ ] Aprobado por el equipo

### 5.2 · Modo Estampida (condicional)
- **Fase:** 5
- **Tipo:** código
- **Etiquetas:** tarea, código
- **Área:** Programación
- **Semanas:** S22–S23 (26 abr – 9 may 2027)
- **Depende de:** 4.1, 2.2
- **Decisión pendiente:** P5
- **Agentes:** ruta de código
- **Skills:** roblox-dev:roblox-security
- **Issue:** #41

**Objetivo:** el segundo modo (solo si P5 = sí; si no, pasa a la Fase 7).

**Entregables:**
- Zonas seguras, silbato, cruce obligatorio, conversión al fallar

**Criterio de salida:**
- [ ] Ronda completa de Estampida en Local Server con 3

### 5.3 · Mapa de Estampida (condicional)
- **Fase:** 5
- **Tipo:** mapa
- **Etiquetas:** tarea, mapa
- **Área:** Mundo y arte
- **Semanas:** S22–S24 (26 abr – 16 may 2027)
- **Depende de:** 4.1
- **Decisión pendiente:** P5
- **Agentes:** disenador-juego, auditor-mundo
- **Skills:** roblox-dev:roblox-performance
- **Issue:** #42

**Objetivo:** el mapa del modo Estampida (solo si P5 = sí).

**Entregables:**
- Layout y mapa con zonas seguras en los extremos

**Criterio de salida:**
- [ ] Auditoría sin hallazgos altos

### 5.4 · Game Passes y Developer Products
- **Fase:** 5
- **Tipo:** código
- **Etiquetas:** tarea, código
- **Área:** Programación
- **Semanas:** S13 (22–28 feb 2027)
- **Depende de:** 5.1, 4.4
- **Decisión pendiente:** —
- **Agentes:** ruta de código (revisión final en opus)
- **Skills:** roblox-monetization, roblox-dev:roblox-datastores, roblox-dev:roblox-security
- **Issue:** #43

**Objetivo:** cobrar de forma correcta y segura.

**Entregables:**
- Pases con propiedad consultada en vivo; productos con `ProcessReceipt` idempotente (concede solo después de guardar)
- IDs por entorno en Config; los productos los crea una persona en el Creator Dashboard

**Criterio de salida:**
- [ ] Un recibo repetido no duplica la compra (prueba simulada en Studio)

### 5.5 · Primer minuto: zona de práctica y bienvenida
- **Fase:** 5
- **Tipo:** código
- **Etiquetas:** tarea, código, diseño
- **Área:** Programación
- **Semanas:** S23–S24 (3–16 may 2027)
- **Depende de:** 3.4, 4.5
- **Decisión pendiente:** —
- **Agentes:** ruta de código + disenador-juego
- **Skills:** roblox-player-psychology, roblox-dev:roblox-ui
- **Issue:** #44

**Objetivo:** que un jugador nuevo entienda el juego sin leer.

**Entregables:**
- Zona de práctica en el lobby (agarre y rescate con un muñeco) y bono de bienvenida

**Criterio de salida:**
- [ ] Una persona nueva vive el agarre y el rescate en menos de 30 s

### 5.6 · Traducción inglés/español
- **Fase:** 5
- **Tipo:** código
- **Etiquetas:** tarea, código, ui
- **Área:** Programación
- **Semanas:** S13–S14 (22 feb – 7 mar 2027)
- **Depende de:** 5.5
- **Decisión pendiente:** —
- **Agentes:** ruta de código + investigador (H-38)
- **Skills:** roblox-dev:roblox-ui
- **Issue:** #45

**Objetivo:** el juego completo en inglés y español.

**Entregables:**
- LocalizationTable y todos los textos de la UI traducidos

**Criterio de salida:**
- [ ] 100 % de los textos en ambos idiomas

### 5.7 · Auditoría antes de la beta
- **Fase:** 5
- **Tipo:** playtest
- **Etiquetas:** tarea, código, mapa
- **Área:** Pruebas y comunidad
- **Semanas:** S15 (8–14 mar 2027)
- **Depende de:** 5.4, 5.5, 5.6
- **Decisión pendiente:** —
- **Agentes:** auditor-mundo, probador
- **Skills:** roblox-dev:roblox-performance, roblox-dev:roblox-security
- **Issue:** #46

**Objetivo:** llegar a la beta sin problemas graves ni reglas rotas.

**Entregables:**
- `docs/auditorias/…`: móvil (StreamingEnabled, botones ≥ 44 px), rendimiento, `TextChatService`, sin enlaces externos, madurez "Minimal", PolicyService, modelos del Toolbox

**Criterio de salida:**
- [ ] Sin hallazgos críticos ni altos abiertos

### 5.8 · Analítica y lección del Creator Dashboard
- **Fase:** 5
- **Tipo:** código-pequeño
- **Etiquetas:** tarea, marketing, aprender
- **Área:** Producción
- **Semanas:** S14 (1–7 mar 2027)
- **Depende de:** 4.5, 4.17
- **Decisión pendiente:** —
- **Agentes:** growth-liveops, programador-luau, tutor
- **Skills:** roblox-analytics
- **Issue:** #47

**Objetivo:** medir desde el primer día de la beta.

**Entregables:**
- Eventos de embudo y de economía; `docs/aprendizaje/10-dashboard.md`

**Criterio de salida:**
- [ ] Eventos visibles en DEV

### 5.9 · Beta cerrada y redes
- **Fase:** 5
- **Tipo:** playtest
- **Etiquetas:** tarea, marketing, diseño
- **Área:** Pruebas y comunidad
- **Semanas:** S15–S16 (8 mar – 21 mar 2027)
- **Depende de:** 5.7, 0.7
- **Decisión pendiente:** —
- **Agentes:** probador (`/orquestador hotfix`)
- **Skills:** —
- **Issue:** #48

**Objetivo:** probar con desconocidos antes de lanzar.

**Entregables:**
- Beta con amigos y conocidos; errores como issues "Error"
- Cuentas de TikTok y Discord (las crea una persona)

**Criterio de salida:**
- [ ] 2 semanas sin errores graves y D1 medido → cerrar la fase como **v0.5.0**

### 5.10 · Requisitos de la cuenta para publicar
- **Fase:** 5
- **Tipo:** personas
- **Etiquetas:** tarea, entorno, marketing
- **Área:** Producción
- **Semanas:** S12–S13 (15 feb – 28 feb 2027)
- **Depende de:** —
- **Decisión pendiente:** N1
- **Agentes:** investigador
- **Skills:** roblox-monetization
- **Issue:**

**Objetivo:** que ningún trámite detenga la apertura.

**Entregables:**
- Edad comprobada y verificación en dos pasos en la cuenta dueña
- Elegir: 1,000 Robux reembolsables, o Plus/Premium 2 meses seguidos **(si es esta, empezar en enero)**
- Decidir si el dueño es la cuenta personal o un grupo (N1)
- Cuestionario de contenido contestado con la verdad

**Criterio de salida:**
- [ ] El panel de Roblox no marca nada pendiente para publicar

### 5.11 · Reserva de 4 semanas de contenido
- **Fase:** 5
- **Tipo:** mapa
- **Etiquetas:** tarea, arte, diseño
- **Área:** Mundo y arte
- **Semanas:** S14–S16 (1 mar – 21 mar 2027)
- **Depende de:** 4.13, 4.21
- **Decisión pendiente:** —
- **Agentes:** disenador-juego, growth-liveops
- **Skills:** roblox-liveops
- **Issue:**

**Objetivo:** no quedarnos sin nada que sacar, que es lo que creemos que le pasó a Duck Duck.

**Entregables:**
- 8 zombies nuevos (2 por semana) y 1 evento nuevo para un mapa que ya existe
- Todo listo y apagado, para encenderlo cada semana

**Criterio de salida:**
- [ ] Encender el contenido de una semana toma menos de 10 minutos

---

## Fase 6 — Lanzamiento

### 6.1 · Ícono y miniaturas
- **Fase:** 6
- **Tipo:** mapa
- **Etiquetas:** tarea, arte, marketing
- **Área:** Mundo y arte
- **Semanas:** S14–S15 (1 mar – 14 mar 2027)
- **Depende de:** 4.11, 4.21, 4.26
- **Decisión pendiente:** —
- **Agentes:** growth-liveops
- **Skills:** roblox-liveops
- **Issue:** #49

**Objetivo:** que la gente haga clic.

**Entregables:**
- Ícono 512×512 y 2–5 miniaturas 1920×1080, en 2 variantes para prueba A/B

**Criterio de salida:**
- [ ] Variantes listas y aprobadas

### 6.2 · Página del juego
- **Fase:** 6
- **Tipo:** diseño
- **Etiquetas:** tarea, marketing
- **Área:** Producción
- **Semanas:** S15 (8–14 mar 2027)
- **Depende de:** 4.10, 5.10
- **Decisión pendiente:** —
- **Agentes:** growth-liveops, investigador
- **Skills:** roblox-liveops
- **Issue:** #50

**Objetivo:** título, descripción y cuestionarios listos para publicar.

**Entregables:**
- Título y descripción en EN/ES, cuestionario de madurez, requisitos de DevEx vigentes

**Criterio de salida:**
- [ ] Textos aprobados, con fuentes para cada dato

### 6.3 · Códigos para creadores y servidores VIP
- **Fase:** 6
- **Tipo:** código
- **Etiquetas:** tarea, código
- **Área:** Programación
- **Semanas:** S16 (15–21 mar 2027)
- **Depende de:** 4.5
- **Decisión pendiente:** —
- **Agentes:** ruta de código
- **Skills:** roblox-dev:roblox-security
- **Issue:** #51

**Objetivo:** herramientas para que creadores de contenido prueben el juego.

**Entregables:**
- Códigos canjeables y servidores VIP gratis con panel para el dueño

**Criterio de salida:**
- [ ] Cada código se canjea una sola vez por cuenta

### 6.4 · Clips para TikTok y Shorts
- **Fase:** 6
- **Tipo:** aprender
- **Etiquetas:** tarea, marketing, aprender
- **Área:** Pruebas y comunidad
- **Semanas:** S16 (15–21 mar 2027)
- **Depende de:** 6.1
- **Decisión pendiente:** —
- **Agentes:** growth-liveops, tutor
- **Skills:** roblox-liveops
- **Issue:** #52

**Objetivo:** los primeros videos para el lanzamiento.

**Entregables:**
- 3 clips de 15–25 s (gancho en 0–3 s: la barra casi llena, el rescate de último segundo)
- `docs/aprendizaje/11-clips.md`

**Criterio de salida:**
- [ ] 3 clips listos para publicar

### 6.5 · Lanzamiento para todos
- **Fase:** 6
- **Tipo:** personas
- **Etiquetas:** tarea, marketing
- **Área:** Producción
- **Semanas:** S20–S25 (12 abr – 23 may 2027): en cuanto Roblox apruebe 6.6
- **Depende de:** 6.6, 6.3
- **Decisión pendiente:** —
- **Agentes:** probador, auditor-mundo (`/orquestador hotfix` durante 3 días)
- **Skills:** roblox-liveops
- **Issue:** #53

**Objetivo:** abrir el juego a todas las edades (lo hace una persona) y arreglar errores los primeros 3 días.

**Entregables:**
- Lista de publicación revisada, publicación y hotfixes

**Criterio de salida:**
- [ ] Juego público y estable → cerrar la fase como **v1.0.0**

### 6.6 · Apertura para mayores de 16
- **Fase:** 6
- **Tipo:** personas
- **Etiquetas:** tarea, marketing
- **Área:** Producción
- **Semanas:** S17–S20 (22 mar – 18 abr 2027)
- **Depende de:** 5.7, 5.9, 5.10, 5.11, 6.1, 6.2, 6.4
- **Decisión pendiente:** —
- **Agentes:** growth-liveops, probador (`/orquestador hotfix`)
- **Skills:** roblox-growth-design, roblox-liveops
- **Issue:**

**Objetivo:** juntar las 100 partidas que pide Roblox para abrir el juego a menores.

**Entregables:**
- Publicar para mayores de 16 (lo hace una persona)
- Cada semana: 1 actualización que ataque **el peor número** del panel
- Seguimiento de las 100 partidas en *Publish Settings → Manage Audience*

**Criterio de salida:**
- [ ] 100 partidas de jugadores distintos y muy activos en 60 días, aceptadas por Roblox
- [ ] Visita promedio de 12 minutos o más *(propuesta)* y sin errores graves

---

## Fase 7 — Live ops

### 7.1 · Rutina semanal de métricas
- **Fase:** 7
- **Tipo:** investigación
- **Etiquetas:** tarea, marketing
- **Área:** Producción
- **Semanas:** S17+ (desde el 22 mar 2027)
- **Depende de:** 6.6
- **Decisión pendiente:** —
- **Agentes:** growth-liveops
- **Skills:** roblox-growth-design, roblox-analytics
- **Issue:** #54

**Objetivo:** decidir con datos qué mejorar.

**Entregables:**
- `docs/metricas/AAAA-MM-DD.md` semanal: D1, D2–7, D8–28, tiempo de juego, días con amigos, ingresos

**Criterio de salida:**
- [ ] 4 informes semanales seguidos

### 7.2 · Ciclo de actualizaciones de 14 días
- **Fase:** 7
- **Tipo:** diseño
- **Etiquetas:** tarea, diseño
- **Área:** Todos
- **Semanas:** S19+ (desde el 5 abr 2027)
- **Depende de:** 6.6
- **Decisión pendiente:** —
- **Agentes:** growth-liveops, disenador-juego
- **Skills:** roblox-liveops
- **Issue:** #55

**Objetivo:** una actualización cada 2 semanas con 1 métrica objetivo.

**Entregables:**
- Plantilla del ciclo en `docs/liveops/` y la primera actualización

**Criterio de salida:**
- [ ] Primera actualización lista para publicar a los 14 días

### 7.3 · Evento de temporada
- **Fase:** 7
- **Tipo:** diseño
- **Etiquetas:** tarea, diseño, marketing
- **Área:** Producción
- **Semanas:** S26+ (desde el 24 may 2027)
- **Depende de:** 7.2
- **Decisión pendiente:** —
- **Agentes:** growth-liveops
- **Skills:** roblox-liveops
- **Issue:** #56

**Objetivo:** el primer evento de temporada y priorizar `docs/IDEAS.md`.

**Entregables:**
- Calendario en `docs/liveops/calendario.md` y diseño del evento

**Criterio de salida:**
- [ ] Evento con fechas aprobado

### 7.4 · Primera actualización: Humano Dorado
- **Fase:** 7
- **Tipo:** código
- **Etiquetas:** tarea, código, diseño
- **Área:** Programación
- **Semanas:** S18–S19 (29 mar – 11 abr 2027)
- **Depende de:** 6.6, 4.14
- **Decisión pendiente:** —
- **Agentes:** ruta de código + growth-liveops
- **Skills:** roblox-liveops
- **Issue:**

**Objetivo:** un momento que todos quieran grabar.

**Entregables:**
- Humano Dorado: aparece por sorpresa y todo el servidor lo persigue; quien lo consigue gana un zombie épico o mejor
- Último humano en pie: un poder por unos segundos para intentar la remontada
- Clip corto de cada uno

**Criterio de salida:**
- [ ] Pasa al menos una vez por cada 3 rondas *(propuesta)* y se entiende sin leer
