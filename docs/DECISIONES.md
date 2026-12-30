# Registro de decisiones

Aquí anotamos **qué decidimos y por qué**, para no volver a discutir lo mismo y para que quien se una después entienda el proyecto.
Una decisión solo se cambia en la llamada semanal, agregando una entrada nueva que diga qué decisión reemplaza.

Formato: `D-XX · fecha · decisión` + motivo.

---

### D-01 · 2026-11-29 · Género: infección por rondas con agarre y rescate
Basado en "El Zombie", el juego que Mayk inventó en la primaria. Reemplaza la idea inicial de un juego de combate PvP.
**Por qué:** es técnicamente más simple que el combate, apto para todas las edades, combina lo competitivo (humanos contra zombies) con lo cooperativo (rescatarse) y deja muchos momentos para compartir.

### D-02 · 2026-11-29 · Público e idiomas: todas las edades, inglés y español
**Por qué:** es el mayor alcance posible. Implica zombies caricaturescos y "armas" de juguete (sin sangre).

### D-03 · 2026-11-29 · Estilo visual: caricatura / low poly
**Por qué:** es el más fácil de producir para principiantes y el que mejor corre en celulares.

### D-04 · 2026-11-29 · Monetización sin pay to win
Las habilidades se ganan jugando; con dinero real solo se venden cosméticos, VIP, x2 monedas y servidores privados. Las cajas con rareza quedan pendientes de la investigación (políticas de Roblox).

### D-05 · 2026-11-29 · Alcance del MVP y fecha
MVP en ≈ 6 meses (junio 2027): modo Infección, 1 mapa, 2 habilidades por bando, monedas, guardado, tienda de 6–10 skins, móvil, bilingüe. Estampida solo si da tiempo.

### D-06 · 2026-11-29 · Flujo de trabajo
GitHub Flow (ramas + PR con revisión), Conventional Commits, CHANGELOG por fase, código con Rojo y mapas con Team Create. Claude Code con plugins compartidos (Superpowers, roblox-dev, code-review) y skills de diseño de roblox-brain.

### D-07 · 2026-11-29 · Sistema de agentes con orquestador *(a confirmar en la llamada de arranque)*
El trabajo se organiza en 55 subfases ([plan/SUBFASES.md](plan/SUBFASES.md)), cada una con su issue. Se trabaja con la skill `/orquestador` y 9 agentes ([AGENTES.md](AGENTES.md)). El equipo aprueba el diseño y el plan técnico de cada subfase; después el orquestador implementa, prueba y abre el PR. Fusionar, publicar, crear productos y gastar Robux lo hace siempre una persona. Modelos: Opus para planes técnicos y revisión final, Sonnet para lo demás, Haiku para documentación.
**Por qué:** el equipo es principiante y tiene poco tiempo; los agentes hacen el trabajo pesado y las compuertas mantienen las decisiones en manos del equipo.

### D-08 · 2026-12-05 · Mientras hay una sola persona, se fusiona sin segunda aprobación *(temporal)*
Mientras Mayk trabaja solo, puede fusionar sus PRs sin la aprobación de otra persona (GitHub no deja aprobar el propio PR; como administrador usa la opción de saltarse la protección de `main`). Antes de fusionar: leer la guía "Cómo revisar este PR (5 min)" del PR y tener la revisión de Claude (`roblox-dev:roblox-reviewer` o `/code-review`) sin hallazgos críticos. Lo demás de D-06 y D-07 sigue igual: ramas, PR con plantilla, CHANGELOG y fusionar/publicar lo hace una persona.
**Termina** cuando se una otra persona al equipo: desde ese momento vuelve la regla de 1 aprobación de otra persona.
**Por qué:** sin segunda persona, los PRs se acumulan y el trabajo queda apilado en ramas; la revisión de Claude y la guía cubren lo básico mientras tanto.

