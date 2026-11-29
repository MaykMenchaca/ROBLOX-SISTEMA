# Investigación — Cuaderno "Desarrollo y Monetización en Roblox"
> Fuente: NotebookLM (42 fuentes). Consultado el 2026-11-29. Respuestas resumidas; verificar cifras críticas en la documentación oficial de Roblox antes de decisiones finales.

**Nota de método.**
- Cada consulta llevó el párrafo CONTEXTO y las preguntas del lote. Además se añadió una etiqueta única al inicio (p. ej. `[DevMon-ConsultaV3-retencion]`). Sin ella, el script de consulta confundía la respuesta nueva con una respuesta vieja del historial, porque reconoce cada respuesta por los primeros 60 caracteres de la pregunta y todas empiezan con el mismo CONTEXTO.
- Desde V2 se añadió también una línea que pide responder solo a las preguntas. El cuaderno tiende a devolver un "plan general de 6 meses" (cronograma, arquitectura Luau, ProfileStore) aunque no se le pregunte, y esa línea lo corrige solo en parte.
- Las afirmaciones que NotebookLM dio **sin número de cita** se marcan como *(sin cita)*: son sugerencias del propio modelo, no datos de las fuentes.

---

## Lote V1 — Género de persecución/infección y modo Estampida (V-01, V-03, V-47, V-48)

### Respuesta
NotebookLM **no respondió directamente** a las preguntas de popularidad, saturación ni críticas de jugadores. Devolvió sobre todo un plan técnico general. Lo que sí aportó sobre el género:

- **V-01 (popularidad/saturación):** no dio cifras de visitas, CCU ni saturación del género. Solo ubica la idea en el subgénero de "juegos asimétricos de persecución y eliminación por rondas (tag/infection games)", con infección exponencial: cada humano atrapado se suma a los zombies.
- **V-03 (mecánicas de los exitosos):** el referente citado es **Flee the Facility**. Ahí el sobreviviente atrapado/congelado tiene una barra y sus compañeros pueden rescatarlo antes de que se complete, que es la misma base que el agarre de 3 s con rescate de "El Zombie". No mencionó habilidades, progresión ni críticas de jugadores.
- **V-03 (balance inicial, aportado en esta respuesta):**
  - Modo clásico, de 2 a 14 jugadores: **1 solo zombie inicial**. Empezar con varios cazadores rompe el equilibrio en servidores pequeños, porque la infección ya es exponencial.
  - Modo Estampida, con **15 o más jugadores**: **2 zombies iniciales** para cubrir el ancho de la franja central entre las dos zonas seguras.
- **V-47 (qué necesita para destacar):** no hubo respuesta específica del género. Se repitieron ideas generales: retención D1/D7, intermisiones cortas, miniaturas de alto contraste y clips de rescates de último segundo.
- **V-48 (Estampida / Sharks and Minnows):** el modo Estampida corresponde a la dinámica tradicional de **Sharks and Minnows ("Tiburones y Peces")**. Los humanos cruzan de la "Safe Zone A" a la "Safe Zone B" mientras los zombies patrullan la franja intermedia, y quien es alcanzado se convierte en zombie para la siguiente oleada. **No dio datos de popularidad** de este modo en Roblox.
- **Extras técnicos que repitió:**
  - Contacto validado en el servidor (distancia `Magnitude < 6`). Nunca aceptar que el cliente del zombie diga "infecté a X".
  - Atributos `IsGrabbed`/`GrabTime`, barra replicada con `FireAllClients`, forcejeo con cooldown en servidor y rescate con ProximityPrompt validado.
  - Estado de la ronda publicado como atributos en `ReplicatedStorage.RoundInfo` en lugar de RemoteEvents cada segundo.
  - Mapas en `ServerStorage.Maps`, clonados y destruidos en cada ronda, y teletransporte con `PivotTo`.

### Implicaciones para "El Zombie"
- Regla de inicio confirmada: **1 zombie para 2–14 jugadores y 2 zombies para 15 o más** (o para la Estampida). Conviene dejarlo como parámetro configurable para ajustarlo en los playtests.
- **Flee the Facility** es el referente directo de la mecánica de rescate. Conviene estudiarlo a mano (inferencia propia): cómo comunica la barra, cuánto dura el rescate y cómo evita que el cazador "campee" al atrapado.
- La saturación del género y las críticas de los jugadores **siguen sin respuesta**. Ver la sección Seguimiento y los Huecos.
- El modo Estampida tiene un referente de diseño claro (Sharks and Minnows), pero no hay evidencia de que sea popular en Roblox. Es una apuesta de diferenciación, no un formato probado (inferencia).

---

## Lote V2 — MVP mínimo, core loop, primeros 60 s y balance asimétrico (V-39, V-06, V-07, V-42)

### Respuesta
- **V-39 (MVP mínimo y qué dejar fuera):**
  - El MVP debe ser **un solo bucle jugable pulido**: Lobby, 1 mapa simple, mecánica de agarre/infección, modo Estampida y guardado básico de monedas/victorias.
  - Para después del MVP quedan **las tiendas complejas, las mascotas animadas y los efectos avanzados**.
  - En V8 lo concretó: lanzar con Lobby, **1 mapa de Infección Clásica y 1 mapa de Estampida**, la barra de 3 s y el guardado de monedas, "sin esperar a tener 10 mapas o 50 skins".
