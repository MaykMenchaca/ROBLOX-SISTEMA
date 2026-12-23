# Guía de skins: hacerlas bien a la primera

**Léela completa antes de empezar una skin nueva.** Sale de lo que aprendimos con la skin de prueba (20 dic 2026), que hubo que rehacer varias veces. Vale para las personas y para Claude.

Los scripts están en [`scripts/arte/skins/`](../scripts/arte/skins/).

## Elegir cómo hacer el modelo

| | Desde un dibujo de 4 vistas **(recomendado)** | Con Hunyuan3D |
|---|---|---|
| Sirve para | Personajes con cuerpo de bloques | Formas orgánicas: capas, faldas, monstruos |
| Parecido al dibujo | Casi igual por los 4 lados | Bien de frente; la espalda la inventa |
| Hay que darle | Una hoja con las **4 vistas** | **Una sola** vista de frente |
| Uniones y triángulos | Ya salen bien (de 2,000 a 4,000) | Hay que partir, tapar y bajar triángulos |
| Internet o cuenta | No | Sí, con tiempo gratis limitado |
| Pasos | [SKINS-DESDE-DIBUJO.md](SKINS-DESDE-DIBUJO.md) y luego del 5 en adelante de aquí | Todos los de aquí, del 1 al 7 |

Las reglas, los límites y la lista de revisión valen para las dos.

## Las 7 reglas

1. **Primero se leen las reglas de Roblox**, luego se modela.
2. **El modelo se hace a la medida del cuerpo clásico de bloques.** Nunca se estira una pieza para que quepa en el avatar de alguien.
3. **Cada pieza va tapada y redondeada en las uniones** (rodilla, codo, cadera, cuello).
4. **Se dobla en Blender antes de subirlo.** Un modelo parado y derecho siempre se ve bien; los huecos salen al moverse.
5. **Se compara dentro del juego con la imagen de Blender**, lado a lado. Si no se ve igual, no está listo.
6. **Si algo se ve mal, se busca la causa.** No se tapa con piezas de relleno.
7. **Solo personajes originales** en el juego público. Nada de personajes de series, películas u otros juegos.

## Límites

