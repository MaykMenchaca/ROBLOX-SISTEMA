# ROBLOX-SISTEMA — "El Zombie"

Juego de Roblox de **persecución por rondas**: un zombie empieza persiguiendo a todos y cada persona que atrapa se vuelve zombie… pero mientras te tiene agarrado, **otro jugador puede llegar a rescatarte**. Basado en el juego que inventamos en el recreo de la primaria.

- 🎮 Qué juego hacemos: [docs/CONCEPTO.md](docs/CONCEPTO.md)
- 🗺️ Plan por fases: [docs/PLAN.md](docs/PLAN.md)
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
4. Las **skills de diseño** (`.claude/skills/`) se cargan solas, sin instalar nada.

> Si los plugins no aparecen, escribe en Claude: `/plugin` y búscalos por nombre.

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
├── CLAUDE.md              # Reglas compartidas para Claude
├── CONTRIBUTING.md        # Flujo de trabajo en equipo
├── CHANGELOG.md           # Historial de cambios
├── .claude/
│   ├── settings.json      # Plugins del proyecto
│   └── skills/            # Skills de diseño (roblox-brain, MIT)
├── .mcp.json              # Conexión con Roblox Studio
├── .github/               # Plantillas de issues y pull requests
└── docs/
    ├── CONCEPTO.md        # El juego
    ├── PLAN.md            # Fases y roles
    ├── DECISIONES.md      # Decisiones tomadas
    ├── IDEAS.md           # Ideas por evaluar
    └── PREGUNTAS.md       # Investigación pendiente
```

El código del juego (`src/`) se agregará en la **Fase 1** con Rojo.

## Créditos de terceros

- Skills de diseño en `.claude/skills/` copiadas de [TabooHarmony/roblox-brain](https://github.com/TabooHarmony/roblox-brain) (licencia MIT). Ver `.claude/skills/THIRD_PARTY.md`.
