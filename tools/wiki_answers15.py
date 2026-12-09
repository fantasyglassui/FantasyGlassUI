"""(15.0, idea 164) Makes FantasyGlassUI_Options/WikiAnswers15.lua: the answers of the wiki's FAQ, Troubleshooting and
Backups and Undo pages as topics for "Ask the guide" (/fgui ask, and the box on Home), so they can be searched without
leaving the game.

    python3 tools/wiki_answers15.py           writes the file
    python3 tools/wiki_answers15.py --check   exits 1 when the file is out of date with the wiki
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "FantasyGlassUI_Options", "WikiAnswers15.lua")
PAGES = [("FAQ.md", "faq"), ("Troubleshooting.md", "sections"), ("Backups-and-Undo.md", "sections")]
STOP = set("a an and any are as at be by can do does for from get how i if in is it its me my no not of on one or "
           "so that the then there this to up want what when where which who why will with you your yes ...".split())


def plain(text):
    text = re.sub(r"\[([^\]]+)\]\([^)]*\)", r"\1", text)      # links: their words
    text = text.replace("**", "").replace("`", "")
    text = re.sub(r"^\s*\d+\.\s*", "", text, flags=re.M)       # numbered steps run on as sentences
    text = re.sub(r"^\s*[-*]\s+", "", text, flags=re.M)
    text = re.sub(r"\s+", " ", text).strip()
    return text


def keys(title, text):
    words = []
    for w in re.findall(r"[a-z][a-z0-9'-]+", (title + " " + " ".join(re.findall(r"/fgui \w+", text))).lower()):
        w = w.strip("'-")
        if w not in STOP and w not in words and w != "fgui":
            words.append(w)
    return " ".join(words)


def command(text):
    m = re.search(r"(/fgui [a-z]+)", text)                      # (the command itself; its words are in the answer)
    return m.group(1) if m else None


def topics():
    out = []
    for name, kind in PAGES:
        src = open(os.path.join(ROOT, "wiki", name), encoding="utf-8").read()
        if kind == "faq":
            for m in re.finditer(r"^\*\*(.+?)\*\*\s*(.+?)(?=\n\s*\n|\Z)", src, re.M | re.S):
                out.append((plain(m.group(1)), plain(m.group(2))))
        else:
            parts = re.split(r"^## (.+)$", src, flags=re.M)
            for i in range(1, len(parts), 2):
                head, body = parts[i].strip(), parts[i + 1]
                body = "\n".join(table_rows(body.splitlines()))
                body = plain(body)
                if body:
                    out.append((plain(head), body))
    return out


def table_rows(lines):
    """A table's rows as sentences ("Before the last update: each time the add-on updates."), its head left out."""
    out, head = [], True
    for l in lines:
        if not l.startswith("|"):
            out.append(l)
            head = True
            continue
        cells = [c.strip() for c in l.strip().strip("|").split("|")]
        if all(re.fullmatch(r":?-+:?", c) for c in cells):
            continue
        if head:
            head = False                                          # (the row of column names)
            continue
        out.append(cells[0] + ": " + "; ".join(cells[1:]).rstrip(".") + ".")
    return out


def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def render():
    lines = [
        "-- Part of Fantasy Glass UI, kept in a second folder that the game loads only when it is needed (the",
        "-- first time the options, the setup or the self-check is asked for). The main add-on shares its",
        "-- table as the global FantasyGlassUI; everything here hangs off that.",
        "local ns = _G.FantasyGlassUI",
        "if type(ns) ~= \"table\" then return end",
        "",
        "-- (15.0, idea 164) The wiki's answers (FAQ, Troubleshooting, Backups and Undo) for Ask the guide, so /fgui ask",
        "-- and the box on Home find them too. Made by tools/wiki_answers15.py from wiki/: do not edit by hand.",
        "ns.wikiAnswers = {",
    ]
    for title, text in topics():
        cmd = command(text)
        entry = "    { title = %s, wiki = true, keys = %s,%s\n      text = %s }," % (
            lua_str(title), lua_str(keys(title, text)), (" command = %s," % lua_str(cmd)) if cmd else "", lua_str(text))
        lines.append(entry)
    lines.append("}")
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    want = render()
    if "--check" in sys.argv:
        have = open(OUT, encoding="utf-8").read() if os.path.exists(OUT) else ""
        if have != want:
            print("FantasyGlassUI_Options/WikiAnswers15.lua is out of date: python3 tools/wiki_answers15.py")
            sys.exit(1)
        print("wiki answers up to date")
    else:
        open(OUT, "w", encoding="utf-8").write(want)
        print("wrote %s (%d answers)" % (os.path.relpath(OUT, ROOT), want.count("title = ")))
