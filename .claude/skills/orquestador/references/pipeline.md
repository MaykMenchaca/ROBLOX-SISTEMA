# Pipeline de `tarea #N` — ruta de código

Se usa para subfases de **Tipo `código`**. Para `código-pequeño` usa la misma ruta pero con las compuertas 1 y 2 en un solo mensaje (ver `rutas.md`).

Variables: `R=MaykMenchaca/ROBLOX-SISTEMA`, `GH` resuelto en el arranque, `D=.superpowers/orquestador/issue-N` (carpeta de trabajo, ignorada por Git), `L=.superpowers/orquestador/issue-N.md` (ledger).

---

## Etapa 0 — Preparar
1. `"$GH" issue view N -R $R --json number,title,state,labels,milestone,assignees,body` y localiza la subfase X.Y en `docs/plan/SUBFASES.md` (por la marca `<!-- subfase:X.Y -->` o el título `[X.Y]`).
2. Comprueba que el issue esté **abierto**, que sus dependencias estén cerradas (`bash scripts/tablero/estado.sh --issue N`) y que no tenga **decisión pendiente** sin registrar en `docs/DECISIONES.md`. Si falla algo → PARA y ofrece preparar un brief de decisión.
3. `git status --short` vacío; `git switch main && git pull --ff-only`.
4. Rama `feat/X.Y-<slug>` (o `fix/…`, `docs/…`, `art/…` según el tipo). Usa un worktree en `.worktrees/<rama>` **solo** si el checkout principal está ocupado con otra tarea (skill `superpowers:using-git-worktrees`).
5. `bash scripts/tablero/mover.sh N en-curso` y `"$GH" issue edit N -R $R --add-assignee @me`.
6. Crea `L` desde `plantillas/ledger.md`. Etapa: `preparada`.

## Etapa 1 — Propuesta
- Despacha `disenador-juego` (si la subfase es de jugabilidad) o `arquitecto` en modo propuesta (si es solo técnica), con salida `D/propuesta.md` usando `plantillas/propuesta.md`.
- En paralelo, si hay huecos de información, `investigador`.
- Etapa: `propuesta`.

## Etapa 2 — Diseño → COMPUERTA 1
- Sigue `superpowers:brainstorming` con la persona, partiendo de `D/propuesta.md`. Guarda el spec en `docs/superpowers/specs/AAAA-MM-DD-X.Y-<tema>-design.md`.
- Muestra un resumen de 10 líneas y pregunta: **"¿Aprueban este diseño?"** Anota en `L` quién aprobó y cuándo. Etapa: `diseno-aprobado`.
- Si el diseño toca una decisión pendiente, el **documentador** agrega la entrada D-XX con lo que el equipo decidió.

## Etapa 3 — Plan técnico → COMPUERTA 2
- Despacha `arquitecto` (**opus**) para escribir el plan con `superpowers:writing-plans` en `docs/superpowers/plans/AAAA-MM-DD-X.Y-<tema>.md`. Recuérdale: encabezados `### Task N:`, Files/Interfaces/Test commands/Skills, ≤ 8 tareas, ≤ ~150 líneas por tarea, últimas tareas "Prueba en Studio" y "CHANGELOG", y que **no pregunte el método de ejecución**.
- Si el plan tiene > 8 tareas → propone dividir la subfase y PARA.
- Muestra el resumen del plan (tareas, archivos, riesgos) y pregunta: **"¿Aprueban este plan?"** y **"¿Habrá Studio abierto para la prueba?"** Anota en `L`. Etapa: `plan-aprobado`.
- Commit del spec y el plan (`docs: diseño y plan de X.Y`), `git push -u origin <rama>` y **PR en borrador**:
  `"$GH" pr create -R $R --draft --base main --head <rama> --title "<tipo>: <título> (X.Y)" --body-file D/pr-body.md` (cuerpo desde `plantillas/pr-body.md`, con `Closes #N`; GitHub solo reconoce la palabra en inglés).

