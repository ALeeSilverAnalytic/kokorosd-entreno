#!/usr/bin/env python3
"""Calcula las cuotas pendientes desde 2026 a partir de 'Listado de socios.xlsx' (pestaña 'Cuotas para la app')
y las deja cifradas (AES-256-GCM) en content/cuotas.enc.json. La app las descifra con la clave del maestro.
Uso: python3 -I tools/cuotas_cifrar.py LISTADO.xlsx FICHERO_CLAVE [SALIDA.json]
Reglas: alias = columna B (solo si es un alias válido: minúsculas/números/._-, 3-30 car.); se ignoran los que no tienen
fecha de ingreso (columna C), las bajas (columna D con fecha) y la cuota vacía o 0 (columna E). Un trimestre T1-26..T4-26 sin 'PAGADO' es pendiente."""
import sys, re, json, base64, os, datetime
import openpyxl
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
xlsx, kf = sys.argv[1], sys.argv[2]
out = sys.argv[3] if len(sys.argv) > 3 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'content', 'cuotas.enc.json')
import warnings; warnings.filterwarnings('ignore')
ws = openpyxl.load_workbook(xlsx, data_only=True)['Cuotas para la app']
cols = {}
for c in ws[5]:
    if isinstance(c.value, str) and re.fullmatch(r'T[1-4]-26', c.value.strip()): cols[c.value.strip()] = c.column - 1
assert len(cols) == 4, 'No encuentro T1-26..T4-26 en la fila 5'
# El alias de la hoja puede diferir del de la app (maestro: 'elik' en la hoja, 'clubkokorodp' en la app)
ALIAS_APP = {'elik': 'clubkokorodp'}
# Alta de socio retrasada: sin fecha de ingreso en la hoja pero ya asiste; se fuerza lo pendiente hasta que se rellene el ingreso
FORZAR = {'logan': ['2026-4']}
RX = re.compile(r'^[a-z0-9][a-z0-9._-]{2,29}$')
res = {}
for r in ws.iter_rows(min_row=6):
    if r[0].value in (None, '') or r[1].value is None: continue
    al = str(r[1].value).strip().lower()
    if not RX.match(al): continue
    al = ALIAS_APP.get(al, al)
    baja, cuota = r[3].value, r[4].value
    activo = bool(r[2].value) and not baja and isinstance(cuota, (int, float)) and cuota > 0   # sin fecha de ingreso = aún no es socio
    pend = [f'2026-{t[1]}' for t in sorted(cols) if r[cols[t]].value != 'PAGADO'] if activo else []
    if not r[2].value and al in FORZAR and not baja: pend = FORZAR[al]
    res[al] = sorted(set(res.get(al, [])) | set(pend)) if al in res else pend
data = json.dumps({'generado': datetime.date.today().isoformat(), 'desde': '2026-1', 'alias': res}, ensure_ascii=False, separators=(',', ':')).encode()
key = base64.urlsafe_b64decode(open(kf).read().strip() + '==')
assert len(key) == 32
iv = os.urandom(12)
ct = AESGCM(key).encrypt(iv, data, None)
open(out, 'w').write(json.dumps({'v': 1, 'iv': base64.b64encode(iv).decode(), 'ct': base64.b64encode(ct).decode()}))
print(f'{len(res)} alias, {sum(len(v) for v in res.values())} cuotas pendientes en {sum(1 for v in res.values() if v)} alias -> {out}')
