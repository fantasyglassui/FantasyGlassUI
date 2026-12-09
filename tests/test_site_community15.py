"""(15.0, website ideas 190-200) The settings builder, the roadmap votes, the beta page, the Discord known issues,
the gallery's theme of the month and players' screenshots, and the accessibility stories (site-src/pages/)."""
import importlib.util
import json
import os
import sys

import pytest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "site-src"))
sys.path.insert(0, os.path.join(ROOT, "site-src", "tools"))


def page(slug):
    spec = importlib.util.spec_from_file_location("seck15_" + slug.replace("-", "_"), os.path.join(ROOT, "site-src", "pages", slug, "body.py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def test_builder_code_is_the_one_tests_smoke_reads():
    b = page("settings-builder")
    # (the same string the smoke test imports with ns:ImportProfile)
    assert b.code({"ufArena": True, "ufBoss": False}, "FROSTED", "AZURE") == "SUI1!{S6:accentS5:AZURES5:themeS7:FROSTEDS7:ufArenaTS6:ufBossF}"


def test_builder_data_comes_from_the_addon():
    b = page("settings-builder")
    d = b.data()
    defaults = b.bool_defaults()
    assert d["header"] == "SUI1!" and d["defaultTheme"] == "SMOKE"
    items = [it for s in d["sections"] for it in s["items"]]
    assert len(items) > 300
    assert all(defaults[it["k"]] == it["on"] for it in items)
    keys = {t["key"] for t in d["themes"]}
    assert {"SMOKE", "FROSTED"} <= keys
    assert next(t for t in d["themes"] if t["key"] == "FROSTED")["n"] == "Frost"


def test_roadmap_votes_count_thumbs_up_by_idea():
    import roadmap_votes as rv
    got = rv.count([
        {"number": 5, "title": "Vote: #3 Shared plans", "reactions": {"+1": 4}},
        {"number": 9, "title": "vote: #3 again", "reactions": {"+1": 6}},
        {"number": 2, "title": "A bug", "reactions": {"+1": 9}},
        {"number": 7, "title": "Vote: #4", "pull_request": {}, "reactions": {"+1": 1}},
    ])
    assert got == {"3": {"issue": 9, "up": 10}}


def test_beta_is_only_a_beta_newer_than_every_release():
    b = page("beta")
    assert b.current_beta(["14.0.3", "15.0.0-beta.1", "15.0.0-beta.2"]) == "15.0.0-beta.2"
    assert b.current_beta(["15.0.0-beta.2", "15.0.0"]) is None
    assert b.current_beta([]) is None


def test_discord_known_issues_are_checked(tmp_path):
    k = page("known-issues")
    f = tmp_path / "d.json"
    f.write_text(json.dumps({"issues": [{"id": "bag-sort", "title": "Bags", "state": "fixed", "reported": "2026-11-01", "fixed": "2026-12-01", "version": "14.6.0"}]}))
    got = k.discord(str(f))
    assert got[0]["state"] == "closed" and got[0]["version"] == "14.6.0"
    f.write_text(json.dumps({"issues": [{"id": "Bad Id", "title": "x", "state": "open"}]}))
    with pytest.raises(SystemExit):
        k.discord(str(f))


def test_month_picks_cover_the_year_and_take_a_community_theme():
    g = page("gallery")
    picks = g.month_picks()
    assert [p["m"] for p in picks] == ["%02d" % i for i in range(1, 13)]
    shared = g.themes()[0]
    orig = g.media
    try:
        g.media = lambda: dict(orig(), month=dict(orig()["month"], **{"12": {"gallery": shared["name"], "why": "x"}}))
        dec = g.month_picks()[-1]
        assert dec["by"] == shared["by"] and dec["t"]["n"] == shared["name"]
    finally:
        g.media = orig


def test_screens_and_stories_data_are_valid():
    g = page("gallery")
    assert isinstance(g.screens(), list)
    feats = json.load(open(os.path.join(ROOT, "site-src", "site", "features.json"), encoding="utf-8"))
    keys = {i["key"] for s in feats["sections"] for i in s["items"]}
    st = json.load(open(os.path.join(ROOT, "site-src", "pages", "accessibility", "stories.json"), encoding="utf-8"))
    for s in st["stories"]:
        assert set(s["switches"]) <= keys
