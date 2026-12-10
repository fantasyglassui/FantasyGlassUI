"""(15.5, idea 198) A short FAQ for a Discord bot's /fgui help answers, made from the website's own common questions
(pages/get-started/body.html, #faq) and a few fixed pointers, so the bot says what the site says. The bot itself lives
outside this repository: paste each entry into it as a custom command or an auto-response (its trigger words are given).

    python3 site-src/tools/discord_faq.py              # print every entry, ready to paste
    python3 site-src/tools/discord_faq.py --out DIR    # also DIR/discord-faq.md and DIR/discord-faq.json

Each answer is plain Discord Markdown, under 1,000 characters (a bot's embed field holds 1,024), with links in <...>
so Discord does not unfold a card for each."""
import html
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.dirname(HERE)
SITE = 'https://fantasyglassui.com'
DISCORD = 'https://discord.gg/qeSMwQWyPR'
LIMIT = 1000

# Pointers that are not questions on the site, but come up on Discord all the time.
FIXED = [
    ('help', ['help', 'commands'], 'Where is every command?',
     'Type `/fgui help` in the game for a window you can search, or see every command at <' + SITE + '/get-started/#commands>.'),
    ('bug', ['bug', 'error', 'report'], 'Something is broken. What do I send?',
     'In the game, open `/fgui` and press **Report a problem**: it gathers what we need into text to copy. Post it in #bug-reports '
     'with what you did just before. `/fgui errors` lists this session\'s errors, and the known problems are at <' + SITE + '/known-issues/>.'),
    ('feedback', ['feedback', 'idea', 'suggestion'], 'How do I give feedback or an idea?',
     'Type `/fgui feedback` in the game: it gives a short form to copy and post here. Ideas being thought about can be voted on at <' + SITE + '/roadmap/#vote>.'),
    ('safe', ['safe', 'broken ui', 'reset'], 'My screen has gone wrong. How do I get back?',
     '`/fgui safe`, then `/reload`: only the core starts, every feature off, so you can switch off what caused it in `/fgui`. `/fgui safe` again leaves safe mode. '
     '`/fgui backup` lists the backups of your settings.'),
]


def md(t):
    """The site's HTML as Discord Markdown: <code> as `...`, <b> as **...**, links as text <address>, the rest as text."""
    t = re.sub(r'<code>(.*?)</code>', r'`\1`', t, flags=re.S)
    t = re.sub(r'<b>(.*?)</b>', r'**\1**', t, flags=re.S)
    t = re.sub(r'<a href="([^"]+)"[^>]*>(.*?)</a>',
               lambda m: f'{m.group(2)} \x00{SITE + m.group(1) if m.group(1).startswith("/") else m.group(1)}\x01', t, flags=re.S)
    t = html.unescape(re.sub(r'<[^>]+>', '', t)).replace('\x00', '<').replace('\x01', '>')     # (the links kept apart from the tags)
    return re.sub(r'\s+', ' ', t).strip().replace('{{discord}}', DISCORD)


def trigger(q):
    """A few words from the question to match on: its longer words, lower case."""
    words = [w for w in re.findall(r"[a-z][a-z'-]+", q.lower()) if len(w) > 3 and w not in ('does', 'what', 'with', 'which', 'there', 'have', 'into', 'from', 'this', 'that', 'will', 'want')]
    return words[:3]


def entries():
    src = open(os.path.join(SRC, 'pages', 'get-started', 'body.html'), encoding='utf-8').read()
    out = [{'id': i, 'triggers': trig, 'q': q, 'a': a} for i, trig, q, a in FIXED]
    for q, a in re.findall(r'<details class="q"><summary>\[\[(.+?)\]\]</summary><p>\[\[(.+?)\]\]</p></details>', src, re.S):
        q, a = md(q), md(a)
        slug = '-'.join(trigger(q)[:2]) or 'faq'
        out.append({'id': slug, 'triggers': trigger(q), 'q': q, 'a': a + f' More: <{SITE}/get-started/#faq>'})
    for e in out:
        if len(e['a']) > LIMIT: e['a'] = e['a'][:LIMIT - 1].rsplit(' ', 1)[0] + '…'
    return out


def text(items):
    return '\n\n'.join(f'**{e["q"]}**  (trigger: {", ".join(e["triggers"])})\n{e["a"]}' for e in items)


def main(argv):
    items = entries()
    print(text(items))
    if '--out' in argv:
        d = argv[argv.index('--out') + 1]
        os.makedirs(d, exist_ok=True)
        open(os.path.join(d, 'discord-faq.md'), 'w', encoding='utf-8').write(text(items) + '\n')
        json.dump(items, open(os.path.join(d, 'discord-faq.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)


if __name__ == '__main__':
    main(sys.argv[1:])
