# Tablero de GitHub: datos y comandos

- Repo: `MaykMenchaca/ROBLOX-SISTEMA` · Tablero: **"Atrapa al Humano — Tablero"** (proyecto #1 del usuario `MaykMenchaca`)
- `gh`: `GH="$(command -v gh || echo '/c/Program Files/GitHub CLI/gh.exe')"` (necesita el permiso `project`: `gh auth refresh -s project`).

## IDs del campo Status

| Status | Opción |
|---|---|
| Por hacer | `c45c8051` |
| En curso | `3835a986` |
| En revisión | `55e22fc5` |
| Hecho | `f5f3382b` |

Proyecto `PVT_kwHOCtYikM4BtyLa` · Campo Status `PVTSSF_lAHOCtYikM4BtyLazhr54BQ`. Si alguien recrea el tablero, actualiza estos IDs aquí y en `scripts/tablero/_comun.sh`.

## Scripts (no gastan tokens: úsalos en vez de despachar agentes)

| Comando | Qué hace |
|---|---|
| `bash scripts/tablero/estado.sh` | Resumen de la fase actual: issues por Status, responsables, bloqueos, PRs abiertos |
| `bash scripts/tablero/estado.sh --fase N` | Lo mismo para la fase N |
| `bash scripts/tablero/estado.sh --issue N` | Un issue: estado, Status, responsables, dependencias abiertas |
| `bash scripts/tablero/mover.sh N por-hacer\|en-curso\|en-revision\|hecho` | Mueve la tarjeta del issue N |
| `bash scripts/tablero/crear-issues.sh [--aplicar] [--fase N]` | Crea o completa issues desde `docs/plan/SUBFASES.md` (en seco sin `--aplicar`) |

## Recorrido del Status
"Por hacer" → **"En curso"** (etapa 0 de `tarea`) → **"En revisión"** (PR listo) → **"Hecho"** (issue cerrado al fusionar el PR con `Closes #N`). Ojo: GitHub solo entiende la palabra en inglés y solo cierra el issue si el PR se fusiona en `main`; en PRs encadenados, cerrar el issue a mano con `gh issue close N`.
Si el tablero no tiene activado el flujo "Item closed → Hecho", `estado` lo detecta (issue cerrado con Status distinto de "Hecho") y ofrece corregirlo con `mover.sh N hecho`.

## Comandos útiles de `gh`
```bash
"$GH" issue view N -R MaykMenchaca/ROBLOX-SISTEMA --json number,title,state,labels,milestone,assignees,body
"$GH" issue edit N -R MaykMenchaca/ROBLOX-SISTEMA --add-assignee @me
"$GH" pr create -R MaykMenchaca/ROBLOX-SISTEMA --draft --base main --head <rama> --title "<título>" --body-file <archivo>
"$GH" pr ready <PR> -R MaykMenchaca/ROBLOX-SISTEMA
"$GH" pr list -R MaykMenchaca/ROBLOX-SISTEMA --state open
```

## `siguiente [área]`
1. `bash scripts/tablero/estado.sh` y filtra la fase actual: Status "Por hacer", sin dependencias abiertas, sin responsable.
2. Descarta las que tengan **Decisión pendiente** sin entrada en `docs/DECISIONES.md`.
3. Filtra por el área de la persona: la tabla de roles de `docs/PLAN.md` relaciona su usuario de GitHub (`"$GH" api user --jq .login`) con su área. Si no está, pregunta su área.
4. Ordena por semana de inicio y muestra 1 recomendada + 2 alternativas con su objetivo en una línea.
