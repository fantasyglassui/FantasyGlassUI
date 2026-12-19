"""(16.0) Each optional pack's CurseForge description from one source: site-src/tools/packs/<Pack>.md, checked for
/fgui commands the add-on does not have, and written to FantasyGlassUI_<Pack>/DESCRIPTION.md to paste on that pack's page.

    python3 site-src/tools/make_pack_descriptions.py           # write the four files
    python3 site-src/tools/make_pack_descriptions.py --check   # exit 1 when one is not what the tool would write"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
PACKS = ['Planner', 'Gold', 'Analytics', 'Workbench']


def known_words():
    words = set()
    for root, _, files in os.walk(REPO):
        if '/.git' in root or '/tests' in root or '/site-src' in root or '/docs' in root: continue
        for f in files:
            if f.endswith('.lua'):
                src = open(os.path.join(root, f), encoding='utf-8', errors='replace').read()
                words.update(re.findall(r'"([a-z][a-z0-9]{2,})"', src))
                words.update(re.findall(r'(?:\bcmds|toolCommands)\.([a-z][a-z0-9]{2,})\s*=', src))     # (commands added as fields)
    return words


def main():
    check, words, bad = '--check' in sys.argv, known_words(), 0
    for pack in PACKS:
        text = open(os.path.join(HERE, 'packs', pack + '.md'), encoding='utf-8').read()
        for cmd in re.findall(r'`/fgui ([a-z0-9]+)', text):
            if cmd not in words:
                print(f'{pack}: /fgui {cmd} is not a command the add-on knows'); bad += 1
        out = os.path.join(REPO, 'FantasyGlassUI_' + pack, 'DESCRIPTION.md')
        old = open(out, encoding='utf-8').read() if os.path.exists(out) else None
        if check:
            if old != text: print(f'{out} is not up to date'); bad += 1
        else:
            open(out, 'w', encoding='utf-8').write(text)
            print(f'{out}: {len(text)} characters; paste it as the {pack} pack\'s CurseForge description')
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
