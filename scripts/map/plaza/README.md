# La Plaza: cómo construir el lobby

Blender dibuja los modelos, un programa los empaqueta y Studio los arma. Qué hay en la plaza: [docs/mapas/lobby.md](../../../docs/mapas/lobby.md).

## Qué necesitas
- Blender 5.3 (si está en otra carpeta, pon la ruta en la variable `BLENDER`).
- Python, Rojo instalado con Rokit y Roblox Studio **abierto** (Windows).
- En `modelos-3d/plaza/` (no se sube a Git):
  - `fredoka.ttf`: la letra Fredoka, licencia SIL OFL.
  - `kaykit/`: el paquete KayKit City Builder Bits (CC0), de donde salen coches, hidrantes y botes. Crédito: Kay Lousberg.

## Pasos (desde la raíz del repo)
1. Dibujar: `bash scripts/map/plaza/modelar.sh NOMBRE`. `NOMBRE` es una etiqueta corta que va al final de cada archivo de malla. Las mallas quedan en `build/plaza/mallas`.
2. Empaquetar: `python scripts/map/plaza/empaquetar.py`. Escribe `datos.luau`, copia las mallas a Studio e imprime una línea.
3. En Studio, en modo **Edit**, guarda una versión del lugar y corre esa línea en la barra de comandos.

Repetirlo rehace el lobby sin duplicarlo. Si algo falla, el lobby anterior queda intacto.

## Mallas subidas a Roblox
- `ids.json` guarda el id de cada malla ya subida, por nombre de archivo.
- Una malla sin id solo se ve en la computadora que la empaquetó: súbela, anota su id en `ids.json` y vuelve a empaquetar.
- **Si cambias la forma de un modelo, usa otro `NOMBRE`.** Con el mismo nombre de archivo se usaría la malla vieja ya subida. Como el nombre cambia en todas las mallas, copia en `ids.json` los ids de las que no cambiaron o súbelas otra vez.

## Archivos
| Archivo | Para qué |
|---|---|
| `escena.py` | la plaza: modelos, lugares, choques y puntos con función |
| `kit.py` | herramientas de modelado |
| `mesh.py` | escribe el archivo de malla |
| `modelar.sh` | corre Blender en 4 procesos |
| `empaquetar.py` | junta todo para Studio |
| `datos.luau` | hecho por `empaquetar.py`: no editar a mano |
| `construir.luau` | arma `Workspace.Lobby`, pone las etiquetas y la luz de día |
