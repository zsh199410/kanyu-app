from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import label as connected_label, binary_dilation
import numpy as np, json, hashlib, math, sys
root=Path(__file__).resolve().parent
src=Path(sys.argv[1]) if len(sys.argv)>1 else root.parent/'xuanli_final_supplement/refined'
out=root/'independent'; out.mkdir(exist_ok=True)
rows=[]; specs=[]
# All coordinates refer to a 1000x750 preview. Preserve original resolution.
def add(sheet,group,name,box,shape='rect',meaning=None):
 specs.append(dict(sheet=sheet,group=group,name=name,box=box,shape=shape,meaning=meaning))
def many(sheet,group,txt):
 for line in txt.strip().splitlines():
  n,*v=line.split(); add(sheet,group,n,tuple(map(int,v)))
def discs(sheet,group,names,centers,y,r,labels=None):
 for i,(name,c) in enumerate(zip(names,centers)):
  add(sheet,group,name,(c-r,y-r,c+r,y+r),'circle',labels[i] if labels else None)
H='home_bazi_atlas'; Z='ziwei_atlas'; Q='qimen_atlas'; F='fengshui_ai_atlas'
many(H,'home', '''theme_general 8 5 165 118
theme_wellness 166 5 313 118
theme_personal_chart 315 5 458 118
motif_armillary_card 461 5 602 118
motif_plum_card 605 5 734 118
motif_books_card 736 5 866 118
motif_lotus_lantern_card 867 5 992 118''')
animals=['rat','ox','tiger','rabbit','dragon','snake','horse','goat','monkey','rooster','dog','pig']; zodiac=list('鼠牛虎兔龙蛇马羊猴鸡狗猪'); branches=list('子丑寅卯辰巳午未申酉戌亥')
discs(H,'zodiac',animals,[48,134,219,302,385,468,550,633,714,795,878,960],162,37,[a+b for a,b in zip(branches,zodiac)])
terms=['立春','雨水','惊蛰','春分','清明','谷雨','立夏','小满','芒种','夏至','小暑','大暑','立秋','处暑','白露','秋分','寒露','霜降','立冬','小雪','大雪','冬至','小寒','大寒']
# Motifs are decorative assignments, not historical/astronomical proof; seasonal motifs imperfect.
for i,y in enumerate([244,321]):
 discs(H,'solar_terms',[f'term_{j+1:02d}' for j in range(i*12,i*12+12)],[55,137,219,300,381,460,540,620,701,781,861,943],y,35,terms[i*12:i*12+12])
