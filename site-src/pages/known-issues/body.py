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


# ---- (15.0, idea 195) problems reported in #bug-reports on Discord, kept by hand in discord.json ------------------------
def discord(path=None):
    try: d = json.load(open(path or os.path.join(HERE, 'discord.json'), encoding='utf-8'))
    except (OSError, ValueError): return []
    out, seen = [], set()
    for i in d.get('issues', []):
        if not isinstance(i, dict): continue
        iid, title = str(i.get('id', '')), str(i.get('title', '')).strip()
        if not re.fullmatch(r'[a-z0-9-]{1,40}', iid) or not title or iid in seen:
            raise SystemExit(f'pages/known-issues/discord.json: each entry needs a short id (a-z, 0-9, -) and a title: {i!r}')
        if i.get('state') not in ('open', 'fixed'): raise SystemExit(f'pages/known-issues/discord.json: {iid}: state is open or fixed')
        for k in ('reported', 'fixed'):
            if i.get(k) and not re.fullmatch(r'\d{4}-\d\d-\d\d', str(i[k])): raise SystemExit(f'pages/known-issues/discord.json: {iid}: {k} as YYYY-MM-DD')
        seen.add(iid)
        out.append({'id': iid, 'title': title[:200], 'state': 'closed' if i['state'] == 'fixed' else 'open', 'opened': i.get('reported'),
                    'closed': i.get('fixed'), 'version': str(i.get('version') or ''), 'workaround': str(i.get('workaround') or '')[:600], 'labels': []})
    return out


def discord_card(i, en):
    way = (f'<div class="ki-way"><h3>[[Until it is fixed]]</h3><div{en}>{_safe(text(i["workaround"]))}</div></div>' if i.get('workaround') else '')
    if i['state'] == 'closed':
        ver = f' · <a href="/changelog/#v{esc(i["version"].replace(".", "-"))}">{esc(i["version"])}</a>' if i.get('version') else ''
        when = f'<span class="ki-when">[[Fixed]] {esc(i.get("closed") or "")}{ver}</span>'
    else:
        when = f'<span class="ki-when">[[Known since]] {esc(i.get("opened") or "")}</span>'
    return (f'<li class="ki card" id="d-{esc(i["id"])}"><h2 class="h3"><span{en}>{_safe(esc(i["title"]))}</span></h2>'
            f'<p class="ki-meta"><span class="ki-label ki-discord">[[Reported on Discord]]</span>{when}</p>{way}</li>')


def crash_free(ctx, path=None):
    """(15.0, idea 181) Error-free sessions by version, from crash_free.json (site-src/tools/crash_free.py): the
    counts players chose to send. Nothing when none were sent yet."""
    try:
        d = json.load(open(path or os.path.join(HERE, 'crash_free.json'), encoding='utf-8'))
    except (OSError, ValueError):
        return ''
    rows = [r for r in d.get('versions', []) if isinstance(r, dict) and isinstance(r.get('sessions'), int) and r['sessions'] > 0
            and isinstance(r.get('clean'), int) and isinstance(r.get('players'), int)][:6]
    if not rows:
        return ''
    trs = ''.join(f'<tr><th scope="row">{esc(r.get("v"))}</th><td>{round(r["clean"] * 100 / r["sessions"])}%</td>'
                  f'<td>{r["sessions"]}</td><td>{r["players"]}</td></tr>' for r in rows)
    return ('<section aria-labelledby="h-crash-free"><h2 id="h-crash-free">[[Error-free sessions by version]]</h2>'
            '<p>[[From players who chose to count them (Count error-free sessions, in the add-on) and sent us the code in their problem report. A session runs from login to logout or reload.]]</p>'
            '<table class="ki-sessions"><thead><tr><th scope="col">[[Version]]</th><th scope="col">[[Error-free]]</th>'
            f'<th scope="col">[[Sessions]]</th><th scope="col">[[Players]]</th></tr></thead><tbody>{trs}</tbody></table></section>')


def body(ctx):
    fetched, issues = load()
    from_discord = discord()
    en = '' if ctx.lang == 'en' else ' lang="en"'
    now = [i for i in issues if i.get('state') == 'open']
    fixed = recent(fetched, issues)
    d_now = [i for i in from_discord if i['state'] == 'open']
    d_fixed = recent(fetched or datetime.date.today().isoformat(), from_discord)
    if now or d_now:
        open_html = '<ol class="ki-list">' + ''.join(card(i, en) for i in now) + ''.join(discord_card(i, en) for i in d_now) + '</ol>'
    else:
        open_html = '<p class="ki-none card filled">[[Nothing is known to be wrong right now.]]</p>'
    fixed_html = ''
    if fixed or d_fixed:
        fixed_html = ('<section aria-labelledby="h-fixed"><h2 id="h-fixed">[[Fixed lately]]</h2>'
                      '<ol class="ki-list fixed">' + ''.join(card(i, en) for i in fixed) + ''.join(discord_card(i, en) for i in d_fixed) + '</ol></section>')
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
  {crash_free(ctx)}
  <aside class="ki-how card" aria-labelledby="h-ki-how"><h2 id="h-ki-how" class="h3">[[Something else wrong?]]</h2>
    <p>[[Reported something in <b>#bug-reports</b> on <a href="{{{{discord}}}}">Discord</a>? Once we can make it happen too, it is listed here with a way round it, marked Reported on Discord, until it has an issue on GitHub.]]</p>
    <p>[[In the game, open <code>/fgui</code>, press <b>Report a Problem</b> and paste the text into <a href="{{{{github}}}}/issues/new/choose">a new issue on GitHub</a> or on <a href="{{{{discord}}}}">Discord</a>. Fixes are listed in the <a href="{{{{url:changelog}}}}">changelog</a>.]]</p>
  </aside>
</div>
'''
