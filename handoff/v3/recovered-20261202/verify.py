from pathlib import Path
import hashlib,json,zipfile
root=Path(__file__).resolve().parent
m=json.loads((root/'intake-verification.json').read_text())
for a in m['archives']:
 p=root/'archives'/a['file']; b=p.read_bytes(); assert len(b)==a['bytes'] and hashlib.sha256(b).hexdigest()==a['sha256'],p
 with zipfile.ZipFile(p) as z: assert z.testzip() is None,p
for a in m['assets']:
 p=root/a['path']; assert hashlib.sha256(p.read_bytes()).hexdigest()==a['sha256'],p
print('PASS: 4 original archives + 30 candidate PNGs; not a visual or release approval')
