# (15.0, idea 191) The feature tour: the add-on's main windows, one step at a time, each a screenshot from the game with
# numbered spots to click. From tour.json (the steps, the spots and their words) and site/shots/. Without JavaScript
# every step shows, one under another, with its spots as a list; script.js turns it into one step at a time, with
# Back and Next, the arrow keys, and the step in the address (/tour/#bags).
import html, json, os

HERE = os.path.dirname(os.path.abspath(__file__))
SHOTS = os.path.normpath(HERE + '/../../site/shots')


def load():
    d = json.load(open(os.path.join(HERE, 'tour.json'), encoding='utf-8'))
    ids = set()
    for s in d['steps']:
        if s['id'] in ids: raise SystemExit(f'pages/tour/tour.json: two steps called {s["id"]!r}')
        ids.add(s['id'])
        if not os.path.isfile(os.path.join(SHOTS, s['shot'] + '.webp')): raise SystemExit(f'pages/tour/tour.json: no screenshot site/shots/{s["shot"]}.webp')
        for p in s['spots']:
            if not (0 <= p['x'] <= 100 and 0 <= p['y'] <= 100): raise SystemExit(f'pages/tour/tour.json: {s["id"]}: a spot outside the picture')
    return d


def w(t):
    # the build's marker for words to translate (tour.json is ours: <code> and <b> are kept)
    if any(x in t for x in ('[' '[', ']' ']', '{' '{', '}' '}')): raise SystemExit(f'pages/tour/tour.json: no double brackets or braces in {t!r}')
    return '[' '[' + t + ']' ']'


def body(ctx):
    steps = load()['steps']
    e = html.escape
    tabs = ''.join(f'<li><a class="chip" href="#{e(s["id"])}" data-step="{e(s["id"])}"><span class="tour-n">{i}</span> {w(s["title"])}</a></li>'
                   for i, s in enumerate(steps, 1))
    secs = []
    for i, s in enumerate(steps, 1):
        pins = ''.join(f'<button type="button" class="tour-pin" style="left:{p["x"]}%;top:{p["y"]}%" data-spot="{n}" aria-label="{n}. {w(p["title"])}">{n}</button>'
                       for n, p in enumerate(s['spots'], 1))
        items = ''.join(f'<li data-spot="{n}"><button type="button" class="tour-item" data-spot="{n}"><span class="tour-n">{n}</span> <b>{w(p["title"])}</b></button><p>{w(p["text"])}</p></li>'
                        for n, p in enumerate(s['spots'], 1))
        secs.append(f'''  <section class="tour-step" id="{e(s["id"])}" aria-labelledby="h-{e(s["id"])}" data-step="{e(s["id"])}">
    <div class="tour-pic">
      <figure class="tour-fig cut{" tall" if s.get("tall") else ""}"><fg-shot name="{e(s["shot"])}" sizes="(max-width: 900px) 100vw, 740px" alt="{w(s["alt"])}">{pins}</figure>
    </div>
    <div class="tour-text">
      <p class="eyebrow">{ctx.F("Step %d of %d", i, len(steps))}</p>
      <h2 id="h-{e(s["id"])}">{w(s["title"])}</h2>
      <p class="lede">{w(s["text"])}</p>
      <p class="tour-open"><span class="eyebrow">[[In the game]]</span> {w(s["open"])}</p>
      <ol class="tour-spots">{items}</ol>
      <p class="tour-nav"><a class="btn line small tour-back" href="#{e(steps[i - 2]["id"]) if i > 1 else ""}"{"" if i > 1 else " hidden"}>[[Back]]</a> <a class="btn small tour-next" href="#{e(steps[i]["id"]) if i < len(steps) else ""}"{"" if i < len(steps) else " hidden"}>[[Next]]</a></p>
    </div>
  </section>''')
    return f'''<!-- The feature tour (15.0). pages/tour/body.py, tour.json and script.js; see site-src/PAGES.md. -->
<div class="wrap page-head">
  <span class="eyebrow">[[A look round]]</span>
  <h1>[[Feature tour]]</h1>
  <p class="lede">[[The add-on's main windows, as they are in the game. Click a number on a picture to read what that part does.]]</p>
</div>
<div class="wrap tour">
  <nav aria-label="[[Steps of the tour]]"><ol class="tour-tabs">{tabs}</ol></nav>
{chr(10).join(secs)}
  <p class="tour-end">[[Seen enough?]] <a class="btn" href="{{{{curseforge}}}}">[[Download on CurseForge]]</a> <a class="btn line" href="{{{{url:get-started}}}}">[[Get started]]</a> <a class="btn line" href="{{{{url:settings-builder}}}}">[[Settings builder]]</a></p>
</div>
'''