- **V-06 (core loop adictivo):** describe cuatro etapas continuas: Acción core → Acumulación de recursos → Inversión en cosméticos → Retención y reingreso.
  - *Acción:* partidas de **2–3 minutos**. La tensión del rescate en el último segundo y la rapidez eliminan los tiempos muertos.
  - *Recursos:* monedas otorgadas por hitos validados en el servidor: sobrevivir cada 30 s, rescate exitoso, infectar a un humano, cruzar en la Estampida.
  - *Inversión:* skins de zombie (pirata, radioactivo, chef), animaciones de forcejeo y efectos, comprados en el Lobby.
  - *Reingreso:* intermisiones de **15–20 s** y reaparición inmediata en el Lobby para provocar el "una partida más". El objetivo es una sesión media **superior a 15 minutos**.
  - Estados de la ronda con duraciones:

    | Estado | Duración |
    |---|---|
    | Waiting | Hasta que haya **2 o más jugadores** |
    | Intermission | 15–20 s (se reinicia si quedan menos de 2) |
    | Starting | 3–5 s (clonar mapa, `RequestStreamAroundAsync`, `PivotTo`) |
    | InRound | 120–180 s |
    | Results | 5 s |
    | Cleanup | Inmediato (`LoadCharacterAsync`, `map:Destroy()`) |
- **V-07 (primeros 60 s):** no hubo respuesta en este lote. La aportó V3: la mecánica central debe vivirse en los **primeros 15–30 s**, sin tutoriales de texto. Ver V3.
- **V-42 (balance pocos contra muchos):** no hubo respuesta en este lote. La regla de 1 o 2 zombies iniciales está en V1. Detalles técnicos del forcejeo: el servidor **descarta pulsaciones que lleguen en menos de 0.2 s**, cada pulsación legítima resta una fracción de segundo a la barra, y el ProximityPrompt de rescate solo se activa para jugadores con `IsSurvivor == true`.
- **Algoritmo (mencionado aquí):** el Home Feed usa un cuadrante Retención × Monetización. **Brookhaven RP** llega al Top 10 con monetización suave pero retención masiva. "El algoritmo solo recomienda lo que la gente clica" (CTR).

### Implicaciones para "El Zombie"
- Alcance del MVP fijado por la fuente: **Lobby, 1 mapa clásico, 1 mapa de Estampida, agarre de 3 s con rescate y guardado de monedas/victorias**. Mascotas, tienda compleja y efectos avanzados quedan para después.
- Hay tiempos de partida concretos para un primer prototipo: **intermisión de 15–20 s, ronda de 120–180 s y resultados de 5 s**. Con eso caben unas 4–5 rondas en una sesión de 15 min (cálculo propio, coherente con V3).
- El infectado nunca debe quedar inactivo: al convertirse en zombie sigue jugando y ganando monedas por agarres (V3). Es clave para que no abandone la partida.
- Cooldown de forcejeo en el servidor de **0.2 s**: es el valor de partida para el anti-trampas del botón de forcejeo.
- Las monedas por hitos (cada 30 s vivo, rescate, infección, cruce) dan un primer diseño de economía para ajustar en los playtests (inferencia).

---

## Lote V3 — Retención, sistemas de retorno, viralidad social y nuevos vs. veteranos (V-08, V-09, V-10, V-43)

### Respuesta
- **V-08 (valores de retención):** NotebookLM **no dio porcentajes de referencia de D1/D7/D30**. Sí explicó cómo los mide el algoritmo (según las charlas oficiales de la RDC):
  - El Home Feed optimiza el **"Valor Comunitario a Largo Plazo" (Long-Term Community Value)**.
  - **Matriz 2×2, Retención (vertical) × Monetización (horizontal):** máximas impresiones con alta retención y alta monetización, pero **la retención es el motor que habilita todo lo demás**.
  - **Ventanas de evaluación:** D1, días 2–7 (D7) y días 8–28 (D28).
  - **Señales medidas:** *play days* (días distintos jugados), *play time* (tiempo medio de sesión), *intentional co-play days* (días jugando con amigos de Roblox), *Robux spent* y *spend days*.
  - **Caso Brookhaven RP:** monetización por jugador por debajo del percentil 50 en gasto diario, sin mecánicas de azar y con gasto máximo de por vida menor a **$70 USD**. Aun así se mantiene en el Top 10 porque su retención supera el **percentil 90**.
  - **Oportunidad:** cerca del **25% de los 100 juegos más recomendados** del Home Feed se publicaron en los **últimos 90 días**.
  - **Tiempo de sesión:** el sistema considera compromiso sólido una sesión media de **más de 15–20 minutos**.
- **V-09 (sistemas que aumentan la retención):**
  - *Primer minuto:* más del **70% de los usuarios juega en móvil**. Los tutoriales de texto estático provocan abandono, así que la mecánica central debe vivirse en los **primeros 15–30 s**. Por ejemplo, una zona de práctica en el Lobby o un zombie enjaulado con ProximityPrompt para probar el forcejeo y el rescate.
  - *Guías 3D:* `Highlight` y `Beam` para señalar quién está en peligro y dónde está la zona segura.
  - *Recompensa inmediata:* la primera bonificación de monedas debe llegar en el **primer minuto** (insignia o bono de bienvenida).
  - *Metas visibles:* si una skin cuesta **500 monedas** y el jugador gana **100 por sesión**, sabe cuánto le falta y vuelve al día siguiente.
  - *Rachas diarias:* un multiplicador de monedas que sube con cada día consecutivo.
  - *Evitar:* cobrar Robux en pantallas de muerte para no perder el progreso. Genera frustración y arruina la D7.
  - *Live ops:* micro-actualizaciones **cada dos semanas** (skin nueva, efecto o variación de mapa) le indican al algoritmo que hay soporte activo.
  - *Analítica gratuita:* el Creator Dashboard trae retención D1/D7, tiempo de sesión y embudos. Úsalos para ver en qué segundo abandonan los nuevos.
  - *Pruebas A/B gratuitas* de miniatura e ícono. El algoritmo premia el CTR y la tasa de juego efectivo (*playthrough rate*).
