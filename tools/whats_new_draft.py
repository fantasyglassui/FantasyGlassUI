"""(15.0, idea 188) A draft of the in-game What's new, built from the changelog on release day.

    python3 tools/whats_new_draft.py               # the newest version in FantasyGlassUI/CHANGELOG.md
    python3 tools/whats_new_draft.py 15.0.0        # that version
    python3 tools/whats_new_draft.py --write       # also put it at the top of ns.whatsNew in FantasyGlassUI/Core.lua

What's new (ns.whatsNew, shown once after an update, and the website's Latest version box) holds a few short lines
per version. This drafts them from the changelog: a version with sections (### Gold, auction house, bags and mail)
gets one line per section, the section's short name and the bold names of its points ("Gold: a ledger, ..."); a
small version gets its points as they are, to the first sentence. Highlights, Fixes and saved-data upgrades are left
out (the first repeats the rest; the fixes are in the changelog). It is a draft: read it, shorten it, and put the new
lines to the translators before the release. --write refuses a version that is already in the list.
"""
import argparse
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
CHANGELOG = ROOT / 'FantasyGlassUI' / 'CHANGELOG.md'
CORE = ROOT / 'FantasyGlassUI' / 'Core.lua'
SKIP = ('highlights', 'fixes')
MAX_LINES = 8


def sections(text):
    """[(version, body)] in the changelog's order (newest first)."""
    parts = re.split(r'^## +(\S+)[^\n]*$', text, flags=re.M)
    return [(parts[i], parts[i + 1]) for i in range(1, len(parts) - 1, 2)]


def plain(s):
    """Markdown to the add-on's plain text: no bold, links read as their words, code as its words."""
    s = re.sub(r'\[([^\]]+)\]\([^)]+\)', r'\1', s)
    s = s.replace('**', '').replace('`', '')
    return re.sub(r'\s+', ' ', s).strip()


def first_sentence(s):
    m = re.match(r'(.+?[.!?])(\s|$)', s)
    return m.group(1) if m else s


def short_heading(h):
    """'Gold, auction house, bags and mail' -> 'Gold'; 'Guide and route planner' -> 'Guide and route'."""
    h = plain(h)
    h = re.split(r',', h)[0].strip()
    return re.sub(r'\s+planner$', '', h)


def join(items):
    items = [i for i in items if i]
    if len(items) <= 1:
        return ''.join(items)
    return ', '.join(items[:-1]) + ' and ' + items[-1]


def draft(body):
    """The What's new lines for one version's changelog body."""
    heads = re.split(r'^### +(.+)$', body, flags=re.M)
    lines = []
    if len(heads) > 1:
        for i in range(1, len(heads) - 1, 2):
            head, part = heads[i].strip(), heads[i + 1]
            if any(head.lower().startswith(s) for s in SKIP):
                continue
            names = []
            for bullet in re.findall(r'^- +(.+)$', part, flags=re.M):
                for b in re.findall(r'\*\*([^*]+)\*\*', bullet):
                    b = plain(b).rstrip(':').strip()
                    if b and b.lower() not in (n.lower() for n in names):
                        names.append(b[0].lower() + b[1:] if b[:1].isupper() and not b[1:2].isupper() else b)
            if not names:
                continue
            text = f'{short_heading(head)}: {join(names)}'
            lines.append(text if text[-1] in '.!?' else text + '.')
    else:
        for bullet in re.findall(r'^- +(.+)$', body, flags=re.M):
            lines.append(first_sentence(plain(bullet)))
    return lines[:MAX_LINES]


def lua_string(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'


def lua_entry(version, lines):
    return '    { ' + lua_string(version) + ', { ' + ', '.join(lua_string(l) for l in lines) + ' } },'


def write(version, lines, core=CORE):
    text = core.read_text(encoding='utf-8')
    at = text.index('ns.whatsNew = {\n')
    body = text[at:at + 400]
    if re.search(r'\{ "' + re.escape(version) + r'", \{', text[at:]):
        raise ValueError(f'{version} is already in ns.whatsNew')
    head = 'ns.whatsNew = {\n'
    core.write_text(text[:at] + head + lua_entry(version, lines) + '\n' + text[at + len(head):], encoding='utf-8')
    return body


def main(argv=None):
    ap = argparse.ArgumentParser(description="Draft What's new from the changelog.")
    ap.add_argument('version', nargs='?')
    ap.add_argument('--write', action='store_true')
    args = ap.parse_args(argv)
    found = sections(CHANGELOG.read_text(encoding='utf-8'))
    if not found:
        print('the changelog has no versions')
        return 1
    if args.version:
        match = [b for v, b in found if v == args.version]
        if not match:
            print(f'{args.version} is not in {CHANGELOG.relative_to(ROOT)}')
            return 1
        version, body = args.version, match[0]
    else:
        version, body = found[0]
    lines = draft(body)
    if not lines:
        print(f'{version}: nothing to draft from')
        return 1
    print(f"What's new for {version} ({len(lines)} lines), drafted from the changelog:\n")
    for l in lines:
        print('  - ' + l)
    print('\nFor ns.whatsNew in FantasyGlassUI/Core.lua (newest first):\n')
    print(lua_entry(version, lines))
    if args.write:
        try:
            write(version, lines)
        except ValueError as e:
            print(f'\nnot written: {e}')
            return 1
        print(f'\nwritten at the top of ns.whatsNew; the new lines need translating before the release')
    return 0


if __name__ == '__main__':
    sys.exit(main())
