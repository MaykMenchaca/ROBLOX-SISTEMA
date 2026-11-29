# Plan del proyecto — "El Zombie"

> **Fase actual: 0 — Arranque** · Inicio: diciembre 2026 · Meta del MVP: junio 2027
> Este plan se revisa en cada llamada semanal. Los cambios al plan se registran en [DECISIONES.md](DECISIONES.md).
> **v2 (29 nov 2026):** ajustado con la investigación de los cuadernos de NotebookLM ([V](investigacion/V-desarrollo-monetizacion.md) · [H](investigacion/H-arquitectura-desarrollo.md)). Las cifras marcadas *(propuesta)* vienen del cuaderno sin fuente sólida: son puntos de partida para probar, no reglas.

## Equipo y roles

Todos hacemos de todo, pero **cada área tiene una persona responsable** que decide en caso de duda y revisa los PR de esa área. Los roles pueden rotar al cambiar de fase.

| Persona | Usuario de GitHub | Área responsable | Disponibilidad |
|---|---|---|---|
| Mayk | MaykMenchaca | Producción (plan, tablero, publicar) | < 5 h/sem |
| _(nombre)_ | _(usuario)_ | _(por definir en la llamada)_ | < 5 h/sem |
| _(nombre)_ | _(usuario)_ | _(por definir en la llamada)_ | < 5 h/sem |

**Áreas a repartir:**
- **Producción**: plan, tablero, llamadas, publicar versiones.
- **Programación**: sistemas del juego en Luau (con ayuda de Claude). Trabaja con **Rojo en su propia copia local**.
- **Mundo y arte**: mapas, modelos low poly, skins, efectos, sonido. Trabaja en **Team Create** en el lugar de construcción.
- **Pruebas y comunidad**: playtests, encuestas, TikTok/Discord (desde la Fase 5).

## Ritmo de trabajo

| Cuándo | Qué | Duración |
|---|---|---|
| **Semanal** (día fijo) | Llamada: revisar tablero, mostrar avances (demo), decidir ideas, asignar tareas | 30–45 min |
| **Durante la semana** | Trabajo individual en tareas asignadas, por ramas y PRs | 2–4 h |
| **Cada 2 semanas** (desde Fase 2) | Playtest juntos (servidor local con 2+ jugadores o lugar de pruebas) | 30 min |
| **Fin de fase** | Revisión: ¿se cumplió el criterio de salida? Versión en el CHANGELOG | En la llamada |

Regla de oro: **tareas pequeñas** (que quepan en 1–2 sesiones). Si una tarea es más grande, se divide.

## Lo que nos dijo la investigación (resumen)

1. **Retención antes que monetización.** El algoritmo de Roblox solo muestra juegos que retienen: mide días jugados (D1, D2–7, D8–28), tiempo de juego y **días jugando con amigos**. Brookhaven monetiza poco y retiene muchísimo.
2. **El MVP es pequeño:** lobby, 1 mapa clásico, 1 mapa de Estampida, agarre de 3 s con forcejeo y rescate, y guardado de monedas. "No esperen a tener 10 mapas o 50 skins."
3. **Móvil primero:** más del 70 % juega en celular.
4. **Arquitectura simple:** ModuleScripts sin Knit (su autor lo dejó), un arranque único que carga servicios, el servidor decide todo.
5. **Rojo para el código, Team Create para los mapas,** y nunca mezclarlos en el mismo lugar.

## Metas en números

| Meta | Valor | Nota |
|---|---|---|
| Duración media de la visita | > 15–20 min | *(propuesta)* |
| Para cobrar DevEx | 30,000 Robux **ganados** (≈ 43,000 en ventas, porque Roblox se queda el 30 %) | Tasa ≈ $0.0035–0.0038 por Robux: **verificar** |
| Tráfico aproximado para 30,000 Robux/mes | ≈ 1,000 visitas diarias, 15–30 jugadores simultáneos | *(propuesta, sin cita)* |
| Requisitos de DevEx | 13+ años, identidad verificada, cuenta en buen estado | **verificar** antes de la Fase 6 |

