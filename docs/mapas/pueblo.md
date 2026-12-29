# Mapa "El Pueblo de la Niebla" (Infección)

Un pueblo abandonado de noche: casas tapiadas, hotel, iglesia con campana, panteón, milpa y gasolinera bajo una luna enorme. Es el mapa **serio** del juego, pero para todas las edades: el miedo sale de la luz, la niebla y el sonido. Sin sangre, heridas ni sustos de golpe en la pantalla. De dónde salió: [siguientes.md](siguientes.md).

- **Dibujo:** Blender, [escena.py](../../scripts/map/pueblo/escena.py) (versión v2): 237,710 triángulos, 56 modelos, 370 piezas y 802 choques.
- **Acuerdo de piezas** (tirolesas, palancas, puertas, campana): [interactivo.md](interactivo.md).
- **Cielo:** [pueblo.py](../../scripts/arte/cielos/pueblo.py). **Campana:** [campana.py](../../scripts/arte/sonidos/campana.py).
- **Medidas:** cuadro de unos 360 × 360, con dos calles en cruz y un camino de tierra alrededor.

## Zonas

| Zona | Qué hay |
|---|---|
| **Plaza y calles** | Fuente, bancas, coches abandonados y faroles |
| **Iglesia** | Se sube del coro a la torre; dos balcones con tirolesa y la campana arriba |
| **Panteón** | Tumbas y una cripta con reja que se abre con palanca |
| **Milpa y granero** | Pasillos entre el maíz, espantapájaros, molino y un portón con palanca |
| **Gasolinera, tienda y taller** | Azoteas unidas con tablones, letreros rojos y una cortina con palanca |
| **Hotel, casas y cabañas** | Se atraviesan por dentro; en el hotel se sube hasta la azotea |

## Para jugar con ello

- **4 tirolesas:** dos salen de los balcones de la iglesia y las otras dos, de azoteas.
- **8 colchones** que te mandan unos 27 studs hacia arriba.
- **6 palancas en 3 grupos** (dos por grupo, para que siempre haya una lejos): abren la cripta (A), el granero (B) y el taller (C).
- **6 puertas con tablas** que solo se abren durante la niebla: son los atajos de ese momento.

## La noche y la niebla

- **Linterna:** cada humano libre lleva una en la mano y todos la ven. La puede apagar para esconderse. En cada pantalla alumbran de verdad la tuya y las 6 más cercanas, para cuidar el teléfono.
- **Ojos:** a los zombies les brillan los ojos.
- **Niebla:** la campana dobla 3 segundos antes, la niebla dura **18 segundos** y se repite unos 32 segundos después. A 35 studs aún se distingue a alguien; a 90 ya casi no.
- **En la niebla el zombie pierde su resplandor verde**, porque lo delataba desde lejos. Regresa al terminar.
- **Siluetas:** en la niebla, el zombie ve la silueta de los humanos 0.8 segundos cada 4, aunque tengan la linterna apagada.

Los tiempos y distancias son **propuesta** hasta el playtest. Están en `Maps.luau`, `FogRules.luau` y `FlashlightController.luau`.

## Lo que ya se probó en Studio (2026-12-29)

- Hay camino a las 16 apariciones, los 8 power-ups, las palancas y las tirolesas.
- Una palanca de cada grupo abre su puerta, y las 6 puertas de la niebla se abren y se cierran.
- Con 2 jugadores: cada quien ve la linterna o los ojos del otro, el resplandor verde se quita en la niebla y el agarre funciona.
- Se ve a 60 cuadros por segundo en la PC. **En teléfono no se ha medido.**

## Qué revisar jugando

- En teléfono: ¿se ve el camino de noche con el brillo normal? ¿Va lento con todos los faroles?
- ¿La niebla da emoción o desespera? ¿18 segundos es mucho?
- ¿Los zombies ganan demasiado durante la niebla?
- Los demás mapas tienen portal en el lobby y este no: por ahora se vota con la tarjeta.
