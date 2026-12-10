"""(14.5) The Known issues page's list (pages/known-issues/issues.json), from the GitHub issues labelled known-issue.

    python3 site-src/tools/known_issues.py      # fetch them (set GITHUB_TOKEN for a higher rate limit), then build the site
    python3 site-src/tools/known_issues.py --show

The site has no server, so the page shows the list as it was when this last ran (it says the day) and links the live
list on GitHub. Run it before each publish. Kept for each issue: its number, title, open or closed, the days it was
opened and closed, its other labels, and the text under a "Workaround" heading in its body (the way round it until
the fix). Never its author or comments.
To mark an issue: give it the label known-issue on GitHub, and write the way round under a heading "## Workaround".
(15.5) It then writes the open ones into the add-on too (known_issues_addon.py), for /fgui issues: run it before each release."""
import datetime
import json
import os
import re
import sys
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), 'pages', 'known-issues', 'issues.json')
REPO = 'fantasyglassui/FantasyGlassUI'
LABEL = 'known-issue'
API = f'https://api.github.com/repos/{REPO}/issues?labels={LABEL}&state=all&per_page=100&sort=updated'


def workaround(body):
    """The text under a "Workaround" (or "Way round it") heading, up to the next heading, as plain lines."""
    lines, take = [], False
    for ln in (body or '').replace('\r\n', '\n').split('\n'):
        h = re.match(r'^\s*(?:#{1,6}\s*|\*\*)(.+?)(?:\*\*)?\s*:?\s*$', ln)
        if h and re.match(r'(?i)(workaround|way round)', h.group(1).strip()):
            take = True; continue
        if take and re.match(r'^\s*#{1,6}\s', ln): break
        if take: lines.append(ln.rstrip())
    text = '\n'.join(lines).strip()
    text = re.sub(r'<!--.*?-->', '', text, flags=re.S).strip()
    return text[:600]


def day(stamp): return stamp[:10] if isinstance(stamp, str) and re.match(r'\d{4}-\d\d-\d\d', stamp) else None


def simplify(raw):
    out = []
    for it in raw:
        if 'pull_request' in it: continue
        out.append({
            'number': it['number'],
            'title': str(it.get('title', '')).strip()[:200],
            'state': 'closed' if it.get('state') == 'closed' else 'open',
            'opened': day(it.get('created_at')),
            'closed': day(it.get('closed_at')),
            'labels': sorted(l['name'] for l in it.get('labels', []) if isinstance(l, dict) and l.get('name') and l['name'] != LABEL),
            'workaround': workaround(it.get('body')),
        })
    out.sort(key=lambda i: -i['number'])
    return out


def fetch():
    req = urllib.request.Request(API, headers={'Accept': 'application/vnd.github+json', 'User-Agent': 'fantasyglassui-site-build'})
    if os.environ.get('GITHUB_TOKEN'): req.add_header('Authorization', 'Bearer ' + os.environ['GITHUB_TOKEN'])
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.loads(r.read().decode('utf-8'))


def main(argv):
    if '--show' in argv:
        print(open(OUT, encoding='utf-8').read()); return
    issues = simplify(fetch())
    data = {'fetched': datetime.date.today().isoformat(), 'issues': issues}
    with open(OUT, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=1); f.write('\n')
    print(f'pages/known-issues/issues.json: {sum(i["state"] == "open" for i in issues)} open, {sum(i["state"] == "closed" for i in issues)} closed')
    import known_issues_addon                     # (15.5) and the open ones into the add-on, for /fgui issues
    known_issues_addon.main([])


if __name__ == '__main__':
    main(sys.argv[1:])
