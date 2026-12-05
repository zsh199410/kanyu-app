#!/usr/bin/env python3
"""Read-only per-route evidence gate; does not create approvals or authenticate a capture."""
import argparse, hashlib, json, math, pathlib, re, subprocess
from PIL import Image

ROUTES = 'XuanliEngineering/Resources/RuntimeContracts/runtime-routes.json'
APPROVALS = 'XuanliEngineering/Resources/RuntimeContracts/approvals.json'
EVIDENCE = 'XuanliEngineering/MaterialReview/evidence/'
ARCHIVE = 'handoff/xuanli/20261205/'
HEX40 = re.compile(r'[0-9a-f]{40}')
HEX64 = re.compile(r'[0-9a-f]{64}')

def require(ok, message):
    if not ok: raise ValueError(message)

def sha(data): return hashlib.sha256(data).hexdigest()
def git(root, *args): return subprocess.check_output(['git','-C',str(root),*args], stderr=subprocess.DEVNULL)

def relative(value, prefix):
    require(isinstance(value,str) and value.startswith(prefix), 'wrong path scope')
    p=pathlib.PurePosixPath(value)
    require(not p.is_absolute() and '..' not in p.parts and str(p)==value, 'unsafe path')
    return value

def evidence(root, path, digest):
    rel=relative(path,EVIDENCE); target=root/rel
    require(target.is_file() and target.resolve().is_relative_to(root.resolve()), 'missing/unsafe evidence')
    data=target.read_bytes(); require(HEX64.fullmatch(digest or '') and sha(data)==digest,'evidence hash mismatch')
    return target,data

def reviewed_blob(root, head, path, prefix):
    return git(root,'show',head+':'+relative(path,prefix))

def check(root, route, rec):
    require(rec.get('id')==route['id'] and rec.get('mode')==route['mode'],'route/mode mismatch')
    require(route['mode'] in ('raster_candidate','native_candidate'),'archive-only route')
    require(isinstance(rec.get('reviewer'),str) and rec['reviewer'].strip(),'reviewer missing')
    head=rec.get('commit',''); require(HEX40.fullmatch(head),'invalid reviewed commit')
    require(git(root,'cat-file','-t',head).strip()==b'commit','reviewed commit not found')
    binding=reviewed_blob(root,head,rec['binding'],'XuanliEngineering/Sources/')
    require(sha(binding)==rec.get('binding_sha256'),'binding blob mismatch')
    line=rec.get('binding_line'); require(type(line) is int and 1<=line<=len(binding.splitlines()),'binding line missing')
    device=rec['device']
    require(device.get('capture_kind')=='physical_iphone' and isinstance(device.get('hardware_model'),str) and device['hardware_model'].startswith('iPhone') and device.get('os_version') and device.get('display_scale')==3,'3x physical iPhone evidence required')
    screenshot,_=evidence(root,rec['evidence'],rec['evidence_sha256'])
    with Image.open(screenshot) as img:
        require(img.format=='PNG','original PNG/frame required'); img.load(); width,height=img.size
    if 'recording' in rec: evidence(root,rec['recording'],rec['recording_sha256'])
    box=rec['art_box_px']; require(isinstance(box,list) and len(box)==4 and all(type(x) is int for x in box),'invalid pixel box')
    x,y,w,h=box; require(x>=0 and y>=0 and w>0 and h>0 and x+w<=width and y+h<=height,'pixel box outside screenshot')
    pt=rec['rendered_art_pt']; require(isinstance(pt,list) and len(pt)==2 and all(type(v) in (int,float) and math.isfinite(v) and v>0 for v in pt),'invalid point size')
    require(abs(pt[0]-w/3)<=1/3 and abs(pt[1]-h/3)<=1/3,'point/pixel mismatch')
    if route['mode']=='raster_candidate':
        require(rec.get('path')==route['path'] and rec.get('sha256')==route['sha256'],'archive asset identity mismatch')
        original=reviewed_blob(root,head,ARCHIVE+route['path'],ARCHIVE)
        runtime=reviewed_blob(root,head,rec['runtime_asset_path'],'XuanliEngineering/Resources/')
        require(sha(original)==route['sha256'] and sha(runtime)==route['sha256'],'runtime asset bytes differ')
        require(all(a<=b+1e-6 for a,b in zip(pt,route['max_art_pt_at_3x'])),'3x source size exceeded')
    else:
        require(rec.get('native_test_passed') is True,'native test not passed')
    _,data=evidence(root,rec['test_receipt'],rec['test_receipt_sha256']); receipt=json.loads(data)
    require(receipt.get('route_id')==route['id'] and receipt.get('head_sha')==head and receipt.get('result')=='pass','test receipt mismatch')
    require(type(receipt.get('run_id')) is int and receipt['run_id']>0 and type(receipt.get('job_id')) is int and receipt['job_id']>0 and receipt.get('test_case'),'test run/job/case missing')
    _,log=evidence(root,receipt['log'],receipt['log_sha256'])
    marker=('XL_ROUTE_PASS id='+route['id']+' head='+head).encode()
    require(any(l.strip().endswith(marker) for l in log.splitlines()),'per-route success marker absent')
    return True

def audit(root, only=None, require_all=False):
    routes=json.loads((root/ROUTES).read_text())['routes']; eligible={r['id']:r for r in routes if r['mode']!='archive_only'}
    require(len(eligible)==190,'route count drift')
    records=json.loads((root/APPROVALS).read_text())['approvals']; by_id={r['id']:r for r in records}
    require(len(records)==len(by_id),'duplicate approval'); require(set(by_id)<=set(eligible),'unknown/archive-only approval')
    ids=[only] if only is not None else sorted(by_id); require(only is None or only in eligible,'unknown route')
    failures=[]; passed=[]
    for rid in ids:
        try:
            require(rid in by_id,'approval missing'); check(root,eligible[rid],by_id[rid]); passed.append(rid)
        except (ValueError,KeyError,TypeError,AttributeError,OSError,subprocess.CalledProcessError) as exc: failures.append({'id':rid,'error':str(exc)})
    if require_all: failures.extend({'id':rid,'error':'approval missing'} for rid in sorted(set(eligible)-set(by_id)))
    return {'eligible':len(eligible),'recorded':len(records),'checked':len(ids),'evidence_contract_pass':len(passed),'failures':failures,'release_ready':False,'note':'Contract consistency only. Reviewer must independently verify actual physical capture, CI result, semantic binding and visual quality. No approval created.'}

def main():
    p=argparse.ArgumentParser();p.add_argument('repo',type=pathlib.Path);p.add_argument('--route');p.add_argument('--require-all',action='store_true');a=p.parse_args()
    require(not(a.route and a.require_all),'choose one route or all');result=audit(a.repo.resolve(),a.route,a.require_all);print(json.dumps(result,ensure_ascii=False,indent=2));return int(bool(result['failures']))
if __name__=='__main__': raise SystemExit(main())
