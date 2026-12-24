# Mapa "Dentro del arcade" (Estampida)

Eres del tamaño de un juguete y corres entre maquinitas gigantes encendidas, bajo un túnel de luces y con un sol retro al fondo. Los humanos la cruzan de punta a punta mientras los zombies los esperan en medio. Decisión: [D-22](../DECISIONES.md).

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

4 cruces de 38, 35, 32 y 29 segundos, y 6 monedas por cruce (en total, lo mismo que 8 cruces de 3). Medido en Studio con un robot que casi no esquivaba: 29 a 36 s caminando y 20 s a 22 studs/s.

## Qué revisar jugando

- ¿Alcanza el tiempo en teléfono, sobre todo en el último cruce?
- ¿Los zombies se amontonan en el puente seguro?
- ¿Los golpes se sienten justos o desesperan?
