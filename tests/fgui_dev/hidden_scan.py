"""(14.5) Static scan for maths, comparisons and string work on values read back from the game's frame getters
(colors, draw layers, names, sizes, points) with no hidden-value check. In an encounter the game can hide those
answers on its own frames, and `type(v) == "number"` is no guard: only ns:IsSecret (or a safe reader from
ClientValues.lua: ns.SafeColor, ns.SafeSize, ns.SafePoint, ns.SafeName, ns.DrawLayer...) is.

It follows each local that takes such an answer (`local r, g, b = tex:GetVertexColor()`, `local ok, w = pcall(f.GetWidth, f)`)
through the rest of its block, and reports a use in + - * / % ^ < > <= >= .. # or a method call before a check of
that name with IsSecret/Secret. A line can be passed by hand with the comment `-- (plain: <why>)` (our own frame,
a value checked elsewhere).

    python3 tests/fgui_dev/hidden_scan.py            # list the findings, exit 1 if any
    python3 tests/fgui_dev/hidden_scan.py --count    # just the number
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FOLDERS = ('FantasyGlassUI', 'FantasyGlassUI_Options', 'FantasyGlassUI_Planner', 'FantasyGlassUI_Gold', 'FantasyGlassUI_Analytics', 'FantasyGlassUI_Workbench')
GETTERS = ('GetStatusBarColor', 'GetVertexColor', 'GetTextColor', 'GetDrawLayer', 'GetName', 'GetWidth', 'GetHeight', 'GetSize', 'GetPoint')
G = '|'.join(GETTERS)
PASS = '-- (plain:'
CALL = re.compile(r'(?::(?:%s)\s*\(|pcall\(\s*[\w.\[\]"]+\.(?:%s)\s*,)' % (G, G))
ASSIGN = re.compile(r'^\s*(?:local\s+)?([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)\s*=\s*(.+)$')
# a getter's answer used straight away: f:GetWidth() * 2, f:GetName() .. "x", f:GetName():find(...)
INLINE = re.compile(r':(?:%s)\s*\(\s*[^()]*\)\s*(?:[-+*/%%^<>]|\.\.|:\w)|(?:[-+*/%%^<>]|\.\.)\s*[\w.]+:(?:%s)\s*\(' % (G, G))
# the right side is the getter's answer itself: f:GetWidth(), f.GetName and f:GetName(), pcall(f.GetPoint, f, 1)
OBJ = r'[\w.]+(?:\[[^\]]*\])?'
RHS = re.compile(r'^(?:(?:%s\s+and\s+)?%s:(?:%s)\s*\([^()]*\)|pcall\(\s*%s\.(?:%s)\s*(?:,[^()]*)?\))\s*(?:or\s+[^:]+)?$' % (OBJ + r'(?:\.\w+)?', OBJ, G, OBJ, G))
SAFE_WRAP = re.compile(r'\b(?:tonumber|ns\.Safe\w+|ns\.DrawLayer|IsSecret|Secret)\s*\(')


def strip_comment(line):
    out, q = [], None
    i = 0
    while i < len(line):
        c = line[i]
        if q:
            if c == '\\':
                out.append(line[i:i + 2]); i += 2; continue
            if c == q:
                q = None
        elif c in '"\'':
            q = c
        elif line.startswith('--', i):
            break
        out.append(c); i += 1
    return ''.join(out)


def indent(line):
    return len(line) - len(line.lstrip(' '))


def use_re(name):
    n = re.escape(name)
    return re.compile(r'(?:\b%s\b\s*(?:[-+*/%%^<>]|\.\.|:\w)|(?:[-+*/%%^]|[<>]=?|\.\.)\s*\b%s\b|#%s\b)' % (n, n, n))


def guard_re(name):
    return re.compile(r'(?:IsSecret|Secret|issecretvalue)\s*\(\s*%s\b' % re.escape(name))


def scan_file(path):
    rel = path.relative_to(ROOT).as_posix()
    raw = path.read_text(encoding='utf-8').split('\n')
    lines = [strip_comment(l) for l in raw]
    found = []
    for i, line in enumerate(lines):
        if PASS in raw[i]:
            continue
        if INLINE.search(line) and not SAFE_WRAP.search(line):
            found.append((rel, i + 1, 'a getter\'s answer used straight away', raw[i].strip()))
            continue
        m = ASSIGN.match(line)
        if not m or not RHS.match(m.group(2).strip()):
            continue
        names = [n.strip() for n in m.group(1).split(',')]
        if 'pcall(' in m.group(2):
            names = names[1:]                                  # (the first is pcall's ok)
        names = [n for n in names if n != '_']
        if not names:
            continue
        base = indent(raw[i])
        guarded = set()
        for j in range(i + 1, min(len(lines), i + 60)):
            text = lines[j]
            if not text.strip():
                continue
            if indent(raw[j]) < base or (indent(raw[j]) == base and re.match(r'\s*(?:end|else|elseif)\b', text)):
                break                                          # (the block ended)
            if PASS in raw[j]:
                continue
            for n in names:
                if n in guarded:
                    continue
                if guard_re(n).search(text):
                    guarded.add(n); continue
                if re.match(r'^\s*(?:local\s+)?%s\s*=' % re.escape(n), text) or re.search(r'\blocal\s+[\w\s,]*\b%s\b' % re.escape(n), text):
                    guarded.add(n); continue                   # (the name is given something else)
                um = use_re(n).search(text)
                if um and not re.search(r'\b%s\b\s*[~=]=\s*nil\b' % re.escape(n), text):
                    found.append((rel, j + 1, '%s (from line %d) used with no hidden-value check' % (n, i + 1), raw[j].strip()))
                    guarded.add(n)
    return found


def scan(root=ROOT):
    out = []
    for folder in FOLDERS:
        for path in sorted((root / folder).glob('*.lua')):
            if path.name in ('HealthNeeds.lua', 'ClientValues.lua'):
                continue
            out.extend(scan_file(path))
    return out


def main():
    found = scan()
    if '--count' in sys.argv:
        print(len(found)); return 0
    for rel, n, why, text in found:
        print('%s:%d: %s\n    %s' % (rel, n, why, text[:160]))
    print('hidden-value scan: %d finding%s' % (len(found), '' if len(found) == 1 else 's'))
    return 1 if found else 0


if __name__ == '__main__':
    sys.exit(main())
