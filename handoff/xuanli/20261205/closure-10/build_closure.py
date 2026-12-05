import json, hashlib, zipfile, io, math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
ROOT=Path(__file__).parent; BASE=ROOT.parent; old=BASE/'xuanli_precision'; entries=json.loads((old/'asset-manifest.json').read_text()); replacements={}; out=ROOT/'closure-10'; out.mkdir(exist_ok=True)
def digest(b):return hashlib.sha256(b).hexdigest()
def save(im,key,source,notes):
 p=out/'replacements'/key;p.parent.mkdir(parents=True,exist_ok=True);im.save(p,optimize=True);a=np.asarray(im.getchannel('A'));assert (a==0).any() and (a>0).any();replacements[key]={'path':str(p.relative_to(ROOT)),'sha256':digest(p.read_bytes()),'size':list(im.size),'alpha_zero':int((a==0).sum()),'source':source,'notes':notes,'max_pt_at_3x':[round(v/3,1) for v in im.size]}
with zipfile.ZipFile(BASE/'Xuanli_Muse_08_01_of_02.zip') as z:
 raw=z.read('supplement-08/atlases/ziwei.png'); atlas=Image.open(io.BytesIO(raw)).convert('RGBA')
 # Motif mapping explicitly selected, NOT by image order. Star 02 stays native until a matching circular armillary is reviewed.
 coords={1:(531,150),3:(339,150),4:(628,150),5:(725,150),6:(824,150),7:(923,150),8:(435,150),9:(339,241),10:(435,241),11:(531,241),12:(628,241),13:(725,241),14:(923,241)}
 for i,(x,y) in coords.items():
  s=atlas.width/1000; r=45; box=(round((x-r)*s),round((y-r)*s),round((x+r)*s),round((y+r)*s)); im=atlas.crop(box); mask=Image.new('L',im.size);ImageDraw.Draw(mask).ellipse((1,1,im.width-2,im.height-2),fill=255);mask=mask.filter(ImageFilter.GaussianBlur(.5));a=np.array(im);a[:,:,3]=(a[:,:,3].astype('uint16')*np.array(mask).astype('uint16')//255).astype('uint8');a[a[:,:,3]<8]=0;pad=Image.new('RGBA',(im.width+8,im.height+8));pad.paste(Image.fromarray(a),(4,4));save(pad,f'ziwei_stars/star_{i:02d}.png',{'archive':'supplement-08/atlases/ziwei.png','sha256':digest(raw),'box_px':list(box)},'装饰候选，原生文字为权威。破军使用新龙纹，与旧旗纹不同，需视觉确认。' if i==14 else '沿用原语义装饰主题；真实星名由引擎渲染。')
# Original deterministic raster art, not image upscaling. Native check controls still preferable for accessibility.
for name,state in [('check_empty','empty'),('check_green','checked'),('check_gold','gold'),('check_disabled','disabled'),('check_minus','minus'),('check_error','error')]:
 N=576;im=Image.new('RGBA',(N,N));d=ImageDraw.Draw(im);d.rounded_rectangle((56,56,520,520),radius=90,fill='#69451e',outline='#f8d991',width=15);d.rounded_rectangle((72,72,504,504),radius=77,fill='#d5ad60'); col={'empty':'#f5e4bd','checked':'#255940','gold':'#a7782e','disabled':'#a79f8c','minus':'#255940','error':'#8c2723'}[state];d.rounded_rectangle((88,88,488,488),radius=65,fill=col,outline='#fff1c4',width=5)
 if state in ('checked','gold'):d.line([(176,286),(251,359),(410,195)],fill='#fff4ca',width=50,joint='curve')
 if state=='minus':d.rounded_rectangle((171,265,405,311),radius=23,fill='#fff4ca')
 if state=='error':
  d.line([(186,186),(390,390)],fill='#fff4ca',width=46);d.line([(390,186),(186,390)],fill='#fff4ca',width=46)
 save(im.resize((144,144),Image.Resampling.LANCZOS),'fengshui/'+name+'.png',{'type':'procedural','script':'build_closure.py'},'48pt@3x，装饰图层；选中状态与可访问性由原生控制。')
for name,c in [('needle_red','#a21e24'),('needle_gold','#dba849')]:
 im=Image.new('RGBA',(256,768));d=ImageDraw.Draw(im);d.polygon([(128,24),(190,380),(128,744),(66,380)],fill='#805124',outline='#e9b962',width=8);d.polygon([(128,39),(179,380),(128,380)],fill=c);d.polygon([(128,39),(77,380),(128,380)],fill='#ffdaa0' if name=='needle_gold' else '#e85b49');d.polygon([(77,388),(128,729),(179,388)],fill='#f4e3ad');d.ellipse((91,344,165,418),fill='#b38336',outline='#ffdf83',width=8);d.ellipse((110,363,146,399),fill='#fff2c0');save(im.resize((96,288),Image.Resampling.LANCZOS),'fengshui/'+name+'.png',{'type':'procedural','script':'build_closure.py'},'中心轴对称；真实方向由传感器与原生旋转控制，不含刻度。')
# Native-drawn loader can be animated in SwiftUI; this static sprite is for decorative use only.
im=Image.new('RGBA',(576,576));d=ImageDraw.Draw(im)
for i in range(12):
 a=2*math.pi*i/12; x=288+200*math.sin(a); y=288-200*math.cos(a); r=21;d.ellipse((x-r,y-r,x+r,y+r),fill=(232,183,84,round(45+210*(i+1)/12)))
save(im.resize((144,144),Image.Resampling.LANCZOS),'system/loading_dots.png',{'type':'procedural','script':'build_closure.py'},'静态装饰候选；转动和减少动态效果由原生实现。')
report=[]
for row in entries:
 p=old/row['path']; im=Image.open(p);im.load();assert digest(p.read_bytes())==row['sha256'] and list(im.size)==row['size'];key=row['path'].removeprefix('independent/');risk=row['edge_opaque_fraction']>.08 or min(row['size'])<76
 if key in replacements: decision='replacement_candidate'
 elif risk and (row['group'] in ('ai',) or 'button' in row['name'] or 'strength_' in row['name'] or key=='ziwei_stars/star_02.png' or key=='bazi/five_elements_center.png'): decision='native_render_preferred'
 elif risk:decision='manual_visual_or_scale_review'
 else:decision='candidate_needs_binding_review'
 report.append({'original':row['path'],'sha256':row['sha256'],'size':row['size'],'risk':risk,'edge_metric':row['edge_opaque_fraction'],'max_pt_at_3x':[round(v/3,1) for v in row['size']],'decision':decision,'replacement':replacements.get(key)})
assert len(report)==196
(out/'closure-audit.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n');(out/'replacement-manifest.json').write_text(json.dumps(list(replacements.values()),ensure_ascii=False,indent=2)+'\n')
from collections import Counter
print('count',len(report),'risk',sum(x['risk'] for x in report),'replacement',len(replacements),'decisions',Counter(x['decision'] for x in report),'risk decisions',Counter(x['decision'] for x in report if x['risk']))
print('manual', [x['original'] for x in report if x['decision']=='manual_visual_or_scale_review'])
