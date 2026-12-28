# Junta lo que dibujó Blender en datos.luau y prepara el paquete para Studio.
# Uso, desde la raíz del repo: python scripts/map/plaza/empaquetar.py
#   - mallas nuevas: las copia a la carpeta de Studio para verlas antes de subirlas
#   - ids.json: id de Roblox de cada malla ya subida ({"archivo.mesh": 123})
import glob, json, os, re, shutil, subprocess, time
A = 'scripts/map/plaza/'; B = 'build/plaza/'
man = [x for f in sorted(glob.glob(B + 'manifiesto*.json')) for x in json.load(open(f))]
ex = json.load(open(B + 'extras.json'))
ids = json.load(open(A + 'ids.json')) if os.path.exists(A + 'ids.json') else {}
n = lambda v: ('%.3f' % v).rstrip('0').rstrip('.').replace('-0', '0') if abs(v) < .0005 else ('%.3f' % v).rstrip('0').rstrip('.')
fila = lambda v: '{ ' + ', '.join('"%s"' % x if isinstance(x, str) else n(x) for x in v) + ' }'
L = ['-- Hecho por empaquetar.py: no editar a mano. Medidas en studs desde el centro de la plaza.', 'return {', '\tmallas = {']
for m in man:
    i = ids.get(m['f'])
    L.append('\t\t{ nombre = "%s", archivo = "%s",%s centro = %s, lugares = { %s } },' % (m['n'], m['f'], ' id = "%s",' % i if i else '', fila(m['c']), ', '.join(fila(x) for x in m['i'])))
L += ['\t},', '\tchoques = {'] + ['\t\t%s,' % fila(c) for c in ex['cols']] + ['\t},', '\tmarcas = {'] + ['\t\t%s,' % fila(c) for c in ex['marcas']] + ['\t},', '}', '']
open(A + 'datos.luau', 'w', encoding='utf-8', newline='\n').write('\n'.join(L))
print('triángulos', sum(m['t'] * len(m['i']) for m in man), 'mallas', len(man), 'piezas', sum(len(m['i']) for m in man))
exe = subprocess.run(['powershell.exe', '-NoProfile', '-Command', '(Get-Process RobloxStudioBeta | Select-Object -First 1).Path'], capture_output=True, text=True).stdout.strip()
C = os.path.join(os.path.dirname(exe), 'content', 'plaza'); os.makedirs(C, exist_ok=True)
for f in glob.glob(C + '/*'): os.remove(f)
for m in man: shutil.copy(B + 'mallas/' + m['f'], C)
D = B + 'paquete'; shutil.rmtree(D, ignore_errors=True); os.makedirs(D)
shutil.copy(A + 'datos.luau', D + '/Datos.luau'); shutil.copy(A + 'construir.luau', D + '/Construir.luau')
json.dump({'name': 'Plaza', 'tree': {'$className': 'Folder', '$path': 'paquete'}}, open(B + 'plaza.project.json', 'w'))
R = 'plaza_%s.rbxm' % time.strftime('%H%M%S')
subprocess.run([os.path.expanduser('~/.rokit/bin/rojo'), 'build', B + 'plaza.project.json', '-o', os.path.join(C, R)], check=True, capture_output=True)
print('local f = game:GetObjects("rbxasset://plaza/%s")[1] return require(f.Construir)(require(f.Datos), "rbxasset://plaza/")' % R)
