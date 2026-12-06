# GDD · "El Zombie" (nombre provisional, P1)

Versión 1 · 2026-12-05 · estado: borrador hasta aprobación

Describe lo que **ya existe** en el prototipo (subfases 2.2 a 2.4) y lo que viene. Lo no decidido va marcado *(propuesta)*. Concepto completo: [CONCEPTO.md](CONCEPTO.md). Decisiones: [DECISIONES.md](DECISIONES.md).

## 1. Visión en 3 frases
- Es "el juego del recreo": un zombie persigue a todos y cada persona que atrapa se vuelve zombie.
- Las rondas son cortas, se entienden en 10 segundos y caben en un clip de TikTok.
- Apto para todas las edades: zombies de caricatura, sin sangre. (En Fase 3 se suma el agarre con rescate, que es lo que nos diferencia.)

## 2. Bucle de una ronda
Todo lo decide el servidor. Los números salen de `src/shared/Config.luau`.

| Paso | Qué pasa | Duración |
|---|---|---|
| 1. Lobby | Espera a tener jugadores suficientes. HUD: "Esperando jugadores (1/2)". | hasta 2 jugadores |
| 2. Intermedio | Cuenta regresiva. | 15 s |
| 3. Ventaja | Los humanos van al mapa. El Paciente Cero se queda en el lobby con brillo verde. | 10 s |
| 4. Ronda | El zombie entra al mapa y persigue. Tocar = convertir al instante. | 120 s |
| 5. Resultados | HUD muestra quién ganó y el último sobreviviente; luego todos vuelven al lobby. | 5 s |

Duración total de un ciclo: unos 2.5 minutos (más rápido que los 3 min de CONCEPTO; se ajusta en el playtest 2.6).

## 3. Paciente Cero y conversión
- Al empezar se elige al azar al **Paciente Cero** (1 hasta 14 jugadores, 2 desde 15, máximo 3 con más de 20: D-09; el código todavía usa siempre 1). Siempre queda al menos 1 humano.
- Al terminar la ventaja, el zombie aparece en el punto de `Spawns` **más lejano a los humanos**, para no perder la ventaja.
- **Conversión (prototipo):** el servidor revisa cada 0.1 s; si un zombie está a 5 studs o menos de un humano vivo, ese humano pasa a zombie al instante. El cliente no manda nada.
- Quien se convierte recibe el brillo verde. Si alguien se cae o muere, reaparece en el mapa con el mismo bando. Quien entra a mitad de ronda espera en el lobby.
- Todos corren a la misma velocidad: 16 studs/s (P3, zombie más lento, se decide en 3.1).

## 4. Condiciones de victoria
- **Ganan los humanos** si al terminar el tiempo queda al menos 1 humano, o si todos los zombies se van de la partida.
- **Ganan los zombies** si no queda ningún humano (convertidos o desconectados).
- Pantalla de resultados con premios (Héroe, Mejor zombie): no existe aún; llega con rescates y monedas *(propuesta)*.

## 5. Mapa gris "Anillo con atajos"
Detalle en [mapas/gris.md](mapas/gris.md). Resumen:
- 124 x 124 studs, 21 piezas grises, pasillo de 20 de ancho alrededor de 4 bloques, con 2 pasos en cruz y una plazoleta central.
- 8 puntos de aparición repartidos por los pasillos. Una vuelta completa son unos 25 s; un atajo ahorra unos 6 s.
- Pensado para correr en círculos sin callejones. Es solo para probar la persecución: el patio low poly viene en la subfase 4.3 (ver SUBFASES).
- Pendiente de playtest 2.6: si se puede huir 60 s o más, si se usan los atajos y si el tamaño se siente justo.

## 6. Tabla de Config (todo provisional hasta el playtest 2.6)

| Nombre | Valor | Unidad | Qué hace |
|---|---|---|---|
| `MIN_PLAYERS` | 2 | jugadores | Mínimo para empezar una ronda |
| `INTERMISSION_TIME` | 15 | s | Espera antes de la ronda |
| `HEAD_START_TIME` | 10 | s | Ventaja de los humanos |
| `INITIAL_ZOMBIES` | 1 | zombies | Zombies al inicio; D-09 lo cambia a escalonado *(por implementar)* |
| `ROUND_TIME` | 120 | s | Duración de la ronda |
| `RESULTS_TIME` | 5 | s | Tiempo del resultado |
| `INFECT_CHECK_INTERVAL` | 0.1 | s | Cada cuánto se revisa el contacto |
| `INFECT_DISTANCE` | 5 | studs | Distancia máxima para convertir |
| `MAP_FALLBACK_RADIUS` | 60 | studs | Radio de respaldo si no hay mapa |
| `MAP_FALLBACK_MIN_RADIUS` | 25 | studs | Radio mínimo, para no caer sobre el lobby |
| `SPAWN_HEIGHT_OFFSET` | 3 | studs | Altura extra al aparecer |
| `ZOMBIE_HIGHLIGHT_COLOR` | (60, 220, 90) | RGB | Color del resplandor del zombie |

## 7. Qué viene en la Fase 3 (agarre y rescate)
- Al tocar, el zombie **agarra** al humano: ambos quedan quietos y una barra de conversión corre unos 3 s (P2).
- El humano **forcejea** tocando un botón grande; cada toque válido (mínimo 0.2 s entre toques) hace retroceder la barra.
- Otro humano cercano puede **rescatar**: el zombie queda aturdido 2 s, ambos reciben un impulso de velocidad y el rescatado tiene 1.5 o 2 s de inmunidad (P8).
- Si la barra se llena, el humano se convierte. Mientras agarra, el zombie no puede perseguir a nadie más.
- Estados del jugador (`State`): Libre, Agarrando, Atrapado, Aturdido, Inmune.

## 8. Decisiones abiertas que tocan este documento
P1 nombre · P2 agarre · P3 velocidad del zombie convertido · P8 inmunidad · ~~P9~~ (D-09) · ~~N2~~ (D-10).

CONCEPTO.md ya se actualizó con D-09 (antes decía "más de 12").

## 9. Ideas (ya pasadas a docs/IDEAS.md)
- Probar el mapa "Ocho con plaza central" como segundo mapa gris.
- Mostrar quién es el Paciente Cero con un aviso en pantalla al soltarlo.
- Contador de "conversiones" por jugador desde ya (base de los premios del final).
