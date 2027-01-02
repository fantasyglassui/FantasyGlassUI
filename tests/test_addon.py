"""The add-on's checks, run on every push and pull request (see .github/workflows/Testing.yml).

These are the same checks run before each build:
  * the test harness: the add-on loads in a stand-in for the game and every part is exercised, once
    with combat values readable and once with them hidden as the game does in a fight;
  * the hidden-value audit: no value the game hides in combat is ever compared;
  * the combat audit: nothing the game locks in a fight is shown, hidden, moved or resized then;
  * the WoW: Forever audit: every function, event, frame and setting the add-on uses is one Forever has;
  * the version numbers of the five folders agree, and the README is up to date.
"""
import glob
import os
import re
import subprocess
import sys
import pytest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TESTS = os.path.join(ROOT, "tests")


def run(script, cwd, timeout):
    p = subprocess.run([sys.executable, os.path.join(TESTS, script)], cwd=cwd,
                       capture_output=True, text=True, timeout=timeout)
    assert p.returncode == 0, p.stdout + p.stderr
    return p.stdout + p.stderr


def toc_version(folder):
    text = open(os.path.join(ROOT, folder, folder + ".toc"), encoding="utf-8").read()
    return re.search(r"^## Version:\s*(\S+)", text, re.M).group(1)


def test_versions_agree():
    main = toc_version("FantasyGlassUI")
    core = re.search(r'^ns\.version = "([^"]+)"', open(os.path.join(ROOT, "FantasyGlassUI", "Core.lua"), encoding="utf-8").read(), re.M).group(1)
    assert core == main, f"Core.lua says {core}, the TOC says {main}"
    assert toc_version("FantasyGlassUI_Options") == main
    assert toc_version("FantasyGlassUI_Locales") == main
    assert toc_version("FantasyGlassUI_Planner") == main
    assert toc_version("FantasyGlassUI_Gold") == main
    assert toc_version("FantasyGlassUI_Analytics") == main
    assert toc_version("FantasyGlassUI_Workbench") == main


# (15.6) The optional packs that load at startup (not on demand): each needs the core, lists every Lua file in its
# folder, and is not load-on-demand (Analytics records from login).
STARTUP_PACKS = ("FantasyGlassUI_Analytics", "FantasyGlassUI_Workbench")


def test_startup_pack_tocs():
    for folder in STARTUP_PACKS:
        lines = toc_lines(folder)
        meta = [l for l in lines if l.startswith("## ")]
        for w in ("## Interface: 16001, 120107", "## RequiredDeps: FantasyGlassUI", "## Category: User Interface"):
            assert w in meta, f"{folder}.toc lacks {w!r}"
        assert not any(l.startswith("## LoadOnDemand:") for l in meta), f"{folder}.toc: a startup pack is not load-on-demand"
        files = [l.strip() for l in lines if l.strip().endswith(".lua")]
        assert len(files) == len(set(files)), f"{folder}.toc lists a file twice"
        on_disk = sorted(f for f in os.listdir(os.path.join(ROOT, folder)) if f.endswith(".lua"))
        assert on_disk == sorted(files), f"{folder}: TOC and folder disagree: {sorted(set(on_disk) ^ set(files))}"


# The two load-on-demand folders (the folders plan, rulings 1-6): what their TOCs say, what is in them,
# and what the main add-on may call in them.
FOLDER_KEYS = {"planner": "FantasyGlassUI_Planner", "gold": "FantasyGlassUI_Gold"}


def folders_lua():
    return open(os.path.join(ROOT, "FantasyGlassUI", "Folders.lua"), encoding="utf-8").read()


def folder_files(key):
    """ns.FOLDERS[key].files, as Folders.lua lists them."""
    text = folders_lua()
    m = re.search(r"^\s*%s\s*=\s*\{\s*addon\s*=\s*\"(\w+)\",\s*files\s*=\s*\{(.*?)\}" % key, text, re.M | re.S)
    assert m, f"ns.FOLDERS.{key} not found in Folders.lua"
    assert m.group(1) == FOLDER_KEYS[key]
    return re.findall(r'"([\w.]+\.lua)"', m.group(2))


def toc_lines(folder):
    return [l.rstrip("\r\n") for l in open(os.path.join(ROOT, folder, folder + ".toc"), encoding="utf-8")]


