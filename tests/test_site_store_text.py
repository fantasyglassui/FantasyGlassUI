"""(14.5) The Changelog's links to settings and commands, the CurseForge description and the Discord patch notes
(site-src/pages/changelog/body.py, site-src/tools/make_curseforge.py, site-src/tools/make_discord.py).
Run alone with: python3 -m pytest tests -q -k site_store_text"""
import importlib.util
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FEAT = {"sections": [{"title": "Chat and people", "items": [
    {"key": "chatBubbles", "label": "Chat bubbles", "desc": ""},
    {"key": "bubbleMotion", "label": "Chat bubbles pop in", "desc": ""},
    {"key": "chat", "label": "Chat", "desc": ""}]}],
    "commands": [{"cmd": "/fgui bubblemute <name>", "desc": ""}, {"cmd": "/fgui", "desc": ""}]}


def load(rel, name):
    spec = importlib.util.spec_from_file_location(name, os.path.join(ROOT, rel))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def test_site_store_text_changelog_links():
    cl = load("site-src/pages/changelog/body.py", "changelog_body_links")
    links = cl.Links("de", FEAT)
    h = links.link(cl.inline("Chat bubbles pop in (bubbleMotion) and Chat bubbles: `/fgui bubblemute x`, /fgui bubblemute, /fgui nothing, chat, [Chat bubbles](https://x.example/)"))
    assert h.count('href="/de/features/#k-bubbleMotion"') == 1, h          # the longest name, and each switch once
    assert h.count('href="/de/features/#k-chatBubbles"') == 1, h
    assert '<code><a class="to" href="/de/get-started/#cmd=bubblemute">/fgui bubblemute</a> x</code>' in h, h
    assert h.count("#cmd=") == 1 and "#cmd=nothing" not in h                 # once a line; unknown commands stay text
    assert "#k-chat\"" not in h                                             # a one-word label is too common to link
    assert '<a href="https://x.example/">Chat bubbles</a>' in h             # never a link inside a link
    assert "href=\"/features/" in cl.Links("en", FEAT).link("Chat bubbles")


def test_site_store_text_changelog_page_and_feed(tmp_path):
    cl = load("site-src/pages/changelog/body.py", "changelog_body_links2")
    (tmp_path / "CHANGELOG.md").write_text("# Changelog\n\n## 14.0.3\n\n- /fgui help lists them.\n", encoding="utf-8")

    class Ctx:
        repo, lang = str(tmp_path), "en"
    assert 'href="/get-started/#cmd=help"' in cl.body(Ctx())
    assert "#cmd=" not in cl.feed(str(tmp_path))                            # the feed keeps plain text


def test_site_store_text_curseforge():
    cf = load("site-src/tools/make_curseforge.py", "make_curseforge_t")
    ts = [{"n": "Dark", "bg": "#101010", "tx": "#f0f0f0"}, {"n": "Pale", "bg": "#f4f0e8", "tx": "#202020"},
          {"n": "your class color", "bg": None, "tx": None}]
    text, bad = cf.render("<!-- {{themes}} -->\n## New in 14.0\n{{themes}} themes, {{light}} light, {{switches}} switches, {{commands}} commands\n{{feature_sections}}\n`/fgui bubblemute`", FEAT, ts)
    assert not bad, bad
    assert text.startswith("## New in 14.0\n3 themes, one light, 3 switches, 2 commands\n")
    assert "- **[Chat and people](https://fantasyglassui.com/features/#s-chat-and-people)**: 3 switches" in text
    _, bad = cf.render("/fgui nothing [x](http://a.example/) {{nope}}", FEAT, ts)
    assert len(bad) == 3, bad
    assert cf.behind("## New in 14.0\n", "14.5.0") == "14.0" and cf.behind("## New in 14.5\n", "14.5.2") is None
    real, bad = cf.render()                                                  # the real template, with the real data
    assert not bad, bad
    assert "{{" not in real and "<!--" not in real and "## Every switch" in real


def test_site_store_text_discord():
    dc = load("site-src/tools/make_discord.py", "make_discord_t")
    long_line = "- " + " ".join("Sentence number %d is here." % i for i in range(400))
    rels = [("14.0.3", ["- One.", "**Fixed**", "- Two [site](https://a.example/)."]), ("14.0.2", [long_line] + ["- Line %d %s" % (i, "x" * 80) for i in range(60)])]
    one = dc.posts(dc.pick(rels))
    assert len(one) == 1 and one[0].startswith("# Fantasy Glass UI 14.0.3\n") and "### Fixed" in one[0] and "](<https://a.example/>)" in one[0]
    assert "https://fantasyglassui.com/changelog/#v14-0-3" in one[0]
    many = dc.posts(dc.pick(rels, since="14.0.1"))
    assert len(many) > 3 and all(len(p) <= 2000 for p in many)
    assert all(p.endswith("(%d/%d)" % (i, len(many))) for i, p in enumerate(many, 1))
    assert "Fantasy Glass UI 14.0.2 to 14.0.3" in many[0] and "#v14-0-3" in many[-1]
    joined = re.sub(r"\s+", " ", " ".join(many))
    assert all(("Sentence number %d is here." % i) in joined for i in (0, 199, 399))   # nothing lost in the cut
    real = dc.releases()
    assert real and all(len(p) <= 2000 for v, _ in real[:15] for p in dc.posts(dc.pick(real, v)))


def test_site_store_text_known_issues():
    """(14.5) The Known issues page: an issue's way round it is kept, pull requests and authors never, its words
    escaped (the build's own markers too); a closed one shows under Fixed lately for 90 days."""
    ki = load("site-src/tools/known_issues.py", "known_issues_t")
    raw = [{"number": 12, "title": "Bags [[x]] <b>", "state": "open", "created_at": "2026-11-30T10:00:00Z", "user": {"login": "someone"},
            "labels": [{"name": "known-issue"}, {"name": "bug"}], "body": "Text.\r\n\r\n## Workaround\r\nType `/fgui bags`.\r\n- one\r\n\r\n## Notes\r\nno"},
           {"number": 9, "title": "Old", "state": "closed", "created_at": "2026-08-01T00:00:00Z", "closed_at": "2026-11-20T00:00:00Z", "labels": [], "body": ""},
           {"number": 5, "title": "Older", "state": "closed", "created_at": "2026-01-01T00:00:00Z", "closed_at": "2026-03-01T00:00:00Z", "labels": [], "body": ""},
           {"number": 8, "title": "A pull request", "pull_request": {}}]
    got = ki.simplify(raw)
    assert [i["number"] for i in got] == [12, 9, 5] and got[0]["labels"] == ["bug"]
    assert got[0]["workaround"] == "Type `/fgui bags`.\n- one" and "someone" not in str(got)
    page = load("site-src/pages/known-issues/body.py", "known_issues_page_t")
    page.load = lambda path=None: ("2026-12-03", got)

    class Ctx:
        lang = "de"
        def F(self, s, *a): return s.replace("%s", a[0])
    h = page.body(Ctx())
    assert 'id="issue-12"' in h and "&#91;&#91;x&#93;&#93; &lt;b&gt;" in h and "<code>/fgui bags</code>" in h
    assert 'id="issue-9"' in h.split('id="h-fixed"')[1] and 'id="issue-5"' not in h
    page.load = lambda path=None: ("2026-12-03", [])
    assert "[[Nothing is known to be wrong right now.]]" in page.body(Ctx())
