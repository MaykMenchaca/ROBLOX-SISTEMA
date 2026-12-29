#!/usr/bin/env bash
# Dibuja el mapa Arcade (pinball gigante) en Blender (2 procesos a la vez) y deja las mallas en build/arcade/mallas.
# Uso, desde la raíz del repo: bash scripts/map/arcade/modelar.sh p1
# Vuelta rápida sin sombras (un solo proceso): RAPIDO=1 bash scripts/map/arcade/modelar.sh p1
# Necesita modelos-3d/plaza/fredoka.ttf.
set -euo pipefail
cd "$(dirname "$0")/../../.."
BLENDER="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
export PYTHONIOENCODING=utf-8
mkdir -p build/arcade/mallas; rm -f build/arcade/mallas/*.mesh build/arcade/manifiesto*.json
correr() { "$BLENDER" -b --python-exit-code 1 --python scripts/map/arcade/escena.py -- "$1" 2>&1 | grep -E "rror|File \"|line|sombras|modelado|mallas" | tail -12; }
if [ -n "${RAPIDO:-}" ]; then correr "$1"
else
  for p in 0 1; do (PARTE=$p/2 correr "$1") & done
  wait
fi
ls build/arcade/mallas | wc -l