- **V-10 (mecánicas sociales):**
  - El algoritmo mide los *intentional co-play days*.
  - La barra de 3 s con rescate es en sí un **motor social**: anima a jugar con amigos en llamada o en el mismo servidor para coordinar rescates.
  - Sugerencia: **+10% de monedas por cada amigo** en el mismo servidor *(sin cita)*.
  - V6 añade dos ideas. Primera: evitar ventanas invasivas que pidan invitar amigos a cambio de monedas. La viralidad sale de que la mecánica **exija jugar juntos**. Segunda: servidores privados gratis o baratos para creadores y grupos escolares.
- **V-43 (nuevos vs. veteranos):** **no hubo respuesta específica**. Lo más cercano es que las compras de Robux deben ser cosméticas o aceleradores moderados para que los jugadores gratuitos tengan **la misma experiencia competitiva y la misma velocidad de movimiento** (V4).

### Implicaciones para "El Zombie"
- Las métricas que importan para el algoritmo son **D1, D7, D28, días jugados, tiempo de sesión y co-play**. Hay que instrumentarlas desde el día 1 con el Creator Dashboard, que es gratis.
- Objetivo de sesión: **15–20 min o más**. Con rondas de 2–3 min hacen falta unas 5–7 rondas por sesión (cálculo propio).
- El dato del **25% del top 100 publicado en los últimos 90 días** justifica lanzar un MVP pequeño en vez de esperar a tenerlo todo.
- Onboarding sin texto: **zona de práctica de forcejeo/rescate en el Lobby y bono de bienvenida en el primer minuto**. Es barato de hacer y prioritario.
- Rachas diarias y metas visibles (precio de la skin frente a lo que se gana por sesión) son los primeros sistemas de retorno que vale la pena construir después del core.
- Falta una protección para los nuevos frente a los veteranos. Una opción a decidir en equipo (inferencia): emparejar o elegir el primer zombie evitando a los jugadores muy nuevos, y no vender ninguna ventaja de velocidad ni de rango.

---

## Lote V4 — Skins, deseabilidad, gratis vs. pago y gacha (V-11, V-12, V-13, V-46, V-24)

### Respuesta
- **V-11 (sistema de skins):**
  - Las skins del juego son **activos internos** manejados por scripts y tablas propias, sin relación con el Marketplace de Roblox, así que crearlas cuesta $0.
  - **Prioridad 1 (MVP):** skins de zombie y de humano en Blender, low poly, con una paleta plana compartida y variaciones cómicas (Zombie Chef, Zombie Pirata, Zombie Científico).
  - **Prioridad 2:** efectos `ParticleEmitter` y `Trail` al correr, al forcejear o al rescatar. Son muy ligeros de implementar.
  - **Mascotas: posponer para después del MVP.** **Freeze Tag** tiene mascotas que dan bonificaciones ligeras o monedas pasivas, pero un sistema de mascotas con físicas (`AlignPosition`), animación de flotación e inventario es una carga técnica innecesaria para el primer lanzamiento.
  - **Tabla de precios sugerida:**

    | Categoría | Ejemplo | Mecanismo | Precio |
    |---|---|---|---|
    | Skins comunes/raras | Zombie Chef, Humano Policía | Monedas ganadas jugando | 100–500 Coins *(sin cita)* |
    | Skins exclusivas | Zombie Radioactivo, Cyborg | Developer Product | 99–199 Robux |
    | Trails/efectos | Estela de fuego, burbujas | Monedas o Robux | 50–150 Coins o 49 Robux |
    | Game Pass x2 Monedas | — | Game Pass permanente | 99–199 Robux |
    | Servidor privado/VIP | Panel de mapas y rondas | Suscripción mensual | Gratis o 25–50 Robux |
  - Ejemplo de catálogo en código: Zombie_Chef = 250 Coins, Trail_Fuego = 150 Coins, cooldown de compra de 0.5 s.
- **V-12 (qué hace deseable una skin):** **no hubo respuesta específica** sobre rareza, estatus ni visibilidad. Solo propuso una previsualización 3D en la tienda con `ViewportFrame`, con la cámara ajustada a la caja delimitadora del modelo, y un `WorldModel` si la skin está animada.
- **V-13 (gratis vs. pago sin pay-to-win):**
  - Modelo **Pay-to-Express / Pay-to-Fast**: las compras con Robux son cosméticas o aceleradores moderados, y los jugadores gratuitos tienen la misma experiencia competitiva y la misma velocidad de movimiento.
  - **Un solo nivel de moneda de juego** con precios claros.
  - Investigaciones académicas de **2025 (USENIX)** indican que **más del 40–50% de los usuarios son niños menores de 13 años**.
  - **Patrones oscuros a evitar:** jerarquías visuales falsas (botón de compra grande y brillante frente a un "No gracias" diminuto o gris), presión en pantallas de muerte o cuentas regresivas para revivir pagando, y varias monedas ficticias que esconden el costo real. Estas prácticas atraen escrutinio de la FTC y de la UE.