# (15.6) Each optional pack is its own CurseForge project; the other folders ride with the core.
PACK_PROJECTS = {"planner": "1882404", "gold": "1882410", "analytics": "1882413", "workbench": "1882417"}


def test_folder_tocs():
    main = toc_version("FantasyGlassUI")
    for key, folder in FOLDER_KEYS.items():
        lines = toc_lines(folder)
        meta = [l for l in lines if l.startswith("## ")]
        want = ["## Interface: 16001, 120107", "## Author: DustyMouse", f"## Version: {main}", "## LoadOnDemand: 1",
                "## RequiredDeps: FantasyGlassUI", "## Category: User Interface", "## X-License: All Rights Reserved",
                "## X-Curse-Project-ID: " + PACK_PROJECTS.get(key, "1798626"), "## IconTexture: Interface\\AddOns\\FantasyGlassUI\\Media\\icon.tga",
                "## OptionalDeps: Questie" if key == "planner" else "## OptionalDeps: Questie, FantasyGlassUI_Planner"]
        for w in want:
            assert w in meta, f"{folder}.toc lacks {w!r}"
        names = sorted(l.split(":")[0] for l in meta if not l.startswith("## X-FGUI-Build:"))   # (15.6: the build name, optional)
        assert names == sorted([w.split(":")[0] for w in want] + ["## Notes", "## Title"]), f"{folder}.toc: {names}"
        files = [l.strip() for l in lines if l.strip().endswith(".lua")]
        assert files == folder_files(key), f"{folder}.toc and ns.FOLDERS.{key}.files disagree"
        for f in files:
            assert os.path.isfile(os.path.join(ROOT, folder, f)), f"{folder}.toc lists a missing file {f}"
        on_disk = sorted(f for f in os.listdir(os.path.join(ROOT, folder)) if f.endswith(".lua"))
        assert on_disk == sorted(files), f"{folder}: files not in its TOC: {sorted(set(on_disk) - set(files))}"


def test_folder_titles():
    """From 13.0 the add-on list names each folder ("planner", "gold"), and its notes say to leave it enabled."""
    titles = {}
    for key, folder in FOLDER_KEYS.items():
        for line in toc_lines(folder):
            m = re.match(r"^## (Title|Notes):\s*(.*)$", line)
            if m and m.group(1) == "Title":
                titles[key] = m.group(2)
            if m and m.group(1) == "Notes":
                assert "Leave it enabled." in m.group(2), f"{folder}.toc's Notes"
    assert titles == {"planner": "|cff33ccffFantasy Glass|r UI - planner", "gold": "|cff33ccffFantasy Glass|r UI - gold"}, titles


def test_folder_files():
    for key, folder in FOLDER_KEYS.items():
        for f in folder_files(key):
            lines = open(os.path.join(ROOT, folder, f), encoding="utf-8").read().rstrip("\n").split("\n")
            assert lines[0] == "local ns = _G.FantasyGlassUI", f"{folder}/{f}: first line {lines[0]!r}"
            assert lines[1] == "if type(ns) ~= \"table\" then return end", f"{folder}/{f}: second line {lines[1]!r}"
            assert lines[-1] == f'ns.FolderFileDone("{key}", "{f}")', f"{folder}/{f}: last line {lines[-1]!r}"
            assert '"PLAYER_LOGIN"' not in "\n".join(lines), f"{folder}/{f} registers PLAYER_LOGIN (use ns.FolderLate)"
    main = os.listdir(os.path.join(ROOT, "FantasyGlassUI"))
    left = sorted(f for f in main if f.endswith(".lua") and f.startswith("Planner")
                  and f not in ("PlannerTravel.lua", "PlannerKills.lua", "PlannerRecorders.lua", "PlannerLearn.lua",
                                "PlannerDays15.lua"))   # (15.0) a recorder: it must record while the planner folder is not loaded
    assert not left, f"planner files left in the main add-on: {left}"
    left = sorted(f for f in main if f.endswith(".lua") and f.startswith("Gold") and f != "GoldRecorders.lua")
    assert not left, f"gold files left in the main add-on: {left}"


