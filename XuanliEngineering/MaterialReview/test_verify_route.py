#!/usr/bin/env python3
"""Synthetic isolated fixtures only; never writes real approvals."""
import copy, json, pathlib, subprocess, tempfile
from PIL import Image
from verify_route import *

def run():
    count=0
    with tempfile.TemporaryDirectory() as tmp:
        root=pathlib.Path(tmp)
        def write(path,data):
            p=root/path;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(data);return sha(data)
        def save(path,obj):return write(path,json.dumps(obj).encode())
        def cmd(*args):return subprocess.check_output(['git','-C',str(root),*args],stderr=subprocess.DEVNULL).decode().strip()
        cmd('init');cmd('config','user.email','test@example.invalid');cmd('config','user.name','Synthetic fixture')
        source='precision/test.png'; asset=b'synthetic asset'; runtime='XuanliEngineering/Resources/test.png'; bind='XuanliEngineering/Sources/Test.swift'
        write(ARCHIVE+source,asset);write(runtime,asset);binding=write(bind,b'// synthetic binding\n')
        cmd('add','.');cmd('commit','-m','synthetic test');head=cmd('rev-parse','HEAD')
        route={'id':'test/route','mode':'raster_candidate','path':source,'sha256':sha(asset),'max_art_pt_at_3x':[40,40]}
        screen=EVIDENCE+'synthetic.png';(root/screen).parent.mkdir(parents=True);Image.new('RGB',(300,600)).save(root/screen)
        log=EVIDENCE+'test.log'; logsha=write(log,('XL_ROUTE_PASS id='+route['id']+' head='+head+'\n').encode())
        receipt=EVIDENCE+'receipt.json'; receiptsha=save(receipt,{'route_id':route['id'],'head_sha':head,'result':'pass','run_id':1,'job_id':2,'test_case':'synthetic','log':log,'log_sha256':logsha})
        rec={'id':route['id'],'mode':route['mode'],'reviewer':'SYNTHETIC ONLY','commit':head,'binding':bind,'binding_sha256':binding,'binding_line':1,'device':{'capture_kind':'physical_iphone','hardware_model':'iPhone synthetic','os_version':'test','display_scale':3},'evidence':screen,'evidence_sha256':sha((root/screen).read_bytes()),'art_box_px':[0,0,90,90],'rendered_art_pt':[30,30],'path':source,'sha256':sha(asset),'runtime_asset_path':runtime,'test_receipt':receipt,'test_receipt_sha256':receiptsha}
        assert check(root,route,rec);count+=1
        for patch in [{'mode':'native_candidate'},{'reviewer':''},{'commit':'abc'},{'binding_sha256':'0'*64},{'binding_line':999},{'evidence_sha256':'0'*64},{'art_box_px':[0,0,301,90]},{'rendered_art_pt':[31,30]},{'path':'wrong'},{'runtime_asset_path':'../test.png'},{'test_receipt_sha256':'0'*64},{'device':dict(rec['device'],display_scale=2)},{'art_box_px':[0,0,150,150],'rendered_art_pt':[50,50]}]:
            bad=dict(rec,**patch)
            try: check(root,route,bad)
            except (ValueError,KeyError,TypeError,AttributeError,OSError,subprocess.CalledProcessError):count+=1
            else:raise AssertionError(patch)
    print(f'{count}/{count} synthetic verifier checks passed; no real approval created')
if __name__=='__main__':run()