gods=['比肩','劫财','食神','伤官','偏财','正财','七杀','正官','偏印','正印']
for i,(label,x) in enumerate(zip(gods,[57,156,254,350,449,547,646,745,842,942])): add(H,'ten_gods',f'god_{i+1:02d}',(x-40,362,x+40,430),'rect',label)
many(H,'bazi', '''four_pillars_blank 8 435 300 556
five_elements_center 591 467 641 519
five_elements_ring_decorative 522 459 589 529
strength_partial_fill_reference 711 526 869 545
jade_panel 8 559 222 663
paper_landscape_panel 229 559 434 663
paper_cloud_panel 440 559 615 663''')
many(H,'shared','''button_jade 619 555 771 596
button_paper 619 596 771 635
button_red 619 635 771 673
seal_red_blank 782 570 821 650
seal_red_blank_alt 827 570 866 650
mountain_waterfall_footer 4 665 270 742
mountain_mist_footer 475 676 732 740
mountain_jade_footer 740 678 994 740''')
many(Z,'ziwei','''wheel_outer_ring 273 5 414 146
wheel_inner_glow 415 15 525 139
wheel_sector_sample 286 149 346 226
wheel_background_decorative 4 1 282 255
orbit_gold_purple 757 12 879 139
orbit_gold_glow 885 15 990 137
moon_pavilion_card 5 427 305 549
constellation_card 309 427 483 549
scroll_card 486 425 778 549
purple_glass_card 784 422 882 563
paper_glass_card 891 421 994 562
button_gold 12 559 192 613
button_purple 199 559 376 614
button_purple_light 383 559 557 614
moon_pavilion 3 615 230 743
moon 231 626 332 738
cloud_purple_left 338 625 466 676
cloud_purple_right 471 625 581 674
nebula 583 629 805 740
star_glow 807 623 862 691
star_cluster 867 628 987 681''')
# do not reuse generated wheel sectors as authoritative geometry; draw 12 exact native sectors.
stars=['紫微','天机','太阳','武曲','天同','廉贞','天府','太阴','贪狼','巨门','天相','天梁','七杀','破军']
discs(Z,'ziwei_stars',[f'star_{i+1:02d}' for i in range(14)],[46,120,191,262,332,401,471,540,610,680,749,819,888,957],295,35,stars)
many(Q,'qimen','''gold_dragon 3 1 359 225
strategist 329 1 610 222
nine_grid_blank 620 9 800 192
nine_grid_decorative_center 810 9 990 192
nine_grid_highlight_reference 623 199 802 380
nine_grid_dark_decorative 810 201 990 376
center_taiji 159 495 235 578
button_jade 488 505 567 542
button_paper 570 505 644 542
button_red 646 505 727 542
button_paper_alt 730 505 801 542
fx_vortex 3 586 133 699
fx_fire_ring 148 586 275 700
fx_pillar_ring 274 585 406 704
fx_pillar 407 585 486 734
fx_twin_pillar 487 590 581 690
fx_sweep 584 588 744 697
fx_particles 750 594 877 648
fx_star 874 620 992 669
fx_horizontal 244 705 401 738
mountain_footer 788 669 994 741''')
doors=['休门','生门','伤门','杜门','景门','死门','惊门','开门']
discs(Q,'qimen_doors',[f'door_{i+1:02d}' for i in range(8)],[46,126,204,281,359,435,507,580],263,36,doors)
many(F,'fengshui','''needle_red 786 80 814 172
needle_gold 815 80 837 172
compass_rose 865 8 940 82
floorplan_outline_icon 11 223 128 318
floorplan_grid_icon 140 222 258 318
floorplan_nine_decor 262 220 373 316
check_empty 737 317 762 343
check_green 774 317 798 343
check_gold 809 317 834 343
check_disabled 845 317 870 343
check_minus 879 317 905 343
check_error 915 317 940 343
jade_button 731 347 809 376
paper_button 812 347 896 376
red_button 899 347 984 376
jade_button_ornate 727 381 812 416
paper_button_ornate 814 381 897 416
red_button_ornate 900 381 985 416''')
many(F,'ai','''model_cube 14 422 80 490
model_chip 84 423 167 489
model_layers 169 422 235 491
model_taiji_chip 240 423 306 490
knowledge_graph 309 427 380 488
model_download 383 435 424 477
model_upload 426 435 469 477
model_refresh 470 435 512 477
model_import 513 435 555 477
model_success 557 435 595 477
model_security 597 435 632 477
cloud_download 636 435 674 471
cloud_upload 675 435 714 471
cloud_sync 715 435 745 471''')
discs(F,'profiles',['avatar_male','avatar_female','avatar_empty','avatar_sun','avatar_moon','avatar_mountains'],[36,94,148,202,252,302],519,27)
many(F,'profiles','''profile_blank_1 331 487 417 565
profile_blank_2 420 487 507 565
profile_blank_3 510 487 609 565''')
many(F,'reports','''cover_jade 615 483 670 563
cover_crimson 674 483 732 563
cover_purple 735 483 790 563
poster_landscape 793 465 857 564
poster_celestial 859 465 926 564
poster_plum 928 465 995 564''')
many(F,'palm','''left_palm_guide 3 556 68 660
right_palm_guide 71 556 134 660
palm_line_outline 136 558 202 655
palm_lines_decor 205 559 262 662''')
many(F,'system','''empty_pavilion 262 567 342 650
checklist 344 567 427 650
ai_tool 429 567 510 650
search_report 512 567 592 650
backup_tool 594 567 675 650
backup_database 19 662 82 723
backup_download 87 662 154 722
backup_upload 157 662 220 722
loading_hourglass 241 655 355 742
loading_dots 359 674 397 711
success_illustration 401 653 516 741
offline_illustration 518 658 639 741
error_illustration 641 652 772 741''')
# QA and clean low-alpha noise while retaining original dimensions; circles get elliptical masks to exclude neighbors.
for s in specs:
 im=Image.open(src/(s['sheet']+'.png')).convert('RGBA'); sx=im.width/1000; sy=im.height/750; x0,y0,x1,y1=s['box']; box=(math.floor(x0*sx),math.floor(y0*sy),math.ceil(x1*sx),math.ceil(y1*sy)); crop=im.crop(box); a=np.array(crop); a[:,:,3][a[:,:,3]<=12]=0
 if s['shape']=='circle':
  mask=Image.new('L',crop.size); d=ImageDraw.Draw(mask); d.ellipse((0,0,crop.width-1,crop.height-1),fill=255); m=np.asarray(mask.filter(ImageFilter.GaussianBlur(.65))).astype(np.uint16); a[:,:,3]=(a[:,:,3].astype(np.uint16)*m//255).astype(np.uint8)
 # Isolate selected artwork by excluding adjacent-cell residues. Polygon coordinates
 # are in atlas preview space. No opaque content is reconstructed.
 polygons={
  ('qimen','gold_dragon'):[(3,1),(359,1),(359,95),(325,129),(321,225),(3,225)],
  ('qimen','strategist'):[(359,1),(610,1),(610,222),(329,222),(329,135),(359,100)],
 }
 poly=polygons.get((s['group'],s['name']))
 if poly:
  mask=Image.new('L',crop.size); ImageDraw.Draw(mask).polygon([(round(x*sx-box[0]),round(y*sy-box[1])) for x,y in poly],fill=255)
  a[:,:,3]=(a[:,:,3].astype(np.uint16)*np.asarray(mask.filter(ImageFilter.GaussianBlur(.8))).astype(np.uint16)//255).astype(np.uint8)
 # Remove isolated neighboring fragments only on the inspected affected candidates.
 clean={'moon','cloud_purple_right','mountain_waterfall_footer','mountain_mist_footer','fx_vortex','fx_sweep','fx_particles','fx_star','mountain_footer','cloud_upload','cloud_sync','avatar_sun','avatar_moon','avatar_mountains','error_illustration','gold_dragon','strategist'}
 if s['name'] in clean:
  labels,n=connected_label(a[:,:,3]>36)
  if n:
   sizes=np.bincount(labels.ravel()); sizes[0]=0; keep=labels==sizes.argmax(); keep=binary_dilation(keep,iterations=4); a[:,:,3][~keep]=0
 a[a[:,:,3]==0,:3]=0
 # preserve original artwork; two-pixel transparent gutter, not invented high-resolution details
 crop=Image.fromarray(a); padded=Image.new('RGBA',(crop.width+4,crop.height+4)); padded.paste(crop,(2,2)); path=out/s['group']/(s['name']+'.png'); path.parent.mkdir(exist_ok=True); padded.save(path,optimize=True)
 aa=a[:,:,3]; boundary=np.concatenate([aa[0],aa[-1],aa[:,0],aa[:,-1]]); boundary_high=float((boundary>100).mean());
 status='review_edge_or_scale' if boundary_high>.08 or min(crop.size)<72 else 'candidate_visual_review'
 if s['group'] in ['solar_terms','ten_gods','ziwei_stars','qimen_doors']: status='decorative_mapping_review'
 rows.append({**s,'source_sha256':hashlib.sha256((src/(s['sheet']+'.png')).read_bytes()).hexdigest(),'path':str(path.relative_to(root)),'size':list(padded.size),'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'bytes':path.stat().st_size,'alpha_zero':int(np.count_nonzero(np.array(padded)[:,:,3]==0)),'edge_opaque_fraction':round(boundary_high,4),'status':status})
# Authoritative *names* and runtime mapping independent of artwork; no generated Chinese baked labels used for engine fields.
mapdoc={'version':1,'source':'display label contracts, no algorithm changes','policy':'Names are conventional display labels; icon associations are original decorative choices, not canonical symbols. Bind by engine stable ID after engine verification, never by generated image text or array order. No invented horoscope outcomes.','zodiac':[{'branch':b,'animal':a,'icon':f'independent/zodiac/{n}.png'} for b,a,n in zip(branches,zodiac,animals)],'solar_terms':[{'label':v,'icon':f'independent/solar_terms/term_{i+1:02d}.png','review':'seasonal illustration approximate'} for i,v in enumerate(terms)],'ten_gods':[{'label':v,'icon':f'independent/ten_gods/god_{i+1:02d}.png'} for i,v in enumerate(gods)],'ziwei_main_stars':[{'label':v,'icon':f'independent/ziwei_stars/star_{i+1:02d}.png'} for i,v in enumerate(stars)],'qimen_doors':[{'label':v,'icon':f'independent/qimen_doors/door_{i+1:02d}.png'} for i,v in enumerate(doors)],'qimen_nine_stars':[{'label':v,'render':'native_text','reason':'atlas labels unreliable; engine data only'} for v in ['天蓬','天芮','天冲','天辅','天禽','天心','天柱','天任','天英']],'qimen_eight_gods':[{'label':v,'render':'native_text','reason':'engine school mapping must be verified'} for v in ['值符','螣蛇','太阴','六合','白虎','玄武','九地','九天']],'ziwei_auxiliary_stars':[{'label':v,'render':'native_text'} for v in ['左辅','右弼','文昌','文曲','天魁','天钺','禄存','天马','擎羊','陀罗','火星','铃星','地空','地劫']],'native_only':['twelve palace geometry','five elements distribution','luopan markings','floorplan actual geometry','scores','progress','labels','buttons and states']}
# Match frozen repository spelling and key forms, confirmed by read-only source inspection.
mapdoc['engine_baseline']='738b0ba80f5b9b6fd24980ae51052991e0396bbf'
mapdoc['engine_sources']={'zodiac':'Sources/BaziModule.swift:BaziTables.DZ','ten_gods':'Sources/BaziModule.swift:order','solar_terms':'Sources/QimenModule.swift:jieqiOrder','ziwei_main_stars':'Sources/ZiweiModule.swift:two star-placement arrays','qimen_doors':'Sources/QimenModule.swift:seqDoors','qimen_nine_stars':'Sources/QimenModule.swift:seqStars','qimen_eight_gods':'Sources/QimenModule.swift:seqGods'}
for item in mapdoc['qimen_doors']: item['engine_key']=item['label'][0]
for item in mapdoc['qimen_nine_stars']: item['engine_key']=item['label'][1:]
for family in ['ten_gods','solar_terms','ziwei_main_stars','qimen_eight_gods','ziwei_auxiliary_stars']:
 for item in mapdoc[family]: item['engine_key']=item['label']
for item in mapdoc['zodiac']: item['engine_key']=item['branch']
(root/'asset-manifest.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n'); (root/'symbol-map.json').write_text(json.dumps(mapdoc,ensure_ascii=False,indent=2)+'\n'); print('count',len(rows),'bytes',sum(r['bytes'] for r in rows),'groups', {g:sum(r['group']==g for r in rows) for g in sorted(set(r['group'] for r in rows))}); print('edge warnings',sum(r['edge_opaque_fraction']>.08 for r in rows))
