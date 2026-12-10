"""(15.5, ideas 193 and 194) Likes on the players' guides and votes on the players' themes, counted from GitHub, as the
Roadmap's votes are (roadmap_votes.py): the site has no server, so a like or a vote is a thumbs-up on a GitHub issue.

    python3 site-src/tools/community_votes.py        # count them (set GITHUB_TOKEN for a higher rate limit), then build the site
    python3 site-src/tools/community_votes.py --show

A guide's issue is titled "Guide: <its id>" (pages/guides-gallery/guides.json), a theme's "Theme: <its slug>" (the
gallery's name in lower case, words joined by -, as theme_key() makes it). Each card's link opens its issue, or a new
one with the title filled in when there is none yet. This counts the thumbs-up of every open issue so titled (several
for one entry are added up; the link goes to the one with the most) and writes pages/guides-gallery/likes.json and
pages/gallery/votes.json with the day. Kept: the entry, the issue's number and the count. Never who voted, the issue's
author or its comments. The owner moderates as on any issue: closing or locking one takes it out of the count.
Run it before each publish, with known_issues.py and roadmap_votes.py."""
import datetime
import json
import os
import re
import sys
import urllib.parse

HERE = os.path.dirname(os.path.abspath(__file__))
PAGES = os.path.join(os.path.dirname(HERE), 'pages')
ISSUES = 'https://github.com/fantasyglassui/FantasyGlassUI/issues'
KINDS = {
    'guide': {'prefix': 'Guide', 'file': os.path.join(PAGES, 'guides-gallery', 'likes.json'),
              'body': 'A like for the guide "%(name)s" in the guide gallery (https://fantasyglassui.com/guides-gallery/#g-%(key)s).\n\n'
                      'Give this issue a thumbs-up if the guide helped you; say below what was good or what to fix.'},
    'theme': {'prefix': 'Theme', 'file': os.path.join(PAGES, 'gallery', 'votes.json'),
              'body': 'A vote for the theme "%(name)s" in the players\' theme gallery (https://fantasyglassui.com/gallery/).\n\n'
                      'Give this issue a thumbs-up to vote for it; say below what you like about it.'},
}
KEY = re.compile(r'[a-z0-9][a-z0-9-]{0,60}')


def theme_key(name):
    """A gallery theme's key: its name in lower case, words joined by -."""
    return re.sub(r'[^a-z0-9]+', '-', str(name).lower()).strip('-')


def count(raw, prefix):
    """{entry key: {"issue": the most-liked issue, "up": thumbs-up of them all}} from GitHub's issue list."""
    title = re.compile(r'^\s*' + re.escape(prefix) + r':\s*([A-Za-z0-9][A-Za-z0-9-]*)\s*$')
    out = {}
    for it in raw:
        if 'pull_request' in it or it.get('state', 'open') != 'open': continue
        m = title.match(str(it.get('title', '')))
        if not m: continue
        key = m.group(1).lower()
        if not KEY.fullmatch(key): continue
        up = (it.get('reactions') or {}).get('+1', 0)
        up = up if isinstance(up, int) and up >= 0 else 0
        cur = out.setdefault(key, {'issue': it['number'], 'up': 0, '_best': -1})
        cur['up'] += up
        if up > cur['_best']: cur['issue'], cur['_best'] = it['number'], up
    for v in out.values(): v.pop('_best', None)
    return out


def load(kind, path=None):
    """(the day they were counted, {entry key: {issue, up}}); ('', {}) when nothing was counted yet."""
    try: d = json.load(open(path or KINDS[kind]['file'], encoding='utf-8'))
    except (OSError, ValueError): return '', {}
    out = {}
    for k, x in (d.get('votes') or {}).items():
        if KEY.fullmatch(str(k)) and isinstance(x, dict) and isinstance(x.get('issue'), int) and isinstance(x.get('up'), int) and x['up'] >= 0:
            out[str(k)] = x
    return str(d.get('fetched') or ''), out


def link(kind, key, name, got):
    """The entry's issue, or a new issue with its title and text filled in."""
    if got: return f'{ISSUES}/{got["issue"]}'
    k = KINDS[kind]
    return ISSUES + '/new?' + urllib.parse.urlencode({'title': f'{k["prefix"]}: {key}', 'body': k['body'] % {'name': name, 'key': key}})


def html_line(ctx, kind, key, name, got):
    """The line under a card: its count and the link (the words marked for the build to translate)."""
    import html
    n = got['up'] if got else 0
    label = '[[Like it on GitHub]]' if kind == 'guide' else '[[Vote on GitHub]]'
    return (f'<p class="cv"><span class="cv-n" aria-label="{html.escape(ctx.F("Thumbs-up on GitHub: %d", n), quote=True)}">{n}</span> '
            f'<a class="btn line small" href="{html.escape(link(kind, key, name, got), quote=True)}" rel="noopener">{label}</a></p>')


def main(argv):
    if '--show' in argv:
        for k in KINDS: print(open(KINDS[k]['file'], encoding='utf-8').read())
        return
    sys.path.insert(0, HERE)
    from roadmap_votes import fetch
    raw = fetch()
    day = datetime.date.today().isoformat()
    for kind, k in KINDS.items():
        got = count(raw, k['prefix'])
        with open(k['file'], 'w', encoding='utf-8') as f:
            json.dump({'fetched': day, 'votes': got}, f, ensure_ascii=False, indent=1, sort_keys=True); f.write('\n')
        print(f'{os.path.relpath(k["file"], PAGES)}: {len(got)} entries, {sum(v["up"] for v in got.values())} thumbs-up')


if __name__ == '__main__':
    main(sys.argv[1:])
