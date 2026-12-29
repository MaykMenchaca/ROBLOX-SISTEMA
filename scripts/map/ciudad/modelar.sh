#!/usr/bin/env bash
# Dibuja el mapa Ciudad en Blender (3 procesos a la vez) y deja las mallas en build/ciudad/mallas.
# Uso, desde la raíz del repo: bash scripts/map/ciudad/modelar.sh v1
# Vuelta rápida sin sombras (un solo proceso): RAPIDO=1 bash scripts/map/ciudad/modelar.sh v1
# Necesita modelos-3d/plaza/ con fredoka.ttf y el paquete KayKit City Builder Bits (CC0).
set -euo pipefail
cd "$(dirname "$0")/../../.."
BLENDER="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
export PYTHONIOENCODING=utf-8
mkdir -p build/ciudad/mallas; rm -f build/ciudad/mallas/*.mesh build/ciudad/manifiesto*.json
correr() { "$BLENDER" -b --python-exit-code 1 --python scripts/map/ciudad/escena.py -- "$1" 2>&1 | grep -E "rror|File \"|line|sombras|modelado|mallas" | tail -12; }
if [ -n "${RAPIDO:-}" ]; then correr "$1"
else
  for p in 0 1 2; do (PARTE=$p/3 correr "$1") & done
  wait
fi
ls build/ciudad/mallas | wc -l