def test_folder_seams_listed():
    """Folders.lua's seam list holds exactly the planner and gold names the main add-on uses but does not
    define, and each is defined in a folder file."""
    defs = lambda text: {a or b for a, b in re.findall(r"^\s*(?:function ns[.:](\w+)|ns\.(\w+)\s*=(?!=))", text, re.M)}
    main_dir, opt_dir = os.path.join(ROOT, "FantasyGlassUI"), os.path.join(ROOT, "FantasyGlassUI_Options")
    main_texts = {f: open(os.path.join(main_dir, f), encoding="utf-8").read() for f in os.listdir(main_dir) if f.endswith(".lua")}
    opt_texts = {f: open(os.path.join(opt_dir, f), encoding="utf-8").read() for f in os.listdir(opt_dir) if f.endswith(".lua")}
    defined_main = set().union(*(defs(t) for t in main_texts.values()))
    used = set()
    for t in list(main_texts.values()) + list(opt_texts.values()):
        used |= set(re.findall(r"ns[.:]((?:Planner|Gold)\w+)", t))
    want = used - defined_main
    block = re.search(r"^-- Folder seams \(what the main add-on calls in the folders\):\n(.*?)^-- end of folder seams$", folders_lua(), re.M | re.S)
    assert block, "Folders.lua has no folder seam list"
    listed = set(re.findall(r"^--\s+(\w+)\s*$", block.group(1), re.M))
    assert listed == want, f"not listed: {sorted(want - listed)}; listed but not used: {sorted(listed - want)}"
    defined_folders = set()
    for key, folder in FOLDER_KEYS.items():
        for f in folder_files(key):
            defined_folders |= defs(open(os.path.join(ROOT, folder, f), encoding="utf-8").read())
    sys.path.insert(0, TESTS)
    from folder_stubs import stub_names
    stubs = stub_names(folders_lua())
    # (15.6: GoldAuctionShow is no longer a stand-in: the auction sidebar was retired and the core's own function opens nothing)
    assert {"PlannerStart", "PlannerOpen", "PlannerCatchUp", "GoldOpen"} <= stubs, stubs
    # (a stand-in may come before its folder function: the planner window's PlannerOpen is group C's)
    assert not sorted(listed - defined_folders - stubs), f"listed but defined in no folder file: {sorted(listed - defined_folders - stubs)}"


def test_speech_note_reminders_still_said():
    """(14.0) The planner reminders SpeechNotes.lua shows as notes are keyed by the English line ns:Print is
    called with: each is still said, word for word, by a planner folder file."""
    notes = open(os.path.join(ROOT, "FantasyGlassUI", "SpeechNotes.lua"), encoding="utf-8").read()
    block = re.search(r"^ns\.SPEECH_NOTE_PRINTS = \{\n(.*?)^\}", notes, re.M | re.S)
    assert block, "SpeechNotes.lua has no ns.SPEECH_NOTE_PRINTS"
    keys = re.findall(r'^\s*\["(.+)"\] = true,$', block.group(1), re.M)
    assert len(keys) >= 3, keys
    planner = "".join(open(os.path.join(ROOT, "FantasyGlassUI_Planner", f), encoding="utf-8").read() for f in folder_files("planner"))
    missing = [k for k in keys if f'ns:Print("{k}"' not in planner]
    assert not missing, f"no planner file prints: {missing}"


# The planner's recorders (the folders plan's Task 4): moved to the main add-on, defined there only.
PLANNER_RECORDERS = ["PlannerCharRecord", "PlannerKillXP", "PlannerRecordQuestTime", "PlannerRecordSoloElite", "PlannerClassToken",
                     "PlannerRecordDeath", "PlannerMountSeen", "PlannerBestChoice", "PlannerGatherSkill", "PlannerRecordNode", "PlannerSeen",
                     "PlannerRecordTimed", "PlannerLevelTick", "PlannerRecordLevel", "PlannerLevelSummary", "PlannerLevelLines",
                     "PlannerLevelRunLines", "PlannerSeenSave", "PlannerDuoRegister", "PLANNER_CATCHUP_DAYS", "PLANNER_SEEN_CAP",
                     "PLANNER_QUEST_TIMES_CAP", "PLANNER_NODE_CAP", "PLANNER_TIMED_CAP", "PLANNER_DUO_PREFIX", "plannerSessionStart",
                     "PlannerServerId", "PlannerMappedId", "PlannerLearnId", "PlannerLearnAccepted", "PlannerLogEntries", "PlannerRecordHandIn",
                     "PlannerQuestDone"]