### D-09 · 2026-12-05 · Zombies iniciales escalonados (P9)
1 zombie hasta 14 jugadores, 2 desde 15, máximo 3 con más de 20. Siempre queda al menos 1 humano. Los umbrales son *(propuesta)* en `Config` y se revisan cuando haya servidores de 15+ jugadores; en el playtest 2.6 (3–6 personas) sigue saliendo 1.
**Por qué:** es la regla con más respaldo de la investigación y el cambio es pequeño. Reemplaza el "2 si hay más de 12" de CONCEPTO.md. Decidió: MaykMenchaca (eligió la opción más factible).

### D-10 · 2026-12-05 · El mapa pasa de construcción a DEV como Package de Roblox (N2)
El Model `Mapa` del lugar de construcción se convierte en Package con AutoUpdate; las copias DEV/locales se actualizan solas al abrir Studio. Respaldo: copiar y pegar el Model anotando la versión. No se suben mapas ni lugares a Git. Antes de usarlo en serio: prueba de 15 min con el mapa gris, y crear el Package con el mismo dueño que tendrá la experiencia (N1).
**Por qué:** $0, sin archivos binarios en Git, una sola fuente del mapa y Rojo no toca Workspace; encaja con D-06. Decidió: MaykMenchaca (eligió la opción más factible).

### D-11 · 2026-12-05 · Agarre de 3 s; cada toque de forcejeo quita 0.1 s (P2)
Sin forcejear, la barra de conversión se llena en 3 s. Cada toque válido (mínimo 0.2 s entre toques, máx. 5 por segundo) la hace retroceder 0.1 s: forcejeando al máximo tarda 6 s. Forcejear nunca libera solo; solo gana tiempo para que llegue un rescate.
**Por qué:** las cifras de la investigación (0.25 s por toque cada 0.25 s) dejaban la barra quieta para siempre; 0.1 s da tiempo de rescatar sin que el agarre sea eterno. Provisional hasta el playtest 3.8. Decidió: MaykMenchaca.

### D-12 · 2026-12-05 · Zombies convertidos a la misma velocidad que el Paciente Cero (P3)
Todos a 16 studs/s. `Config` tiene dos valores separados (`ZOMBIE_SPEED_PATIENT_ZERO`, `ZOMBIE_SPEED_CONVERTED`) para probar 14 si el playtest lo pide.
**Por qué:** es lo más simple de entender; con agarre, el zombie ya pierde tiempo quieto. Decidió: MaykMenchaca.

### D-13 · 2026-12-05 · Inmunidad de 2 s después del rescate (P8)
El rescatado no puede ser agarrado durante 2 s; igual que el aturdido del zombie y que CONCEPTO.md.
**Por qué:** un solo número (2 s) para todo el rescate es fácil de recordar. Decidió: MaykMenchaca.

### D-14 · 2026-12-05 · El zombie aturdido se mueve lento (×0.5), no queda quieto
Durante el aturdido (2 s tras un rescate) el zombie camina a la mitad de velocidad y no puede saltar. Valor en `Config.STUN_SPEED_MULTIPLIER`.
**Por qué:** es menos frustrante para el zombie que quedar congelado y aun así da ventaja para escapar. Decidió: MaykMenchaca (compuerta 1 de la 3.2).

### D-15 · 2026-12-06 · El agarre empieza solo al acercarse; Reset o muerte del atrapado cuenta como conversión *(primera parte reemplazada por D-19)*
El servidor empieza el agarre cuando un zombie Libre está a menos de `GRAB_DISTANCE` de un humano Libre (sin botón AGARRAR ni remote `RequestGrab`). Si el atrapado se reinicia, muere o cae mientras está agarrado, se convierte en zombie. Todo zombie, también el recién convertido, espera `GRAB_COOLDOWN` antes de agarrar.
**Por qué:** es más fácil en celular (un botón menos), deja menos superficie de trampas y evita escapar con Reset o agarres en cadena instantáneos. Decidió: MaykMenchaca (compuerta 1 de la 3.3).

