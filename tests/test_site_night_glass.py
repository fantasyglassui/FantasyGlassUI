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
