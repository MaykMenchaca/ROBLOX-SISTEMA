#!/usr/bin/env bash
# Dibuja el Pueblo de la Niebla en Blender (2 procesos a la vez) y deja las mallas en build/pueblo/mallas.
# Uso, desde la raíz del repo: bash scripts/map/pueblo/modelar.sh v1
# Sin sombras (un proceso): RAPIDO=1 bash … v1    Solo fotos: FOTO=todas bash … v1  (CHOQUES=1 enseña lo que choca)
# Necesita modelos-3d/plaza/ con fredoka.ttf y el paquete KayKit City Builder Bits (CC0).
set -euo pipefail
cd "$(dirname "$0")/../../.."
BLENDER="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
export PYTHONIOENCODING=utf-8
mkdir -p build/pueblo/mallas
correr() { "$BLENDER" -b --python-exit-code 1 --python scripts/map/pueblo/escena.py -- "$1" 2>&1 | grep -E "rror|File \"|line|modelado|mallas|foto" | tail -20; }
if [ -n "${FOTO:-}" ]; then correr "$1"; exit; fi
rm -f build/pueblo/mallas/*.mesh build/pueblo/manifiesto*.json
if [ -n "${RAPIDO:-}" ]; then correr "$1"
else
  for p in 0 1; do (PARTE=$p/2 correr "$1") & done
  wait
fi
ls build/pueblo/mallas | wc -l
