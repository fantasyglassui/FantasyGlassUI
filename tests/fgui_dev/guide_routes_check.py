# (14.5) The built-in levelling guides, checked end to end for every race and class of each faction: the race's
# 1-14 start, then the faction's 14-60, as Guide.lua shows them (a step marked [WARRIOR] or [HUMAN] only for those;
# GuideStepMine). Each line must parse as GuideCodec.lua reads it; a quest is done or handed in only after it was
# taken; nothing is taken twice while it is still in the log; no step is marked with the other faction's race;
# the "level" steps never go down; and the log never holds more than the game allows (25).
# Run: python3 tests/fgui_dev/guide_routes_check.py [--verbose]   (exit 1 on any error; warnings are only listed)
import os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ADDON = os.path.join(ROOT, 'FantasyGlassUI')
GUIDES = os.path.join(ROOT, 'FantasyGlassUI_Planner')     # (15.6: the guides moved into the Planner pack)
KINDS = {'accept', 'turnin', 'do', 'goto', 'note', 'level', 'hearth', 'fly', 'learnflight', 'sail', 'bind', 'train',
         'vendor', 'mail', 'explore', 'gather', 'group', 'dungeon'}
CLASSES = ['WARRIOR', 'PALADIN', 'HUNTER', 'ROGUE', 'PRIEST', 'SHAMAN', 'MAGE', 'WARLOCK', 'DRUID']
LOG_MAX = 25
FACTIONS = {
    'Alliance': {'file': 'GuidesAlliance.lua', 'all': 'Alliance 14-60',
                 'starts': {'HUMAN': 'Human 1-14 (Northshire)', 'DWARF': 'Dwarf and Gnome 1-14 (Coldridge Valley)',
                            'GNOME': 'Dwarf and Gnome 1-14 (Coldridge Valley)', 'NIGHTELF': 'Night Elf 1-14 (Shadowglen)',
                            'SKYBORNE': 'Skyborne 1-14 (Zephras Isle)'}},
    'Horde': {'file': 'GuidesHorde.lua', 'all': 'Horde 14-60',
              'starts': {'ORC': 'Orc and Troll 1-14 (Valley of Trials)', 'TROLL': 'Orc and Troll 1-14 (Valley of Trials)',
                         'TAUREN': 'Tauren 1-14 (Camp Narache)', 'UNDEAD': 'Undead 1-14 (Deathknell)',
                         'SKYBORNE': 'Skyborne Horde 1-14 (Zephras Isle)'}},
}
RACES = {r for f in FACTIONS.values() for r in f['starts']}


def guides(path):
    """{ name: [ (line number, text) ] } from a Guides*.lua file's GUIDES table."""
    src = open(path, encoding='utf-8').read()
    out = {}
    for m in re.finditer(r'\{ name = "([^"]+)", text = \[==\[\n(.*?)\]==\] \}', src, re.S):
        first = src.count('\n', 0, m.start(2)) + 1
        out[m.group(1)] = [(first + i, line) for i, line in enumerate(m.group(2).split('\n'))]
    return out


def parse(line):
    """GuideParseLine's reading: (step dict or None, problem or None)."""
    line = line.strip()
    if not line or line.startswith('#'):
        return None, None
    step = {'only': set(), 'dungeon': False}
    m = re.match(r'^\[([A-Z0-9_, ]+)\]\s*(.+)$', line)
    if m:
        for word in re.findall(r'[A-Z0-9_]+', m.group(1)):
            if re.match(r'^DUNGEON\d+$', word):
                step['dungeon'] = True
            else:
                step['only'].add(word)
        line = m.group(2)
    m = re.match(r'^(.*?)\s*@\s*(\d+):([\d.]+)\s*,\s*([\d.]+)$', line) or re.match(r'^(.*?)\s*@\s*()([\d.]+)\s*,\s*([\d.]+)$', line)
    if m:
        line = m.group(1).strip()
        try:
            x, y = float(m.group(3)), float(m.group(4))
        except ValueError:
            return None, 'the place after @ is not two numbers'
        if x > 100 or y > 100:
            return None, 'the place after @ is over 100'
        step['place'] = True
    left = line.split('|', 1)[0].strip()
    parts = left.split(None, 1)
    kind = parts[0].lower() if parts else ''
    if kind not in KINDS:
        return None, 'unknown kind %r' % kind
    step['kind'] = kind
    rest = parts[1].strip() if len(parts) > 1 else ''
    if kind in ('accept', 'turnin', 'do'):
        q = re.match(r'^(\d+)', rest)
        if not q:
            return None, '%s needs the quest number' % kind
        step['quest'] = int(q.group(1))
    elif kind == 'level':
        q = re.match(r'^(\d+)', rest)
        if not q:
            return None, 'level needs a number'
        step['level'] = int(q.group(1))
    elif kind == 'learnflight' and not re.match(r'^\d+', rest):
        return None, 'learnflight needs the flight point number'
    elif kind == 'goto' and 'place' not in step:
        return None, 'goto needs a place'
    return step, None


