# Mapas interactivos: el acuerdo entre modelos y código

Quien modela pone **marcas** en su escena de Blender. El constructor las convierte en piezas con etiqueta y el código les da vida. Así se puede trabajar en paralelo. Los números son propuesta hasta el playtest.

## Medidas

- 1 unidad = 1 stud. En Blender, Z es arriba y el centro del mapa es (0, 0, 0); la cara del suelo principal está en Z = 0. En el juego ese centro queda en (300, 1, 0).
- Tamaño: unos **400 × 400**. Caminos de 14 o más; calles de 24 a 32. Un salto normal sube 7 studs y avanza unos 12. Se corre a 16 studs por segundo.
- Los modelos no chocan: todo choque va en `COL` con cajas y cilindros simples. Nada de pisos con huecos.
- Tope por mapa *(propuesta)*: 300,000 triángulos en total, 60 mallas distintas y 350 piezas. Repetir modelos no cuesta casi nada; hacer distintos, sí.
- Alrededor hay un muro invisible, disimulado con edificios, riscos o agua.
- **Letreros en inglés.** Solo los tableros e instrucciones van en los dos idiomas: inglés grande arriba y español abajo.

## Revisar que nada se encime

Antes de subir un mapa, corre la revisión. Encuentra piezas que se atraviesan o que parpadean y les toma foto:

```bash
REVISAR=1 bash scripts/map/hospital/modelar.sh rev
```

Con Ciudad, Esmeralda, Plaza y Arcade agrega `RAPIDO=1`. Los resultados quedan en `build/<mapa>/rev/`. No todo lo que reporta está mal: un poste en el piso o una rama en su tronco se tocan a propósito, así que mira las fotos. Si mueves una escalera o un puente, comprueba también que se siga pudiendo pasar.

## Marcas (`MARCAS` en la escena: tipo, dato, lugar)

| Marca | Dato | Etiqueta en Roblox | Qué hace |
|---|---|---|---|
| `Spawn` (16) | — | carpeta `Spawns` | donde aparecen los jugadores, repartidos |
| `Buff` (8) | — | `BuffSpawn`, carpeta `BuffSpawns` | power-ups |
| `Trampolin` | — | `Trampoline` + `BouncePower` | brinco alto |
| `LanzadorA` / `LanzadorB` | mismo id | `Launcher` + `Target`, `Flight` | te lanza de A a B |
| `Metro` | id de parada, en orden: `1`, `2`, `3`… | `MetroStop` + `StopId` (número) | zona de 12 × 8 × 12. Las puertas se abren cada cierto tiempo; quien esté dentro aparece en la parada siguiente (la última lleva a la 1) |
| `TirolesaA` / `TirolesaB` | mismo id | `Zipline` + `Target`, `Speed` | tocas A y te deslizas hasta B (de alto a bajo) |
| `Palanca` | id de grupo | `Lever` + `Group` | la activas y se mueven las piezas de su grupo |
| `Puerta` | id de grupo | `EventDoor` + `Group`, `Offset`, `Duration` | pared o puente que se mueve con su palanca. Con grupo `Evento` se abre durante el evento del mapa |
| `Luz` | — | `EventLight` | foco que se apaga en el apagón |
| `Agua` | — | `TideWater` + `LowY`, `HighY` | superficie que sube con la marea |

Las piezas que se mueven por su cuenta van en `MOVILES` (un renglón por modelo, con su nombre en `n`) y reciben la etiqueta `Obstacle`:

| `Kind` | Qué hace | Datos |
|---|---|---|
| `Spin` | gira sin parar | `Speed` (radianes por segundo), `Pivot`, `Axis` |
| `Slide` | va y viene | `Offset` (a cada lado de donde está), `Period` |
| `Blink` | piso que se apaga | `Period`, `OnFraction` |
| `Lift` | elevador: espera, sube, espera y baja | `Offset` (de la parada de abajo a la de arriba), `Period`. Solo la pieza con `Solid=1` choca y te lleva |
| `LiftDoor` | puerta del elevador: abre solo cuando está en su piso | `Offset`, `Period`, `Phase` iguales a los del elevador. La primera copia es la de abajo |
| `Swing` | flipper: descansa, da un golpe rápido y regresa | `Pivot`, `Axis`, `Angle` (radianes, con signo), `Period` |
| `Roll` | bola que va y viene rodando | `Offset`, `Period`. El radio sale del alto de la pieza |
| `Bump` | tope quieto: te rebota y brilla | — |
| `Fan` | aspas de ventilador: solo giran cuando hay viento. Recibe `WindFan` en vez de `Obstacle` | `Speed`, `Pivot`, `Axis` |

