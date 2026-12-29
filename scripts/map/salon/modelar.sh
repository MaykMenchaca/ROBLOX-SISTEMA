#!/usr/bin/env bash
# Dibuja la muestra del Salón Gigante en Blender (4 procesos a la vez) y deja las mallas en build/salon/mallas.
# Uso, desde la raíz del repo: bash scripts/map/salon/modelar.sh v1
# Sin sombras (un proceso): RAPIDO=1 bash … v1    Solo fotos: FOTO=todas bash … v1  (CHOQUES=1 enseña lo que choca)
# Necesita modelos-3d/plaza/ con fredoka.ttf.
set -euo pipefail
cd "$(dirname "$0")/../../.."
BLENDER="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
export PYTHONIOENCODING=utf-8
mkdir -p build/salon/mallas
correr() { "$BLENDER" -b --python-exit-code 1 --python scripts/map/salon/escena.py -- "$1" 2>&1 | grep -E "rror|File \"|line|modelado|mallas|foto" | grep -v render | tail -20; }
if [ -n "${FOTO:-}" ]; then correr "$1"; exit; fi
rm -f build/salon/mallas/*.mesh build/salon/manifiesto*.json
if [ -n "${RAPIDO:-}" ]; then correr "$1"
else
  for p in 0 1 2 3; do (PARTE=$p/4 correr "$1") & done
  wait
fi
ls build/salon/mallas | wc -l
