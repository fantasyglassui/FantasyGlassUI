"""(14.5) A release's patch notes as Discord posts, from CHANGELOG.md: each post under Discord's 2,000 characters, cut
between lines (never inside one when it can be helped), numbered when there is more than one, the last ending with
the links to the full notes on the website and the download.

    python3 site-src/tools/make_discord.py              # the newest release in CHANGELOG.md
    python3 site-src/tools/make_discord.py 14.0.0       # one release
    python3 site-src/tools/make_discord.py --since 14.0.0   # every release after 14.0.0 (a catch-up post)
    python3 site-src/tools/make_discord.py --out DIR    # also writes DIR/discord-1.md, discord-2.md, ...

Prints the posts with a ruled line between them, each with its length, ready to paste one by one."""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
SITE_URL = 'https://fantasyglassui.com'
CURSEFORGE = 'https://www.curseforge.com/wow/addons/fantasy-glass-ui'
LIMIT = 2000


def releases(path=None):
    """[(version, [lines])] from CHANGELOG.md, newest first; a bullet's wrapped lines joined into one."""
    text = open(path or os.path.join(REPO, 'CHANGELOG.md'), encoding='utf-8').read()
    out, cur = [], None
    for ln in text.split('\n'):
        m = re.match(r'^## (\S+)\s*$', ln)
        if m:
            cur = (m.group(1), []); out.append(cur); continue
        if cur is None or ln.startswith('# '): continue
        lines = cur[1]
        if ln.strip() and lines and lines[-1].strip() and re.match(r'^ +\S', ln) and not re.match(r'^ *- ', ln):
            lines[-1] = lines[-1].rstrip() + ' ' + ln.strip()           # (a bullet carried on to the next line)
        else:
            lines.append(ln.rstrip())
    return [(v, trim(ls)) for v, ls in out]


def trim(lines):
    while lines and not lines[0].strip(): lines = lines[1:]
    while lines and not lines[-1].strip(): lines = lines[:-1]
    return [ln for i, ln in enumerate(lines) if ln.strip() or (i and lines[i - 1].strip())]   # (one blank at most)


def anchor(v): return 'v' + v.replace('.', '-')


def vkey(v): return tuple(int(x) for x in re.findall(r'\d+', v))


def pick(rels, version=None, since=None):
    if since:
        got = [r for r in rels if vkey(r[0]) > vkey(since)]
    elif version:
        got = [r for r in rels if r[0] == version]
    else:
        got = rels[:1]
    if not got: raise SystemExit('make_discord.py: no such release in CHANGELOG.md: ' + str(version or since))
    return got


def discordify(ln):
    # Discord shows Markdown much as the changelog writes it; a lone **Heading** line becomes a small heading, and a
    # link gets <...> so Discord does not unfurl a card for it
    m = re.match(r'^\*\*(.+)\*\*\s*$', ln)
    if m and '**' not in m.group(1): return '### ' + m.group(1)
    return re.sub(r'\]\((https?://[^)\s]+)\)', r'](<\1>)', ln)


def split_long(ln, room):
    """A line longer than a post: cut after a sentence (or a space) that fits."""
    parts = []
    while len(ln) > room:
        cut = max(ln.rfind('. ', 0, room), ln.rfind('; ', 0, room))
        cut = cut + 1 if cut > room // 3 else ln.rfind(' ', 0, room)
        if cut <= 0: cut = room
        parts.append(ln[:cut].rstrip()); ln = '  ' + ln[cut:].strip()     # (the rest stays under its bullet)
    return parts + [ln]


# (15.5, idea 185) Before a big update (a new first or second number: 15.5.0, 16.0.0), the first post reminds players to
# copy their saved data first. The add-on says the same in the game when it hears of the new version.
BACKUP = ('**Before you update:** copy the `WTF` folder in `World of Warcraft/_forever_` somewhere safe. It holds your settings, '
          'guides, routes and gold records, and the add-on\'s own backups (`/fgui backup`) live inside it too.')


def big(v):
    m = re.match(r'^(\d+)\.(\d+)\.(\d+)$', v)
    return bool(m) and m.group(3) == '0'


def posts(chosen, limit=LIMIT):
    newest = chosen[0][0]
    title = f'# Fantasy Glass UI {newest}' if len(chosen) == 1 else f'# Fantasy Glass UI {chosen[-1][0]} to {newest}'
    if big(newest): title += '\n\n' + BACKUP
    foot = (f'Every change, linked to its setting: <{SITE_URL}/changelog/#{anchor(newest)}>\n'
            f'Download: <{CURSEFORGE}> (or update in the CurseForge app)')
    body = []
    for i, (v, lines) in enumerate(chosen):
        if len(chosen) > 1: body += ([''] if i else []) + [f'## {v}']
        body += [discordify(ln) for ln in lines]
    room = limit - 40                                      # (space for the "(2/3)" mark and a little slack)
    out, cur = [], [title, '']
    def size(ls): return len('\n'.join(ls))
    for ln in body:
        for piece in split_long(ln, room - 10):
            if size(cur + [piece]) > room and size(cur) > 0:
                out.append(cur); cur = []
                if not piece.strip(): continue
            cur.append(piece)
    if size(cur + ['', foot]) > room: out.append(cur); cur = []
    out.append(cur + ['', foot])
    texts = ['\n'.join(trim(p)) for p in out]
    if len(texts) > 1: texts = [f'{t}\n\n({i}/{len(texts)})' for i, t in enumerate(texts, 1)]
    assert all(len(t) <= limit for t in texts), [len(t) for t in texts]
    return texts


def main(argv):
    out_dir, since, version, args = None, None, None, list(argv)
    while args:
        a = args.pop(0)
        if a == '--out': out_dir = args.pop(0)
        elif a == '--since': since = args.pop(0)
        else: version = a
    texts = posts(pick(releases(), version, since))
    for i, t in enumerate(texts, 1):
        print(f'----- post {i} of {len(texts)} ({len(t)} characters) -----')
        print(t)
        if out_dir:
            os.makedirs(out_dir, exist_ok=True)
            open(os.path.join(out_dir, f'discord-{i}.md'), 'w', encoding='utf-8').write(t + '\n')


if __name__ == '__main__':
    main(sys.argv[1:])
