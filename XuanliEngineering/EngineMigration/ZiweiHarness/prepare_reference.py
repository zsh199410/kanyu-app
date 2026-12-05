#!/usr/bin/env python3
import hashlib,json,pathlib,subprocess
here=pathlib.Path(__file__).resolve().parent
repo=here.parents[2]
manifest=json.loads((here/'frozen-manifest.json').read_text())
def sha(data):
    return hashlib.sha1(b'blob '+str(len(data)).encode()+b'\0'+data).hexdigest()
def extract(data,start,end):
    if start is not None:
        key=start.encode(); assert data.count(key)==1,('start',start)
        data=data[data.index(key):]
    if end is not None:
        key=end.encode(); assert data.count(key)==1,('end',end)
        data=data[:data.index(key)]
    return data
for row in manifest['frozen']:
    p=row['path'];data=(here/'Frozen'/p).read_bytes()
    actual=sha(data)
    if actual!=row['git_blob_sha1']:raise SystemExit(f'FROZEN_DRIFT {p} {actual}')
    tree=subprocess.check_output(['git','-C',str(repo),'ls-tree',manifest['main_commit'],'--',p]).decode().split()
    if len(tree)<3 or tree[2]!=actual:raise SystemExit(f'MAIN_BLOB_DRIFT {p}')
    print(f'FROZEN_OK {p} {actual}')
ref=here/'GeneratedReference';ref.mkdir(exist_ok=True)
for row in manifest['extractions']:
    data=row.get('prefix','').encode()
    for part in row['parts']:
        data+=extract((here/'Frozen'/part['source']).read_bytes(),part.get('start'),part.get('end'))
    if row.get('replace_import'):
        data=data.replace(b'@testable import Kanyu',('@testable import '+manifest['module']).encode())
    data+=row.get('suffix','').encode()
    path=here/row['dest']
    if path.read_bytes()!=data:raise SystemExit(f'MIGRATION_SOURCE_DRIFT {row["dest"]}')
    print(f'MIGRATION_EXACT {row["dest"]} {sha(data)}')
    if row['dest'].startswith('Sources/'):
        (ref/path.name).write_bytes(data)
print('REFERENCE_GENERATED')
