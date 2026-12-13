# 08 · Low poly en Studio

**Objetivo:** hacer piezas sencillas y bonitas para el patio sin que el juego se trabe en un celular. Lectura: 10–15 min. Ejercicio: 20–30 min.

## Qué es low poly

Las figuras 3D están hechas de **polígonos** (caritas planas). *Low poly* es "pocas caritas": formas simples y colores planos, como juguetes de bloques. Lo elegimos (decisión D-03) porque es fácil para principiantes y corre mejor en celulares.

Truco del dibujante: primero que se reconozca la **silueta** de lejos; los detalles casi no se ven en una pantalla pequeña.

## Las piezas en Studio

- **Part:** el bloque básico. En la pestaña **Home**, el botón **Part** deja elegir bloque, esfera, cilindro o cuña (*wedge*, una rampa).
- **Move, Scale, Rotate** (Home): mover, cambiar tamaño y girar.
- **Properties** (ventana de propiedades): `Color`, `Material` (usa `SmoothPlastic`), `Size`.
- **Anchored:** pieza clavada en su sitio. Sin esto, se cae al dar Play.
- **CanCollide:** si la pieza se puede chocar.
- **Model:** una carpeta de piezas que se mueven juntas. Selecciónalas y pulsa **Ctrl+G**. Para copiar, **Ctrl+D**.

## Reglas de este juego

1. **Pocas piezas:** 3 a 8 por objeto es una buena meta *(propuesta)*.
2. **Pocos colores:** 2 o 3 por objeto, planos, sin texturas.
3. **Adorno que no estorba:** hojas, flores y carteles con `CanCollide` apagado. Así nadie se atora y no tapan agarres ni rescates (el servidor ignora las piezas sin colisión al buscar paredes).
4. **Medidas:** el mapa gris usa cajas de 6 studs de alto, que se pueden saltar (salto de unos 7). Un *stud* es la unidad de medida de Roblox.
5. **Sin Toolbox con scripts:** un modelo ajeno puede traer un *backdoor* (una puerta trasera para hacer trampa). Construye tú las piezas. Si un modelo tiene `Script`, `LocalScript` o `ModuleScript` dentro, no lo uses sin que alguien lo revise.
6. **Apto para todos:** nada de sangre ni armas; solo juguetes.

Blender (programa para modelar) no hace falta todavía; no lo hemos verificado para este proyecto.

## Ejercicio: un árbol y una banca de patio

En un lugar **nuevo y local** (File > New, plantilla Baseplate). No uses Team Create ni publiques.

1. **Árbol (máximo 5 piezas):** un cilindro café como tronco y 2 o 3 esferas o bloques verdes como copa. Gira el cilindro con **Rotate** hasta que quede de pie.
2. **Banca (máximo 6 piezas):** un asiento, un respaldo y 2 a 4 patas.
3. Pon `Anchored` en todas. Apaga `CanCollide` en la copa.
4. Agrupa cada objeto (**Ctrl+G**) y nómbralos `Arbol` y `Banca` en la ventana **Explorer**.
5. Copia el árbol 5 veces con **Ctrl+D**, muévelo y cámbiale un poco el tamaño.
6. Pulsa **Play** y camina entre ellos. Si puedes, prueba el emulador de celular de Studio (suele estar en la pestaña **Test**; puede variar según la versión).
7. Guarda con **File > Save to File** para enseñarlo al equipo.

**Cómo saber que quedó bien:**
- Nada se cae al dar Play y no hay scripts dentro de tus modelos (míralo en Explorer).
- Árbol de 5 piezas o menos, banca de 6 o menos.
- Alguien del equipo adivina qué son mirando desde lejos (unos 60 studs).
- Puedes pasar bajo la copa sin atorarte.

## Repaso

1. ¿Por qué menos piezas ayuda en el celular?
2. ¿Para qué sirven `Anchored` y `CanCollide`?
3. ¿Qué revisas antes de usar un modelo que no hiciste tú?
