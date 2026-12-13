# Patio de la escuela v2 (`patio-2`) · Infección y Estampida

Mapa para 12 jugadores, estilo caricatura de día. Lo construye `scripts/map/construir-patio.luau`: ahí están todas las piezas y medidas *(propuesta hasta el playtest)*.

## 1. Cómo construirlo
1. En Studio (modo edición), guarda una versión del lugar.
2. Ejecuta el script una vez (barra de comandos). Repetirlo rehace el patio sin duplicar.
3. Los trampolines necesitan el cliente sincronizado con Rojo (`TrampolineController`).

## 2. Lo que el código espera (no cambiar nombres)
| Qué | Para qué |
|---|---|
| `Workspace.Mapa` (Model) con atributo `Version` | `MapService` |
| `Mapa.Spawns` (16 piezas invisibles) | 8 en las zonas y 8 en la franja |
| `Mapa.Zonas.ZonaA` / `ZonaB` | Estampida: A en X mínima, B en X máxima |
| Etiqueta `Trampoline` + atributo `BouncePower` (studs/s) | `TrampolineController` |
| `SpawnLocation` del lobby fuera de `Mapa` | se respeta; solo se crea si falta |

Toda pieza que choca cuenta como pared para agarre y rescate.

## 3. Tamaño y zonas del mapa
Centro (300, ·, 0). Interior X 208–392 y Z -80 a 80 (**184 × 160**), cara del suelo en Y = 1. Norte = Z negativa.

- **ZonaA** (oeste, azul) y **ZonaB** (este, naranja): 20 de fondo, despejadas y sin techo.
- **Franja** entre zonas: 144 studs (9 s en línea recta a 16 studs/s).

```
 N   +-------+----------------------------------+-------+
     |       |          callejón trasero        |       |
     |       | escalera [ SALONES + BALCÓN ] esc|       |
     |       |   juegos      tobogán     asta   |       |
     | ZonaA |  castillo   [CANCHA TECHADA]  jardín y   | ZonaB   (reja, calle y autobús)
     |       |  arenero                     fuente      |
     |       | escalera [COMEDOR | COOPERATIVA] |       |
     |       |          callejón trasero        |       |
     +-------+----------------------------------+-------+
```

## 4. Áreas
| Área | Qué hay | Cómo se entra y se sale |
|---|---|---|
| Salones 1, 2 y 3 (norte) | pupitres, pizarrón, letreros | puerta al patio, puerta al callejón, ventanas bajas y puertas entre salones |
| Balcón (arriba de los salones) | torre del reloj, macetas, bancas | 2 escaleras, tobogán de tubo, trampolín y saltar |
| Comedor y cooperativa (sur) | mesas, mostrador, refrigerador, toldo | comedor abierto al norte y oeste; cooperativa con 3 puertas |
| Azotea del comedor | mesas con sombrilla, tinaco | 2 escaleras, trampolín y saltar |
| Cancha techada (centro) | porterías, canastas, líneas, banderines | abierta por los cuatro lados (techo en Y 28) |
| Zona de juegos (oeste) | castillo con puente, resbaladilla, 2 túneles, columpios, arenero | castillo: escalera, resbaladilla, trampolín y saltar |
| Jardín (este) | fuente con estrella (punto de referencia), setos, árboles, bancas | abierto |
| Patio | rayuela, huellas, faroles, botes, cajas, asta con bandera | — |
| Fuera de las bardas | autobús escolar, calle, casitas, árboles, nubes | solo adorno, no se puede llegar |

## 5. Reglas que cumple
- Todo cuarto y toda altura tienen al menos 2 salidas.
- Techos interiores a 14 o más; los túneles miden 8 × 8 por dentro.
- Bardas de 16 con una barrera invisible encima: nadie sale del patio.
- Máximo 3500 piezas (hoy unas 3480): casi todo el detalle (marcos, manijas, hojas de puerta, libros, cadenas, redes, tejas, flores) es adorno sin colisión ni sombra. El script se detiene si se pasa o si un spawn queda dentro de una pieza.
- Colores suaves, sin Neon y luz moderada; el piso es concreto gris cálido con juntas, tierra y pasto.

## 6. Por comprobar en Studio
1. Que los 3 trampolines de altura (balcón, azotea, castillo) aterricen bien, sobre todo en teléfono.
2. Recorrer escaleras, puertas, ventanas, túneles y el tobogán sin atorarse.
3. Cámara dentro de salones, cooperativa y túneles.
4. Rendimiento en un teléfono modesto.
