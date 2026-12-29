# Mapa "Dentro del arcade" (Estampida)

Eres del tamaño de un juguete y corres entre maquinitas gigantes encendidas, bajo un túnel de luces y con un sol retro al fondo. Los humanos la cruzan de punta a punta mientras los zombies los esperan en medio. Decisión: [D-22](../DECISIONES.md).

> **En obra (subfase 4.23):** el arcade se rehace como un pinball gigante. El diseño nuevo está justo abajo; lo que sigue después describe la versión `arcade-2`, que sirve hasta que la nueva quede probada.

## Versión 3: pinball gigante

Eres del tamaño de un juguete y cruzas una mesa de pinball encendida. **Cada cruce mete una bola gigante más:** en el último hay cuatro rodando a la vez. Ese es el momento para grabar.

**Medidas.** Mesa de unos 400 × 400 contando lo que se ve alrededor. Pista: 380 de largo (X) por 160 de ancho. Zonas seguras de 40 × 160 en los dos extremos (X de −190 a −150 y de 150 a 190). Se cruzan **300 studs, igual que antes**, para conservar los tiempos. La pista se ve igual desde los dos lados (girada 180°), porque se cruza de ida y de vuelta.

| X (y su espejo) | Tramo | Qué hay |
|---|---|---|
| 150 a 112 | **Salida** | 4 resortes que te lanzan unos 55 studs, y 2 pares de flippers que dan un golpe cada pocos segundos |
| 112 a 62 | **Topes** | 8 o más topes redondos que te rebotan, trampolines y un carril para la bola |
| 62 a 22 | **Drenaje** | Hoyo con 4 caminos: puente ancho y seguro, pisos que se apagan, topes para saltar y una rampa alta con barandal |
| 22 a −22 | **Centro** | Isla con el gran letrero, 2 carriles de bola, escondites, power-ups y una palanca que baja las dianas y abre un atajo sobre el hoyo |

- **Siempre hay un camino lento y seguro de 14 o más de ancho** de zona a zona, sin saltos ni golpes de flipper.
- Los huecos entre topes miden 14 o más: rebotas, pero no te quedas atorado.
- Nada convierte a nadie: los golpes solo empujan y caer al hoyo te regresa al último piso firme.
- **El cruce termina antes si ya llegaron todos** (idea 26): no se espera el reloj.
- Color: noche de neón. Cian en la zona azul, rosa en medio, naranja al final, sobre azul marino y morado.

- **Versión:** `arcade-2`, 510 piezas. Constructor: [construir-mapas-extra.luau](../../scripts/map/construir-mapas-extra.luau).
- **Tamaño:** 360 studs de zona a zona, 70 de ancho. Zona azul al oeste y zona naranja al este.
- **Funciona en los dos sentidos:** los cruces van de ida y de vuelta.

## Tramos (X desde el centro)

| De | A | Qué hay | Cómo se pasa |
|---|---|---|---|
| −180 | −150 | Maquinitas | Sirven para taparse |
| −150 | −90 | 5 barras que giran | Se saltan o se rodean; si te pegan, te empujan |
| −70 | −10 | Hoyo con 3 caminos | Puente seguro (norte), pisos que se apagan (centro), botones para saltar (sur) |
| −10 | 10 | Isla con una palanca gigante | Descanso y power-ups |
| 10 | 70 | El mismo hoyo, al revés | El puente seguro queda al sur |
| 90 | 150 | 4 monstruos de pixeles que van y vienen | Se espera el hueco |
| 150 | 180 | Maquinitas | Sirven para taparse |

Los pisos que se apagan parpadean en blanco 0.9 s antes. **Caer a un hoyo no convierte a nadie:** regresas al último piso firme, y solo pierdes tiempo.

## Cómo está hecho

- **El color dice dónde estás:** cian en la zona azul, rosa en medio y naranja al final (arcos, orillas y maquinitas).
- **Modelos propios** (maquinita, monstruo, palanca, barra, botón, loseta, moneda, corazón y estrella): [modelos-arcade.luau](../../scripts/map/modelos-arcade.luau). La maquinita y el monstruo son dos modelos cada uno, para pintar una parte sin cambiar la otra.
- **Pantallas, letreros, alfombra y cuadrícula:** [pintar.py](../../scripts/arte/arcade/pintar.py). Los 8 juegos son inventados: nada de juegos reales.
- **Cielo:** [arcade.py](../../scripts/arte/cielos/arcade.py). La hora del mapa es 14 aunque parezca de noche, porque de noche Roblox oscurece el cielo pintado.
- **Los choques no cambiaron:** son cajas y cilindros invisibles con las mismas medidas que antes. Si mueves un modelo, mueve también su choque.
- **Un modelo se sube siempre centrado en (0, 0, 0).** Si no, Roblox lo puede dibujar corrido de su pieza (nos pasó con las maquinitas y las casas de Esmeralda). Los dos archivos de modelos ya lo hacen solos con `centered`.

## Reglas de los cruces (propuesta hasta el playtest)

4 cruces de 54, 51, 48 y 45 segundos, y 6 monedas por cruce (en total, lo mismo que 8 cruces de 3).

Antes eran 38, 35, 32 y 29 s y no alcanzaban. Medido en Studio el 2026-12-24 con jugadores simulados que cruzan sin zombies:

| Estilo | Tiempo |
|---|---|
| Solo caminar, derecho y sin esquivar | 37 a 43 s |
| Correr derecho sin esquivar | 30 a 35 s |
| Correr por el puente seguro | 27 a 34 s |
| Correr por los botones | 30 a 31 s |
| Esperar los pisos que se apagan | 40 a 55 s |

La regla: quien solo camina alcanza a llegar si nadie lo atrapa, y quien corre alcanza aunque lo atrapen y lo rescaten una vez. Si se alarga o se acorta la pista, hay que volver a medir.

## Qué revisar jugando

- ¿Alcanza el tiempo en teléfono, sobre todo en el último cruce?
- ¿Los zombies se amontonan en el puente seguro?
- ¿Los golpes se sienten justos o desesperan?