def test_recorders_in_main():
    defs = lambda text: {a or b for a, b in re.findall(r"^\s*(?:function ns[.:](\w+)|ns\.(\w+)\s*=(?!=))", text, re.M)}
    main = open(os.path.join(ROOT, "FantasyGlassUI", "PlannerRecorders.lua"), encoding="utf-8").read()
    missing = sorted(set(PLANNER_RECORDERS) - defs(main))
    assert not missing, f"not defined in PlannerRecorders.lua: {missing}"
    for f in folder_files("planner"):
        text = open(os.path.join(ROOT, "FantasyGlassUI_Planner", f), encoding="utf-8").read()
        copied = sorted(set(PLANNER_RECORDERS) & defs(text))
        assert not copied, f"FantasyGlassUI_Planner/{f} defines a recorder of the main add-on's: {copied}"
    toc = [l.strip() for l in open(os.path.join(ROOT, "FantasyGlassUI", "FantasyGlassUI.toc"), encoding="utf-8")]
    assert toc.index("PlannerTravel.lua") < toc.index("PlannerRecorders.lua") < toc.index("PlannerKills.lua"), "PlannerRecorders.lua's place in the TOC"


# (17.0: three core folders) The core is three folders: the 17.0 build sits inside them (FantasyGlassUI/Remastered,
# FantasyGlassUI_Options/Remastered, FantasyGlassUI_Locales/Remastered) instead of three folders of its own.
CORE_FOLDERS = ("FantasyGlassUI", "FantasyGlassUI_Options", "FantasyGlassUI_Locales")
OLD_FOLDERS17 = ("FantasyGlassUI_Remastered", "FantasyGlassUI_Remastered_Options", "FantasyGlassUI_Remastered_Locales")
# Where the old names may still be written: the code that finds an old folder left behind and its tests, and history.
OLD_NAMES_ALLOWED = {"FantasyGlassUI/AddonLoader.lua", "tests/fgui_dev/three17.lua", "tests/test_addon.py",
                     "CHANGELOG.md", "FantasyGlassUI/CHANGELOG.md", "RELEASE.md"}


