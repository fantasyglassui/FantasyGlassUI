"""Read-only structural inventory. Literal declarations are candidates, not proof of dead code."""
import collections, json, pathlib, re, sys
root=pathlib.Path(__file__).resolve().parents[2]
components=sorted(p for p in root.glob('FantasyGlassUI*') if p.is_dir() and list(p.glob('*.toc')))
errors=[]; manifests={}; files=[]; definitions=collections.defaultdict(list)
for folder in components:
    for toc in sorted(folder.glob('*.toc')):
        entries=[]
        for line in toc.read_text(encoding='utf-8-sig').splitlines():
            line=line.strip()
            if not line or line.startswith('#'): continue
            if line.endswith(('.lua','.xml')):
                rel=line.replace('\\','/'); entries.append(rel)
                if not (folder/rel).is_file(): errors.append(f'{toc.name}: missing {rel}')
        for entry,n in collections.Counter(entries).items():
            if n>1: errors.append(f'{toc.name}: repeated {entry}')
        manifests[toc.relative_to(root).as_posix()]=entries
    for p in sorted(folder.rglob('*.lua')):
        rel=p.relative_to(root).as_posix(); lines=p.read_text(encoding='utf-8-sig').splitlines(); files.append({'file':rel,'lines':len(lines)})
        for i,line in enumerate(lines,1):
            match=re.match(r'^function\s+ns[.:]([A-Za-z_]\w*)\s*\(',line)
            if match: definitions[match.group(1)].append(f'{rel}:{i}')
core=manifests.get('FantasyGlassUI/FantasyGlassUI.toc',[])
contracts=[('ThemeLooks.lua','ThemePalette.lua'),('ThemePalette.lua','LightPanels.lua'),('ThemeLooks.lua','LightPanels.lua'),('WindowKeys.lua','NextRuntime.lua'),('ThemeLooks.lua','ThemeCharacter.lua'),('ThemeLooks.lua','ThemeEditor.lua'),('ThemeCharacter.lua','ThemeAccentRoles.lua'),('CallbackGuards.lua','SharedTimers.lua'),('NextRuntime.lua','IntegrationData.lua'),('IntegrationData.lua','IntegrationServices.lua'),('IntegrationData.lua','FinalIntegration.lua'),('ToolRegistry.lua','CommandRegistry.lua'),('SpeechNotes.lua','BubbleNotesExtra.lua'),('ThemeRules.lua','ThemeReason.lua'),('SharedTimers.lua','SpeechNotes.lua'),('ClientValues.lua','Core.lua'),('Core.lua','RaidFrames.lua'),('ThemeLooks.lua','AccessMore145.lua'),('CallbackGuards.lua','SafetyNet.lua'),('IntegrationData.lua','PerfMore145.lua')]
contracts += [('ClientValues.lua','Skin.lua'),('CallbackGuards.lua','Skin.lua'),('Lists.lua','AuctionPost.lua'),('Lists.lua','EconomyMarket.lua'),('Lists.lua','ChatMore.lua')]
contracts += [('ClientValues.lua', name) for name in ('ActionBars.lua','BarEngine.lua','UnitFrames.lua','RaidFrames.lua','Nameplates.lua')]
contracts += [('SharedTimers.lua', n) for n in ('BagWindow.lua','BagShopMail.lua')]
contracts += [('ClientValues.lua', n) for n in ('Character.lua','Extras.lua','GameWindows.lua','Companion.lua')]
contracts += [('SharedTimers.lua', n) for n in ('Mail.lua','ThreatMeter.lua','GroupLoot.lua','Reminders.lua','Journey.lua')]
contracts += [('ClientValues.lua','Lists.lua'),('CallbackGuards.lua','SelfTest.lua')]
contracts += [('ClientValues.lua', n) for n in ('SpeechNotes.lua','ChatBubbles.lua','BubbleNotesExtra.lua','GoldRecorders.lua')]
contracts += [('Core.lua','ThemeEditor.lua'),('PlannerRecorders.lua','Route2Main.lua')]
for name in ('FantasyGlassUI_Gold','FantasyGlassUI_Planner','FantasyGlassUI_Analytics','FantasyGlassUI_Workbench'):
    toc=root/name/(name+'.toc')
    if not re.search(r'^## RequiredDeps:\s*FantasyGlassUI\s*$',toc.read_text(),re.M): errors.append(f'{name}: shared providers require the core addon')
for first,second in contracts:
    if first not in core or second not in core or core.index(first)>=core.index(second): errors.append(f'load order: {first} must precede {second}')
for name in ('DispelLetter','ScreenKey'):
    if len(definitions[name]) != 1: errors.append(f'expected exactly one {name} definition')
result={'components':len(components),'lua_files':len(files),'lua_lines':sum(x['lines'] for x in files),'toc_manifests':len(manifests),'checked_load_order_contracts':contracts,'largest_modules':sorted(files,key=lambda v:-v['lines'])[:20],'repeated_literal_namespace_declarations':{k:v for k,v in sorted(definitions.items()) if len(v)>1},'errors':errors,'scope':'Static inventory: ignores dynamic definitions, indirect call graphs, and semantic duplication.'}
print(json.dumps(result,indent=2));sys.exit(bool(errors))
