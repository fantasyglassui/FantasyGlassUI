# The guide gallery (15.0, idea 189): quest guides players shared, each with its share code (the guide's text, pasted
# in the game with /fgui guide paste). The guides are in guides.json; every code is checked line by line the way the
# add-on reads it (Guide and Gold's check_guide, the same rules as GuideCodec.lua's GuideParseLine) and its name and
# steps must match the entry, or the build stops. Filter by faction and by your level, search by name or zone; the
# filters run in script.js. The checked list is also served as /guides-gallery/guides.json.
# Example entries are made from the add-on's own guides by site-src/tools/guides_gallery_examples.py.
import importlib.util, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.normpath(HERE + '/../..'))
from site_tr import SITE
sys.path.insert(0, os.path.normpath(HERE + '/../../tools'))
import community_votes                   # (15.5, idea 193) likes: thumbs-up on GitHub, counted at build time

_spec = importlib.util.spec_from_file_location('fg_guides_gallery_check', os.path.normpath(HERE + '/../guide-and-gold/body.py'))
_gg = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_gg)

FIELDS = {'id', 'name', 'author', 'faction', 'levels', 'zones', 'steps', 'added', 'code'}
FACTIONS = {'Alliance', 'Horde', 'Both'}
WHERE = 'guides-gallery/guides.json'


def check(g):
    """One entry: its fields, and its code as the add-on reads it. Returns the entry, or stops the build."""
    gid = g.get('id', '?') if isinstance(g, dict) else '?'
    def bad(why): raise SystemExit(f'{WHERE}: {gid}: {why} (see the "_about" at the top of the file)')
    if not isinstance(g, dict) or not FIELDS <= set(g) or not set(g) <= FIELDS | {'example'}: bad('the fields are ' + ', '.join(sorted(FIELDS)) + ' (and "example")')
    if not isinstance(g['name'], str) or not 1 <= len(g['name'].encode('utf-8')) <= 60: bad('a name is 1 to 60 bytes, as in the game')
    if not isinstance(g['author'], str) or not 1 <= len(g['author'].encode('utf-8')) <= 40 or any(ord(c) < 32 for c in g['author']): bad('an author is 1 to 40 bytes')
    if g['faction'] not in FACTIONS: bad('faction is Alliance, Horde or Both')
    lv = g['levels']
    if not (isinstance(lv, list) and len(lv) == 2 and all(type(v) is int for v in lv) and 1 <= lv[0] <= lv[1] <= 60): bad('levels is [from, to], 1 to 60')
    if not (isinstance(g['zones'], list) and 1 <= len(g['zones']) <= 12 and all(isinstance(z, str) and 0 < len(z) <= 40 for z in g['zones'])): bad('zones is a list of 1 to 12 zone names')
    if not (isinstance(g['added'], str) and re.fullmatch(r'20\d\d-[01]\d-[0-3]\d', g['added'])): bad('added is a date, YYYY-MM-DD')
    if not isinstance(g['code'], str) or len(g['code']) > 400000: bad('the code is the guide\'s text')
    try:
        info, steps = _gg.check_guide({'id': gid, 'text': g['code']})
    except SystemExit as err:
        raise SystemExit(str(err).replace('guide-and-gold/guides.json', WHERE))
    if info.get('guide', '').strip() != g['name']: bad(f'the name must be the code\'s "guide:" line ({info.get("guide", "")!r})')
    if g['steps'] != steps: bad(f'steps is {g["steps"]}, but the code has {steps}')
    return g


def rows():
    data = json.load(open(HERE + '/guides.json', encoding='utf-8'))
    out, seen = [], set()
    for g in data.get('guides', []):
        check(g)
        if g['id'] in seen: raise SystemExit(f'{WHERE}: {g["id"]}: two entries with this id')
        seen.add(g['id'])
        out.append(g)
    return out


def words(ctx, s):
    """A guide's own words (its name, a zone): translated when site_tr.py has them, otherwise as written, marked English."""
    if ctx.lang == 'en' or s in SITE: return _gg._attr(ctx.T(s)), ''
    return _gg._attr(s), ' lang="en"'


