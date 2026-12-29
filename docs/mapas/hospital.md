# Mapa "Hospital en Cuarentena" (Infección)

Un hospital cerrado de noche: letrero al que se le fundió una letra, ambulancias en la entrada y un laboratorio con cápsulas verdes. Es serio como el [Pueblo](pueblo.md), pero para todas las edades: sin sangre, heridas ni sustos de golpe. De dónde salió: [siguientes.md](siguientes.md).

- **Dibujo:** Blender, [escena.py](../../scripts/map/hospital/escena.py) (versión v3): 164,764 triángulos, 57 modelos, 273 piezas y 972 choques.
- **Acuerdo de piezas** (elevador, tirolesas, palancas, puertas): [interactivo.md](interactivo.md).
- **Cielo:** el mismo del Pueblo.
- **Medidas:** terreno de unos 320 × 290; el edificio mide 200 × 144, con dos pisos, azotea y un patio en medio.

## Zonas

| Zona | Qué hay |
|---|---|
| **Planta baja** | Recepción, comedor, entrada de ambulancias, cuartos, farmacia, laboratorio, lavandería, rayos X, cocina, archivo y quirófano |
| **Segundo piso** | Cuarentena, oficinas, terapia, descanso de médicos, otro laboratorio, cuartos, pediatría y biblioteca |
| **Azotea** | Helipuerto con helicóptero ambulancia, tanques de agua, climas y tuberías |
| **Patio** | Árboles, bancas, colchones y el elevador |
| **Afuera** | Estacionamiento, carpas, jardín, contenedores y planta de luz |

## Para jugar con ello

- **Elevador que se mueve de verdad:** espera unos 4 segundos en cada piso y tarda 3.5 en cambiar. Sus puertas solo se abren cuando está ahí.
- **Escaleras:** 2 por dentro, 2 de emergencia por fuera y 2 a la azotea.
- **5 ductos** bajos de lámina que unen cuartos.
- **2 tubos de la ropa:** te dejas caer del segundo piso a la planta baja.
- **2 extractores de aire** que te avientan del jardín a la azotea y **4 tirolesas** para bajar.
- **8 colchones** que te mandan hacia arriba.
- **6 palancas en 3 grupos** (dos por grupo): abren las cortinas del quirófano (A), la cocina (B) y las ambulancias (C).
- **6 puertas selladas** que solo se abren durante el apagón.

## El apagón

- Avisa 3 segundos antes, dura **16 segundos** y se repite unos 32 segundos después.
- Se apagan los focos y a todos se les acaba la energía para correr, como en la Ciudad. Siguen prendidos los letreros, las pantallas y las cápsulas verdes.
- Los humanos llevan linterna todo el tiempo. A oscuras, los zombies ven la silueta de los humanos un instante cada 4 segundos.
- El elevador sigue funcionando.

Los tiempos y distancias son **propuesta** hasta el playtest. Están en `Maps.luau`, `ObstacleRules.luau` y `escena.py`.

## Lo que ya se probó (2026-12-29)

- Con un programa que recorre los choques: se llega caminando a los dos pisos, la azotea, las 16 apariciones, los 8 power-ups, las palancas y las tirolesas.
- En Studio, con un jugador: el elevador lo sube y lo baja sin brincos; si queda debajo, lo sube a la plataforma; si queda en medio de la puerta, lo saca. Las 6 puertas se abren con el apagón.

## Qué revisar jugando

- **No se ha probado:** agarrar a alguien dentro del elevador, usar en vivo las tirolesas, los extractores, los tubos y las palancas, ni jugar con varias personas.
- Si alguien te agarra dentro del elevador en marcha, los dos se quedan a esa altura hasta que termina el agarre y luego caen al fondo; el elevador los recoge al bajar. ¿Se ve raro?
- En teléfono: ¿se ve el camino en el apagón? ¿Va lento con 71 luces?
- ¿Es fácil perderse? ¿Se entienden los letreros?
- ¿Los humanos se esconden demasiado con tantos cuartos?
- El mapa no tiene portal en el lobby: por ahora se vota con la tarjeta.
