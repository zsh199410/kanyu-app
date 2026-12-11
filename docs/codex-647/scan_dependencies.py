#!/usr/bin/env python3
"""Read-only lexical dependency inventory; not a Swift compiler call graph."""
import collections, hashlib, json, pathlib, re, subprocess
root=pathlib.Path(__file__).resolve().parents[2]
files=sorted((root/'Sources').glob('*.swift'))
texts={str(p.relative_to(root)):p.read_text() for p in files}
defs=collections.defaultdict(list)
for path, text in texts.items():
    for m in re.finditer(r'^\s*(?:(?:private|fileprivate|public|internal|final|indirect)\s+)*(?:struct|enum|class|actor|protocol)\s+(\w+)',text,re.M):
        defs[m[1]].append({'file':path,'line':text.count('\n',0,m.start())+1})
edges=[]
for path, text in texts.items():
    for name, locations in sorted(defs.items()):
        targets=sorted(set(d['file'] for d in locations if d['file']!=path))
        if not targets: continue
        hits=[i for i,line in enumerate(text.splitlines(),1) if re.search(r'\b'+re.escape(name)+r'\b',line) and not line.lstrip().startswith('//')]
        if hits: edges.append({'from':path,'symbol':name,'candidate_definition_files':targets,'reference_lines':hits})
items=[]
for path,text in texts.items():
    items.append({'file':path,'sha256':hashlib.sha256(text.encode()).hexdigest(),'lines':len(text.splitlines()),'imports':re.findall(r'^import (\w+)',text,re.M),'defined_types':sorted(n for n,ds in defs.items() if any(d['file']==path for d in ds))})
counts={d:sum(len(re.findall(r'\bfunc\s+test\w*\s*\(',p.read_text())) for p in (root/d).glob('*.swift')) for d in ['Tests','UITests']}
result={'commit':subprocess.check_output(['git','rev-parse','HEAD'],cwd=root,text=True).strip(),'method':'Lexical symbol references excluding full-line // comments. Nested types can have ambiguous names. Strings, block comments and unreachable code may remain; no overload, actor, visibility or dynamic-dispatch resolution. Semantic edges in M00.md are manually traced.','source_file_count':len(files),'test_method_declaration_count':counts,'files':items,'type_definitions':dict(sorted(defs.items())),'candidate_cross_file_edges':edges}
(root/'docs/codex-647/dependencies.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
print(json.dumps({'source_file_count':len(files),'type_names':len(defs),'candidate_symbol_edges':len(edges),'test_methods':counts}))
