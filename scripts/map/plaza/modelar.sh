#!/usr/bin/env bash
# Dibuja la plaza en Blender (4 procesos a la vez) y deja las mallas en build/plaza/mallas.
# Uso, desde la raíz del repo: bash scripts/map/plaza/modelar.sh v1
# Necesita modelos-3d/plaza/ con fredoka.ttf y el paquete KayKit City Builder Bits (CC0).
set -euo pipefail
cd "$(dirname "$0")/../../.."
BLENDER="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
export PYTHONIOENCODING=utf-8
mkdir -p build/plaza/mallas; rm -f build/plaza/mallas/*.mesh build/plaza/manifiesto*.json
for p in 0 1 2 3; do
  (PARTE=$p/4 "$BLENDER" -b --python-exit-code 1 --python scripts/map/plaza/escena.py -- "$1" 2>&1 | grep -E "rror|File \"|line|sombras" | tail -8) &
done
wait
ls build/plaza/mallas | wc -l