---

## Fases

### Fase 0 — Arranque · diciembre 2026 (semanas 1–2) · milestone en GitHub
**Objetivo:** que todos puedan abrir el proyecto y empezar a colaborar.

- [ ] Llamada de arranque (agenda abajo) — #1
- [ ] Todos con cuentas de GitHub, Roblox (correo verificado) y Claude — #2
- [ ] Todos instalaron Git, Roblox Studio y la app de Claude, y clonaron el repo — #3
- [ ] Repartir áreas y llenar la tabla de roles (primer PR de cada persona) — #4
- [ ] Agregar colaboradores en GitHub y en el tablero — #5
- [x] Crear el tablero, etiquetas, milestones y proteger `main`
- [x] Consultar los cuadernos de NotebookLM con las preguntas **P1** — #6
- [ ] Decisiones pendientes de [DECISIONES.md](DECISIONES.md) — #7

**Criterio de salida:** cada persona hizo al menos 1 PR fusionado y abrió el repo con Claude.

### Fase 1 — Aprender y preparar el entorno · diciembre 2026 – enero 2027
**Objetivo:** entender lo básico de Studio y Luau, y tener el código sincronizado repo ↔ Studio.

**Aprender**
- [ ] Ruta corta para cada persona: interfaz de Studio, Parts, scripts, cliente vs servidor. *(El cuaderno no dio una ruta: usar los tutoriales oficiales del Creator Hub y pedir a Claude explicaciones paso a paso.)*

**Herramientas** (rama `chore/configurar-rojo`, con `/roblox-dev:setup`)
- [ ] Instalar **Rokit** y, con él: `rojo`, `wally`, `selene`, `stylua`, `luau-lsp`. Tomar las **versiones de los releases actuales**, no las del cuaderno (se contradice).
- [ ] Archivos raíz: `rokit.toml`, `wally.toml` (Trove, Signal, Promise; ProfileStore como dependencia del servidor), `selene.toml` (`std = "roblox"`), `stylua.toml`, `.luaurc` (`languageMode: strict`), `.vscode/settings.json` (luau-lsp con `sourcemap.json`).
- [ ] `default.project.json`: `src/shared` → `ReplicatedStorage.Shared`, `Packages` → `ReplicatedStorage.Packages`, `src/server` → `ServerScriptService.Server`, `ServerPackages` → `ServerScriptService`, `src/client` → `StarterPlayerScripts`.
- [ ] Verificar `.gitignore`: ignorar `Packages/`, `ServerPackages/`, `sourcemap.json`, `build/`; **sí versionar `wally.lock`** y `.vscode/settings.json`.
- [ ] CI gratuita en GitHub Actions: `stylua --check`, `selene`, `rojo build` en cada PR.

**Lugares en Roblox**
- [ ] Dos experiencias: **pruebas (staging)** y **producción**. Los DataStores de pruebas con sufijo `_DEV`.
- [ ] Un **lugar de construcción** con Team Create para los mapas. **Nunca conectar Rojo a un lugar compartido de Team Create** (borra lo que no está en el disco de quien se conecta).
- [ ] Activar *Game Settings → Security → Enable Studio Access to API Services* en pruebas.

**Claude + Studio**
- [ ] Conectar el MCP de Studio en cada computadora. Regla: **Claude edita solo archivos `.luau` del repo**; el MCP se usa para **inspeccionar y probar** (árbol del juego, consola, iniciar/detener pruebas). Guardar el lugar antes de cada sesión con IA.

- [ ] Ejercicio: cada persona hace un "hola mundo" desde el repo y lo ve en Studio.

