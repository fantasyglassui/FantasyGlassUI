"""The home page's Latest version box (window.FG_NEWS in site/data.js), from the add-on's own What's new list
(ns.whatsNew in FantasyGlassUI/Core.lua), newest first. Run by make_i18n.py and build_site.py before they read
data.js, so the box is never older than the add-on. (Until 30 Nov 2026 the list was written by hand and stayed at
12.4.1.)"""
import json, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(HERE + "/../..")
KEEP = 10


def lua_strings(text):
    """Every double-quoted Lua string in text, in order, with its escapes read."""
    out, i, n = [], 0, len(text)
    while i < n:
        if text[i] == '"':
            j, buf = i + 1, []
            while j < n and text[j] != '"':
                if text[j] == "\\" and j + 1 < n:
                    c = text[j + 1]
                    buf.append({"n": "\n", "t": "\t"}.get(c, c)); j += 2
                else:
                    buf.append(text[j]); j += 1
            out.append("".join(buf)); i = j + 1
        elif text.startswith("--", i):                       # a comment runs to the end of its line
            k = text.find("\n", i); i = n if k < 0 else k
        else:
            i += 1
    return out


def whats_new():
    s = open(ROOT + "/FantasyGlassUI/Core.lua", encoding="utf-8").read()
    start = s.index("ns.whatsNew = {")
    depth, i = 0, s.index("{", start)
    while True:                                              # (the list's own closing brace)
        c = s[i]
        if c == '"':
            i += 1
            while s[i] != '"': i += 2 if s[i] == "\\" else 1
        elif c == "{": depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0: break
        i += 1
    body = s[s.index("{", start) + 1:i]
    entries, pos = [], 0
    for m in re.finditer(r'\{\s*"(\d+\.\d+(?:\.\d+)?)"\s*,\s*\{', body):
        entries.append((m.start(), m.group(1)))
    news = []
    for k, (at, v) in enumerate(entries):
        end = entries[k + 1][0] if k + 1 < len(entries) else len(body)
        items = lua_strings(body[at:end])[1:]                # (the first string is the version)
        if items: news.append({"v": v, "items": items})
    upcoming = coming(s)
    if upcoming and not any(n["v"] == upcoming["v"] for n in news):
        news.append(upcoming)
        news.sort(key=lambda n: version_key(n["v"]), reverse=True)
    return news


def version_key(v):
    return tuple(int(x) for x in re.findall(r"\d+", v)[:3])


def coming(s):
    """(14.0) The notes written ahead of a release (ns.whatsNewNext in Core.lua), but only once the add-on's own
    version (ns.version) has reached theirs, as in the game (ns.WhatsNewJoin): until then the box keeps showing
    the version that is out."""
    if "ns.whatsNewNext = {" not in s:
        return None
    start = s.index("{", s.index("ns.whatsNewNext = {"))
    depth, i = 0, start
    while True:
        c = s[i]
        if c == '"':
            i += 1
            while s[i] != '"': i += 2 if s[i] == "\\" else 1
        elif c == "{": depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0: break
        i += 1
    strings = lua_strings(s[start:i + 1])
    have = re.search(r'^ns\.version = "([^"]+)"', s, re.M)
    if len(strings) < 2 or not have or version_key(have.group(1)) < version_key(strings[0]):
        return None
    return {"v": strings[0], "items": strings[1:]}


def write(keep=KEEP):
    path = ROOT + "/site-src/site/data.js"
    js = open(path, encoding="utf-8").read()
    news = whats_new()[:keep]
    line = "window.FG_NEWS=" + json.dumps(news, ensure_ascii=False) + ";"
    new = re.sub(r"window\.FG_NEWS=\[.*?\];", lambda _: line, js, count=1, flags=re.S)
    if new != js:
        open(path, "w", encoding="utf-8").write(new)
    return news


if __name__ == "__main__":
    n = write()
    print("news:", ", ".join(x["v"] for x in n))
