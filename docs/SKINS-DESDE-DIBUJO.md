# Skins desde un dibujo de 4 vistas

Cómo pasar un dibujo a un modelo 3D para Roblox que **se ve casi igual al dibujo**, sin saber modelar. Sale de lo que aprendimos con la segunda skin de prueba (22 dic 2026) y ya está hecho **neutro**: el programa es el mismo para todos los personajes y lo único que cambia es un archivo de medidas.

Es una de las dos formas de hacer skins. Para elegir entre ellas, y para lo que sigue después de tener el modelo (Studio, Play y publicar), ve a [SKINS.md](SKINS.md).

![Personaje de ejemplo: dibujo, modelo, cara de cerca y doblado](../scripts/arte/skins/dibujo/ejemplo/resultado.jpg)

## La idea en 4 líneas

1. Se tiene un dibujo del personaje visto de **frente, lado derecho, espalda y lado izquierdo**.
2. Se arma un muñeco de bloques **a la medida del dibujo** y con las articulaciones de Roblox.
3. Se **pega el dibujo encima**: cada cara del muñeco toma el color de la vista que la mira de frente.
4. Se compara con el dibujo, se retoca y se dobla para buscar huecos.

El parecido viene del paso 3. **La forma da el volumen; el dibujo pintado da el parecido.** La primera versión de la skin de prueba tenía muchas piezas con colores lisos y no se parecía; al pintarle el dibujo encima quedó casi igual.

## Qué se necesita

- **Python** con `numpy` y `Pillow` (`pip install numpy pillow`).
- **Blender 5.3**, solo para tomar las fotos de revisión. No hay que modelar nada en él.
- Nada de pago ni de internet: todo corre en la computadora.

Los programas están en [`scripts/arte/skins/dibujo/`](../scripts/arte/skins/dibujo/), con un personaje de ejemplo original en `ejemplo/`.

| Archivo | Qué hace |
|---|---|
| `1_medir.py` | Encuentra las 4 vistas y dibuja una cuadrícula encima para leer las medidas |
| `2_modelar.py` | Arma las piezas, les pinta el dibujo y escribe `modelo.glb` |
| `3_fotos.py` | Blender toma las fotos: planas, de cerca con luz y doblado |
| `4_hoja.py` | Junta las fotos en `hoja.png` y dice cuánto se parece |
| `revisar.sh` | Corre los pasos 2, 3 y 4 de una vez (menos de un minuto) |
| `comun.py` | Lo que usan los demás. Aquí están las alturas donde dobla Roblox |

**Prueba rápida** para ver que todo está instalado:

```bash
bash scripts/arte/skins/dibujo/revisar.sh scripts/arte/skins/dibujo/ejemplo
```

## Paso 1. El dibujo *(persona)*

Es el paso más importante: **lo que el dibujo no enseñe, el modelo no lo puede tener.**

- **4 vistas en una sola imagen**, en este orden: frente, lado derecho, espalda, lado izquierdo. El lado derecho mira hacia la derecha de la imagen; el izquierdo, hacia la izquierda.
- Mismo tamaño y misma altura en las 4, **sin tocarse entre ellas**.
- Fondo **liso**, de un color que el personaje no use. Sin sombra en el piso.
- Cuerpo de **muñeco de bloques de Roblox**, parado derecho, brazos rectos hacia abajo y pegados al torso.
- Manos vacías: los objetos de la mano van aparte.
- **Grande:** al menos 2,000 píxeles de ancho. En un dibujo chico la cara sale borrosa, y eso ya no se arregla después.
- **Personaje original.** Nada de series, películas ni otros juegos en el juego público.

Texto para pedirlo a una IA de imágenes (cambia lo que está entre corchetes):

> Hoja de personaje para videojuego con 4 vistas del mismo personaje en una fila: frente, lado derecho, espalda y lado izquierdo. Cuerpo de bloques estilo muñeco R15 de Roblox, parado derecho, brazos rectos hacia abajo, manos vacías. [Descripción: piel, ropa, pelo, expresión]. Dibujo estilo cómic con contorno oscuro y sombras suaves. Las 4 vistas a la misma altura y del mismo tamaño, separadas entre sí. Fondo gris claro liso, sin sombras en el piso, sin texto. Personaje original.

**Antes de seguir, revisa** que las 4 vistas sean el mismo personaje: mismas roturas, mismo lado de las cicatrices, mismo pelo. Las IA suelen equivocarse en eso.

## Paso 2. Medir *(Claude)*

```bash
python scripts/arte/skins/dibujo/1_medir.py dibujo.png carpeta_del_personaje
```

Crea `personaje.json` con las medidas que pudo sacar solo (tamaño, centro de cada vista, ancho del cuerpo) y dos imágenes con cuadrícula en **studs**: `medidas_cuerpo.png` y `medidas_cabeza.png`. Rojo es la distancia a los lados y azul es la altura.

