# Diseño: varios mapas, pista larga de Estampida y botón MAPAS

Aprobado por MaykMenchaca el 2026-12-24 ("Sí, esos dos"), junto con el pedido de poder elegir un mapa y visitarlo.

## Qué se quiere

- Más variedad: un planeta verde para Infección y una pista larga con obstáculos para Estampida.
- Que el dueño pueda revisar cada mapa sin esperar a que toque.

## Cómo funciona

- **Catálogo** ([Maps.luau](../../../src/shared/Maps.luau)): nombre, modos, tiempos de cruce y luz de cada mapa. Las reglas para elegir están en `MapRules` y tienen pruebas.
- **Cambio de mapa** (`MapService`): el mapa puesto es `Workspace.Mapa`; los demás esperan en `ServerStorage.Mapas`. Se mueven, no se copian. Los mapas con el atributo `FallY` guardan el `Baseplate` mientras están puestos, porque taparía hoyos y agua.
- **Cuándo cambia** (`RoundService`): antes del intermedio se elige el modo y luego un mapa al azar para ese modo, sin repetir el último si hay otro.
- **Obstáculos** (`ObstacleController`): cada cliente los mueve con la hora del servidor, así todos ven lo mismo sin mensajes. Cada cliente revisa solo a su propio personaje y se empuja a sí mismo.
- **Caídas** (`FallReturnController`): bajo la altura `FallY` del mapa regresas al último piso firme.
- **Luz** (`MapMoodController`): solo cambia la pantalla de quien está dentro del mapa.
- **Botón MAPAS** (`MapPickerController` pide y `MapVisitService` decide): solo lo ve el dueño (en Studio, todos). El servidor revisa que sea el dueño, que el mapa exista y que no haya ronda.

## Opciones descartadas

- **Obstáculos con física en el servidor:** se verían a tirones con internet lento y gastan red.
- **Un lugar de Roblox por mapa:** obliga a teletransportar entre servidores; demasiado para tres mapas.
- **Votación de mapa:** queda para cuando haya más mapas por modo.

## Límite conocido

Como el empujón lo aplica cada cliente, un tramposo podría ignorar los obstáculos. No da monedas ni convierte a nadie; se revisará con el anti-trampas (idea 11).

## Agregado: terreno y cielo por mapa

- Un mapa puede traer terreno: `ServerStorage.MapasTerreno/<id>` (`TerrainRegion` con el atributo `Corner`, en celdas). `MapService.load` borra el del mapa anterior y pega el nuevo. Ninguna otra cosa del lugar puede usar terreno.
- Un mapa puede traer cielo: `mood.sky` en `Maps`, con las 6 caras. Solo se ve dentro del mapa.
- Al visitar un mapa se esperan 1.5 s después del cambio, para que el terreno llegue antes que el jugador.
