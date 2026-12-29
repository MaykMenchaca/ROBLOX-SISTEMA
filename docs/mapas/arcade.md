# Mapa "Dentro del arcade" (Estampida)

Eres del tamaño de un juguete y corres entre maquinitas gigantes encendidas, bajo un túnel de luces y con un sol retro al fondo. Los humanos la cruzan de punta a punta mientras los zombies los esperan en medio. Decisión: [D-22](../DECISIONES.md).

- **Dibujo:** Blender, [escena.py](../../scripts/map/arcade/escena.py) (versión p1): 196,084 triángulos, 45 modelos, 232 piezas y 237 choques.
- **Acuerdo de piezas** (flippers, topes, bolas, zonas): [interactivo.md](interactivo.md).
- La versión anterior (`arcade-2`, de maquinitas) quedó guardada en `ServerStorage.MapasGuardados`.

## Pinball gigante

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

## Tiempos de los cruces (propuesta hasta el playtest)

4 cruces de 54, 51, 48 y 45 segundos, y 6 monedas por cruce. Si llegan todos, el cruce termina en el momento.

Medido en Studio el 2026-12-28 con un jugador simulado que **solo camina** (16 studs por segundo) y no salta, sin zombies:

| Cruce | Bolas | Tardó | Golpes | Caídas al hoyo | Le daban |
|---|---|---|---|---|---|
| 1 | 1 | 26 s | 1 | 0 | 54 s |
| 2 | 2 | 24 s | 2 | 0 | 51 s |
| 3 | 3 | 34 s | 6 | 3 | 48 s |
| 4 | 4 | 30 s | 10 | 1 | 45 s |

La regla: quien solo camina alcanza a llegar si nadie lo atrapa, y quien corre alcanza aunque lo atrapen y lo rescaten una vez. No se atoró ninguna vez. Si se alarga o se acorta la pista, hay que volver a medir.

## Qué revisar jugando

- Con zombies de verdad, ¿sobra tiempo? El reloj da casi el doble de lo que tarda quien camina.
- ¿Los zombies se amontonan en el puente seguro?
- ¿Los golpes se sienten divertidos o desesperan, sobre todo con 4 bolas?
- En teléfono: ¿se ven bien los pisos que avisan antes de apagarse?
