# Per-language <title>, description and link-preview title for the language pages (/de/ and so on).
META = {
 "en": ("Fantasy Glass UI", "A World of Warcraft add-on for WoW Forever: unit frames, action bars, raid frames, nameplates, bags and every window in one Starcut look, with {{themes}} themes.", "Fantasy Glass UI: your whole interface, cut like a gem", "Unit frames, bars, nameplates, bags and every window in one look, from {{themes}} themes. Free, for WoW Forever."),
 "de": ("Fantasy Glass UI", "Ein World-of-Warcraft-Add-on für WoW Forever: Einheitenfenster, Aktionsleisten, Schlachtzugsfenster, Namensplaketten, Taschen und jedes Fenster in einem Starcut-Look, mit {{themes}} Themen.", "Fantasy Glass UI: dein ganzes Interface, geschliffen wie ein Edelstein", "Einheitenfenster, Leisten, Namensplaketten, Taschen und jedes Fenster in einem Look, aus {{themes}} Themen. Kostenlos, für WoW Forever."),
 "fr": ("Fantasy Glass UI", "Un add-on World of Warcraft pour WoW Forever : cadres d'unité, barres d'action, cadres de raid, barres de nom, sacs et chaque fenêtre dans un même style Starcut, avec {{themes}} thèmes.", "Fantasy Glass UI : toute votre interface, taillée comme une gemme", "Cadres, barres, barres de nom, sacs et chaque fenêtre dans un même style, parmi {{themes}} thèmes. Gratuit, pour WoW Forever."),
 "es": ("Fantasy Glass UI", "Un accesorio de World of Warcraft para WoW Forever: marcos de unidad, barras de acción, marcos de banda, placas de nombre, bolsas y cada ventana con un aspecto Starcut, con {{themes}} temas.", "Fantasy Glass UI: toda tu interfaz, tallada como una gema", "Marcos, barras, placas de nombre, bolsas y cada ventana con un solo aspecto, entre {{themes}} temas. Gratis, para WoW Forever."),
 "ru": ("Fantasy Glass UI", "Аддон World of Warcraft для WoW Forever: рамки юнитов, панели команд, рамки рейда, индикаторы, сумки и все окна в едином стиле Starcut, {{themes}} тем.", "Fantasy Glass UI: весь интерфейс, огранённый, как самоцвет", "Рамки, панели, индикаторы, сумки и все окна в одном стиле на выбор из {{themes}} тем. Бесплатно, для WoW Forever."),
 "pt": ("Fantasy Glass UI", "Um addon de World of Warcraft para WoW Forever: quadros de unidade, barras de ação, quadros de raide, placas de nome, bolsas e cada janela num visual Starcut, com {{themes}} temas.", "Fantasy Glass UI: toda a sua interface, lapidada como uma gema", "Quadros, barras, placas de nome, bolsas e cada janela num só visual, entre {{themes}} temas. Grátis, para WoW Forever."),
 "it": ("Fantasy Glass UI", "Un add-on di World of Warcraft per WoW Forever: riquadri delle unità, barre delle azioni, riquadri d'incursione, barre dei nomi, borse e ogni finestra in uno stile Starcut, con {{themes}} temi.", "Fantasy Glass UI: tutta la tua interfaccia, tagliata come una gemma", "Riquadri, barre, barre dei nomi, borse e ogni finestra in un solo stile, tra {{themes}} temi. Gratis, per WoW Forever."),
 "ko": ("Fantasy Glass UI", "WoW Forever용 월드 오브 워크래프트 애드온: 유닛 프레임, 행동 단축바, 공격대 프레임, 이름표, 가방과 모든 창을 하나의 Starcut 외형으로, {{themes}}가지 테마.", "Fantasy Glass UI: 인터페이스 전체를 보석처럼", "프레임, 단축바, 이름표, 가방과 모든 창을 {{themes}}가지 테마 중 하나의 모습으로. WoW Forever용 무료 애드온."),
 "zh": ("Fantasy Glass UI", "适用于 WoW Forever 的魔兽世界插件：单位框体、动作条、团队框体、姓名板、背包和每一个窗口统一为 Starcut 外观，共 {{themes}} 款主题。", "Fantasy Glass UI：整个界面，如宝石般切琢", "框体、动作条、姓名板、背包和每个窗口统一外观，{{themes}} 款主题任选。免费，适用于 WoW Forever。"),
}
OG_LOCALE = {"en": "en_US", "de": "de_DE", "fr": "fr_FR", "es": "es_ES", "ru": "ru_RU", "pt": "pt_BR", "it": "it_IT", "ko": "ko_KR", "zh": "zh_CN"}

