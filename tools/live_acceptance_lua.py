# Live acceptance window (15.0, idea 172): copies specs/plans/LIVE_ACCEPTANCE.md into
# FantasyGlassUI/LiveAcceptance15.lua as a Lua table, for the window /fgui acceptance shows in the game.
# Each paragraph or bullet is cut at sentence ends into steps short enough to read in one list line; each step
# keeps an id made from its text, so a tick stays with its step while the wording stays the same.
#   python3 tools/live_acceptance_lua.py           (write)
#   python3 tools/live_acceptance_lua.py --check   (fail when the Lua copy is out of date)
import hashlib, os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, 'specs', 'plans', 'LIVE_ACCEPTANCE.md')
TARGET = os.path.join(ROOT, 'FantasyGlassUI', 'LiveAcceptance15.lua')
LONGEST = 170

def steps(text):
    sentences = re.split(r'(?<=[.;])\s+(?=[A-Z`/])', text.strip())
    out, cur = [], ''
    for s in sentences:
        if cur and len(cur) + 1 + len(s) > LONGEST:
            out.append(cur); cur = s
        else:
            cur = (cur + ' ' + s) if cur else s
    if cur:
        out.append(cur)
    return out

def items():
    section, out, para = 'Release acceptance', [], []
    def flush():
        if para:
            for s in steps(' '.join(para)):
                out.append((section, s))
            para.clear()
    for line in open(SOURCE, encoding='utf-8').read().split('\n'):
        line = line.rstrip()
        if line.startswith('# '):
            flush(); continue
        if line.startswith('## '):
            flush(); section = line[3:].strip().capitalize(); continue
        if not line.strip():
            flush(); continue
        if line.startswith('- '):
            flush(); para.append(line[2:].strip()); continue
        para.append(line.strip())
    flush()
    return out

def lua_string(s):
    s = s.replace('`', '').replace('–', '-').replace('—', '-')
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'

def render():
    rows, seen = [], set()
    for section, text in items():
        base = hashlib.md5(text.encode('utf-8')).hexdigest()[:8]
        key, n = base, 1
        while key in seen:
            n += 1; key = '%s%d' % (base, n)
        seen.add(key)
        rows.append('    { id = "%s", section = %s, text = %s },' % (key, lua_string(section), lua_string(text)))
    return ('local _, ns = ...\n\n'
            '-- Live acceptance (15.0, idea 172): specs/plans/LIVE_ACCEPTANCE.md as steps for /fgui acceptance.\n'
            '-- Made by tools/live_acceptance_lua.py from that file; do not edit by hand (the text is for testers, in English).\n'
            'ns.LIVE_ACCEPTANCE = {\n' + '\n'.join(rows) + '\n}\n')

def main():
    text = render()
    if '--check' in sys.argv:
        if not os.path.exists(TARGET) or open(TARGET, encoding='utf-8').read() != text:
            print('LiveAcceptance15.lua is out of date: python3 tools/live_acceptance_lua.py'); sys.exit(1)
        print('live acceptance: up to date'); return
    open(TARGET, 'w', encoding='utf-8').write(text)
    print('live acceptance: %d steps' % text.count('{ id ='))

if __name__ == '__main__':
    main()