def card(ctx, g, likes=None):
    e, gid = ctx.esc, g['id']
    name, nl = words(ctx, g['name'])
    zones = ', '.join(f'<span{zl}>{z}</span>' for z, zl in (words(ctx, z) for z in g['zones']))
    faction = {'Alliance': '[[Alliance]]', 'Horde': '[[Horde]]', 'Both': '[[Alliance and Horde]]'}[g['faction']]
    badge = ' <span class="gg-ex">[[Example]]</span>' if g.get('example') else ''
    note = '<p class="gg-note">[[An example made from a guide that comes with the add-on, to show what a shared guide looks like. Its name ends in "example", so it does not take the place of the add-on\'s own copy.]]</p>' if g.get('example') else ''
    find = ' '.join([g['name'], g['author']] + g['zones']).lower()
    return f'''    <article class="gg card" id="g-{e(gid)}" data-f="{e(g["faction"])}" data-lo="{g["levels"][0]}" data-hi="{g["levels"][1]}" data-q="{_gg._attr(find)}">
      <span class="eyebrow">{faction}{badge}</span>
      <h3{nl}>{name}</h3>
      <p class="gg-by">[[By]] {_gg._attr(g["author"])}</p>
      <dl class="gg-facts">
        <div><dt>[[Levels]]</dt><dd>{g["levels"][0]}–{g["levels"][1]}</dd></div>
        <div><dt>[[Steps]]</dt><dd>{g["steps"]}</dd></div>
        <div><dt>[[Zones]]</dt><dd>{zones}</dd></div>
        <div><dt>[[Added]]</dt><dd><time datetime="{e(g["added"])}">{e(g["added"])}</time></dd></div>
      </dl>
      {note}
      {community_votes.html_line(ctx, "guide", gid, g["name"], (likes or {}).get(gid))}
      <details class="gg-code"><summary>[[Show the share code]]</summary>
        <label><span class="sr-only">[[Share code]]</span><textarea readonly rows="8" spellcheck="false" id="gg-code-{e(gid)}">{_gg._attr(g["code"])}</textarea></label>
      </details>
      <p class="gg-do"><button type="button" class="btn small" data-copy-guide="gg-code-{e(gid)}" data-done="[[Copied]]" data-fail="[[Select the text and copy it]]">[[Copy the share code]]</button> <a class="btn line small" href="#g-{e(gid)}">[[Link to this guide]]</a></p>
    </article>'''


