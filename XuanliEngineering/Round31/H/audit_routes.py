#!/usr/bin/env python3
"""Read actual repository bytes; never mark an unreviewed route as approved."""
import pathlib,sys,json,hashlib,subprocess
from PIL import Image
root=pathlib.Path(sys.argv[1]).resolve()
sys.path.insert(0,str(root/'XuanliEngineering/MaterialReview'))
from verify_route import audit,ROUTES,APPROVALS,ARCHIVE
def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()
routes=json.loads((root/ROUTES).read_text())['routes']
eligible=[r for r in routes if r['mode']!='archive_only']
assert len(eligible)==190 and len({r['id'] for r in eligible})==190
approval=json.loads((root/APPROVALS).read_text())
assert approval['approvals']==[] and approval['release_ready'] is False
runtime={}
for p in (root/'XuanliEngineering/Resources').rglob('*.png'):
    runtime.setdefault(digest(p),[]).append(str(p.relative_to(root)))
decisions=json.loads((root/'XuanliEngineering/Round31/H/native-decisions.json').read_text())
assert len(decisions)==25 and len({d['id'] for d in decisions})==25
native={d['id']:d for d in decisions}
records=[]
for r in eligible:
    gate=audit(root,only=r['id'])
    assert gate['checked']==1 and gate['evidence_contract_pass']==0 and gate['failures']==[{'id':r['id'],'error':'approval missing'}]
    row={'id':r['id'],'mode':r['mode'],'gate':gate,'binding':'not_approved','missing':['binding','physical_iphone_3x','point_size','CI_receipt','reviewer']}
    if r['mode']=='raster_candidate':
        p=root/ARCHIVE/r['path']; actual=digest(p)
        with Image.open(p) as im:
            im.load(); size=list(im.size); fmt=im.format
        assert actual==r['sha256'] and size==r['size'] and fmt=='PNG', r['id']
        row.update(archive_path=str(p.relative_to(root)),archive_sha256=actual,pixels=size,runtime_exact_matches=runtime.get(actual,[]))
    else:
        assert r['id'] in native
        row['native_decision']=native[r['id']]
        row['missing'].append('native_test')
    records.append(row)
assert set(native)=={r['id'] for r in eligible if r['mode']=='native_candidate'}
out={'head':subprocess.check_output(['git','-C',str(root),'rev-parse','HEAD'],text=True).strip(),'eligible':190,'gate_invocations':len(records),'approved':0,'archive_verified':sum(x['mode']=='raster_candidate' for x in records),'release_ready':False,'records':records}
pathlib.Path(sys.argv[2]).write_text(json.dumps(out,ensure_ascii=False,indent=2))
print('XL31_ROUTE_AUDIT checked=190 approved=0 archive_verified=165 (release blocked)')