- **V-46 (deseabilidad/rarezas):** no se habló de un sistema de rarezas como tal, más allá de la división común/rara/exclusiva de la tabla.
- **V-24 (artículos aleatorios pagados):**
  - **Qué cuenta como Paid Random Item:** todo ítem comprado directamente con Robux, o con monedas de juego que se puedan comprar con Robux. Incluye ruletas, cajas, huevos y mejoras aleatorias.
  - **Probabilidades:** deben mostrarse en **porcentajes exactos antes de pagar**, y su **suma debe ser exactamente 100%**. Si hay muchas opciones se puede usar un botón "Detalles"/"Info", pero **no basta un ícono genérico sin texto**.
  - **Nunca perder la tirada:** está **prohibido** que un jugador pague y no reciba nada.
  - **Suerte y sistemas de piedad (pity):** sus efectos deben explicarse, y las probabilidades en pantalla deben **actualizarse en tiempo real**.
  - **PolicyService:**
    - **`ArePaidRandomItemsRestricted = true`** (jurisdicciones como Bélgica, Países Bajos, Reino Unido, Australia o Brasil): hay que ocultar la caja o ruleta y ofrecer una compra directa a un precio equivalente.
    - **`IsPaidItemTradingAllowed = false`**: hay que desactivar el intercambio para ese jugador.
    - Si la llamada falla, el ejemplo de la fuente asume "restringido" por defecto.
  - **Recomendación para el MVP:** **no usar gacha de pago** y vender por compra directa, con monedas o con Robux. Una caja que solo se abre con monedas ganadas jugando, sin forma de comprar esas monedas con Robux, **no cuenta como ítem aleatorio de pago**.

### Implicaciones para "El Zombie"
- **Decisión recomendada:** nada de gacha de pago en el MVP, solo compra directa. Si alguna vez hay cajas, que sean solo con monedas ganadas y que esas monedas no se vendan por Robux.
  - *Tensión con V5:* V5 propone vender paquetes de monedas por Robux. Si se hace eso, cualquier caja que use esas monedas pasa a ser ítem aleatorio de pago (inferencia).
- Orden de producción de cosméticos: **1) skins de zombie/humano, 2) trails y partículas, 3) mascotas después del MVP**.
- Una sola moneda de juego, botones de compra y de rechazo simétricos, y nada de "revivir por Robux". Esto protege al público infantil y a la vez la D7.
- Precios de referencia para la primera tienda: **skins de 100–500 monedas, exclusivas de 99–199 Robux y trails de 49 Robux**. Son sugerencias del modelo con citas parciales; hay que validarlas.

---

## Lote V5 — Pases, productos, DevEx y cuánto hace falta (V-21, V-22, V-45)

### Respuesta
- **V-21 (qué se vende y a qué precio):** la fuente clasifica cinco vías de ingreso.

  | Mecanismo | Tipo | Rango de precio |
  |---|---|---|
  | Game Passes | Compra única y permanente | 99–799 Robux |
  | Developer Products | Consumibles repetibles | 25–499 Robux |
  | Premium Payouts | Ingreso pasivo por el tiempo de juego de usuarios Premium | Automático |
  | Suscripciones | Cobro mensual recurrente | $2.99–$9.99 USD al mes |
  | Immersive Ads | Pago por impresiones válidas (mayores de 13 años) | — |

  **Catálogo sugerido para el MVP:**
  - **Pase VIP Zombie, 199–299 Robux:** etiqueta de chat, borde dorado, 1 skin exclusiva y un trail cómico. **No altera la velocidad.**
  - **x2 Monedas, 149–199 Robux.**
  - **Radio/Boombox, 99–149 Robux:** solo con sonidos aprobados por Roblox.
  - **Paquetes de monedas:** 250 por 49 Robux, 600 por 99 Robux y 1,500 por 199 Robux *(sin cita)*.
  - **Donación/propina, 25–100 Robux:** debe quedar explícito que no da ninguna ventaja.
  - **Implementación:**
    - `UserOwnsGamePassAsync` envuelto en `pcall`, más el evento `PromptGamePassPurchaseFinished`.
    - `ProcessReceipt` debe devolver `PurchaseGranted` solo después de acreditar. Si el jugador no está, devuelve `NotProcessedYet`.
- **V-22 (DevEx y requisitos):**
  - **Mínimo: 30,000 Robux ganados**, aproximadamente **$105 USD**, sujeto a la tasa y a retenciones fiscales.
  - **Robux ganados válidos:** ventas dentro de la experiencia (Game Passes, Developer Products, skins del juego) y **Premium Payouts**. **No valen** las transferencias de grupo ajenas al desarrollo, las compras con tarjeta personal ni la reventa especulativa.
  - **Requisitos:**
    - **Ser mayor de 13 años con identidad verificada.**
    - Cuenta de cobro compatible, por ejemplo Tipalti, y formularios fiscales *(sin cita)*.
    - Cuenta y experiencia en **buen estado**: sin estafas, DMCA ni violaciones recientes.
  - **No dio la tasa exacta por Robux** (ver Seguimiento).
- **V-45 (cuánto hace falta):**
  - Según NotebookLM, el creador se queda con el **70% de las ventas** de Game Passes y Developer Products *(sin cita)*.
  - Para 30,000 Robux netos harían falta unos **43,000 brutos**, por ejemplo **215 ventas de x2 Monedas a 199** o **430 paquetes de 99** *(cálculo sin cita)*.
  - Los Premium Payouts suelen ser **15–30% del total** en juegos casuales de rondas *(sin cita)*.
  - **No dio CCU, visitas diarias, tasa de pagadores ni ARPPU** (ver Seguimiento).