def body(ctx):
    all_rows = rows()
    n = {f: sum(g['faction'] in (f, 'Both') for g in all_rows) for f in ('Alliance', 'Horde')}
    chips = ''.join(f'<button class="chip cut" type="button" data-f="{k}" aria-pressed="{str(k == "all").lower()}">{ctx.T(t)}<span>{c}</span></button>'
                    for k, t, c in (('all', 'All', len(all_rows)), ('Alliance', 'Alliance', n['Alliance']), ('Horde', 'Horde', n['Horde'])))
    fetched, likes = community_votes.load('guide')
    ranked = sorted(all_rows, key=lambda g: -(likes.get(g['id'], {}).get('up', 0)))     # (15.5) the most liked first
    cards = '\n'.join(card(ctx, g, likes) for g in ranked)
    counted = f'<p class="count">{ctx.F("Likes counted on %s.", ctx.esc(fetched))}</p>' if fetched else ''
    count = len(all_rows)
    return f'''<!-- The guide gallery (15.0, idea 189). pages/guides-gallery/body.py and guides.json; see site-src/PAGES.md. -->
<div class="wrap narrow page-head">
  <span class="eyebrow">[[Quest guides]]</span>
  <h1>[[Guide gallery]]</h1>
  <p class="lede">[[Levelling guides players wrote and shared, to copy into the add-on's quest guide. A guide is words and numbers: nothing is downloaded and nothing runs.]]</p>
  <p class="start">[[In the game: <code>/fgui guide paste</code>, paste the share code with Ctrl+V, then press Save and follow.]]</p>
  <p class="start gg-jump"><a href="#how">[[How to load a guide]]</a> · <a href="#guides">[[The guides]]</a> · <a href="#share">[[Share your own guide]]</a></p>
  <p class="start">[[New to the quest guide? Start on the <a href="/guide-and-gold/#guides">Guide and Gold</a> page.]]</p>
</div>
<div class="wrap gg-wrap">
  <section class="gg-how" id="how" aria-labelledby="h-how">
    <h2 id="h-how">[[How to load a guide]]</h2>
    <ol class="gg-steps">
      <li>[[Press Copy the share code on the guide you want.]]</li>
      <li>[[In the game, type <code>/fgui guide paste</code>. The Quest guide window opens with an empty guide. (Or open <code>/fgui guide</code> and choose <b>Write or paste a guide</b>.)]]</li>
      <li>[[Click in the box, select what is there with Ctrl+A and paste the code with Ctrl+V.]]</li>
      <li>[[Press <b>Save and follow</b>. The add-on checks every line as it saves and says which lines it could not read; a guide of the same name you already have is only replaced after a second Save.]]</li>
      <li>[[The guide is now in your list of guides (<code>/fgui guide</code>), to follow on any character.]]</li>
    </ol>
  </section>
  <section class="gg-list" id="guides" aria-labelledby="h-guides">
    <h2 id="h-guides">[[The guides]]</h2>
    <div class="tools">
      <input class="search" id="gg-q" type="search" placeholder="[[Search by name or zone]]" aria-label="[[Search by name or zone]]" autocomplete="off">
      <div class="filters" id="gg-faction" role="group" aria-label="[[Faction]]">{chips}</div>
      <label class="gg-level">[[Your level]] <input id="gg-level" type="number" min="1" max="60" inputmode="numeric" placeholder="[[Any]]"></label>
      <p class="count" id="gg-count" aria-live="polite" data-fmt="[[Showing %d of %d]]">{ctx.F("Showing %d of %d", count, count)}</p>
    </div>
    <div class="gg-grid" id="gg-grid">
{cards}
    </div>
    <p class="placeholder" id="gg-none" hidden>[[No guide matches that.]]</p>
    <p class="gg-fine">[[A like is a thumbs-up on the guide's issue on GitHub: Like it on GitHub opens it (or a new one, with its title filled in), and you press the thumbs-up there. The most liked guides come first. The counts are taken when the site is built, so a new like shows after the next update.]]</p>
    {counted}
  </section>
  <section class="gg-share" id="share" aria-labelledby="h-share">
    <h2 id="h-share">[[Share your own guide]]</h2>
    <ol class="gg-steps">
      <li>[[Write or record your guide in the game: <code>/fgui guide build My route</code> or <code>/fgui guide record My route</code>. Give it <code>author:</code> and <code>version:</code> lines so players know who wrote it and which version they have.]]</li>
      <li>[[Open it with <code>/fgui guide edit My route</code>, then Ctrl+A and Ctrl+C copy its share code.]]</li>
      <li>[[Paste the code in the <b>#guides</b> channel on Discord, with the faction, the levels it covers and the name you want shown.]]</li>
      <li>[[The owner checks it and adds it to this gallery.]]</li>
    </ol>
    <p><a class="btn" href="{{{{discord}}}}">[[Post it on Discord]]</a></p>
    <p class="gg-fine">[[There are no uploads here: the guides are kept in the project's repository, and every line of each one is checked the way the add-on reads it before it goes up. The whole list is also <a href="/guides-gallery/guides.json">a JSON file</a>.]]</p>
  </section>
</div>
'''


def extra(out_dir, values):
    """The checked list, also served as /guides-gallery/guides.json."""
    dest = os.path.join(out_dir, 'guides-gallery')
    os.makedirs(dest, exist_ok=True)
    with open(os.path.join(dest, 'guides.json'), 'w', encoding='utf-8') as f:
        json.dump(rows(), f, ensure_ascii=False, indent=1)
        f.write('\n')
