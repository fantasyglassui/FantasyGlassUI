"""(14.5, ideas 6, 14 and 18) The add-on's writes to the game's own globals and tables, and its hooks.

A value an add-on puts into one of the game's tables or globals is tainted: when the game's protected code reads it,
the game can refuse an action and blame the add-on (14.0: the chat colour table). So every such write goes through
ns.GameSet / ns.GameGlobal / ns.GameInsert (FantasyGlassUI/TaintLedger.lua), which note it for /fgui support taint.
This scan fails on a direct one:

  * an assignment statement whose target starts at a name the game defines (tests/forever_api.json.gz "globals"), when
    that name is not a local or a parameter in the file: `ChatTypeInfo.SAY = x`, `SlashCmdList["X"] = f`;
  * any `_G.Name = ` or `_G[...] = ` (but the add-on's own two globals, _G.FantasyGlassUI and _G.FantasyGlassUI_API);
  * rawset(_G, ...), setglobal(...), and tinsert / table.insert / table.remove / wipe on a game table.

Hooks: hooksecurefunc and :HookScript should go through ns:SecureHook / ns:HookScriptOn, which note their owner for
support reports. The direct ones made before 14.5 are counted, not listed: a count above HOOK_BASELINE fails, so a new
hook uses the helper (or, after a merge that brought some, the baseline is raised on purpose).

    python3 tests/fgui_dev/game_writes_scan.py           # exit 1 on a finding
"""
import gzip
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hidden_scan import strip_comment  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
FOLDERS = ('FantasyGlassUI', 'FantasyGlassUI_Options', 'FantasyGlassUI_Planner', 'FantasyGlassUI_Gold', 'FantasyGlassUI_Analytics', 'FantasyGlassUI_Workbench')
HELPER = 'FantasyGlassUI/TaintLedger.lua'
OWN_GLOBALS = {'FantasyGlassUI', 'FantasyGlassUI_API'}
HOOK_BASELINE = 241          # direct hooksecurefunc / :HookScript calls before ns:SecureHook (14.5); never raise it lightly
                             # (14.6: +1, the shared VisibleEvery helper in SharedTimers.lua, which hooks OnShow/OnHide once for every window that uses it)
                             # (15.6 DEV05: +9, raised on purpose after merging the owner's Refinement DEV05: all on the add-on's own
                             #  frames: the raid header range driver (OnShow/OnHide), the Starcut studio page (OnShow/OnHide, Refresh),
                             #  the options search box focus, a status-bar resize, the paste box OnHide, and the Workbench value windows)

GAME = set(json.load(gzip.open(ROOT / 'tests' / 'forever_api.json.gz'))['globals'])
TARGET = re.compile(r'^\s*([A-Za-z_]\w*)((?:\s*\.\s*\w+|\s*\[[^\]]*\])*)\s*=(?!=)')
GSET = re.compile(r'\b_G\s*(?:\.\s*(\w+)|\[([^\]]*)\])\s*=(?!=)')
CONT = re.compile(r'(,|\{|\(|=|(?<!\.)\.\.|\band|\bor)\s*$')
MUTATE = re.compile(r'\b(?:tinsert|table\.insert|table\.remove|tremove|wipe|table\.wipe)\s*\(\s*([A-Za-z_]\w*)\s*[,)]')
RAW = re.compile(r'\brawset\s*\(\s*_G\b|\bsetglobal\s*\(')
HOOK = re.compile(r'\bhooksecurefunc\s*\(|:HookScript\s*\(|\.HookScript\s*,')


def names_declared(src):
    out = set()
    # (15.6) one line only: a `local a, b` with no value must not swallow the next line's `local name`
    for m in re.finditer(r'\blocal[ \t]+(?:function[ \t]+)?([A-Za-z_][\w \t,]*)', src):
        for n in m.group(1).split(','):
            n = n.strip().split()
            if n:
                out.add(n[0])
    for m in re.finditer(r'function\b[^(\n]*\(([^)]*)\)', src):
        out.update(n.strip() for n in m.group(1).split(',') if n.strip())
    for m in re.finditer(r'\bfor\s+([\w\s,]+?)\s+(?:in|=)', src):
        out.update(n.strip() for n in m.group(1).split(',') if n.strip())
    return out


def scan():
    found, hooks = [], 0
    for folder in FOLDERS:
        for path in sorted((ROOT / folder).glob('*.lua')):
            rel = path.relative_to(ROOT).as_posix()
            if rel == HELPER:
                continue
            raw = path.read_text(encoding='utf-8').split('\n')
            lines = [strip_comment(l) for l in raw]
            local = names_declared('\n'.join(lines))
            prev = ''
            for i, line in enumerate(lines):
                s = line.strip()
                if not s:
                    continue
                hooks += len(HOOK.findall(line))
                why = None
                m = TARGET.match(line)
                if m and not s.startswith('local') and not CONT.search(prev) and m.group(1) in GAME and m.group(1) not in local:
                    why = 'writes the game\'s ' + m.group(1)
                for g in GSET.finditer(line):
                    name = g.group(1)
                    if name in OWN_GLOBALS:
                        continue
                    why = 'writes _G.' + name if name else 'writes _G[...]'
                if RAW.search(line):
                    why = 'rawset(_G) or setglobal'
                for t in MUTATE.finditer(line):
                    if t.group(1) in GAME and t.group(1) not in local:
                        why = 'changes the game\'s table ' + t.group(1)
                if why:
                    found.append(f'{rel}:{i + 1}: {why}: {raw[i].strip()[:120]}')
                prev = s
    return found, hooks


def main():
    found, hooks = scan()
    for f in found:
        print(f)
    bad = len(found) > 0
    if found:
        print(f'{len(found)} direct writes to the game\'s globals or tables: use ns.GameSet / ns.GameGlobal / ns.GameInsert (TaintLedger.lua)')
    if hooks > HOOK_BASELINE:
        bad = True
        print(f'{hooks} direct hooksecurefunc / HookScript calls, over the baseline of {HOOK_BASELINE}: hook through ns:SecureHook / '
              'ns:HookScriptOn (TaintLedger.lua), which notes the owner for support reports')
    if bad:
        sys.exit(1)
    print(f'PASS game writes: none direct; hooks: {hooks} direct (at most {HOOK_BASELINE}), the rest through ns:SecureHook')


if __name__ == '__main__':
    main()
