# Roblox: reglas, prueba en Studio, subida y venta

Reglas y precios leídos en la documentación oficial el 24 de diciembre de 2026. Los precios cambian: vuelve a abrir el enlace antes de decirle una cifra a la persona. Contenido: [reglas](#reglas-que-ya-cuida-el-comando) · [prueba en Studio](#probarlo-puesto-en-un-personaje) · [subirlo](#subirlo-y-venderlo-lo-hace-la-persona) · [costos](#qué-necesita-y-cuánto-cuesta) · [qué falta por comprobar](#lo-que-todavía-no-se-ha-comprobado)

## Reglas que ya cuida el comando

De las [especificaciones de accesorios rígidos](https://create.roblox.com/docs/avatar/rigid-accessories/specifications):

| Regla | Cómo se cumple |
|---|---|
| Una sola malla, sin partes ni scripts extra | todo sale unido en `cabello.glb` |
| Máximo 4,000 triángulos | se revisa antes de abrir Blender |
| Cerrada, sin huecos; cuadritos y nunca caras de 5 lados o más | la línea `MALLA` debe dar 0 en todo |
| Textura de 2048 × 2048 como máximo | la nuestra es de 1024 × 1024 |
| Cabello, cuerpo Classic: 3 de ancho; 2 hacia arriba y 3 hacia abajo; 1.5 al frente y 2 atrás, desde el punto de agarre | se revisa antes de abrir Blender |
| Adorno sin pelo (categoría Hat), Classic: 3 × 4 × 3, centrado | igual, con `visible=False` |

De la [política del Marketplace](https://create.roblox.com/docs/marketplace/marketplace-policy), a ojo:

- El peinado completo va en la categoría **Hair**; un adorno sin pelo, en **Hat** o **Face**.
- No copiar artículos de otros creadores ni de Roblox, ni usar marcas o personajes ajenos.
- No tapar la mayor parte del avatar.
- Nada político, religioso, violento, sexual ni de drogas.

## Probarlo puesto en un personaje

No sube nada: el cabello se carga desde esta computadora.

1. Con `list_roblox_studios`, busca un **lugar de prueba** en modo Edit. No uses el lugar del juego ni uno compartido. Si no hay ninguno, pide abrir Studio con una plantilla vacía o sigue sin esta prueba.
2. Corre `python $C studio $D` (acepta varios diseños a la vez) y ejecuta en Studio la línea que imprime, con `execute_luau`.
3. Revisa lo que devuelve: `error_de_posicion` debe ser casi 0 y `tamano`, igual al de `roblox.json`.
4. Toma fotos con `screen_capture`. Cada diseño sale en dos cuerpos, el clásico y el alto, separados 4 studs y a 500 de altura:

| Foto | Cámara en | Mira a |
|---|---|---|
| Los dos cuerpos, de frente | `[2, 502.1, -7]` | `[2, 501.2, 0]` |
| De cerca, en diagonal | `[-1.9, 502.5, -2.9]` | `[0.15, 501.3, 0]` |
| Los dos, por atrás | `[2, 502.1, 7]` | `[2, 501.2, 0]` |

   Los diseños salen en orden alfabético: para el segundo suma 8 a la x de las dos columnas; para el tercero, 16.

5. Corre la misma línea con `("quitar")` al final: borra los personajes y devuelve la luz que tenía el lugar. Hazlo siempre, y no guardes el lugar con la prueba puesta.

## Subirlo y venderlo (lo hace la persona)

Pasos oficiales para [importar](https://create.roblox.com/docs/avatar/rigid-accessories/import) y [publicar](https://create.roblox.com/docs/marketplace/publish-to-marketplace). Explícalos de uno en uno:

1. En Studio, pestaña **Home** → **Import** → elegir `cabello.glb` → **Import**.
2. Pestaña **Avatar** → **Accessory**. En **Part**, elegir la pieza importada → **Next**.
3. Tipo **Accessory** y **Hair** (o **Hat** si es solo adorno); cuerpo **Classic** → **Next**.
4. Moverlo hasta que quede como en `revision.jpg` → **Generate MeshPart Accessory**. El punto exacto está en `roblox.json`: si el cabello queda corrido, Claude puede poner ese número en la posición de `HairAttachment`. Un adorno (Hat) usa `HatAttachment`, que está en el mismo punto de la cabeza, medido en Studio.
5. Clic derecho en el accesorio → **Save to Roblox** → **Submit As: Avatar Asset** → **Asset type: Hair**. En ese momento **Roblox lo revisa y todavía no cobra**. Si marca un error, pasar el cursor encima y copiar el texto a Claude.
6. **Submit**: aquí se paga la subida y entra a moderación.
7. Ya aprobado, en el [Creator Dashboard](https://create.roblox.com/dashboard/creations): poner precio → **Publish Item**. Aquí se paga el adelanto.

Cada color es un artículo aparte y paga su propia subida. Conviene vender primero uno o dos colores.

Un accesorio ya subido **se puede corregir** sin perder su número ni sus ventas (casilla **Update an existing asset**). Cada corrección paga otra vez la subida, y si ya está publicado debe seguir viéndose como el que la gente compró.

## Qué necesita y cuánto cuesta

| Qué | Detalle |
|---|---|
| Cuenta verificada | con identificación oficial, o con cuenta de padres vinculada y verificada |
| Verificación en dos pasos | para publicar |
| Membresía | Roblox Plus, o Premium 1000 o 2200, para publicar **y para que siga a la venta** |
| Subida | 80 Robux por intento; normalmente no se devuelven si lo rechazan |
| Adelanto por publicar | de 10 a 2,500 Robux, según el tipo; se recupera con las ventas. Ver el [precio actual](https://create.roblox.com/dashboard/creations/pricing) |
| Ganancia | del 30 % al precio mínimo hasta el 70 % a partir de 6 veces ese precio; el pago se retiene 30 días |

Fuentes: [requisitos](https://create.roblox.com/docs/marketplace/marketplace-policy#creator-requirements) y [costos y comisiones](https://create.roblox.com/docs/marketplace/marketplace-fees-and-commissions).

Claude no verifica cuentas, no paga, no sube a la venta ni publica.

## Lo que todavía no se ha comprobado

Dilo al entregar, hasta que alguien lo haga y se borre de esta lista:

- **La revisión oficial de Roblox.** Necesita la malla ya subida. Cuando exista, usa la skill `rbx-ugc-validation` del MCP de Studio, sobre una copia.
- **Importar `cabello.glb` con el botón Import.** Si sale mirando hacia atrás, se gira 180° sobre el eje Y.
- **El cabello en movimiento** y en cabezas que no sean la clásica. La ventana del paso 3 deja probar animaciones y otros cuerpos sin publicar.
