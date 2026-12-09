# (15.0, idea 182) Plugin API: the guide for other add-ons that use Fantasy Glass UI, from FantasyGlassUI/API.md (the
# same file that ships in the add-on's folder), so the page is never older than the add-on. The guide is in English
# in every language (it is for programmers, and its names are code). The build calls body(ctx); see site-src/PAGES.md.
import html, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
API = os.path.normpath(os.path.join(HERE, '..', '..', '..', 'FantasyGlassUI', 'API.md'))
GITHUB_API = 'https://github.com/fantasyglassui/FantasyGlassUI/blob/main/FantasyGlassUI/API.md'


def _safe(t):
    # the build reads double square brackets and double braces as its own markers; in the guide they are only text
    return t.replace('[', '&#91;').replace(']', '&#93;').replace('{', '&#123;').replace('}', '&#125;')


def slug(text):
    """A heading's anchor as GitHub makes it (the guide's own links use these)."""
    s = re.sub(r'[^\w\- ]', '', text.strip().lower().replace('`', ''))
    return s.replace(' ', '-')


def inline(t):
    """One line of the guide's Markdown: code, links, bold and italics; everything else escaped."""
    parts = re.split(r'(`[^`]+`)', t)
    out = []
    for p in parts:
        if p.startswith('`') and p.endswith('`') and len(p) > 1:
            out.append('<code>' + html.escape(p[1:-1]) + '</code>')
            continue
        s = html.escape(p, quote=True)
        s = re.sub(r'\[([^\]]+)\]\(([^)\s]+)\)', lambda m: f'<a href="{m.group(2)}">{m.group(1)}</a>', s)
        s = re.sub(r'\*\*(.+?)\*\*', r'<b>\1</b>', s)
        s = re.sub(r'(?<![\w*])\*([^*\n]+)\*(?![\w*])', r'<i>\1</i>', s)
        out.append(s)
    return ''.join(out)


def to_html(md):
    """The guide's Markdown (headings, paragraphs, lists, fenced code) as HTML, and its headings [(level, text, id)]."""
    out, heads, para, items = [], [], [], []
    lines = md.splitlines()
    i = 0

    def flush():
        if para:
            out.append('<p>' + inline(' '.join(para)) + '</p>')
            para.clear()
        if items:
            out.append('<ul>' + ''.join(f'<li>{inline(x)}</li>' for x in items) + '</ul>')
            items.clear()
    while i < len(lines):
        ln = lines[i]
        if ln.startswith('```'):
            flush()
            lang = ln[3:].strip()
            code = []
            i += 1
            while i < len(lines) and not lines[i].startswith('```'):
                code.append(lines[i])
                i += 1
            cls = f' class="lang-{html.escape(lang)}"' if lang else ''
            out.append(f'<pre><code{cls}>' + html.escape('\n'.join(code)) + '</code></pre>')
        elif re.match(r'^#{1,4} ', ln):
            flush()
            level = len(ln) - len(ln.lstrip('#'))
            text = ln[level:].strip()
            if level == 1:
                i += 1
                continue                                   # (the page has its own title)
            hid = slug(text)
            heads.append((level, text, hid))
            out.append(f'<h{level} id="{hid}">{inline(text)}</h{level}>')
        elif re.match(r'^\s*[-*] ', ln):
            if para:
                out.append('<p>' + inline(' '.join(para)) + '</p>')
                para.clear()
            items.append(re.sub(r'^\s*[-*] ', '', ln))
        elif not ln.strip():
            flush()
        elif items and ln.startswith('  '):
            items[-1] += ' ' + ln.strip()                  # (a list item that runs over several lines)
        else:
            para.append(ln.strip())
        i += 1
    flush()
    return '\n'.join(out), heads


def body(ctx):
    md = open(API, encoding='utf-8').read()
    # the guide's own list of contents is left out: the page draws its own from the headings
    md = re.sub(r'\A(# [^\n]*\n\n(?:[^\n]+\n)*?)\n(?:- \[[^\n]*\n)+', r'\1', md)
    first = re.search(r'^# [^\n]*\n\n((?:[^\n]+\n)+)', md)
    lede = inline(' '.join(first.group(1).split())) if first else ''
    if first:
        md = md.replace(first.group(1), '', 1)
    doc, heads = to_html(md)
    en = '' if ctx.lang == 'en' else ' lang="en"'
    toc = ''.join(f'<li><a href="#{hid}">{inline(text)}</a></li>' for level, text, hid in heads if level == 2)
    return f'''<!-- Plugin API (15.0). pages/plugin-api/body.py, from FantasyGlassUI/API.md. -->
<div class="wrap narrow page-head">
  <h1>[[Plugin API]]</h1>
  <p class="lede">[[For authors of other add-ons: what Fantasy Glass UI offers your add-on, and the rules it keeps. The guide is in English, as the code is.]]</p>
  <p class="faint"><a href="{GITHUB_API}">[[The same guide on GitHub]]</a></p>
</div>
<div class="wrap narrow api"{en}>
  <p class="api-lede">{_safe(lede)}</p>
  <nav class="api-toc card" aria-label="[[Contents]]"><ol>{_safe(toc)}</ol></nav>
  <article class="api-doc">
{_safe(doc)}
  </article>
</div>
'''
