#!/usr/bin/env python3
"""Download two independently reviewed source revisions. Never persist raw photos in git or output receipts."""
import pathlib,sys,json,hashlib,urllib.request,urllib.parse,subprocess,re
catalog=pathlib.Path(sys.argv[1]); dest=pathlib.Path(sys.argv[2]); evidence=pathlib.Path(sys.argv[3])
dest.mkdir(parents=True,exist_ok=True); evidence.mkdir(parents=True,exist_ok=True)
doc=json.loads(catalog.read_text())
assert len(doc['fixtures'])==2 and {f['id'] for f in doc['fixtures']}=={'hand','face'}
def get(url,limit):
    request=urllib.request.Request(url,headers={'User-Agent':'XuanliOpenFixtureCI/1.0 (github.com/zsh199410/kanyu-app; source provenance test)'})
    with urllib.request.urlopen(request,timeout=90) as response:
        data=response.read(limit+1)
        assert len(data)<=limit
        return data
def hex_sha1(s):
    if re.fullmatch('[0-9a-f]{40}',s):return s
    return format(int(s,36),'040x')
rows=[]
for f in doc['fixtures']:
    assert f['license'] in ['CC0-1.0','CC-BY-SA-4.0']
    query={'action':'query','format':'json','formatversion':'2','titles':f['title'],'prop':'imageinfo','iiprop':'url|sha1|size|timestamp|mime','iilimit':'1','iistart':f['revisionMinute']+':59Z','iiend':f['revisionMinute']+':00Z'}
    api='https://commons.wikimedia.org/w/api.php?'+urllib.parse.urlencode(query)
    info=json.loads(get(api,1024*1024))['query']['pages'][0]['imageinfo'][0]
    assert info['timestamp'].startswith(f['revisionMinute']+':'),info['timestamp']
    # Commons imageinfo may append tracking parameters; preserve all other URL components.
    actual_url=urllib.parse.urlsplit(info['url'])._replace(query='').geturl()
    expected_url=urllib.parse.urlsplit(f['originalURL'])._replace(query='').geturl()
    assert actual_url==expected_url and info['width']==f['width'] and info['height']==f['height'] and info['mime']=='image/jpeg',f['id']
    upstream=hex_sha1(info['sha1'])
    if f['upstreamSHA1'] is not None:assert upstream==f['upstreamSHA1'],f['id']
    assert 0<info['size']<=20*1024*1024
    data=get(f['originalURL'],20*1024*1024)
    assert len(data)==info['size'] and data[:2]==b'\xff\xd8',f['id']
    assert hashlib.sha1(data).hexdigest()==upstream,f['id']
    sha=hashlib.sha256(data).hexdigest()
    if f['sha256'] is not None:assert sha==f['sha256'],f['id']
    # Exact unmodified source bytes are temporary test-bundle inputs only.
    (dest/f['filename']).write_bytes(data)
    row=dict(f,sha256=sha,upstreamSHA1=upstream,sourceTimestamp=info['timestamp'],bytes=len(data),committedSHA256Matched=f['sha256'] is not None)
    rows.append(row)
    print('XL31_G_FIXTURE '+json.dumps({'id':f['id'],'sha256':sha,'upstreamSHA1':upstream,'bytes':len(data),'sourceTimestamp':info['timestamp'],'committedSHA256Matched':row['committedSHA256Matched']},sort_keys=True))
resolved={'schema':1,'status':'sha256_pinned' if all(r['committedSHA256Matched'] for r in rows) else 'provisional_acquisition_only_until_pinned','fixtures':rows}
for p in (dest/'fixture-manifest.json',evidence/'fixture-manifest.json'):
    p.write_text(json.dumps(resolved,ensure_ascii=False,indent=2)+'\n')
