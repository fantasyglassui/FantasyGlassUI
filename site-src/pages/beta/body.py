# (15.0, idea 197) Beta testers: the Beta tester role on Discord, beta builds first through the CurseForge app's Beta
# setting, what to look at and how to report, and how to go back. Whether a beta is out now comes from the repository
# at build time: the newest tag like 15.0.0-beta.2 that is newer than the newest release tag (git tag), else none.
# The role itself is given on Discord (by hand, or picked by the member in Discord's own Channels and Roles): this
# site has no server and no bot, so nothing here touches Discord.
import os, re, subprocess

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
