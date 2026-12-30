# Mapa "Salón Gigante" (Infección)

Eres del tamaño de un lápiz y corres por un salón de clases enorme, de día y muy colorido. De dónde salió: [siguientes.md](siguientes.md).

![El Salón Gigante en Roblox](img/salon.jpg)

- **Dibujo:** Blender, [escena.py](../../scripts/map/salon/escena.py) (versión v1): 143,995 triángulos, 48 modelos, 112 piezas y 416 choques.
- **Acuerdo de piezas** (globos, tirolesas, palancas, viento): [interactivo.md](interactivo.md).
- **Medidas:** 380 × 300 y 112 de alto. Las mesas miden 22 y el jugador 5; cada libro de una escalera sube 4.4, para alcanzarlo de un salto.
- **Luz:** cálida. Con la azulada de siempre, las paredes se ven grises. El techo no hace sombra, para que entre el sol.
- **Sonido del viento:** [viento.py](../../scripts/arte/sonidos/viento.py).

## Zonas

| Zona | Qué hay |
|---|---|
| **Piso** | Tapete con castillo de cubos y tren, fuerte de cartón, 4 mochilas y 3 tubos que se atraviesan, y crayones |
| **6 mesas** | Se sube por las sillas con libros y se cruza por puentes de regla y lápiz |
| **Escritorio del maestro** | Escalera de cajones abiertos y un túnel por debajo |
| **Orillas** | Muebles con cubículos y un pasillo por dentro, y túnel de los ratones ("MOUSE ST.") detrás de la pared del pizarrón |
| **Arriba** | Librero de esquina con escalera de libros hasta 88 de alto y repisa de juguetes a 44 |

## Para jugar con ello

- **12 tachuelas** para brincar, **6 resortes** que te lanzan y **4 tirolesas**.
- **2 racimos de globos** que suben a la repisa de juguetes.
- **6 palancas en 3 grupos** (dos por grupo): mueven las puertas de los cubículos (A), un puente de regla (B) y la puerta del fuerte (C).
- **3 canicas** que ruedan y **un tren** que da vueltas: te empujan.

## El viento

- Avisa 3 segundos antes, dura **16 segundos** y se repite unos 32 segundos después.
- Giran los 4 ventiladores. Si brincas entre las mesas, el viento te lleva volando a la siguiente fila: hacia un lado en la de adelante y hacia el otro en la de atrás. En medio hay 2 remolinos que te suben desde el piso.
- En el aire te puedes mover. Pisando algo, el viento no te mueve. Tampoco se lleva a quien está en un agarre o aturdido.
- También se abren solas las 3 puertas de papel.

Los tiempos y distancias son **propuesta** hasta el playtest. Están en `Maps.luau`, `WindRules.luau` y `escena.py`.

## Lo que ya se probó (2026-12-29)

- Con un programa que recorre los choques: se llega caminando a las 16 apariciones, a 5 de las 6 palancas, a 7 de los 8 power-ups y a 2 de las 4 tirolesas. Lo demás está en la repisa de juguetes, a la que se sube en globo o con resorte.
- Con otro programa: ningún resorte choca con nada en su vuelo.
- En Studio, con un jugador: el viento lo lleva de un lado al otro del salón y el remolino lo sube del piso; al terminar cae normal.

## Qué revisar jugando

- **No se ha probado en vivo:** globos, resortes, tirolesas, palancas, puertas de papel ni canicas, ni jugar con varias personas.
- ¿El viento ayuda demasiado a escapar? ¿Marea?
- ¿Alguien se queda arriba del librero o de la repisa sin que lo alcancen?
- En teléfono: ¿va lento?
- El mapa no tiene portal en el lobby: por ahora se vota con la tarjeta.
