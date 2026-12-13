# 4.2 · Layout "Patio de la escuela" (Infección y Estampida)
Todas las medidas son *(propuesta)* en studs hasta el playtest. Velocidad: 16 studs/s.

## 1. Lo que el código espera (no cambiar nombres)
| Qué | Dónde se usa |
|---|---|
| `Workspace.Mapa` (Model) | `src/server/Services/MapService.luau:42` |
| `Mapa.Spawns` (Folder) | `MapService.luau:43` |
| Cada BasePart hija directa de `Spawns` es un spawn; aparece a `Size.Y/2 + 3` sobre ella | `MapService.luau:46-61`, `Config.luau:43` |
| Humanos a un spawn al azar; el zombie, al más lejano, tras la ventaja | `RoundService.luau:146-177` |
| Lobby: se vuelve con `LoadCharacter` al `SpawnLocation`, **fuera** de `Mapa` | `MapService.luau:99-106`, `docs/ARQUITECTURA.md:209` |
| Spawns: Anchored, `Transparency 1`, `CanCollide` y `CanQuery` false; sin scripts en el mapa | `ARQUITECTURA.md:208-210` |
| Toda pieza con `CanCollide` cuenta como pared para agarre y rescate | `CharacterQuery.luau:32-38` |
| `Mapa.Zonas.ZonaA`/`ZonaB` (Estampida, 5.2) | `src/server/Services/MapService.luau` (`getZones`) |

Los `Spawns` que caen dentro de una zona no se usan para los zombies en Estampida.

## 2. Reglas para el script
- Guardar antes una versión del lugar y copiar el mapa gris a `ServerStorage.Mapa_gris`.
- Reutilizar el Model `Mapa` si existe: borrar sus hijos **menos `PackageLink`** (D-10).
- No tocar el `SpawnLocation` del lobby. Solo si no hay ninguno: crear `Workspace.LobbySpawn` 12×1×12 en (0, 0.5, 0).
- Todo Anchored, superficies lisas, `Part` normal (nunca `Seat`). "Deco" = `CanCollide`, `CanQuery`, `CanTouch` y `CastShadow` false.

Centro del mapa: (300, ·, 0), igual que el gris. Cara superior del suelo: Y = 1. Norte = Z negativa. Interior: X 244–356, Z -50 a 50 (112 × 100).

```
 N  +----------+----------------------------+----------+
    |          |  banca              banca  |          |
    |          |  [Resbaladilla]  =  [Tienda]          |
    |  ZonaA   |     porteria  asta  porteria |  ZonaB  |
    |  16 x100 |  [Jardinera]     =  [Gradas]          |
    |          |  banca              banca  |          |
    +----------+-------- franja 80 x 100 ---+----------+
```