### D-16 · 2026-12-06 · El rescate es con botón ¡RESCATAR!; impulso para los dos; solo rescata quien está Libre
El humano Libre que está cerca de un atrapado ve el botón ¡RESCATAR! (E en PC), que manda `RequestRescue` sin datos; el servidor elige al atrapado más cercano y lo valida todo. Al rescatar: el zombie queda Aturdido `STUN_TIME`, el rescatado Inmune `IMMUNITY_TIME` y **los dos** (rescatador y rescatado) corren ×1.3 durante 2.5 s. Un humano Inmune no puede rescatar.
**Por qué:** rescatar es una decisión del jugador (el momento del clip); el impulso deja escapar juntos; prohibirlo al inmune evita rescates en cadena sin riesgo. Decidió: MaykMenchaca (compuerta 1 de la 3.4).

### D-17 · 2026-12-13 · Pistola de agua y empujador inflable, los dos (P4)
Humanos: pistola de agua (inicial, gratis) y empujador inflable (con monedas). Zombies: salto (inicial, gratis) y rugido (con monedas). Se lleva 1 habilidad equipada por bando y ninguna se vende por dinero real. Sin cajas ni azar. Las demás habilidades de CONCEPTO.md quedan para después del MVP. Números en [GDD.md](GDD.md), sección 10.
**Por qué:** dan una opción de lejos y otra de cerca, y desbloquear con monedas da un motivo para volver. Decidió: el equipo.

### D-18 · 2026-12-13 · El modo Estampida entra al MVP desde el inicio (P5)
Reemplaza el "Estampida solo si da tiempo" de D-05. Se juega en el mismo patio con una zona segura en cada extremo y se alterna con Infección. Reglas en [GDD.md](GDD.md), sección 11.
**Por qué:** es lo que más nos diferencia junto con el rescate; un solo mapa y la alternancia fija son la forma más simple de incluirlo. Decidió: el equipo (la forma simple la propuso el diseñador).

### D-19 · 2026-12-19 · El agarre empieza con el botón AGARRAR
Reemplaza la primera parte de D-15 (el agarre ya no empieza solo al acercarse). El zombie Libre pulsa AGARRAR (E en PC) y el servidor agarra al humano Libre más cercano a menos de `GRAB_DISTANCE`. Si no hay nadie al alcance, falla y el zombie espera `GRAB_MISS_COOLDOWN` (0.5 s). Lo demás de D-15 sigue: Reset o muerte del atrapado cuenta como conversión.
**Por qué:** más emoción y más control: el zombie decide cuándo lanzarse. Decidió: MaykMenchaca (pedido el 2026-12-19).

### D-20 · 2026-12-19 · Sprint con energía para humanos y zombies
Correr deja de ser una habilidad y pasa a ser un control de todos: se mantiene Shift (PC) o el botón CORRER (celular). Velocidad ×1.5 (`SPRINT_MULTIPLIER`), 4 s de gasto de energía llena a vacía, 1 s de espera y 5 s de recarga completa. El servidor lleva la energía.
**Por qué:** da más emoción a las persecuciones sin ocupar el espacio de la habilidad. Decidió: MaykMenchaca (pedido el 2026-12-19).

### D-21 · 2026-12-20 · Rugido que cansa
El rugido deja sin energía a los humanos dentro de `ROAR_RADIUS` (30 studs): no pueden correr ni recargar durante `ROAR_EXHAUST_TIME` (3 s) y caminan a ×0.85 ese tiempo. Durante el aviso (0.4 s) el zombie ya no se queda quieto: camina a la mitad y no salta. Recarga de 18 s. No afecta a Atrapados. Reemplaza el "frena 2 s" del rugido en CONCEPTO.md y los números de la sección 10 del GDD.
**Por qué:** el rugido de antes casi no alcanzaba a nadie (20 studs en un mapa de 260 × 230), frenaba poco y dejaba al zombie quieto; quitar la energía usa el sprint de D-20 y sigue siendo justo: quien se mantiene lejos se salva. Se descartó que llegue a todo el mapa: con varios zombies los humanos nunca podrían correr. Decidió: MaykMenchaca (pedido el 2026-12-20).

