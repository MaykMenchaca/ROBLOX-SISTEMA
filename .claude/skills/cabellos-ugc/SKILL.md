---
name: cabellos-ugc
description: 'Diseña cabellos, peinados y accesorios de cabeza 3D para vender en Roblox (UGC del Marketplace) en unos 5 minutos: menos de 4,000 triángulos, malla limpia de cuadritos que sigue los mechones, hebras pintadas, varios colores, visor 3D en vivo y prueba puesta en un personaje de Studio. Úsala SIEMPRE que pidan un cabello, pelo, peinado, fleco, coletas, chongo, chonguitos, moño, melena, rizos o un adorno para la cabeza, o manden la foto de uno ("hazme este peinado", "hazme este cabello", "hazme esta cosa para Roblox"), aunque no digan UGC ni el nombre de la skill; también para corregir, recolorear, revisar o probar en Studio uno ya hecho. No es para skins ni cuerpos completos del juego: eso va en docs/SKINS.md.'
---

# Cabellos y accesorios de cabeza para Roblox

Un peinado se describe en unas 10 líneas (`diseno.py`) y **un solo comando** hace lo demás: revisa medidas, arma la malla, pinta las hebras, saca fotos, exporta el archivo y actualiza el visor 3D.

**Meta: 5 minutos por diseño.** El tiempo se va en mirar bien la referencia, no en modelar. El primer cabello, hecho pieza por pieza y corrigiendo un detalle por vuelta, tomó 59 minutos. El primero hecho con esta guía tuvo su versión completa, con cuatro colores, en 1 minuto y 26 segundos; luego llevó tres vueltas más de detalles.

Habla en español sencillo: la persona puede ser principiante y estar viendo solo las fotos.

Necesita Blender 5 y Python con `pillow` y `numpy`; para la prueba en Studio, también Rojo (`docs/ENTORNO.md`).

```bash
C=.claude/skills/cabellos-ugc/scripts/cabello.py   # todo se corre desde la raíz del repo
D=modelos-3d/cabellos/nombre-del-diseno            # esta carpeta no se sube a GitHub
```

Escribe `C` y `D` al inicio de cada llamada: no se guardan de una a otra.

## El ciclo

### 1. Mira la referencia (1 minuto)

Abre la imagen y saca los **5 rasgos** que hacen reconocible el peinado. Díselos a la persona en una frase; así corrige antes de que trabajes de más.

1. **Hacia dónde va el pelo:** suelto, a los dos lados, atrás o arriba.
2. **Largo** atrás y adelante: nuca, hombro, pecho o cintura.
3. **Fleco:** recto, abierto, ladeado o sin fleco.
4. **Puntas:** en pico o parejas; lacias, onduladas o en rizo.
5. **Adornos y colores.**

Guarda la imagen como `$D/referencia.png` (o `.jpg`, `.webp`): saldrá junto al resultado en la hoja de revisión. Si no hay imagen o falta un dato, decide tú y dilo. Pregunta solo si la respuesta cambia la forma, y una sola cosa.

La referencia es inspiración, no un molde: conserva el estilo y cambia adornos, proporciones o colores para que el diseño sea propio. Roblox quita los artículos copiados de otros creadores.

### 2. Empieza del inicio más parecido

```bash
python $C nuevo $D chonguitos
```

| Inicio | Qué trae |
|---|---|
| `suelto` | pelo largo suelto con fleco abierto |
| `melena` | corte al hombro, parejo, con fleco recto |
| `corto` | pelo corto en capas, con fleco ladeado |
| `medio_recogido` | chongo atrás y el resto del pelo suelto |
| `chonguitos` | dos chonguitos arriba y pelo suelto atrás |
| `coletas` / `coletas_bajas` | dos coletas a los lados / junto a la nuca |
| `coleta` / `coleta_alta` / `coleta_baja` | una coleta atrás / desde la coronilla / en la nuca |
| `chongo` / `chongo_alto` | todo recogido en un chongo atrás / en la coronilla |
| `sin_fleco` | frente despejada, chongo y dos mechones junto a la cara |
| `accesorio` | solo el adorno (un moño), sin pelo |

