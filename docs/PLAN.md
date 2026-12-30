# Plan del proyecto — "Atrapa al Humano"

> **Fase actual: 4 — Contenido, gancho y mundo vivo** · Inicio: 30 nov 2026 · Meta: abrir a mayores de 16 a finales de marzo de 2027 y a todos en abril o mayo *(propuesta)*
> **v4 (26 dic 2026):** nombre nuevo, zombies coleccionables, mapas vivos, lobby nuevo y apertura en dos pasos ([D-23 a D-26](DECISIONES.md)). El porqué está en [competencia-y-lanzamiento.md](investigacion/competencia-y-lanzamiento.md).
> **Cambio de rumbo (28 dic 2026, [D-27](DECISIONES.md)):** primero mapas y lobby; los coleccionables quedan en pausa.
> **Lo que sigue abierto de antes:** pendientes del equipo (0.1–0.5, 0.7, 1.1, 1.7), la CI (1.5), los lugares de Roblox (1.6), ejercicios (2.5, 3.7) y los playtests 2.6 y 3.8, que se hacen dentro de la gran prueba (4.9).
> El detalle de cada subfase está en **[plan/SUBFASES.md](plan/SUBFASES.md)** y cada una es una tarjeta del [tablero](https://github.com/users/MaykMenchaca/projects/1). Para trabajar una con Claude: `/orquestador tarea #N` ([AGENTES.md](AGENTES.md)).

## El plan en una página

| Orden | Bloque | Qué logra | No se avanza hasta que… |
|---|---|---|---|
| 1 | **4A · Identidad** | Nombre nuevo en todo el juego. La miniatura va al final, con las demás imágenes | El letrero y la pantalla dicen "Atrapa al Humano" |
| 2 | **4B · Zombies coleccionables** (en pausa, D-27) | El motivo para volver mañana | El equipo decida retomarlos |
| 3 | **4C · Mapas vivos** | Mapas grandes que cambian a media ronda | Los eventos corren 20 veces sin fallar |
| 4 | **4D · Lobby "La Plaza"** (construido) | Votar y no aburrirse esperando | Probado en teléfono y con varios jugadores |
| 5 | **4E · Gran prueba con amigos** | Saber si divierte | La mayoría pide otra ronda sin que se la ofrezcas |
| 6 | **Fase 5 · Tienda y beta** | Cobrar bien, medir y dos idiomas | 2 semanas sin errores graves |
| 7 | **Fase 6 · Apertura en dos pasos** | Primero mayores de 16, luego todos | Roblox acepta las 100 partidas |
| 8 | **Fase 7 · Mantenerlo vivo** | Algo nuevo cada semana | No termina |

**Si falta tiempo**, se recorta en este orden: 4.28 (tabla y ronda en vivo) → 4.23 (arcade pinball) → 6.3 (códigos). **No se recortan** 4.21 ni 5.11: son lo que nos separa de Duck Duck.

## Con qué se hace cada diseño 3D

| Qué | Herramienta | Por qué |
|---|---|---|
| Maquetas de mapas y del lobby para aprobar | **Blender** | Foto desde arriba y desde los ojos del jugador, en minutos |
| Los 10 zombies, los humanos del mapa, plantas y formas redondas | **Blender** | Control de triángulos, colores y textura |
| Piezas duras con partes que se mueven: garra, palancas, cápsulas, puertas, campana | **3D Builds** para la forma y **Blender** para aligerarla y pintarla | 3D Builds arma bien piezas mecánicas, pero no está pensado para juegos: da colores lisos y puede salir muy pesado (un cabello salió de 244,544 triángulos) |
| Personajes desde un dibujo de 4 vistas | Programa propio + Blender | Ya funciona: [SKINS-DESDE-DIBUJO.md](SKINS-DESDE-DIBUJO.md) |
| Paredes, pisos, casas y rampas | **Piezas de Studio** con un constructor en `scripts/map/` | Ligeras, con buen choque y fáciles de cambiar |

**Los 5 pasos de siempre:** boceto → una muestra → foto y visto bueno → el resto → prueba en Studio y en teléfono.
**Reglas:** todo original; nada de armas; los archivos 3D van en `modelos-3d/`, que no se sube a GitHub; máximo 20,000 triángulos por malla según [Roblox](https://create.roblox.com/docs/art/modeling/specifications), y nosotros nos quedamos muy por debajo.

## Qué le toca a cada quien

| Claude | Mayk (nadie más puede hacerlo) |
|---|---|
| Diseño, código, modelos, mapas, pruebas en Studio, documentos y PRs | Escoger entre muestras de estilo (4.11, 4.13, 4.20, 4.25) |
| Guiones y capturas para clips | Comprobar su edad y activar la verificación en dos pasos (5.10) |
| Leer el panel y proponer el arreglo de la semana | Pagar o suscribirse, publicar y crear los pases |
| Avisar si algo no cumple su condición | Juntar a 6–12 amigos para la gran prueba y grabar clips |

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
2. **El MVP:** lobby, 3 mapas ([D-22](DECISIONES.md)), agarre de 3 s con forcejeo y rescate, y guardado de monedas. Los zombies coleccionables ([D-24](DECISIONES.md)) están en pausa ([D-27](DECISIONES.md)).
3. **Móvil primero:** más del 70 % juega en celular.
4. **Arquitectura simple:** ModuleScripts sin Knit, arranque único con `Services/`, el servidor decide todo.
5. **Rojo para el código, Team Create para los mapas**, y nunca mezclarlos.

**Lo que aprendimos haciéndolo:** las buenas prácticas para no rehacer trabajo están en [SKINS.md](SKINS.md) (pasos, errores, lista de revisión y reglas que valen para todo el juego).

Respuestas completas en [investigacion/](investigacion/). Las cifras *(propuesta)* son puntos de partida que se prueban en los playtests.

## Metas en números

| Meta | Valor | Nota |
|---|---|---|
| Duración media de la visita | > 15–20 min | *(propuesta)* |
| Para cobrar DevEx | 30,000 Robux **ganados** (≈ 43,000 en ventas, Roblox se queda el 30 %) | 0.0038 USD por Robux: 30,000 son unos 114 USD. [Verificado el 26 dic 2026](https://create.roblox.com/docs/production/monetization/developer-exchange) |
| Tráfico aproximado para 30,000 Robux/mes | ≈ 1,000 visitas diarias, 15–30 jugadores simultáneos | *(propuesta, sin cita)* |
| Requisitos de DevEx | 13 años o más, nombre legal, correo verificado y formulario de impuestos | Mismo enlace |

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

### Fase 4 — Contenido, gancho y mundo vivo · hasta el 21 feb 2027 → v0.4.0
**Salida:** en la gran prueba, la mayoría pide otra ronda.

**Ya programado; falta probarlo jugando:** 4.1 · Progresión ✔ — 4.2 y 4.3 · Patio — 4.4 · Guardado — 4.5 · Monedas — 4.6 · Tienda — 4.7 · Skins ([SKINS.md](SKINS.md)) — 4.8 · Habilidades. También 5.2, 5.3 y 5.5.

**4A · Identidad**
- 4.10 · Cambiar el nombre a "Atrapa al Humano" (S5) ✔

**4B · Zombies coleccionables**
- 4.12 · Diseño: rarezas, reglas y economía (S5–S6) ✔
- 4.14 · Humanos del juego dentro de la ronda (S6–S7) ✔ (apagado por D-27)
- 4.18 · Bots de prueba (S7)
- 4.15 · Colección guardada y monedas mientras no estás (en pausa por D-27)
- 4.16 · Tu espacio y el álbum (en pausa por D-27)
- 4.17 · Primera captura en el primer minuto (en pausa por D-27)

**4C · Mapas vivos**
- 4.19 · Sistema de eventos y piezas interactivas (S8–S9)
- 4.20 · Piezas 3D de los mapas (S8–S9)
- 4.21 · Ciudad invadida: metro y apagón (S9) · jugable; falta el teléfono
- 4.24 · Votación de mapa ✔
- 4.22 · Esmeralda grande con marea (S10) · jugable; falta el teléfono
- 4.23 · Arcade pinball (S10–S11) · jugable; falta el teléfono
- 4.30 · Pueblo de la Niebla · jugable; falta el teléfono
- 4.31 · Hospital en Cuarentena · jugable; falta probarlo con más gente y en teléfono
- 4.32 · Salón Gigante · jugable; falta probarlo con más gente y en teléfono

**4D · Lobby "La Plaza"**
- 4.25 · Diseño de La Plaza ✔
- 4.26 · Construir La Plaza ✔ (falta teléfono y varios jugadores)
- 4.27 · Circuito de espera ✔ (sin monedas)
- 4.28 · Mejores de la semana y ronda en vivo ✔ (falta ver el guardado real, ya publicado)

**4E · Probar todo junto**
- 4.29 · Revisión en teléfono (S12)
- 4.9 · Gran prueba con amigos (S12)

**Imágenes, al final**
- 4.13 · Modelos 3D de los otros 8 zombies (S11–S13); mientras, se usan los 2 que ya están hechos
- 4.11 · Boceto de ícono y miniatura (S12–S13)

### Fase 5 — Tienda, medición y beta · S12–S16 (15 feb – 21 mar 2027) → v0.5.0
**Salida:** 2 semanas de beta con amigos sin errores graves.
- 5.10 · Requisitos de la cuenta para publicar (S12–S13)
- 5.1 · Qué vender y a cuánto (S12–S13)
- 5.4 · Pases y productos (S13)
- 5.6 · Inglés y español (S13–S14)
- 5.8 · Medir dónde se va la gente (S14)
- 5.11 · Reserva de 4 semanas de contenido (S14–S16)
- 5.7 · Auditoría antes de la beta (S15)
- 5.9 · Beta cerrada y redes (S15–S16)

### Fase 6 — Apertura en dos pasos · S14–S25 (1 mar – 23 may 2027) → v1.0.0
**Salida:** el juego está abierto a todas las edades y es estable.
- 6.1 · Ícono y miniaturas finales (S14–S15)
- 6.2 · Página del juego (S15)
- 6.3 · Códigos y servidores VIP (S16)
- 6.4 · Clips para TikTok y Shorts (S16)
- 6.6 · **Apertura para mayores de 16** (S17–S20)
- 6.5 · **Lanzamiento para todos**, en cuanto Roblox lo apruebe (S20–S25)

### Fase 7 — Mantenerlo vivo · desde S17
- 7.1 · Revisar los números cada semana
- 7.4 · Primera actualización: Humano Dorado (S18–S19)
- 7.2 · Actualizaciones: zombies nuevos cada semana y un cambio grande cada 14 días
- 7.3 · Evento de temporada

## Riesgos y qué haremos

| Riesgo | Señal | Qué hacemos |
|---|---|---|
| Lanzar y que no haya con quién jugar | Rondas con 1 o 2 personas | Los humanos del juego llenan el mapa (4.14); cruces y premios pensados para poca gente |
| Que entren y se vayan rápido | Se van antes de 60 segundos | Arreglar el primer minuto (4.17) antes de hacer más contenido |
| Que no regresen al día siguiente | Regresan menos que en juegos parecidos, según el panel de Roblox | Revisar rarezas y monedas (4.12), no agregar mapas |
| No juntar las 100 partidas en 60 días | Menos de 25 a las 2 semanas *(propuesta)* | Clips, amigos y mejor miniatura; el conteo sigue |
| Quedarnos sin contenido | La reserva baja de 2 semanas | Parar funciones nuevas y rellenar la reserva |
| Que alguien reclame parecido con otra obra | Dudas al comparar | Rehacerlo antes de publicar (4.22) |

**Sin promesas:** el plan mejora las probabilidades, no asegura ganancias.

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
