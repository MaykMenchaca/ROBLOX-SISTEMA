# Plan del proyecto — "El Zombie"

> **Fase actual: 4 — Contenido y progresión** · Inicio: 30 nov 2026 · Meta del MVP: junio 2027
> **Avance al 22 dic 2026:** el código va adelantado al calendario, pero las fases 0 a 3 **no están cerradas**: faltan los pendientes del equipo (0.1–0.5, 0.7, 1.1, 1.7), la CI (1.5), los lugares de Roblox (1.6), los ejercicios de las lecciones (2.5, 3.7) y los playtests (2.6, 3.8). Lo que le falta a las tareas ya empezadas está anotado en su issue.
> **v3 (29 nov 2026):** plan por **fases y subfases** con agentes y orquestador. El detalle de cada subfase (objetivo, entregables, agentes, criterio de salida) está en **[plan/SUBFASES.md](plan/SUBFASES.md)**, y cada subfase es un issue del [tablero](https://github.com/users/MaykMenchaca/projects/1).
> Cómo trabajar una subfase con Claude: `/orquestador tarea #N` (ver [AGENTES.md](AGENTES.md)). Los cambios a este plan se registran en [DECISIONES.md](DECISIONES.md).

## Equipo y roles

Todos hacemos de todo, pero **cada área tiene una persona responsable** que decide en caso de duda y revisa los PR de esa área. Los roles pueden rotar al cambiar de fase.

| Persona | Usuario de GitHub | Área responsable | Disponibilidad |
|---|---|---|---|
| Mayk | MaykMenchaca | Producción (plan, tablero, publicar) | < 5 h/sem |
| _(nombre)_ | _(usuario)_ | _(por definir en la llamada)_ | < 5 h/sem |
| _(nombre)_ | _(usuario)_ | _(por definir en la llamada)_ | < 5 h/sem |

**Áreas:**
- **Producción**: plan, tablero, llamadas, decisiones, publicar versiones.
- **Programación**: sistemas del juego en Luau con ayuda del orquestador. Trabaja con **Rojo en su copia local**.
- **Mundo y arte**: mapas, modelos low poly, skins, efectos, sonido. Trabaja en **Team Create** en el lugar de construcción.
- **Pruebas y comunidad**: playtests, encuestas, beta, TikTok y Discord.

## Ritmo de trabajo

| Cuándo | Qué | Duración |
|---|---|---|
| **Semanal** (día fijo) | Llamada: `/orquestador estado`, demo, decisiones (briefs listos), aprobar compuertas, repartir tareas | 30–45 min |
| **Durante la semana** | Cada persona trabaja su subfase: `/orquestador siguiente` o `/orquestador tarea #N` | 2–4 h |
| **Cada 2 semanas** (desde Fase 2) | Playtest juntos | 30 min |
| **Fin de fase** | `/orquestador cerrar-fase N`: criterio de salida, versión en el CHANGELOG | En la llamada |

Regla de oro: **tareas pequeñas**. Si una subfase crece más de 8 tareas, el orquestador propone dividirla.

## Cómo trabajamos con Claude (resumen)

- **Orquestador** (`/orquestador`): coordina las subfases. Te pide aprobar el **diseño** (compuerta 1) y el **plan técnico** (compuerta 2); luego implementa, prueba y abre el PR solo.
- **9 agentes**: investigador, disenador-juego, arquitecto, programador-luau, probador, auditor-mundo, documentador, growth-liveops y tutor (+ `roblox-dev:roblox-reviewer`). Detalle en [AGENTES.md](AGENTES.md).
- **Siempre lo hace una persona:** aprobar y fusionar PRs, publicar en Roblox, crear pases o productos, gastar Robux, crear cuentas y decidir.

## Lo que nos dijo la investigación

1. **Retención antes que monetización:** el algoritmo de Roblox mide días jugados (D1, D2–7, D8–28), tiempo de juego y **días jugando con amigos**.
2. **El MVP es pequeño:** lobby, 3 mapas ([D-22](DECISIONES.md)), agarre de 3 s con forcejeo y rescate, guardado de monedas.
3. **Móvil primero:** más del 70 % juega en celular.
4. **Arquitectura simple:** ModuleScripts sin Knit, arranque único con `Services/`, el servidor decide todo.
5. **Rojo para el código, Team Create para los mapas**, y nunca mezclarlos.

**Lo que aprendimos haciéndolo:** las buenas prácticas para no rehacer trabajo están en [SKINS.md](SKINS.md) (pasos, errores, lista de revisión y reglas que valen para todo el juego).

Respuestas completas en [investigacion/](investigacion/). Las cifras *(propuesta)* son puntos de partida que se prueban en los playtests.

## Metas en números

| Meta | Valor | Nota |
|---|---|---|
| Duración media de la visita | > 15–20 min | *(propuesta)* |
| Para cobrar DevEx | 30,000 Robux **ganados** (≈ 43,000 en ventas, Roblox se queda el 30 %) | Tasa ≈ $0.0035–0.0038 por Robux: se verifica en 5.1 |
| Tráfico aproximado para 30,000 Robux/mes | ≈ 1,000 visitas diarias, 15–30 jugadores simultáneos | *(propuesta, sin cita)* |
| Requisitos de DevEx | 13+ años, identidad verificada, cuenta en buen estado | Se verifica en 5.1 y 6.2 |

---

## Fases

Cada línea es una subfase: **ID · título** (semanas). Detalle en [plan/SUBFASES.md](plan/SUBFASES.md).

### Fase 0 — Arranque · S1–S2 (30 nov – 13 dic 2026)
**Salida:** cada persona tiene 1 PR fusionado y abrió el repo con Claude.
- 0.1 · Llamada de arranque (S1) — #1
- 0.2 · Cuentas: GitHub, Roblox, Claude (S1) — #2
- 0.3 · Instalar y clonar (S1) — #3
- 0.4 · Primer PR de cada persona (S1–S2) — #4
- 0.5 · Colaboradores en el repo y el tablero (S1) — #5
- 0.6 · Preguntas P1 ✔ — #6
- 0.7 · Decisiones de arranque: nombre, Estampida, dueño y DevEx (S2) — #7
- 0.8 · Sistema de agentes y orquestador (S2) — #9

### Fase 1 — Aprender y entorno · S3–S7 (14 dic 2026 – 17 ene 2027) → v0.1.0
**Salida:** los 3 editan en el repo y lo ven en Studio; la CI pasa.
- 1.1 · Lecciones 01–03: Studio, Luau, cliente/servidor (S3–S5)
- 1.2 · Verificar herramientas, versiones y paquetes → `ENTORNO.md` (S3)
- 1.3 · Toolchain con Rokit (S4–S5)
- 1.4 · Estructura de Rojo y arranque único con `Services/` (S5–S6)
- 1.5 · Pruebas y CI (S6–S7)
- 1.6 · Lugares en Roblox: DEV, producción, construcción (S5–S6)
- 1.7 · Ejercicio final: Rojo, MCP y "hola mundo" (S7)

**Rutina de cada sesión de programación:** terminal 1 `rojo sourcemap ... --watch`, terminal 2 `rojo serve`, en Studio *Plugins → Rojo → Connect*. Antes de cada commit: `selene src/` y `stylua --check src/`.

### Fase 2 — Prototipo gris · S8–S11 (18 ene – 14 feb 2027) → v0.2.0
**Salida:** en el playtest, la mayoría quiere jugar "otra ronda".
- 2.1 · GDD v1 y arquitectura v1 (S8)
- 2.2 · RoundService y MapService (S9–S10)
- 2.3 · InfectionService simple (S10–S11)
- 2.4 · Mapa gris con circuito (S8–S10)
- 2.5 · Lección: leer un Service y revisar un PR (S9–S10)
- 2.6 · Playtest 1 (S11)

### Fase 3 — Agarre y rescate · S12–S16 (15 feb – 21 mar 2027) → v0.3.0
**Salida:** al menos 1 rescate épico por partida.
- 3.1 · Diseño del agarre (S12)
- 3.2 · PlayerStateService y MovementService (S12–S13)
- 3.3 · Agarre y forcejeo (S13–S14)
- 3.4 · Rescate (S14–S15)
- 3.5 · Barra, efectos y sonido (S15)
- 3.6 · Pantalla de premios (S15–S16)
- 3.7 · Lecciones: validar remotes y low poly (S13–S14)
- 3.8 · Playtest 2 (S16)

### Fase 4 — Contenido y progresión · S17–S21 (22 mar – 25 abr 2027) → v0.4.0
**Salida:** un jugador gana monedas, compra una skin, sale y la encuentra al volver.
- 4.1 · Diseño de progresión (S17)
- 4.2 · Patio: layout y construcción (S17–S19)
- 4.3 · Patio: arte y optimización (S19–S21)
- 4.4 · DataService con ProfileStore (S17–S18)
- 4.5 · Monedas, HUD y bono de grupo (S18–S19)
- 4.6 · Tienda y equipar skins (S19–S20)
- 4.7 · Arte de 6–10 skins (S17–S20) — **antes de empezar, leer [SKINS.md](SKINS.md)**
- 4.8 · SkillService: habilidades con recarga (S20–S21)
- 4.9 · Playtest 3 (S21)

### Fase 5 — Pulido, monetización y beta · S22–S26 (26 abr – 30 may 2027) → v0.5.0
**Salida:** 2 semanas de beta sin errores graves y D1 medido.
- 5.1 · Diseño de monetización y verificación de DevEx (S22)
- 5.2 · Modo Estampida *(si P5 = sí)* (S22–S23)
- 5.3 · Mapa de Estampida *(si P5 = sí)* (S22–S24)
- 5.4 · Game Passes y Developer Products (S23–S24)
- 5.5 · Primer minuto: zona de práctica y bienvenida (S23–S24)
- 5.6 · Traducción EN/ES (S24–S25)
- 5.7 · Auditoría antes de la beta (S24–S25)
- 5.8 · Analítica y lección del Dashboard (S25)
- 5.9 · Beta cerrada y redes (S25–S26)

### Fase 6 — Lanzamiento · S27–S30 (31 may – 27 jun 2027) → v1.0.0
**Salida:** juego público y estable.
- 6.1 · Ícono y miniaturas (S27–S28)
- 6.2 · Página del juego (S27)
- 6.3 · Códigos para creadores y servidores VIP (S28)
- 6.4 · Clips para TikTok y Shorts (S28–S29)
- 6.5 · Lanzamiento y 3 días de arreglos (S30)

### Fase 7 — Live ops · S31+ (desde el 28 jun 2027)
- 7.1 · Rutina semanal de métricas
- 7.2 · Ciclo de actualizaciones de 14 días
- 7.3 · Evento de temporada

**Si nos atrasamos**, pasan a la Fase 7 en este orden: 5.2 y 5.3 (Estampida) → 6.3 → 4.8 se reduce a 1 habilidad por bando.

---

## Investigación pendiente

El cuaderno no respondió estas preguntas: se cubren en las subfases indicadas.
- Saturación del género y críticas de los jugadores (V-01, V-03, V-47, V-48) → 2.1
- Benchmarks de retención D1/D7/D30 (V-08) → 5.8
- Ruta de aprendizaje y herramientas gratuitas de audio y video (H-34, H-36) → 1.1, 1.2
- Knockback, trampas, votación de mapas y entrada a mitad de ronda (H-40, H-41) → 2.2, 4.8

## Agenda para la llamada de arranque (≈ 45 min)

1. **La idea** (10 min): la historia del juego del recreo y [CONCEPTO.md](CONCEPTO.md).
2. **Cómo vamos a trabajar** (10 min): este plan, el [tablero](https://github.com/users/MaykMenchaca/projects/1), [CONTRIBUTING.md](../CONTRIBUTING.md) y el orquestador ([AGENTES.md](AGENTES.md)).
3. **Lo que dijo la investigación** (5 min): la sección de arriba.
4. **Repartir áreas** (5 min): llenar la tabla de roles.
5. **Lluvia de ideas** (10 min): habilidades, skins, mapas, nombres → [IDEAS.md](IDEAS.md).
6. **Tareas de la semana y día de la llamada semanal** (5 min).
