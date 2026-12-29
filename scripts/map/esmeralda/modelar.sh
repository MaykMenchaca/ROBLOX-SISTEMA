#!/usr/bin/env bash
# Dibuja Planeta Esmeralda en Blender (3 procesos) y deja las mallas en build/esmeralda.
# Uso, desde la raíz del repo: bash scripts/map/esmeralda/modelar.sh e1
# RAPIDO=1 lo hace en un solo proceso y sin sombras, para mirar la forma.
set -euo pipefail
cd "$(dirname "$0")/../../.."
BLENDER="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
export PYTHONIOENCODING=utf-8 VER="${1:-e1}"
mkdir -p build/esmeralda/mallas; rm -f build/esmeralda/mallas/*.mesh build/esmeralda/manifiesto*.json
correr() { "$BLENDER" -b --python-exit-code 1 --python scripts/map/esmeralda/escena.py 2>&1 | { grep -E "rror|File \"|line|modelado|sombras|TOTAL" || true; } | tail -12; }
if [ -n "${RAPIDO:-}" ]; then correr
else
  for p in 0 1 2; do (export PARTE=$p/3; correr) & done
  wait
fi
ls build/esmeralda/mallas | wc -l