## 3. Piezas (tamaño X×Y×Z · centro X,Y,Z)
| Nombre | Tamaño | Centro | Color RGB · material |
|---|---|---|---|
| Suelo | 116×1×104 | 300, 0.5, 0 | 150,150,155 · Concrete |
| MuroN, MuroS | 116×16×2 | 300, 9, ∓51 | 214,170,120 · Brick |
| MuroO, MuroE | 2×16×100 | 243 y 357, 9, 0 | 214,170,120 · Brick |
| PisoZonaA / B (deco) | 16×0.1×100 | 252 y 348, 1.05, 0 | 90,170,230 / 250,190,70 · SmoothPlastic |
| LineaZonaA / B (deco) | 1×0.1×100 | 260 y 340, 1.15, 0 | 255,255,255 · SmoothPlastic |
| `Zonas/ZonaA`, `ZonaB` (invisibles, deco, Transparency 1) | 16×12×100 | 252 y 348, 7, 0 | — |
| Cancha: 2 líneas largas (deco) | 36×0.1×0.5 | 300, 1.1, ∓16 | blanco · SmoothPlastic |
| Cancha: 2 cortas y 1 central (deco) | 0.5×0.1×32 | X 282, 318, 300; 1.1, 0 | blanco |
| Porterías: 4 postes | 1×8×1 | X 282 y 318; 5; Z ∓7 | 240,240,240 · Metal |
| Porterías: 2 travesaños (sin red) | 1×1×15 | X 282 y 318; 9.5; 0 | 240,240,240 · Metal |
| AstaBase (cilindro vertical) | 6 de diámetro × 2 | 300, 2, 0 | 120,120,120 · Concrete |
| AstaPoste (cilindro vertical) | 1 × 16 | 300, 11, 0 | 200,200,205 · Metal |
| Bandera (deco) | 5×3×0.2 | 303, 17, 0 | 60,160,90 · Fabric |
| Atajo: 2 barditas saltables | 10×3×2 | 300, 2.5, ∓26 | 200,100,70 · Brick |
| Resbaladilla: torre | 6×6×6 | 278, 4, -24 | 60,120,220 · SmoothPlastic |
| Rampa (WedgePart, rotación Y +90°) | 6×6×6 | 272, 4, -24 | 250,200,40 · SmoothPlastic |
| Tobogán (WedgePart, rotación Y -90°) | 4×6×8 | 285, 4, -24 | 220,60,60 · SmoothPlastic |
| Columpio: 2 postes + barra | 1×9×1; 13×1×1 | (272 y 284, 5.5, -32); (278, 10.5, -32) | 220,60,60 · Metal |
| Columpio: 2 asientos + 2 cuerdas (deco) | 2×0.4×1; 0.2×6×0.2 | X 275 y 281; asiento Y 4, cuerda Y 7; Z -32 | 40,40,40 · Plastic |
| Tiendita: cuerpo | 20×10×16 | 322, 6, -26 | 245,225,170 · SmoothPlastic |
| Tiendita: techo | 22×1×18 | 322, 11.5, -26 | 180,60,50 · Slate |
| Tiendita (deco): ventana, mostrador, letrero | 8×4×0.2; 10×1×1; 10×2×0.2 | X 322; Y 5.5, 3, 9; Z -17.8, -17.5, -17.8 | 90,190,220 · 140,90,50 Wood · 255,255,255 |
| Tiendita: 3 franjas de toldo (deco) | 4×0.4×3 | X 318, 322, 326; 8; -16.5 | rojo, blanco, rojo · Fabric |
| Jardinera: base | 20×1×16 | 278, 1.5, 26 | 90,160,70 · Grass |
| Jardinera: seto (corta la vista) | 14×10×3 | 278, 6, 26 | 50,120,55 · Grass |
| 2 troncos (cilindros verticales) | 2.5 × 10 alto | (269, 6, 32), (287, 6, 20) | 120,80,45 · Wood |
| 2 copas (esferas, deco) | diámetro 8 | (269, 13, 32), (287, 13, 20) | 70,150,60 · Grass |
| Gradas: 3 escalones | 20×2×5, 20×4×5, 20×6×5 | (322, 2, 21.5), (322, 3, 26.5), (322, 4, 31.5) | 130,140,160 · Metal |
| 4 bancas: asiento | 8×0.5×2 | X 278 y 322; 2.75; Z ∓48 | 150,100,55 · Wood |
| 4 bancas: respaldo | 8×2×0.5 | X 278 y 322; 4; Z ∓49.5 | igual |
| 4 bancas: pata maciza | 6×1.5×1 | X 278 y 322; 1.75; Z ∓48 | 80,80,80 · Metal |
| 8 ventanas de salón (deco), muro norte | 6×5×0.2 | X 254, 268, 282, 296, 310, 324, 338, 350; 9; -49.9 | 150,210,240 · SmoothPlastic |
| 8 árboles de fuera: tronco y copa (deco) | 3×18×3; esfera 12 | Y 10 y 22; (265 y 335, ∓58), (236 y 364, ∓25) | como los troncos y copas |

## 4. Spawns (`Mapa.Spawns`, S1–S12; 4×1×4; Y = 1.5; sin rotación)
Pares X,Z: (250,-42) (250,0) (250,42) (278,-42) (300,-42) (322,-42) (350,-42) (350,0) (350,42) (322,42) (300,42) (278,42).

Lobby: el `SpawnLocation` actual, sin cambios. Total: **unas 103 piezas** (límite 300).

## 5. Circuito sin callejones
- **Anillo exterior:** unos 340 studs, 21 s por vuelta. Pasillos norte y sur de 13–16; extremos de 24.
- **4 islas** (resbaladilla, tiendita, jardinera, gradas), rodeables por los cuatro lados: vueltas cortas de unos 7 s.
- **Cruces:** cancha central de unos 34 de ancho y paso norte-sur de 24.
- **Atajos:** saltar las barditas (o pasar por sus lados de 7), subir por la rampa y bajar por el tobogán, saltar las gradas.
- Los extremos quedan libres para las zonas; en Estampida la franja mide 80 × 100.

## 6. Comprobar al construir
1. Que rampa y tobogán suban hacia la torre (si salen al revés, girar 180°).
2. Recorrer cada hueco con un personaje: nada atora y no se puede subir a muros, tiendita ni seto.
3. Desde gradas o torre no se puede salir del patio; el zombie sí puede subir a por el humano.
4. Probar en teléfono que la cámara no estorbe junto a tiendita y seto.
5. Al aprobarse, copiar a `docs/mapas/patio.md` (entregable de SUBFASES).

**Para IDEAS.md:** timbre de recreo al empezar la ronda; rayuela pintada en la cancha.
