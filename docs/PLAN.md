# Plan del proyecto — "El Zombie"

> **Fase actual: 0 — Arranque** · Inicio: diciembre 2026 · Meta del MVP: junio 2027
> Este plan se revisa en cada llamada semanal. Los cambios al plan se registran en [DECISIONES.md](DECISIONES.md).

## Equipo y roles

Todos hacemos de todo, pero **cada área tiene una persona responsable** que decide en caso de duda y revisa los PR de esa área. Los roles pueden rotar al cambiar de fase.

| Persona | Usuario de GitHub | Área responsable | Disponibilidad |
|---|---|---|---|
| Mayk | MaykMenchaca | Producción (plan, tablero, publicar) | < 5 h/sem |
| _(nombre)_ | _(usuario)_ | _(por definir en la llamada)_ | < 5 h/sem |
| _(nombre)_ | _(usuario)_ | _(por definir en la llamada)_ | < 5 h/sem |

**Áreas a repartir:**
- **Producción**: plan, tablero, llamadas, publicar versiones.
- **Programación**: sistemas del juego en Luau (con ayuda de Claude).
- **Mundo y arte**: mapas, modelos low poly, skins, efectos, sonido.
- **Pruebas y comunidad**: playtests, encuestas, TikTok/Discord (desde la Fase 5).

## Ritmo de trabajo

Con menos de 5 h por persona a la semana, el ritmo es ligero pero constante:

| Cuándo | Qué | Duración |
|---|---|---|
| **Semanal** (día fijo) | Llamada: revisar tablero, mostrar avances (demo), decidir ideas, asignar tareas | 30–45 min |
| **Durante la semana** | Trabajo individual en tareas asignadas, por ramas y PRs | 2–4 h |
| **Cada 2 semanas** (desde Fase 2) | Playtest juntos en Studio o en el lugar de pruebas | 30 min |
| **Fin de fase** | Revisión: ¿se cumplió el criterio de salida? Versión en el CHANGELOG | En la llamada |

Regla de oro: **tareas pequeñas** (que quepan en 1–2 sesiones). Si una tarea es más grande, se divide.

---

## Fases

### Fase 0 — Arranque · diciembre 2026 (semanas 1–2)
**Objetivo:** que todos puedan abrir el proyecto y empezar a colaborar.

- [ ] Llamada de arranque (agenda abajo).
- [ ] Todos con cuentas de GitHub, Roblox (correo verificado) y Claude.
- [ ] Todos instalaron Git, Roblox Studio y la app de Claude, y clonaron el repo ([README](../README.md)).
- [ ] Repartir áreas y llenar la tabla de roles (primer PR de cada persona).
- [ ] Crear el tablero de GitHub Projects y los milestones (uno por fase).
- [ ] Proteger la rama `main` (solo por PR con 1 aprobación).
- [ ] Terminar los 2 cuadernos de NotebookLM y responder las preguntas **P1** de [PREGUNTAS.md](PREGUNTAS.md).
- [ ] Decidir: nombre definitivo, duración del agarre, si Estampida entra al MVP.

**Criterio de salida:** cada persona hizo al menos 1 PR fusionado y abrió el repo con Claude.
**Ayuda:** Superpowers `brainstorming` para cerrar decisiones; cuadernos de NotebookLM.

### Fase 1 — Aprender y preparar el entorno · diciembre 2026 – enero 2027
**Objetivo:** entender lo básico de Studio y Luau, y tener el código sincronizado repo ↔ Studio.

- [ ] Ruta de aprendizaje corta para cada persona (H-34): interfaz de Studio, Parts, scripts básicos, cliente vs servidor.
- [ ] Configurar **Rojo**, Wally, Selene y StyLua con `/roblox-dev:setup` (rama `chore/configurar-rojo`).
- [ ] Conectar Claude con Studio (MCP) en cada computadora.
- [ ] Crear el **lugar de pruebas** y el **lugar oficial** en Roblox; activar Team Create.
- [ ] Ejercicio: cada persona hace un "hola mundo" (por ejemplo, una parte que cambia de color al tocarla) desde el repo y lo ve en Studio.

**Criterio de salida:** los 3 pueden editar código en el repo y verlo en Studio. → **v0.1.0**
**Ayuda:** roblox-dev (`setup`, `roblox-architecture`); cuaderno de Herramientas (H-01 a H-04, H-27, H-35).

### Fase 2 — Prototipo gris · enero – febrero 2027
**Objetivo:** comprobar que la persecución es divertida, con bloques grises y sin arte.

