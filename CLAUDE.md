# ROBLOX-SISTEMA — Instrucciones para Claude

Este archivo lo leen las sesiones de Claude de **todo el equipo**. Aquí van solo reglas compartidas; las preferencias personales van en `CLAUDE.local.md` (no se sube a Git).

## El proyecto

- Juego de Roblox **"Atrapa al Humano"** (antes "El Zombie", [D-23](docs/DECISIONES.md)): infección por rondas con **agarre y rescate** y modo **Estampida**, con zombies coleccionables. Concepto completo: [docs/CONCEPTO.md](docs/CONCEPTO.md).
- Equipo de 2–3 personas **que están aprendiendo desde cero**, menos de 5 h/semana cada una, presupuesto $0. Meta: viralidad e ingresos (primer hito: cobrar DevEx). Meta: abrir a mayores de 16 en marzo de 2027 (D-26).
- Plan por fases y fase actual: [docs/PLAN.md](docs/PLAN.md). Subfases (fuente de verdad de los issues): [docs/plan/SUBFASES.md](docs/plan/SUBFASES.md). Decisiones tomadas: [docs/DECISIONES.md](docs/DECISIONES.md).
- **El repositorio es público:** nada de secretos, correos, teléfonos ni datos personales en archivos, issues o PRs.

## Cómo trabajar con este equipo

- **Responde siempre en español.** Los identificadores de código y los tipos de commit van en inglés.
- **Explica como a principiantes**: qué hace el código y por qué, sin jerga innecesaria. Si propones algo complejo, ofrece primero la versión más simple.
- **Respeta el alcance del MVP** de `docs/CONCEPTO.md`. Si una idea nueva lo amplía, anótala en `docs/IDEAS.md` en vez de implementarla.
- **No cambies decisiones de `docs/DECISIONES.md`** sin que el equipo lo pida; si algo las contradice, avisa.

## Control de cambios (obligatorio)

Detalle en [CONTRIBUTING.md](CONTRIBUTING.md). Resumen:

1. **Nunca trabajes directo en `main`.** Una rama por tarea: `feat/…`, `fix/…`, `docs/…`, `art/…`, `chore/…`.
2. **Commits con Conventional Commits**, descripción en español: `feat: agregar barra de agarre`, `fix: el rescate no aturdía al zombie`.
3. **Cada cambio visible para el jugador** se anota en `CHANGELOG.md` bajo `## [Sin publicar]`.
4. Los cambios entran a `main` **solo por pull request** con la plantilla y al menos una revisión de otra persona del equipo.
5. Antes de abrir un PR con código Luau, ejecuta la revisión (el orquestador lo hace con `roblox-dev:roblox-reviewer`; a mano: `/code-review`).

## Reglas técnicas de Roblox

- **El servidor manda**: toda lógica de juego (agarres, conversiones, monedas, compras) se decide y valida en el servidor. El cliente solo pide y muestra.
- **Nunca confíes en datos del cliente** en RemoteEvents: valida tipo, rango, distancia y frecuencia.
- **Datos del jugador** con una sola capa de guardado (ProfileStore o equivalente); nunca guardar desde varios lugares.
- **Compras**: conceder solo desde el `ProcessReceipt` del servidor. Cajas con rareza solo con probabilidades visibles y respetando `PolicyService`.
- **Apto para todas las edades**: sin sangre ni violencia realista; "armas" = juguetes que empujan.
- **Skins:** antes de crear o cambiar una, lee [docs/SKINS.md](docs/SKINS.md) y no la des por buena sin pasar su lista de revisión. Al cambiar el cuerpo, Roblox reemplaza todas las partes menos `HumanoidRootPart`: no guardes referencias a la cabeza ni a las manos.
- **Móvil primero**: botones grandes, UI escalable, rendimiento para teléfonos.
- **No uses modelos del Toolbox con scripts** sin revisarlos (pueden traer backdoors).
- **Arquitectura:** ModuleScripts sin Knit; un único arranque en `src/server/init.server.luau` que carga `Services/*` (`Init()` y luego `Start()`); controladores del cliente en `src/client/Controllers/`.
- **Un solo dueño por cosa:** la velocidad del personaje la cambia solo un `MovementService` (con modificadores); el estado del jugador vive en un atributo `State` puesto por el servidor (Libre, Agarrando, Atrapado, Aturdido, Inmune).
- **Limpieza:** todo estado temporal (agarres, habilidades) se limpia con Trove, también al morir o desconectarse.
- **APIs modernas:** `task.wait`, `task.spawn`, `task.delay`; nunca `wait()`, `spawn()` ni `delay()`.
- El código vive en el repo y se sincroniza a Studio con **Rojo** (se configura en la Fase 1 con `/roblox-dev:setup`). Los mapas viven en Studio (Team Create + historial de versiones).
- **Nunca conectar Rojo a un lugar compartido de Team Create:** borra las instancias que no estén en el disco de quien se conecta. Programar con Rojo en una copia local; construir mapas en el lugar de construcción.

## Studio MCP

- `.mcp.json` conecta Claude con el servidor MCP integrado de Roblox Studio (Windows). Solo funciona con Studio abierto y la opción *Enable Studio as MCP server* activa.
- **El código se edita solo en los archivos `.luau` del repo**, nunca con `multi_edit` en Studio: Rojo sobrescribe esos cambios y se saltan Git y los linters. Usa el MCP para **inspeccionar y probar**: buscar en el árbol del juego, leer la consola, iniciar o detener pruebas.
- **Antes de cambios grandes en Studio, pide al usuario guardar una versión del lugar.** Confirma en qué Studio/lugar trabajar si hay varios abiertos. `save_place` nunca publica; publicar lo hace una persona.