**Rutina de cada sesión:** terminal 1 `rojo sourcemap ... --watch`, terminal 2 `rojo serve`, en Studio *Plugins → Rojo → Connect*. Antes de cada commit: `selene src/` y `stylua --check src/`.

**Criterio de salida:** los 3 pueden editar código en el repo y verlo en Studio; la CI pasa. → **v0.1.0**

### Fase 2 — Prototipo gris · enero – febrero 2027
**Objetivo:** comprobar que la persecución es divertida, con bloques grises.

- [ ] Arranque único del servidor (`src/server/init.server.luau`) que carga `Services/*` con `Init()` y `Start()`.
- [ ] **RoundService**: lobby → intermedio (15–20 s) → cuenta regresiva (3–5 s) → ronda (120–180 s) → resultados (3–5 s) → reinicio. Mínimo 2 jugadores. *(tiempos: propuesta)*
- [ ] Paciente Cero: **1 zombie hasta 14 jugadores, 2 desde 15, máximo 3 con más de 20**. 10 s de ventaja para los humanos. *(propuesta)*
- [ ] **InfectionService** versión simple: tocar = zombie, validado en el servidor (distancia entre `HumanoidRootPart`).
- [ ] Condiciones de victoria y mapa gris con rutas en circuito.
- [ ] Playtest: *Test → Local Server* con 2+ jugadores, y luego con 4+ personas en el lugar de pruebas.

**Criterio de salida:** en el playtest, la mayoría quiere jugar "otra ronda". → **v0.2.0**

### Fase 3 — Mecánica principal: agarre y rescate · febrero – marzo 2027
**Objetivo:** lo que hace único al juego.

- [ ] Estado replicado por personaje (atributo `State`): **Libre, Agarrando, Atrapado, Aturdido, Inmune**.
- [ ] Sesión de agarre en el servidor (`{Zombie, Victima, Trove, TiempoRestante}`) con temporizador de 3 s que se cancela al limpiar.
- [ ] Inmovilizar desde el servidor (anclar + `WeldConstraint`), no solo con `WalkSpeed`.
- [ ] **MovementService** como único dueño de la velocidad (para que el Sprint no rompa un agarre).
- [ ] Forcejeo con `ContextActionService` (botón táctil en móvil) y límite de 0.2–0.25 s entre toques en el servidor.
- [ ] Rescate: aturde al zombie, impulso de velocidad, inmunidad breve (1.5–2 s, a decidir).
- [ ] Limpiar el agarre si alguien muere o se desconecta; un zombie aturdido no puede agarrar.
- [ ] Remotes solo de intención: `RequestGrab`, `RequestStruggle`, `RequestRescue`; el servidor valida tipo, frecuencia, equipo, estado y distancia.
- [ ] Pantalla de premios (Héroe de la ronda, Mejor zombie, Último sobreviviente). Playtest con 6+ personas.

**Criterio de salida:** hay al menos un "rescate épico" por partida y la gente lo comenta. → **v0.3.0**
**Ayuda:** roblox-dev `roblox-security`, `roblox-ui`; [H-arquitectura §F2](investigacion/H-arquitectura-desarrollo.md).

### Fase 4 — Contenido y progresión · marzo – abril 2027
**Objetivo:** darle motivo para volver.

- [ ] Mapa 1: **el patio de la escuela** en low poly (Team Create → versión guardada con notas → PR con el número de versión).
- [ ] **Mapa de Estampida** (el cuaderno recomienda que entre al MVP; pendiente en [DECISIONES.md](DECISIONES.md)).
- [ ] **DataService** con ProfileStore: `Coins`, `RoundsWon`, `Infections`, `EquippedSkin`, `Inventory`, `SchemaVersion`; guardar al salir y en `BindToClose`. *(No copiar el código de ejemplo del cuaderno: tiene errores.)*
- [ ] Tienda con 6–10 skins ganadas con monedas (100–500 monedas *(propuesta)*).
- [ ] 2 habilidades por bando con recarga.
- [ ] Recompensa por unirse al **grupo de Roblox** (+10 % monedas *(propuesta)*).

