# Banco de preguntas — ROBLOX-SISTEMA

Este documento organiza **todo lo que necesitamos saber** antes y durante la creación del juego.
Las respuestas se consolidarán en los documentos de diseño y técnicos del proyecto (ver [Parte D](#parte-d--documentos-que-saldrán-de-las-respuestas)).

## Estado de la investigación (29 nov 2026)

Se consultaron los dos cuadernos con agentes (21 consultas). Respuestas completas:
- **V** → [investigacion/V-desarrollo-monetizacion.md](investigacion/V-desarrollo-monetizacion.md)
- **H** → [investigacion/H-arquitectura-desarrollo.md](investigacion/H-arquitectura-desarrollo.md)

Leyenda: `[x]` + 📄 respondida · `[x]` + ◐ respondida en parte · ⚠️ el cuaderno no la respondió · sin marca = aún no se ha preguntado.

> ⚠️ **Calidad de las fuentes:** parte de las fuentes de los cuadernos parecen informes generados por IA (citas `[cite: N]`). Las cifras, versiones y comandos marcados *(sin cita)* son **hipótesis**: verifícalos en la documentación oficial de Roblox antes de usarlos. El código de ejemplo de H5 (ProfileStore y `ProcessReceipt`) **tiene errores**: no copiarlo tal cual.

## Cómo se usa

1. **Parte A** la respondes tú: son decisiones que solo tú puedes tomar.
2. **Partes B y C** se le preguntan a los cuadernos de NotebookLM (Claude las hace con la skill `notebooklm`).
3. Cada respuesta se resume y se marca `[x]`. Las respuestas completas van a los documentos de la Parte D.
4. Prioridad: **P1** = necesaria antes de empezar el MVP · **P2** = necesaria antes del lanzamiento · **P3** = para después del lanzamiento.

Cuadernos:

| Clave | Cuaderno | Enlace |
|---|---|---|
| **V** | Desarrollo y Monetización en Roblox (42 fuentes) | [abrir](https://notebooklm.google.com/notebook/c4e23487-d660-4095-bf92-61ee42e611e1) |
| **H** | Arquitectura y Desarrollo en Roblox (24 fuentes) | [abrir](https://notebooklm.google.com/notebook/3844ce0a-1c8b-45f7-a2c7-c40a402a2186) |

---

## Parte A — Preguntas para ti (decisiones del proyecto)

### A1. Tú y tus recursos
- [x] **A-01 (P1)** ¿Qué experiencia tienes? → **Ninguna** (ni programación ni Roblox Studio).
- [x] **A-02 (P1)** ¿Trabajarás solo o con más personas? → **Tú + 1 o 2 personas; todos hacen de todo** (arte y 3D, programación, pruebas, marketing).
- [x] **A-03 (P1)** ¿Cuántas horas a la semana? → **Menos de 5** por persona.
- [x] **A-04 (P1)** ¿Presupuesto? → **$0** (todo gratis, marketing orgánico).
- [x] **A-05 (P1)** ¿Roblox Studio y cuenta verificada? → **Nada aún.**
- [x] **A-06 (P2)** ¿Cuentas de TikTok, YouTube o Discord? → **Ninguna aún.**

### A2. Visión del juego
- [x] **A-07 (P1)** ¿Género? → **Infección / tag asimétrico con agarre y rescate: "El Zombie"** (ver [CONCEPTO.md](CONCEPTO.md)). Primero se había elegido combate/PvP; se corrigió al describir la idea.
- [x] **A-08 (P1)** ¿Interacción? → **Competitivo y cooperativo.**
- [x] **A-09 (P1)** ¿Público objetivo? → **Todas las edades.**
- [x] **A-10 (P1)** ¿Idioma? → **Inglés y español.**
- [x] **A-11 (P1)** ¿Estilo visual? → **Caricatura / low poly.**
- [x] **A-12 (P2)** ¿Tipo de skins? → **Armas, personaje, efectos y mascotas.**
- [x] **A-13 (P2)** ¿Gacha o cajas con rareza? → **Lo decide la investigación** (V-11, V-24).
- [x] **A-14 (P2)** ¿Nombre o tema? → **"El Zombie"**, el juego de persecución que inventaste en la primaria (nombre definitivo pendiente).

### A3. Metas
- [x] **A-15 (P1)** ¿Meta principal? → **Ganar dinero y hacerse viral.**
- [x] **A-16 (P1)** ¿Fecha del MVP? → **En 6 meses** (≈ junio 2027).
- [x] **A-17 (P2)** ¿Qué es un primer éxito? → **Poder cobrar DevEx.**

### Perfil del proyecto (resumen)

> Equipo de 2 o 3 personas **sin experiencia previa**, con **menos de 5 h/semana cada una** y **$0 de presupuesto**.
> Quieren un **juego de infección por rondas ("El Zombie") con agarre y rescate**, competitivo (humanos contra zombies) y cooperativo (rescatarse entre humanos), para **todas las edades**, en **inglés y español**, con estilo **caricatura / low poly**
> y skins de **herramientas, personaje (humano y zombie), efectos y mascotas**. Meta: **viralidad e ingresos**, primer hito = **cobrar DevEx**. MVP en **6 meses**.

**Puntos de atención que salen de este perfil:**
1. **El género de infección es técnicamente más sencillo que el combate**, pero los juegos de persecución ya existen en Roblox: la diferencia tiene que estar en el **agarre con rescate** y en el **modo Estampida** (ver V-01, V-47).
2. **Unas 10–15 h/semana entre todos** dan para aprender y construir un MVP pequeño en 6 meses, pero no para un juego grande. Claude escribe la mayor parte del código; ustedes construyen mapas, prueban y deciden.
3. **Con $0 de presupuesto**, el crecimiento depende de que el juego sea "compartible" (clips cortos, momentos graciosos o épicos) y de TikTok/Shorts orgánico (V-31, V-40).
4. **"Todas las edades" + zombies**: los zombies deben ser caricaturescos y las "armas", juguetes (pistolas de agua, inflables), para no limitar la etiqueta de madurez (V-37, V-44).
5. **DevEx tiene requisitos** (edad mínima, cuenta verificada, mínimo de Robux ganados). Hay que confirmarlos pronto (V-22), porque definen la meta de ingresos.
6. **Primer paso práctico:** crear la cuenta de Roblox, verificar el correo e instalar Roblox Studio (tú y tu equipo).

---

## Parte B — Cuaderno V: Juego Viral

### B1. Elección del género y concepto
- [ ] **V-01 (P1)** ¿Qué tan populares son hoy en Roblox los juegos de persecución, tag e infección? ¿Qué tan saturado está el género y qué necesita un juego nuevo para destacar en él? · ⚠️ el cuaderno no lo respondió
- [ ] **V-02 (P1)** ¿Qué tienen en común Grow a Garden, Dress to Impress, Steal a Brainrot y Doors en su concepto, mecánica principal y momento de lanzamiento?
- [ ] **V-03 (P1)** ¿Qué géneros están saturados y conviene evitar, o abordar solo con un giro diferente? · ⚠️ el cuaderno no lo respondió
- [ ] **V-04 (P1)** ¿Cómo se valida una idea de juego antes de invertir semanas en ella? (prototipos, pruebas con jugadores, señales de interés)
- [ ] **V-05 (P2)** ¿Qué papel juegan las tendencias de memes y de TikTok en el concepto de un juego viral? ¿Cómo aprovecharlas sin depender de una moda pasajera?

### B2. Bucle de juego y retención
- [x] **V-06 (P1)** ¿Qué es un core loop y cómo se diseña uno adictivo para Roblox? Da ejemplos de core loops de juegos exitosos. · 📄 [respuesta](investigacion/V-desarrollo-monetizacion.md)
- [x] **V-07 (P1)** ¿Qué debe pasar en los primeros 60 segundos para que un jugador nuevo no se vaya? · ◐ parcial, ver huecos en [V-desarrollo-monetizacion.md](investigacion/V-desarrollo-monetizacion.md)
- [x] **V-08 (P1)** ¿Qué valores de retención D1, D7 y D30 y de tiempo de sesión se consideran buenos en Roblox? · ◐ parcial, ver huecos en [V-desarrollo-monetizacion.md](investigacion/V-desarrollo-monetizacion.md)
- [x] **V-09 (P2)** ¿Qué sistemas aumentan la retención? (recompensas diarias, rachas, misiones, progresión, eventos con tiempo limitado, rebirths) · 📄 [respuesta](investigacion/V-desarrollo-monetizacion.md)
- [x] **V-10 (P2)** ¿Cómo se usan las mecánicas sociales (invitar amigos, comercio, competir) para que los jugadores traigan a otros? · 📄 [respuesta](investigacion/V-desarrollo-monetizacion.md)

### B3. Sistema de skins
- [x] **V-11 (P1)** ¿Cómo diseñan los juegos exitosos de Roblox su sistema de skins: rarezas, probabilidades, precios y formas de obtenerlas? · 📄 [respuesta](investigacion/V-desarrollo-monetizacion.md)
- [ ] **V-12 (P1)** ¿Qué hace que una skin sea deseable para los jugadores? (exclusividad, efectos visuales, estatus social, edición limitada) · ⚠️ el cuaderno no lo respondió
- [x] **V-13 (P2)** ¿Cómo equilibrar skins gratuitas (ganadas jugando) y de pago sin que el juego se sienta "pay to win"? · 📄 [respuesta](investigacion/V-desarrollo-monetizacion.md)
- [ ] **V-14 (P2)** ¿Conviene incluir comercio (trading) de skins entre jugadores? ¿Qué riesgos tiene (estafas, inflación)?
- [ ] **V-15 (P3)** ¿Cuál es la diferencia entre skins dentro del juego y objetos UGC del catálogo? ¿Conviene crear UGC ligados al juego?

### B4. Mapas y contenido
- [x] **V-16 (P1)** ¿Cuántos mapas o zonas necesita un MVP y cuántos el lanzamiento? ¿Cómo se desbloquean? · ◐ parcial, ver huecos en [V-desarrollo-monetizacion.md](investigacion/V-desarrollo-monetizacion.md)
- [ ] **V-17 (P2)** ¿Qué principios de diseño de niveles funcionan mejor en Roblox? (tamaño, puntos de referencia, flujo, áreas sociales)
- [ ] **V-18 (P2)** ¿Cada cuánto se debe agregar contenido nuevo (mapas, skins, eventos) para mantener a los jugadores?

### B5. UI y experiencia en móvil
- [x] **V-19 (P1)** ¿Qué porcentaje de jugadores de Roblox usa móvil y qué reglas de UI se deben seguir para ellos? · 📄 [respuesta](investigacion/V-desarrollo-monetizacion.md)
- [ ] **V-20 (P2)** ¿Qué errores de interfaz hacen que los jugadores abandonen un juego?

### B6. Monetización
- [x] **V-21 (P1)** ¿Qué Game Passes y Developer Products venden más en los juegos exitosos? ¿A qué precios? · 📄 [respuesta](investigacion/V-desarrollo-monetizacion.md)
- [x] **V-22 (P1)** ¿Cuánto paga Roblox por Premium Payouts y por DevEx? ¿Qué requisitos hay para cobrar? · 📄 [respuesta](investigacion/V-desarrollo-monetizacion.md)
- [ ] **V-23 (P2)** ¿Cuándo y cómo mostrar ofertas sin molestar al jugador? (primera compra, paquetes de inicio, ofertas limitadas)
- [x] **V-24 (P2)** ¿Qué dicen las políticas de Roblox sobre cajas de botín pagadas y probabilidades? ¿Qué está prohibido? · 📄 [respuesta](investigacion/V-desarrollo-monetizacion.md)

### B7. Descubrimiento y viralidad
- [x] **V-25 (P1)** ¿Cómo funciona hoy el algoritmo de recomendación de Roblox? ¿Qué métricas pesan más? · 📄 [respuesta](investigacion/V-desarrollo-monetizacion.md)
- [x] **V-26 (P1)** ¿Cómo debe ser un ícono y una miniatura que consigan clics? Da reglas concretas y ejemplos. · 📄 [respuesta](investigacion/V-desarrollo-monetizacion.md)
- [ ] **V-27 (P2)** ¿Cómo se hacen pruebas A/B de íconos y miniaturas en Roblox?
- [ ] **V-28 (P2)** ¿Cómo elegir el título y la descripción del juego para que aparezca en búsquedas?
- [ ] **V-29 (P2)** ¿Valen la pena los anuncios patrocinados para un juego nuevo? ¿Cuánto cuestan y qué resultados dan?

### B8. Marketing y lanzamiento
- [x] **V-30 (P2)** ¿Cuál es el plan de lanzamiento ideal para un juego nuevo? (semanas previas, día de lanzamiento, primera semana) · ◐ parcial, ver huecos en [V-desarrollo-monetizacion.md](investigacion/V-desarrollo-monetizacion.md)
- [x] **V-31 (P2)** ¿Qué tipo de videos de TikTok y YouTube Shorts han hecho virales a juegos de Roblox? ¿Qué formato tienen? · 📄 [respuesta](investigacion/V-desarrollo-monetizacion.md)
- [ ] **V-32 (P2)** ¿Cómo se contacta y se trabaja con YouTubers o creadores de Roblox? ¿Cuánto cobran?
- [ ] **V-33 (P3)** ¿Cómo construir y mantener una comunidad en Discord y en un Roblox Group?
- [ ] **V-34 (P3)** ¿Cómo usar códigos promocionales, eventos y actualizaciones para recuperar jugadores?

### B9. Analítica
- [ ] **V-35 (P2)** ¿Qué métricas del Creator Dashboard debo revisar cada día o cada semana, y qué hago si alguna está baja?

### B10. Reglas y riesgos
- [x] **V-36 (P1)** ¿Qué contenidos o mecánicas pueden hacer que Roblox modere, oculte o elimine un juego? · 📄 [respuesta](investigacion/V-desarrollo-monetizacion.md)
- [x] **V-37 (P2)** ¿Cómo funcionan las etiquetas de madurez del contenido y cómo afectan al público que puede ver el juego? · ◐ parcial, ver huecos en [V-desarrollo-monetizacion.md](investigacion/V-desarrollo-monetizacion.md)
- [ ] **V-38 (P2)** ¿Qué cuidar en derechos de autor? (nombres, personajes, música, modelos del Toolbox)

### B11. Ajustadas al perfil del proyecto
- [x] **V-39 (P1)** ¿Cuál es el MVP más pequeño posible de un juego de infección por rondas que aun así sea divertido y retenga jugadores? ¿Qué se deja fuera de la primera versión? · 📄 [respuesta](investigacion/V-desarrollo-monetizacion.md)
- [x] **V-40 (P1)** ¿Cómo se hace viral un juego de Roblox con $0 de presupuesto? Da estrategias concretas de casos reales. · 📄 [respuesta](investigacion/V-desarrollo-monetizacion.md)
- [x] **V-41 (P1)** ¿Qué hace que un juego de persecución sea "clipeable" (momentos que la gente graba y comparte en TikTok)? · 📄 [respuesta](investigacion/V-desarrollo-monetizacion.md)
- [x] **V-42 (P1)** ¿Cómo se equilibra un juego asimétrico de pocos contra muchos (zombies contra humanos) para que ambos bandos se diviertan? ¿Cuántos zombies iniciales por número de jugadores? · 📄 [respuesta](investigacion/V-desarrollo-monetizacion.md)
- [ ] **V-43 (P2)** ¿Cómo evitar que los jugadores nuevos se frustren frente a los veteranos en un juego de persecución? (servidores, habilidades, mecánicas de remontada) · ⚠️ el cuaderno no lo respondió
- [x] **V-44 (P2)** ¿Cómo se representan zombies y "conversiones" de forma apta para todas las edades sin subir la etiqueta de madurez? · ◐ parcial, ver huecos en [V-desarrollo-monetizacion.md](investigacion/V-desarrollo-monetizacion.md)
- [x] **V-45 (P2)** ¿Cuántos Robux al mes necesita ganar un juego para alcanzar el mínimo de DevEx, y cuántos jugadores activos suele requerir eso? · 📄 [respuesta](investigacion/V-desarrollo-monetizacion.md)
- [ ] **V-46 (P2)** ¿Cómo se monetizan las mascotas, las skins de zombie y los efectos en juegos de persecución sin dar ventaja injusta? · ⚠️ el cuaderno no lo respondió
- [ ] **V-47 (P1)** ¿Qué mecánicas usan los juegos de tag e infección exitosos en Roblox (habilidades, rondas, mapas, progresión) y qué critican sus jugadores? · ⚠️ el cuaderno no lo respondió
- [ ] **V-48 (P2)** ¿Existen en Roblox modos de cruce tipo "estampida" (zonas seguras en los extremos y perseguidores en medio)? ¿Cómo funcionan y qué tan populares son? · ⚠️ el cuaderno no lo respondió

---

## Parte C — Cuaderno H: Herramientas y Flujo de Trabajo

### C1. Entorno de desarrollo
- [x] **H-01 (P1)** ¿Cómo se instala y configura Rojo paso a paso en Windows, y cómo se conecta con Roblox Studio? · 📄 [respuesta](ENTORNO.md) (verificada 2026-12-03; falta solo el puerto de `rojo serve`)
- [x] **H-02 (P1)** ¿Cómo se instalan Rokit o Aftman, Wally, Selene y StyLua? ¿Para qué sirve cada uno? · ◐ parcial, versiones y comandos verificados en [ENTORNO.md](ENTORNO.md) (faltan errores de PATH en Windows)
- [x] **H-03 (P1)** ¿Cómo se configura VS Code con Luau Language Server para tener autocompletado de la API de Roblox? · ◐ parcial, ver [ENTORNO.md](ENTORNO.md) (falta confirmar si `wally-package-types` hace falta)
- [x] **H-04 (P1)** ¿Cuál es la estructura de carpetas recomendada para un proyecto Rojo? (src/server, src/client, src/shared, default.project.json) · 📄 [respuesta](investigacion/H-arquitectura-desarrollo.md)

### C2. Arquitectura del código
- [x] **H-05 (P1)** ¿Cómo se organiza el código de un juego mediano en Roblox? (servicios, controladores, módulos compartidos) · 📄 [respuesta](investigacion/H-arquitectura-desarrollo.md)
- [x] **H-06 (P1)** ¿Conviene usar un framework como Knit o una arquitectura propia con ModuleScripts? Pros y contras. · 📄 [respuesta](investigacion/H-arquitectura-desarrollo.md)
- [x] **H-07 (P1)** ¿Cómo se diseña la comunicación cliente-servidor con RemoteEvents de forma segura y eficiente? · ◐ parcial, ver huecos en [H-arquitectura-desarrollo.md](investigacion/H-arquitectura-desarrollo.md)
- [ ] **H-08 (P2)** ¿Qué librerías de UI conviene usar (Fusion, React-Lua o UI nativa con código)? ¿Cuál es mejor para empezar?
- [ ] **H-09 (P2)** ¿Qué librerías utilitarias son estándar? (Promise, Signal, Trove/Maid) ¿Cómo se instalan con Wally?

### C3. Datos del jugador
- [x] **H-10 (P1)** ¿Cómo se implementa ProfileStore para guardar monedas, inventario de skins y progreso? Da un ejemplo de estructura de datos. · ◐ parcial, ver huecos en [H-arquitectura-desarrollo.md](investigacion/H-arquitectura-desarrollo.md)
- [x] **H-11 (P1)** ¿Cómo evitar la pérdida y la duplicación de datos? (sesiones, bloqueos, guardado al salir, cierre del servidor) · ◐ parcial, ver huecos en [H-arquitectura-desarrollo.md](investigacion/H-arquitectura-desarrollo.md)
- [ ] **H-12 (P2)** ¿Cómo se migran los datos cuando cambia la estructura en una actualización?

### C4. Seguridad
- [x] **H-13 (P1)** ¿Cuáles son los exploits más comunes en Roblox y cómo se protege un juego contra ellos? · ◐ parcial, ver huecos en [H-arquitectura-desarrollo.md](investigacion/H-arquitectura-desarrollo.md)
- [x] **H-14 (P1)** ¿Cómo se implementa correctamente ProcessReceipt para Developer Products sin perder ni duplicar compras? · ◐ parcial, ver huecos en [H-arquitectura-desarrollo.md](investigacion/H-arquitectura-desarrollo.md)
- [ ] **H-15 (P2)** ¿Cómo detectar modelos del Toolbox con scripts maliciosos (backdoors)?

### C5. Arte, mapas y skins
- [x] **H-16 (P1)** ¿Cuál es el flujo de Blender a Roblox para modelos y skins? (exportación FBX/OBJ, escala, texturas, SurfaceAppearance, límites) · ◐ parcial, ver huecos en [H-arquitectura-desarrollo.md](investigacion/H-arquitectura-desarrollo.md)
- [ ] **H-17 (P2)** ¿Cómo se implementa técnicamente un sistema de skins? (cambio de apariencia de arma o personaje, guardado del equipo, previsualización)
- [ ] **H-18 (P2)** ¿Qué plugins de Studio aceleran la construcción de mapas? ¿Cuáles son gratuitos?
- [ ] **H-19 (P2)** ¿Cómo se optimiza un mapa para móvil? (StreamingEnabled, número de partes, texturas, iluminación)
- [ ] **H-20 (P3)** ¿Cómo se crean animaciones y efectos visuales para las skins? (Animation Editor, Moon Animator, partículas)

### C6. Pruebas y calidad
- [x] **H-21 (P1)** ¿Cómo se prueba un juego multijugador en Studio? (servidor local con varios clientes, emulador de dispositivos) · ◐ parcial, ver huecos en [H-arquitectura-desarrollo.md](investigacion/H-arquitectura-desarrollo.md)
- [ ] **H-22 (P2)** ¿Cómo se configuran pruebas automatizadas con TestEZ o Jest-Lua en un proyecto Rojo?
- [ ] **H-23 (P2)** ¿Cómo se usan el MicroProfiler y la Developer Console para encontrar problemas de rendimiento?

### C7. Publicación y despliegue
- [x] **H-24 (P1)** ¿Cómo se separan un lugar de pruebas (staging) y el de producción? · 📄 [respuesta](investigacion/H-arquitectura-desarrollo.md)
- [ ] **H-25 (P2)** ¿Cómo se publica automáticamente desde GitHub con Open Cloud, rbxcloud o Mantle y GitHub Actions?
- [x] **H-26 (P2)** ¿Qué archivos se suben a Git y cuáles no? (.rbxl, assets, código) ¿Cómo se manejan los mapas construidos en Studio? · ◐ parcial, ver huecos en [H-arquitectura-desarrollo.md](investigacion/H-arquitectura-desarrollo.md)

### C8. IA en el desarrollo
- [x] **H-27 (P1)** ¿Cómo se instala y usa el servidor MCP oficial de Roblox Studio para conectar a Claude? · 📄 [respuesta](investigacion/H-arquitectura-desarrollo.md)
- [ ] **H-28 (P2)** ¿Qué puede y qué no puede hacer bien el Roblox Assistant dentro de Studio?
- [x] **H-29 (P2)** ¿Qué buenas prácticas evitan errores o vulnerabilidades al programar Roblox con IA? · ◐ parcial, ver huecos en [H-arquitectura-desarrollo.md](investigacion/H-arquitectura-desarrollo.md)

### C9. Gestión del proyecto
- [x] **H-30 (P1)** ¿Qué debe incluir un Game Design Document (GDD) para un juego de Roblox? Da una plantilla. · 📄 [respuesta](investigacion/H-arquitectura-desarrollo.md)
- [x] **H-31 (P1)** ¿Cómo se define el alcance de un MVP realista para un desarrollador solo o un equipo pequeño? · 📄 [respuesta](investigacion/H-arquitectura-desarrollo.md)
- [ ] **H-32 (P3)** ¿Qué ciclo de actualizaciones (live ops) usan los juegos exitosos? (semanal, quincenal, por temporadas)

### C10. Ajustadas al perfil del proyecto
- [x] **H-33 (P1)** ¿Cómo se implementa un sistema de "tocar para atrapar" en Roblox con validación en el servidor? (detección de contacto o distancia, latencia, estados del jugador como libre/agarrado/zombie, anclar a dos jugadores durante un agarre, barra de progreso) · 📄 [respuesta](investigacion/H-arquitectura-desarrollo.md)
- [x] **H-40 (P1)** ¿Cómo se programa el ciclo de rondas de un juego por rondas? (lobby, votación de mapa, inicio, temporizador, condiciones de victoria, reinicio) · ◐ parcial, ver huecos en [H-arquitectura-desarrollo.md](investigacion/H-arquitectura-desarrollo.md)
- [ ] **H-41 (P2)** ¿Cómo se implementan habilidades con tiempo de recarga (sprint, empujón con knockback, trampas, aturdimiento) de forma segura? · ⚠️ el cuaderno no lo respondió
- [ ] **H-34 (P1)** ¿Cuál es la ruta de aprendizaje más eficiente para alguien sin experiencia que tiene menos de 5 horas a la semana? ¿Qué aprender primero en Roblox Studio y en Luau? · ◐ parcial, lista corta de 8 enlaces oficiales en [ENTORNO.md](ENTORNO.md); la ruta completa es de la subfase 1.1
- [x] **H-35 (P1)** ¿Cómo trabaja un equipo de 2 o 3 personas en el mismo juego? (Team Create, Rojo y Git, quién edita qué, evitar conflictos) · 📄 [respuesta](investigacion/H-arquitectura-desarrollo.md)
- [ ] **H-36 (P1)** ¿Qué herramientas gratuitas cubren todo el flujo? (modelado, texturas, sonido, música, edición de video para TikTok) · ◐ parcial, sonido, música y video en [ENTORNO.md](ENTORNO.md); faltan modelado y texturas
- [ ] **H-37 (P2)** ¿Cómo se implementan mascotas que siguen al jugador y efectos visuales de skins (auras, rastros, efectos de golpe) con buen rendimiento en móvil?
- [ ] **H-38 (P2)** ¿Cómo se localiza un juego a inglés y español? (LocalizationTable, traducción automática de Roblox, textos en la UI)
- [ ] **H-39 (P2)** ¿Cómo se implementan servidores privados, invitaciones a amigos y teletransporte entre lugares (TeleportService, servidores reservados)?

---

## Parte D — Documentos que saldrán de las respuestas

| Documento | Contenido | Se alimenta de |
|---|---|---|
| `docs/GDD.md` | Concepto (parte de [CONCEPTO.md](CONCEPTO.md)), core loop, agarre y rescate, habilidades, skins, mapas, monetización | A-07…A-14, V-01…V-24, V-39, V-42…V-48 |
| `docs/ARQUITECTURA.md` | Estructura del proyecto, rondas, agarre, habilidades, datos, seguridad | H-04…H-15, H-17, H-33, H-37…H-41 |
| `docs/ENTORNO.md` | Instalación de herramientas, trabajo en equipo, ruta de aprendizaje | H-01…H-03, H-27, H-34…H-36 |
| `docs/ARTE.md` | Pipeline de Blender, estilo visual, optimización | A-11, H-16, H-18…H-20 |
| `docs/LANZAMIENTO.md` | Íconos, miniaturas, marketing con $0, analítica, plan de lanzamiento | V-25…V-35, V-40, V-41, V-45 |
| `docs/REGLAS.md` | Políticas de Roblox, madurez, riesgos, derechos de autor | V-24, V-36…V-38, V-44 |
| `docs/ROADMAP.md` | Fases: MVP → lanzamiento → live ops, con fechas | A-03, A-16, H-31, H-32, H-34 |

## Orden de trabajo

1. ~~Tú respondes la **Parte A**~~ ✔ (falta A-14, el nombre o tema).
2. ~~Claude pregunta a los cuadernos las **P1** de V y H~~ ✔ (29 nov 2026; ver Estado de la investigación).
3. Con eso se escriben `GDD.md` (versión 1), `ENTORNO.md` y `ARQUITECTURA.md`.
4. Se configura el entorno (Rojo) en este repo y empieza el MVP.
5. Las P2 y P3 se preguntan a medida que el proyecto las necesite.
