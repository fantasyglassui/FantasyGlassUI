"""The Night glass look (16.3 website): self-hosted fonts, dark-first tokens, the language button, no cut corners,
and the home page's order. See specs/2026-12-27-website-night-glass-design.md."""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SITE = os.path.join(ROOT, 'site-src', 'site')
BASE = os.path.join(SITE, 'base.css')


def read(p):
    with open(p, encoding='utf-8') as f:
        return f.read()


def test_inter_is_self_hosted():
    css = read(BASE)
    for url in re.findall(r'url\((/fonts/[^)]+)\)', css):
        assert os.path.exists(os.path.join(SITE, url.lstrip('/'))), url
    faces = re.findall(r'@font-face\s*\{[^}]*font-family:\s*"Inter";[^}]*font-weight:\s*(\d+)', css)
    assert {'400', '500', '600', '700'} <= set(faces), faces
    assert os.path.exists(os.path.join(SITE, 'fonts', 'LICENSE-inter.txt'))
    body = re.search(r'--body:\s*([^;]+);', css).group(1)
    assert body.strip().startswith('"Inter"'), body


def root_block(css):
    return re.search(r':root \{(.*?)\n\}', css, re.S).group(1)


def test_dark_first_tokens():
    css = read(BASE)
    root = root_block(css)
    for token, value in (('--ground', '#0a0c12'), ('--text', '#e8ebf2'), ('--dim', '#9aa3b5'), ('--gold', '#f1d38a')):
        assert re.search(r'%s:\s*%s;' % (token, value), root), token
    assert 'prefers-color-scheme: light' not in css            # light only when the visitor picks it
    assert re.search(r':root\[data-theme="light"\]\s*\{[^}]*--ground:', css)
    assert re.search(r'\.btn \{[^}]*border-radius:\s*999px', css)
    assert '--cut:' not in css


DOCS = os.path.join(ROOT, 'docs')


def header_of(path):
    return re.search(r'<header class="site-head">(.*?)</header>', read(path), re.S).group(1)


def test_language_button():
    # (run after site-src/build_site.py) a short button that opens the languages; the select stays for no-JS
    for page, code in (('index.html', 'EN'), (os.path.join('de', 'index.html'), 'DE')):
        head = header_of(os.path.join(DOCS, page))
        assert re.search(r'<select id="lang">', head)
        assert len(re.findall(r'<option ', head)) == 9
        btn = re.search(r'<button class="lang-btn"[^>]*>(.*?)</button>', head, re.S)
        assert btn, page
        assert 'aria-haspopup="true"' in btn.group(0) and 'aria-expanded="false"' in btn.group(0)
        assert re.search(r'>\s*%s\s*<' % code, btn.group(1)) or btn.group(1).strip().endswith(code)
        menu = re.search(r'<ul class="lang-menu"[^>]*hidden[^>]*>(.*?)</ul>', head, re.S)
        assert menu, page
        assert len(re.findall(r'<a [^>]*hreflang=', menu.group(1))) == 9
    css = read(BASE)
    assert re.search(r'html:not\(\.js\) \.lang-btn\s*\{[^}]*display:\s*none', css)
    assert re.search(r'\.js \.lang select[^{]*\{[^}]*display:\s*none', css)


def test_no_cut_corners_left():
    left = []
    for folder in (SITE, os.path.join(ROOT, 'site-src', 'pages')):
        for dirpath, _, files in os.walk(folder):
            for f in files:
                if f.endswith(('.css', '.html', '.js', '.py')):
                    text = read(os.path.join(dirpath, f))
                    # a box with two corners cut (the old shape); diamonds and pointed bars draw the add-on's Starcut
                    # art and stay
                    if 'var(--cut)' in text or '--cut:' in text or re.search(r'clip-path:\s*polygon\(\s*\d+px 0,\s*100% 0,\s*100% calc', text):
                        left.append(os.path.relpath(os.path.join(dirpath, f), ROOT))
    assert not left, left


HOME = os.path.join(ROOT, 'site-src', 'pages', 'home')


def test_home_order_and_anchors():
    # (run after make_i18n.py and build_site.py) the mockup's order, every old anchor still lands, nothing hidden
    html = read(os.path.join(DOCS, 'index.html'))
    order = ['hero', 'facts', 'why', 'try', 'look', 'packs-home', 'new', 'ready']
    at = [html.find('id="%s"' % i) for i in order]
    assert all(a > 0 for a in at), dict(zip(order, at))
    assert at == sorted(at), dict(zip(order, at))
    for anchor in ('families', 'guide-gold'):
        assert 'id="%s"' % anchor in html, anchor
    assert 'reveal' not in read(os.path.join(HOME, 'script.js'))
    assert '.reveal' not in read(os.path.join(HOME, 'style.css'))
    facts = re.search(r'id="facts".*?</div>\s*</section>', read(os.path.join(HOME, 'body.html')), re.S).group(0)
    assert '{{themes}}' in facts and '{{switches}}' in facts
    for code in ('de', 'ru', 'zh'):
        assert '[[' not in read(os.path.join(DOCS, code, 'index.html')), code
    for slug in ('planner', 'gold', 'analytics', 'workbench'):
        assert 'curseforge.com/wow/addons/fantasy-glass-ui-%s' % slug in html, slug


def test_other_addons_section():
    # (16.3) Also from DustyMouse: a visible heading, each add-on's current description, and its own links
    html = read(os.path.join(DOCS, 'index.html'))
    sec = re.search(r'<section[^>]*id="aetherguide".*?</section>', html, re.S).group(0)
    h2 = re.search(r'<h2[^>]*>', sec).group(0)
    assert 'sr-only' not in h2
    assert 'no website or server' not in sec                       # Warcrest has a website now
    assert 'https://www.curseforge.com/wow/addons/warcrest' in sec
    assert 'https://warcrest-addon.com' in sec and 'https://aetherguide.fantasyglassui.com' in sec
    for card in re.findall(r'<article class="card ag.*?</article>', sec, re.S):
        assert card.count('<a ') >= 1 and '<a ' not in card.split('<a ', 1)[1].split('</a>', 1)[0]   # no link inside a link
    assert len(re.findall(r'<article class="card ag', sec)) == 2
