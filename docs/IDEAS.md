# Ideas del equipo

Cualquier idea es bienvenida: **anótala aquí sin miedo**. En la llamada semanal se revisan y se marcan como
✅ aceptada (pasa a una tarea y a [DECISIONES.md](DECISIONES.md)), ⏳ para después del MVP o ❌ descartada.

| # | Idea | Quién | Área | Estado | Notas |
|---|---|---|---|---|---|
| 1 | Modo noche: mapa oscuro, humanos con linterna | Mayk | Modo de juego | ⏳ Post-MVP | En CONCEPTO.md |
| 2 | Zombie jefe gigante en eventos | Mayk | Evento | ⏳ Post-MVP | En CONCEPTO.md |
| 3 | Mapa del panteón en Día de Muertos | Mayk | Mapa | ⏳ Post-MVP | Sin miedo excesivo |
| 4 | Mapa gris "Ocho con plaza central" (opción B de docs/mapas/gris.md) | Claude | Mapa | Por revisar (tras 2.6) | Si el anillo resulta aburrido |
| 5 | Aviso en pantalla de quién es el Paciente Cero al soltarlo | Claude | UI | Por revisar | Del GDD v1 |
| 6 | Contador de conversiones por jugador (base de premios) | Claude | Modo de juego | ✅ Hecho en 3.6 | Del GDD v1 |
| 7 | Mapa como `.rbxm` en Git montado por Rojo (cuando haya CI que construya lugares) | Claude | Otro | ⏳ Post-MVP | Opción C de N2 |
| 8 | Marcador "salvavidas" sobre el jugador inmune | Claude | UI | Por revisar | Del diseño 3.1 |
| 9 | Combo de rescates: 2 seguidos dan monedas extra | Claude | Modo de juego | Por revisar | Del diseño 3.1 |
| 10 | Zombie "pegajoso": habilidad que alarga el agarre (solo ganada jugando) | Claude | Habilidad | Por revisar | Del diseño 3.1; sin pay to win |
| 11 | Anti-trampas de movimiento: detectar teletransportes o velocidad imposible del zombie (el servidor mide distancias con posiciones que controla el cliente) | Claude | otro | Por revisar | De la revisión de 3.3 |
| 12 | Animación del zombie con los brazos hacia adelante | Claude | Skin | Por revisar (Fase 4) | Del diseño 3.5 |
| 13 | Vibración del teléfono o mando al agarrar y forcejear (`HapticService`) | Claude | UI | Por revisar | Del diseño 3.5 |
| 14 | Remote servidor → cliente `GrabFx` para distinguir "¡RESCATADO!" de "¡LIBRE!" | Claude | UI | Por revisar | Opción (b) descartada en 3.5; hoy "¡LIBRE!" también sale cuando el zombie se va |
| 15 | Bots de relleno cuando hay 1 solo jugador (versión simple: 1 bot zombie que persigue) | Mayk | Modo de juego | ⏳ Post-MVP | Pedido de Mayk; evaluar junto a 5.5 (zona de práctica) o antes de la beta |
| 16 | Monedas por premio de la ronda | Claude | Modo de juego | Por revisar (fase de economía) | Del diseño 3.6 |
| 17 | Contador guardado de "veces Héroe" | Claude | Modo de juego | Por revisar | Del diseño 3.6; necesita guardado de datos |
| 18 | Foto del avatar y baile de victoria en la pantalla de premios | Claude | UI | Por revisar | Del diseño 3.6 |
| 19 | Riesgo: dos amigos repiten agarre y rescate para inflar sus números | Claude | Modo de juego | Por revisar | Del diseño 3.6; revisar antes de dar monedas |
| 20 | Bots de prueba en Studio: muñecos que hagan de jugadores para probar agarre, rescate y premios sin abrir varias ventanas | Mayk | Otro | ✅ Aceptada | Subfase 4.18. Pedido de Mayk; solo para pruebas (no sale en el juego publicado). Hoy el juego solo cuenta jugadores reales |
| 21 | Disparar con clic izquierdo en modo apuntar (PC) | Claude | UI | Por revisar | Evaluar en el playtest; de la mira de "Más emoción 1b" |
| 22 | Personajes elegibles: cada personaje = una skin hecha en Blender + su habilidad propia. Se desbloquean jugando, con monedas (como D-04: nunca con dinero real) | Mayk | Modo de juego | ⏳ Post-MVP | Orden: 1) rugido (hecho, D-21); 2) las demás habilidades de CONCEPTO.md (cáscara, humo, olfato, trepar); 3) juntarlas con las skins de Blender. Referencia: Forsaken. Personajes originales, nunca de otras series (derechos de autor) |
| 23 | Más mapas de Infección: Plaza de noche, Mercado neón, Feria abandonada (y el panteón de la idea 3) | Claude | Mapa | Por revisar | De la propuesta de 10 mapas; se eligieron 2 (D-22) |
| 24 | Más pistas de Estampida: Avenida de medianoche, Río Esmeralda, Obra en construcción, Templo perdido | Claude | Mapa | Por revisar | De la misma propuesta; reutilizan los obstáculos del arcade |
| 25 | Votación de mapa en el lobby | Claude | Modo de juego | ✅ Aceptada | Subfase 4.24. Cuando haya 3 o más mapas por modo |
| 26 | Cerrar el cruce de Estampida antes si ya llegaron todos los humanos (para no esperar el reloj) | Claude | Modo de juego | ✅ Aceptada | Subfase 4.23. Los cruces del arcade ahora duran 45 a 54 s y quien corre llega en unos 30 s |
| 27 | Habilidad *Refresco* para humanos: devuelve energía a ti y a los compañeros cercanos | Claude | Habilidad | Por revisar | De comparar 30 personajes populares: ayudar al equipo es lo que más nos falta del lado humano. Ver [personajes-y-habilidades](investigacion/personajes-y-habilidades.md); la misma investigación recomienda hacer primero *Olfato* |
| 28 | Humano Dorado que todo el servidor persigue, y poder para el último humano en pie | Claude | Evento | ✅ Aceptada | Subfase 7.4, primera actualización |
| 29 | Intercambiar zombies repetidos entre jugadores | Claude | Modo de juego | ⏳ Post-MVP | Murder Mystery 2 y Duck Duck tienen intercambio; hay que cuidar las estafas |
| 30 | Usar un zombie de tu colección como tu aspecto cuando te infectan | Claude | Skin | Por revisar | Sale de la idea de Mayk de coleccionar zombies (D-24); se une con la 22 |
| 31 | Mapa **El Salón Gigante**: eres del tamaño de un lápiz y el ventilador te hace volar | Mayk | Mapa | ✅ Elegida, falta decidir cuándo | Colorido. Imagen y detalles en [siguientes.md](mapas/siguientes.md) |
| 32 | Mapa serio **El Pueblo de la Niebla**: sube la niebla y solo se ven los ojos de los zombies | Mayk | Mapa | ✅ Elegida, falta decidir cuándo | Junta las ideas 1 y 3. Imagen y detalles en [siguientes.md](mapas/siguientes.md) |
|   |  |  |  |  |  |

**Áreas:** modo de juego · habilidad · skin · mapa · evento · UI · sonido · monetización · marketing · otro