- `Knock` (studs por segundo) dice cuánto empuja; sin él no empuja. `Phase` (parte del ciclo, de 0 a 1) desfasa; sin ella, cada copia va a su tiempo.
- `Local` = 1: `Pivot`, `Offset` y `Axis` se miden desde la copia y giran con ella. Úsalo si pones varias copias del mismo modelo.
- `FromCross` = N: la pieza aparece hasta el cruce N de la Estampida. Con 0, la copia 1 sale en el cruce 1, la 2 en el 2, y así.

Un mapa de Estampida trae además `zonas` en `extras.json`: `ZonaA` (X negativa) y `ZonaB`, cada una con `n`, `centro` y `medida`. Los colores de neón van en `neon`: nombre del modelo y color de 0 a 255.

- `viento(centro, medida, empuje, altura)` en la escena crea una zona de viento (`WindZone`). `VUELOS` da los segundos de vuelo de cada lanzador, para que no peguen en el techo.
- Un modelo llamado `Campana` recibe solo la etiqueta `EventBell`.
- `luz` (`alcance`, `brillo`) cambia la fuerza de los focos `Luz`; sin ella son 26 studs y 0.7.

### Lo que lee el código

Una pieza = una parte (`BasePart`), no un modelo. Las posiciones son del mundo (ya con el centro en 300, 1, 0). Lo que tiene valor por defecto se puede omitir.

| Etiqueta | Atributos (por defecto) | Cuidado |
|---|---|---|
| `MetroStop` | `StopId` número mayor que 0 | La pieza es la zona completa: su cara de abajo va en el piso. Con menos de 2 paradas no hay metro. |
| `Zipline` | `Target` Vector3, `Speed` (40, de 10 a 80), `Height` (6), `Rope` (`false`) | La pieza y `Target` van a ras de piso. El cuerpo viaja `Height` studs arriba y la cuerda, 3.2 más arriba. `Rope` = `true` si el modelo ya trae cuerda. |
| `Lever` | `Group` | El letrero para activarla sale solo. |
| `EventDoor` | `Group`, `Offset` Vector3 (sube su propia altura), `Duration` (6) | Se guarda en la posición **cerrada**; abierta = cerrada + `Offset`. Mientras se mueve no choca, así que no sirve de elevador. Las mallas de la misma puerta llevan la misma etiqueta y atributos. |
| `EventLight` | — | Una luz, una pieza de neón, o una pieza con luces dentro. |
| `EventBell` | `Pivot` Vector3, `Axis` Vector3 | Campana que se mece y suena en el aviso de la niebla. Va en un modelo que siempre está cargado, para que se oiga desde todo el mapa. |
| `WindFan` | `Axis` Vector3, `Speed` (10) | Aspas que giran con el viento sobre el centro de su pieza. |
| `WindZone` | `Push` Vector3 (0 = solo sube), `Height` (altura del mundo) | Caja invisible. Solo se lleva a quien va en el aire dentro de ella: su cara de abajo va más alta que quien está parado en la mesa. |
| `TideWater` | `LowY`, `HighY` | Se guarda en la posición **baja**; en la marea sube `HighY` − `LowY`. |

El código distingue lobby y mapa por la distancia (`Config.LOBBY_MIN_Z`), no por la altura: puede haber islas o azoteas tan altas como haga falta.

## Eventos

Cada mapa tiene uno en `Maps.luau`. El servidor escoge el momento, avisa 3 segundos antes, lo corre y deja todo como estaba, también si la ronda termina a la mitad.

| Mapa | Evento | Qué pasa |
|---|---|---|
| Ciudad | `Blackout` | se va la luz unos 15 segundos, brillan ventanas y letreros, y se abren las puertas de grupo `Evento` |
| Esmeralda | `Tide` | el agua sube y tapa las islas bajas unos 20 segundos. Tocar el agua no convierte: regresas a piso firme |
| Pueblo | `Fog` | dobla la campana de la iglesia, sube la niebla 18 segundos, se apagan los faroles y las tablas de 6 casas se abren. Los zombies pierden el resplandor verde: solo se les ven los ojos |
| Hospital | `Blackout` | se va la luz 16 segundos, brillan los letreros y las cápsulas, y se abren 6 puertas selladas. El elevador sigue andando |
| Salón Gigante | `Wind` | se prenden los ventiladores 16 segundos: si brincas, el viento te lleva de una mesa a otra, y 2 remolinos te suben del piso. Se abren 3 puertas de papel |

## Reglas

- Ningún evento ni transporte convierte a nadie, ni lo deja atorado.
- Quien agarra o está atrapado no usa metro, tirolesa ni lanzadores.
- Siempre quedan 2 rutas de escape, también durante el evento. Ningún rincón sin salida ni escondite invencible.
- El servidor decide todo; el cliente solo pide y muestra.
