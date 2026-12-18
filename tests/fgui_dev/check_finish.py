"""Check website exchange validation and locale coverage for the completion interfaces."""
import importlib.util, json, pathlib, re, tempfile
ROOT=pathlib.Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('fg_market_build',ROOT/'site-src/pages/marketplace/catalog.py'); m=importlib.util.module_from_spec(spec); spec.loader.exec_module(m)   # (14.0: the Studio layouts page's checks)
for row in m.read_catalog(): assert m.valid_code(row['code'])
for code in ['FGN1;A;fade;0;700','FGN1;A;fade;500;2000','FGN1;L;x,fps,900,0,200,300','FGN1;L;x,fps,0,0,200,300;x,gold,0,0,200,300','FGN1;L;x,evil,0,0,200,300','return os.execute("bad")','a'*4097]: assert not m.valid_code(code),code
spec=importlib.util.spec_from_file_location('fg_market_page',ROOT/'site-src/pages/marketplace/body.py'); page=importlib.util.module_from_spec(spec); spec.loader.exec_module(page)
class Ctx:
    lang='en'; T=staticmethod(lambda s: s); F=staticmethod(lambda s,*a: s); esc=staticmethod(lambda s: __import__('html').escape(s, quote=True))
html=page.body(Ctx()); assert all(row['code'] in html for row in m.read_catalog())
with tempfile.TemporaryDirectory() as d:
    page.extra(d,{}); assert json.loads((pathlib.Path(d)/'marketplace/catalog.json').read_text())==m.read_catalog()
print('PASS website catalog and invalid-code fixtures')
import sys as _s; _s.path.insert(0,str(ROOT/'tools')); from locales_text import locales_text; text=locales_text(); langs=['deDE','frFR','esES','ruRU','ptBR','itIT','koKR','zhCN']
keys='Frame rate|Gold|Free bag slots|Session time|Invalid layout|Outside combat only|Unavailable|Invalid animation|Fantasy dashboard|Overlaps|Visual interface designer|Remove|Reset|Undo|Save|Saved|Dashboard|Theme animation studio|Animation preview|Duration|Opacity|None|Fade|Glow|Duration -|Duration +|Opacity -|Opacity +|Preview|World map overlays|Enable overlays|Deaths|Enemies|Competition|Discoveries|Bookmarks|Hazards|Resources|Combat session coach|No readable player statistics|Damage done|Healing done|Damage taken|Interrupts|Dispels|Enter a session ID|Sessions|Analyze|Readable native statistics|Missing data is not zero|Compare|Rate change between selected sessions|Context may differ|Invalid exchange code|Community marketplace|Preview before applying|Export layout|Export animation|Layout panels|Apply|Performance test|Start test|Stop test|Test running|Sample count|Average FPS|Minimum FPS|Elapsed seconds|Completed|Top abilities|No comparable data'.split('|')
for i,lang in enumerate(langs):
    original=text.split('ns.locales.'+lang+' = {',1)[1].split('\n}',1)[0]
    added=text.split('local L = ns.locales.'+lang+'\n',1)[1].split('\nend',1)[0]
    for k in keys: assert '['+json.dumps(k)+']' in original+added,(lang,k)
print(f'PASS {len(keys)} completion-interface labels × {len(langs)} locales (presence, not native review)')

# Consolidation labels, validated independently of the earlier completion block.
consolidation_keys = ['Extensions', 'All tools', 'Favorites', 'Recently used', 'More tools', 'Right-click to toggle favorite', 'Gameplay overview', 'Character progression', 'Compare profiles', 'Group overview', 'Gameplay history', 'Guide revisions', 'Guide revision', 'Guide validation', 'No structural warnings', 'Invalid guide', 'No guide steps', 'Guide too large to validate', 'Invalid guide step', 'Turn-in before recorded acceptance', 'Preference saved', 'Invalid input', 'Local data export', 'Estimated inventory value', 'Unpriced units', 'Manual ledger cash flow', 'Open Tools in settings. Right-click a tool to save a favorite; find it again on Home.', 'Daily snapshots; unavailable values are not zero.', 'Choose a profile to compare with the current profile.', 'Local structure only; server quest prerequisites are not verified.', 'Current readable roster only; no new social history is stored.', 'Click to copy a revision. No live guide is overwritten.']
for lang in langs:
    block = "\n".join(re.findall(r"local L\s*=\s*ns\.locales\."+lang+r"\n(.*?)\nend", text, re.S))   # (every block of this language, not only the last)
    for k in consolidation_keys: assert "["+json.dumps(k,ensure_ascii=False)+"]" in block, (lang,k)
print(f"PASS {len(consolidation_keys)} consolidation strings × {len(langs)} locales (presence, not native review)")

# Final hardening labels (presence, not native linguistic or visual validation).
final_keys = ['Support report', 'Client build', 'Active jobs', 'Event subscriptions', 'Observed events', 'Callback error groups', 'Pooled rows', 'Copy sanitized report', 'Aggregate diagnostics only. Review before sharing.', 'Character progression summary', 'Rested experience', 'Gold change (copper)', 'Archived week', 'Preview history compaction', 'Apply compaction', 'Daily records to summarize', 'Daily records retained', 'Undo last compaction', 'Only the selected character; one undo record is kept.', 'Observed daily snapshots only.', 'Quest prerequisite hints', 'Possible missing prerequisite', 'Alternative quests', 'Quest prerequisite data unavailable', 'Existing tool windows', 'Open a tool first. Only addon-owned list windows can be edited.', 'Click to edit window', 'Right-click to preview fade', 'Redo', 'Fantasy Rule Studio — alerts only', 'Rule ID', 'Source: bags / fps / gold', 'Operator: lt / le / gt / ge / eq', 'Threshold', 'Cooldown seconds', 'Alert message', 'Rules require explicit enablement.', 'Save rule', 'Rule saved. Enable via /fgui fg15 enable rules.']
for lang in langs:
    block = "\n".join(re.findall(r"local L\s*=\s*ns\.locales\."+lang+r"\n(.*?)\nend", text, re.S))   # (every block of this language, not only the last)
    for k in final_keys: assert "["+json.dumps(k,ensure_ascii=False)+"]" in block,(lang,k)
print(f"PASS {len(final_keys)} final hardening labels × {len(langs)} locales")

# Every registry-owned help label must be translated; command syntax itself remains stable.
registry=(ROOT/'FantasyGlassUI/CommandRegistry.lua').read_text()
command_keys=set(re.findall(r"""^(?:add|route)\(["'][^"']+["'],\s*(?:["'][^"']+["']|nil),\s*["']([^"']+)["']""",registry,re.M))
command_keys.update(['Click to prepare; right-click to toggle favorite','Available','Unavailable','No matching commands','Command directory','Command inspector','Read-only diagnostics','Outside combat only','Invalid input','Preference saved','Legacy command'])
for lang in langs:
    original=text.split('ns.locales.'+lang+' = {',1)[1].split('\n}',1)[0]
    added='\n'.join(re.findall(r'local L\s*=\s*ns\.locales\.'+lang+r'\n(.*?)\nend',text,re.S))
    for k in command_keys: assert '['+json.dumps(k,ensure_ascii=False)+']' in original+added,(lang,k)
print(f'PASS {len(command_keys)} command labels × {len(langs)} locales (presence only)')