### Implicaciones para "El Zombie"
- La meta DevEx se traduce en **unos 43,000 Robux brutos de ventas**, es decir, del orden de **cientos de compras**, no de miles. Es alcanzable si hay retención (cálculo de la fuente; el 70% hay que verificarlo).
- **Requisito de edad e identidad:** quien cobre DevEx debe cumplir la edad mínima y verificar su identidad. Hay que decidir pronto **a nombre de quién va el juego (cuenta o grupo)** y quién cobrará (inferencia).
- Primer catálogo realista: **x2 Monedas (149–199), Pase VIP cosmético (199–299) y 2–3 paquetes de monedas**, más una propina. Todo cosmético o de conveniencia.
- Premium Payouts recompensa el **tiempo de sesión**, así que cada minuto extra de sesión también es dinero.
- No mezclar paquetes de monedas comprables con cajas aleatorias (ver V4).

---

## Lote V6 — Algoritmo, ícono/miniaturas, viralidad con $0 y clips (V-25, V-26, V-40, V-41)

### Respuesta
- **V-25 (algoritmo):**
  - Repite la **matriz 2×2 Retención × Monetización**. Baja en ambos ejes recibe impresiones mínimas, mejorar uno de los dos da una recomendación moderada, y el máximo es para alta en ambos, con la retención como requisito indispensable.
  - Ventanas **D1, D2–7 y D8–28**.
  - **Las 5 señales:** *play days*, *play time*, *intentional co-play days*, *Robux spent* y *spend days*.
  - **25% del top 100** del Home Feed publicado en los últimos 90 días.
  - **Brookhaven:** gasto por debajo del percentil 50 en D8–D28, gasto de por vida menor a $70 y retención por encima del percentil 90. **Más del 90% de los ingresos** de estos modelos viene de usuarios retenidos a largo plazo, no de transacciones forzadas en los primeros días.
  - **Búsqueda y amigos:** juegos asimétricos como **Flee the Facility** reciben gran parte de su tráfico por **búsqueda directa (Search)** y **presencia de amigos (Social/Co-Play)**, no solo por el Home Feed. Las palabras clave descriptivas en el título ayudan a la búsqueda.
- **V-26 (ícono y miniaturas):**
  - **Analogía del restaurante** de la dirección de producto de Roblox: la **"Cocina"** es la retención, el gameplay y la monetización; la **"Fachada"** es el ícono, el título y las miniaturas. **"El clic filtra todas las señales"**: si el empaque no convierte, el resto de las métricas no recibe impresiones.
  - **Dos tasas de entrada:** CTR, y **Playthrough Rate** (los que entran y se quedan en lugar de salir decepcionados).
  - **Reglas:**
    - **Pruebas A/B gratuitas** de miniaturas e íconos en el Creator Dashboard, con significancia estadística.
    - **Un punto focal claro, alto contraste de color** y personajes con **expresiones de emoción o tensión**. Ejemplo: humano con cara de pánico forcejeando con un zombie cómico.
    - **Prohibido:** miniaturas engañosas (clickbait), copiar arte de otros y prometer recompensas falsas. Puede llevar a la desindexación del juego y a la suspensión de la cuenta.
  - No dio reglas de texto ni de tamaño.
- **V-40 (viral con $0):**
  - **TikTok y YouTube Shorts** son el canal externo con mayor conversión hacia Roblox.
  - La viralidad sale de una mecánica que **exige jugar juntos**, no de ventanas invasivas que pidan invitar amigos.
  - **Servidores privados** gratis o de costo simbólico para creadores y grupos.
  - **Playbook de desarrolladores con más de 70 experiencias publicadas:** lanzar el MVP temprano en vez de trabajar años a oscuras, vigilar los embudos de retención (si se abandona en la carga o en la primera intermisión) y hacer **live ops quincenales**.
- **V-41 (clipeable):**
  - **Rescates en el segundo 2.9** de la barra.
  - **Huidas caóticas en la Estampida**, con una oleada masiva esquivando zombies.
  - Momentos de **alta comedia o de tensión de rescate**.

### Implicaciones para "El Zombie"
- **Prioridad de "fachada":** antes de lanzar, preparar al menos **2 versiones de ícono/miniatura** para probarlas en A/B (por ejemplo, primer plano de agarre con pánico frente a multitud en la Estampida).
- El título debe llevar **palabras clave descriptivas en inglés y español** (zombie, tag, infection, escape) para captar tráfico de búsqueda, como Flee the Facility (inferencia sobre las palabras concretas).
- Diseñar la barra de 3 s para que se **vea bien en cámara**: grande, en rojo al final y con un efecto al rescatar. Es el momento clip por excelencia.
- Nada de clickbait: puede costar la desindexación.

---

## Lote V7 — Mapas, móvil, moderación y etiquetas de madurez (V-16, V-19, V-36, V-37, V-44)

### Respuesta
- **V-16 (cuántos mapas y rotación):**
  - **No dio el número de mapas** para el MVP ni para el lanzamiento, ni el sistema de rotación (votación, aleatorio o por nivel). Lo único: en V8 pidió lanzar con **1 mapa clásico y 1 de Estampida**, y en V2 sugirió **2 mapas temáticos low poly** en el mes 3.
  - **Detalles técnicos:**
    - Plantillas en `ServerStorage.Maps`: no se replican, así que no gastan memoria en el móvil. Se clonan y se destruyen en cada ronda.
    - Spawns como `Parts` anclados, invisibles y sin colisión. **Nunca un `SpawnLocation` dentro de la arena**: el único va en el Lobby.
    - Teletransporte con `PivotTo` teniendo en cuenta el `HipHeight`.
  - **Mapa de Estampida:** rectangular, largo para correr y con un ancho acotado para que los zombies puedan interceptar. Tiene una zona segura en cada extremo y una zona central abierta. Dentro de las zonas seguras, el atributo `InSafeZone = true` impide que el contacto active la barra.
