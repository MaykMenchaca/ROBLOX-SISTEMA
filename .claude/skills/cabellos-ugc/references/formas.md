# Formas: todas las palabras para describir un peinado

Léelo cuando la tabla de `SKILL.md` no alcance. Contenido: [cómo se mide](#cómo-se-mide) · [la base](#la-base-peinado) · [las piezas](#las-piezas) · [retocar un mechón](#retocar-un-mechón) · [colores](#colores) · [recetas](#recetas) · [triángulos](#presupuesto-de-triángulos) · [palabras nuevas](#agregar-una-palabra-nueva)

## Cómo se mide

Todo va en **studs** (la medida de Roblox), contados desde el **centro de la cabeza**: `(x, y, z)` con x hacia los lados, y negativo hacia el frente y z hacia arriba. Lo que lleva espejo se dibuja en x positivo y sale en los dos lados.

Medidas reales de la cabeza clásica de Roblox, tomadas en Studio:

| Qué | Dónde |
|---|---|
| Cabeza | 1.16 de ancho, 1.18 de alto (de −0.59 a 0.59) |
| Ojos | z de 0.16 a 0.33; x de 0.07 a 0.15 a cada lado |
| Boca | z = −0.32 |
| Hombros | z = −0.54; el cuerpo ocupa y de −0.5 a 0.5 y los brazos llegan a x = 2 |
| Pecho / cintura | z ≈ −1.2 / −1.9 |

Sobre el cabello se apunta con dos ángulos: `p.S(fi, al, sale)`.

- **`fi`** da la vuelta a la cabeza: 0 = frente, 90 = oreja, 180 = atrás.
- **`al`** baja desde la coronilla: 0 = arriba, 90 = media cabeza.
- **`sale`** separa el punto del pelo, en studs.

| `al` al frente | 55 | 60 | 65 | 70 | 75 | 80 | 85 | 90 |
|---|---|---|---|---|---|---|---|---|
| altura z | 0.54 | 0.48 | 0.41 | 0.34 | 0.27 | 0.20 | 0.13 | 0.06 |

Los ojos van de `al` 71 a 83: un fleco que cruza el centro debe terminar antes de 72.

## La base: `Peinado`

```python
p = Peinado("Nombre", hacia="suelto", pie=None, nuca=None, orejas=False, despejado=False)
```

- **`hacia`**: a dónde se peina el pelo de arriba. `"suelto"`, `"lados"` (dos ligas), `"atras"` o `"arriba"` (una liga).
- **`nuca=True`**: el pelo recogido también cubre la nuca. Ya viene en `atras` y `arriba`. Con `lados` ponlo cuando no haya `p.atras()`; si no, se ve calva por detrás.
- **`orejas=True`**: el pelo recogido baja también por los lados y tapa las orejas, sin mechones sueltos.
- **`pie=[fi, al]`**: mueve la liga. `[180, 95]` la pone en la nuca y, con `lados`, `[128, 88]` pone las dos junto a la nuca. De fábrica: `[180, 52]` en `atras`, `[180, 6]` en `arriba` y `[96, 37]` en `lados`.
- **`despejado=True`**: el pelo nace en la orilla de la frente. Es para peinados sin fleco.
- **`visible=False`**: sin pelo, solo adornos.

## Las piezas

| Palabra | Qué hace | Topes medidos |
|---|---|---|
| `p.atras(largo=1.9, onda=.055, picos=True, filas=9)` | Capa larga de atrás. `picos=False` corta parejo | `largo` 0.2 a 2.35 |
| `p.corona(largo=1.36, onda=.055)` | Capas que bajan desde la coronilla o la liga | `largo` 0.2 a 2.45; más corta que `atras` |
| `p.lados(hasta=-.52)` | Tapan las orejas | `hasta` no baja de −0.52 (hombros) |
| `p.frente(largo=1.6, sien=True, mejilla=True)` | Mechón por delante del hombro. `sien` le encima otro; `mejilla` pone uno fino junto a la cara | `largo` 0.2 a 1.75 |
| `p.fleco("cortina" \| "recto" \| "ladeado")` | Fleco completo, con capas y mechones finos | libra los ojos |
| `p.chonguito(radio=.315, alto=.86)` | Chongo con su liga; dos si `hacia="lados"`. `alto` menor lo aplasta; con `centro=[x, y, z]` lo bajas o lo mueves | `radio` hasta 0.69 (dos) o 0.87 (uno) |
| `p.coleta(largo=1.7, grosor=.27, abre=None, onda=.05, cae=.80)` | Coleta con su liga; dos si `hacia="lados"`. El largo se cuenta desde la liga | `largo` 0.4 a 2.9; `grosor` hasta 0.30 (dos) o 0.50 (una) |
| `p.rizo("nombre", (x, y, z), largo=1.0, radio=.10, vueltas=2.5, w=.13)` | Mechón en resorte que cuelga de un punto. Empiézalo dentro de otro mechón para que no flote | si pasa de los hombros, `y` de −0.62 o menos; `w` menor a la tercera parte de `largo / vueltas` |
| `p.lazo(centro, mira, ancho=.62, acento=1, cintas=.55, espejo=False)` | Moño de listón. `mira` = hacia dónde da la cara; `cintas=0` = sin colas | — |
| `p.estrella("nombre", "frente", z, radio=.1, giro=.15, a=0)` | Broche pegado a un mechón, a la altura z. `a` de −1 a 1 = qué tan a la orilla | — |

`cae` en la coleta: positivo pasa por detrás de los hombros y negativo por delante. Cerca de 0 atraviesa los brazos. Para dos coletas bajas por delante, pon la liga en la oreja (`pie=[82, 80]`, `cae=-.72`): desde la nuca se doblan como un codo.

## Retocar un mechón

Cada palabra crea mechones con nombre (`atras_1`, `corona_2`, `lado_1`, `frente`, `sien`, `mejilla`, `fleco_1`, `fino_1`…; están todos en `mechones.json`).

```python
p.quita("fleco_3", "fleco_5")                 # quitar
p.cambia("frente", tono=2, punta=.7)          # ajustar uno
p.fleco_uno("extra", f0=8, f1=22, al=74, w=.12, tono=2, s=.07)      # agregar al fleco: sale en f0, termina en f1, baja hasta al
p.atras_uno("extra", fi=150, largo=1.6, w=.18, tono=0)              # agregar atrás
p.corona_uno("extra", fi=140, al=76, largo=1.2, w=.14, sale=.07)    # agregar una capa
p.mechon("libre", puntos=[...], anchos=[...], grueso=.05, filas=8)  # uno a mano, por puntos
```

- `w` y `anchos` son **la mitad** del ancho.
- `tono`: 0 normal, 1 más oscuro (capas de abajo), 2 más claro (encima).
- `s` o `sale`: cuánto se despega. Dos mechones que se enciman deben tener valores distintos (0.02 o más), o parpadean.
- `filas`: cuadritos a lo largo. Más filas = curva más suave y más triángulos.

## Colores

`p.color("rubio", "negro")` usa los de la lista (`negro`, `castano`, `rubio`, `rosa`, `menta`). El primero es el principal: sale en las fotos, en Studio y en `cabello.glb`. Uno propio lleva cuatro tonos de pelo (sombra, base, claro, brillo) y dos de adorno:

```python
p.color("negro", vino=dict(pelo=["#2a0a12", "#5e1626", "#8f2f42", "#d98a98"], acentos=["#f2d7a0", "#ffffff"], puntas=.06))
```

- `puntas` aclara hacia abajo (0 a 0.2) y `mechas="#84d6b2"` pinta mechones de otro color.
- En Roblox todo se ve **más claro** que en la foto: para un pelo oscuro, elige tonos un poco más oscuros.
- El adorno necesita contraste con el pelo, o de lejos desaparece.

## Recetas

Ejemplos neutros que pasan la revisión de medidas; los inicios de `cabello.py nuevo` ya traen las bases más comunes. Los diseños reales están en `modelos-3d/cabellos/*/diseno.py`, solo en la computadora de quien los hace: no los copies aquí, porque son para vender y este repo es público.

```python
# Dos chonguitos con pelo al pecho
p = Peinado("Chonguitos al pecho", hacia="lados")
p.chonguito(radio=.28)
p.atras(largo=1.2)
p.corona(largo=.95)
p.lados()
p.frente(largo=1.1)
p.fleco("ladeado")
```

```python
# Suelto con moño grande atrás
p = Peinado("Suelto con moño atrás", hacia="suelto")
p.atras(largo=1.6, onda=.08)
p.corona(largo=1.2, onda=.08)
p.lados()
p.frente(largo=1.4, sien=False)
p.fleco("cortina")
p.lazo(p.S(180, 48, .12), (0, .90, .45), ancho=.85, cintas=.6)
```

```python
# Recogido alto con rizos al frente
p = Peinado("Recogido con rizos", hacia="arriba", orejas=True)
p.chonguito(radio=.42, alto=.68, centro=[0, .17, 1.07])
p.frente(largo=.75, sien=False)
p.fleco("recto")
p.rizo("rizo", (.68, -.66, -.20), largo=1.1, vueltas=3, w=.07)
```

```python
# Coletas sin fleco
p = Peinado("Coletas sin fleco", hacia="lados", despejado=True, nuca=True)
p.coleta(largo=1.6)
```

## Presupuesto de triángulos

El tope de Roblox es 4,000. Deja unos 200 libres para adornos.

| Pieza | Triángulos | Pieza | Triángulos |
|---|---|---|---|
| base suelta / a los lados / recogida | 280 / 480 / 336 a 576 | fleco cortina / recto / ladeado | 466 / 530 / 428 |
| `atras` | 560 | `chonguito` por cada uno | 232 |
| `corona` | 800 | `coleta` por cada una | 572 |
| `lados` | 380 | `rizo` por cada uno | 112 a 184 |
| `frente` | 456 a 536 | `lazo` / `estrella` | 196 / 20 |

Si te pasas, baja en este orden, de lo que menos se nota a lo que más: `filas` de `atras`, `sien=False`, los mechones finos del fleco y, al final, `corona`.

## Agregar una palabra nueva

Cuando pidan algo que no existe (una trenza, orejitas, una diadema):

1. Agrega **una función** en `scripts/peinado.py`, junto a las de su grupo, hecha con `self.mechon(…)` o con las listas `bolas`, `ligas` y `broches`. No toques las que ya existen: hay diseños que dependen de ellas.
2. Pruébala con un diseño de prueba y `rapido`: debe pasar la revisión sin `AVISO` y con menos de 600 triángulos.
3. Comprueba que los diseños terminados siguen igual: vuelve a correr `rapido` en uno y sus triángulos no deben cambiar.
4. Anótala en la tabla de `SKILL.md` y en este archivo, con sus topes.
