"""Generate a reviewed static catalog. Never accept executable uploads."""
import html, json, re
from pathlib import Path
HERE=Path(__file__).resolve().parent
KEY=re.compile(r'[A-Za-z0-9_-]{1,64}\Z')
NUM=re.compile(r'[0-9]{1,5}\Z')
def valid_code(code):
    if not isinstance(code,str) or len(code)>4096 or not re.fullmatch(r'[A-Za-z0-9_,;\-]+',code): return False
    p=code.split(';')
    if p[0]!='FGN1' or len(p)<3: return False
    if p[1]=='A' and len(p)==5:
        return p[2] in {'none','fade','glow'} and all(NUM.fullmatch(v) for v in p[3:]) and 500<=int(p[3])<=5000 and 350<=int(p[4])<=1000
    if p[1]!='L' or not 3<=len(p)<=18: return False
    seen=set()
    for part in p[2:]:
        v=part.split(',')
        if len(v)!=6 or not KEY.fullmatch(v[0]) or v[0] in seen or v[1] not in {'fps','gold','bags','clock'} or not all(NUM.fullmatch(n) for n in v[2:]): return False
        seen.add(v[0]); x,y,w,h=map(int,v[2:]);
        if not (120<=w<=1000 and 120<=h<=1000 and x+w<=1000 and y+h<=1000): return False
    return True
def read_catalog(path=HERE/'catalog.json'):
    raw=json.loads(Path(path).read_text(encoding='utf8')); seen=set()
    if not isinstance(raw,list) or len(raw)>500: raise ValueError('catalog limit')
    for row in raw:
        if not isinstance(row,dict) or set(row)!={'id','title','description','author','revision','code'}: raise ValueError('catalog shape')
        if not isinstance(row['id'],str) or not KEY.fullmatch(row['id']) or row['id'] in seen: raise ValueError('duplicate or invalid id')
        seen.add(row['id'])
        for key,limit in [('title',100),('description',500),('author',80)]:
            if not isinstance(row[key],str) or not 1<=len(row[key])<=limit or any(ord(c)<32 for c in row[key]): raise ValueError('invalid metadata')
        if type(row['revision']) is not int or not 1<=row['revision']<=2147483647 or not valid_code(row['code']): raise ValueError('invalid asset')
    return raw
def build(out):
    dest=Path(out)/'marketplace'; dest.mkdir(parents=True,exist_ok=True); esc=html.escape
    rows=read_catalog(); cards=[]
    for row in rows:
        cards.append('<article><h2>'+esc(row['title'])+'</h2><p>'+esc(row['description'])+'</p><p>'+esc(row['author'])+' · revision '+str(row['revision'])+'</p><label>Import code<textarea readonly rows="3">'+esc(row['code'])+'</textarea></label><button type="button">Copy code</button><p class="status" aria-live="polite"></p></article>')
    template=(HERE/'index.html').read_text(encoding='utf8'); (dest/'index.html').write_text(template.replace('<!--CATALOG-->','\n'.join(cards)),encoding='utf8'); (dest/'catalog.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2),encoding='utf8'); (dest/'marketplace.js').write_text((HERE/'marketplace.js').read_text(encoding='utf8'),encoding='utf8')
