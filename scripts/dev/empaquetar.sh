#!/usr/bin/env bash
# Prepara archivos para cargarlos en Studio desde Claude (sin Rojo).
# Uso, desde la raíz del repo:
#   bash scripts/dev/empaquetar.sh codigo                    todo src/ + paquetes, en una carpeta ElZombieCodigo
#   bash scripts/dev/empaquetar.sh modulo <archivo.luau>     un ModuleScript suelto (constructor de mapas, medidores…)
# Al final dice con qué dirección cargarlo en Studio: game:GetObjects("rbxasset://…").
# Cada vez usa un nombre nuevo, porque Studio recuerda los archivos por nombre, y borra el anterior del mismo tipo.
set -euo pipefail
TIPO="${1:-}"
cd "$(dirname "$0")/../.."
export PATH="$HOME/.rokit/bin:$PATH"

LOCAL="${LOCALAPPDATA:?Esto solo funciona en Windows}"
if command -v cygpath >/dev/null; then LOCAL="$(cygpath -u "$LOCAL")"; fi
# Primero el Studio que está abierto: tras una actualización puede seguir abierta la versión anterior.
STUDIO="$(powershell.exe -NoProfile -Command "(Get-Process RobloxStudioBeta -ErrorAction SilentlyContinue | Select-Object -First 1).Path" 2>/dev/null | tr -d '\r' || true)"
if [ -n "$STUDIO" ] && command -v cygpath >/dev/null; then STUDIO="$(cygpath -u "$STUDIO")"; fi
if [ -z "$STUDIO" ]; then STUDIO="$(ls -td "$LOCAL"/Roblox/Versions/*/RobloxStudioBeta.exe 2>/dev/null | head -1 || true)"; fi
if [ -z "$STUDIO" ]; then echo "No encontré Roblox Studio instalado"; exit 1; fi
DESTINO="$(dirname "$STUDIO")/content"

mkdir -p build
case "$TIPO" in
codigo)
  NOMBRE=elzombie_codigo
  rojo build scripts/dev/codigo.project.json -o build/ElZombieCodigo.rbxm
  ARCHIVO=build/ElZombieCodigo.rbxm
  ;;
modulo)
  FUENTE="${2:?Falta el archivo .luau}"
  BASE="$(basename "$FUENTE" .luau)"
  NOMBRE="elzombie_modulo_$BASE"
  CARPETA="build/modulo_$BASE"
  mkdir -p "$CARPETA"
  cp "$FUENTE" "$CARPETA/Modulo.luau"
  echo '{"name":"Modulo","tree":{"$path":"Modulo.luau"}}' >"$CARPETA/default.project.json"
  rojo build "$CARPETA/default.project.json" -o "$CARPETA/modulo.rbxm"
  ARCHIVO="$CARPETA/modulo.rbxm"
  ;;
*)
  sed -n '2,7p' "$0"
  exit 1
  ;;
esac

FINAL="${NOMBRE}__$(date +%Y%m%d%H%M%S).rbxm"
rm -f "$DESTINO/${NOMBRE}__"*.rbxm
cp "$ARCHIVO" "$DESTINO/$FINAL"
echo "Listo: rbxasset://$FINAL"
