# Mapa "Planeta Esmeralda" (Infección)

Islas de pasto azul y arena sobre un mar verde, con cielo verde, casas blancas redondas con cuernos, riscos rosas y árboles altísimos de una sola copa. Decisión: [D-22](../DECISIONES.md).

- **Versión:** `esmeralda-2`, 270 piezas más terreno de Roblox. Constructor: [construir-mapas-extra.luau](../../scripts/map/construir-mapas-extra.luau).
- **Inspiración:** el ambiente de los planetas verdes del anime. La versión 2 se rehízo para parecerse mucho más, a pedido del equipo. No lleva nombres, personajes, naves ni objetos de ninguna serie, y todo está hecho con nuestro propio código.
- **Ojo con los derechos de autor:** entre más se parece, más riesgo hay de un reclamo. Antes del lanzamiento conviene decidir si se queda así o se le cambian colores y casas.

## Cómo está hecho

- **Suelo y mar:** terreno de Roblox con 6 materiales de color propio (espacios 23 a 28 del terreno). El constructor lo guarda en `ServerStorage.MapasTerreno` y `MapService` lo pone al entrar al mapa y lo quita al salir.
- **Casas y copas de árbol:** 2 modelos 3D propios, de [modelos-esmeralda.luau](../../scripts/map/modelos-esmeralda.luau).
- **Cielo:** 6 imágenes pintadas con [esmeralda.py](../../scripts/arte/cielos/esmeralda.py). `MapMoodController` cambia el cielo solo dentro del mapa.

## Partes

- **9 islas:** la aldea al centro (radio 38), 4 grandes en las esquinas (33) y 4 chicas (19 a 21).
- **12 pasos de tierra** entre islas. Forman un anillo por fuera y cruzan por el centro, así que siempre hay por dónde escapar.
- **8 géiseres** que te lanzan de una isla a otra: el atajo rápido, pero todos ven dónde caes.
- **2 miradores** de roca con rampa, con un power-up arriba.
- **16 apariciones y 6 lugares de power-ups** en el piso, en claros de arena para que el pasto no los tape.
- **El agua no convierte a nadie:** regresas al último piso firme.

## Qué revisar jugando

- ¿Los zombies pueden atrapar a alguien que solo usa géiseres?
- ¿Las islas chicas se sienten como trampa o como refugio?
- ¿Va fluido en un teléfono de verdad? El pasto se dibuja con el terreno.
