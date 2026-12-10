"""(15.5, group J: ideas 185, 190-200) Likes on guides and votes on themes from GitHub, the monthly spotlight, the site
search, each switch's changelog, the tester checklist, translation progress, the Discord FAQ, the known issues in the
game and the backup line on a big release's Discord post (site-src/)."""
import importlib.util
import json
import os
import re
import sys

import pytest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "site-src"))
sys.path.insert(0, os.path.join(ROOT, "site-src", "tools"))


def load(rel, name):
    spec = importlib.util.spec_from_file_location(name, os.path.join(ROOT, rel))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def page(slug):
    return load(f"site-src/pages/{slug}/body.py", "secj155_" + slug.replace("-", "_"))


class Ctx:
    lang, version = "en", "15.5.0"
    T = staticmethod(lambda s: s)
    esc = staticmethod(lambda s: s.replace("&", "&amp;").replace('"', "&quot;").replace("<", "&lt;"))

    def F(self, s, *a):
        it = iter(a)
        return re.sub(r"%[sd]", lambda m: str(next(it)), s)

    def url(self, slug): return "/" + slug + "/"


def test_likes_and_votes_count_thumbs_up_by_entry(tmp_path):
    cv = load("site-src/tools/community_votes.py", "cv155")
    raw = [{"number": 4, "title": "Guide: barrens-fast", "reactions": {"+1": 3}},
           {"number": 7, "title": "Guide: Barrens-Fast", "reactions": {"+1": 5}},
           {"number": 8, "title": "Theme: harbor-fog", "reactions": {"+1": 2}},
           {"number": 9, "title": "Guide: closed", "state": "closed", "reactions": {"+1": 9}},
           {"number": 10, "title": "Guide: x", "pull_request": {}},
           {"number": 11, "title": "Guide: bad id!", "reactions": {"+1": 1}}]
    got = cv.count(raw, "Guide")
    assert got == {"barrens-fast": {"issue": 7, "up": 8}}
    assert cv.count(raw, "Theme") == {"harbor-fog": {"issue": 8, "up": 2}}
    assert cv.theme_key("Harbor Fog") == "harbor-fog" and cv.theme_key("Rose & Ash!") == "rose-ash"
    assert cv.link("guide", "barrens-fast", "Fast", got["barrens-fast"]).endswith("/issues/7")
    new = cv.link("theme", "harbor-fog", "Harbor Fog", None)
    assert "/issues/new?" in new and "title=Theme%3A+harbor-fog" in new
    f = tmp_path / "v.json"
    f.write_text(json.dumps({"fetched": "2026-12-10", "votes": {"ok": {"issue": 1, "up": 2}, "Bad Key": {"issue": 1, "up": 2}, "neg": {"issue": 1, "up": -1}}}))
    assert cv.load("guide", str(f)) == ("2026-12-10", {"ok": {"issue": 1, "up": 2}})
    line = cv.html_line(Ctx(), "guide", "ok", "Ok", {"issue": 1, "up": 2})
    assert '>2</span>' in line and "[[Like it on GitHub]]" in line
    # the pages read the files the tool writes
    for rel in ("site-src/pages/guides-gallery/likes.json", "site-src/pages/gallery/votes.json"):
        d = json.load(open(os.path.join(ROOT, rel), encoding="utf-8"))
        assert set(d) == {"fetched", "votes"}


def test_spotlight_shows_the_newest_month_that_has_come(tmp_path):
    import datetime
    home = page("home")
    f = tmp_path / "s.json"
    f.write_text(json.dumps({"entries": [
        {"month": "2026-11", "kind": "guide", "title": "Fast Barrens", "by": "Ana", "text": "A quick route.", "link": "/guides-gallery/#g-x"},
        {"month": "2026-12", "kind": "setup", "title": "Healer screen", "by": "Bo", "text": "Raid frames low.", "link": "/gallery/"},
        {"month": "2027-03", "kind": "setup", "title": "Later", "by": "C", "text": "t", "link": "/gallery/"}]}))
    got = home.spotlights(str(f), datetime.date(2026, 12, 10))
    assert [x["title"] for x in got] == ["Healer screen", "Fast Barrens"]
    html = home.spotlight(Ctx(), got)
    assert "Healer screen" in html and "Earlier spotlights" in html and "Fast Barrens" in html
    assert home.spotlight(Ctx(), []) == ""
    f.write_text(json.dumps({"entries": [{"month": "2026-13", "kind": "setup", "title": "t", "by": "b", "text": "t", "link": "/gallery/"}]}))
    with pytest.raises(SystemExit):
        home.spotlights(str(f))
    f.write_text(json.dumps({"entries": [{"month": "2026-12", "kind": "setup", "title": "t", "by": "b", "text": "t", "link": "javascript:x"}]}))
    with pytest.raises(SystemExit):
        home.spotlights(str(f))
    assert isinstance(home.spotlights(), list)                     # (the real file is valid)


