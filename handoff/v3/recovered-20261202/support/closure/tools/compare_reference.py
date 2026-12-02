#!/usr/bin/env python3
"""Compare an actual native screenshot with an owner-locked reference.
No approval score: pixels include live text; use identical fixture, scale and
safe-area geometry. For a long scrolling capture use corresponding full capture.
"""
import argparse, hashlib, json
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw
import numpy as np
p=argparse.ArgumentParser(); p.add_argument('page');p.add_argument('reference',type=Path);p.add_argument('actual',type=Path);p.add_argument('--commit',required=True);p.add_argument('--output',type=Path,required=True);a=p.parse_args()
layout=json.loads((Path(__file__).resolve().parents[1]/'spec/reference_layout.json').read_text()); info=layout['regions'][a.page]
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
if sha(a.reference)!=info['sha256']:raise SystemExit('Wrong locked reference bytes')
r=Image.open(a.reference).convert('RGB'); s=Image.open(a.actual).convert('RGB')
# Do not stretch or silently align a different aspect ratio.
if abs(r.width/r.height-s.width/s.height)>0.004:raise SystemExit('Aspect ratio mismatch. Supply corresponding full capture; do not distort.')
s=s.resize(r.size,Image.Resampling.LANCZOS); a.output.mkdir(parents=True,exist_ok=True)
diff=ImageChops.difference(r,s); heat=Image.fromarray(np.clip(np.asarray(diff).astype(np.int16)*3,0,255).astype('uint8'))
canvas=Image.new('RGB',(r.width*3,r.height));canvas.paste(r,(0,0));canvas.paste(s,(r.width,0));canvas.paste(heat,(r.width*2,0));canvas.save(a.output/'reference_actual_difference.png')
rows=[]
for reg in info['rects']:
 x,y,w,h=reg['px']; box=(x,y,x+w,y+h); d=np.asarray(diff.crop(box),dtype=np.float64)
 rows.append({'id':reg['id'],'referenceRect':reg['px'],'meanAbsoluteRGBDifference':round(float(d.mean()),3),'pixelsDifferingAnyChannel':round(float(np.any(d>0,axis=-1).mean()),5),'manualVisualApproved':False})
report={'commit':a.commit,'page':a.page,'referenceSHA256':sha(a.reference),'actualSHA256':sha(a.actual),'regions':rows,'visualApproved':False,'warning':'Raw pixel differences are diagnostic only; real data, text rendering and safe area can differ. Do not use as a percentage of completion.'}
(a.output/'comparison.json').write_text(json.dumps(report,indent=2)+'\n');print('Diagnostic regions:',len(rows),'visual approval: false')
