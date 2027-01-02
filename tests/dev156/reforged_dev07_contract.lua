-- Real source functions, mocked WoW frame methods. Run from development root.
local n=0
local function test(name,fn) fn();n=n+1;print('PASS DEV07: '..name) end
local function read(path)local f=assert(io.open(path,'rb'));local s=f:read('*a');f:close();return s end
local function loadmod(name,ns)_G.FantasyGlassUI=ns;ns.FolderFileDone=ns.FolderFileDone or function()end;return assert(loadfile('FantasyGlassUI/'..name..'.lua'))('FantasyGlassUI',ns) end   -- (17.0: a file of the extras folder reads the core's global)
strlower=string.lower;format=string.format
local function fixture()
 local ns={db={},root={},IsSecret=function()return false end,Tr=function(_,s)return s end,Print=function(self,s)self.msg=s end}
 local function noop()end
 local methods={}
 local function obj()
  return setmetatable({shown=true,width=736,height=20,textValue='',scripts={}}, {__index=methods})
 end
 for _,k in ipairs({'SetPoint','ClearAllPoints','SetAllPoints','SetBackdrop','SetFrameLevel','SetTexture','SetJustifyH','SetJustifyV','SetWordWrap','SetAlpha','RegisterEvent','RegisterForClicks'})do methods[k]=noop end
 function methods:CreateTexture()return obj()end
 function methods:CreateFontString()return obj()end
 function methods:SetScript(k,v)self.scripts[k]=v end
 function methods:HookScript(k,v)self.scripts[k]=v end
 function methods:GetScript(k)return self.scripts[k] end
 function methods:SetHeight(h)self.height=h end
 function methods:SetWidth(w)self.width=w end
 function methods:SetSize(w,h)self.width=w;self.height=h end
 function methods:GetWidth()return self.width end
 function methods:GetHeight()return self.height end
 function methods:GetFrameLevel()return 1 end
 function methods:SetText(t)self.textValue=t end
 function methods:GetText()return self.textValue end
 function methods:GetStringWidth()return #self.textValue*6 end
 function methods:GetStringHeight()return 15 end
 function methods:Hide()self.shown=false end
 function methods:Show()self.shown=true end
 function methods:SetShown(v)self.shown=v end
 function methods:IsShown()return self.shown end
 function methods:SetChecked(v)self.checked=v end
 function methods:SetValue(v)self.value=v end
 function methods:GetValue()return self.value end
 function methods:GetTop()return 100 end
 function CreateFrame()return obj()end
 ns.optUI={Tip=noop};ns.settingRows={size={kind='slider',label='Text size',desc='Magnification',min=1,max=10,step=1}}
 ns.featureLabels={damageMeter='Damage meter',threatMeter='Threat meter',hidden='Hidden pack feature'}
 ns.featureDesc={damageMeter='Damage dealt',threatMeter='Aggro percentage'}
 ns.featureInstant={};ns.simpleFeatures={damageMeter=true,threatMeter=true}
 local cat={title='Combat',desc='Combat'}
 local sec={id='meters',category=cat,title='Meters',rows={'damageMeter','threatMeter','size','hidden'},foldAt=1}
 cat.sections={sec};ns.settingsCategories={cat}
 ns.FeatureHidden=function(_,k)return k=='hidden'end
 ns.SettingsSimple=function()return false end;ns.ReforgedFocusedFeature=function()return true end
 ns.SettingsCondition=function()return true end;ns.SectionIsNew=function()return false end;ns.SeeSection=noop;ns.KeysOn=function()return false end
 ns.Font=noop;ns.Paint=noop;ns.CanRound=function()return false end
 ns.db.damageMeter=true
 local skin=read('FantasyGlassUI/MoveMode.lua');local i=assert(skin:find('ns.optionIndex = {}',1,true));local j=assert(skin:find('-- The clock',i,true))
 assert(load(skin:sub(i,j-1),'search','t',setmetatable({ns=ns},{__index=_G})))()
 function ns:CreateButton(parent,label) local b=obj();b.text=obj();b.text:SetText(label);self:IndexOption(label,b);return b end
 function ns:CreateCheckbox(parent,label,checked)local b=obj();b.label=obj();b:SetChecked(checked);self:IndexOption(label,b);return b end
 function ns:CreateSlider(parent,label,_,_,_,value)local b=obj();b.slider=obj();b:SetValue(value);self:IndexOption(label,b);return b end
 _G.FantasyGlassUI=ns
 assert(loadfile('FantasyGlassUI_Options/FeaturesPage.lua'))()
 local page=obj();page.area={SetContentHeight=noop,ScrollTo=noop}
 ns.optUI.BuildSections(page)
 return ns,page,sec
end
test('settings construction allocates no setting rows; search finds unloaded controls and excludes absent pack',function()
 local ns,p=fixture();assert(next(p.rows)==nil)
 local r=ns:SearchOptions('aggro',10);assert(#r==1 and r[1].frame.deferredSetting and r[1].frame.key=='threatMeter')
 assert(#ns:SearchOptions('hidden pack',10)==0);assert(next(p.rows)==nil)
end)
test('section builds only visible rows, expands fold and reuses existing widgets',function()
 local ns,p,sec=fixture();p.Show(sec);assert(p.rows.damageMeter and not p.rows.threatMeter and not p.rows.size and not p.rows.hidden)
 local dm=p.rows.damageMeter;assert(ns.optUI.UnfoldFor(sec,ns:SearchOptions('threat meter')[1].frame))
 p.Show(sec);assert(p.rows.damageMeter==dm and p.rows.threatMeter and p.rows.size and not p.rows.hidden)
 assert(#ns.optionIndex==4);p.Show(sec);assert(p.rows.damageMeter==dm)
 p.filter='off';p.Show(sec);assert(not dm:IsShown() and p.rows.threatMeter:IsShown())
end)
test('history helpers not in Core, live death replay and class tips remain; Analytics returns original functions',function()
 local ns={db={},IsSecret=function()return false end,NewModule=function()end,Guard=function(_,_,f)return f end,Trim=function(s)return s end}
 loadmod('CombatReview15',ns);loadmod('CombatSecF155',ns)
 assert(ns.ShowDeathReplay and ns.ClassTipsFor and ns.CombatKnownByName)
 assert(not ns.ShowFightLog and not ns.FightDetailsAttach and not ns.DummyCommand)
 _G.FantasyGlassUI=ns;assert(loadfile('FantasyGlassUI_Analytics/FightHistory.lua'))();assert(loadfile('FantasyGlassUI_Analytics/FightDetails.lua'))()
 assert(ns.ShowFightLog and ns.FightDetailsAttach and ns.DummyCommand)
 assert(ns.DummySeconds('60')==60 and ns.FightKicks(5,3)==3)
 local rec=ns.DummyResult({at=1,length=40,damageTotal=2000},60);assert(rec.dps==50)
end)
test('meter manifest and visibility schedule retained; compact list excludes player',function()
 local toc=read('FantasyGlassUI/FantasyGlassUI.toc');assert(toc:find('DamageMeter.lua',1,true) and toc:find('ThreatMeter.lua',1,true))
 local s=read('FantasyGlassUI/DamageMeter.lua');local _,count=s:gsub('ns:VisibleEvery%(panel, 1, "Damage meter"','');assert(count==2)
 local ns={NewModule=function()end};loadmod('ThreatMeter',ns);local result=ns.ThreatCompactList({{unit='player'},{unit='party1'},{unit='party2'},{unit='party3'},{unit='party4'}});assert(#result==3 and result[1].unit=='party1')
end)
test('command directory hides absent Analytics and each command appears only once',function()
 local ns={root={commandPreferences={schema=1,track=true,favorites={['market history']=true},recent={'market history','fishing'}}},api={RegisterToolWindow=function()end},helpLines={{'/fgui fights','Fight history'},{'/fgui dummy [seconds]','Dummy run'}},toolCommands={fights=function()end,dummy=function()end},nextRuntime={string=function(v)return type(v)=='string' and v or nil end,readable=function()return true end,number=function(v)return type(v)=='number' end,inCombat=function()return false end},ReforgedFeatureAvailable=function(self)return self.ready end}
 loadmod('CommandRegistry',ns);local C=ns.commandRegistry
 assert(#C.directory('fights')==0 and not C.prepare('fights'));ns.ready=true;assert(#C.directory('fights')==1)
 local seen={};for _,line in ipairs(C.sections(''))do if line.entry then local p=line.entry.path;assert(not seen[p],p);seen[p]=true end end
 assert(seen['market history'] and seen.fishing and seen.fights)
end)
test('manually hiding threat meter unregisters five listeners, showing it restores them',function()
 local ns,p=fixture()
 local mods={};ns.NewModule=function(_,key,fn)mods[key]=fn end
 local themeHooks={};ns.OnTheme=function(_,fn)themeHooks[#themeHooks+1]=fn end
 ns.NewText=function()return CreateFrame()end;ns.NewStatusBar=function()return CreateFrame()end
 ns.StarcutStyleBar=function()end;ns.StarcutInset=function(_,n)return n end;ns.RegisterMovable=function()return {}end;ns.RegisterPreview=function()end
 ns.VisibleEvery=function()end;ns.ThreatOnTarget=function()return nil end;ns.ThreatIsTank=function()return false end;ns.Print=function()end;ns.Guard=function(_,_,fn)return fn end
 local make=CreateFrame
 CreateFrame=function() local f=make();f.events={};f.RegisterEvent=function(self,e)self.events[e]=true end;f.UnregisterEvent=function(self,e)self.events[e]=nil end;f.SetMinMaxValues=function()end;return f end
 loadmod('ThreatMeter',ns);mods.threatMeter();assert(#themeHooks==1);themeHooks[1]()
 local ev=ns.threatMeterTest.events
 local function count()local c=0;for _ in pairs(ev.events)do c=c+1 end;return c end
 assert(count()==5);ns:ToggleThreatMeter();assert(count()==0 and ns.db.threatHidden);ns:ToggleThreatMeter();assert(count()==5 and not ns.db.threatHidden)
end)
print(n..' DEV07 contracts passed')
