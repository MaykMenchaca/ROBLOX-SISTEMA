#!/usr/bin/env bash
# Pasos 3 y 4 juntos: parte el modelo, lo dobla en 3 poses y junta las fotos en pose_hoja.png.
# Uso: bash scripts/arte/skins/revisar.sh <carpeta con limpio.blend>
# Si Blender está en otro lado: BLENDER=/ruta/a/blender bash …
set -euo pipefail
OUT="${1:?Falta la carpeta con limpio.blend}"
AQUI="$(cd "$(dirname "$0")" && pwd)"
BLENDER="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
if command -v cygpath >/dev/null; then
  OUT="$(cygpath -m "$OUT")"
  AQUI="$(cygpath -m "$AQUI")"
fi
REGISTRO="$OUT/revisar.log"
"$BLENDER" -b --factory-startup --python-exit-code 1 --python "$AQUI/3_partir.py" -- "$OUT" >"$REGISTRO" 2>&1 ||
  { tail -20 "$REGISTRO"; exit 1; }
grep -E "^(COLOR|TOTAL|AVISO|LISTO)" "$REGISTRO"
"$BLENDER" -b --factory-startup --python-exit-code 1 --python "$AQUI/4_poses.py" -- "$OUT" >>"$REGISTRO" 2>&1 ||
  { tail -20 "$REGISTRO"; exit 1; }
python - "$OUT" <<'PY'
import sys
from PIL import Image

carpeta = sys.argv[1]
W, H = 600, 760
hoja = Image.new("RGB", (W * 3, H * 3))
for fila, pose in enumerate(["quieto", "corre", "agarra"]):
    for columna, vista in enumerate(["f", "t", "a"]):
        foto = Image.open(f"{carpeta}/pose_{pose}_{vista}.png").convert("RGB")
        hoja.paste(foto, (columna * W, fila * H))
hoja.resize((1350, 1710)).save(f"{carpeta}/pose_hoja.png")
print("Mira", f"{carpeta}/pose_hoja.png")
PY
