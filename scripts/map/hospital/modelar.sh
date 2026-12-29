#!/usr/bin/env bash
# Dibuja el Hospital en Cuarentena (muestra: solo la entrada) en Blender (2 procesos a la vez) y deja las mallas en build/hospital/mallas.
# Uso, desde la raíz del repo: bash scripts/map/hospital/modelar.sh v1
# Sin sombras (un proceso): RAPIDO=1 bash … v1    Solo fotos: FOTO=todas bash … v1  (CHOQUES=1 enseña lo que choca)
# Necesita modelos-3d/plaza/ con fredoka.ttf.
set -euo pipefail
cd "$(dirname "$0")/../../.."
BLENDER="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
export PYTHONIOENCODING=utf-8
mkdir -p build/hospital/mallas
correr() { "$BLENDER" -b --python-exit-code 1 --python scripts/map/hospital/escena.py -- "$1" 2>&1 | grep -E "rror|File \"|line|modelado|mallas|foto" | tail -20; }
if [ -n "${FOTO:-}" ]; then correr "$1"; exit; fi
rm -f build/hospital/mallas/*.mesh build/hospital/manifiesto*.json
if [ -n "${RAPIDO:-}" ]; then correr "$1"
else
  for p in 0 1; do (PARTE=$p/2 correr "$1") & done
  wait
fi
ls build/hospital/mallas | wc -l