### D-22 · 2026-12-24 · Dos mapas más: Planeta Esmeralda y Dentro del arcade
El MVP pasa de 1 a 3 mapas. **Planeta Esmeralda** es para Infección y **Dentro del arcade** es una pista larga con obstáculos para Estampida. Cambia de D-18 el "se juega en el mismo patio": el patio queda para Infección y su Estampida solo se usa si falta la pista. El modo se sigue alternando; el mapa sale al azar entre los de ese modo. Diseños en [mapas/esmeralda.md](mapas/esmeralda.md) y [mapas/arcade.md](mapas/arcade.md).
**Por qué:** un solo mapa cansa pronto, y correr en un cuadrado no luce la Estampida. El planeta toma solo el ambiente de un anime, sin nombres, personajes ni objetos (derechos de autor). Decidió: MaykMenchaca (pedido el 2026-12-24). El mismo día pidió que el planeta se pareciera mucho más: la versión 2 copia de cerca el ambiente, sigue sin nombres, personajes, naves ni objetos, y el riesgo de derechos de autor se revisa antes del lanzamiento.

### D-23 · 2026-12-26 · El juego se llama "Atrapa al Humano" (P1)
Reemplaza el nombre provisional "El Zombie". En el buscador de Roblox no apareció otro juego con ese nombre. En inglés no se usa "Catch a Human" porque ya existe; la propuesta es *Grab the Human!*. El cambio se hace en la subfase 4.10.
**Por qué:** dice lo que haces en 3 palabras, como los juegos más populares. Decidió: MaykMenchaca.

### D-24 · 2026-12-26 · Zombies coleccionables entran al MVP
Por el mapa andan humanos del juego. Si los atrapas como zombie, **se convierten en un zombie nuevo que te quedas**; si los rescatas como humano, ganas una cápsula que también trae uno. Hay rarezas, viven en tu espacio y dan pocas monedas. No dan ventaja en la ronda y no se venden (D-04). Amplía el alcance de D-05.
**Por qué:** los juegos de correteadas que solo dan ropa se vacían; los que duran te dejan juntar algo. Los humanos del mapa también lo llenan cuando hay poca gente. La primera propuesta era coleccionar humanos; Mayk propuso que fueran zombies, y queda mejor: usa la conversión, que ya es el corazón del juego, y da la sorpresa de cuál salió. Decidió: MaykMenchaca.

*Nota: cambiada en parte por D-27 (en pausa).*

### D-25 · 2026-12-26 · Mapas vivos y lobby nuevo "El Laboratorio"
Cada uno de los 3 mapas lleva un evento grande, algo que activas y un secreto. El lobby se rehace con los espacios de los jugadores, votación de mapa y un minijuego de espera. Siguen siendo 3 mapas (D-22).
**Por qué:** en los videos de la competencia no vimos mapas que cambien durante la partida; es donde podemos ser distintos. Decidió: MaykMenchaca.

*Nota: cambiada en parte por D-27 (lobby).*

### D-26 · 2026-12-26 · Apertura en dos pasos
Primero para mayores de 16 y después para todos, con 4 semanas de contenido listas antes de abrir. Se adelanta la meta de D-05.
**Por qué:** es la regla de Roblox para juegos nuevos ([Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select)): 100 partidas de jugadores distintos y muy activos en 60 días. La reserva evita quedarnos sin actualizaciones. Las fechas son *(propuesta)*.

