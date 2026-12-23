#!/usr/bin/env bash
# Pasos 2, 3 y 4 juntos: modela, pinta, saca las fotos y arma hoja.png.
# Uso: bash scripts/arte/skins/dibujo/revisar.sh <carpeta con personaje.json> [otro.glb para comparar]
# Si Blender está en otro lado: BLENDER=/ruta/a/blender bash …
set -euo pipefail
OUT="${1:?Falta la carpeta con personaje.json}"
OTRO="${2:-}"
AQUI="$(cd "$(dirname "$0")" && pwd)"
BLENDER="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
export PYTHONDONTWRITEBYTECODE=1 PYTHONUTF8=1
if command -v cygpath >/dev/null; then
  OUT="$(cygpath -m "$OUT")"
  AQUI="$(cygpath -m "$AQUI")"
  if [ -n "$OTRO" ]; then OTRO="$(cygpath -m "$OTRO")"; fi
fi
rm -f "$OUT"/fotos/*.png "$OUT/hoja.png" "$OUT/modelo.glb" # si algo falla, que no quede lo viejo
python "$AQUI/2_modelar.py" "$OUT"
REGISTRO="$OUT/fotos.log"
fotos() {
  "$BLENDER" -b --factory-startup --python-exit-code 1 --python "$AQUI/3_fotos.py" -- "$@" >>"$REGISTRO" 2>&1 ||
    { tail -20 "$REGISTRO"; exit 1; }
}
: >"$REGISTRO"
fotos "$OUT"
if [ -n "$OTRO" ]; then fotos "$OUT" "$OTRO"; fi
python "$AQUI/4_hoja.py" "$OUT"
