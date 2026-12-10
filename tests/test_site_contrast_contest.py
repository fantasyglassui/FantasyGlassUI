"""(14.0) The theme contrast page (pages/contrast/) and the gallery's theme contest (pages/gallery/).

- every theme with fixed colors in site/data.js is on the contrast page, with the numbers tests/theme_quality.py
  works out from FantasyGlassUI/Core.lua (words, quieter words, rim against the panel);
- the contest has a prompt for each month, each translated; a gallery entry with "contest": "YYYY-MM" gets the
  Contest winner badge with that month's prompt, and a wrong month stops the build."""
import importlib.util
import json
import os
import re
import sys

import pytest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tests"))
sys.path.insert(0, os.path.join(ROOT, "site-src"))
import theme_quality as tq  # noqa: E402


def page(slug):
    spec = importlib.util.spec_from_file_location("fin_web_" + slug, os.path.join(ROOT, "site-src", "pages", slug, "body.py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


class Ctx:                                    # the parts of build_site.Ctx the two bodies use, in English
    lang = "en"
    esc = staticmethod(lambda s: s.replace("&", "&amp;").replace("<", "&lt;").replace('"', "&quot;"))
    T = staticmethod(lambda s: s)
    F = staticmethod(lambda s, *a: re.sub(r"%[sd]", lambda m, it=iter(a): str(next(it)), s))
    url = staticmethod(lambda slug: f"/{slug}/")


def test_site_contrast_numbers():
    contrast = page("contrast")
    rows = contrast.rows()
    data = [t for t in contrast.builtin() if t.get("bg")]
    assert [r["t"]["n"] for r in rows] == [t["n"] for t in data]
    core = {(t["name"].split(":")[0], tq.short(t["name"])): t for t in tq.themes()}
    for r in rows:
        c = core[(r["t"]["f"], r["t"]["n"])]
        assert r["w"] == pytest.approx(tq.contrast(c["text"], c["bg"]))
        assert r["d"] == pytest.approx(tq.contrast(c["dim"], c["bg"]))
        assert r["r"] == pytest.approx(tq.contrast(c["border"], c["bg"]))
    html = contrast.body(Ctx())
    assert html.count("<tr data-i=") == len(rows)
    assert f"{len(rows)} of {len(rows)} themes reach all three." in html     # (theme_quality passes on release-14.0)


def test_site_contest():
    from site_tr import SITE
    gallery = page("gallery")
    prompts = gallery.media()["contest"]
    assert sorted(prompts) == ["%02d" % i for i in range(1, 13)]
    for p in prompts.values():
        assert p["prompt"] in SITE and len(SITE[p["prompt"]]) == 8
    won = {"name": "Test", "by": "Someone", "family": "Glass", "panel": "#161c22", "rim": "#7d98a8", "accent": "#9fd6e8", "note": "", "contest": "2026-12"}
    badge = gallery.winner_badge(Ctx(), won)
    assert "[[Contest winner]]" in badge and "2026-12" in badge and prompts["12"]["prompt"] in badge
    assert gallery.winner_badge(Ctx(), dict(won, contest=None)) == ""
    assert "contest-wins" in gallery.contest_html(Ctx(), [won]) and "#gal-0" in gallery.contest_html(Ctx(), [won])
    assert "contest-wins" not in gallery.contest_html(Ctx(), [dict(won, contest=None)])     # (15.5) no winners: no list, and no "no winners yet" line
    with pytest.raises(SystemExit):
        gallery.winner_badge(Ctx(), dict(won, contest="December"))
    for t in json.load(open(os.path.join(ROOT, "site-src", "pages", "gallery", "gallery.json"), encoding="utf-8"))["themes"]:
        gallery.winner_month(t)                                   # (every real entry's month is well formed)
