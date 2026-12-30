# Junta lo que dibujó Blender de UN mapa y prepara el paquete para Studio.
# Uso, desde la raíz del repo: python scripts/map/comun/empaquetar.py ciudad
#   Lee build/<mapa>/manifiesto*.json, extras.json y mallas/.
#   Escribe scripts/map/<mapa>/datos.luau. En ids.json va el id de cada malla ya subida.
#   Imprime 2 líneas para Studio (modo Edit): armar el mapa y subir las mallas que faltan.
import glob, json, os, re, shutil, subprocess, sys, time

mapa = sys.argv[1]
assert re.fullmatch('[a-z]+', mapa), 'nombre de mapa en minúsculas'
A = f'scripts/map/{mapa}/'; B = f'build/{mapa}/'; COMUN = 'scripts/map/comun/'
ID = mapa.capitalize()


def leer(ruta):
    crudo = open(ruta, 'rb').read()
    try: return json.loads(crudo.decode('utf-8'))
    except UnicodeDecodeError: return json.loads(crudo.decode('cp1252'))


man = [x for f in sorted(glob.glob(B + 'manifiesto*.json')) for x in leer(f)]
ex = leer(B + 'extras.json')
ids = leer(A + 'ids.json') if os.path.exists(A + 'ids.json') else {}


llegadas = {m[1]: m for m in ex['marcas'] if m[0] == 'LanzadorB'}


def num(v):
    t = ('%.3f' % v).rstrip('0').rstrip('.')
    return '0' if t == '-0' else t


def fila(v):
    return '{ ' + ', '.join('"%s"' % x if isinstance(x, str) else num(x) for x in v) + ' }'


def vuelo(a, b, sube):
    # Segundos de vuelo: el que trae la escena (vuelos: {número: segundos}, o lanzamientos: [de, a, z, z, segundos])
    # o uno según la distancia.
    if a[1] in ex.get('vuelos', {}): return ex['vuelos'][a[1]]
    for l in ex.get('lanzamientos', []):
        if abs(l[0][0] - a[2]) + abs(-l[0][1] - a[4]) < 3: return l[4]
    lejos = ((a[2] - b[2]) ** 2 + (a[4] - b[4]) ** 2) ** .5
    return round(1.15 + lejos / 180 + max(0, sube) / 160, 2)


def tabla(d):  # las notas son para personas: no van al juego
    partes = []
    for k, v in d.items():
        if k == 'nota': continue
        partes.append('%s = %s' % (k, fila(v) if isinstance(v, list) else '"%s"' % v if isinstance(v, str) else num(v)))
    return '{ ' + ', '.join(partes) + ' }'


L = ['-- Hecho por scripts/map/comun/empaquetar.py: no editar a mano. Studs desde el centro del mapa.',
     'return {', '\tid = "%s",' % ID, '\tcarpeta = "%s",' % mapa, '\tmallas = {']
for m in man:
    i = ids.get(m['f'])
    L.append('\t\t{ nombre = "%s", archivo = "%s",%s centro = %s, lugares = { %s } },' % (
        m['n'], m['f'], ' id = "%s",' % i if i else '', fila(m['c']), ', '.join(fila(x) for x in m['i'])))
L += ['\t},', '\tchoques = {'] + ['\t\t%s,' % fila(c) for c in ex['cols']]
L += ['\t},', '\tmarcas = {'] + ['\t\t%s,' % fila(c) for c in ex['marcas']]
L += ['\t},', '\tvuelos = {'] + ['\t\t["%s"] = %s,' % (m[1], num(vuelo(m, llegadas[m[1]], llegadas[m[1]][3] - m[3]))) for m in ex['marcas'] if m[0] == 'LanzadorA']
L += ['\t},', '\tpuertas = {'] + ['\t\t%s,' % tabla(p) for p in ex.get('puertas', [])]
L += ['\t},', '\tmoviles = {'] + ['\t\t%s,' % tabla(p) for p in ex.get('moviles', [])]
L += ['\t},']
if ex.get('vientos'): L += ['\tvientos = {'] + ['\t\t%s,' % tabla(v) for v in ex['vientos']] + ['\t},']
if ex.get('agua'): L += ['\tagua = %s,' % tabla(ex['agua'])]
if ex.get('luz'): L += ['\tluz = %s,' % tabla(ex['luz'])]
if ex.get('zonas'): L += ['\tzonas = {'] + ['\t\t%s,' % tabla(z) for z in ex['zonas']] + ['\t},']
if ex.get('neon'): L += ['\tneon = %s,' % tabla(ex['neon'])]
L += ['}', '']
open(A + 'datos.luau', 'w', encoding='utf-8', newline='\n').write('\n'.join(L))
print('triángulos', sum(m['t'] * len(m['i']) for m in man), 'mallas', len(man),
      'piezas', sum(len(m['i']) for m in man), 'choques', len(ex['cols']), 'sin subir', sum(m['f'] not in ids for m in man))

exe = subprocess.run(['powershell.exe', '-NoProfile', '-Command', '(Get-Process RobloxStudioBeta | Select-Object -First 1).Path'],
                     capture_output=True, text=True).stdout.strip()
assert exe, 'Abre Roblox Studio primero'
C = os.path.join(os.path.dirname(exe), 'content', 'mapa_' + mapa); os.makedirs(C, exist_ok=True)
for f in glob.glob(C + '/*'): os.remove(f)
for m in man: shutil.copy(B + 'mallas/' + m['f'], C)
D = B + 'paquete'; shutil.rmtree(D, ignore_errors=True); os.makedirs(D)
shutil.copy(A + 'datos.luau', D + '/Datos.luau')
for f in ('Construir', 'Subir'): shutil.copy(COMUN + f.lower() + '.luau', D + '/' + f + '.luau')
json.dump({'name': 'Mapa', 'tree': {'$className': 'Folder', '$path': 'paquete'}}, open(B + 'mapa.project.json', 'w'))
R = '%s_%s.rbxm' % (mapa, time.strftime('%H%M%S'))
subprocess.run([os.path.expanduser('~/.rokit/bin/rojo'), 'build', B + 'mapa.project.json', '-o', os.path.join(C, R)],
               check=True, capture_output=True)
for f in ('Construir', 'Subir'):
    print(f'{f}: local f = game:GetObjects("rbxasset://mapa_{mapa}/{R}")[1] return require(f.{f})(require(f.Datos), "rbxasset://mapa_{mapa}/")')
