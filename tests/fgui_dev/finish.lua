local ns={root={},db={},api={},toolCommands={},PrintRaw=function() end}; local now,combat=100,false
function GetTime() return now end; function time() return 1700000000+now end; function InCombatLockdown() return combat end; function GetFramerate() return 60 end; function GetMoney() return 12345 end
function debugprofilestop() return os.clock()*1000 end
C_Container={GetContainerNumFreeSlots=function() return 4 end, GetContainerNumSlots=function() return 1 end, GetContainerItemInfo=function(bag) return {itemID=1,stackCount=bag+1} end}
local SECRET={}; function issecretvalue(v) return v==SECRET end
local frames={}; local Methods={}
function Methods:SetScript(k,v) self.scripts[k]=v end; function Methods:RegisterEvent(k) self.events[k]=true end; function Methods:UnregisterEvent(k) self.events[k]=nil end
function Methods:SetSize(w,h) self.w=w; self.h=h end; function Methods:GetWidth() return self.w end; function Methods:GetHeight() return self.h end
function Methods:SetPoint(_,parent,_,x,y) if type(parent)=='table' then self.left=parent:GetLeft()+(x or 0); self.top=parent:GetTop()+(y or 0) end end
function Methods:GetLeft() return self.left or 0 end; function Methods:GetTop() return self.top or 0 end
function Methods:SetText(t) self.text=t; if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end end; function Methods:GetText() return self.text or '' end
function Methods:Hide() local was=self.shown; self.shown=false; if was and self.scripts.OnHide then self.scripts.OnHide(self) end end; function Methods:Show() self.shown=true end; function Methods:IsShown() return self.shown end
function Methods:CreateFontString() return CreateFrame('FontString',nil,self) end; function Methods:CreateTexture() return CreateFrame('Texture',nil,self) end
function Methods:CreateAnimationGroup() return CreateFrame('AnimationGroup',nil,self) end; function Methods:CreateAnimation() return CreateFrame('Animation',nil,self) end
function Methods:Play() self.playing=true end; function Methods:Stop() self.playing=false end; function Methods:IsPlaying() return self.playing==true end
function Methods:GetChecked() return self.checked end; function Methods:SetChecked(v) self.checked=v end; function Methods:IsForbidden() return false end; function Methods:IsProtected() return false end
for _,k in ipairs({'SetAlpha','SetClampedToScreen','SetFrameStrata','SetAutoFocus','SetNumeric','SetMaxLetters','SetWordWrap','SetJustifyH','SetJustifyV','SetColorTexture','ClearAllPoints','SetMovable','EnableMouse','RegisterForDrag','StartMoving','StopMovingOrSizing','SetResizable','SetResizeBounds','StartSizing','SetNormalTexture','SetClipsChildren','SetOrder','SetSmoothing','SetFromAlpha','SetToAlpha','SetDuration','SetLooping','HighlightText','SetFocus'}) do Methods[k]=function()end end
function CreateFrame(kind,_,parent) local f=setmetatable({kind=kind,parent=parent,scripts={},events={},shown=true,w=100,h=100},{__index=Methods}); frames[#frames+1]=f; return f end
UIParent=CreateFrame('Frame'); UIParent:SetSize(1920,1080)
local A=ns.api; function A.RegisterCommand(k,v) assert(not ns.toolCommands[k]); ns.toolCommands[k]=v end; function A.RegisterToolWindow() end; function A.RegisterInfoPiece() end; function A.Style() end; function A.StyleText() end; function A.Toast() end
local function load(n) assert(loadfile('FantasyGlassUI/'..n..'.lua'))('FantasyGlassUI',ns) end
for _,n in ipairs({'NextRuntime','NextGathering','NextEconomy','NextAPI','RoadmapCore','RoadmapWorld','RoadmapGather','RoadmapCombat','RoadmapPlanner','RoadmapUI','FantasySentinel','FantasyRuleStudio','FantasyWorldAtlas','FantasyCombatCoach','FantasyInventory','FantasyIntelligence','FantasyNexus','FantasyUIStudio','StudioWorkbench','AtlasOverlay','FinishBenchmark'}) do load(n) end
-- (15.6) The market, coach sessions and exchange code are in the optional Workbench pack, which the game loads after
-- the whole core: its files find the core's namespace as the global FantasyGlassUI and get the pack's own `...`.
_G.FantasyGlassUI=ns
for _,n in ipairs({'RoadmapMarket','FantasyMarketIntelligence','CoachSessions','NexusExchange'}) do assert(loadfile('FantasyGlassUI_Workbench/'..n..'.lua'))('FantasyGlassUI_Workbench',{}) end
local S,R,H=ns.fantasy15,ns.nextRuntime,ns.roadmap
local n=0; local function test(name,fn) fn(); n=n+1; print('PASS '..name) end
local function click(text) for i=#frames,1,-1 do local f=frames[i]; if f.kind=='Button' and f.text==text and f.scripts.OnClick then f.scripts.OnClick(f); return f end end; error('no button '..text) end
test('designer save undo and invalid data',function() local W=S.workbench; local a=W.default(); assert(W.save(a)); a[1].x=.1; assert(W.save(a)); assert(W.load()[1].x==.1); assert(W.undo()); assert(W.load()[1].x==.04); a[1].w=2; assert(not W.save(a)); combat=true; assert(not W.save(W.default())); combat=false end)
test('designer creates real panel widgets in mock and saves',function() assert(S.workbench.show()); click('Gold'); click('Save'); assert(#S.workbench.load()==3); assert(S.workbench.dashboard()); assert(S.workbench.showAnimation()); click('Fade'); click('Save'); assert(S.workbench.animation().mode=='fade') end)
test('reduced motion and combat suppress animation',function() ns.db.reduceMotion=true; now=now+1; R.tick(); assert(S.workbench.showAnimation()); for _,f in ipairs(frames) do if f.kind=='AnimationGroup' then assert(not f.playing) end end; combat=true; assert(not S.workbench.show()); combat=false; ns.db.reduceMotion=false end)
test('exchange roundtrip and strict parsing',function() local X,W=S.exchange,S.workbench; local code=assert(X.encode('layout',W.default())); local v=assert(X.decode(code)); assert(v.data[1].id=='fps'); assert(X.apply(code)); assert(X.decode('FGN1;A;fade;1000;700').data.duration==1); for _,x in ipairs({'FGN1;A;fade;0;700','FGN1;A;fade;500;2000','FGN1;L;x,fps,900,0,200,300','FGN1;L;x,fps,0,0,200,300;x,gold,0,0,200,300','FGN1;L;x,evil,0,0,200,300','return os.execute("bad")',string.rep('a',4097)}) do assert(not X.decode(x),x) end; combat=true; assert(not X.apply(code)); combat=false; X.show() end)
test('map points filter and cap',function() local O=S.overlay; assert(S.atlas.observe('death',7,.2,.3,'Death')); assert(S.atlas.observe('bookmark',8,.2,.3,'Mark')); assert(#O.points(7,{death=true})==1); assert(#O.points(7,{bookmark=true})==0); for i=1,220 do assert(S.atlas.observe('death',7,.3,.4,'Death')) end; assert(#O.points(7,{death=true})==200) end)
test('map overlay renders and disables',function() local canvas=CreateFrame('Frame'); canvas:SetSize(500,500); WorldMapFrame=CreateFrame('Frame'); WorldMapFrame.GetCanvas=function() return canvas end; WorldMapFrame.GetMapID=function() return 7 end; assert(S.overlay.enable(true)); local count=0; for _,f in ipairs(frames) do if f.kind=='Texture' and f.parent==canvas and f.shown then count=count+1 end end; assert(count==200); assert(S.overlay.enable(false)); for _,f in ipairs(frames) do if f.kind=='Texture' and f.parent==canvas then assert(not f.shown) end end; S.overlay.show() end)
test('native combat session refuses secrets and other players',function() Enum={DamageMeterType={DamageDone=1,HealingDone=2}}; C_DamageMeter={GetAvailableCombatSessions=function() return {{id=9},{id=10},{id=SECRET}} end,GetCombatSessionFromID=function(id,typ) if id==10 then return {combatSources={{isLocalPlayer=true,totalAmount=SECRET}}} end; if typ==2 then return {combatSources={{isLocalPlayer=SECRET,totalAmount=80}}} end; return {durationSeconds=10,combatSources={{isLocalPlayer=false,totalAmount=999},{isLocalPlayer=true,totalAmount=100,sourceGUID='local',sourceCreatureID=0}}} end,GetCombatSessionSourceFromID=function() return {combatSpells={{spellID=12,totalAmount=70},{spellID=13,totalAmount=SECRET}}} end}; local C=S.sessions; assert(#C.available()==2); local r=assert(C.capture(9)); assert(r.metrics.damage.total==100 and r.metrics.damage.rate==10 and r.metrics.healing==nil and #r.abilities.damage==1); assert(not C.capture(10)); assert(not C.capture(88)); assert(C.compare(r,r).damage==0); C.show() end)
test('benchmark measures samples and rejects combat start',function() local B=S.benchmark; combat=true; assert(not B.start(5)); combat=false; assert(B.start(5)); for i=1,5 do now=now+1; R.tick() end; local v=assert(B.result()); assert(v.samples==5 and v.averageFPS==60 and v.minimumFPS==60); B.show() end)
test('Forever container API and safe missing API behavior',function()
    assert(S.inventory.scan()); assert(S.inventory.summary().free==20)
    local snapshot=S.store('inventory'); assert(snapshot[#snapshot].items[1].qty==15)
    local supported=C_Container; C_Container=nil
    assert(not S.inventory.scan()); assert(S.flag('rules',true))
    assert(S.rules.save('bagscheck',{source='bags',op='lt',threshold=100,message='Bag warning',cooldown=5})); assert(S.rules.evaluate(now)==0)
    assert(S.workbench.dashboard()); S.rules.remove('bagscheck'); C_Container=supported
    assert(S.rules.save('bagscheck',{source='bags',op='lt',threshold=100,message='Bag warning',cooldown=5})); assert(S.rules.evaluate(now)==1); S.rules.remove('bagscheck')
end)
-- The mock deliberately models denial instead of silently accepting protected calls.
local function fire(ev,...) for _,f in ipairs(frames) do if f.events[ev] and f.scripts.OnEvent then f.scripts.OnEvent(f,ev,...) end end end
test('protected, forbidden and unknown frame states fail closed',function()
    local f=CreateFrame('Frame'); assert(R.frameWritable(f)); combat=true; assert(not R.frameWritable(f)); assert(R.frameWritable(f,true)); combat=false
    f.IsProtected=function() return true end; assert(not R.frameWritable(f) and not R.frameWritable(f,true))
    f.IsForbidden=function() return true end; f.IsProtected=function() error('must not probe forbidden frame') end; assert(not R.frameWritable(f,true))
    f.IsForbidden=function() return SECRET end; assert(not R.frameWritable(f,true))
    f.IsForbidden=function() return false end; f.IsProtected=function() return nil end; assert(not R.frameWritable(f,true))
end)
test('drag stop during lockdown never relayouts and never touches protected frame',function()
    assert(S.workbench.show()); local row
    for _,f in ipairs(frames) do if f.scripts.OnDragStop and f.scripts.OnMouseDown then row=f; break end end; assert(row)
    local oldPoint,oldSize,oldStop=row.SetPoint,row.SetSize,row.StopMovingOrSizing
    local stopped=0; row.SetPoint=function() error('layout attempted during combat') end; row.SetSize=row.SetPoint
    row.StopMovingOrSizing=function() stopped=stopped+1 end
    combat=true; row.scripts.OnDragStop(row); assert(stopped==1)
    row.IsProtected=function() return true end; row.scripts.OnDragStop(row); assert(stopped==1)
    fire('PLAYER_REGEN_DISABLED'); combat=false
    row.IsProtected=nil; row.SetPoint=oldPoint; row.SetSize=oldSize; row.StopMovingOrSizing=oldStop
end)
test('map pins freeze in combat and refresh only after protection clears',function()
    local canvas=WorldMapFrame:GetCanvas(); assert(S.overlay.enable(true)); local pin
    for _,f in ipairs(frames) do if f.kind=='Texture' and f.parent==canvas and f.shown then pin=f; break end end; assert(pin)
    local oldHide,oldShow,oldPoint=pin.Hide,pin.Show,pin.SetPoint
    local writes=0; local function forbidden() writes=writes+1; error('map mutation while locked') end
    pin.Hide=forbidden; pin.Show=forbidden; pin.SetPoint=forbidden
    combat=true; fire('PLAYER_REGEN_DISABLED'); S.overlay.refresh(true); assert(not S.overlay.enable(false)); combat=false
    canvas.IsProtected=function() return true end; S.overlay.refresh(true); canvas.IsProtected=nil
    WorldMapFrame.IsForbidden=function() return true end; S.overlay.refresh(true); WorldMapFrame.IsForbidden=nil; assert(writes==0)
    pin.Hide=oldHide; pin.Show=oldShow; pin.SetPoint=oldPoint
    fire('PLAYER_REGEN_ENABLED'); assert(S.overlay.enable(false)); assert(not pin.shown)
end)
test('restricted native meter containers are unavailable, not zero',function()
    local original=C_DamageMeter.GetAvailableCombatSessions; local opaque=setmetatable({}, {__index=function() error('opaque read') end,__len=function() error('opaque length') end})
    issecrettable=function(v) return rawequal(v,opaque) end
    C_DamageMeter.GetAvailableCombatSessions=function() return opaque end
    assert(#S.sessions.available()==0 and not S.sessions.capture(9)); assert(not R.copy(opaque)); assert(not R.field(opaque,'id'))
    C_DamageMeter.GetAvailableCombatSessions=original; issecrettable=nil
end)
test('restricted bag values leave the previous snapshot intact',function()
    local before=#S.store('inventory'); local original=C_Container.GetContainerItemInfo
    C_Container.GetContainerItemInfo=function() return SECRET end; assert(not S.inventory.scan()); assert(#S.store('inventory')==before)
    C_Container.GetContainerItemInfo=function() return {itemID=1,stackCount=SECRET} end; assert(not S.inventory.scan()); assert(#S.store('inventory')==before)
    C_Container.GetContainerItemInfo=original
end)
test('unknown combat state and hidden booleans deny actions',function()
    local original=InCombatLockdown; for _,fn in ipairs({function() return nil end,function() return SECRET end,function() error('locked') end}) do InCombatLockdown=fn; assert(R.inCombat()); assert(not S.workbench.show()); assert(not S.sessions.capture(9)) end
    InCombatLockdown=original; assert(not R.inCombat()); assert(R.boolean(SECRET)==nil and R.boolean(false)==false)
end)
test('read-only taint status preserves original globals and unknown results',function()
    local original=issecurevariable; local map=WorldMapFrame
    issecurevariable=function(name) if name=='UIParent' then return true elseif name=='WorldMapFrame' then return false else return SECRET end end
    local v=R.taintStatus(); assert(v.UIParent=='secure' and v.WorldMapFrame=='insecure' and v.CreateFrame=='unavailable' and WorldMapFrame==map)
    issecurevariable=original
end)
test('repeated dashboard open close reuses frames and cancels timer',function()
    assert(S.workbench.dashboard()); local dash
    for _,f in ipairs(frames) do if f.title and f.title.text=='Studio dashboard' then dash=f; break end end
    assert(dash); dash:Hide(); local baseline=R.lifecycle().jobs; assert(S.workbench.dashboard()); dash:Hide(); local count=#frames
    for _=1,200 do assert(S.workbench.dashboard()); dash:Hide(); assert(R.lifecycle().jobs==baseline) end
    assert(#frames==count)
end)
test('map overlay reuses pins and cancels timer across repeated toggles',function()
    assert(S.overlay.enable(false)); local baseline=R.lifecycle().jobs; assert(S.overlay.enable(true)); assert(S.overlay.enable(false)); local count=#frames
    for _=1,100 do assert(S.overlay.enable(true)); assert(S.overlay.enable(false)); assert(R.lifecycle().jobs==baseline) end
    assert(#frames==count)
end)
print(n..' completion tests passed')
