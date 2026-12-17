# (15.0, idea 197) Beta testers: the Beta tester role on Discord, beta builds first through the CurseForge app's Beta
# setting, what to look at and how to report, and how to go back. Whether a beta is out now comes from the repository
# at build time: the newest tag like 15.0.0-beta.2 that is newer than the newest release tag (git tag), else none.
# The role itself is given on Discord (by hand, or picked by the member in Discord's own Channels and Roles): this
# site has no server and no bot, so nothing here touches Discord.
import html, os, re, subprocess

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))


def _key(v):
    m = re.fullmatch(r"(\d+)\.(\d+)\.(\d+)(?:-beta\.(\d+))?", v)
    if not m: return None
    a, b, c, beta = m.groups()
    return (int(a), int(b), int(c), int(beta) if beta else 10 ** 6)        # (a release sorts after its betas)


def current_beta(tags=None):
    """The newest beta tag newer than every release tag, or None."""
    if tags is None:
        try: tags = subprocess.run(["git", "tag"], cwd=ROOT, capture_output=True, text=True, timeout=30).stdout.split()
        except Exception: tags = []
    keyed = [(k, t) for t in tags for k in [_key(t)] if k]
    if not keyed: return None
    newest = max(keyed)
    return newest[1] if "-beta." in newest[1] else None


# ---- (15.5, idea 200) the tester checklist: the same steps as /fgui acceptance in the game -------------------------
# Read at build time from FantasyGlassUI/LiveAcceptance15.lua (ns.LIVE_ACCEPTANCE, made from specs/plans/LIVE_ACCEPTANCE.md):
# each step with its id, its section and its words (for testers, in English in every language). The ticks are kept in
# this browser only (script.js); the game keeps its own ticks per character.
ACCEPTANCE = os.path.join(ROOT, "FantasyGlassUI", "LiveAcceptance15.lua")


def checklist_items(path=None):
    """[(section, [(id, text)])] in the file's order. (15.6: ids such as "ref05-01", as well as the older hex ones.)"""
    try: src = open(path or ACCEPTANCE, encoding="utf-8").read()
    except OSError: return []
    out = []
    for iid, sec, text in re.findall(r'\{ id = "([0-9A-Za-z_-]{2,32})", section = "((?:[^"\\]|\\.)*)", text = "((?:[^"\\]|\\.)*)" \}', src):
        text = text.replace('\\"', '"')
        if not out or out[-1][0] != sec: out.append((sec, []))
        out[-1][1].append((iid, text))
    return out


def checklist_html(ctx):
    groups = checklist_items()
    if not groups: return ''
    e = lambda s: html.escape(s, quote=True).replace('[', '&#91;').replace('{', '&#123;')
    n = sum(len(items) for _, items in groups)
    secs = ''.join(f'<h3 lang="en">{e(sec)}</h3><ul class="beta-check">'
                   + ''.join(f'<li><label><input type="checkbox" data-id="{iid}"> <span lang="en">{e(text)}</span></label></li>' for iid, text in items)
                   + '</ul>' for sec, items in groups)
    return (f'<section aria-labelledby="h-check" id="checklist"><h2 id="h-check">{ctx.F("Tester checklist for %s", html.escape(ctx.version))}</h2>'
            '<p>[[The same steps as <code>/fgui acceptance</code> in the game, to tick off as you test. Your ticks here stay in this browser; the game keeps its own for each character.]]</p>'
            f'<p class="beta-count" id="beta-count" role="status" data-n="{n}" data-fmt="[[%d of %d done]]">{ctx.F("%d of %d done", 0, n)}</p>'
            f'{secs}<p><button type="button" class="btn line small" id="beta-clear">[[Clear my ticks]]</button></p></section>')


def body(ctx):
    b = current_beta()
    now = (f'<p class="beta-now card filled"><b>{ctx.F("A beta is out now: %s.", ctx.esc(b))}</b> [[Switch to Beta in the CurseForge app to get it.]]</p>' if b
           else '<p class="beta-now card filled">[[No beta is out right now. The next one is announced in the beta testers\' channel on Discord first.]]</p>')
    return f'''<!-- Beta testers (15.0). pages/beta/body.py; see site-src/PAGES.md. -->
<div class="wrap narrow page-head">
  <span class="eyebrow">[[Try it first]]</span>
  <h1>[[Beta testers]]</h1>
  <p class="lede">[[Beta testers get new versions before everyone else, and tell us what breaks before it reaches every player.]]</p>
  {{{{status}}}}
</div>
<div class="wrap narrow beta">
  {now}
  <section aria-labelledby="h-join"><h2 id="h-join">[[Become a beta tester]]</h2>
    <ol class="beta-steps">
      <li>[[Join our <a href="{{{{discord}}}}">Discord</a>, and ask for the <b>Beta tester</b> role (or pick it in Channels and Roles, where the server offers it). The role opens the beta testers' channel, where each beta is announced first, with what to look at.]]</li>
      <li>[[In the CurseForge app, open Fantasy Glass UI's settings and set its release type to <b>Beta</b>. Betas then come to you as soon as they are out.]]</li>
      <li>[[Play as you always do. A beta says so when you log in, so you always know which one you have.]]</li>
    </ol>
  </section>
  <section aria-labelledby="h-report"><h2 id="h-report">[[When something is wrong]]</h2>
    <p>[[In the game, open <code>/fgui</code> and press <b>Report a problem</b>: it writes what we need, the beta's version among it. Paste it in the beta testers' channel or in <a href="{{{{github}}}}/issues/new/choose">a new issue on GitHub</a>, with what you did just before.]]</p>
    <p>[[What we know about is on <a href="/known-issues/">Known issues</a>, and what each beta changed is in the <a href="/changelog/">changelog</a> once it is out.]]</p>
  </section>
  {checklist_html(ctx)}
  <section aria-labelledby="h-back"><h2 id="h-back">[[Going back]]</h2>
    <p>[[Set the release type back to <b>Release</b> in the CurseForge app. You keep the beta until the next release comes out, or reinstall to go back at once. Your settings stay as they are: a beta never needs a new profile.]]</p>
    <p>[[Leaving the testers is as easy: ask on Discord to drop the role, or remove it yourself in Channels and Roles.]]</p>
  </section>
  <section aria-labelledby="h-fine"><h2 id="h-fine">[[Good to know]]</h2>
    <ul>
      <li>[[A beta can have bugs. Keep a copy of your WTF folder if your setup matters to you.]]</li>
      <li>[[Nothing is sent from the game by itself: a report goes only where you paste it.]]</li>
      <li>[[Testers are thanked in the changelog of the release they helped, by the name they want, if they want.]]</li>
    </ul>
  </section>
</div>
'''
