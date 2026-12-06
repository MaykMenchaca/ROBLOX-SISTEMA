# Mapa gris "Anillo con atajos" (subfase 2.4, issue #20)

- **Estado:** opción A aprobada por MaykMenchaca (2026-12-05) y **construida** en la copia local de pruebas (`Workspace.Mapa`, 21 piezas + 8 spawns en `Workspace.Mapa.Spawns`).
- **Dónde vive:** en Studio, no en el repo. Para pasarlo al lugar de construcción del equipo, sigue la tabla de piezas de abajo.
- **Cambio de código asociado:** al terminar la ventaja, el zombie aparece en el punto de `Spawns` **más lejano a los humanos** (también al reaparecer en la ronda).
- **Siguiente:** playtest 2.6 con 3–6 personas (preguntas al final).


Todo es *(propuesta)* hasta el playtest 2.6. Medidas en studs. Velocidad de todos: 16 studs/s.
Idea base: el humano debe poder correr en círculos sin callejones sin salida; el zombie gana por esquinas y atajos, no por ser más rápido.

## Opción A · "Anillo con atajos" (cruz central)
Un pasillo cuadrado de 20 de ancho alrededor de 4 bloques, con 2 pasos (en cruz) que se juntan en una plazoleta.
```
 +--------------------------------+   N (Z-)
 |  P   . . . . . . . . . .   P   |
 |  . [ bloque ] ++ [ bloque ] .  |   P = pilar de esquina
 |  . [   NO   ] ++ [   NE   ] .  |   . = pasillo (20 de ancho)
 |  . +---------+  +---------+ .  |   ++ = paso central (10)
 |  . ==== plazoleta (paso) ====  |   = = atajo E-O
 |  . +---------+  +---------+ .  |
 |  . [ bloque ] ++ [ bloque ] .  |
 |  . [   SO   ] ++ [   SE   ] .  |
 |  P   . . . . . . . . . .   P   |
 +--------------------------------+
```
- Tamaño: 124 x 124. Vuelta completa por el centro del pasillo: 400 studs = 25 s. Con un atajo: unos 100 studs = 6 s menos por cruce.
- Por qué es divertido: sin callejones; los pilares y cajas rompen la vista en esquinas; el atajo permite "cambiar de lado" y engañar al zombie. Se entiende en 5 segundos.

## Opción B · "Ocho con plaza central"
Dos anillos unidos por una plaza donde se cruzan (forma de 8).
```
 +-----------+     +-----------+
 | anillo O  |     | anillo E  |
 |   +---+   +-----+   +---+   |
 |   |bl.|    plaza    |bl.|   |
 |   +---+   +-----+   +---+   |
 |           |     |           |
 +-----------+     +-----------+
```
- Tamaño: 180 x 100. Cada anillo ~320 studs = 20 s; el 8 completo ~640 = 40 s.
- Por qué es divertido: la plaza da cruces y sorpresas (nadie sabe por dónde vuelve el otro). Contras: la plaza es un cuello de botella donde 6 jugadores se amontonan; más piezas y más difícil de leer.

## Recomendación: Opción A
Es más simple de construir (21 piezas), más fácil de leer en pantalla de teléfono, sin cuello de botella, y da justo "1 vuelta + 2 atajos". Si en 2.6 resulta aburrida o demasiado fácil de rodear, B es el siguiente experimento.