- **V-19 (móvil y UI):**
  - **Más del 70% de los usuarios** juega en teléfonos y tabletas.
  - **Reglas:**
    - `StreamingEnabled` es obligatorio.
    - `RequestStreamAroundAsync` durante el "Get Ready", para que nadie caiga al vacío.
    - `CollisionFidelity` en Box o Hull para la decoración, y `PreciseConvexDecomposition` solo para los suelos.
    - Evitar botones pequeños y texto saturado. Usar indicadores 3D (`Highlight`, `ProximityPrompt`) para no tapar los controles táctiles.
  - **No dio medidas concretas** de botones ni de zonas del pulgar.
- **V-36 (qué provoca moderación):**
  - **Chat:** es obligatorio usar **`TextChatService`** con sus filtros nativos. Un chat propio que salte los filtros es una violación directa que puede **cerrar el juego**.
  - **Enlaces externos:** está **prohibido** poner textos, carteles o enlaces a Discord, YouTube o webs externas dentro del juego. Solo se permiten los **Social Links oficiales** de la página del juego, para cuentas **verificadas de 16 años o más**.
  - **Mensajes a menores:** controles estrictos sobre los mensajes directos a menores. **Más del 40%** de la comunidad tiene menos de 13 años.
  - **Prácticas predatorias** (USENIX 2025): compras forzadas tras morir y botones asimétricos o engañosos.
  - Desde V6: **miniaturas engañosas, arte copiado y recompensas falsas** pueden causar desindexación o suspensión.
- **V-37 / V-44 (etiquetas de madurez y representación):**
  - Al publicar se completa el **cuestionario de madurez** del Creator Dashboard.
  - Para mantener el juego accesible a todas las edades, como **Adopt Me!** o **Freeze Tag**, recomienda marcar **violencia ligera e irrealista** y quedar en la categoría **"Minimal"**.
  - **No explicó** los niveles Mild, Moderate y Restricted, ni cómo tratar sangre, terror o la "conversión" en zombie.

### Implicaciones para "El Zombie"
- **Objetivo de etiqueta: "Minimal"**. Zombies caricaturescos, sin sangre ni gore, y la "conversión" como un cambio de color o skin con efecto cómico. *Esto último es una inferencia nuestra: la fuente solo dice "violencia ligera irrealista".*
- **Chat:** usar solo `TextChatService`. **Nada de enlaces a Discord dentro del juego**; la comunidad externa se promociona con los Social Links oficiales cuando alguien del equipo tenga 16 años o más y esté verificado.
- Mobile-first desde el día 1: **StreamingEnabled, precarga de mapa y colisiones simples en la decoración low poly**. La UI debe ser mínima y apoyarse en indicadores 3D.
- El mapa de Estampida necesita **zonas seguras con inmunidad** (`InSafeZone`) y una franja central acotada.
- Hay que definir nosotros cuántos mapas y cómo rotan. Propuesta (inferencia): en el MVP, **rotación aleatoria entre 1 clásico y 1 Estampida**; votación cuando haya 3 mapas o más.

---

## Lote V8 — Plan de lanzamiento y videos cortos (V-30, V-31)

### Respuesta
- **V-30 (plan de lanzamiento):**
  - **Regla base**, según directores de estudio con **70–80 lanzamientos** (RDC): el peor error del novato es trabajar un año a oscuras sin métricas. Hay que **lanzar un MVP jugable cuanto antes** e iterar con datos.
  - **Qué lanzar:** Lobby, **1 mapa clásico, 1 mapa de Estampida**, barra de agarre de 3 s y guardado de monedas. "No esperen a tener 10 mapas o 50 skins."
  - **Al abrir:** revisar los **embudos de retención** del Creator Analytics Dashboard. Por ejemplo, si solo el **40%** pasa la primera ronda o muchos abandonan en la primera intermisión, hay que ajustar la espera o simplificar la UI de inmediato.
  - **Los primeros 3 días son una "ventana de arreglos":** errores de consola, desincronización y velocidades de persecución. El diagrama sugiere **parches en 48–72 h**.
  - Repite el **25% del top 100 publicado en los últimos 90 días**.
  - **Comunidad:**
    - Crear un **Grupo de Roblox** del juego con un bono de **+10% de monedas** para sus miembros, que además reciben notificaciones de cada actualización.
    - **Códigos promocionales**, incluidos **códigos propios para creadores pequeños**.
    - **Servidores VIP gratis** con un **panel para el dueño**: forzar el mapa de Estampida o cambiar la proporción de zombies, pensado para streamers.
  - **Live ops quincenales:**
    - Actualización 1: una skin nueva y rotación de texturas de mapa.
    - Actualización 2: un modo temporal, por ejemplo Estampida a doble velocidad el fin de semana.
    - Generan picos de retorno en D7 y D28.
  - **No respondió:** semanas previas (pruebas cerradas, Discord, servidores de prueba), día y hora del lanzamiento, insignias, ni cuándo usar anuncios pagados o Sponsored.