- **La escala sale del hombro:** del piso al hombro siempre hay 4 studs. Si la cuadrícula no pone el 4 en el hombro, se corrige con `--hombro` y la fila en píxeles.
- Si no encuentra 4 vistas: están pegadas, o el fondo no es liso (`--tolerancia`).
- Si las vistas vienen en otro orden: `--orden F,R,B,L` (frente, derecho, espalda, izquierdo).

## Paso 3. Llenar `personaje.json` *(Claude)*

**Las medidas se leen de la cuadrícula, no se calculan a ojo.** X va a los lados (0 es el centro), Y va de frente a atrás (**negativo es el frente**) y Z es la altura. Lo mejor es abrir el [`personaje.json` del ejemplo](../scripts/arte/skins/dibujo/ejemplo/personaje.json) al lado.

**Lo que ya viene lleno** (solo se revisa)

| Campo | Qué es |
|---|---|
| `nombre` | Sin espacios. Es el nombre que tendrá al importarlo en Studio |
| `vistas`, `piso`, `px_por_stud` | Dónde está cada vista en la imagen. Los pone `1_medir.py` |
| `cuerpo.torso` | `ancho` y `fondo` son **la mitad** de lo que mide; `cintura`, la altura donde empieza el pecho |
| `cuerpo.brazo` | `x`: orilla de adentro y de afuera; `muneca`: altura donde empieza la mano |
| `cuerpo.pierna` | Igual; `tobillo`: altura del pie; `punta`: cuánto sale el zapato al frente |

**La cabeza**

| Campo | Qué es |
|---|---|
| `cabeza.menton`, `alto` | Alturas de la barbilla y de la coronilla (**sin contar el pelo**) |
| `cabeza.ancho` | La mitad del ancho de la cara, **sin orejas** |
| `cabeza.frente`, `atras` | Del centro a la cara y del centro a la nuca, leídas en la vista de lado |
| `cabeza.lados` | `lisos` (recomendado): los lados llevan solo color de piel. `dibujo`: usa el dibujo de lado |
| `cabeza.cuello` | Opcional: `[mitad del ancho, fondo]`. Siempre más angosto que la cara |
| `cabeza.perfil` | Opcional, para cabezas raras: filas `[altura 0 a 1, ancho, frente, atrás, redondez]`. Redondez 2 es redonda y 4 casi cuadrada |
| `orejas` | `y` y `z` de orilla a orilla, y `sale`: cuánto se separan de la cara |
| `nariz` | `z` de abajo a arriba, `ancho` total y `sale` |

**El pelo** (si no tiene, se quita `pelo` completo). También sirve para gorros y cascos: se usa solo `base`.

| Campo | Qué es |
|---|---|
| `pelo.colores`, `tolerancia` | Los colores del pelo en el dibujo, para saber qué es pelo y qué no |
| `pelo.frente` | Altura donde empieza el pelo sobre la frente |
| `pelo.base` | El volumen de adentro, en filas `[altura, mitad del ancho, frente, atrás, redondez]` de abajo hacia arriba. Tapa los huecos entre mechones |
| `pelo.mechones` | Cada pico: `base` (dentro del pelo), `punta`, `ancho`, `curva`, y si hace falta `grueso` y `espejo` |

Truco para los mechones: se anota primero la **punta** de cada pico del dibujo. X y Z salen de la vista de frente, Y y Z de la de lado. La silueta queda bien cuando las puntas caen en su lugar.

**Las piezas con relieve** (`placas`): chalecos, hebillas, bolsillos, hombreras.

| Campo | Qué es |
|---|---|
| `parte` | A qué parte del cuerpo se pega, con el nombre de Roblox (`UpperTorso`, `LeftLowerArm`…) |
| `eje` y `puntos` | `y`: contorno visto de frente `[x, z]`. `x`: contorno visto de lado `[y, z]` |
| `grosor` | De dónde a dónde llega. Con `eje: y` al frente, por ejemplo `[-0.6, -0.48]` |
| `espejo` | `true` hace también la del otro lado |
| `canto` | Color de las orillas |

Solo se ponen las que **se notan en la silueta** o hacen sombra. Lo demás ya viene pintado en el dibujo.

**Los retoques de la cara** (`cara`)

- `tapar`: rectángulos `[x0, x1, z0, z1]` por vista que **no** se deben copiar del dibujo. Se rellenan con el color de alrededor. Sirve para líneas negras de la orilla o sombras que ensucian la unión.
- `trazos`: líneas y sombras que se agregan encima. `puntos` es `[distancia desde el centro de la cara siguiendo la piel, altura]`. Con `grosor` es una línea que se afina; sin él, una mancha rellena. `difuso` la suaviza, `modo: sombra` oscurece sin tapar lo de abajo y `fuerza` va de 0 a 1.

Para el cuerpo hay un `tapar_cuerpo` que funciona igual que `tapar`.

## Paso 4. Modelar y revisar *(Claude)*

```bash
bash scripts/arte/skins/dibujo/revisar.sh carpeta_del_personaje
```

Se abre `hoja.png` y se compara **por filas**:

