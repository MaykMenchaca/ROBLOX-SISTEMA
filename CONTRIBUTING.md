# Cómo colaboramos

Reglas simples para que 2 o 3 personas trabajen en el mismo juego sin pisarse y sin perder cambios. Claude las conoce (están en `CLAUDE.md`), así que puedes pedirle que te guíe en cada paso.

## 1. Organización de tareas

- Todo el trabajo vive en el **tablero de GitHub Projects** del repositorio (columnas: *Por hacer → En curso → En revisión → Hecho*).
- Cada tarea es un **Issue** con **una sola persona responsable**, una **fase** (milestone) y una etiqueta de área: `código`, `mapa`, `arte`, `ui`, `sonido`, `diseño`, `marketing`, `docs`.
- Las ideas nuevas **no se implementan directamente**: van a [docs/IDEAS.md](docs/IDEAS.md) o a un Issue con la plantilla **Idea**, y se deciden en la llamada semanal.

## 2. Flujo de Git (GitHub Flow)

`main` siempre debe funcionar. Nadie trabaja directo en `main`.

```powershell
# 1. Actualiza tu copia
git switch main
git pull

# 2. Crea una rama para tu tarea
git switch -c feat/barra-de-agarre

# 3. Trabaja y guarda cambios pequeños y frecuentes
git add .
git commit -m "feat: agregar barra de agarre"

# 4. Sube tu rama
git push -u origin feat/barra-de-agarre
```

5. En GitHub, abre un **Pull Request** hacia `main` y llena la plantilla.
6. **Otra persona del equipo lo revisa** y lo aprueba (o pide cambios).
7. Quien abrió el PR lo fusiona (*Squash and merge*) y borra la rama.

### Nombres de rama

| Prefijo | Para | Ejemplo |
|---|---|---|
| `feat/` | Algo nuevo del juego | `feat/modo-estampida` |
| `fix/` | Arreglar un error | `fix/rescate-sin-aturdir` |
| `art/` | Modelos, texturas, skins, mapas exportados | `art/skin-zombie-payaso` |
| `docs/` | Documentación | `docs/plan-fase-2` |
| `chore/` | Configuración y herramientas | `chore/configurar-rojo` |

## 3. Mensajes de commit (Conventional Commits)

Formato: `tipo: descripción corta en español, en minúsculas`

| Tipo | Cuándo |
|---|---|
| `feat` | Nueva función para el jugador |
| `fix` | Corrección de un error |
| `art` | Arte, modelos, sonidos |
| `docs` | Documentación |
| `refactor` | Reorganizar código sin cambiar lo que hace |
| `test` | Pruebas |
| `chore` | Configuración, herramientas, mantenimiento |

Ejemplos: `feat: agregar botón de rescate en móvil` · `fix: la barra de agarre no se reiniciaba` · `docs: agregar decisiones de la llamada del 30 de nov`

## 4. Registro de cambios

- Todo cambio que el jugador note se anota en [CHANGELOG.md](CHANGELOG.md) bajo **`## [Sin publicar]`**, en el mismo PR.
- Al cerrar cada fase se crea una **versión** (`v0.1.0`, `v0.2.0`, …) con su etiqueta en Git y sus notas.
- Las **decisiones** importantes (qué se hace y qué no) se registran en [docs/DECISIONES.md](docs/DECISIONES.md).

## 5. Revisión de pull requests

Quien revisa comprueba:
- [ ] Hace lo que dice el Issue, sin agregar cosas fuera del alcance.
- [ ] Lo probó en Studio (y, si aplica, con varios jugadores en *servidor local*).
- [ ] La lógica importante está en el **servidor** y valida lo que manda el cliente.
- [ ] El `CHANGELOG.md` está actualizado.

Tip: antes de pedir revisión, pídele a Claude `/code-review` (o el agente `roblox-reviewer`) para atrapar errores comunes.

## 6. Mapas y trabajo en Studio

Git no puede comparar archivos de mapas, así que:
- Los mapas se editan en Studio con **Team Create** (varias personas en el mismo lugar).
- **Antes de un cambio grande, guarda una versión** del lugar (*File → Save to Roblox* y revisa *Version History*).
- Anota los cambios de mapa en el `CHANGELOG.md` igual que el código.
- **Solo una persona publica** el lugar oficial; las pruebas se hacen en un **lugar de pruebas** aparte.

## 7. Qué NO subir a Git

Contraseñas, claves, archivos `.env`, videos y archivos de arte muy pesados (van en una carpeta compartida de Drive). El `.gitignore` ya bloquea los más comunes. **El repositorio es público**: tampoco correos, teléfonos ni datos personales.

## 8. Trabajar con el orquestador

Casi todo el trabajo se hace con Claude usando **`/orquestador`** (guía completa en [docs/AGENTES.md](docs/AGENTES.md)):

1. `/orquestador siguiente` te recomienda una subfase de tu área (cada subfase es un issue del tablero).
2. `/orquestador tarea #N` la trabaja: crea la rama, mueve la tarjeta a *En curso* y te pide aprobar el **diseño** y el **plan técnico**.
3. Después programa, revisa y prueba solo, y abre el **PR** con la plantilla (incluye una guía para quien revisa).
4. **Otra persona** revisa (puede usar `/orquestador revisar #PR`), aprueba y fusiona. Claude nunca fusiona ni publica.

Las reglas de ramas, commits, CHANGELOG y revisión de arriba siguen valiendo: el orquestador las aplica por ti.
