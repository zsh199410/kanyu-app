from pathlib import Path
from PIL import Image, ImageCms, ImageDraw, ImageFont
import cairosvg, numpy as np, hashlib, json, zipfile, io
root=Path('/mnt/data/Sansu_GPT_Batch9_9_Engineering_Candidates'); root.mkdir(exist_ok=True)
(root/'source').mkdir(exist_ok=True);(root/'png').mkdir(exist_ok=True)
profile=ImageCms.ImageCmsProfile(ImageCms.createProfile('sRGB')).tobytes()
D='''<defs><linearGradient id="gold" x1="0" y1="0" x2="0.7" y2="1"><stop stop-color="#fff0b4"/><stop offset=".3" stop-color="#d6ad62"/><stop offset=".55" stop-color="#82552e"/><stop offset=".78" stop-color="#e9c783"/><stop offset="1" stop-color="#a07138"/></linearGradient><linearGradient id="jade" x2="0.5" y2="1"><stop stop-color="#c1ded1"/><stop offset=".45" stop-color="#6d9d8c"/><stop offset="1" stop-color="#235a55"/></linearGradient><linearGradient id="cream" x2="0.3" y2="1"><stop stop-color="#fff7e5"/><stop offset="1" stop-color="#e2c797"/></linearGradient><linearGradient id="red" x2="0.4" y2="1"><stop stop-color="#b9664a"/><stop offset="1" stop-color="#6c2729"/></linearGradient><linearGradient id="mist" x2="0" y2="1"><stop stop-color="#90b2a1"/><stop offset="1" stop-color="#e7eee1" stop-opacity=".15"/></linearGradient><linearGradient id="mount" x2="0.1" y2="1"><stop stop-color="#285c55"/><stop offset=".58" stop-color="#6b9a88"/><stop offset="1" stop-color="#c9dace"/></linearGradient><radialGradient id="celadon"><stop stop-color="#edf3dd"/><stop offset=".7" stop-color="#d8e8d3"/><stop offset="1" stop-color="#83aa98"/></radialGradient></defs>'''
cloud='M 36 184 C 1 147 29 110 75 112 C 60 55 117 28 159 61 C 189 -6 289 4 309 70 C 377 30 434 83 415 129 C 482 117 513 155 485 193 C 459 223 401 215 352 212 C 274 204 230 244 162 225 C 117 209 83 233 36 184 Z'
spiral='M79 112 C119 85 170 113 152 153 C139 181 97 173 103 150 C108 138 124 139 128 151 M159 61 C208 40 266 78 251 123 C238 157 189 152 190 125 C191 106 218 104 221 124 M309 70 C347 51 389 83 374 119 C363 148 330 143 333 125 M352 212 C305 187 260 187 239 205'
def C(x,y,s=1,fill='cream',op=1):return f'<g transform="translate({x} {y}) scale({s} {abs(s)})" opacity="{op}"><path d="{cloud}" fill="url(#{fill})" stroke="#795b35" stroke-width="8"/><path d="{cloud}" fill="none" stroke="url(#gold)" stroke-width="5"/><path d="{spiral}" fill="none" stroke="#b28a4c" stroke-width="4" stroke-linecap="round"/></g>'
def knot(x,y,s=1,fill='jade'):
 return f'<g transform="translate({x} {y}) scale({s})"><path d="M0 -78 78 0 0 78 -78 0Z" fill="url(#{fill})" stroke="#79552c" stroke-width="9"/><path d="M0 -66 66 0 0 66 -66 0Z M-43 -43 43 -43 43 43 -43 43Z" fill="none" stroke="url(#gold)" stroke-width="9" stroke-linejoin="round"/><circle r="15" fill="url(#gold)"/></g>'
def corner(x,y,s=1,fill='jade'):
 return f'<g transform="translate({x} {y}) scale({s})"><path d="M0 860 V0 H860 L810 38 H80 V810Z" fill="url(#{fill})" stroke="url(#gold)" stroke-width="7"/><path d="M25 680V25H680 M50 470V50H470" stroke="#e2bc76" stroke-width="7" fill="none"/><path d="M78 350V78H350V155H155V265H265V190H190" stroke="url(#gold)" stroke-width="15" stroke-linejoin="round" fill="none"/>{C(86,63,.66,"cream")}{C(51,190,.35,fill)}</g>'
def landscape():
 return '''<path d="M35 685 174 532 250 585 382 335 430 437 510 358 672 590 766 479 990 689 L990 819 H35Z" fill="url(#mist)"/><path d="M35 766 Q104 686 166 585 L217 615 316 408 363 489 411 451 495 655 557 617 643 712 710 639 794 761 990 802V866H35Z" fill="url(#mount)" stroke="#b59a61" stroke-width="3"/><path d="M316 408 302 536 338 516 363 489 M217 615 256 674 277 645 M411 451 409 551 450 592 M643 712 676 756" stroke="#d1b881" stroke-width="3" fill="none" opacity=".8"/><path d="M46 850 Q220 781 393 854 T711 850 T988 816" fill="none" stroke="#f2f0dd" stroke-width="22" stroke-linecap="round" opacity=".9"/><path d="M535 420 Q528 554 590 632 Q647 705 602 791" stroke="#e7efe7" stroke-width="19" opacity=".9" fill="none" stroke-linecap="round"/><path d="M65 873 Q267 820 466 886 T958 866" stroke="#81a69b" stroke-width="4" fill="none"/>'''
