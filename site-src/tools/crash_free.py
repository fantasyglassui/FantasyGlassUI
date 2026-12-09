"""(15.0, idea 181) Error-free sessions by version, for the Known issues page, from the codes players chose to send.

    python3 site-src/tools/crash_free.py CODES...     # text files or folders of them, where the codes were pasted

With Count error-free sessions on, Report a problem holds a code (FGS1!, Reliability15.lua) with only the player's
counts per version: sessions finished, and those with no error. This finds every code in the files, counts each
code once (the same code sent twice is one), adds them up by version and writes
site-src/pages/known-issues/crash_free.json, which the page shows. Run it before building the site.
"""
import datetime
import hashlib
import json
import os
import pathlib
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'pages', 'known-issues', 'crash_free.json')
sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools'))
from error_trends import Bad, decode, read_files  # noqa: E402  (the add-on's share encoding, read once)

HEADER = b'FGS1!'
VERSION = re.compile(r'\d+\.\d+\.\d+(?:-beta\.\d+)?')


def codes_in(data):
    out, at = [], 0
    while True:
        at = data.find(HEADER, at)
        if at < 0:
            return out
        try:
            value, end = decode(data, at + len(HEADER))
        except Bad:
            value, end = None, at + len(HEADER)
        if isinstance(value, dict):
            out.append((data[at:end], value))
        at = max(end, at + 1)


def add_up(files):
    seen, by = set(), {}
    for f in files:
        for code, value in codes_in(pathlib.Path(f).read_bytes()):
            h = hashlib.sha1(code).hexdigest()
            if h in seen:
                continue
            seen.add(h)
            for v, row in value.items():
                if not (isinstance(v, str) and VERSION.fullmatch(v) and isinstance(row, dict)):
                    continue
                t, c = row.get('t'), row.get('c')
                if not (isinstance(t, float) and isinstance(c, float) and 0 <= c <= t <= 100000 and t > 0):
                    continue
                r = by.setdefault(v, {'v': v, 'players': 0, 'sessions': 0, 'clean': 0})
                r['players'] += 1
                r['sessions'] += int(t)
                r['clean'] += int(c)
    key = lambda r: [int(x) for x in re.findall(r'\d+', r['v'])[:3]] + [0 if '-beta' in r['v'] else 1] + [int(x) for x in re.findall(r'\d+', r['v'])[3:]]
    return sorted(by.values(), key=key, reverse=True), len(seen)


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    files = read_files(argv)
    if not files:
        print('usage: crash_free.py CODES... (text files or folders)')
        return 1
    rows, n = add_up(files)
    data = {'fetched': datetime.date.today().isoformat(), 'codes': n, 'versions': rows}
    with open(OUT, 'w', encoding='utf-8') as f:
        json.dump(data, f, indent=1)
        f.write('\n')
    print(f'{n} codes, {len(rows)} versions: {os.path.normpath(OUT)}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