## Etapa 4 — Implementar (sin pausas)
- Sigue `superpowers:subagent-driven-development` con estos ajustes:
  - **Implementador:** `programador-luau` (sonnet). En la **3.ª ronda** de arreglos de una misma tarea, despacha un implementador nuevo en **opus**.
  - **Revisión por tarea:** `roblox-dev:roblox-reviewer` (**sonnet**, pásalo explícito).
  - **Tope por tarea: 3 rondas** (no 5). Después, estaciona el hallazgo o toma una decisión (*ruling*) y anótala en `L` y en el ledger de SDD.
  - Si la subfase lo permite, usa `superpowers:test-driven-development` para la lógica de `src/shared/`.
- Etapa: `implementando`.

## Etapa 5 — Revisión final
- Una sola revisión del conjunto con `superpowers:requesting-code-review`, despachando `roblox-dev:roblox-reviewer` en **opus**.
- **Una ola de arreglos** (programador-luau, sonnet) y una re-revisión (sonnet). No uses `/code-review` además, ni niveles max/ultra.
- Si queda un hallazgo **Crítico** → PARA. Etapa: `revisada`.

## Etapa 6 — Verificar
- Sigue `superpowers:verification-before-completion`: corre **de nuevo** `stylua --check src`, `selene src`, `rojo build -o build/test.rbxl`, los tests y `git status --short`. Pega la salida resumida en `L`. Etapa: `verificada`.

## Etapa 7 — Preparar el PR
- Sigue `superpowers:finishing-a-development-branch` usando **solo la opción "push y PR"** (nunca merge local, nunca borrar la rama).
- En paralelo: `tutor` → `D/guia-revision.md` y `probador` → `docs/pruebas/X.Y-guion.md` (si hace falta prueba humana).
- El **documentador** agrega el renglón del CHANGELOG si el jugador nota el cambio (en el último commit antes del PR).
- Actualiza el cuerpo del PR con: rulings, resumen de la guía de revisión y la casilla "Prueba humana con 2+ jugadores".

## Etapa 8 — Prueba en Studio
- Pide a la persona: **"Abre la copia local de pruebas, guarda (Ctrl+Alt+S) y dime cuando esté lista."**
- Con confirmación, despacha `probador` (sonnet) con el brief de prueba. Si falla, máximo 2 ciclos de `superpowers:systematic-debugging` → arreglo (programador-luau) → nueva prueba.
- Si pasa: `"$GH" pr ready <PR> -R $R` y `bash scripts/tablero/mover.sh N en-revision`. Etapa: `en-revision`.
- Si no hay Studio o el MCP no conecta: deja el PR en **borrador** con la nota "prueba en Studio pendiente" y dilo en el mensaje final.

## Fin
Las personas revisan (`/orquestador revisar #PR`), aprueban, fusionan y publican. Cuando el issue se cierre, el tablero lo pasa a "Hecho" (o `estado` lo reconcilia con `mover.sh N hecho`). Etapa: `cerrada`.

---

## Paralelismo
- Dentro de un plan, implementadores **en serie**.
- En paralelo solo agentes que **leen**: propuesta + investigación, tutor + revisor en `revisar`, varios briefs de decisión.
- **Studio: un solo agente a la vez** (probador o auditor, nunca los dos).
- Dos issues al mismo tiempo solo si: cada uno en su worktree `.worktrees/<rama>`; sus bloques **Files** no comparten archivos (nunca `Config.luau`, `Types.luau`, `Network*`, `default.project.json`, `wally.*`, `rokit.toml`, `CHANGELOG.md`, `DECISIONES.md`); como máximo 2 por persona; y nunca dos de riesgo alto (datos, compras, agarre).

## Topes
| Qué | Tope |
|---|---|
| Arreglos por tarea | 3 rondas (la 3.ª en opus) |
| Revisión final | 1 ola de arreglos |
| Depuración del probador | 2 ciclos |
| Hotfix | 2 rondas |
| Global | si 2+ tareas llegan al tope o queda un Crítico → PARAR |
