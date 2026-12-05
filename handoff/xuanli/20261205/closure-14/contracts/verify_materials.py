#!/usr/bin/env python3
"""Verify exact archived PNG bytes and explicit runtime approvals. Read-only."""
import argparse, hashlib, json, pathlib, subprocess, sys
from PIL import Image
BASE=pathlib.Path(__file__).resolve().parent

def digest(b): return hashlib.sha256(b).hexdigest()
def blob(b): return hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()
def main():
 p=argparse.ArgumentParser();p.add_argument('root',type=pathlib.Path,help='handoff/xuanli/20261205 directory');p.add_argument('--git-ref');p.add_argument('--approvals',type=pathlib.Path);p.add_argument('--require-runtime',action='store_true');a=p.parse_args();root=a.root.resolve(); index=json.loads((BASE/'archive-index.json').read_text()); errors=[]; valid=0
 for x in index['files']:
  path=root/x['path']
  if not path.is_file(): errors.append(['missing',x['path']]);continue
  data=path.read_bytes()
  if digest(data)!=x['sha256'] or blob(data)!=x['git_blob_sha1']:errors.append(['hash',x['path']]);continue
  try:
   with Image.open(path) as im:
    im.load(); assert im.format=='PNG' and list(im.size)==x['size'] and im.mode==x['mode']
  except Exception:errors.append(['decode_or_size',x['path']]);continue
  valid+=1
 expected={x['path'] for x in index['files']}
 actual={str(f.relative_to(root)) for f in root.rglob('*.png') if f.is_file() and not f.relative_to(root).parts[0]=='legacy-candidates'}
 for extra in sorted(actual-expected): errors.append(['unindexed_png',extra])
 legacy=list((root/'legacy-candidates').glob('*.png'));legacy_errors=[]
 if len(legacy)!=144:legacy_errors.append(['legacy_count',len(legacy)])
 if a.git_ref:
  prefix='handoff/xuanli/20261205/'
  try:
   gitroot=pathlib.Path(subprocess.check_output(['git','-C',str(root),'rev-parse','--show-toplevel'],text=True).strip()); assert root==gitroot/prefix.rstrip('/')
   for x in index['files']:
    oid=subprocess.run(['git','-C',str(gitroot),'rev-parse',a.git_ref+':'+prefix+x['path']],capture_output=True,text=True)
    if oid.returncode or oid.stdout.strip()!=x['git_blob_sha1']:errors.append(['git_blob',x['path']])
   for f in legacy:
    oid=subprocess.check_output(['git','-C',str(gitroot),'rev-parse',a.git_ref+':'+prefix+'legacy-candidates/'+f.name],text=True).strip()
    old=subprocess.check_output(['git','-C',str(gitroot),'rev-parse',index['legacy_base']+':Resources/V3Art/'+f.name],text=True).strip()
    if oid!=old or blob(f.read_bytes())!=oid:legacy_errors.append(['legacy_blob',f.name])
  except Exception as e:legacy_errors.append(['git_check_error',str(e)])
 routes=json.loads((BASE/'runtime-routes.json').read_text())['routes']; approvals={}; runtime_errors=[]
 if a.approvals:
  doc=json.loads(a.approvals.read_text()); records=doc['approvals']; approvals={r['id']:r for r in records}
  if len(approvals)!=len(records):runtime_errors.append(['duplicate_approval'])
 for r in routes:
  if r['mode']=='archive_only':continue
  x=approvals.get(r['id'])
  if not x: runtime_errors.append(['missing_approval',r['id']]);continue
  if not all(isinstance(x.get(k),str) and x[k].strip() for k in ('reviewer','commit','evidence','binding')):runtime_errors.append(['incomplete_approval',r['id']]);continue
  if x.get('mode')!=r['mode']:runtime_errors.append(['mode_mismatch',r['id']]);continue
  if r['mode']=='raster_candidate':
   if x.get('path')!=r['path'] or x.get('sha256')!=r['sha256']:runtime_errors.append(['asset_mismatch',r['id']]);continue
   try:
    w,h=x['rendered_art_pt']; maxw,maxh=r['max_art_pt_at_3x']; assert 0<w<=maxw and 0<h<=maxh
   except Exception:runtime_errors.append(['scale_or_missing_size',r['id']])
  elif x.get('native_test_passed') is not True:runtime_errors.append(['native_test_missing',r['id']])
 result={'expected_new_png':len(index['files']),'verified_new_png':valid,'legacy_count':len(legacy),'archive_errors':errors,'legacy_errors':legacy_errors,'runtime_unapproved_or_invalid':runtime_errors,'archive_pass':not(errors or legacy_errors),'runtime_evidence_pass':not runtime_errors,'release_ready':False,'note':'This script never authorizes a release. Visual, engine parity and device tests must be reviewed separately.'};print(json.dumps(result,ensure_ascii=False,indent=2));return int(bool(errors or legacy_errors or (a.require_runtime and runtime_errors)))
if __name__=='__main__':sys.exit(main())