def mine(step, race, cls):
    """GuideStepMine: a class mark must fit the class, a race mark the race (both, when both are there)."""
    only = step['only']
    if not only:
        return True
    classes = [w for w in only if w in CLASSES]
    races = [w for w in only if w not in CLASSES]
    return (not classes or cls in classes) and (not races or race in races)


def check(verbose=False):
    errors, warnings = [], []
    parsed = {}
    for faction, f in FACTIONS.items():
        gs = guides(os.path.join(GUIDES, f['file']))
        for name in list(f['starts'].values()) + [f['all']]:
            if name not in gs:
                errors.append('%s: guide %r is missing' % (f['file'], name))
        other = {r for fa, o in FACTIONS.items() if fa != faction for r in o['starts']} - set(f['starts'])
        for name, lines in gs.items():
            steps = []
            for n, text in lines:
                step, why = parse(text)
                if why:
                    errors.append('%s:%d (%s): %s' % (f['file'], n, name, why))
                elif step:
                    step['n'], step['file'], step['guide'] = n, f['file'], name
                    bad = (step['only'] & other) - set(CLASSES)
                    if bad:
                        errors.append('%s:%d (%s): marked for the other faction\'s race %s' % (f['file'], n, name, ', '.join(sorted(bad))))
                    unknown = step['only'] - set(CLASSES) - RACES
                    if unknown:
                        errors.append('%s:%d (%s): unknown mark %s' % (f['file'], n, name, ', '.join(sorted(unknown))))
                    steps.append(step)
            parsed[name] = steps
        # each race and class: its start, then the faction's 14-60, as one route
        for race, start in sorted(f['starts'].items()):
            for cls in CLASSES:
                route = [s for s in parsed.get(start, []) + parsed.get(f['all'], []) if mine(s, race, cls)]
                peak = Walk(route, '%s %s %s' % (faction, race, cls), errors, warnings)
                if verbose:
                    print('%s %s %s: %d steps, at most %d quests in the log' % (faction, race, cls, len(route), peak))
    return errors, warnings


def Walk(route, who, errors, warnings):
    log, done, peak, level, seen = {}, set(), 0, 0, set()
    for s in route:
        where = '%s:%d (%s, %s)' % (s['file'], s['n'], s['guide'], who)
        k, q = s['kind'], s.get('quest')
        if k == 'accept':
            if q in log:
                key = ('twice', q, s['n'])
                if key not in seen:
                    seen.add(key); errors.append('%s: quest %d taken again while still in the log' % (where, q))
            elif q in done:
                pass                        # (a class chain repeated in 14-60 for a character who starts there: passed as done)
            else:
                log[q] = s
                plain = sum(1 for v in log.values() if not v['dungeon'])   # (a dungeon block's quests: abandoned with it)
                peak = max(peak, plain)
                if plain > LOG_MAX:
                    key = ('full',)                                  # (once a route)
                    if key not in seen:
                        seen.add(key); errors.append('%s: %d quests in the log, more than %d' % (where, plain, LOG_MAX))
        elif k in ('do', 'turnin'):
            if q in done and q not in log:
                pass                        # (the repeated class chain again: passed as done)
            elif q not in log:
                key = ('notaken', q, s['n'])
                if key not in seen:
                    seen.add(key)
                    errors.append('%s: quest %d %s before it was taken' % (where, q, 'done' if k == 'do' else 'handed in'))
            elif k == 'turnin':
                del log[q]
                done.add(q)
        elif k == 'level':
            if s['level'] < level:
                errors.append('%s: level %d after level %d' % (where, s['level'], level))
            level = max(level, s['level'])
    left = [q for q, s in log.items() if not s['dungeon']]
    if left:
        warnings.append('%s: %d quests never handed in (%s)' % (who, len(left), ', '.join(str(q) for q in sorted(left)[:8])))
    return peak


if __name__ == '__main__':
    verbose = '--verbose' in sys.argv
    errors, warnings = check(verbose)
    # the same fault seen by many classes is one fault: listed once
    def once(lines):
        out, keys = [], set()
        for line in lines:
            key = re.sub(r', (Alliance|Horde) [A-Z]+ [A-Z]+\)', ')', line)
            key = re.sub(r'^(Alliance|Horde) [A-Z]+ [A-Z]+: ', '', key)
            if key not in keys:
                keys.add(key); out.append(line)
        return out
    errors, warnings = once(errors), once(warnings)
    for w in warnings if verbose else []:
        print('warning: ' + w)
    for e in errors:
        print('error: ' + e)
    print('guide routes: %d errors, %d warnings' % (len(errors), len(warnings)))
    sys.exit(1 if errors else 0)
