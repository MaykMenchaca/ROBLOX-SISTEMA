# Rutas según el Tipo de la subfase

El campo **Tipo** de cada subfase en `docs/plan/SUBFASES.md` decide la ruta de `tarea #N`.

| Tipo | Ruta | Compuertas | Agentes |
|---|---|---|---|
| `código` | Pipeline completo (`pipeline.md`) | Diseño + plan | disenador-juego/arquitecto → arquitecto (opus) → programador-luau → roblox-reviewer → probador |
| `código-pequeño` | Igual, pero propuesta, diseño y plan en **un solo mensaje** de aprobación. Solo si son ≤ 2 archivos y no toca remotes, datos ni compras; si no, usa `código`. | 1 (combinada) | arquitecto (sonnet basta) → programador-luau → roblox-reviewer (sonnet) |
| `diseño` | Propuesta → **brief de decisión** (`plantillas/brief-decision.md`) para la llamada → el equipo decide → el documentador registra D-XX y actualiza el GDD → PR `docs:` | Aprobar el texto final | disenador-juego, investigador, growth-liveops (según tema), documentador |
| `investigación` | Brief → investigador → archivo en `docs/investigacion/verificaciones/` o el indicado → PR `docs:` | El PR | investigador |
| `mapa` | Layout (`docs/mapas/<mapa>.md`) → **las personas construyen** en el lugar de construcción → auditor-mundo (máximo 2 vueltas) → PR con notas y **número de versión** del lugar | Aprobar el layout | disenador-juego, auditor-mundo |
| `playtest` | Guion (`docs/pruebas/X.Y-guion.md`) → **las personas juegan** → el documentador pasa resultados a `docs/pruebas/X.Y-resultados.md` → ajustes de Config por la ruta `código-pequeño` | — | probador, documentador |
| `aprender` | tutor → lección en `docs/aprendizaje/NN-tema.md` → PR `docs:` (pregunta antes de abrirlo) | — | tutor |
| `personas` | Guía del tutor → **la persona lo hace** (cuentas, Dashboard, colaboradores, publicar) → verificas lo que puedas (por ejemplo con `gh`) → la persona cierra el issue | — | tutor |

## `hotfix #N` (errores)
1. Si no hay issue, propone crearlo con la plantilla **Error** (`gh issue create … --label error`).
2. `programador-luau` diagnostica con `superpowers:systematic-debugging` → `D/diagnostico.md` (causa raíz y arreglo propuesto).
3. **Una compuerta:** muestras diagnóstico + arreglo y preguntas "¿Lo arreglo así?".
4. Arreglo con `superpowers:test-driven-development` (un test que reproduzca el error primero).
5. Revisión con `roblox-dev:roblox-reviewer`: **opus** si toca seguridad, datos o compras; sonnet si no.
6. Prueba con `probador` (si hay Studio) → PR `fix:` con `Closes #N`. Tope: 2 rondas.

## `aprender <x>`
- `<tema>` (por ejemplo `git`, `rojo`, `remotes`): el tutor crea o reutiliza la lección `docs/aprendizaje/NN-tema.md` y la explica en el chat.
- `<archivo>` o `#PR`: el tutor explica en el chat qué hace, en palabras simples. No escribe archivos salvo que la persona lo pida.

## `revisar #PR`
1. `"$GH" pr diff <PR> -R $R > .superpowers/orquestador/pr-<PR>/diff.patch` y `"$GH" pr view <PR> -R $R --json title,body,files`.
2. En paralelo: `tutor` (haiku si el diff tiene ≤ 200 líneas) → guía de revisión; `roblox-dev:roblox-reviewer` (sonnet; opus si toca datos, compras o remotes) → hallazgos.
3. Entregas a la persona una **lista para revisar**: qué cambia, qué probar en Studio, hallazgos por severidad.
4. **Nunca** apruebas, comentas ni pides cambios en GitHub: eso lo hace la persona.