### D-27 · 2026-12-28 · Primero mapas y lobby; coleccionables en pausa; lobby "La Plaza"
- **En pausa:** los zombies coleccionables, el zombie de premio y los humanos extra del mapa. El código se guarda, apagado con `Config.COLLECTIBLES_ENABLED = false`.
- **Prioridad:** mapas y lobby que se vean realmente buenos, dinámicos y grandes.
- **Estilo nuevo** para lobby y mapas: de día y colorido, formas gorditas, sin texturas. Sustituye a "oscuro con neón"; el Arcade sigue de neón.
- **Lobby:** "La Plaza" ([lobby.md](mapas/lobby.md)) en lugar de "El Laboratorio", con votación de mapa y un circuito de obstáculos para la espera (sin monedas).
- **Votación:** espera de 20 s, cierra cuando quedan 6. El mapa que gana decide el modo; sin votos, al azar como antes.
- **Mapas, lo que sigue:** Ciudad invadida (reemplazará al Patio; metro y apagón), Esmeralda más grande (marea) y Arcade como pinball gigante. De unos 400 × 400.

**Qué cambia:** de D-24, los coleccionables quedan en pausa. De D-25, cambian el lobby "El Laboratorio", los espacios de los jugadores y el minijuego de espera; se mantienen los mapas vivos y la votación. También ajusta D-22: la Ciudad reemplazará al Patio y, cuando hay votos, el modo ya no solo se alterna.
**Por qué:** la prioridad ahora es que los mapas y el lobby se vean realmente buenos. Decidió: el dueño del proyecto.

### D-28 · 2026-12-29 · En inglés el juego se llama "Grab the Human!"
Confirma la propuesta de D-23. En español sigue siendo *Atrapa al Humano*. Los letreros de los mapas y del lobby van en inglés, también el del nombre; los tableros e instrucciones van en inglés y español.
**Por qué:** el juego busca público de todo el mundo. Decidió: el dueño del proyecto.

---

## Pendientes de decidir

El código entre corchetes es el que usan las subfases en [plan/SUBFASES.md](plan/SUBFASES.md) para saber qué decisión las bloquea.

- [x] **[P1]** *(decidido en D-23 y D-28)* Nombre del juego: *Atrapa al Humano*; en inglés, *Grab the Human!* (D-28) → 4.10
- [x] **[P2]** *(decidido en D-11)* Duración del agarre y cuánto ayuda forcejear. *Investigación: 3 s, con un toque válido cada 0.2–0.25 s.* → 0.7 o 3.1
- [x] **[P3]** *(decidido en D-12)* ¿Los zombies convertidos son más lentos que el Paciente Cero? → 3.1
- [x] **[P4]** *(decidido en D-17)* ¿Pistola de agua, empujador inflable o ambos? → 4.1
- [x] **[P5]** *(decidido en D-18)* ¿Estampida entra al MVP? *Investigación: el cuaderno recomienda lanzar con 1 mapa clásico + 1 mapa de Estampida.* → 0.7 o 4.1
- [ ] **[P6]** ¿Cajas con rareza o solo compra directa? *Investigación: sin cajas pagadas en el MVP; si algún día las hay, probabilidades exactas visibles y PolicyService.* → 5.1
- [ ] **[P7]** ¿Vender monedas por Robux? *Ojo: si se venden, ninguna caja puede usar esas monedas sin cumplir las reglas de artículos aleatorios pagados. Elegir una vía.* → 5.1
- [x] **[P8]** *(decidido en D-13)* Inmunidad después del rescate: ¿1.5 s o 2 s? → 3.1
- [x] **[P9]** *(decidido en D-09)* Zombies iniciales por número de jugadores. *Investigación (propuesta): 1 hasta 14, 2 desde 15, máximo 3 con más de 20.* → 2.1
- [ ] **[N1]** ¿Quién es dueño de la experiencia (una cuenta personal o un grupo de Roblox) y quién cobra DevEx? *DevEx pide 13+ años e identidad verificada.* → 0.7
- [x] **[N2]** *(decidido en D-10)* ¿Cómo pasa el mapa del lugar de construcción al de pruebas: Package de Roblox, archivo `.rbxm` o lugar completo con Git LFS? *La investigación se contradice (H-26).* → 2.1

> Las recomendaciones en cursiva vienen de [la investigación](investigacion/) y son puntos de partida: se confirman en los playtests.
