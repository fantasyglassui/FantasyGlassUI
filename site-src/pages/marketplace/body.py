# Studio layouts (14.0; the owner's Community marketplace, brought into the site): reviewed codes for the add-on's
# Studio, a dashboard layout (FGN1;L;...) or an animation setting (FGN1;A;...), to copy and paste into /fgui nexus.
# The codes are in catalog.json and every one is checked by catalog.py (the same checks as the add-on) before the
# page is built; one that fails stops the build. The page draws each code from the code itself: a layout's panels
# where they sit on the dashboard, an animation's style, length and opacity. Its own page, linked both ways with the
# theme gallery (pages/gallery/): a theme is colors for /fgui look, these are the Studio's, so they are told apart.
import importlib.util, json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.normpath(HERE + '/../..'))
from site_tr import SITE

_spec = importlib.util.spec_from_file_location('fg_marketplace_catalog', os.path.join(HERE, 'catalog.py'))
catalog = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(catalog)

# the add-on's own names for what a panel shows (FantasySentinel.lua, S.source labels) and the animation styles
PANEL = {'fps': 'Frame rate', 'bags': 'Free bag slots', 'gold': 'Gold', 'clock': 'Session time'}
MODE = {'none': 'None', 'fade': 'Fade', 'glow': 'Glow'}


def rows():
    try:
        return catalog.read_catalog()
    except ValueError as err:
        raise SystemExit(f'pages/marketplace/catalog.json: {err} (see catalog.py)')


def words(ctx, s):
    """A catalog entry's own words: translated when site_tr.py has them, otherwise the author's English, marked so."""
    if ctx.lang == 'en' or s in SITE: return ctx.esc(ctx.T(s)), ''
    return ctx.esc(s), ' lang="en"'


def layout_view(ctx, parts):
    boxes = []
    for part in parts:
        pid, kind, x, y, w, h = part.split(',')
        name = ctx.esc(ctx.T(PANEL[kind]))
        boxes.append(f'<span class="mk-panel" style="left:{int(x) / 10:g}%;top:{int(y) / 10:g}%;width:{int(w) / 10:g}%;height:{int(h) / 10:g}%">{name}</span>')
    return (f'<div class="mk-dash" role="img" aria-label="{ctx.esc(ctx.F("A dashboard with %d panels", len(parts)))}">{"".join(boxes)}</div>'
            f'<p class="mk-facts">{ctx.F("Panels: %d", len(parts))}</p>')


def anim_view(ctx, mode, dur, op):
    secs, alpha = int(dur) / 1000, int(op) / 1000
    return (f'<div class="mk-anim" aria-hidden="true"><span class="mk-swatch mk-{mode}" style="--d:{secs:g}s;--o:{alpha:g}"></span></div>'
            f'<dl class="mk-facts"><div><dt>[[Style]]</dt><dd>{ctx.T(MODE[mode])}</dd></div>'
            f'<div><dt>[[Duration]]</dt><dd>{ctx.F("%s seconds", format(secs, ".1f"))}</dd></div>'
            f'<div><dt>[[Opacity]]</dt><dd>{round(alpha * 100)}%</dd></div></dl>')


def card(ctx, i, row):
    e = ctx.esc
    parts = row['code'].split(';')
    kind = 'layout' if parts[1] == 'L' else 'animation'
    view = layout_view(ctx, parts[2:]) if kind == 'layout' else anim_view(ctx, *parts[2:])
    title, tl = words(ctx, row['title'])
    desc, dl = words(ctx, row['description'])
    label = '[[Dashboard layout]]' if kind == 'layout' else '[[Animation]]'
    return f'''    <article class="mk card" id="{e(row["id"])}" data-k="{kind}">
      <span class="eyebrow">{label}</span>
      <h3{tl}>{title}</h3>
      <p class="mk-desc"{dl}>{desc}</p>
      {view}
      <p class="mk-by">[[By]] {e(row["author"])} · {ctx.F("Revision %d", row["revision"])}</p>
      <label class="mk-code"><span class="sr-only">[[Studio code]]</span><input type="text" readonly spellcheck="false" value="{e(row["code"])}" id="mk-code-{i}"></label>
      <p class="mk-do"><button type="button" class="btn small" data-copy="mk-code-{i}">[[Copy the code]]</button></p>
    </article>'''


