# 07 · Validar remotes: nunca confíes en el cliente

**Objetivo:** entender por qué el servidor revisa todo y saber leer (y proponer) las validaciones de un remote. Lectura: 10–15 min. Ejercicio: 20–30 min.

**Palabras nuevas**
- **Servidor:** el árbitro. **Cliente:** el juego en el celular o la PC de cada jugador.
- **Remote** (`RemoteEvent`): un mensaje que el cliente le manda al servidor, como levantar la mano.
- **Validar:** revisar antes de obedecer.

## La idea

En el recreo, si cada quien pudiera decir "¡lo rescaté!" y contara sin más, ganaría el tramposo. Quien hace trampa (un *exploiter*) puede cambiar lo que corre en su aparato y mandar remotes cuando quiera y con los datos que quiera. Por eso el cliente solo **pide**; el servidor **decide**.

## Cómo lo hace nuestro juego

**1. La lista de remotes** (`src/shared/RemoteNames.luau`). Solo hay dos:

```lua
ALL = table.freeze({ REQUEST_STRUGGLE, REQUEST_RESCUE }),
```

**2. El portero** (`src/server/Net.luau`). Cuenta cuántos mensajes manda cada jugador por segundo (tope: 15, `NET_MAX_PER_SECOND` en `Config.luau`). Lo que sobra se tira:

```lua
if not allow(player, name, maxPerSecond) then
	return
end
```

El `player` lo pone Roblox, no el mensaje: nadie puede fingir ser otro. Net **solo cuenta**; revisar el contenido le toca a cada manejador.

**3. Los manejadores no piden datos.** En `src/server/Services/GrabService.luau`:

```lua
Net.on(RemoteNames.REQUEST_STRUGGLE, Config.NET_MAX_PER_SECOND, function(player: Player)
	GrabService.struggle(player)
end)
```

Lo que no se recibe no se puede falsificar. El cliente no dice a quién rescata ni cuánto baja la barra.

**4. El servidor revisa con sus propios datos.** `RescueService.tryRescue` (`src/server/Services/RescueService.luau`) comprueba, en orden: que estés en el juego y vivo; que seas `"Humano"` y estés `"Libre"`; que haya un atrapado con la barra sin llenar; que esté cerca (6 studs + 2 de margen por el retraso de red; un *stud* es la unidad de medida de Roblox); y que no haya pared en medio. Si algo falla, `return nil`: no pasa nada.

En el forcejeo, además, `GrabService.struggle` ignora toques a menos de 0.2 s del anterior.

**Regla para remotes nuevos:** revisa **quién** (estado y rol), **tipo** (`typeof(x) == "string"`), **rango** (¿existe ese objeto? ¿el número es razonable?), **distancia** y **frecuencia**.

## Ejercicio: juega a ser el tramposo

Solo en tu **copia local** con el código sincronizado (si no la tienes, pide ayuda a quien programa). No publiques.

1. Abre la copia local, pulsa **Play** y abre la ventana **Output** (la consola) y la **Command Bar** (línea para escribir código).
2. Asegúrate de que la Command Bar actúe como **cliente** (Studio permite cambiar entre vista cliente y servidor durante la prueba; dónde está el botón puede variar según la versión).
3. Pega y ejecuta:
   ```lua
   game.ReplicatedStorage.Remotes.RequestRescue:FireServer("dame monedas", 999999)
   ```
4. Ahora manda muchos de golpe:
   ```lua
   for i = 1, 40 do game.ReplicatedStorage.Remotes.RequestRescue:FireServer() end
   ```
5. Detén la prueba. En papel, diseña un remote imaginario `RequestBuy(nombreDeSkin)`: escribe 4 revisiones que haría el servidor. ¿Mandarías el precio desde el cliente?

**Cómo saber que funcionó:** el paso 3 no cambia nada ni da error; el paso 4 muestra en Output `[Net] <tu nombre> supera el límite de RequestRescue`; y tu `RequestBuy` no recibe el precio (lo sabe el servidor) y revisa tipo, que la skin exista, que alcancen las monedas y la frecuencia.

## Repaso

1. ¿Por qué el servidor no le pregunta al cliente a quién quiere rescatar?
2. ¿Qué revisa `Net` y qué le toca al manejador?
3. ¿Qué pasaría si el cliente mandara "cuánto baja la barra"?
