#!/usr/bin/env python3
"""Stitch ONLY actual XCTest screenshot tiles. Preserve raw evidence and fail
closed if screenshot overlap, bottom coverage or provenance is uncertain."""
import json, pathlib, re, sys, hashlib
from PIL import Image
import numpy as np

root=pathlib.Path(sys.argv[1])
out=pathlib.Path(sys.argv[2]); out.mkdir(parents=True,exist_ok=True)
keys=['chart','analysis','year','combined','qimen','decadal','annual','monthly']
names={}
pattern=re.compile(r'B3-('+'|'.join(keys)+r')-(tile-\d+|tree-\d+|meta)(?!\d)')
def add(name,path):
    m=pattern.search(str(name))
    if not m or not path.is_file():return
    key=m.group(0)
    if key in names and names[key]!=path:raise ValueError('duplicate attachment '+key)
    names[key]=path
def walk(obj,folder):
    if isinstance(obj,dict):
        n=obj.get('suggestedHumanReadableName') or obj.get('name')
        f=obj.get('exportedFileName')
        if n and f:
            p=folder/f
            if not p.is_file():
                hits=list(root.rglob(pathlib.Path(f).name))
                if len(hits)==1:p=hits[0]
            add(n,p)
        for val in obj.values():walk(val,folder)
    elif isinstance(obj,list):
        for val in obj:walk(val,folder)
for p in root.rglob('manifest.json'):
    walk(json.loads(p.read_text()),p.parent)
for p in root.rglob('*'):
    if p.is_file():add(p.name,p)
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def load_tile(path,row):
    im=Image.open(path).convert('RGB')
    screen=row['screen']; x,y,w,h=row['viewport']
    sx=im.width/screen[0];sy=im.height/screen[1]
    assert abs(sx-sy)<0.02,(sx,sy)
    box=tuple(round(n) for n in (x*sx,y*sy,(x+w)*sx,(y+h)*sy))
    assert 0<=box[0]<box[2]<=im.width and 0<=box[1]<box[3]<=im.height,box
    return im,box,im.crop(box)
def signature(im):
    # Avoid scroll indicators at the outer edges; use actual content pixels.
    w,h=im.size
    return np.asarray(im.crop((int(w*.07),0,int(w*.93),h)).resize((72,h),Image.Resampling.BILINEAR),dtype=np.int16)
def overlap(a,b):
    p,q=signature(a),signature(b)
    assert p.shape==q.shape
    h=p.shape[0]
    # Press-and-hold drag is about half a viewport. Do not guess gaps.
    hi=min(int(h*.86),h-120)
    def score(shift):
        return float(np.abs(p[shift:h:4]-q[:h-shift:4]).mean())
    coarse=sorted((score(i),i) for i in range(1,hi+1,4))
    _,j=coarse[0]
    fine=sorted((score(i),i) for i in range(max(1,j-5),min(hi,j+5)+1))
    err,shift=fine[0]
    alternatives=[v for v,k in coarse if abs(k-shift)>16]
    if err>7 or (alternatives and min(alternatives)-err<0.20):
        raise ValueError(f'uncertain overlap shift={shift}, meanRGBerror={err:.3f}')
    return shift,err
def seam_row(a,b,shift,previous_start):
    # The overlap has ALREADY passed the unchanged RGB/ambiguity gate.
    # Pick an interior cut away from both viewport edges and strong horizontal
    # detail. Use corresponding pixels only, never resample or invent content.
    p,q=signature(a),signature(b)
    h=p.shape[0]
    n=h-shift
    lo=max(12,int(n*.25),previous_start-shift+1)
    hi=min(n-12,int(n*.75))
    if lo>hi:
        return n  # previous verified end-of-overlap cut
    def cost(k):
        aa=p[shift+k-6:shift+k+6]
        bb=q[k-6:k+6]
        mismatch=float(np.abs(aa-bb).mean())
        edges=float(np.abs(np.diff(aa,axis=0)).mean()+np.abs(np.diff(bb,axis=0)).mean())
        return mismatch+edges
    return min(range(lo,hi+1),key=lambda k:(cost(k),abs(k-n/2)))
audit={}
errors={}
for key in keys:
    try:
        prefix='B3-'+key
        meta=json.loads(names[prefix+'-meta'].read_text())
        assert meta['key']==key and meta['reached_bottom'] is True
        rows=meta['tiles']
        assert rows and rows[-1]['end_visible'] is True
        raws=[]; boxes=[]; crops=[]; hashes=[]
        for i,row in enumerate(rows):
            assert row['index']==i
            p=names[prefix+f'-tile-{i:02d}']
            t=names[prefix+f'-tree-{i:02d}']
            assert t.stat().st_size>0
            raw,box,crop=load_tile(p,row)
            raws.append(raw);boxes.append(box);crops.append(crop)
            hashes.append({'tile':p.name,'tile_sha256':sha(p),'tree':t.name,'tree_sha256':sha(t)})
        assert all(b==boxes[0] for b in boxes),'viewport changed'
        assert all(c.size==crops[0].size for c in crops),'tile size changed'
        x0,y0,x1,y1=boxes[0]; w,h=crops[0].size
        # The original viewport should span the app width. Refuse to invent sidebars.
        assert x0==0 and x1==raws[0].width,(x0,x1,raws[0].width)
        shifts=[];errors_rgb=[];seams=[]
        pieces=[raws[0].crop((0,0,w,y0)),crops[0]]
        previous_start=0
        for a,b in zip(crops,crops[1:]):
            shift,err=overlap(a,b)
            shifts.append(shift);errors_rgb.append(round(err,4))
            cut=seam_row(a,b,shift,previous_start)
            assert 0<=cut<=h-shift and shift+cut>previous_start
            trim=h-shift-cut
            last=pieces[-1]
            assert last.height>trim
            pieces[-1]=last.crop((0,0,w,last.height-trim))
            pieces.append(b.crop((0,cut,w,h)))
            seams.append({'previous_row':shift+cut,'next_row':cut})
            previous_start=cut
        pieces.append(raws[-1].crop((0,y1,w,raws[-1].height)))
        expected=raws[0].height+sum(shifts)
        assert sum(im.height for im in pieces)==expected,'seam lost or duplicated rows'
        result=Image.new('RGB',(w,expected))
        offset=0
        for p in pieces:
            result.paste(p,(0,offset));offset+=p.height
        file=out/(prefix+'-long.png')
        result.save(file)
        audit[key]={'tiles':hashes,'metadata_sha256':sha(names[prefix+'-meta']),
                    'shifts':shifts,'mean_rgb_errors':errors_rgb,'seams':seams,'size':result.size,
                    'long_sha256':sha(file),'bottom_reached':True,
                    'method':'actual screenshot overlap; no synthetic render'}
    except Exception as e:
        errors[key]=str(e)
(out/'stitch-audit.json').write_text(json.dumps({'pages':audit,'errors':errors,'visual_approved':False},ensure_ascii=False,indent=2))
if errors:
    print('B3 STITCH INCOMPLETE',json.dumps(errors,ensure_ascii=False))
    sys.exit(1)
print('B3 LONG CAPTURE COMPLETE',list(audit))