## Investigación

- Respuestas de los cuadernos de NotebookLM en [docs/investigacion/](docs/investigacion/). Las cifras, versiones y comandos marcados *(sin cita)* son hipótesis: verifícalos en la documentación oficial antes de usarlos. **No copies el código de ejemplo de ProfileStore/`ProcessReceipt` de esos documentos: tiene errores.**

## Agentes y orquestador

- El trabajo del juego se hace **por subfases** con la skill **`/orquestador`** (solo se activa al escribirla). Guía para personas: [docs/AGENTES.md](docs/AGENTES.md).
- **Compuertas:** el equipo aprueba el **diseño** y el **plan técnico**; después el orquestador implementa, prueba y abre el PR. **Fusionar, aprobar PRs, publicar en Roblox, crear pases o productos y gastar Robux lo hace siempre una persona.**
- **Agentes** (`.claude/agents/`): `investigador`, `disenador-juego`, `arquitecto` (opus), `programador-luau`, `probador`, `auditor-mundo`, `documentador` (haiku), `growth-liveops`, `tutor`; más `roblox-dev:roblox-reviewer` para revisar. Al despacharlos, pasa siempre el `model`.
- **Estas convenciones mandan sobre las plantillas de los plugins:** si `roblox-dev` (por ejemplo `setup` o `new-system`) propone `Systems/` u otra estructura, se adapta a `Services/` con `Init()/Start()`.
- **Planes de implementación:** en `docs/superpowers/plans/`, con encabezados exactos `### Task N:`; specs de diseño en `docs/superpowers/specs/`. Los ledgers de trabajo van en `.superpowers/` (no se versionan). Cuando una subfase queda fusionada, su plan se borra (sigue en el historial de Git) y su spec se queda.
- **Sin acumular archivos:** lo temporal va fuera del repo o en `build/`; los modelos 3D y dibujos de skins, en `modelos-3d/` (no se versiona). Para cargar código o un módulo en Studio: `bash scripts/dev/empaquetar.sh`, que borra su versión anterior.
- Tablero: `bash scripts/tablero/estado.sh`, `mover.sh` y `crear-issues.sh` (ver `.claude/skills/orquestador/references/tablero.md`).

## Skills y plugins del proyecto

| Para | Usa |
|---|---|
| Coordinar una subfase de principio a fin | **`/orquestador`** (`estado`, `siguiente`, `tarea #N`, `revisar #PR`, `aprender`…) |
| Lluvia de ideas, planes, ejecutar planes, depurar, verificar | **Superpowers** (`brainstorming`, `writing-plans`, `subagent-driven-development`, `systematic-debugging`, `verification-before-completion`) |
| Código Luau: arquitectura, seguridad, DataStores, UI, pruebas, crear sistemas | **roblox-dev** (`/roblox-dev:setup`, `/roblox-dev:new-system`, agente `roblox-reviewer`) |
| Diseño del juego, crecimiento, monetización, live ops, analítica, psicología del jugador | Skills de `.claude/skills/` (de roblox-brain): `roblox-game-design`, `roblox-growth-design`, `roblox-monetization`, `roblox-liveops`, `roblox-analytics`, `roblox-player-psychology` |
| Cabellos, peinados y accesorios de cabeza 3D para vender en Roblox (aparte del juego) | Skill **`cabellos-ugc`**: se activa sola con «hazme este peinado» y una imagen, o con `/cabellos-ugc` |
| Revisar un PR o los cambios actuales | **code-review** (`/code-review`) |
| Investigar con fuentes | Cuadernos de NotebookLM (skill personal `notebooklm`, opcional); preguntas en [docs/PREGUNTAS.md](docs/PREGUNTAS.md) |

## Documentos

- [docs/CONCEPTO.md](docs/CONCEPTO.md) — qué juego hacemos
- [docs/PLAN.md](docs/PLAN.md) — fases, roles, ritmo de trabajo y metas
- [docs/plan/SUBFASES.md](docs/plan/SUBFASES.md) — las 79 subfases con agentes y criterios de salida
- [docs/AGENTES.md](docs/AGENTES.md) — cómo trabajar con el orquestador y los agentes
- [docs/mapas/interactivo.md](docs/mapas/interactivo.md) — acuerdo entre modelos y código para los mapas interactivos
- [docs/SKINS.md](docs/SKINS.md) — cómo hacer skins bien a la primera: pasos, errores y lista de revisión
- [docs/SKINS-DESDE-DIBUJO.md](docs/SKINS-DESDE-DIBUJO.md) — pasar un dibujo de 4 vistas a modelo 3D (forma recomendada)
- [docs/DECISIONES.md](docs/DECISIONES.md) — decisiones tomadas y por qué
- [docs/IDEAS.md](docs/IDEAS.md) — ideas pendientes de evaluar
- [docs/PREGUNTAS.md](docs/PREGUNTAS.md) — banco de preguntas de investigación
- [CONTRIBUTING.md](CONTRIBUTING.md) — flujo de Git y revisión
- [CHANGELOG.md](CHANGELOG.md) — historial de cambios
