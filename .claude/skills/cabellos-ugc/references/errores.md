# Errores que ya nos pasaron

Busca el síntoma antes de inventar un arreglo. Si encuentras uno nuevo, anótalo aquí: **síntoma → causa → arreglo**, en una línea.

## De forma

| Síntoma | Causa | Arreglo |
|---|---|---|
| El fleco parece pétalos o una corona de picos | mechones del mismo ancho, largo y ángulo | usa `p.fleco(…)`, que ya trae variación; si agregas uno, cambia `w`, `al` y `s` |
| Parece gorra o casco | se ve la orilla de la base | falta `p.lados()` o `p.frente()`; sin fleco, agrega `p.frente(largo=.9, sien=False)` |
| Calva en la nuca | coletas o chonguitos sin pelo atrás | `nuca=True`, o `p.atras()` |
| Calva en la sien con pelo corto | falta el mechón junto a la cara | `p.frente(largo=.3, sien=False)` |
| Los lados quedan pelones en un recogido | la base solo cubre hasta la mitad de la oreja | `Peinado(…, orejas=True)` |
| El chongo parece una pelota en un palo | va muy arriba y es muy redondo | `alto=.68` y `centro` más bajo |
| Un rizo flota junto a la cara | empieza fuera del pelo | empieza dentro de otro mechón; si de lado se sigue viendo suelto, quítalo |
| La cabeza asoma por la frente | peinado sin fleco con la base normal | `despejado=True` |
| El fleco tapa los ojos | baja de `al` 72 en el centro | el aviso dice cuántos studs subirlo; 5 grados de `al` son unos 0.07 |
| Atraviesa hombros o brazos | baja de z = −0.54 entre y −0.5 y 0.5 | coletas: `cae=.8` (atrás) o `-.8` (adelante); lados: `hasta=-.52` |
| Coleta flaca o separada de la liga | pocos mechones, o hecha a mano | usa `p.coleta()`, antes de `p.corona()`; sube `grosor` |
| Los mechones no salen de la liga | `corona()` se escribió antes que `chonguito()` o `coleta()` | cambia el orden |
| Chongo arrugado | surcos muy hondos | `lomo=.05` (ya viene así) |
| Dos mechones parpadean o se cortan | están a la misma altura | cambia `s` o `sale` por 0.02 o más |
| El moño flota sobre la cabeza sin pelo | `p.S()` cuenta también el grueso del pelo | da el centro a mano: `(0, -.36, .70)` |

## De color y foto

| Síntoma | Causa | Arreglo |
|---|---|---|
| Se ve de plástico | color plano | `completo`: pinta hebras y sombras |
| En Roblox se ve más claro que en la foto | así ilumina Roblox | tonos un poco más oscuros |
| En Studio todo sale azul o verde | la luz del cielo del lugar | la prueba de `studio` ya usa luz neutra |
| El adorno no se distingue | poco contraste con el pelo | cambia `acentos` del color |

## De proceso

| Qué pasó | Qué aprendimos |
|---|---|
| 59 minutos en un cabello | ocho vueltas completas, un detalle por vuelta. Ahora: lista de todos los defectos y máximo 3 vueltas |
| 3D Builds dio 244,544 triángulos | sirve para objetos físicos, no para mallas de juego |
| Las fotos tardaban más con varios Blender | un Blender por cabello, y hasta dos cabellos a la vez |
| Se enseñó tarde y hubo que rehacer | foto y visor desde la primera vuelta buena |
| Colores planos escondieron huecos | revisar también la foto de las líneas |

## De Studio

| Síntoma | Causa | Arreglo |
|---|---|---|
| «La forma cambió o no está terminada» | la última vuelta fue `rapido`: no guarda el punto de agarre | corre `completo` y luego `studio` |
| El cabello sale hundido o corrido | `CreateMeshPartAsync` no centra la malla | `estudio.luau` ya la centra; compara con `roblox.json` |
| «Request to private/reserved IP addresses is not allowed» | Studio no lee páginas de esta computadora | no insistas; `studio` lo carga como archivo local |
| No encuentra `rojo` | no está instalado con Rokit | ver `docs/ENTORNO.md` |
| El visor no abre | todavía no existe `modelos-3d/cabellos/_visor` | corre `rapido` una vez y vuelve a abrirlo |