- **V-31 (formato de videos):**
  - **TikTok y Shorts** son el canal externo más efectivo.
  - **Tres pilares:**
    1. **"Clutch save" de 2.9 s:** suspenso, resolución y euforia en **menos de 10 s**.
    2. **El caos de la Estampida:** tomas aéreas o en tercera persona de **15–20 humanos** corriendo mientras **2 zombies** cazan en el centro. El desorden atrapa en los **primeros 2 s**.
    3. **Humor absurdo y skins cómicas:** **Steal a Brainrot** demuestra la tracción del humor rápido y los avatares ridículos.
  - **Guion de clip vertical de 15–25 s** *(sin cita, propuesta del modelo)*:

    | Segmento | Tiempo | Contenido |
    |---|---|---|
    | Gancho | 0–3 s | Zoom al atrapado con la barra casi llena y texto "¡¡A 0.1 SEGUNDOS DE MORIR!!" |
    | Tensión | 3–8 s | Forcejeo y cuenta regresiva sonora |
    | Clímax | 8–12 s | Rescate con explosión de partículas |
    | CTA | 12–15 s | "El Zombie en Roblox — ¡Prueba escapar con tus amigos!" |
  - **No dio** la frecuencia de publicación ni datos de colaboraciones pagadas.

### Implicaciones para "El Zombie"
- **Lanzar pronto y pequeño**, y reservar los **primeros 3 días después del lanzamiento** para arreglar cosas. Hay que dejar tiempo de equipo libre esa semana (inferencia).
- Antes del lanzamiento conviene tener listos: **Grupo de Roblox con bono, sistema de códigos y servidores VIP con panel**. Los tres son baratos y se pueden compartir con creadores.
- **Ritmo de 14 días** para las actualizaciones, alternando contenido (skin) y evento (modo temporal). Con menos de 5 h por persona a la semana, hay que planearlo como un mini-sprint (inferencia).
- Plantilla de clip: **gancho en 0–3 s con la barra casi llena**. Hay que capturar ese momento desde los playtests, por ejemplo con una cámara de repetición o espectador (inferencia).
- El lanzamiento del día D (hora, insignias, Sponsored) queda **sin respuesta** y hay que investigarlo en la documentación oficial.

---

## Seguimiento 1 — Cifras clave: retención, DevEx, conversión y género (V-08, V-22, V-45, V-01)

> Las citas de esta respuesta vienen en formato `[cite: N]` copiado del texto de una fuente. Eso sugiere que parte de las 42 fuentes son **informes compilados por IA** (tipo "Deep Research"), así que varias cifras son de segunda mano. NotebookLM tampoco respetó la instrucción de escribir "no está en las fuentes", y dio estimaciones propias en algunos puntos.

### Respuesta
- **Retención (D1/D7/D30):** **otra vez no dio porcentajes de referencia** (malo, aceptable, bueno, excelente). Solo repitió:
  - Ventanas D1, D2–7 y D8–28.
  - Sesión media objetivo de **más de 15–20 min**.
  - **25% del top 100** publicado en los últimos 90 días.
- **DevEx:**
  - **Tasa: unos $0.0035 USD por Robux**, es decir **$3.50 por cada 1,000 Robux**. **30,000 Robux equivalen a unos $105.**
  - **Requisitos:** **13 años o más**, verificación con **documento de identidad oficial o escaneo facial**, y **registro fiscal en Tipalti**.
  - **Comisión:** Roblox retiene el **30%** de cada venta dentro de la experiencia y **el creador recibe el 70%**. Para el primer cobro hacen falta **unos 42,857 Robux brutos** (cálculo sin cita).
  - **Premium Payouts:** entre el **15% y el 30%** del total de Robux en títulos con sesiones estables. Precio de Roblox Premium: **$4.99 USD al mes**.
- **Conversión e ingresos:**
  - **Tasa de pagadores: 0.5%–1.5%**, con un promedio de **cerca del 1%** en juegos free-to-play.
  - **ARPPU: 100–250 Robux brutos.**
  - **Volumen para unos 30,000 Robux al mes** *(sin cita)*: **unos 28,600 visitantes al mes (cerca de 1,000 visitas diarias)**, con **15–30 CCU de media** y **picos de 40–60 CCU** en fines de semana.
- **Brookhaven RP (caso de retención extrema):**
  - **Unos 1.4 millones de jugadores nuevos por día.**
  - Por encima del percentil 90 en tiempo de juego y co-play.
  - Monetización baja: por debajo del percentil 50 en gasto, sin RNG y con gasto de por vida menor a $70.
  - **Solo el 10% de sus ingresos** viene de jugadores en sus primeros 30 días; **el 90%** viene de usuarios retenidos durante meses.
- **Balance (amplía V1):**
  - De 2 a 14 jugadores: **1 zombie inicial**.
  - De 15 a 24 o más (o en la Estampida): **2 zombies iniciales**, y **como máximo 3 si el servidor supera los 20 jugadores**.
  - Resultados de **3–5 s** e intermisión de 15–20 s.
- **UI y empaque:**
  - **Tamaño táctil mínimo: 44 × 44 píxeles** por botón.
  - **Ícono de 512 × 512 px** y **miniaturas de 1920 × 1080 px (16:9)** *(sin cita)*.
- **Datos y red:**
  - Autoguardado: **180 s** con DataStore nativo y **300 s** con ProfileStore, que ahorra **hasta un 90%** de cuota.
  - **Cooldowns de 0.2–0.5 s** para las acciones críticas.
- **Demografía:** alrededor del **40%** de los usuarios tiene **menos de 13 años** y **más del 56% tiene menos de 16**.
- **Guion de clip:**
  - Gancho de 0–3 s con la barra casi llena.
  - Tensión de 3–10 s.
  - Rescate de 10–15 s.
  - CTA de 15–20 s con el nombre del juego.
  - Formato total de 15–25 s.
- **Género (persecución/tag/infección):** **no respondió**. No mencionó Piggy, Murder Mystery, Untitled Tag Game, Dead Rails ni Forsaken, ni dio cifras de visitas, saturación o críticas.

