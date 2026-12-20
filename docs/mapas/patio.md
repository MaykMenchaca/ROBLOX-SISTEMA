# Patio de la escuela v4 (`patio-4`) · Infección y Estampida

Mapa para 12 jugadores, estilo caricatura, de noche. Lo construye `scripts/map/construir-patio.luau`: ahí están todas las piezas y medidas *(propuesta hasta el playtest)*. Pasó de 184 × 160 a **260 × 230** porque quienes lo probaron lo sentían pequeño y amontonado.

## 1. Cómo construirlo
1. En Studio (modo edición), guarda una versión del lugar.
2. Ejecuta el script una vez (barra de comandos). Repetirlo rehace el patio sin duplicar.
3. Los trampolines necesitan el cliente sincronizado con Rojo (`TrampolineController`).
4. El lobby se construye aparte: [lobby.md](lobby.md).

## 2. Lo que el código espera (no cambiar nombres)
| Qué | Para qué |
|---|---|
| `Workspace.Mapa` (Model) con atributo `Version` | `MapService` |
| `Mapa.Spawns` (16 piezas invisibles) | 8 en las zonas y 8 repartidos por las plazas |
| `Mapa.Zonas.ZonaA` / `ZonaB` | Estampida: A en X mínima, B en X máxima |
| Etiqueta `Trampoline` + atributo `BouncePower` (studs/s) | `TrampolineController` |
| `Mapa.BuffSpawns` (8 partes invisibles) | Puntos de power-up con etiqueta `BuffSpawn` |
| `SpawnLocation` del lobby fuera de `Mapa` | se respeta; solo se crea si falta |

Toda pieza que choca cuenta como pared para agarre y rescate.

Puntos de power-up: 8 partes invisibles `BuffSpawn` (carpeta `Mapa.BuffSpawns`) repartidas por las 3 rutas. El punto de la plaza norte quedó en (18, -52) para no chocar con el trampolín del balcón.

## 3. Tamaño y zonas del mapa
Centro (300, ·, 0). Interior X 170–430 y Z -115 a 115 (**260 × 230**), cara del suelo en Y = 1. Norte = Z negativa.

- **ZonaA** (oeste, azul) y **ZonaB** (este, naranja): 24 de fondo, despejadas y sin techo.
- **Franja** entre zonas: 212 studs (unos 13 s corriendo a 16 studs/s).

```
 N   +----+-----------------------------------+----+
     |    |      callejón con pista           |    |
     |    |  esc [ SALONES 2 PISOS ] esc      |    |
     |    |      plaza abierta                |    |
     | ZA |  castillo  [CANCHA TECHADA] fuente| ZB |  (reja, calle y autobús)
     |    |      plaza abierta                |    |
     |    |  esc [ COMEDOR + AZOTEA ] esc     |    |
     |    |      callejón con pista           |    |
     +----+-----------------------------------+----+
```

## 4. Áreas (todas separadas por 20 studs o más de espacio libre)
| Área | Qué hay | Cómo se entra y se sale |
|---|---|---|
| Salones (norte) | 3 salones de 40 × 30 con pupitres, pizarrón y casilleros; arriba un balcón con torre del reloj | puertas de 12 al patio y al callejón, puertas entre salones; 2 escaleras de 12 de ancho y un trampolín al balcón |
| Comedor y azotea (sur) | 4 mesas, cooperativa con toldo, refri y expendedora; en el techo tinaco y mesas con sombrilla | abierto al norte entre columnas, puertas de 12 al fondo y a los lados; 2 escaleras y un trampolín a la azotea |
| Cancha techada (centro) | porterías, 4 aros, bancas, techo en Y 29 | abierta por los cuatro lados; columnas a los lados de la línea central |
| Castillo (oeste-centro) | 4 torres de colores, escalera al sur, resbaladilla al norte | escalera y resbaladilla |
| Jardín con fuente (este-centro) | fuente con estrella, setos en las esquinas, bancas y floreros | abierto por los cuatro lados |
| Esquinas con pasto | árboles y bancas pegados a las bardas | — |
| Callejones traseros | pista de carreras de 3 carriles con meta | recorren todo el ancho |
| Piso | baldosas por plaza, caminos de arena, rayuelas, tres en raya, diana, círculos de salto, flechas hacia las zonas, huellas, sombras | pintura plana: no choca ni estorba |
| Fuera de las bardas | autobús escolar, calle, casitas, árboles, nubes | solo adorno, no se puede llegar |

## 5. Reglas de distribución (cómo se diseña)
- Pocas áreas grandes con plazas abiertas; **caminos de 14 o más** que forman circuitos (sin callejones sin salida).
- **Al menos 45 % del suelo libre**: hoy queda cerca del **80 %** (75 % en la franja entre zonas).
- Los adornos van pegados a muros, bordes y esquinas; nada de objetos sueltos en medio del paso.
- Mínimo 3 rutas de zona a zona (callejón norte, plaza norte y callejón sur, todas con 14 o más de ancho).
- Puertas y pasos de edificios de 12 o más; techos interiores de 17.
- Bardas de 16 con barrera invisible encima; ningún trampolín junto a una barda.
- Presupuesto: máximo 4000 piezas (hoy unas 2700). Casi todo el detalle (marcos, manijas, pinturas, flores) es adorno sin colisión ni sombra.
- Colores suaves, sin Neon y luz moderada.

## 6. Por comprobar en Studio
1. Que los 3 trampolines de altura (balcón, azotea, castillo) aterricen bien, sobre todo en teléfono.
2. Recorrer escaleras, puertas, ventanas y la resbaladilla sin atorarse.
3. Cámara dentro de salones y comedor; línea de vista libre por el centro del mapa.
4. Rendimiento en un teléfono modesto.
