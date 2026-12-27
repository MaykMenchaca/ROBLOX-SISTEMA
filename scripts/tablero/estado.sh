#!/usr/bin/env bash
# Resumen del tablero de "Atrapa al Humano" (solo lectura).
# Uso:
#   bash scripts/tablero/estado.sh            → fase actual (según docs/PLAN.md)
#   bash scripts/tablero/estado.sh --fase N   → fase N
#   bash scripts/tablero/estado.sh --issue N  → un issue
source "$(dirname "$0")/_comun.sh"
resolver_gh

MODO="fase"
FASE="$(fase_actual)"
ISSUE=""
while [ $# -gt 0 ]; do
  case "$1" in
    --fase) FASE="$2"; shift 2 ;;
    --issue) MODO="issue"; ISSUE="${2#\#}"; shift 2 ;;
    *) echo "Opción desconocida: $1" >&2; exit 1 ;;
  esac
done

DATOS="$(listar_issues)"

if [ "$MODO" = "issue" ]; then
  SALIDA="$(printf '%s\n' "$DATOS" | awk -F'\t' -v n="$ISSUE" '
    $1 == n {
      print "#" $1 " · " $7
      print "  Estado: " $2 " · Status: " $6 " · Milestone: " $3
      print "  Responsable(s): " (($4 != "") ? $4 : "nadie")
      if ($5 != "") { b = $5; gsub(/,/, ", #", b); print "  BLOQUEADO por issues abiertos: #" b }
      else print "  Sin dependencias abiertas"
    }')"
  if [ -z "$SALIDA" ]; then echo "No existe el issue #$ISSUE" >&2; exit 1; fi
  echo "$SALIDA"
  exit 0
fi

MS="${MILESTONE[$FASE]:-}"
if [ -z "$MS" ]; then echo "Fase desconocida: $FASE" >&2; exit 1; fi

echo "== $MS (fase actual en PLAN.md: $(fase_actual)) =="
printf '%s\n' "$DATOS" | awk -F'\t' -v ms="$MS" '
  $3 == ms {
    total++; cuenta[$6]++
    marca = ($2 == "CLOSED") ? "✔" : (($5 != "") ? "⛔" : "·")
    bloq = ($5 != "") ? "  (bloqueado por #" $5 ")" : ""
    resp = ($4 != "") ? "  @" $4 : ""
    printf "  %s #%-4s %-14s %s%s%s\n", marca, $1, "[" $6 "]", $7, resp, bloq
    if ($2 == "CLOSED" && $6 != "Hecho") aviso = aviso "  ! #" $1 " está cerrado pero su Status es \"" $6 "\" → bash scripts/tablero/mover.sh " $1 " hecho\n"
  }
  END {
    printf "\nTotal: %d issues", total
    for (s in cuenta) printf " · %s: %d", s, cuenta[s]
    printf "\n"
    if (aviso != "") printf "\nPara corregir:\n%s", aviso
  }'

echo
echo "== Pull requests abiertos =="
"$GH" pr list -R "$R" --state open --json number,title,isDraft,headRefName \
  --jq '.[] | "  #\(.number) \(if .isDraft then "[borrador] " else "" end)\(.title)  (\(.headRefName))"' || true

echo
echo "== Decisiones pendientes (docs/DECISIONES.md) =="
awk '/^## Pendientes de decidir/{p=1; next} /^## /{p=0} p && /^- \[ \]/' "$RAIZ/docs/DECISIONES.md" | sed 's/^/  /'

if [ -d "$RAIZ/.superpowers/orquestador" ]; then
  echo
  echo "== Ledgers en curso (.superpowers/orquestador) =="
  for f in "$RAIZ"/.superpowers/orquestador/issue-*.md; do
    [ -e "$f" ] || continue
    etapa="$(grep -m1 -o 'Etapa:\*\* [^ ]*' "$f" | sed 's/Etapa:\*\* //')"
    echo "  $(basename "$f" .md): ${etapa:-?}"
  done
fi