1. **Dibujo contra modelo** en las 4 vistas, con el porcentaje de silueta. Guía: 95 % o más de frente y espalda, 90 % o más de lado. El ejemplo da 98, 97, 97 y 96.
2. **La cara de cerca y con luz**, girada. Aquí salen los defectos que la foto plana esconde.
3. **Corriendo, agarrando y parado**, doblado donde dobla Roblox. No debe haber huecos.

El porcentaje solo mide el contorno: **una cara fea también puede sacar 98 %.** La cara se juzga mirando.

Para compararlo con una skin que ya quedó bien, en la misma pose y con la misma luz:

```bash
bash scripts/arte/skins/dibujo/revisar.sh carpeta_del_personaje otra_skin.glb
```

El programa se detiene solo si faltan piezas, si se pasa de 10,742 triángulos, si una pieza quedó lejos de su lugar o si una placa tiene mal el contorno.

## Paso 5. Los toques finales de la cara *(Claude)*

La cara es lo que más se mira y lo que más vueltas llevó. En este orden:

1. **Primero la forma:** redonda, con el cuello más angosto que la cara.
2. **Lados limpios** (`lados: lisos`). El dibujo de lado casi nunca coincide con el de frente, y juntar los dos deja cejas dobles y manchas.
3. **Terminar lo que se corta en la orilla.** Si la ceja llega al borde de la cara, se continúa con un `trazo` que se afina hacia la sien.
4. **Que los lados no queden vacíos:** un pómulo hundido suave (`modo: sombra`) con una o dos líneas cortas.
5. **Ojeras** suaves, si es zombie.
6. **Parar.** Cada línea de más la vuelve rara. Unas patas de gallo parecían bigotes de gato y se quitaron.

## Paso 6. Enseñarlo y llevarlo a Studio

- Se le enseña a la persona `hoja.png` **antes** de importar. Es más barato corregir aquí.
- `modelo.glb` ya trae las 15 partes con su nombre y el pelo en una pieza aparte. Se sigue en el [paso 5 de SKINS.md](SKINS.md#5-importar-a-studio-claude-en-la-copia-local-primero).
- Se guardan juntos el dibujo y `personaje.json`: con esos dos se vuelve a crear todo.

## Qué salió mal y qué aprendimos

| Qué pasó | Por qué | Cómo se evita |
|---|---|---|
| Con piezas de colores lisos no se parecía | El parecido está en las sombras y líneas del dibujo, no en la cantidad de piezas | Pintar el dibujo encima |
| Los lados de la cara se veían mal | El dibujo de lado y el de frente no coinciden en la orilla | `lados: lisos` y unos pocos `trazos` |
| La cara se veía cuadrada | La cabeza era un bloque y el cuello, casi igual de ancho y del mismo color, le cuadraba la barbilla | La cabeza se arma con anillos curvos y el cuello es angosto y más oscuro |
| Cejas como calcomanías | Eran piezas encimadas | Las cejas se **pintan**, nunca son piezas |
| Nariz pegada y de dos tonos | Eran varias caras planas con distinto color | Una sola pieza suave que toma el color de la cara |
| El pómulo parecía una sonrisa | Era una mancha grande que subía hacia la oreja | Sombra suave y líneas cortas |
| El pelo brillaba como pelota, y luego como vidrio | La luz se calculaba para una esfera, y luego para cada cara plana | La luz se calcula por mechón; ya viene así |
| En las fotos planas todo se veía bien | Sin luz no se notan esos defectos | Revisar siempre las fotos con luz, junto a una skin buena |
| **El codo quedó 0.2 studs abajo y la rodilla 0.13** | Se midieron en el dibujo, y las fotos doblaban en ese mismo lugar equivocado, así que se veía bien | Las alturas están fijas en `comun.py`. **No se cambian** |
| Suavizar las orillas en Blender | Subió de 7,721 a 12,645 triángulos y casi no se notaba | No hacerlo; las orillas ya traen un corte pequeño |
| Se revisó una hoja vieja sin saberlo | El programa falló y quedó la foto anterior | `revisar.sh` borra lo viejo antes de empezar |

## Lo que este método no hace

- **Formas muy orgánicas** (capas, faldas, monstruos sin forma de muñeco). Para eso conviene Hunyuan: ver [SKINS.md](SKINS.md).
- **Lo que el dibujo no enseña:** suelas, palmas y axilas llevan un color parecido, sin detalle.
- **Dibujos justo en el codo o la rodilla:** al doblar, una rotura que cae ahí se estira. Mejor dibujarla un poco arriba o abajo.

## Estado

- Probado en Blender con dos personajes: el de ejemplo y la segunda skin de prueba, que quedó casi igual a la versión hecha a mano.
- **Todavía no se ha probado dentro de Roblox.** Falta importar un `modelo.glb` y pasar la lista de revisión de [SKINS.md](SKINS.md).
- La segunda skin de prueba usa un diseño ajeno, así que no está en el repositorio.

La primera versión de este método armaba las piezas con 3D Builds, una herramienta de diseño de piezas. Ya no hace falta: las formas las crea `2_modelar.py`.