# The site's pages, in the order of the top row. Each page's folder is site-src/pages/<slug>/ and its address is
# /<slug>/ in English and /<code>/<slug>/ in the other languages (Home is / and /<code>/). "nav" is the page's name
# (in the top row, the tab title and the link preview); "desc" is its description (search results and the
# preview). Both are English here and translated in site_tr.py (the build stops if one is missing).
# Home's title and description are META above. Optional: "og_title" and "og_desc" for a preview that differs,
# "image" for a preview image of its own (a file in docs/, 1200 x 630), "top": False to leave it out of the top row,
# "foot": True to list it in the footer. W2 adds its new pages after "get-started", W3 at the end (see PAGES.md).
PAGES = [
    {"slug": "home", "nav": "Home"},
    {"slug": "features", "nav": "Features", "desc": "Every switch in Fantasy Glass UI and what it does, with one search across all of them."},
    {"slug": "themes", "nav": "Themes", "desc": "Themes in three families, Glass, Fantasy and Celestial, to try on this site, and a maker for your own."},
    {"slug": "guide-and-gold", "nav": "Guide and Gold", "desc": "What the quest guide and the gold advisor do, and how to use them."},
    {"slug": "get-started", "nav": "Get started", "desc": "Install Fantasy Glass UI and set it up in a few minutes, with answers to common questions and every command."},
    {"slug": "changelog", "nav": "Changelog", "desc": "Every release of Fantasy Glass UI, the WoW Forever add-on: what is new, what was fixed and what changed."},
    {"slug": "roadmap", "nav": "Roadmap", "desc": "What is coming to Fantasy Glass UI after 13.0, and what is being thought about."},
    {"slug": "accessibility", "nav": "Accessibility", "top": False, "foot": True, "desc": "What Fantasy Glass UI, the WoW Forever add-on, does for color blindness, low vision, blind players, deaf players, photosensitivity, one-handed play and more."},
    # (W3: the how-to pages of Guide and Gold, at /guide-and-gold/<name>/, and the press kit)
    {"slug": "guide-and-gold/first-route", "nav": "Your first route", "top": False, "desc": "Open the route planner and follow your first planned route of quests, step by step."},
    {"slug": "guide-and-gold/duo", "nav": "Planning with a friend", "top": False, "desc": "Plan one route for two: the same quests in the same order, for you and a friend."},
    {"slug": "guide-and-gold/phone", "nav": "The plan page on a phone", "top": False, "desc": "Copy a plan code in the game and follow the route on your phone, ticking off the steps."},
    {"slug": "guide-and-gold/first-scan", "nav": "Your first price scan", "top": False, "desc": "Read every auction at once with Scan prices, so tooltips, sell hints and gold ideas have prices to go on."},
    {"slug": "guide-and-gold/sell-hints", "nav": "Reading the sell hints", "top": False, "desc": "What Sell now, Hold and Vendor it mean in tooltips and on the bags, and when they show."},
    {"slug": "press", "nav": "Press kit", "top": False, "foot": True, "desc": "The Fantasy Glass UI logo, screenshots and a short description in nine languages, for writing about the add-on."},
    {"slug": "gallery", "nav": "Theme gallery", "top": False, "foot": True, "desc": "Themes made by players for Fantasy Glass UI, each a short code to copy into the game, and how to share your own."},
    {"slug": "marketplace", "nav": "Studio layouts", "top": False, "foot": True, "desc": "Dashboard layouts and animation settings for the Studio of Fantasy Glass UI, each a short code to copy into the game, checked before it goes up."},
    {"slug": "translate", "nav": "Help with translations", "top": False, "foot": True, "desc": "Every phrase of Fantasy Glass UI in its eight other languages, which ones still read in English, and how to send a better translation."},
    {"slug": "map", "nav": "World map", "top": False, "foot": True, "desc": "Kalimdor and the Eastern Kingdoms of WoW Forever in one map to drag and zoom, from the game's own zone maps."},
    # (14.0) hidden: linked from the Themes page and the gallery's theme maker's guide
    {"slug": "contrast", "nav": "Theme contrast", "top": False, "desc": "How readable every theme of Fantasy Glass UI is: its words, its quieter words and its rim against the panel, measured, in a table to sort."},
    # (14.5) in the footer: the problems we know about, from GitHub's issues labelled known-issue
    {"slug": "known-issues", "nav": "Known issues", "top": False, "foot": True, "desc": "The problems with Fantasy Glass UI that we know about and are working on, with a way round each one until it is fixed."},
    # (15.0, website ideas 191-200) the settings builder
    {"slug": "tour", "nav": "Feature tour", "top": False, "foot": True, "desc": "The main windows of Fantasy Glass UI as they are in the game, with numbered spots to click and read what each part does."},
    {"slug": "packs", "nav": "Optional packs", "top": False, "foot": True, "desc": "The four optional packs of Fantasy Glass UI: Planner, Gold, Analytics and Workbench, what each adds, and four questions to see which fit you."},
    {"slug": "beta", "nav": "Beta testers", "top": False, "foot": True, "desc": "Get new versions of Fantasy Glass UI before everyone else: the Beta tester role on Discord, betas in the CurseForge app, and how to report."},
    {"slug": "settings-builder", "nav": "Settings builder", "top": False, "foot": True, "desc": "Choose a theme and the switches of Fantasy Glass UI on the website, and paste one code into the game."},
    # (15.0) in the footer: the guide for other add-ons (FantasyGlassUI/API.md)
    {"slug": "plugin-api", "nav": "Plugin API", "top": False, "foot": True, "desc": "For authors of other add-ons: the calls Fantasy Glass UI offers your add-on, from the info bar and themes to plugins with their own events, timers and commands."},
    # (15.0, idea 189) in the footer, and linked from Guide and Gold: guides players shared, to copy into the game
    {"slug": "guides-gallery", "nav": "Guide gallery", "top": False, "foot": True, "desc": "Levelling guides players wrote for the quest guide of Fantasy Glass UI, by faction and level, each a share code to copy into the game, and how to share your own."},
    {"slug": "search", "nav": "Search", "top": False, "foot": True, "desc": "Search every page, guide, theme, common question, switch and command of Fantasy Glass UI at once."},   # (15.5, idea 191)
]
# (14.5) A page for each of the add-on's themes, /themes/<family>-<name>/, all made from one folder (pages/theme-page/,
# named by "dir"), with their titles and descriptions from that folder's templates. Out of the top row and the footer.
def _theme_pages():
    import importlib.util, os
    spec = importlib.util.spec_from_file_location("lang_meta_theme_page", os.path.join(os.path.dirname(os.path.abspath(__file__)), "pages", "theme-page", "body.py"))
    mod = importlib.util.module_from_spec(spec); spec.loader.exec_module(mod)
    return mod.pages()


