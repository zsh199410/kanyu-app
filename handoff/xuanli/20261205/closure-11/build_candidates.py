from pathlib import Path
from PIL import Image,ImageDraw,ImageFilter
import json,hashlib,shutil,zipfile,math
import numpy as np
B=Path('/mnt/data'); R=B/'xuanli_11'; O=R/'closure-11'; O.mkdir(parents=True,exist_ok=True)
S=O/'sources'; S.mkdir(exist_ok=True)
for name,src in [('ziwei_detail','紫金星宫华彩图标集.png'),('fengshui_detail','风水金玉九宫格图标集.png')]: shutil.copyfile(B/src,S/(name+'.png'))
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
rows=[]
def save(im,rel,src,notes,original=None):
 p=O/rel;p.parent.mkdir(parents=True,exist_ok=True);im.save(p,optimize=True);im=Image.open(p);im.load();a=np.array(im.getchannel('A'));assert (a==0).any() and (a>0).any(); rec={'path':rel,'sha256':sha(p),'bytes':p.stat().st_size,'size':list(im.size),'alpha_zero':int((a==0).sum()),'alpha_opaque_edge_pixels':int(sum((x>=240).sum() for x in [a[0],a[-1],a[:,0],a[:,-1]])),'source':src,'max_canvas_pt_at_3x':[round(x/3,1) for x in im.size],'max_art_pt_at_3x':[round(x/3,1) for x in (im.getbbox()[2]-im.getbbox()[0],im.getbbox()[3]-im.getbbox()[1])], 'status':'candidate_pending_visual_and_binding','notes':notes,'replaces':original};rows.append(rec);return rec