**Criterio de salida:** un jugador gana monedas, compra una skin, sale y la encuentra al volver. → **v0.4.0**

### Fase 5 — Pulido, monetización y beta cerrada · mayo 2027
**Objetivo:** que funcione bien con desconocidos.

- [ ] Monetización inicial (sin pay to win, **sin cajas pagadas en el MVP**): x2 Monedas (149–199 R$), VIP cosmético (199–299 R$), skins exclusivas (99–199 R$) *(precios: propuesta)*. `ProcessReceipt` revisado con `/code-review`.
- [ ] Decidir: ¿se venden monedas por Robux? Si sí, **ninguna caja puede usar esas monedas** sin cumplir las reglas de artículos aleatorios pagados.
- [ ] Móvil: `StreamingEnabled`, precarga del mapa, botones de al menos 44×44 px.
- [ ] Chat solo con `TextChatService`; **sin enlaces externos** (Discord, webs) dentro del juego.
- [ ] Cuestionario de madurez del contenido → objetivo **"Minimal"** (violencia leve y de caricatura).
- [ ] Traducción inglés/español. Analítica básica (`roblox-analytics`).
- [ ] Beta cerrada; crear cuentas de TikTok y Discord.

**Criterio de salida:** sin errores graves en 2 semanas de beta; D1 medido. → **v0.5.0**

### Fase 6 — Lanzamiento · junio 2027
- [ ] Ícono (512×512) y 2–5 miniaturas (1920×1080) con pruebas A/B en el Creator Dashboard.
- [ ] Título y descripción en inglés y español.
- [ ] Verificar requisitos y tasa de **DevEx** en la documentación oficial.
- [ ] Lanzar pronto y **usar los primeros 3 días para arreglar errores**.
- [ ] Códigos para creadores de contenido y servidores VIP gratis.
- [ ] Clips de 15–25 s: gancho en 0–3 s (la barra a punto de llenarse), **el rescate de último segundo**, el caos de la Estampida.

**Criterio de salida:** juego público y estable. → **v1.0.0**

### Fase 7 — Live ops · julio 2027 en adelante
- [ ] Actualización **cada 14 días** (mapas, skins, eventos).
- [ ] Revisar cada semana: D1, D2–7, D8–28, tiempo de juego, días con amigos (`roblox-growth-design`).
- [ ] Eventos de temporada (Día de Muertos, Navidad, regreso a clases).

---

## Investigación pendiente

El cuaderno no respondió estas preguntas: hay que buscarlas en la documentación oficial o agregar fuentes a los cuadernos.
- Saturación del género y qué critican los jugadores de juegos de persecución (V-01, V-03, V-47, V-48).
- Benchmarks de retención D1/D7/D30 (V-08).
- Ruta de aprendizaje para principiantes y herramientas gratuitas de sonido y video (H-34, H-36).
- Knockback, trampas, votación de mapas y jugadores que entran a mitad de ronda (H-40, H-41).

## Agenda para la llamada de arranque (≈ 45 min)

1. **La idea** (10 min): contar la historia del juego del recreo y mostrar [CONCEPTO.md](CONCEPTO.md).
2. **Cómo vamos a trabajar** (10 min): este plan, el ritmo semanal, ramas y PRs ([CONTRIBUTING.md](../CONTRIBUTING.md)), el [tablero](https://github.com/users/MaykMenchaca/projects/1).
3. **Lo que dijo la investigación** (5 min): la sección de resumen de arriba.
4. **Repartir áreas** (5 min): llenar la tabla de roles.
5. **Lluvia de ideas** (10 min): habilidades, skins, mapas, nombres. Todo se anota en [IDEAS.md](IDEAS.md), sin decidir todavía.
6. **Tareas para esta semana y día de la llamada semanal** (5 min).
