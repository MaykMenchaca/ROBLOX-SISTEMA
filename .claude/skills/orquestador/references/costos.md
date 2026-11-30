# Reglas para ahorrar (cada persona paga su plan de Claude)

1. **La sesión principal en Sonnet.** Opus solo lo usan el arquitecto (planes), la revisión final y la 3.ª ronda de arreglos de una tarea.
2. **Pasa siempre el `model` al despachar** (el `model` del despacho manda sobre el del archivo del agente; `roblox-dev:roblox-reviewer` no declara modelo y heredaría el de la sesión).
3. **Todo por archivos:** briefs y resultados en `.superpowers/orquestador/issue-N/`. Los agentes responden en ≤ 15 líneas. Nunca pegues el historial en un despacho.
4. **`estado`, `siguiente` y `tablero` usan solo scripts**, sin subagentes.
5. **Ruta corta** (`código-pequeño`) para cambios de ≤ 2 archivos sin remotes, datos ni compras.
6. **Una sola revisión final.** No sumes `/code-review` al pipeline; sus niveles `max` y `ultra` nunca, salvo que el equipo lo pida.
7. Los revisores **no vuelven a correr pruebas** (eso es la etapa 6).
8. Tareas pequeñas del mismo tipo (por ejemplo, 3 renglones de documentación) van en **un solo despacho**.
9. **Tutor en haiku** para guías de PRs con ≤ 200 líneas de diff.
10. **Una `tarea` a la vez por persona.** Si el contexto crece mucho, guarda el punto en el ledger y sugiere `/compact`.

**Gasto esperado:** unos 12–16 despachos por subfase de código (2 en opus), 2–4 por subfase de diseño, 1–2 por lección.
