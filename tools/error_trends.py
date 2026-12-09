"""(15.0, idea 184) Error trends: the most common errors this week, from the reports players send.

    python3 tools/error_trends.py REPORTS...              # text files, or folders of them (.txt, .md, .log)
    python3 tools/error_trends.py REPORTS... --days 30    # a longer window (7 days unless set)
    python3 tools/error_trends.py REPORTS... --out FILE   # also write the table as Markdown

A player's crash reports leave the game only as a code they copy and send themselves (/fgui crashes, Report a
Problem, a problem snapshot): FGC1! and the add-on's share encoding (Crashes.lua, Profiles.lua). Paste what people
send into text files as they come, from #bug-reports or GitHub; this finds every code in them wherever it sits in
the text, reads it, and counts each error once per player's code: how many sent it, how often it happened, the
versions it was seen in and when it was last seen. Errors are grouped by their message with numbers that vary
(addresses, counts) taken out; the file and line where it happened stay. The same code sent twice counts once.
Nothing is fetched or sent anywhere.
"""
import argparse
import collections
import datetime
import hashlib
import pathlib
import re
import sys

HEADER = b'FGC1!'
EXTS = ('.txt', '.md', '.log')


class Bad(Exception):
    pass


def decode(s, i=0, depth=0):
    """The add-on's share encoding (Profiles.lua) read from bytes s at i: (value, index after it)."""
    if depth > 20 or i >= len(s):
        raise Bad('cut short')
    c = s[i:i + 1]
    if c == b'T':
        return True, i + 1
    if c == b'F':
        return False, i + 1
    if c == b'N':
        j = s.find(b';', i)
        if j < 0:
            raise Bad('bad number')
        try:
            return float(s[i + 1:j]), j + 1
        except ValueError:
            raise Bad('bad number')
    if c == b'S':
        j = s.find(b':', i)
        if j < 0 or not s[i + 1:j].isdigit():
            raise Bad('bad text')
        n = int(s[i + 1:j])
        if n > 4096 or j + 1 + n > len(s):
            raise Bad('text cut short')
        return s[j + 1:j + 1 + n].decode('utf-8', 'replace'), j + 1 + n
    if c == b'{':
        t, i = {}, i + 1
        while s[i:i + 1] != b'}':
            if i >= len(s):
                raise Bad('unfinished')
            k, i = decode(s, i, depth + 1)
            v, i = decode(s, i, depth + 1)
            if isinstance(k, float) and k.is_integer():
                k = int(k)
            t[k] = v
        return t, i + 1
    raise Bad('unexpected character')


def codes_in(data):
    """Every crash code in bytes data: [(the code's bytes, its value)]. A code that does not read is skipped."""
    out, at = [], 0
    while True:
        at = data.find(HEADER, at)
        if at < 0:
            return out
        start = at + len(HEADER)
        try:
            value, end = decode(data, start)
        except Bad:
            value, end = None, start
        if isinstance(value, dict) and isinstance(value.get('r'), dict):
            out.append((data[at:end], value))
        at = max(end, at + 1)


def rows(value):
    """The reports in one code: [{msg, stack, part, n, first, last, version}]."""
    out = []
    for k in sorted(value['r'], key=lambda x: (not isinstance(x, int), x if isinstance(x, int) else 0)):
        r = value['r'][k]
        if not isinstance(r, dict):
            continue
        out.append({'msg': str(r.get(1, '')), 'stack': str(r.get(2, '')), 'part': str(r.get(3, '')),
                    'n': int(r.get(4) or 1) if isinstance(r.get(4), float) else 1,
                    'first': r.get(5) if isinstance(r.get(5), float) else 0.0,
                    'last': r.get(6) if isinstance(r.get(6), float) else 0.0,
                    'version': str(value.get('v', '?'))})
    return out


