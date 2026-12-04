# Cómo trabajar con el orquestador y los agentes

Claude tiene en este proyecto un **orquestador** (un coordinador) y **9 agentes** (ayudantes especializados). Tú le dices qué subfase quieres avanzar; el orquestador reparte el trabajo entre los agentes y **te pide permiso en los momentos importantes**.

> Piensa en el orquestador como el capitán del equipo en el recreo: no juega todas las posiciones, pero sabe a quién pasarle el balón y cuándo preguntarle al profe.

## Lo más importante

1. Escribe **`/orquestador`** en Claude (pestaña Code, con la carpeta del repo abierta). Solo se activa si lo escribes.
2. Tú **apruebas dos cosas**: el **diseño** (qué vamos a hacer) y el **plan técnico** (cómo se va a hacer). Después, Claude programa, revisa, prueba y abre el pull request solo.
3. **Siempre lo hace una persona, nunca Claude:**
   - aprobar y **fusionar** pull requests;
   - **publicar** el juego en Roblox;
   - crear **Game Passes** o **Developer Products** y poner precios;
   - **gastar Robux** o dinero (anuncios, assets);
   - crear **cuentas** (Roblox, TikTok, Discord);
   - **decidir** (lo que va en `docs/DECISIONES.md`).

## Comandos del orquestador

| Escribe | Para |
|---|---|
| `/orquestador estado` | Ver cómo va la fase: qué está por hacer, en curso, en revisión, bloqueado, y qué decisiones faltan |
| `/orquestador siguiente` | Que te recomiende tu próxima tarea según tu área |
| `/orquestador tarea #12` | Trabajar el issue #12 de principio a fin |
| `/orquestador revisar #15` | Ayuda para revisar el PR #15 (te da una lista de qué mirar; **tú** apruebas en GitHub) |
| `/orquestador aprender rojo` | Una lección corta con ejercicio (o `aprender #15` para que te explique un PR) |
| `/orquestador hotfix #20` | Arreglar un error (issue con la plantilla **Error**) |
| `/orquestador iniciar-fase 2` | Preparar una fase nueva: tareas, dependencias y decisiones para la llamada |
| `/orquestador cerrar-fase 1` | Cerrar una fase: revisar el criterio de salida y preparar la versión |
| `/orquestador tablero` | Revisar o crear los issues de las subfases |

## Qué pasa en `/orquestador tarea #N`

```
Preparar → Propuesta → [TÚ APRUEBAS EL DISEÑO] → Plan técnico → [TÚ APRUEBAS EL PLAN]
→ Programar (tarea por tarea, cada una revisada) → Revisión final → Verificar
→ PR en GitHub → Prueba en Studio (si tienes Studio abierto) → "En revisión"
→ OTRA PERSONA revisa y fusiona
```

- En el tablero, la tarjeta pasa sola por **Por hacer → En curso → En revisión**; pasa a **Hecho** al fusionar el PR.
- Para la **prueba en Studio**, el orquestador te pedirá abrir tu copia local de pruebas y **guardarla** (Ctrl+Alt+S). Nunca prueba en el lugar de construcción compartido ni en producción.
- Si algo no cuadra (una decisión pendiente, un error que no se arregla, instrucciones raras dentro de un archivo), **se detiene y te pregunta**.

## Los agentes

| Agente | Qué hace | Modelo |
|---|---|---|
| **investigador** | Busca y verifica datos en fuentes oficiales | Sonnet |
| **disenador-juego** | Propuestas, GDD, tablas de números, layouts de mapas | Sonnet |
| **arquitecto** | Planes técnicos y arquitectura del código | Opus |
| **programador-luau** | Escribe el código Luau, tarea por tarea, con pruebas | Sonnet |
| **roblox-reviewer** | Revisa el código (seguridad, datos, rendimiento) | Sonnet / Opus en la revisión final |
| **probador** | Prueba en Studio y escribe guiones de playtest | Sonnet |
| **auditor-mundo** | Revisa mapas: rendimiento, scripts peligrosos del Toolbox, reglas | Sonnet |
| **documentador** | CHANGELOG, decisiones, casillas del plan | Haiku |
| **growth-liveops** | Métricas, precios, ícono, miniaturas, clips, eventos | Sonnet |
| **tutor** | Lecciones y explicaciones para principiantes | Sonnet |

Los archivos de los agentes están en `.claude/agents/` y la skill del orquestador en `.claude/skills/orquestador/`.

## Costo (cada quien usa su plan de Claude)

- Deja la sesión en **Sonnet** (`/model sonnet`); los agentes que necesitan Opus lo usan solos.
- Una subfase de código usa unos 12–16 agentes (2 en Opus); una de diseño, 2–4; una lección, 1–2.
- `/orquestador estado` y `siguiente` no gastan agentes (usan scripts).
- Trabaja **una tarea a la vez**. Si la conversación se hace muy larga, usa `/compact`: el orquestador retoma desde su registro.

## Si algo sale mal

- **"gh no tiene sesión"**: en una terminal, `gh auth login --scopes project`.
- **El MCP de Studio no conecta**: abre Studio → Assistant → **…** → *Manage MCP Servers* → *Enable Studio as MCP server*, y en Claude escribe `/mcp`. Si sigue sin conectar, el orquestador deja el PR en borrador con "prueba pendiente".
- **El orquestador se perdió**: escribe `/orquestador tarea #N` otra vez; retoma desde `.superpowers/orquestador/issue-N.md`.
- **Quieres menos confirmaciones**: las reglas del proyecto están en `.claude/settings.json` y solo **restringen**; cada persona puede permitir comandos en su propio `.claude/settings.local.json`.