PAGES += _theme_pages()
LANG_NAMES = {"en": "English", "de": "Deutsch", "fr": "Français", "es": "Español", "ru": "Русский", "pt": "Português", "it": "Italiano", "ko": "한국어", "zh": "中文"}
# the structured data on Home (search engines read it); the theme count is filled in by the build
LD = {"@context": "https://schema.org", "@type": "SoftwareApplication", "name": "Fantasy Glass UI", "applicationCategory": "GameApplication",
      "applicationSubCategory": "World of Warcraft add-on", "operatingSystem": "Windows, macOS",
      "description": "A complete interface for WoW Forever: unit frames, action bars, raid frames, nameplates, bags and every window in one Starcut look, with %d themes.",
      "url": "https://fantasyglassui.com/", "image": "https://fantasyglassui.com/og.jpg", "downloadUrl": "https://www.curseforge.com/wow/addons/fantasy-glass-ui",
      "author": {"@type": "Person", "name": "DustyMouse"}, "offers": {"@type": "Offer", "price": "0", "priceCurrency": "USD"},
      "sameAs": ["https://discord.gg/qeSMwQWyPR", "https://www.curseforge.com/wow/addons/fantasy-glass-ui", "https://github.com/fantasyglassui/FantasyGlassUI"],
      "inLanguage": ["en", "de", "fr", "es", "ru", "pt", "it", "ko", "zh"]}