## Piezas de la opción A (centro del mapa en X = 300, Z = 0)
Todas: Anchored = true, material Concrete/SmoothPlastic, sin texturas. El suelo tiene su cara de arriba en Y = 1 (por si el Baseplate llega hasta X = 300: comprobar que no haya parpadeo; si molesta, bajar el Baseplate o subir el suelo).
| # | Nombre | Tamaño X×Y×Z | Centro X, Y, Z | Color |
|---|---|---|---|---|
| 1 | Suelo | 124×1×124 | 300, 0.5, 0 | gris medio (130,130,130) |
| 2 | MuroNorte | 124×16×2 | 300, 9, -61 | gris oscuro (80,80,80) |
| 3 | MuroSur | 124×16×2 | 300, 9, 61 | gris oscuro |
| 4 | MuroEste | 2×16×120 | 361, 9, 0 | gris oscuro |
| 5 | MuroOeste | 2×16×120 | 239, 9, 0 | gris oscuro |
| 6 | BloqueNO | 35×10×35 | 277.5, 6, -22.5 | gris claro (170,170,170) |
| 7 | BloqueNE | 35×10×35 | 322.5, 6, -22.5 | gris claro |
| 8 | BloqueSO | 35×10×35 | 277.5, 6, 22.5 | gris claro |
| 9 | BloqueSE | 35×10×35 | 322.5, 6, 22.5 | gris claro |
| 10-13 | PilarNO/NE/SO/SE | 4×10×4 | (250, 6, -50), (350, 6, -50), (250, 6, 50), (350, 6, 50) | gris oscuro |
| 14 | Caja1 | 6×6×6 | 280, 4, -46 | gris cálido (150,145,140) |
| 15 | Caja2 | 6×6×6 | 322, 4, -54 | igual |
| 16 | Caja3 | 6×6×6 | 320, 4, 46 | igual |
| 17 | Caja4 | 6×6×6 | 278, 4, 54 | igual |
| 18 | Caja5 | 6×6×6 | 254, 4, 22 | igual |
| 19 | Caja6 | 6×6×6 | 246, 4, -22 | igual |
| 20 | Caja7 | 6×6×6 | 346, 4, -20 | igual |
| 21 | Caja8 | 6×6×6 | 354, 4, 20 | igual |

Total: 21 piezas (muy por debajo de 60). Tamaño del mapa: 124×124 studs (borde oeste en X = 238, a ~240 studs del lobby; a 16 studs/s son 15 s de camino, y los muros bloquean la vista). Cajas de 6 de alto: se pueden saltar (salto ~7), sirven como obstáculo visual y de ritmo.
Agrupar todo en `Workspace.Mapa` (Model) y los puntos en `Workspace.Mapa.Spawns` (Folder).

## Puntos de aparición (8) · Parts 4×1×4, Anchored, Transparency 1, CanCollide false, CanQuery false
Y = 3 en todos. Repartidos por los 4 pasillos, lejos de las cajas.
| Nombre | X, Z |
|---|---|
| S1 | 270, -50 |
| S2 | 330, -50 |
| S3 | 350, -30 |
| S4 | 350, 30 |
| S5 | 330, 50 |
| S6 | 270, 50 |
| S7 | 250, 30 |
| S8 | 250, -30 |

## Qué medir en el playtest 2.6 (sobre el mapa)
1. ¿Se puede huir 60 s o más seguidos al correr en círculo, o el zombie siempre alcanza en menos de 20 s? (objetivo: ni imposible ni trivial)
2. ¿Se usan los atajos de la cruz? ¿Hay algún rincón donde los humanos se quedan atascados o escondidos sin ser alcanzados?
3. ¿El tamaño se siente justo para 3-6 personas (muy vacío / muy amontonado)? ¿Se ve bien en teléfono?

## Riesgos y fuera de alcance
- **Spawn del zombie (para el arquitecto):** si el código manda también al Paciente Cero a un punto de `Spawns`, puede aparecer a pocos studs de un humano y la ventaja de 10 s no sirve (160 studs de ventaja se pierden en un mapa de 124). Hay que decidir: el zombie sale del lobby y entra al mapa al terminar la ventaja, o usa el spawn más lejano a todos los humanos. Lo decide el equipo; no cambio reglas.
- Jugadores al mismo punto: 8 puntos para 3-6 jugadores basta; si hay más de 8, el código debe repetir puntos sin apilar.
- Con el mismo ritmo de zombie y humano, un zombie hábil depende de esquinas: si 2.6 dice "imposible huir", se afina (cajas, ancho del pasillo), no la velocidad.
- Fuera: patio de la escuela, low poly, texturas, zonas seguras, Estampida, salidas del mapa (los muros se subieron a 16 tras la auditoría para que no se pueda trepar con caja + salto; vigilar en el playtest).

## Ideas para docs/IDEAS.md
- Probar la opción B (ocho) como segundo mapa gris.
- Un puesto de "refugio" visual (techo bajo) en el patio final, solo si el playtest lo pide.
