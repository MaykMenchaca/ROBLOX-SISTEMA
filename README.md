# ROBLOX-SISTEMA — "Atrapa al Humano"

Juego de Roblox de **persecución por rondas**: un zombie empieza persiguiendo a todos y cada persona que atrapa se vuelve zombie… pero mientras te tiene agarrado, **otro jugador puede llegar a rescatarte**. Basado en el juego que inventamos en el recreo de la primaria.

- 🎮 Qué juego hacemos: [docs/CONCEPTO.md](docs/CONCEPTO.md)
- 🗺️ Plan por fases: [docs/PLAN.md](docs/PLAN.md) · 80 subfases: [docs/plan/SUBFASES.md](docs/plan/SUBFASES.md) · [tablero](https://github.com/users/MaykMenchaca/projects/1)
- 🤖 Trabajar con Claude (orquestador y agentes): [docs/AGENTES.md](docs/AGENTES.md) — empieza con `/orquestador estado`
- 🤝 Cómo colaborar (ramas, commits, PRs): [CONTRIBUTING.md](CONTRIBUTING.md)
- 💡 ¿Tienes una idea? Agrégala a [docs/IDEAS.md](docs/IDEAS.md) o abre un *Issue* con la plantilla **Idea**.

---

## Primeros pasos para el equipo

Sigue esto en orden. Tiempo estimado: 45–60 minutos.

### 1. Cuentas
- [ ] **GitHub**: crea una cuenta en <https://github.com> y pásale tu usuario a Mayk para que te agregue como colaborador del repositorio.
- [ ] **Roblox**: crea una cuenta en <https://www.roblox.com> y **verifica tu correo**.
- [ ] **Claude**: necesitas una cuenta de Claude con un plan que incluya **Claude Code** (revisa los planes en <https://claude.com/pricing>). Si por ahora no tienes, igual puedes colaborar en Studio, en mapas, pruebas e ideas.

### 2. Programas
- [ ] **Git**: <https://git-scm.com/download/win> (deja las opciones por defecto).
- [ ] **Roblox Studio**: se descarga desde <https://create.roblox.com> → *Start Creating*.
- [ ] **App de escritorio de Claude** (incluye Claude Code): <https://claude.com/download>.
- [ ] *(Opcional, Fase 1)* **VS Code**: <https://code.visualstudio.com>.

### 3. Descargar el repositorio
Abre PowerShell y ejecuta (puedes cambiar la carpeta):

```powershell
cd $HOME\Documents
git clone https://github.com/MaykMenchaca/ROBLOX-SISTEMA.git
```

### 4. Abrirlo con Claude
1. Abre la app de Claude → pestaña **Code** → elige la carpeta `ROBLOX-SISTEMA`.
2. Cuando pregunte si confías en la carpeta, di que **sí**.
3. Claude te ofrecerá instalar los **plugins del proyecto** (ya vienen configurados en `.claude/settings.json`). Acepta:
   - **Superpowers** — planes, lluvia de ideas, depuración y revisión.
   - **roblox-dev** — buenas prácticas de código Luau para Roblox.
   - **code-review** — revisión automática de cambios.
4. Las **skills de diseño**, la skill **`/orquestador`** y los **9 agentes** (`.claude/skills/` y `.claude/agents/`) se cargan solos, sin instalar nada.
5. Prueba: escribe `/orquestador estado`. Debe mostrarte la fase actual y las tareas del tablero. Guía completa en [docs/AGENTES.md](docs/AGENTES.md).

> Si los plugins no aparecen, escribe en Claude: `/plugin` y búscalos por nombre.
> Para usar el tablero desde Claude necesitas **GitHub CLI**: instálalo (`winget install --id GitHub.cli`) y en una terminal ejecuta `gh auth login --scopes project`.

### 5. Conectar Claude con Roblox Studio (cuando tengas Studio)
1. Abre Roblox Studio y cualquier lugar (un *Baseplate* sirve).
2. Abre **Assistant** → menú **…** → **Manage MCP Servers** → activa **Enable Studio as MCP server**.
3. El repo ya trae la conexión en `.mcp.json`. Reinicia la sesión de Claude y escribe `/mcp`: debe aparecer **Roblox_Studio** conectado.

> ⚠️ Claude podrá leer y modificar el lugar abierto en Studio. **Guarda una versión antes de cambios grandes.**
> 🍎 En Mac, la ruta del `.mcp.json` no aplica: usa *Quick connect* desde la configuración del Assistant de Studio.

### 6. Tu primera contribución
Agrega tu nombre a la tabla de roles de [docs/PLAN.md](docs/PLAN.md) siguiendo [CONTRIBUTING.md](CONTRIBUTING.md): crea una rama, haz el commit y abre un pull request. Puedes pedirle ayuda a Claude: *"ayúdame a hacer mi primera contribución siguiendo CONTRIBUTING.md"*.

---

## Estructura del repositorio

```text
ROBLOX-SISTEMA/
├── src/                   # EL CÓDIGO DEL JUEGO
│   ├── server/            #   lo que decide el servidor (Services/)
│   ├── client/            #   lo que ve cada jugador: botones, cámara, efectos (Controllers/)
│   └── shared/            #   reglas y números que usan los dos (Config.luau)
├── scripts/               # HERRAMIENTAS
│   ├── map/               #   arman los mapas y el lobby en Studio
│   ├── arte/              #   crean skins, cielos, efectos, sonidos y animaciones
│   ├── dev/               #   empacan el código para pasarlo a Studio
│   └── tablero/           #   mueven las tarjetas del tablero de GitHub
├── docs/                  # DOCUMENTOS
│   ├── CONCEPTO.md        #   qué juego hacemos
│   ├── GDD.md             #   las reglas y los números, con detalle
│   ├── PLAN.md            #   fases, roles, ritmo y metas
│   ├── plan/SUBFASES.md   #   las 80 subfases (de aquí salen los issues)
│   ├── DECISIONES.md      #   decisiones tomadas y pendientes
│   ├── IDEAS.md           #   ideas por evaluar
│   ├── ARQUITECTURA.md    #   cómo está organizado el código
│   ├── ENTORNO.md         #   programas, versiones y cómo pasar el código a Studio
│   ├── AGENTES.md         #   cómo trabajar con el orquestador
│   ├── SKINS.md           #   cómo hacer skins (y SKINS-DESDE-DIBUJO.md)
│   ├── PREGUNTAS.md       #   preguntas de investigación
│   ├── mapas/             #   una ficha por mapa
│   ├── pruebas/           #   guiones para probar el juego con personas
│   ├── aprendizaje/       #   lecciones para el equipo
│   ├── investigacion/     #   lo que se investigó, con fuentes
│   └── superpowers/       #   diseños aprobados (specs/) y planes en curso (plans/)
├── .claude/               # Agentes, skills y reglas de seguridad de Claude
├── .github/               # Plantillas de issues y pull requests
├── CLAUDE.md              # Reglas compartidas para Claude
├── CONTRIBUTING.md        # Flujo de trabajo en equipo
└── CHANGELOG.md           # Historial de cambios
```

Los demás archivos sueltos de la raíz (`default.project.json`, `wally.toml`, `selene.toml`…) son la configuración de los programas: tienen que estar ahí.

**Carpetas que solo existen en tu computadora** (no se suben a GitHub):

| Carpeta | Qué es | ¿Se puede borrar? |
|---|---|---|
| `Packages/` y `ServerPackages/` | Librerías que baja `wally install` | Sí, se vuelven a bajar |
| `build/` | Archivos que arma Rojo | Sí, lo de adentro |
| `modelos-3d/` | Modelos y dibujos de las skins | **No:** no hay otra copia |
| `.superpowers/` | Notas de trabajo de Claude | Mejor no: ahí recuerda qué falta |

## Créditos de terceros

- Skills de diseño en `.claude/skills/` copiadas de [TabooHarmony/roblox-brain](https://github.com/TabooHarmony/roblox-brain) (licencia MIT). Ver `.claude/skills/THIRD_PARTY.md`.
