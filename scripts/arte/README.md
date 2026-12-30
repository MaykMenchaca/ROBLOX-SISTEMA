# Arte hecho con código

Las skins con modelo 3D se hacen con [`skins/`](skins/), siguiendo la guía [docs/SKINS.md](../../docs/SKINS.md).
Para pasar un dibujo de 4 vistas a modelo: [`skins/dibujo/`](skins/dibujo/) y [docs/SKINS-DESDE-DIBUJO.md](../../docs/SKINS-DESDE-DIBUJO.md).

Los modelos 3D terminados y sus dibujos se guardan en `modelos-3d/`, en la raíz. Esa carpeta no se sube a GitHub.

Con esto se vuelven a crear los efectos, los sonidos y los cielos del juego. Nada se descarga: todo es propio.

| Archivo | Qué hace |
|---|---|
| `efectos/dibujar.py` | Blender dibuja 16 cuadros de un efecto: `flash` (destello), `ring` (onda) o `puff` (humo) |
| `efectos/hojas.py` | Junta los cuadros en una hoja de 4x4 (1024 px) lista para subir a Roblox |
| `sonidos/` | Los sonidos propios del juego: bate, agua, salto, rugido, avisos, la campana (`campana.py`) y el viento (`viento.py`) |
| `cielos/` | Los cielos de Esmeralda, del arcade y del Pueblo de la Niebla |
| `arcade/pintar.py` | Pantallas, letreros y alfombra del mapa del arcade |
| `animaciones_cuerpo.luau` | Las 7 animaciones del cuerpo, pose por pose (bate, pistola, forcejeo y zombie) |
| `sonidos/recetas/bate.json` | Receta de los sonidos del bate para la skill `sound-effects` |
| `sonidos/recetas/juego.json` | Receta de los demás sonidos: habilidades y avisos |

```bash
blender -b --factory-startup -P scripts/arte/efectos/dibujar.py -- cuadros flash   # y también ring y puff
mkdir hojas && python scripts/arte/efectos/hojas.py cuadros hojas                  # necesita Pillow
```

Las hojas ya subidas están en `src/client/HitFx.luau`. Van en gris: el color lo pone el juego.

Los sonidos se crean con la skill [sfx-skill](https://github.com/owoevan-dev/sfx-skill) (MIT, v0.5.1, commit
`a602f227119e70c8cd118ab727a9a0238b8547fe`), instalada en la computadora y no en este repositorio:
`python <skill>/scripts/sfx.py render scripts/arte/sonidos/recetas/bate.json --output <carpeta nueva>`.

## Animaciones del cuerpo

`animaciones_cuerpo.luau` guarda cada animación como una lista de poses con su segundo. Para cambiar una:

1. Edita los ángulos de la pose en el archivo.
2. En Studio (modo edición), `build("BatSwing")` arma la animación. Para verla sin subirla:
   `KeyframeSequenceProvider:RegisterKeyframeSequence(...)` da un id temporal.
3. Para subirla, con la cuenta dueña del juego:
   `AssetService:CreatePlatformContentAsync(build("BatSwing"), Enum.AssetType.Animation, { Name = "ElZombie BatSwing" })`.
   Para actualizar la que ya existe se usa `{ UpdateTarget = "rbxassetid://<id>" }` y el id no cambia.
4. Si el id es nuevo, pégalo en `src/shared/Animations.luau`.
