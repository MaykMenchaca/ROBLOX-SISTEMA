#!/usr/bin/env bash
# Datos y funciones compartidas por los scripts del tablero de "Atrapa al Humano".
# Se carga con: source "$(dirname "$0")/_comun.sh"
set -euo pipefail

R="MaykMenchaca/ROBLOX-SISTEMA"
OWNER="MaykMenchaca"
PROJECT_NUMBER=1
PROJECT_TITLE="Atrapa al Humano — Tablero"
# IDs del tablero (si alguien recrea el tablero, actualízalos aquí y en
# .claude/skills/orquestador/references/tablero.md)
PROJECT_ID="PVT_kwHOCtYikM4BtyLa"
STATUS_FIELD_ID="PVTSSF_lAHOCtYikM4BtyLazhr54BQ"

declare -A STATUS_OPCION=(
  [por-hacer]="c45c8051"
  [en-curso]="3835a986"
  [en-revision]="55e22fc5"
  [hecho]="f5f3382b"
)
declare -A STATUS_NOMBRE=(
  [por-hacer]="Por hacer"
  [en-curso]="En curso"
  [en-revision]="En revisión"
  [hecho]="Hecho"
)
declare -A MILESTONE=(
  [0]="Fase 0 — Arranque"
  [1]="Fase 1 — Aprender y entorno"
  [2]="Fase 2 — Prototipo gris"
  [3]="Fase 3 — Agarre y rescate"
  [4]="Fase 4 — Contenido y progresión"
  [5]="Fase 5 — Pulido y beta"
  [6]="Fase 6 — Lanzamiento"
  [7]="Fase 7 — Live ops"
)

RAIZ="$(git rev-parse --show-toplevel)"
SUBFASES="$RAIZ/docs/plan/SUBFASES.md"
PLAN="$RAIZ/docs/PLAN.md"

# Encuentra gh aunque no esté en el PATH de esta sesión.
resolver_gh() {
  if command -v gh >/dev/null 2>&1; then
    GH="gh"
  elif [ -x "/c/Program Files/GitHub CLI/gh.exe" ]; then
    GH="/c/Program Files/GitHub CLI/gh.exe"
  else
    echo "No encuentro 'gh' (GitHub CLI). Instálalo y ejecuta: gh auth login --scopes project" >&2
    exit 1
  fi
  if ! "$GH" auth status >/dev/null 2>&1; then
    echo "'gh' no tiene sesión iniciada. Ejecuta: gh auth login --scopes project" >&2
    exit 1
  fi
}

# Fase actual según docs/PLAN.md ("Fase actual: N").
fase_actual() {
  grep -o -m1 'Fase actual: [0-9]\+' "$PLAN" | grep -o '[0-9]\+' || echo 0
}

# Devuelve el ID del item del tablero para el issue N (vacío si no está).
item_de_issue() {
  local n="$1"
  "$GH" project item-list "$PROJECT_NUMBER" --owner "$OWNER" --format json --limit 1000 \
    --jq ".items[] | select(.content.type == \"Issue\" and .content.number == $n) | .id" | head -n1
}

# Agrega el issue N al tablero si hace falta y devuelve el ID del item.
asegurar_item() {
  # item-add es idempotente: si el issue ya está en el tablero, devuelve su item.
  # Es mucho más barato que listar todo el tablero (límite de la API de GitHub).
  local n="$1"
  "$GH" project item-add "$PROJECT_NUMBER" --owner "$OWNER" \
    --url "https://github.com/$R/issues/$n" --format json --jq '.id'
}

# Cambia el Status del issue N. Uso: poner_status N en-curso
poner_status() {
  local n="$1" estado="$2" item opcion
  opcion="${STATUS_OPCION[$estado]:-}"
  if [ -z "$opcion" ]; then
    echo "Estado desconocido: '$estado' (usa: por-hacer, en-curso, en-revision, hecho)" >&2
    return 1
  fi
  item="$(asegurar_item "$n")"
  "$GH" project item-edit --id "$item" --project-id "$PROJECT_ID" \
    --field-id "$STATUS_FIELD_ID" --single-select-option-id "$opcion" >/dev/null
}

# Todos los issues del repo en TSV:
# número, estado, milestone, responsables, bloqueado-por (abiertos), Status, título
listar_issues() {
  "$GH" api graphql --paginate -f query='
query($endCursor: String) {
  repository(owner: "MaykMenchaca", name: "ROBLOX-SISTEMA") {
    issues(first: 100, after: $endCursor, states: [OPEN, CLOSED], orderBy: {field: CREATED_AT, direction: ASC}) {
      pageInfo { hasNextPage endCursor }
      nodes {
        number title state
        milestone { title }
        assignees(first: 5) { nodes { login } }
        blockedBy(first: 20) { nodes { number state } }
        projectItems(first: 5) {
          nodes {
            project { title }
            fieldValueByName(name: "Status") { ... on ProjectV2ItemFieldSingleSelectValue { name } }
          }
        }
      }
    }
  }
}' --jq '.data.repository.issues.nodes[]
  | [ .number,
      .state,
      (.milestone.title // "-"),
      ([.assignees.nodes[].login] | join(",")),
      ([.blockedBy.nodes[] | select(.state == "OPEN") | .number | tostring] | join(",")),
      ([.projectItems.nodes[] | select(.project.title == "'"$PROJECT_TITLE"'") | (.fieldValueByName.name // "-")] | (.[0] // "(fuera del tablero)")),
      .title ]
  | @tsv'
}
