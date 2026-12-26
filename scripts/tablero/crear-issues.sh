#!/usr/bin/env bash
# Crea o completa los issues de las subfases a partir de docs/plan/SUBFASES.md.
# Es idempotente: no borra ni reescribe cuerpos; solo crea lo que falta y
# completa título, etiquetas, milestone, tablero, Status inicial y dependencias.
#
# Uso:
#   bash scripts/tablero/crear-issues.sh                 → en seco (solo muestra qué haría)
#   bash scripts/tablero/crear-issues.sh --aplicar       → lo hace
#   bash scripts/tablero/crear-issues.sh --fase 3 [...]  → solo la fase 3
#   bash scripts/tablero/crear-issues.sh --mostrar 3.3   → en seco, muestra el cuerpo del issue 3.3
source "$(dirname "$0")/_comun.sh"

APLICAR=0
SOLO_FASE=""
MOSTRAR=""
while [ $# -gt 0 ]; do
  case "$1" in
    --aplicar) APLICAR=1; shift ;;
    --fase) SOLO_FASE="$2"; shift 2 ;;
    --mostrar) MOSTRAR="$2"; shift 2 ;;
    *) echo "Opción desconocida: $1" >&2; exit 1 ;;
  esac
done

resolver_gh
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# ---------------------------------------------------------------------------
# 1. Leer SUBFASES.md → índice TSV + un archivo de cuerpo por subfase
# ---------------------------------------------------------------------------
awk -v dir="$TMP" '
  function vaciar() {
    if (id != "") {
      printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n",
        id, titulo, f["Fase"], f["Tipo"], f["Etiquetas"], f["Área"], f["Semanas"],
        f["Depende de"], f["Decisión pendiente"], f["Agentes"], f["Skills"], f["Issue"] >> (dir "/indice.tsv")
      close(dir "/cuerpo-" id ".md")
    }
    id = ""; titulo = ""; en_cuerpo = 0; delete f
  }
  /^### [0-9]+\.[0-9]+ · / {
    vaciar()
    id = $2
    titulo = $0; sub(/^### [0-9]+\.[0-9]+ · /, "", titulo)
    next
  }
  id == "" { next }
  /^## / || /^---[[:space:]]*$/ { vaciar(); next }
  !en_cuerpo && /^- \*\*[^*]+:\*\*/ {
    linea = $0
    sub(/^- \*\*/, "", linea)
    clave = linea; sub(/:\*\*.*$/, "", clave)
    valor = linea; sub(/^[^*]*:\*\* ?/, "", valor)
    f[clave] = valor
    if (clave == "Issue") en_cuerpo = 1
    next
  }
  en_cuerpo { print >> (dir "/cuerpo-" id ".md") }
  END { vaciar() }
' "$SUBFASES"

TOTAL="$(wc -l < "$TMP/indice.tsv" | tr -d ' ')"
echo "Subfases leídas de docs/plan/SUBFASES.md: $TOTAL"

# ---------------------------------------------------------------------------
# 2. Foto de los issues existentes: número, título, marca <!-- subfase:X.Y -->
# ---------------------------------------------------------------------------
"$GH" issue list -R "$R" --state all --limit 1000 --json number,title,body \
  --jq '.[] | [ .number, .title, ([(.body // "") | scan("<!-- subfase:([0-9]+\\.[0-9]+) -->")] | (.[0][0] // "")) ] | @tsv' \
  > "$TMP/existentes.tsv"

# Foto única del tablero: número de issue → item (una sola consulta)
"$GH" project item-list "$PROJECT_NUMBER" --owner "$OWNER" --format json --limit 1000 \
  --jq '.items[] | select(.content.type == "Issue") | [.content.number, .id] | @tsv' > "$TMP/items.tsv"

buscar_issue() {   # id, campo Issue → número o vacío
  local id="$1" campo="$2" n
  n="$(printf '%s' "$campo" | grep -o '[0-9]\+' | head -n1 || true)"
  if [ -n "$n" ]; then echo "$n"; return; fi
  n="$(awk -F'\t' -v id="$id" '$3 "" == id "" { print $1; exit }' "$TMP/existentes.tsv")"
  if [ -n "$n" ]; then echo "$n"; return; fi
  awk -F'\t' -v pre="[$id] " 'index($2, pre) == 1 { print $1; exit }' "$TMP/existentes.tsv"
}

