import pathlib,json,hashlib
here=pathlib.Path(__file__).resolve().parent
repo=here.parents[1]
expected=json.loads((here/'engine-art-blobs.json').read_text())
for path,sha in expected.items():
    data=(repo/path).read_bytes()
    actual=hashlib.sha1(b'blob '+str(len(data)).encode()+b'\0'+data).hexdigest()
    if actual!=sha:raise SystemExit(f'SOURCE_DRIFT {path} {actual} != {sha}')
    print(f'FORMAL_SOURCE_EXACT {path} {sha}')
