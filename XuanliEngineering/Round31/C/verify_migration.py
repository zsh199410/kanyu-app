#!/usr/bin/env python3
"""Compare committed migration against exact old Swift source, field by field."""
import pathlib, json, re, hashlib, subprocess, sys
root=pathlib.Path(sys.argv[1]); out=pathlib.Path(sys.argv[2]); out.mkdir(parents=True,exist_ok=True)
source=root/'Sources/ClassicsModule.swift'
expected_blob='f5ea6365472932aa90fe2f007270206524434f22'
actual_blob=subprocess.check_output(['git','hash-object',str(source)],text=True).strip()
assert actual_blob==expected_blob,actual_blob
raw=source.read_text(encoding='utf-8')
doc=json.loads((root/'XuanliEngineering/Round31/C/legacy-corpus.json').read_text())
ledger=json.loads((root/'XuanliEngineering/Round31/C/quarantine.json').read_text())
# Parse independently: extract every named Swift literal with JSON string decoding.
pat=re.compile(r'(\w+):\s*("(?:[^"\\]|\\.)*"|\d+)')
def values(line):return {m.group(1):json.loads(m.group(2)) for m in pat.finditer(line)}
old_books=[]; book=chapter=None
for i,line in enumerate(raw.splitlines(),1):
    if 'ClassicBook(id:' in line:
        book=values(line);book['chapters']=[];old_books.append(book)
    elif 'ClassicChapter(id:' in line:
        chapter=values(line);chapter['lines']=[];book['chapters'].append(chapter)
    elif 'ClassicLine(id:' in line:
        row=values(line);row['sourceLine']=i;chapter['lines'].append(row)
def counts(bs):return {'books':len(bs),'chapters':sum(len(b['chapters']) for b in bs),'lines':sum(len(c['lines']) for b in bs for c in b['chapters'])}
diff=[]
def compare(old,new,path=''):
    if isinstance(old,dict):
        for k,v in old.items():
            if k not in new:diff.append({'path':path+'/'+k,'missing':True})
            else:compare(v,new[k],path+'/'+k)
    elif isinstance(old,list):
        if len(old)!=len(new):diff.append({'path':path,'old_count':len(old),'new_count':len(new)})
        for i,(a,b) in enumerate(zip(old,new)):compare(a,b,path+'/'+str(i))
    elif old!=new:diff.append({'path':path,'old':old,'new':new})
compare(old_books,doc['books'])
rows=[r for b in doc['books'] for c in b['chapters'] for r in c['lines']]
assert counts(old_books)==counts(doc['books'])=={'books':2,'chapters':111,'lines':569}
assert len({r['id'] for r in rows})==569 and sum(bool(r['note']) for r in rows)==70
assert doc['reviewStatus']=='quarantined' and doc['sourceBlob']==expected_blob
assert ledger['approved']==[] and ledger['sourceBlob']==expected_blob
assert len(ledger['chapters'])==111 and all(x['productionEligible'] is False and x['reviewStatus']=='quarantined' for x in ledger['chapters'])
assert {(x['book'],x['chapter'],x['lines']) for x in ledger['chapters']}=={(b['id'],c['id'],len(c['lines'])) for b in doc['books'] for c in b['chapters']}
(out/'differences.json').write_text(json.dumps(diff,ensure_ascii=False,indent=2))
summary={'source_blob':actual_blob,'before':counts(old_books),'after':counts(doc['books']),'difference_count':len(diff),'notes':70,'quarantined_chapters':111,'new_production_approved':0}
(out/'migration-summary.json').write_text(json.dumps(summary,ensure_ascii=False,indent=2))
print('XL31_C_PARITY '+json.dumps(summary,ensure_ascii=False))
assert not diff,diff[:3]