| Qué | Límite | De dónde sale |
|---|---|---|
| Piezas del cuerpo | 15, con el nombre exacto de cada parte R15 | [Roblox](https://create.roblox.com/docs/en-us/art/characters/specifications) |
| Triángulos del cuerpo completo | 10,742 | Roblox lo exige para el catálogo; aquí lo usamos como tope para que corra en celulares, contando el pelo |
| Triángulos de una sola pieza | 20,000 | [Roblox](https://create.roblox.com/docs/en-us/art/modeling/specifications) |
| Uniones | Cada parte cerrada; la tapa puede ser plana o redonda | Roblox |
| Textura | Una sola de 1024 × 1024 para todo el personaje | [Roblox](https://create.roblox.com/docs/en-us/art/modeling/texture-specifications) la recomienda para personajes |

## Pasos

**Los pasos 1 a 4 son para Hunyuan3D.** Con un dibujo de 4 vistas se siguen los de [SKINS-DESDE-DIBUJO.md](SKINS-DESDE-DIBUJO.md) y se regresa aquí en el paso 5.

### 1. La imagen *(persona)*
- **Una sola vista de frente**, de cuerpo completo, con fondo blanco liso. Con una hoja de 4 vistas, Hunyuan hace 4 muñecos.
- Forma de muñeco de Roblox: cuerpo de bloques, brazos rectos y **separados del torso**. Si la ropa del brazo toca el pantalón, la mano sale con pedazos de tela.
- Guarda también una **vista de espalda** del mismo tamaño: sirve para arreglar la nuca.

### 2. El modelo 3D *(persona)*
- Se sube a [Hunyuan3D-2.1](https://huggingface.co/spaces/tencent/Hunyuan3D-2.1) (gratis) y se genera **con textura**.
- En *Export*: `glb`, con *Include Texture* activado y *Simplify Mesh* **apagado**. Los triángulos se bajan en Blender.
- El tiempo gratis se acaba rápido; con una cuenta gratis de Hugging Face dan más.

### 3. Limpiar en Blender *(Claude)*

```bash
blender -b --factory-startup --python scripts/arte/skins/1_limpiar.py -- modelo.glb carpeta
blender -b --factory-startup --python scripts/arte/skins/2_nuca.py -- carpeta vista_espalda.png 3.88
```

- `1_limpiar.py` une los puntos dobles, baja los triángulos, ajusta el tamaño y deja la textura en 1024.
- `2_nuca.py` solo hace falta si salió una cara en la nuca (Hunyuan suele copiarla). El número es la altura del cuello en studs.
- Mira las 4 fotos `vista_*.png` antes de seguir.

### 4. Partir y doblar *(Claude)*
- Ajusta el bloque **"AJUSTAR EN CADA PERSONAJE"** de `3_partir.py`: medidas sobre la vista de frente y colores de la ropa. Los valores que trae son de la skin de prueba y **no sirven para otra**.
- Corre `bash scripts/arte/skins/revisar.sh carpeta` y abre `pose_hoja.png`: son 9 fotos, parado, corriendo y agarrando.
- **No se sube nada** si hay huecos, orillas grises o el `AVISO` de demasiados triángulos.

### 5. Importar a Studio *(Claude, en la copia local primero)*
- *Archivo → Importar* con `partido.glb` (o `modelo.glb`, si salió de un dibujo de 4 vistas). El modelo cae en Workspace.
- `5_preparar_en_studio.luau` revisa que estén las piezas, que no traiga scripts y que cada una quede en su lugar; luego la guarda en `ServerStorage.SkinModels`.
- Cada pieza lleva dos datos: `Offset` (dónde va respecto a su parte del cuerpo) y `Attach` (a qué parte se pega, si no es la de su mismo nombre; el pelo va en `Head`). **Sin `Offset` la pieza queda corrida.**
- Se registra en `src/shared/Config.luau` (`SHOP_ITEMS` y `SHOP_ORDER`) y en `src/server/SkinLooks.luau` (`model`).

### 6. Probar en Play *(Claude)*
Toda la lista de abajo, con el **avatar real** de quien la va a usar y no con un muñeco de prueba.

### 7. Pasar a DEV y publicar
- Claude la copia a DEV con los mismos ids, repite la prueba y guarda. **Publicar lo hace una persona.**

## Lista de revisión (sin esto no se dice "ya quedó")

**En Blender**
- [ ] 10,742 triángulos o menos, contando el pelo
- [ ] Una sola textura de 1024
- [ ] Sin cara en la nuca
- [ ] Sin huecos ni orillas grises en las fotos dobladas (`pose_hoja.png` o `hoja.png`)
- [ ] La cara de cerca, girada y **con luz**, al lado de una skin que ya quedó bien

**En el juego, foto al lado de la de Blender**
- [ ] De frente: los brazos salen de la manga y las manos no se ven más anchas ni corridas
- [ ] De lado y de espalda: sin escalones entre las piezas
- [ ] Corriendo y agarrando: sin huecos en rodillas, codos ni cadera
- [ ] De cerca y de lejos, con la luz del mapa

**Que no rompa otras cosas**
- [ ] Ponerla y quitarla rápido varias veces: gana lo último y regresa el avatar con sus accesorios
- [ ] La pistola o el bate siguen en la mano
- [ ] Se ven "¡ZOMBIE!", "¡LIBRE!" y "¡Mareado!"
- [ ] Al convertirse en zombie se ve el brillo, y al terminar la ronda regresa la skin
- [ ] Al morir y reaparecer se vuelve a poner
- [ ] Autopruebas completas y consola sin errores nuevos
- [ ] En un celular de verdad y con varios jugadores *(pendiente con la skin de prueba)*

## Qué salió mal y qué aprendimos

| Qué pasó | Por qué | Cómo se evita |
|---|---|---|
| Los primeros modelos no se parecían al dibujo | Se armaron con figuras simples hechas por código | Partir de una imagen y convertirla a 3D |
| Se veía plana y borrosa en el juego | Era una imagen pegada sobre cajas: el volumen solo estaba pintado | Usar un modelo con volumen (pasos 1 y 2) |
| Salieron 4 muñecos | Se subió la hoja con las 4 vistas | Subir solo la vista de frente |
| Cara en la nuca | Hunyuan no ve la espalda y copia la cara | `2_nuca.py` |
| **Brazos fuera de la camisa y piernas raras** | El juego estiraba cada pieza al tamaño del avatar, y cada avatar es distinto | Regla 2: `SkinService` pone el cuerpo de bloques y ya no estira nada |
| Huecos en rodillas y cadera | Las piezas estaban cortadas derechas y sin tapa | Regla 3: `3_partir.py` hace puntas redondas |
| Rodillas con una "venda" naranja | Se taparon los huecos con cilindros en vez de arreglar el corte | Regla 6 |
| Grietas al bajar los triángulos | El modelo trae puntos dobles en las costuras de la textura | `1_limpiar.py` los une antes; así bajó de 22,477 a 10,431 triángulos sin grietas |
| Se perdían el objeto de la mano y los carteles | Al cambiar el cuerpo, Roblox reemplaza la cabeza y las manos | Ver la nota para programar |
| **Se dio por buena una skin que se veía mal** | Se revisó rápido y sin compararla con la imagen de Blender; en la foto ya se notaban los brazos | Regla 5 y la lista de revisión |

**¿Fue por bajar los polígonos?** No fue la causa de los brazos: el mismo modelo se veía bien en Blender. Pero bajarlos sin unir los puntos sí abre grietas.

## Nota para programar

- Al poner o quitar una skin con modelo, Roblox **reemplaza todas las partes del cuerpo menos `HumanoidRootPart`**. Ningún código debe guardar la cabeza o una mano "para después": se busca cada vez, o se usa la raíz.
- El servidor pone el cuerpo de bloques y devuelve el avatar original. Solo lo hace `SkinService`.

## Reglas que valen para todo el juego

1. **Leer la documentación oficial antes de construir**, no después del primer error.
2. **Una prueba pequeña primero.** Media hora con una pieza evita rehacer dieciséis.
3. **Probar donde lo verá el jugador**: en Play, en movimiento y con avatares reales.
4. **Comparar contra una referencia**, no a ojo ni de memoria.
5. **Revisar qué más usa lo que se cambió** antes de cambiarlo.
6. **Decir lo que no se probó.** "Se ve bien" sin haberlo comparado no cuenta.
7. **Guardar los scripts en el repo**, no en una carpeta suelta de una computadora.

## Pendiente

- La skin de prueba que está en el juego sigue siendo la pesada (22,477 triángulos). Hay que cambiarla por la ligera, o quitarla, antes de jugar con más gente.
- Al correr queda una rendija pequeña por detrás de la cadera. Se corrige en `3_partir.py` alargando la punta de esa unión.
- `5_preparar_en_studio.luau` junta los pasos que se hicieron a mano con la skin de prueba, pero **ya como script todavía no se ha corrido**. Se prueba con la siguiente skin.
- El método del dibujo de 4 vistas **todavía no se ha probado dentro de Roblox**.
- La skin de prueba usa un diseño ajeno: solo la ven el dueño del juego y sus amigos, y se quita antes del lanzamiento.
