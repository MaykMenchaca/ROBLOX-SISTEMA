# Iniciar y cerrar fases

Milestones de GitHub (títulos exactos):

| Fase | Milestone | Versión al cerrar |
|---|---|---|
| 0 | Fase 0 — Arranque | — |
| 1 | Fase 1 — Aprender y entorno | v0.1.0 |
| 2 | Fase 2 — Prototipo gris | v0.2.0 |
| 3 | Fase 3 — Agarre y rescate | v0.3.0 |
| 4 | Fase 4 — Contenido y progresión | v0.4.0 |
| 5 | Fase 5 — Pulido y beta | v0.5.0 |
| 6 | Fase 6 — Lanzamiento | v1.0.0 |
| 7 | Fase 7 — Live ops | — |

## `iniciar-fase N`
1. **Salida de la fase N-1:** lee su criterio de salida en `docs/PLAN.md` y pregunta a la persona si se cumplió (con evidencia: PRs, resultados de playtest). Si no, PARA y lista lo que falta.
2. **Issues:** `bash scripts/tablero/crear-issues.sh --fase N` en seco; si falta alguno, muestra la lista y con un "sí" corre con `--aplicar`.
3. **Mapa de la fase:** tabla con cada subfase, área, semanas, dependencias y **decisiones pendientes** (de `docs/plan/SUBFASES.md` y `docs/DECISIONES.md`).
4. **Decisiones:** para cada decisión que bloquea la fase, ofrece preparar un **brief de decisión** (`plantillas/brief-decision.md`) con `disenador-juego` y, si hace falta, `investigador`, en paralelo. Los briefs van a `.superpowers/orquestador/fase-N/` para llevarlos a la llamada.
5. Sugiere a cada persona su primera subfase (`siguiente <área>`).
6. Si la persona lo pide, el documentador cambia "Fase actual" en `docs/PLAN.md` (PR `docs:`).

## `cerrar-fase N`
1. Comprueba con `bash scripts/tablero/estado.sh --fase N` que todos los issues de la fase estén cerrados (las subfases condicionales que se movieron a la Fase 7 cuentan como movidas, no abiertas).
2. Pide la **evidencia** del criterio de salida (por ejemplo, el resultado del playtest).
3. Despacha `documentador` (haiku) para:
   - mover `[Sin publicar]` del `CHANGELOG.md` a `## [0.N.0] - AAAA-MM-DD`;
   - marcar las casillas de la fase y poner "Fase actual" = N+1 en `docs/PLAN.md`;
   - registrar en `docs/DECISIONES.md` las decisiones que el equipo tomó en la llamada (solo las que la persona te diga).
4. Rama `docs/cerrar-fase-N`, commit, push y PR `docs: cerrar fase N (v0.N.0)`.
5. **Imprime** (no ejecutes) los comandos para la persona, para después de fusionar:
   ```bash
   git switch main && git pull
   git tag -a v0.N.0 -m "Fase N completa"
   git push origin v0.N.0
   gh api -X PATCH repos/MaykMenchaca/ROBLOX-SISTEMA/milestones/<número> -f state=closed
   ```
   (El número del milestone es N+1; confírmalo con `gh api repos/MaykMenchaca/ROBLOX-SISTEMA/milestones --jq '.[]|[.number,.title]'`.)
