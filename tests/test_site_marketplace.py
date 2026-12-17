"""Studio layouts (site-src/pages/marketplace/): the catalog's checks stay as strict as the add-on's own
(FantasyGlassUI_Workbench/NexusExchange.lua), the shipped catalog passes them, and a bad entry stops the page.
Run alone with: python3 -m pytest tests -q -k site_marketplace"""
import importlib.util
import json
import os

import pytest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HERE = os.path.join(ROOT, "site-src", "pages", "marketplace")


def catalog():
    spec = importlib.util.spec_from_file_location("fg_marketplace_catalog_test", os.path.join(HERE, "catalog.py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


GOOD = ["FGN1;L;fps,fps,40,40,280,240;bags,bags,360,40,280,240", "FGN1;L;a,gold,0,0,1000,1000", "FGN1;A;fade;1000;700",
        "FGN1;A;none;500;350", "FGN1;A;glow;5000;1000", "FGN1;L;" + ";".join(f"p{i},clock,0,0,120,120" for i in range(16))]
# the add-on's own refusals (tests/fgui_dev/finish.lua), and more
BAD = ["FGN1;A;fade;0;700", "FGN1;A;fade;500;2000", "FGN1;L;x,fps,900,0,200,300", "FGN1;L;x,fps,0,0,200,300;x,gold,0,0,200,300",
       "FGN1;L;x,evil,0,0,200,300", 'return os.execute("bad")', "a" * 4097, "FGN1;A;spin;1000;700", "FGN1;A;fade;1000",
       "FGN1;L;", "FGN1;L;x,fps,0,0,119,300", "FGN1;L;x,fps,0,0,300,119", "FGN1;L;x,fps,0,0,200", "FGN1;L;x,fps,-1,0,200,300",
       "FGN2;L;x,fps,0,0,200,300", "FGN1;L;x y,fps,0,0,200,300", "FGN1;L;x,fps,0,0,200,300<script>", "FGN1;L;x,fps,0,0,200,123456",
       "FGN1;L;" + ";".join(f"p{i},clock,0,0,120,120" for i in range(17)), None, 7]


def test_site_marketplace_codes():
    c = catalog()
    for code in GOOD:
        assert c.valid_code(code), code
    for code in BAD:
        assert not c.valid_code(code), code


def test_site_marketplace_shipped_catalog():
    rows = catalog().read_catalog()
    assert rows and all(set(r) == {"id", "title", "description", "author", "revision", "code"} for r in rows)


ROW = {"id": "a", "title": "A", "description": "B", "author": "C", "revision": 1, "code": "FGN1;A;fade;1000;700"}


@pytest.mark.parametrize("change", [
    {"extra": "x"}, {"id": "a b"}, {"title": ""}, {"title": "x" * 101}, {"description": "x" * 501}, {"author": "x" * 81},
    {"title": "a\nb"}, {"revision": 0}, {"revision": True}, {"revision": "1"}, {"code": "FGN1;A;fade;0;700"},
])
def test_site_marketplace_refuses(tmp_path, change):
    row = dict(ROW, **change)
    p = tmp_path / "catalog.json"
    p.write_text(json.dumps([row]), encoding="utf-8")
    with pytest.raises(ValueError):
        catalog().read_catalog(p)


def test_site_marketplace_limits(tmp_path):
    c = catalog()
    p = tmp_path / "catalog.json"
    p.write_text(json.dumps([ROW, ROW]), encoding="utf-8")
    with pytest.raises(ValueError):
        c.read_catalog(p)                      # the same id twice
    p.write_text(json.dumps([dict(ROW, id=f"r{i}") for i in range(501)]), encoding="utf-8")
    with pytest.raises(ValueError):
        c.read_catalog(p)                      # more than 500
    p.write_text(json.dumps({"rows": []}), encoding="utf-8")
    with pytest.raises(ValueError):
        c.read_catalog(p)
