# (14.5) Known issues: the problems we know about, from the GitHub issues labelled known-issue, as they were when
# site-src/tools/known_issues.py last ran (issues.json, here). Open ones first, each with its way round it when the
# issue gives one; then those fixed in the last 90 days. The issues' own words are in English in every language.
# The build calls body(ctx); see site-src/PAGES.md.
import datetime, html, json, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
ISSUES = 'https://github.com/fantasyglassui/FantasyGlassUI/issues'
LIVE = ISSUES + '?q=is%3Aissue+label%3Aknown-issue'
RECENT_DAYS = 90


def load(path=None):
    d = json.load(open(path or os.path.join(HERE, 'issues.json'), encoding='utf-8'))
    return d.get('fetched') or '', [i for i in d.get('issues', []) if isinstance(i, dict) and isinstance(i.get('number'), int)]


def esc(s): return html.escape(str(s or ''), quote=True)


def _safe(t):
    # the build reads double square brackets and double braces as its own markers; in an issue they are only text
    return t.replace('[', '&#91;').replace(']', '&#93;').replace('{', '&#123;').replace('}', '&#125;')


def text(t):
    """An issue's workaround as paragraphs and bullet lines: escaped, with `code` kept, nothing else of Markdown."""
    out, items = [], []
    def flush():
        if items: out.append('<ul>' + ''.join(f'<li>{x}</li>' for x in items) + '</ul>'); items.clear()
    for para in re.split(r'\n\s*\n', t.strip()):
        for ln in para.split('\n'):
            s = re.sub(r'`([^`]+)`', r'<code>\1</code>', esc(ln.strip()))
            s = re.sub(r'\*\*(.+?)\*\*', r'\1', s)
            if not s: continue
            m = re.match(r'^(?:[-*]|\d+[.)])\s+(.*)$', s)
            if m: items.append(m.group(1))
            else: flush(); out.append(f'<p>{s}</p>')
        flush()
    return ''.join(out)


def recent(fetched, issues):
    try: day = datetime.date.fromisoformat(fetched)
    except ValueError: return []
    keep = []
    for i in issues:
        if i.get('state') != 'closed' or not i.get('closed'): continue
        try: closed = datetime.date.fromisoformat(i['closed'])
        except ValueError: continue
        if (day - closed).days <= RECENT_DAYS: keep.append(i)
    return keep


def card(i, en):
    labels = ''.join(f'<span class="ki-label">{esc(l)}</span>' for l in i.get('labels', []))
    way = (f'<div class="ki-way"><h3>[[Until it is fixed]]</h3><div{en}>{_safe(text(i["workaround"]))}</div></div>' if i.get('workaround') else '')
    when = (f'<span class="ki-when">[[Fixed]] {esc(i["closed"])}</span>' if i.get('state') == 'closed'
            else f'<span class="ki-when">[[Known since]] {esc(i.get("opened") or "")}</span>')
    return (f'<li class="ki card" id="issue-{i["number"]}"><h2 class="h3"><span{en}>{_safe(esc(i["title"]))}</span></h2>'
            f'<p class="ki-meta"><a href="{ISSUES}/{i["number"]}">#{i["number"]}</a>{when}{labels}</p>{way}</li>')


def body(ctx):
    fetched, issues = load()
    en = '' if ctx.lang == 'en' else ' lang="en"'
    now = [i for i in issues if i.get('state') == 'open']
    fixed = recent(fetched, issues)
    if now:
        open_html = '<ol class="ki-list">' + ''.join(card(i, en) for i in now) + '</ol>'
    else:
        open_html = '<p class="ki-none card filled">[[Nothing is known to be wrong right now.]]</p>'
    fixed_html = ''
    if fixed:
        fixed_html = ('<section aria-labelledby="h-fixed"><h2 id="h-fixed">[[Fixed lately]]</h2>'
                      '<ol class="ki-list fixed">' + ''.join(card(i, en) for i in fixed) + '</ol></section>')
    checked = f'<p class="faint">{ctx.F("Checked on %s.", esc(fetched))} <a href="{LIVE}">[[The live list on GitHub]]</a></p>' if fetched else ''
    return f'''<!-- Known issues (14.5). pages/known-issues/body.py, from issues.json (site-src/tools/known_issues.py). -->
<div class="wrap narrow page-head">
  <h1>[[Known issues]]</h1>
  <p class="lede">[[The problems we know about and are working on, from the issues on GitHub marked known-issue. Where there is a way round one until the fix, it is here too.]]</p>
  {checked}
</div>
<div class="wrap narrow ki-wrap">
  <section aria-labelledby="h-now"><h2 id="h-now">[[Known right now]]</h2>
  {open_html}
  </section>
  {fixed_html}
  <aside class="ki-how card" aria-labelledby="h-ki-how"><h2 id="h-ki-how" class="h3">[[Something else wrong?]]</h2>
    <p>[[In the game, open <code>/fgui</code>, press <b>Report a Problem</b> and paste the text into <a href="{{{{github}}}}/issues/new/choose">a new issue on GitHub</a> or on <a href="{{{{discord}}}}">Discord</a>. Fixes are listed in the <a href="{{{{url:changelog}}}}">changelog</a>.]]</p>
  </aside>
</div>
'''