assets={}
def add(id,name,w,h,body,notes):
 svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{D}{body}</svg>'
 p=root/'source'/f'{id}_{name}.svg';p.write_text(svg)
 out=root/'png'/f'{id}_{name}.png'; im=Image.open(io.BytesIO(cairosvg.svg2png(bytestring=svg.encode()))).convert('RGBA');im.save(out,icc_profile=profile)
 assets[id]=(out,notes,'original SVG rendered at target resolution',p)
add('Q12','qimen_footer',1024,1024,f'<g transform="translate(0 280)"><path d="M45 230 Q150 150 267 230 T512 230 T757 230 T979 230 L979 280 Q860 325 757 280 T512 280 T267 280 T45 280Z" fill="url(#red)" stroke="url(#gold)" stroke-width="9"/>{C(45,83,.78,"red")}{C(979,83,-.78,"red")}{knot(512,249,1.05,"red")}<path d="M70 306H954" stroke="url(#gold)" stroke-width="5"/></g>','奇门页脚：朱砂铜纹；对称横饰，不含排盘信息。')
add('F10','fengshui_improvement',1024,1024,'''<ellipse cx="512" cy="820" rx="411" ry="44" fill="#254c43" opacity=".12"/><path d="M100 730H925L886 798H141Z" fill="#9e7652" stroke="url(#gold)" stroke-width="8"/><path d="M162 794V860H187V794M837 794V860H862V794" stroke="#9e7652" stroke-width="15"/><g fill="none" stroke="#426b51" stroke-width="10" stroke-linecap="round"><path d="M408 520Q372 260 451 111M430 517Q530 261 680 200M402 520Q269 301 188 254M435 515Q467 298 459 216"/></g>'''+''.join(f'<g transform="translate({x} {y}) rotate({a})"><path d="M0 0Q-44 -54 0 -135Q46 -54 0 0Z" fill="url(#jade)" stroke="#b59a61" stroke-width="2"/><path d="M0 0V-112" stroke="#d1c18b" stroke-width="2"/></g>' for x,y,a in [(435,230,-46),(451,170,41),(510,326,65),(556,279,31),(292,335,-60),(245,290,-54),(460,300,10),(370,369,-45),(625,237,55)])+'''<path d="M300 485Q286 510 310 546L325 606Q245 660 306 727H532Q602 655 520 606L536 546Q555 510 540 485Z" fill="url(#jade)" stroke="url(#gold)" stroke-width="7"/><ellipse cx="420" cy="485" rx="120" ry="24" fill="#345c50" stroke="url(#gold)" stroke-width="7"/><path d="M318 651Q420 614 524 651M329 685Q420 651 514 685" fill="none" stroke="#c2d9bb" stroke-width="5"/><g transform="translate(608 627) rotate(-4)"><rect width="235" height="48" rx="6" fill="#e8d8b2" stroke="#a57842" stroke-width="5"/><path d="M15 9H220M15 38H220" stroke="#c7ac79" stroke-width="2"/><rect y="49" width="235" height="45" rx="5" fill="#477669" stroke="url(#gold)" stroke-width="5"/></g>''','青瓷花器、绿植、书案；静物矢量插画候选。')
add('F11','fengshui_celadon_card',1536,1024,'''<rect width="1536" height="1024" fill="url(#celadon)"/><rect x="26" y="26" width="1484" height="972" rx="48" fill="none" stroke="#8d7650" stroke-width="3"/><rect x="38" y="38" width="1460" height="948" rx="38" fill="none" stroke="url(#gold)" stroke-width="8"/><rect x="57" y="57" width="1422" height="910" rx="29" fill="none" stroke="#8ca991" stroke-width="2"/><g transform="translate(550 560) scale(.96 .48)" opacity=".22">'''+landscape()+'''</g>'''+C(30,65,.43,'cream',.72)+C(1506,65,-.43,'cream',.72),'完整青瓷卡片背景；中心留白，可叠加原生文字。')
add('F12','fengshui_landscape_footer',1024,1024,landscape()+C(30,750,.45,'cream',.87)+C(990,755,-.4,'cream',.87),'青绿山水页脚；透明上半区。')
add('S01','shared_cloud',1024,1024,C(105,320,1.6,'cream')+C(370,502,1.02,'jade')+'<path d="M130 650Q300 770 490 674T890 663" stroke="url(#gold)" stroke-width="8" fill="none" stroke-linecap="round"/>','祥云装饰，金线青玉配色。')
add('S05','shared_corner',1024,1024,corner(70,70,1,'jade'),'古典回纹角饰，可镜像复用。')
add('S06','shared_divider',1024,1024,'<path d="M50 512H430M594 512H974" stroke="#8e633b" stroke-width="12" stroke-linecap="round"/><path d="M50 512H430M594 512H974" stroke="url(#gold)" stroke-width="7"/>'+knot(512,512,.83)+'<circle cx="50" cy="512" r="11" fill="url(#gold)"/><circle cx="974" cy="512" r="11" fill="url(#gold)"/>','金线如意结分隔线；透明画布。')
body=''
for row in range(4):
 y=410+row*104
 for col in range(5):
  x=-150+col*245+(122 if row%2 else 0)
  body+=f'<path d="M{x} {y+100} A122 122 0 0 1 {x+244} {y+100} L{x+244} {y+133}H{x}Z" fill="url(#jade)" stroke="#b49050" stroke-width="4"/>'
  for r in (98,74,50):body+=f'<path d="M{x+122-r} {y+100} A{r} {r} 0 0 1 {x+122+r} {y+100}" fill="none" stroke="#ead9a0" stroke-width="4"/>'
