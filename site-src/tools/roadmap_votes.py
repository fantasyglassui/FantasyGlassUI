"""(15.0, idea 199) Votes on the Roadmap's "Thinking about it" ideas, counted from GitHub (pages/roadmap/votes.json).

    python3 site-src/tools/roadmap_votes.py        # count them (set GITHUB_TOKEN for a higher rate limit), then build the site
    python3 site-src/tools/roadmap_votes.py --show

The site has no server, so a vote is a thumbs-up on a GitHub issue whose title starts "Vote: #<the idea's number>". The
Roadmap's "Vote for it" link opens such an issue with its title filled in; once one exists, the link goes to it, and
anyone adds a thumbs-up there. This counts the thumbs-up of every open issue so titled (several for one idea are added
up; the link goes to the one with the most) and writes the counts with the day. Kept: the idea's number, the issue's
number and the count. Never who voted, the issue's author or its comments. Run it before each publish, like
known_issues.py."""
import datetime
import json
import os
import re
import sys
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), 'pages', 'roadmap', 'votes.json')
REPO = 'fantasyglassui/FantasyGlassUI'
API = f'https://api.github.com/repos/{REPO}/issues?state=open&per_page=100&page=%d'
TITLE = re.compile(r'^\s*Vote:\s*#(\d+)\b', re.I)


def count(raw):
    """{idea number (str): {"issue": the most-voted issue, "up": thumbs-up of them all}} from GitHub's issue list."""
    out = {}
    for it in raw:
        if 'pull_request' in it or it.get('state', 'open') != 'open': continue
        m = TITLE.match(str(it.get('title', '')))
        if not m: continue
        up = (it.get('reactions') or {}).get('+1', 0)
        up = up if isinstance(up, int) and up >= 0 else 0
        n = str(int(m.group(1)))
        cur = out.setdefault(n, {'issue': it['number'], 'up': 0, '_best': -1})
        cur['up'] += up
        if up > cur['_best']: cur['issue'], cur['_best'] = it['number'], up
    for v in out.values(): v.pop('_best', None)
    return out


def fetch():
    raw = []
    for page in range(1, 11):
        req = urllib.request.Request(API % page, headers={'Accept': 'application/vnd.github+json', 'User-Agent': 'fantasyglassui-site-build'})
        if os.environ.get('GITHUB_TOKEN'): req.add_header('Authorization', 'Bearer ' + os.environ['GITHUB_TOKEN'])
        with urllib.request.urlopen(req, timeout=30) as r:
            got = json.loads(r.read().decode('utf-8'))
        raw += got
        if len(got) < 100: break
    return raw


def main(argv):
    if '--show' in argv:
        print(open(OUT, encoding='utf-8').read()); return
    votes = count(fetch())
    with open(OUT, 'w', encoding='utf-8') as f:
        json.dump({'fetched': datetime.date.today().isoformat(), 'votes': votes}, f, ensure_ascii=False, indent=1, sort_keys=True); f.write('\n')
    print(f'pages/roadmap/votes.json: {len(votes)} ideas with votes, {sum(v["up"] for v in votes.values())} votes')


if __name__ == '__main__':
    main(sys.argv[1:])