def group_key(msg):
    """The message with what varies taken out: addresses, quoted numbers, counts. File:line stays."""
    s = re.sub(r'0x[0-9A-Fa-f]+', '0x#', msg)
    s = re.sub(r'(?<![\w.:])\d+(?:\.\d+)?(?![\w.])', '#', s)       # (a bare number, not the line in File.lua:123)
    return re.sub(r'\s+', ' ', s).strip()


def read_files(paths):
    files = []
    for p in map(pathlib.Path, paths):
        if p.is_dir():
            files += sorted(q for q in p.rglob('*') if q.is_file() and q.suffix.lower() in EXTS)
        elif p.is_file():
            files.append(p)
    return files


def trends(files, days=7, now=None):
    """(table rows, summary): the errors last seen within days of now (or of the newest report), most sent first."""
    seen_codes = set()
    groups = {}
    all_rows = []
    for f in files:
        for code, value in codes_in(f.read_bytes()):
            h = hashlib.sha1(code).hexdigest()
            if h in seen_codes:
                continue
            seen_codes.add(h)
            for r in rows(value):
                r['code'] = h
                all_rows.append(r)
    if now is None:
        now = max((r['last'] for r in all_rows), default=0)
    since = now - days * 86400
    for r in all_rows:
        if r['last'] and r['last'] < since:
            continue
        k = group_key(r['msg'])
        g = groups.setdefault(k, {'msg': r['msg'], 'parts': collections.Counter(), 'codes': set(), 'times': 0,
                                  'versions': set(), 'last': 0.0})
        g['parts'][r['part'] or '?'] += 1
        g['codes'].add(r['code'])
        g['times'] += r['n']
        g['versions'].add(r['version'])
        g['last'] = max(g['last'], r['last'])
    out = sorted(groups.values(), key=lambda g: (-len(g['codes']), -g['times'], g['msg']))
    return out, {'codes': len(seen_codes), 'reports': len(all_rows), 'now': now, 'days': days}


def vkey(v):
    return [int(x) if x.isdigit() else 0 for x in re.split(r'[.-]', v)]


def table(groups, info, top=25):
    when = datetime.datetime.fromtimestamp(info['now'], datetime.timezone.utc).strftime('%Y-%m-%d') if info['now'] else '?'
    lines = [f"# Error trends: the {info['days']} days to {when}", '',
             f"{info['codes']} codes read, {info['reports']} reports in them; {len(groups)} different errors in the window.", '',
             '| # | Error | Part | Players | Times | Versions | Last seen |', '|---:|---|---|---:|---:|---|---|']
    for i, g in enumerate(groups[:top], 1):
        msg = g['msg'].replace('|', '\\|').replace('\n', ' ')
        if len(msg) > 140:
            msg = msg[:137] + '...'
        last = datetime.datetime.fromtimestamp(g['last'], datetime.timezone.utc).strftime('%Y-%m-%d') if g['last'] else '?'
        part = g['parts'].most_common(1)[0][0]
        versions = ', '.join(sorted(g['versions'], key=vkey))
        lines.append(f"| {i} | {msg} | {part} | {len(g['codes'])} | {g['times']} | {versions} | {last} |")
    if len(groups) > top:
        lines.append(f'\n{len(groups) - top} more not shown.')
    return '\n'.join(lines) + '\n'


def main(argv=None):
    ap = argparse.ArgumentParser(description='The most common errors in the crash codes players sent.')
    ap.add_argument('paths', nargs='+')
    ap.add_argument('--days', type=int, default=7)
    ap.add_argument('--now', type=float, help='the end of the window, as a Unix time (the newest report unless set)')
    ap.add_argument('--top', type=int, default=25)
    ap.add_argument('--out')
    args = ap.parse_args(argv)
    files = read_files(args.paths)
    if not files:
        print('no report files found')
        return 1
    groups, info = trends(files, max(1, args.days), args.now)
    md = table(groups, info, args.top)
    sys.stdout.write(md)
    if args.out:
        pathlib.Path(args.out).write_text(md, encoding='utf-8')
    return 0


if __name__ == '__main__':
    sys.exit(main())