- [ ] Ciclo de rondas: lobby → intermedio → ronda → resultados → reinicio (H-40).
- [ ] Elegir al Paciente Cero; 10 s de ventaja para los humanos.
- [ ] Tocar = zombie (versión simple, validada en el servidor).
- [ ] Condiciones de victoria (humanos sobreviven / zombies convierten a todos).
- [ ] Mapa gris de prueba con rutas en circuito.
- [ ] **Playtest** con al menos 4 personas (servidor local o lugar de pruebas).

**Criterio de salida:** en el playtest, la mayoría quiere jugar "otra ronda". → **v0.2.0**
**Ayuda:** Superpowers `writing-plans` + `executing-plans`; roblox-dev `new-system`, `roblox-security`.

### Fase 3 — Mecánica principal: agarre y rescate · febrero – marzo 2027
**Objetivo:** lo que hace único al juego.

- [ ] Agarre: ambos quietos + barra de conversión (H-33).
- [ ] Forcejeo con botón grande (móvil) o tecla.
- [ ] Rescate: aturde al zombie, impulso de velocidad, inmunidad breve.
- [ ] Controles y UI para **móvil** desde el principio.
- [ ] Pantalla de premios (Héroe de la ronda, Mejor zombie, Último sobreviviente).
- [ ] Playtest con 6 o más personas + mini encuesta.

**Criterio de salida:** hay al menos un "rescate épico" por partida y la gente lo comenta. → **v0.3.0**
**Ayuda:** roblox-dev `roblox-ui`, `roblox-performance`; skill `roblox-game-design`.

### Fase 4 — Contenido y progresión · marzo – abril 2027
**Objetivo:** darle motivo para volver.

- [ ] Mapa 1: **el patio de la escuela** en low poly.
- [ ] Monedas + guardado de datos (ProfileStore) (H-10, H-11).
- [ ] Tienda con 6 a 10 skins (humano, zombie, efecto de rescate).
- [ ] 2 habilidades por bando, con recarga (H-41).
- [ ] Sonidos y efectos básicos.

**Criterio de salida:** un jugador puede ganar monedas, comprar una skin, salir y encontrarla al volver. → **v0.4.0**
**Ayuda:** roblox-dev `roblox-datastores`; skills `roblox-monetization`, `roblox-player-psychology`.

### Fase 5 — Pulido y beta cerrada · mayo 2027
**Objetivo:** que funcione bien con desconocidos.

- [ ] Modo **Estampida** (si se decidió incluirlo).
- [ ] Traducción inglés/español (H-38).
- [ ] Optimización para móvil (H-19, H-23).
- [ ] Auditoría de seguridad y de compras (`roblox-security`, `/code-review`).
- [ ] Analítica básica: embudo de onboarding y economía (`roblox-analytics`).
- [ ] Beta cerrada con amigos y conocidos; crear cuentas de TikTok y Discord.

**Criterio de salida:** sin errores graves en 2 semanas de beta; D1 medido. → **v0.5.0**

### Fase 6 — Lanzamiento · junio 2027
**Objetivo:** publicar y conseguir los primeros jugadores.

- [ ] Ícono y miniaturas (skill `roblox-liveops`, V-26).
- [ ] Título y descripción en inglés y español.
- [ ] Lista de verificación de publicación (madurez del contenido, políticas, compras).
- [ ] Plan de videos para TikTok/Shorts (V-31, V-40, V-41).
- [ ] Lanzamiento público.

**Criterio de salida:** juego público y estable. → **v1.0.0**

### Fase 7 — Live ops · julio 2027 en adelante
**Objetivo:** crecer hacia la meta de DevEx.

- [ ] Actualización de contenido cada 2–4 semanas (mapas, skins, eventos).
- [ ] Revisar métricas cada semana (`roblox-growth-design`).
- [ ] Eventos de temporada (Día de Muertos, Navidad, regreso a clases).

---

## Agenda para la llamada de arranque (≈ 45 min)

1. **La idea** (10 min): contar la historia del juego del recreo y mostrar [CONCEPTO.md](CONCEPTO.md).
2. **Cómo vamos a trabajar** (10 min): este plan, el ritmo semanal, ramas y PRs ([CONTRIBUTING.md](../CONTRIBUTING.md)).
3. **Repartir áreas** (5 min): llenar la tabla de roles.
4. **Lluvia de ideas** (15 min): habilidades, skins, mapas, nombres. Todo se anota en [IDEAS.md](IDEAS.md), sin decidir todavía.
5. **Tareas para esta semana** (5 min): crear cuentas, instalar programas, clonar el repo, primer PR.
6. **Fijar el día de la llamada semanal.**