### Implicaciones para "El Zombie"
- **Meta DevEx traducida a operación** (cifras del cuaderno, en parte sin cita): con un 1% de pagadores y unos 150 Robux por pagador, **30,000 Robux netos al mes piden unas 1,000 visitas diarias y 15–30 CCU sostenidos**. Ese es el número a vigilar en el dashboard.
- Un solo cobro de DevEx (unos $105) se puede alcanzar **acumulando durante varios meses**; no hace falta lograrlo en uno solo. El objetivo real es la retención, no el pico de visitas (inferencia).
- **Quien cobre DevEx debe tener 13 años o más y verificar su identidad.** Hay que decidirlo antes de publicar los pases y productos.
- UI móvil: **botones de 44 × 44 px como mínimo**. Para la "fachada", un ícono de 512 × 512 y miniaturas de 1920 × 1080 (verificar las medidas oficiales).
- Balance: tope de **3 zombies iniciales** en servidores de más de 20 jugadores.

## Huecos y contradicciones

**Sin respuesta después de 11 consultas** (hay que buscarlo en otro cuaderno, en la documentación oficial o en observación directa):
- **Popularidad y saturación del género** de persecución, tag e infección (V-01): no hay ni una cifra de visitas, CCU ni número de competidores. No se mencionaron Piggy, Murder Mystery, Untitled Tag Game, Dead Rails ni Forsaken.
- **Qué critican los jugadores** de los juegos del género (V-03) y **qué necesita un juego nuevo para destacar** dentro de él (V-47).
- **Popularidad de modos tipo Sharks and Minnows** en Roblox (V-48).
- **Benchmarks numéricos de retención D1/D7/D30** (V-08). Se pidieron dos veces y no aparecieron. Solo están las ventanas (D1, D2–7, D8–28) y la sesión objetivo de 15–20 min o más.
- **Primeros 60 s** (V-07): solo hay principios ("mecánica en 15–30 s", "bono en el primer minuto"), no una secuencia probada.
- **Cómo proteger a los nuevos frente a los veteranos** (V-43): sin respuesta.
- **Qué hace deseable una skin y cómo diseñar rarezas** (V-12, V-46): sin respuesta.
- **Número de mapas y sistema de rotación o votación** (V-16): solo "1 clásico + 1 Estampida para lanzar".
- **Niveles de madurez Mild, Moderate y Restricted, y cómo tratar la "conversión", el terror y la sangre** (V-37, V-44): solo "violencia ligera irrealista y Minimal".
- **Plan previo al lanzamiento y día D** (V-30): pruebas cerradas, día y hora, insignias, y **cuándo usar anuncios o Sponsored**.
- **Frecuencia de publicación** de clips y colaboraciones con creadores (V-31).

**Cifras que conviene verificar en la documentación oficial antes de decidir:**
- **Tasa de DevEx de $0.0035 por Robux (30,000 Robux ≈ $105).** *Nota del redactor, no viene del cuaderno:* Roblox anunció en 2025 una subida de la tasa de DevEx, posiblemente a unos $0.0038 por Robux. Si es así, 30,000 Robux serían unos $114. Hay que confirmar la tasa y el mínimo vigentes.
- **Requisitos de DevEx:** 13 años o más, verificación de identidad (documento o escaneo facial), Tipalti y cuenta en buen estado. Confirmar si hoy piden algo más, como correo verificado o algún requisito de Premium.
- **Reparto del 70/30** en Game Passes y Developer Products. NotebookLM lo dio primero sin cita y después con una cita copiada de otra fuente.
- **Tasa de pagadores (0.5–1.5%), ARPPU (100–250 Robux) y "1,000 visitas diarias / 15–30 CCU"** para 30,000 Robux al mes. Son estimaciones; la última no tiene cita.
- **Premium Payouts = 15–30% del total.** Viene de una fuente secundaria.
- **Medidas del ícono (512 × 512) y de las miniaturas (1920 × 1080)** *(sin cita)*, y el **mínimo táctil de 44 × 44 px**.
- **Social Links solo para cuentas verificadas de 16 años o más**, y la prohibición de enlaces externos dentro del juego.
- **Lista de países** con `ArePaidRandomItemsRestricted`: en V1/V2 eran "Bélgica, Países Bajos"; en V4 se añadieron Reino Unido, Australia y Brasil.
- **Precios sugeridos:** paquetes de monedas (250/49, 600/99 y 1,500/199 Robux) y skins de 100–500 monedas. Son propuestas del modelo sin cita, no datos de mercado.

**Contradicciones o tensiones detectadas:**
- **Duración de la pantalla de resultados:** 5 s (V2) frente a 3–5 s (Seguimiento). Es menor.
- **Zombies iniciales:** V1 dice "2 con 15 o más jugadores"; el Seguimiento añade "como máximo 3 con más de 20". Son compatibles, pero hay que fijarlo nosotros.
- **Paquetes de monedas por Robux (V5) frente a cajas con monedas "solo ganadas" (V4):** si se venden monedas, cualquier caja que use esas monedas pasa a ser ítem aleatorio de pago y le aplican todas las reglas de PolicyService y de probabilidades. Hay que elegir una de las dos vías.
- **Edad del público:** "más del 40–50% son menores de 13" (V4) frente a "alrededor del 40% menores de 13 y más del 56% menores de 16" (Seguimiento). No es contradictorio, pero las cifras varían según la fuente.
- **Calidad de las fuentes:** el cuaderno tiende a devolver el mismo "plan de 6 meses" sin importar la pregunta, y parte de sus fuentes parecen informes generados por IA (citas `[cite: N]`). Las cifras sin cita de este documento deben tratarse como hipótesis.
