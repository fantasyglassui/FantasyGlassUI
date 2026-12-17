"""Static architectural inventory; lexical candidates are not necessarily defects."""
import collections, json, re
from pathlib import Path
root = Path(__file__).resolve().parents[2]
folders = ('FantasyGlassUI','FantasyGlassUI_Options','FantasyGlassUI_Locales','FantasyGlassUI_Planner','FantasyGlassUI_Gold','FantasyGlassUI_Analytics','FantasyGlassUI_Workbench')
def main():
    decls, commands, events = (collections.defaultdict(list) for _ in range(3))
    files = []
    for folder in folders:
        toc = root / folder / (folder+'.toc')
        for line in toc.read_text(encoding='utf-8-sig').splitlines():
            line=line.strip().replace('\\','/')
            if not line.endswith('.lua') or line.startswith('#'): continue
            p=root/folder/line; files.append(str(p.relative_to(root)))
            for n,s in enumerate(p.read_text(encoding='utf-8-sig').splitlines(),1):
                if s.lstrip().startswith('--'): continue
                loc=f'{p.relative_to(root)}:{n}'
                for m in re.finditer(r'\bfunction\s+(ns[.:][A-Za-z_]\w*)\s*\(',s): decls[m[1].replace(':','.')].append(loc)
                for m in re.finditer(r'\b(?:A|API)\.RegisterCommand\([\'"]([a-zA-Z0-9]+)[\'"]',s): commands[m[1]].append(loc)
                for m in re.finditer(r'\bRegister(?:Unit)?Event\([\'"]([A-Z0-9_]+)[\'"]',s): events[m[1]].append(loc)
    order=(root/'FantasyGlassUI/FantasyGlassUI.toc').read_text().splitlines()
    final_deps=['API.lua','NextRuntime.lua','NextEconomy.lua','RoadmapCore.lua','IntegrationData.lua','IntegrationServices.lua']
    assert all(order.index(x)<order.index('FinalIntegration.lua') for x in final_deps)
    assert order.index('NextEconomy.lua')<order.index('RoadmapCore.lua')
    assert all(order.index(x)<order.index('CommandRegistry.lua') for x in ['Core.lua','ToolRegistry.lua','API.lua','NextRuntime.lua','NextAPI.lua','FinalIntegration.lua'])
    report={'scope':'lexical inventory of TOC-listed Lua; excludes dynamic definitions and cannot establish runtime behavior', 'files':len(files),'unique_namespace_declarations':len(decls),'literal_API_commands':len(commands),'repeated_namespace_declarations':{k:v for k,v in decls.items() if len(v)>1},'repeated_literal_API_commands':{k:v for k,v in commands.items() if len(v)>1},'repeated_literal_event_registrations':{k:v for k,v in events.items() if len(v)>1},'final_dependency_order':'pass'}
    print(json.dumps(report,indent=2))
    assert not report['repeated_literal_API_commands'], 'duplicate literal API commands; review before release'
if __name__=='__main__':main()