# Etiquetas que deben existir
asegurar_etiquetas() {
  "$GH" label list -R "$R" --limit 200 --json name --jq '.[].name' > "$TMP/etiquetas.txt"
  local nombre color desc
  while IFS='|' read -r nombre color desc; do
    if ! grep -qx "$nombre" "$TMP/etiquetas.txt"; then
      if [ "$APLICAR" = 1 ]; then
        "$GH" label create "$nombre" -R "$R" --color "$color" --description "$desc" >/dev/null
        echo "  etiqueta creada: $nombre"
      else
        echo "  crearía la etiqueta: $nombre"
      fi
    fi
  done <<'EOF'
aprender|0E8A16|Lecciones y ejercicios para el equipo
entorno|BFD4F2|Herramientas, configuración y lugares de Roblox
EOF
}

echo
echo "== Etiquetas =="
asegurar_etiquetas

# ---------------------------------------------------------------------------
# 3. Primera pasada: crear o completar cada issue
# ---------------------------------------------------------------------------
echo
echo "== Issues =="
: > "$TMP/mapa.tsv"
creados=0; actualizados=0; sin_cambios=0

while IFS=$'\t' read -r id titulo fase tipo etiquetas area semanas depende decision agentes skills campo_issue <&3; do
  if [ -n "$SOLO_FASE" ] && [ "$fase" != "$SOLO_FASE" ]; then
    n="$(buscar_issue "$id" "$campo_issue")"
    [ -n "$n" ] && printf '%s\t%s\n' "$id" "$n" >> "$TMP/mapa.tsv"
    continue
  fi
  ms="${MILESTONE[$fase]}"
  titulo_issue="[$id] $titulo"
  args_etiquetas=()
  IFS=',' read -ra lista <<< "$etiquetas"
  for e in "${lista[@]}"; do e="$(echo "$e" | sed 's/^ *//;s/ *$//')"; [ -n "$e" ] && args_etiquetas+=(--label "$e"); done

  n="$(buscar_issue "$id" "$campo_issue")"

  if [ -z "$n" ]; then
    # Cuerpo del issue nuevo
    {
      echo "<!-- subfase:$id -->"
      echo "> **Subfase $id** · $ms · $semanas · fuente: https://github.com/$R/blob/main/docs/plan/SUBFASES.md"
      echo
      cat "$TMP/cuerpo-$id.md"
      echo
      echo "## Ficha"
      echo "- **Tipo:** $tipo"
      echo "- **Área:** $area · **Persona:** se asigna en la llamada (una sola)"
      echo "- **Depende de:** $depende (ver \"Blocked by\" en este issue)"
      echo "- **Decisión pendiente:** $decision (ver docs/DECISIONES.md)"
      echo
      echo "## Cómo trabajarla con Claude"
      echo "\`/orquestador tarea #<número de este issue>\` · **Agentes:** $agentes · **Skills:** $skills"
    } > "$TMP/issue-$id.md"

    if [ "$APLICAR" = 1 ]; then
      url="$("$GH" issue create -R "$R" --title "$titulo_issue" --body-file "$TMP/issue-$id.md" \
        --milestone "$ms" "${args_etiquetas[@]}" --project "$PROJECT_TITLE")"
      n="${url##*/}"
      poner_status "$n" por-hacer
      echo "  + $id → #$n creado"
      sleep 1
    else
      echo "  + $id → crearía \"$titulo_issue\" ($ms; ${etiquetas})"
      if [ "$MOSTRAR" = "$id" ]; then
        echo "------ cuerpo de $id ------"; cat "$TMP/issue-$id.md"; echo "---------------------------"
      fi
      n="(nuevo)"
    fi
    creados=$((creados + 1))
  else
    # Completar sin tocar el cuerpo
    cambios=()
    titulo_actual="$(awk -F'\t' -v n="$n" '$1 == n { print $2; exit }' "$TMP/existentes.tsv")"
    [ "$titulo_actual" != "$titulo_issue" ] && cambios+=("título")
    en_tablero="$(awk -F'\t' -v n="$n" '$1 == n { print "si"; exit }' "$TMP/items.tsv")"
    [ -z "$en_tablero" ] && cambios+=("tablero")
    if [ "$APLICAR" = 1 ] && [ ${#cambios[@]} -gt 0 ]; then
      # Solo se toca el issue si algo falta (ahorra llamadas a la API)
      "$GH" issue edit "$n" -R "$R" --title "$titulo_issue" --milestone "$ms" "${args_etiquetas[@]/--label/--add-label}" >/dev/null
      [ -z "$en_tablero" ] && poner_status "$n" por-hacer
    fi
    if [ ${#cambios[@]} -gt 0 ]; then
      echo "  ~ $id → #$n actualizado (${cambios[*]})"
      actualizados=$((actualizados + 1))
    else
      echo "  = $id → #$n ya existía"
      sin_cambios=$((sin_cambios + 1))
    fi
  fi
  printf '%s\t%s\n' "$id" "$n" >> "$TMP/mapa.tsv"
done 3< "$TMP/indice.tsv"

# ---------------------------------------------------------------------------
# 4. Segunda pasada: dependencias ("Blocked by")
# ---------------------------------------------------------------------------
echo
echo "== Dependencias =="
# bloqueos actuales (abiertos y cerrados) por issue
"$GH" api graphql --paginate -f query='
query($endCursor: String) {
  repository(owner: "MaykMenchaca", name: "ROBLOX-SISTEMA") {
    issues(first: 100, after: $endCursor, states: [OPEN, CLOSED]) {
      pageInfo { hasNextPage endCursor }
      nodes { number blockedBy(first: 30) { nodes { number } } }
    }
  }
}' --jq '.data.repository.issues.nodes[] | [.number, ([.blockedBy.nodes[].number | tostring] | join(","))] | @tsv' > "$TMP/bloqueos.tsv"

deps_nuevas=0
while IFS=$'\t' read -r id titulo fase tipo etiquetas area semanas depende decision agentes skills campo_issue <&3; do
  if [ -n "$SOLO_FASE" ] && [ "$fase" != "$SOLO_FASE" ]; then continue; fi
  n="$(awk -F'\t' -v id="$id" '$1 "" == id "" { print $2; exit }' "$TMP/mapa.tsv")"
  [ -z "$n" ] && continue
  for dep in $(printf '%s' "$depende" | grep -o '[0-9]\+\.[0-9]\+' || true); do
    m="$(awk -F'\t' -v id="$dep" '$1 "" == id "" { print $2; exit }' "$TMP/mapa.tsv")"
    if [ -z "$m" ] || [ "$m" = "(nuevo)" ] || [ "$n" = "(nuevo)" ]; then
      echo "  · $id ← $dep (se enlaza al aplicar)"
      continue
    fi
    ya="$(awk -F'\t' -v n="$n" '$1 == n { print $2; exit }' "$TMP/bloqueos.tsv")"
    if printf ',%s,' "$ya" | grep -q ",$m,"; then continue; fi
    if [ "$APLICAR" = 1 ]; then
      "$GH" issue edit "$n" -R "$R" --add-blocked-by "$m" >/dev/null
      echo "  + #$n ($id) bloqueado por #$m ($dep)"; sleep 1
    else
      echo "  + #$n ($id) quedaría bloqueado por #$m ($dep)"
    fi
    deps_nuevas=$((deps_nuevas + 1))
  done
done 3< "$TMP/indice.tsv"

# ---------------------------------------------------------------------------
# 5. Resumen
# ---------------------------------------------------------------------------
echo
if [ "$APLICAR" = 1 ]; then
  echo "Listo: $creados creados · $actualizados actualizados · $sin_cambios sin cambios · $deps_nuevas dependencias nuevas"
else
  echo "En seco: crearía $creados · actualizaría $actualizados · sin cambios $sin_cambios · dependencias nuevas $deps_nuevas"
  echo "Para hacerlo: bash scripts/tablero/crear-issues.sh --aplicar${SOLO_FASE:+ --fase $SOLO_FASE}"
fi
echo
echo "Subfase → issue:"
awk -F'\t' '{ printf "  %s → #%s\n", $1, $2 }' "$TMP/mapa.tsv" | sed 's/#(nuevo)/(nuevo)/'