def test_three_core_folders():
    top = sorted(d for d in os.listdir(ROOT) if d.startswith("FantasyGlassUI") and os.path.isdir(os.path.join(ROOT, d)))
    core = [d for d in top if d not in ("FantasyGlassUI_" + k.capitalize() for k in PACK_PROJECTS)]
    assert core == sorted(CORE_FOLDERS), f"the core folders: {core}"
    for d in core:
        assert os.path.isfile(os.path.join(ROOT, d, d + ".toc")), f"{d} has no TOC"
    tracked = subprocess.run(["git", "ls-files"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split("\n")
    bad = []
    for rel in tracked:
        if not rel or rel in OLD_NAMES_ALLOWED or rel.endswith((".blp", ".tga", ".png", ".jpg", ".ttf", ".otf", ".zip", ".ico", ".webp")):
            continue
        # the site's changelog pages and feed are built from the changelogs, whose history rightly names the old folders
        if rel.startswith("docs/") and ("/changelog/" in rel or rel.endswith("feed.xml")):
            continue
        path = os.path.join(ROOT, rel)
        if not os.path.isfile(path):
            continue
        try:
            text = open(path, encoding="utf-8").read()
        except UnicodeDecodeError:
            continue
        if any(old in text for old in OLD_FOLDERS17):
            bad.append(rel)
    assert not bad, f"still name an old 17.0 folder: {bad}"


def test_packaging():
    pkg = open(os.path.join(ROOT, ".pkgmeta"), encoding="utf-8").read()
    # Since 15.6 each optional pack is a separate project. Assert the exact
    # archive boundaries instead of the obsolete five-folder bundled layout.
    core = CORE_FOLDERS   # (17.0: three core folders; the 17.0 build is inside them)
    packs = {key: "FantasyGlassUI_" + key.capitalize() for key in PACK_PROJECTS}
    def section(meta, key):
        m = re.search(r"(?m)^" + re.escape(key) + r":\n((?:[ \t]+[^\n]+\n)+)", meta)
        assert m, f"missing section {key}"
        return [v.strip() for v in m.group(1).splitlines()]
    assert set(section(pkg, "move-folders")) == {f"FantasyGlassUI/{folder}: {folder}" for folder in core}
    assert {"- " + folder for folder in packs.values()} <= set(section(pkg, "ignore"))
    assert set(section(pkg, "optional-dependencies")) == {"- fantasy-glass-ui-" + key for key in packs}
    for key, folder in packs.items():
        meta = open(os.path.join(ROOT, ".pkgmeta-" + key), encoding="utf-8").read()
        assert re.search(r"(?m)^package-as: " + folder + "$", meta)
        assert section(meta, "move-folders") == [f"{folder}/{folder}: {folder}"]
        assert {"- " + other for other in (*core, *packs.values()) if other != folder} <= set(section(meta, "ignore"))
        assert section(meta, "required-dependencies") == ["- fantasy-glass-ui"]
    # (13.5 part two E: the version checks moved from release.yml into .github/release-version.sh, which release.yml calls)
    rel = open(os.path.join(ROOT, ".github", "workflows", "release.yml"), encoding="utf-8").read()
    assert "bash .github/release-version.sh" in rel, "release.yml does not call release-version.sh"
    script = open(os.path.join(ROOT, ".github", "release-version.sh"), encoding="utf-8").read()
    loop = re.search(r"^\s*for f in (.*?); do$", script, re.M)
    assert loop, "release-version.sh has no version loop"
    for folder in (*core[1:], *packs.values()):
        assert f"{folder}/{folder}.toc" in loop.group(1).split(), f"release-version.sh's version loop does not check {folder}"


SEAMS = "36be49a"     # the folders plan's seams commit: the Guide tab before group C moved its planner switches


def test_planner_switches_moved():
    """The planner's switches left the Guide tab for the planner window (the folders plan, ruling 10): no
    ns.db.planner key is read on the Guide tab, and every planner key the tab had at SEAMS is in the window."""
    bars = open(os.path.join(ROOT, "FantasyGlassUI_Options", "Bars.lua"), encoding="utf-8").read()
    assert bars.count("ns.db.planner") == 0, "the Guide tab still reads a planner setting"
    old = subprocess.run(["git", "show", SEAMS + ":FantasyGlassUI_Options/Bars.lua"], cwd=ROOT, capture_output=True, text=True).stdout
    if not old:
        pytest.skip(f"{SEAMS} is not in this clone (a shallow checkout, as on CI)")
    keys = set(re.findall(r"ns\.db\.(planner\w+)", old)) | set(re.findall(r'"(planner[A-Z]\w*)"', old))
    assert len(keys) >= 30, f"the Guide tab at {SEAMS} read only {sorted(keys)}"
    window = open(os.path.join(ROOT, "FantasyGlassUI_Planner", "PlannerWindow.lua"), encoding="utf-8").read()
    missing = sorted(k for k in keys if not re.search(r"\b%s\b" % k, window))
    assert not missing, f"not in PlannerWindow.lua: {missing}"

def test_readme_current():
    """The README that ships in the add-on folder: this version, and every command /fgui help lists."""
    readme = open(os.path.join(ROOT, "FantasyGlassUI", "README.md"), encoding="utf-8").read()
    main = toc_version("FantasyGlassUI")
    assert f"Version {main}" in readme, f"FantasyGlassUI/README.md should say Version {main}"
    core = open(os.path.join(ROOT, "FantasyGlassUI", "Core.lua"), encoding="utf-8").read()
    block = core[core.index("ns.helpLines = {"):core.index("ns.toolCommands = {")]
    section = readme[readme.index("## Commands"):readme.index("## Features")]
    missing = [c for c in re.findall(r'\{ "(/fgui [a-z]+)', block) if c not in section]
    assert not missing, "README.md's Commands table lacks: " + ", ".join(sorted(set(missing)))


def test_harness():
    if os.environ.get("FGUI_SHARDS"):   # (15.0, idea 176) FGUI_SHARDS=3: each pass in three parts, side by side (tests/smoke_shards.py)
        out = run("smoke_shards.py", ROOT, 9000)
    else:
        out = run("smoke.py", os.path.join(ROOT, "FantasyGlassUI"), 9000)   # (17.0: plus a 17.0 pass)  (15.0: a full run is ~50 min now; 100 leaves room on slower machines)
    lines = out.splitlines()
    assert any(l.startswith("syntax: all") for l in lines), "a file does not load:\n" + out[-3000:]
    errors = [l for l in lines if l.startswith("errors:")]
    passed = [l for l in errors if l.strip() == "errors: no errors"]
    assert len(passed) == 2, "in one or both modes (combat values readable / hidden):\n" + "\n".join(errors or [out[-3000:]])


def test_hidden_values():
    out = run("secretaudit.py", ROOT, 9000)   # (15.0: over 50 min with the 15.0 features)
    first = out.splitlines()[0] if out else ""
    assert "; 0 lines compared a hidden value" in first, out[-4000:]


def test_combat_locks():
    out = run("lockaudit.py", ROOT, 9000)   # (15.0: the larger test set)
    blocked = [l for l in out.splitlines() if re.match(r"^ +[0-9]+  [A-Za-z_/]+\.lua:[0-9]+", l)]
    assert re.search(r"events the add-on listens for: \d+; handlers replayed in combat: [1-9]\d*", out), "combat audit did not complete:\n" + out[-3000:]
    assert not blocked, "the add-on would be blocked here:\n" + "\n".join(blocked)


def test_forever_api():
    """Only what the WoW: Forever client offers: see tests/forever_audit.py."""
    p = subprocess.run([sys.executable, os.path.join(TESTS, "forever_audit.py")], cwd=ROOT, capture_output=True, text=True, timeout=300)
    assert p.returncode == 0, p.stdout + p.stderr


def test_retail_api():
    """Everything used is on retail too, or on the documented Forever-only list: see tests/retail_audit.py."""
    p = subprocess.run([sys.executable, os.path.join(TESTS, "retail_audit.py")], cwd=ROOT, capture_output=True, text=True, timeout=300)
    assert p.returncode == 0, p.stdout + p.stderr


def test_health_needs_current():
    """FantasyGlassUI/HealthNeeds.lua is what tests/health_needs.py makes from the WoW: Forever audit's data."""
    p = subprocess.run([sys.executable, os.path.join(TESTS, "health_needs.py"), "--check"], cwd=ROOT, capture_output=True, text=True, timeout=300)
    assert p.returncode == 0, p.stdout + p.stderr


def test_health_needs_per_module():
    """(13.5 part two, P2-I4) The needs are the game's own functions and globals only, each under the module whose own
    code uses it: no frame, template or load-on-demand name, and Helpers.lua's modules do not share one list."""
    sys.path.insert(0, TESTS)
    import health_needs
    text = open(os.path.join(ROOT, "FantasyGlassUI", "HealthNeeds.lua"), encoding="utf-8").read()
    names = re.findall(r'"([^"]+)",', text[text.index("ns.HEALTH_NAMES"):text.index("ns.HEALTH_NEEDS")])
    needs = {k: [names[int(i) - 1] for i in re.findall(r"\d+", body)]
             for k, body in re.findall(r'\["(\w+)"\] = \{ label = "[^"]*",([^}]*)\}', text)}
    assert names and all(health_needs.is_core(n) for n in names), [n for n in names if not health_needs.is_core(n)][:10]
    for frame in ("InspectFrame", "ClassTrainerFrame", "CompactRaidFrameManager", "CompactRaidFrameContainer", "MovieFrame",
                  "AuctionHouseFrame", "UIParent", "GameTooltip"):
        assert frame not in names, frame
    assert not any(n.startswith("t:") for n in names)
    spans = health_needs.module_spans("FantasyGlassUI/Helpers.lua")
    assert len(spans) == 18 and {s[2] for s in spans} >= {"autoInvite", "fastLoot", "versionNotice"}
    assert "LootSlot" in needs["fastLoot"] and "LootSlot" not in needs.get("autoInvite", [])
    assert "AcceptGroup" in needs["autoInvite"] and "AcceptGroup" not in needs.get("fastLoot", [])
    helpers = [frozenset(needs.get(s[2], [])) for s in spans]
    assert len(set(helpers)) > 1, "every Helpers.lua module has the same needs"
    assert health_needs.part_of_line(spans, 1) == "core", "a line outside every module is core"


def test_plan_page_published():
    """From 13.0 the website's plan page is published with the rest of the site; tests/sitecheck.py checks the build."""
    if not glob.glob(os.path.join(ROOT, "site-src", "site", "i18n", "*.json")):   # (git-ignored: a fresh clone, as on CI, makes them first)
        m = subprocess.run([sys.executable, os.path.join(ROOT, "site-src", "make_i18n.py")], cwd=ROOT, capture_output=True, text=True, timeout=600)
        assert m.returncode == 0, m.stdout + m.stderr
    p = subprocess.run([sys.executable, os.path.join(TESTS, "sitecheck.py")], cwd=ROOT, capture_output=True, text=True, timeout=600)
    assert p.returncode == 0, p.stdout + p.stderr


def test_plan_reader():
    """The website's plan reader reads every code in tests/plan_codes.txt as the add-on's reader does."""
    p = subprocess.run(["node", os.path.join(TESTS, "plan_reader_check.js")], cwd=ROOT, capture_output=True, text=True, timeout=120)
    assert p.returncode == 0, p.stdout + p.stderr


def test_guide_seams_listed():
    """Every ns.Guide* and ns.GUIDE_* a Planner*.lua or Gold*.lua file uses is in Guide.lua's seam list, every name
    there is defined in Guide.lua, and no planner or gold file wraps, assigns or defines a ns.Guide* function: they
    use the guide's registries instead."""
    folder = os.path.join(ROOT, "FantasyGlassUI")
    guide = open(os.path.join(folder, "Guide.lua"), encoding="utf-8").read()
    block = re.search(r"^-- Seams \(what the planner uses of the guide\):\n(.*?)^-- end of seams$", guide, re.M | re.S)
    assert block, "Guide.lua has no seam list"
    listed = set(re.findall(r"^--\s+(\w+)\s*$", block.group(1), re.M))
    used, wrappers, assigned, scanned = set(), [], [], []
    paths = [os.path.join(d, n) for d in (folder, os.path.join(ROOT, "FantasyGlassUI_Planner"), os.path.join(ROOT, "FantasyGlassUI_Gold"))
             if os.path.isdir(d) for n in sorted(os.listdir(d))]
    for path in paths:
        name = os.path.basename(path)
        if not (name.startswith(("Planner", "Gold")) and name.endswith(".lua")):
            continue
        scanned.append(name)
        text = open(path, encoding="utf-8").read()
        used |= set(re.findall(r"ns[.:](Guide\w+)", text)) | set(re.findall(r"ns\.(GUIDE_\w+)", text))
        wrappers += [f"{name}:{i}" for i, line in enumerate(text.splitlines(), 1) if "local original = ns[" in line]
        for i, line in enumerate(text.splitlines(), 1):
            if re.search(r"\bfunction ns[.:]Guide\w+", line) or re.search(r"\bns\.Guide\w+\s*=(?!=)", line):
                assigned.append(f"{name}:{i}: {line.strip()}")
    assert "Gold.lua" in scanned and "PlannerPath.lua" in scanned, scanned
    # The options folder's row kit (FantasyGlassUI_Options/Bars.lua) is loaded by the planner window itself (ruling C-1).
    bars = open(os.path.join(ROOT, "FantasyGlassUI_Options", "Bars.lua"), encoding="utf-8").read()
    used -= {n for n in used if re.search(r"^(?:function ns[.:]%s\b|ns\.%s\s*=)" % (n, n), bars, re.M)}
    missing = sorted(used - listed)
    assert not missing, f"used by the planner but not in the seam list: {missing}"
    codec = open(os.path.join(folder, "GuideCodec.lua"), encoding="utf-8").read()
    undefined = sorted(n for n in listed if not re.search(r"^(?:function ns[.:]%s\b|ns\.%s\s*=)" % (n, n), guide + "\n" + codec, re.M))
    assert not undefined, f"in the seam list but not defined in Guide.lua: {undefined}"
    assert not wrappers, f"a planner file wraps a guide function: {wrappers}"
    assert not assigned, f"a planner or gold file sets a guide function (only Guide.lua defines them): {assigned}"


def test_gold_recorders_in_main():
    """Gold's recorders (merchant prices, loot, gathering, recipes, the node fold and the job runner) are the main
    add-on's GoldRecorders.lua, moved there, not copied: no gold folder file defines them again (the folders plan, Task 5)."""
    names = ["GoldJob", "GoldYield", "GoldRunSlice", "GoldBusy", "GoldInFight", "GoldTickOn", "GoldItemValue", "GoldVendorNote",
             "GoldVendorBuy", "GoldMobNote", "GoldGatherSent", "GoldFoldNodes", "GoldRecipesRead"]
    defs = lambda text: {a or b for a, b in re.findall(r"^\s*(?:function ns[.:](\w+)|ns\.(\w+)\s*=(?!=))", text, re.M)}
    main = open(os.path.join(ROOT, "FantasyGlassUI", "GoldRecorders.lua"), encoding="utf-8").read()
    missing = sorted(set(names + ["GOLD_BUDGET_MS"]) - defs(main))
    assert not missing, f"not defined in GoldRecorders.lua: {missing}"
    events = ["PLAYER_REGEN_DISABLED", "MERCHANT_SHOW", "MERCHANT_UPDATE", "LOOT_OPENED", "LOOT_CLOSED", "UNIT_SPELLCAST_SUCCEEDED",
              "PLAYER_ENTERING_WORLD", "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE"]
    for ev in events:
        assert f'"{ev}"' in main, f"GoldRecorders.lua does not listen for {ev}"
    for f in folder_files("gold"):
        text = open(os.path.join(ROOT, FOLDER_KEYS["gold"], f), encoding="utf-8").read()
        again = sorted(set(names + ["GOLD_BUDGET_MS"]) & defs(text))
        assert not again, f"{FOLDER_KEYS['gold']}/{f} defines {again} too"
        heard = [ev for ev in events + ["PLAYER_REGEN_ENABLED"] if f'"{ev}"' in text]
        assert not heard, f"{FOLDER_KEYS['gold']}/{f} still listens for {heard}"


def test_theme_quality():
    """Every theme meets the quality bar (tests/theme_quality.py): readable words, a border you can see, a name of its own."""
    p = subprocess.run([sys.executable, os.path.join(TESTS, "theme_quality.py")], cwd=ROOT, capture_output=True, text=True, timeout=60)
    assert p.returncode == 0, p.stdout


def _needs(*modules):
    """(14.0) Skip cleanly when a module the picture tests draw with is not installed."""
    import importlib.util
    missing = [m for m in modules if importlib.util.find_spec(m) is None]
    if missing:
        pytest.skip("needs " + ", ".join(missing))


def test_theme_shots():
    """(14.0) Every theme drawn as a small window matches the picture kept in tests/theme_shots.json (tests/theme_shots.py)."""
    _needs("PIL")
    p = subprocess.run([sys.executable, os.path.join(TESTS, "theme_shots.py")], cwd=ROOT, capture_output=True, text=True, timeout=300)
    assert p.returncode == 0, p.stdout + p.stderr


def test_starcut_scales():
    """(14.0) The Starcut window cuts land on whole screen pixels at every interface scale (tests/starcut_scales.py)."""
    _needs("numpy", "PIL")
    import shutil
    if not (shutil.which("lua5.1") or shutil.which("lua")):
        pytest.skip("needs lua5.1")
    p = subprocess.run([sys.executable, os.path.join(TESTS, "starcut_scales.py")], cwd=ROOT, capture_output=True, text=True, timeout=600)
    assert p.returncode == 0, p.stdout + p.stderr


def test_art_blp():
    """(17.0) The art ships as BLP (tools/art_blp.py): every .blp decodes (our decoder and Pillow's) with its whole mip
    chain, and tests/fgui_dev/art17.lua: every picture the Lua names is there, named without an extension, once."""
    _needs("numpy", "PIL")
    p = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "art_blp.py"), "check"], cwd=ROOT, capture_output=True, text=True, timeout=300)
    assert p.returncode == 0, p.stdout + p.stderr
    import shutil
    lua = shutil.which("lua5.1") or shutil.which("lua")
    if lua:
        p = subprocess.run([lua, os.path.join("tests", "fgui_dev", "art17.lua")], cwd=ROOT, capture_output=True, text=True, timeout=120)
        assert p.returncode == 0, p.stdout + p.stderr
    # the packager ships every file of the core folders: no picture format may be left out of the zip
    pkg = open(os.path.join(ROOT, ".pkgmeta"), encoding="utf-8").read()
    ignored = re.search(r"(?m)^ignore:\n((?:[ \t]+[^\n]+\n)+)", pkg).group(1)
    assert "blp" not in ignored and "tga" not in ignored, ".pkgmeta must not ignore picture files"


def test_developer_regressions():
    """Run targeted development regressions alongside the original full audits."""
    p = subprocess.run([sys.executable, os.path.join(TESTS, "fgui_dev", "run.py")], cwd=ROOT, capture_output=True, text=True, timeout=120)
    assert p.returncode == 0, p.stdout + p.stderr


def test_guide_routes():
    """(14.5) Each race's built-in start guide, then its faction's 14-60, read end to end for every class (tests/fgui_dev/guide_routes_check.py)."""
    p = subprocess.run([sys.executable, os.path.join(TESTS, "fgui_dev", "guide_routes_check.py")], cwd=ROOT, capture_output=True, text=True, timeout=120)
    assert p.returncode == 0, p.stdout + p.stderr