def test_search_index_covers_pages_themes_guides_and_help():
    s = page("search")
    got = s.entries(Ctx())
    kinds = {e["k"] for e in got}
    assert {"page", "theme", "guide", "help"} <= kinds
    assert all(set(e) == {"k", "t", "x", "u"} and e["u"].startswith("/") for e in got)
    assert not any("[[" in e["t"] + e["x"] or "<" in e["t"] for e in got)
    assert any(e["u"] == "/get-started/#faq" for e in got)
    assert not any(e["u"] == "/search/" for e in got)


def test_each_switch_has_its_releases():
    cl = page("changelog")
    links = cl.Links("en", {"sections": [{"items": [{"key": "bubbleMotion", "label": "Chat bubbles pop in"}]}], "commands": []})
    versions = [{"v": "15.0.0", "lines": ["- Chat bubbles pop in: smoother."]}, {"v": "14.5.0", "lines": ["- bubbleMotion is new."]},
                {"v": "14.0.0", "lines": ["- Nothing of it."]}, {"v": "13.0.0", "pending": True, "lines": ["- bubbleMotion"]}]
    assert cl.history(versions, links) == {"bubbleMotion": ["15.0.0", "14.5.0"]}


def test_tester_checklist_is_the_games_acceptance_list():
    beta = page("beta")
    groups = beta.checklist_items()
    src = open(os.path.join(ROOT, "FantasyGlassUI", "LiveAcceptance15.lua"), encoding="utf-8").read()
    assert sum(len(items) for _, items in groups) == len(re.findall(r'\{ id = "', src)) > 0
    html = beta.checklist_html(Ctx())
    assert html.count('type="checkbox"') == sum(len(items) for _, items in groups) and "/fgui acceptance" in html


def test_translation_progress_per_language():
    tr = page("translate")
    got = tr.progress({"de": [("Open the bags", "Taschen öffnen"), ("Close it now", "Close it now")], "fr": [("Open the bags", "Ouvrir les sacs")]})
    assert got == {"de": 50, "fr": 50}
    assert tr.progress({"de": []}) == {"de": 0}


def test_discord_faq_answers_fit_a_bot():
    fq = load("site-src/tools/discord_faq.py", "dfaq155")
    items = fq.entries()
    assert len(items) > 6 and all(len(e["a"]) <= fq.LIMIT and e["triggers"] for e in items)
    assert not any(re.search(r"<(?!https?://)[a-z/]", re.sub(r"`[^`]*`", "", e["a"])) for e in items)   # (no HTML left; links as <https://...>)
    assert any("/fgui feedback" in e["a"] for e in items)


def test_known_issues_go_into_the_game():
    ki = load("site-src/tools/known_issues_addon.py", "kia155")
    fetched, items = ki.open_issues("2026-12-10", [
        {"state": "open", "title": 'Bags "flicker" | sometimes', "workaround": "- Type `/fgui bags`.\n- **Then** reload.", "opened": "2026-12-01"},
        {"state": "closed", "title": "Old", "opened": "2026-01-01"}], [
        {"state": "open", "title": "Map pins", "reported": "2026-12-05"}])
    assert [i["title"] for i in items] == ["Map pins", 'Bags "flicker" / sometimes']
    assert items[1]["workaround"] == "Type /fgui bags. Then reload."
    block = ki.block(fetched, items)
    assert block.startswith(ki.BEGIN) and block.endswith(ki.END) and '\\"flicker\\"' in block and 'since = "2026-12-05"' in block
    src = open(ki.LUA, encoding="utf-8").read()
    assert ki.replace(src, ki.block(*ki.open_issues())) == src                  # (the add-on's list is up to date)


def test_big_release_post_reminds_to_back_up():
    dc = load("site-src/tools/make_discord.py", "mdc155")
    assert dc.big("15.5.0") and dc.big("16.0.0") and not dc.big("15.5.1") and not dc.big("15.5.0-beta.1")
    assert "WTF" in dc.posts([("15.5.0", ["- One."])])[0] and "WTF" not in dc.posts([("15.5.1", ["- One."])])[0]