def body(ctx):
    all_rows = rows()
    n = {'layout': sum(r['code'].startswith('FGN1;L;') for r in all_rows)}
    n['animation'] = len(all_rows) - n['layout']
    chips = ''.join(f'<button class="chip cut" type="button" data-k="{k}" aria-pressed="{str(k == "all").lower()}">{ctx.T(t)}<span>{c}</span></button>'
                    for k, t, c in (('all', 'All', len(all_rows)), ('layout', 'Layouts', n['layout']), ('animation', 'Animations', n['animation'])) if c or k == 'all')
    cards = '\n'.join(card(ctx, i, r) for i, r in enumerate(all_rows))
    return f'''<!-- Studio layouts, the community marketplace (14.0). pages/marketplace/body.py, catalog.json and catalog.py; see site-src/PAGES.md. -->
<div class="wrap narrow page-head">
  <span class="eyebrow">[[Community marketplace]]</span>
  <h1>[[Studio layouts]]</h1>
  <p class="lede">[[Dashboard layouts and animation settings for the add-on's Studio, shared as short codes. A code is plain text: nothing is downloaded and nothing runs.]]</p>
  <p class="start">[[In the game: <code>/fgui nexus</code>, paste the code, press Preview, then Apply.]]</p>
  <p class="start mk-jump"><a href="#how">[[How to use a code]]</a> · <a href="#codes">[[The codes]]</a> · <a href="#format">[[What a code can hold]]</a> · <a href="#join">[[Share your own code]]</a></p>
  <p class="start">[[Looking for colors? Themes are in the <a href="/gallery/">theme gallery</a>.]]</p>
</div>
<div class="wrap mk-wrap">
  <section class="mk-how" id="how" aria-labelledby="h-how">
    <h2 id="h-how">[[How to use a code]]</h2>
    <ol class="mk-steps">
      <li>[[Press Copy the code on the one you want.]]</li>
      <li>[[In the game, out of combat, type <code>/fgui nexus</code>. The Community marketplace window opens.]]</li>
      <li>[[Paste the code into its box and press Preview. The window says what the code holds: how many panels, or which animation. A code that fails a check is refused, and nothing changes.]]</li>
      <li>[[Press Apply. A layout takes the place of your Studio dashboard's layout, and your old one is kept for Undo in the designer. An animation takes the place of the Studio's animation setting.]]</li>
      <li>[[To see it or change it: <code>/fgui studio designer</code> for the layout, <code>/fgui studio dashboard</code> to show the dashboard, <code>/fgui studio animation</code> for the animation.]]</li>
    </ol>
  </section>
  <section class="mk-list" id="codes" aria-labelledby="h-codes">
    <h2 id="h-codes">[[The codes]]</h2>
    <div class="tools">
      <input class="search" id="mk-q" type="search" placeholder="[[Search the codes]]" aria-label="[[Search the codes]]" autocomplete="off">
      <div class="filters" id="mk-kind" role="group" aria-label="[[Kind of code]]">{chips}</div>
      <p class="count" id="mk-count" aria-live="polite" data-n="{len(all_rows)}">{ctx.F("Showing %d of %d", len(all_rows), len(all_rows))}</p>
    </div>
    <div class="mk-grid" id="mk-grid">
{cards}
    </div>
    <p class="placeholder" id="mk-none" hidden>[[No code matches that.]]</p>
  </section>
  <section class="mk-format" id="format" aria-labelledby="h-format">
    <h2 id="h-format">[[What a code can hold]]</h2>
    <div class="mk-cols">
      <div>
        <h3>[[A layout]]</h3>
        <p>[[Starts with <code>FGN1;L;</code> and holds 1 to 16 panels. Each panel has a name, what it shows (frame rate, free bag slots, gold or session time) and where it sits on the dashboard, in thousandths: at least 120 wide and 120 tall, and inside the dashboard.]]</p>
      </div>
      <div>
        <h3>[[An animation]]</h3>
        <p>[[Starts with <code>FGN1;A;</code> and holds a style (none, fade or glow), a duration of 0.5 to 5 seconds, and an opacity of 35 to 100 percent. The Studio never plays it in a fight, nor with Reduce motion or Safe flashing on.]]</p>
      </div>
      <div>
        <h3>[[Nothing else]]</h3>
        <p>[[A code is letters, numbers and the signs <code>, ; _ -</code>, at most 4096 of them. The add-on checks every part before Preview shows anything, and never runs a code. This site makes the same checks before a code is put up.]]</p>
      </div>
      <div>
        <h3>[[Your own]]</h3>
        <p>[[Make a layout in <code>/fgui studio designer</code> and press Save, then open <code>/fgui nexus</code> and press Export layout (or Export animation). The code appears in the box, ready to copy.]]</p>
      </div>
    </div>
  </section>
  <section class="mk-share" id="join" aria-labelledby="h-share">
    <h2 id="h-share">[[Share your own code]]</h2>
    <p>[[Send us the code with a title, a line about what it is for, and the name you want shown.]]</p>
    <p><a class="btn" href="{{{{discord}}}}">[[Post it on Discord]]</a> <a class="btn line" href="{{{{github}}}}/issues/new?title=Studio%20code%20for%20the%20marketplace">[[Or open an issue on GitHub]]</a></p>
    <p class="mk-fine">[[There are no uploads here: the codes are kept in the project's repository, and each one is read and checked by hand before it goes up. The whole list is also <a href="/marketplace/catalog.json">a JSON file</a>.]]</p>
  </section>
</div>
'''


def extra(out_dir, values):
    """The checked catalog, also served as /marketplace/catalog.json."""
    dest = os.path.join(out_dir, 'marketplace')
    os.makedirs(dest, exist_ok=True)
    with open(os.path.join(dest, 'catalog.json'), 'w', encoding='utf-8') as f:
        json.dump(rows(), f, ensure_ascii=False, indent=2)
        f.write('\n')