def crop(src,box,rel,notes,original=None,base=(1408,1056),circle=False):
 im=Image.open(src).convert('RGBA'); x0,y0,x1,y1=box; box=(math.floor(x0*im.width/base[0]),math.floor(y0*im.height/base[1]),math.ceil(x1*im.width/base[0]),math.ceil(y1*im.height/base[1])); a=np.array(im.crop(box));a[a[:,:,3]<12]=0
 if circle:
  h,w=a.shape[:2];m=Image.new('L',(w,h));ImageDraw.Draw(m).ellipse((1,1,w-2,h-2),fill=255);a[:,:,3]=(a[:,:,3].astype(np.uint16)*np.asarray(m.filter(ImageFilter.GaussianBlur(.7))).astype(np.uint16)//255).astype(np.uint8)
 a[a[:,:,3]==0]=0; im=Image.fromarray(a);p=Image.new('RGBA',(im.width+12,im.height+12));p.paste(im,(6,6));return save(p,rel,{'file':src.name,'sha256':sha(src),'crop_px':list(box)},notes,original)
z=S/'ziwei_detail.png';f=S/'fengshui_detail.png'
for name,box in [('cosmic_pavilion',(4,0,488,478)),('moon_pavilion',(503,32,933,455)),('armillary',(945,8,1407,480)),('cloud_purple',(52,491,626,699)),('nebula',(638,483,1386,702))]:crop(z,box,'layers/ziwei/'+name+'.png','独立装饰，禁止用作计算盘面。','independent/ziwei/cloud_purple_right.png' if name=='cloud_purple' else None)
for i,(name,x0,x1) in enumerate([('sun',10,213),('moon',215,411),('palace',413,608),('scales',610,806),('scroll',807,1000),('spear',1002,1199),('phoenix',1201,1405)]):crop(z,(x0,718,x1,934),'layers/ziwei/motif_'+name+'.png','仅装饰主题，星名与宫位由引擎显示。',circle=True)
for name,box in [('empty',(158,48,423,314)),('checked',(575,49,844,315)),('focus',(934,7,1280,333)),('disabled',(156,344,425,607)),('disabled_checked',(572,340,844,609)),('error',(967,343,1274,606)),('needle_red',(100,625,465,1018)),('needle_gold',(499,623,861,1018)),('loader',(894,622,1350,1038))]:crop(f,box,'layers/fengshui/'+name+'.png','装饰状态参考；交互由原生控件绘制。斜向艺术指针不作为实测方位基准。' if 'needle' in name else '装饰状态候选；实际状态、点击、动画与无障碍由原生控制。')
# Risk 16: retain semantic originals; use edge masks and correct size limits. No upscaling.
audit=json.load(open(B/'xuanli_closure/closure-10/closure-audit.json')); manual=[x for x in audit if x['decision']=='manual_visual_or_scale_review']; dispositions=[]
for x in manual:
 path=x['original']; key=path.removeprefix('independent/'); name=Path(path).stem
 if name=='cloud_purple_right':
  rec=next(r for r in rows if r['replaces']==path);dispositions.append({'original':path,'decision':'alternate_candidate','replacement':rec['path'],'reason':'更大独立紫云层；须确认定版轮廓，不自动绑定'});continue
 old=B/'xuanli_precision'/path;assert sha(old)==x['sha256'];im=Image.open(old).convert('RGBA');a=np.array(im);h,w=a.shape[:2]
 # preserve motif. Circular portraits/rat are masked; noncircular artwork uses a narrow edge taper only if necessary.
 if key.startswith(('zodiac/','profiles/')):
  m=Image.new('L',(w,h));ImageDraw.Draw(m).ellipse((2,2,w-3,h-3),fill=255);m=np.array(m.filter(ImageFilter.GaussianBlur(.65)))
 else:
  yy,xx=np.indices((h,w));edge=np.minimum.reduce([xx,yy,w-1-xx,h-1-yy]);m=np.clip(edge/3,0,1)*255
 a[:,:,3]=(a[:,:,3].astype(np.uint16)*m.astype(np.uint16)//255).astype(np.uint8);a[a[:,:,3]<12]=0;a[a[:,:,3]==0]=0
 p=Image.new('RGBA',(w+12,h+12));p.paste(Image.fromarray(a),(6,6));rec=save(p,'risk16/'+key,{'file':path,'sha256':sha(old)},'保留原语义图；边缘清理不等于高清重绘。仅限原像素可承载尺寸；超过限值优先原生/旧已验证高清资源，禁止放大冒充高清。',path)
 if key.startswith('reports/'):decision='thumbnail_only_fullsize_blocked'
 elif name in ('fx_vortex','fx_horizontal'):decision='native_animation_preferred_static_candidate'
 elif name in ('empty_pavilion','ai_tool','backup_tool'):decision='thumbnail_or_native_symbol'
 else:decision='edge_refined_small_candidate'
 dispositions.append({'original':path,'decision':decision,'replacement':rec['path'],'reason':rec['notes'],'max_art_pt_at_3x':rec['max_art_pt_at_3x']})
assert len(dispositions)==16 and len(rows)==36
(O/'manifest.json').write_text(json.dumps({'release_ready':False,'sources':[{'path':str(p.relative_to(O)),'sha256':sha(p),'bytes':p.stat().st_size,'size':list(Image.open(p).size)} for p in sorted(S.glob('*.png'))],'independent':rows,'risk16':dispositions},ensure_ascii=False,indent=2)+'\n')
# Preview 36 output files against both light and dark backgrounds, no enlargement for QA.
W=900; cell=150; H=math.ceil(len(rows)/6)*160; sheet=Image.new('RGB',(W,H),'#e8d9be');d=ImageDraw.Draw(sheet)
for i,r in enumerate(rows):
 im=Image.open(O/r['path']).convert('RGBA');im.thumbnail((140,120));x=i%6*cell;y=i//6*160;d.rectangle((x,y,x+149,y+121),fill='#342548' if i%2 else '#e8d9be');sheet.paste(im,(x+(150-im.width)//2,y+(120-im.height)//2),im);d.text((x+3,y+123),Path(r['path']).stem[:23],fill='#2e241d');d.text((x+3,y+138),str(r['size']),fill='#2e241d')
sheet.save(O/'preview.jpg',quality=90)
print('source',len(list(S.glob('*.png'))),'crops',len(rows),'risk',len(dispositions))