add('S07','shared_wave',1024,1024,f'<defs><clipPath id="waveclip"><rect x="42" y="285" width="940" height="580" rx="75"/></clipPath></defs><g clip-path="url(#waveclip)">{body}</g>','传统青海波纹；矢量图案。')
# native-resolution procedural texture, deterministic with editable source script
w,h=1536,1024
rng=np.random.default_rng(20261130)
noise=np.zeros((h,w),dtype=np.float32)
for grid,amp in [(8,4.5),(32,2.4),(110,1.9),(400,1.5)]:
 a=rng.normal(0,1,(max(2,int(grid*h/w)),grid)); a=np.uint8(np.clip(128+a*23,0,255)); noise+=(np.asarray(Image.fromarray(a).resize((w,h),Image.Resampling.BICUBIC),dtype=np.float32)-128)/23*amp
noise+=rng.normal(0,.85,(h,w))
Y,X=np.mgrid[:h,:w]; edge=((X-w/2)/(w/2))**2+((Y-h/2)/(h/2))**2
arr=np.stack([243+noise-edge*3,234+noise-edge*5,211+noise-edge*7],axis=-1).clip(0,255).astype('uint8'); im=Image.fromarray(arr,'RGB');p=root/'png/S08_shared_paper.png';im.save(p,icc_profile=profile)
assets['S08']=(p,'完整宣纸底纹，非贴片；无印章、文字。','native procedural texture, no upscaling',None)
# visual preview on two backgrounds
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',22); preview=Image.new('RGB',(1200,960),'#f4efe5');d=ImageDraw.Draw(preview)
manifest=[]
for i,(id,(p,notes,method,src)) in enumerate(assets.items()):
 im=Image.open(p);im.verify();im=Image.open(p);a=im.convert('RGBA').getchannel('A'); ar=np.asarray(a); transparent=int((ar==0).sum());opaque=int((ar==255).sum()); assert im.info.get('icc_profile'); assert (transparent>0 and opaque>0) if id not in ('F11','S08') else opaque==im.width*im.height
 for j,bg in enumerate(('#f8f3e7','#172c32')):
  x=(i%3)*400+j*200;y=(i//3)*320;tile=Image.new('RGBA',(194,282),bg); thumb=im.convert('RGBA');thumb.thumbnail((184,268));tile.alpha_composite(thumb,((194-thumb.width)//2,(282-thumb.height)//2));preview.paste(tile.convert('RGB'),(x+3,y+3));
 d.text(((i%3)*400+12,(i//3)*320+288),id+' '+str(im.width)+'x'+str(im.height),font=font,fill='#233b36')
 manifest.append(dict(id=id,path=str(p.relative_to(root)),source=str(src.relative_to(root)) if src else 'source/render_assets.py',size=list(im.size),mode=im.mode,transparent_pixels=transparent,opaque_pixels=opaque,sha256=hashlib.sha256(p.read_bytes()).hexdigest(),method=method,notes=notes,status='engineering candidate; native app visual acceptance pending'))
preview.save(root/'preview.png'); (root/'asset-manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)); (root/'source/render_assets.py').write_text(Path(__file__).read_text());(root/'README.txt').write_text('9 original engineering candidates. SVG assets rasterized at target dimensions; S08 native procedural texture. Not generated illustrations or final visual approval. S02–S04 not included. No upscaling. F11 and S08 intentionally opaque. Review against locked reference on device before integration.\n')
files=sorted(p for p in root.rglob('*') if p.is_file() and p.name!='SHA256SUMS.txt');(root/'SHA256SUMS.txt').write_text(''.join(f'{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.relative_to(root)}\n' for p in files));z=root.with_suffix('.zip');
with zipfile.ZipFile(z,'w',zipfile.ZIP_DEFLATED) as f:
 for p in sorted(root.rglob('*')):
  if p.is_file():f.write(p, str(p.relative_to(root)))
with zipfile.ZipFile(z) as f:
 assert f.testzip() is None
 for m in manifest: assert hashlib.sha256(f.read(m['path'])).hexdigest()==m['sha256']
print(z,z.stat().st_size,hashlib.sha256(z.read_bytes()).hexdigest());print([(m['id'],m['size'],m['mode'],m['transparent_pixels']) for m in manifest])
