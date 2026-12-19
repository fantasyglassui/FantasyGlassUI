# (16.0) Optional packs: what each of the four packs adds, a link to each on CurseForge, and three questions that
# say which packs fit how you play (script.js; it runs in the browser and sends nothing).
CF = "https://www.curseforge.com/wow/addons/"
PACKS = [
    ("planner", "fantasy-glass-ui-planner", "Planner", "Quests and leveling",
     "A quest route planner: press Plan my route and it works out which quests to take, in what order, and when to fly, take the boat, use your hearthstone, train or hand in. An arrow points the way. Works with Questie."),
    ("gold", "fantasy-glass-ui-gold", "Gold", "Auction and economy",
     "Ways to make gold from selling, farming, gathering, crafting and the auction house, with Sell now, Hold and Vendor it hints. Prices can come from Auctionator or TSM too."),
    ("analytics", "fantasy-glass-ui-analytics", "Analytics", "Your history",
     "Fight history and dummy reports, farming and gold records, lifetime stats, wipe review and a weekly recap."),
    ("workbench", "fantasy-glass-ui-workbench", "Workbench", "Professions",
     "Planning, market and profession tools, and a look back at past fights."),
]


def body(ctx):
    cards = ''.join(
        f'<article class="pack card filled" id="pack-{key}" data-pack="{key}"><span class="eyebrow">[[{kind}]]</span>'
        f'<h2>{name}</h2><p>[[{text}]]</p>'
        f'<p><a class="btn small" href="{CF}{slug}">[[Get it on CurseForge]]</a></p></article>'
        for key, slug, name, kind, text in PACKS)
    q = lambda name, text: (f'<fieldset class="pq"><legend>[[{text}]]</legend>'
                            f'<label><input type="radio" name="{name}" value="1"> [[Yes]]</label> '
                            f'<label><input type="radio" name="{name}" value="0"> [[No]]</label></fieldset>')
    return f'''<!-- Optional packs (16.0). pages/packs/body.py; see site-src/PAGES.md. -->
<div class="wrap narrow page-head">
  <span class="eyebrow">[[Add only what you use]]</span>
  <h1>[[Optional packs]]</h1>
  <p class="lede">[[Fantasy Glass UI is the interface itself. Four packs add extras, each a separate download that needs the core. The CurseForge app offers them as optional add-ons of Fantasy Glass UI.]]</p>
</div>
<div class="wrap narrow packs">
  <section aria-labelledby="h-quiz" class="card pack-quiz" id="quiz"><h2 id="h-quiz">[[Which packs do I need?]]</h2>
    {q("quests", "Do you level characters by questing?")}
    {q("gold", "Do you want help making gold?")}
    {q("history", "Do you like to look back at your fights, farming and progress?")}
    {q("crafts", "Do you craft or gather with professions?")}
    <p class="pq-out" id="pq-out" role="status" data-none="[[The core alone suits you: you can add a pack any time.]]" data-some="[[Packs for you:]]">[[Answer the questions to see which packs fit.]]</p>
  </section>
  {cards}
  <p class="pack-note">[[Your settings and saved data stay when you add or remove a pack. In the game, <code>/fgui</code> lists the packs you have.]]</p>
</div>
'''