Edita `$D/diseno.py` con la tabla [De la foto al código](#de-la-foto-al-código).

### 3. Forma: máximo 3 vueltas (10 segundos cada una)

```bash
python $C rapido $D "fleco más abierto y puntas parejas"
```

Mira `$D/revision.jpg` (frente, diagonal, lado, atrás, arriba y líneas), escribe **todos** los defectos que veas y arréglalos juntos en la siguiente vuelta.

En la primera vuelta que salga bien, enséñasela a la persona: manda la foto (`SendUserFile`) y abre el visor con `preview_start` y el nombre `visor-cabellos`. Se actualiza solo con cada vuelta: ahí gira el cabello, cambia de color, ve las líneas y compara cada versión con la nota que escribiste. Ábrelo después de la primera vuelta, porque su carpeta se crea ahí.

### 4. Completo (30 segundos)

```bash
python $C completo $D "versión final"
```

Agrega sombras, todos los colores y `cabello.glb` (cada `rapido` borra el anterior, para que nadie suba una forma vieja). Mira `revision.jpg` y `colores.jpg`, y pasa la [lista de revisión](#lista-de-revisión).

### 5. Pruébalo puesto en un personaje (1 minuto)

```bash
python $C studio $D
```

Imprime una línea para correr en Studio en modo Edit, en un lugar de prueba. Los pasos, las cámaras y cómo dejar todo como estaba están en [references/roblox.md](references/roblox.md).

### 6. Entrega

Manda la foto final y di en pocas líneas: triángulos, qué se probó, **qué no se probó** y qué le toca a la persona (subirlo y venderlo cuesta Robux y lo hace ella). Pregunta una sola cosa, si hace falta.

## De la foto al código

| Si en la foto ves… | Escribe en `diseno.py` |
|---|---|
| Largo a la nuca / hombro / pecho / cintura | `p.atras(largo=.32)` / `.62` / `1.2` / `1.9` (tope 2.35) |
| Puntas parejas, recién cortadas | `p.atras(largo=1.9, picos=False, onda=.025)` |
| Más ondulado | sube `onda` a `.08` en `atras` y `corona` |
| Capas encima del pelo de atrás | `p.corona(largo=1.36)`, siempre más corta que `atras` |
| Orejas cubiertas con el pelo suelto | `p.lados()` |
| Orejas cubiertas con el pelo recogido | `Peinado("…", hacia="arriba", orejas=True)` |
| Mechones largos por delante de los hombros | `p.frente(largo=1.6)` (tope 1.75) |
| Solo dos mechones finos junto a la cara | `p.frente(largo=.9, sien=False)` |
| Fleco abierto en medio / recto / de lado | `p.fleco("cortina")` / `("recto")` / `("ladeado")` |
| Frente despejada | `Peinado("…", hacia="atras", despejado=True)` y sin `p.fleco()` |
| Dos chonguitos / un chongo | `hacia="lados"` / `"atras"` / `"arriba"` y `p.chonguito(radio=.32)` |
| Chongo ancho y pegado a la coronilla | `p.chonguito(radio=.42, alto=.68, centro=[0, .17, 1.07])` |
| Coleta o chongo en la nuca | `Peinado("…", hacia="atras", pie=[180, 95], orejas=True)` |
| Dos coletas o chonguitos bajos | `Peinado("…", hacia="lados", pie=[128, 88], nuca=True, orejas=True)` |
| Medio recogido | un chongo o coleta con `hacia="atras"`, más `p.atras()`, `p.corona()` y `p.lados()` |
| Dos coletas / una coleta | lo mismo con `p.coleta(largo=1.6, grosor=.27)` |
| Coletas por delante de los hombros | `p.coleta(largo=1.6, cae=-.8)`; si la liga va baja, `pie=[82, 80]` y `cae=-.72` |
| Rizos de resorte por delante | `p.rizo("rizo", (.68, -.66, -.20), largo=1.35, vueltas=4, w=.07)` |
| Moño de listón | `p.lazo(p.S(62, 47, .10), (.72, -.42, .55), ancho=.62, cintas=.6)` |
| Broche de estrella | `p.estrella("estrella", "frente", .36, radio=.115)` |
| Colores | `p.color("rubio", "negro", "castano", "rosa", "menta")` |

`chonguito()` y `coleta()` van **antes** que `corona()`, para que los mechones nazcan de la liga. Todos los parámetros, topes y recetas están en [references/formas.md](references/formas.md); léelo cuando la tabla no alcance.

## ¿Sigo o paro?

| Si pasa esto | Haz esto |
|---|---|
| Sale `ARREGLA ESTO ANTES DE SEGUIR` | **Para.** Corrige lo que dice: da el mechón y cuántos studs. No pintes ni enseñes nada antes. |
| Sale `AVISO` en la malla | **Para.** La malla no está limpia y Roblox puede rechazarla. |
| Hay calvas, huecos o mechones flotando | Otra vuelta `rapido`. La pintura no los arregla. |
| Vas en la tercera vuelta o llevas 10 minutos | Deja de pulir: corre `completo`, enséñalo y di qué le falta. La persona decide si vale otra vuelta. |
| El mismo arreglo falló dos veces | Cambia de camino; busca el síntoma en [references/errores.md](references/errores.md). |
| «Me gusta, pero cambia X» | Cambia X y nada más. |
| «No me gusta» o «nada que ver» | No lo parches: vuelve al paso 1 con otro inicio y enseña dos opciones rápidas para escoger. |
| Studio está cerrado | Sigue sin esa prueba y dilo al entregar. |
| Lo que sigue cuesta Robux, sube o publica algo | **Para.** Eso lo hace la persona. |

## Qué hacer y qué no

**Sí:**
- Partir de un inicio: ya pasan la revisión de medidas.
- Juntar varios arreglos en cada vuelta y ponerle nota a la versión.
- Variar anchos, largos y ángulos, y usar capas (oscura abajo, clara arriba): el pelo natural es irregular.
- Enseñar algo pronto; una foto de la primera vuelta evita rehacer todo.
- Comparar con la referencia, lado a lado, antes de decir «listo».

**No:**
- Modelar desde cero ni con 3D Builds: dio 244,544 triángulos, sin cuadritos y sin hebras, y hubo que rehacerlo.
- Fleco de picos iguales: parecen pétalos.
- Juzgar con color plano: tapa defectos en la foto y en el juego se ve de plástico.
- Mechones dentro de la cabeza o los hombros, ni sobre los ojos.
- Abrir varios Blender para el mismo cabello: tarda más. Dos cabellos distintos sí pueden ir a la vez.
- Subir a GitHub los diseños ni las referencias ajenas: el repo es público y los diseños son para vender.
- Armas o réplicas de armas como adorno, sangre, marcas o personajes ajenos.
- Decir «listo» sin haber abierto las fotos finales.

## Lista de revisión

- [ ] Los 5 rasgos se reconocen de un vistazo junto a la referencia.
- [ ] De frente: ojos libres y fleco irregular, natural.
- [ ] De lado, atrás y arriba: sin calvas ni huecos; nada atraviesa los hombros.
- [ ] Líneas: cuadritos que siguen los mechones, menos de 4,000 triángulos y ningún `AVISO`.
- [ ] Colores: todos se ven bien y los adornos se distinguen del pelo.
- [ ] En Roblox: centrado en la cabeza y con los ojos libres, en los dos cuerpos de prueba.

## Cambios a un cabello ya hecho

- **Solo colores:** cambia `p.color(…)` y corre `color`.
- **Forma:** `rapido` hasta que quede y luego `completo`.
- El visor guarda las últimas 6 versiones, para comparar o volver atrás.

## Si piden algo que no está

Trenzas, afro y rizado completo todavía no tienen palabra propia. Dilo en una línea, ofrece lo más parecido y, si la persona quiere, agrega la palabra **una sola vez** en `scripts/peinado.py` (cómo hacerlo está al final de `references/formas.md`): así el siguiente diseño ya la tiene. Para sombreros, alas o mochilas sirve el mismo ciclo, pero no hay piezas hechas: avisa que ese primer diseño tardará más.
