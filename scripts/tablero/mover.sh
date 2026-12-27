#!/usr/bin/env bash
# Mueve la tarjeta de un issue en el tablero "Atrapa al Humano — Tablero".
# Uso: bash scripts/tablero/mover.sh <número de issue> por-hacer|en-curso|en-revision|hecho
source "$(dirname "$0")/_comun.sh"

if [ $# -ne 2 ]; then
  echo "Uso: bash scripts/tablero/mover.sh <número de issue> por-hacer|en-curso|en-revision|hecho" >&2
  exit 1
fi

N="${1#\#}"
ESTADO="$2"
resolver_gh
poner_status "$N" "$ESTADO"
echo "#$N → ${STATUS_NOMBRE[$ESTADO]}"
