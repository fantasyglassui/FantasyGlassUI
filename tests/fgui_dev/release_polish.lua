-- Source-level release-polish tests. Real module code/excerpts, isolated mocked client.
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS release polish: '..name) end
local function read(path)local f=assert(io.open(path));local s=f:read('*a');f:close();return s end
local function excerpt(path,start,stop)
 local s=read(path);local a=assert(s:find(start,1,true));local b=assert(s:find(stop,a+1,true))-1;return s:sub(a,b)
end
local compile=loadstring or load
local function run(ns,s,extra) return assert(compile('local ns=...\n'..(extra or '')..'\n'..s))(ns) end
local function core(name)return 'FantasyGlassUI/'..name..'.lua' end
format=string.format
local frames,clock,combat={},100,false
local hidden=-123.456
local ns={db={},root={},IsSecret=function(_,v)return v==hidden end,Tr=function(_,s)return s end,Yes=function(v)return v==true end,Is=function(v,w)return v~=hidden and v==w end,Usable=function(_,f)return type(f)=='table' and not f.forbidden end,Guard=function(_,_,f)return f end,Paint=function()end,SliceTexture=function()end,Motion=function()return true end,MEDIA='',After=function()end,Every=function()end}
local M={}
function M:RegisterEvent(e) self.events[e]=true end
function M:SetScript(e,f)self.scripts[e]=f end
function M:HookScript(e,f)self.scripts[e]=f end
function M:Show()self.visible=true end
function M:Hide()self.visible=false end
function M:IsVisible()return self.visible end
function M:IsShown()return self.visible end
function M:SetPoint(...)self.anchor={...};self.anchors=(self.anchors or 0)+1 end
function M:ClearAllPoints()self.anchor=nil end
function M:SetSize(w,h)self.width,self.height=w,h end
function M:SetHeight(h)self.height=h end
function M:SetWidth(w)self.width=w end
function M:SetText(t)self.text=t end
function M:GetStringHeight()return self.stringHeight or 14 end
function M:CreateTexture()return setmetatable({events={},scripts={}}, {__index=M})end
function M:GetRegions()end
function M:GetNumRegions()return 0 end
for _,name in ipairs({'SetFrameStrata','SetAllPoints','SetTexture','SetAlpha','SetVertexColor','SetBackdrop','EnableMouse','SetWordWrap'}) do M[name]=function()end end
function CreateFrame(_,name)local f=setmetatable({name=name,events={},scripts={},visible=true},{__index=M});frames[#frames+1]=f;return f end
function GetTime()return clock end
function InCombatLockdown()return combat end
UIParent={}
local raid,group=false,true
function IsInRaid()return raid end
function IsInGroup(category)return not category and group end
local reads=0
function UnitName(unit)reads=reads+1;if unit=='party1' then return 'Alice','Realm' end end
C_ChatInfo={RegisterAddonMessagePrefix=function()end,SendAddonMessage=function()end}
ns.MessagingLocked=function()return false end
ns.NewModule=function(_,key,fn)assert(key=='bubbleTyping');fn()end
local pf=CreateFrame('Frame');FantasyGlassUI_Party1=pf
run(ns,excerpt(core('PolishFollowups'),'ns.BUBBLE_TAB_RIGHT =','-- (14.5, idea 184)'))
local ev=frames[#frames]
local function hear(msg,sender)ev.scripts.OnEvent(ev,'CHAT_MSG_ADDON','FGUI',msg,'PARTY',sender or 'Alice-Realm')end
local function event(e)ev.scripts.OnEvent(ev,e)end
test('stop message with no chip outside combat never allocates',function()local c=#frames;hear('T:0');assert(#frames==c and not ns.typingChips[1])end)
test('start and stop messages in lockdown never allocate or read roster',function()combat=true;local c,r=#frames,reads;hear('T:1');hear('T:0');assert(#frames==c and reads==r);combat=false end)
test('valid typing start creates one visible chip',function()hear('T:1');assert(ns.typingChips[1].visible and ns.typingChips[1].anchor[2]==pf)end)
test('stop only hides existing chip',function()local c=#frames;hear('T:0');assert(#frames==c and not ns.typingChips[1].visible)end)
test('combat entry hides previous indicator',function()hear('T:1');combat=true;event('PLAYER_REGEN_DISABLED');local c=#frames;hear('T:0');hear('T:1');assert(not ns.typingChips[1].visible and #frames==c);combat=false end)
test('forbidden party anchor is never used',function()pf.forbidden=true;local c=#frames;hear('T:1');assert(#frames==c and not ns.typingChips[1].visible);pf.forbidden=false end)
test('replaced party frame reuses and reanchors existing indicator',function()local c=ns.typingChips[1];pf=CreateFrame('Frame');FantasyGlassUI_Party1=pf;local count=#frames;hear('T:1');assert(ns.typingChips[1]==c and c.anchor[2]==pf and c.visible and #frames==count)end)
test('roster change hides indicators',function()event('GROUP_ROSTER_UPDATE');assert(not ns.typingChips[1].visible)end)
test('out of group or raid messages are ignored',function()group=false;hear('T:1');assert(not ns.typingChips[1].visible);group=true;raid=true;hear('T:1');assert(not ns.typingChips[1].visible);raid=false end)
test('unknown and opaque senders ignored',function()hear('T:1','Other-Realm');hear('T:1',hidden);assert(not ns.typingChips[1].visible)end)
test('typing indicator expires and is reused',function()hear('T:1');local c=ns.typingChips[1];clock=clock+7;c.scripts.OnUpdate(c,0.2);assert(not c.visible);hear('T:1');assert(c.visible);hear('T:0')end)
test('typing text rejects restricted type and slash command',function()assert(not ns.TypingMessage(hidden,'Hello',false));assert(not ns.TypingMessage('PARTY','/help',false));local m,s=ns.TypingMessage('PARTY','Hello',false);assert(m=='T:1' and s)end)
test('roster helper skips malformed and restricted entries',function()assert(ns.TypingUnitFor('Alice-Realm',{false,{name='Alice',realm=hidden},{name='Alice',realm='Realm',unit='party1'}})=='party1')end)
test('bubble tab sizing rejects nonfinite and restricted dimensions',function()for _,v in ipairs({hidden,0/0,math.huge,-1}) do assert(ns.BubbleTabFit(v,80,40,28)=='full') end;assert(ns.BubbleTabFit(120,150,40,28)=='name');assert(ns.BubbleTabFit(120,50,40,hidden)=='full')end)
-- Actual shared theme calculations and current bubble contrast helper.
run(ns,excerpt(core('ThemeLooks'),'local function Clamp','------------------------------------------------------------------------------------------------------------'))
run(ns,excerpt(core('LightPanels'),'function ns.IsPalePanel','-- The dark palette'),'local Lum=ns.ThemeLuminance')
run(ns,excerpt(core('ChatBubbles'),'    local markCache =','    -- (14.0, bubble ideas 129'))
for i=1,6 do test('reject opaque bubble channel '..i,function()local a={.9,.8,.7,.95,.9,.85};a[i]=hidden;local r,g,b,e=ns.BubbleMarkLook(table.unpack(a));assert(r==nil and g==nil and b==nil and e==0)end)end
test('reject nonfinite and invalid color ranges',function()for _,v in ipairs({math.huge,-math.huge,0/0,-0.1,1.1,'bad'}) do assert(ns.BubbleMarkLook(.5,v,.5,.9,.9,.9)==nil) end end)
test('pale decoration remains at least 3:1',function()local r,g,b,e=ns.BubbleMarkLook(.9,.9,.9,.95,.9,.85);assert(ns.ThemeLooksContrast({r,g,b},{.95,.9,.85})>=3 and e==.7)end)
test('dark decoration preserves original RGB',function()local r,g,b,e=ns.BubbleMarkLook(.1,.2,.3,.01,.01,.01);assert(r==.1 and g==.2 and b==.3 and e==0)end)
test('unchanged decoration avoids recalculating contrast',function()local old=ns.ThemeLooksContrast;local calls=0;ns.ThemeLooksContrast=function(...)calls=calls+1;return old(...)end;local r,g,b,e=ns.BubbleMarkLook(.9,.8,.7,.9,.9,.9);local c=calls;assert(c>0);for _=1,100 do local x,y,z,w=ns.BubbleMarkLook(.9,.8,.7,.9,.9,.9);assert(x==r and y==g and z==b and w==e)end;assert(calls==c);ns.BubbleMarkLook(.9,.8,.7,.8,.9,.9);assert(calls>c);ns.ThemeLooksContrast=old end)
test('contrast service replacement invalidates cache',function()local old=ns.ThemeLooksContrast;ns.BubbleMarkLook(.9,.8,.7,.9,.9,.9);local calls=0;ns.ThemeLooksContrast=function(...)calls=calls+1;return old(...)end;ns.BubbleMarkLook(.9,.8,.7,.9,.9,.9);assert(calls>0);ns.ThemeLooksContrast=old end)
local matrix,lowest=0,100
-- 5^6 input tuples. Only pale grounds require the 3:1 mark ratio.
local vals={0,.25,.5,.75,1}
for _,gr in ipairs(vals)do for _,gg in ipairs(vals)do for _,gb in ipairs(vals)do
 if ns.IsPalePanel({gr,gg,gb}) then for _,r in ipairs(vals)do for _,g in ipairs(vals)do for _,b in ipairs(vals)do
  local x,y,z,e=ns.BubbleMarkLook(r,g,b,gr,gg,gb);local c=ns.ThemeLooksContrast({x,y,z},{gr,gg,gb});assert(c>=3 and e==.7);matrix=matrix+1;lowest=math.min(lowest,c)
 end end end end
end end end
print(string.format('Bubble contrast matrix: %d pale combinations, minimum %.6f',matrix,lowest))
-- Exact shared sizing and color helpers.
run(ns,excerpt(core('Lists'),'function ns:ToneHex','local SIGNALS'))
run(ns,excerpt(core('ClientValues'),'function ns.LayoutNumber','-- Common object-kind check'))
run(ns,excerpt(core('Lists'),'function ns.WindowDimension','-- A corner to drag'))
local context={}
ns.Role=function(_,_,_,obj)if obj==context then return .1,.2,.3 end;return .8,.9,1 end
test('inline color resolves window palette rather than global palette',function()assert(ns:ToneHex('dim',context)=='|cff1a334d' and ns:ToneHex('dim')=='|cffcce6ff')end)
test('inline color gracefully handles malformed channels',function()local old=ns.Role;ns.Role=function()return .1,hidden,.2 end;assert(ns:ToneHex('dim')=='|cffffffff');ns.Role=function()return 0/0,0,0 end;assert(ns:ToneHex('dim')=='|cffffffff');ns.Role=function()return -1,2,.5 end;assert(ns:ToneHex('dim')=='|cff00ff80');ns.Role=old end)
test('window dimensions clamp to declared bounds',function()assert(ns.WindowDimension(2000,600,1200,680)==1200);assert(ns.WindowDimension(1,600,1200,680)==600);assert(ns.WindowDimension('800',600,1200,680)==800)end)
test('window dimensions reject nonfinite and opaque saved data',function()for _,v in ipairs({0/0,math.huge,-math.huge,hidden,'bad'})do assert(ns.WindowDimension(v,600,1200,680)==680 and ns.WindowDimension(v,600,1200)==nil)end;assert(ns.WindowDimension(nil,600,1200,680)==680)end)
test('fixed-width gold window restores bounded size without changing storage',function()ns.root.listSize={GoldWindow={2000,3000}};local w=CreateFrame('Frame');local a,b=ns:KeepSize(w,'GoldWindow',600,640,600,1100);assert(a==600 and b==1100 and w.width==600 and ns.root.listSize.GoldWindow[1]==2000)end)
test('malformed saved size leaves current frame unchanged',function()ns.root.listSize={Whispers={math.huge,500}};local w=CreateFrame('Frame');w:SetSize(400,300);assert(not ns:KeepSize(w,'Whispers',360,220,1200,900) and w.width==400 and w.height==300)end)
run(ns,excerpt(core('Skin'),'function ns:TrN','function ns:Tr(text)'))
test('plural selection never compares opaque count',function()assert(ns:TrN(hidden,'one','many')=='many' and ns:TrN(1,'one','many')=='one' and ns:TrN(0,'one','many')=='many')end)
-- Real window registration/deferral functions; substitute only the actual visual mask mutation body.
local skin=core('Skin')
ns.StarcutOn=function()return true end
run(ns,excerpt(skin,'local scWindows =','local CUT_ART =')..'\nlocal function WindowApply(frame,on) frame.applied=(frame.applied or 0)+1;frame.appliedOn=on end\n'..excerpt(skin,'ns.starcutWindowTest =','-- (14.0) Starcut off for one window'))
local unlock=frames[#frames]
local function flush()unlock.scripts.OnEvent(unlock,'PLAYER_REGEN_ENABLED')end
test('deferred Starcut registration allocates no decoration or hooks in combat',function()local w=CreateFrame('Frame');combat=true;for _=1,100 do ns.StarcutWindow(w,'tip') end;assert(not w.applied and not next(w.scripts));flush();assert(not w.applied);combat=false;flush();assert(w.applied==1 and w.scripts.OnShow and ns.starcutWindowTest.State(w).kind=='tip');flush();assert(w.applied==1)end)
test('deferred Starcut skips frame that becomes forbidden',function()local w=CreateFrame('Frame');combat=true;ns.StarcutWindow(w);w.forbidden=true;combat=false;flush();assert(not w.applied and not ns.starcutWindowTest.State(w))end)
test('registered window show and resize defer during combat',function()local w=CreateFrame('Frame');ns.StarcutWindow(w);assert(w.applied==1);combat=true;w.scripts.OnShow(w);w.scripts.OnSizeChanged(w);assert(w.applied==1);combat=false;flush();assert(w.applied==2)end)
test('unreadable lockdown status defers rather than mutating',function()local old=InCombatLockdown;local w=CreateFrame('Frame');InCombatLockdown=function()return hidden end;ns.StarcutWindow(w);assert(not w.applied);InCombatLockdown=old;flush();assert(w.applied==1)end)
-- The actual mutation body has its own guard too (no visual API should be reached in lockdown).
run(ns,excerpt(skin,'local scWindows =','local CUT_ART =')..'\n'..excerpt(skin,'local function WindowApply(frame, on)','ns.starcutWindowTest =')..'\nns.fixtureApply=function(frame)scWindows[frame]={kind="window"};WindowApply(frame,true);return scPendingWindows[frame]end')
test('existing Starcut repaint defers at the mutation boundary',function()combat=true;assert(ns.fixtureApply(CreateFrame('Frame'))=='window');combat=false end)

-- Actual mailbox module draw/close event lifecycle. Stub only data providers and client frames.
ns.NewModule=function(_,key,fn)assert(key=='mailTools');fn()end
ns.NewText=function()return CreateFrame('FontString')end
ns.SignalHex=function()return '|cffff0000'end
ns.SafeNumber=function(o,method)return o[method](o)end
local deferred={}
ns.After=function(_,_,fn)deferred[#deferred+1]=fn end
local function pending()local old=deferred;deferred={};for _,fn in ipairs(old)do fn()end end
MailFrame=CreateFrame('Frame');InboxFrame=CreateFrame('Frame');MailFrame.visible=false
assert(loadfile(core('MailboxSorted')))('FantasyGlassUI',ns)
local mailEv=frames[#frames]
local function mailEvent(e)mailEv.scripts.OnEvent(mailEv,e)end
ns.MailRead=function()return {}end;ns.MailSummary=function()return {take=0}end;ns.MailPatterns=function()return {}end;ns.MailLines=function()return {{text='a'},{text='a longer row'}}end
local function named(name)for _,f in ipairs(frames)do if f.name==name then return f end end end
test('mail closed before delayed draw creates no panel',function()MailFrame.visible=true;mailEvent('MAIL_SHOW');MailFrame.visible=false;mailEvent('MAIL_CLOSED');pending();assert(not named('FantasyGlassUIMailSummary'))end)
test('mail combat-delayed draw resumes only when open and unlocked',function()MailFrame.visible=true;combat=true;mailEvent('MAIL_SHOW');pending();assert(not named('FantasyGlassUIMailSummary'));combat=false;mailEvent('PLAYER_REGEN_ENABLED');pending();assert(named('FantasyGlassUIMailSummary').visible)end)
test('mail row reflow positions later rows below measured earlier rows',function()local p=named('FantasyGlassUIMailSummary');local rows={};for _,f in ipairs(frames)do if f.text and type(f.text)=='table' and f.text.GetStringHeight then rows[#rows+1]=f end end;assert(#rows==2);rows[1].text.stringHeight=40;rows[2].text.stringHeight=14;ns.mailSummaryTest.Draw();assert(rows[1].height==44 and rows[2].anchor[3]==rows[1].anchor[3]-44 and p.foot.anchor[3]<rows[2].anchor[3]);MailFrame.visible=false;mailEvent('MAIL_CLOSED');assert(not p.visible)end)
-- Undercut panel driver and delayed redraw with the original module block.
ns.db.auctionHelper=true;AuctionHouseFrame=CreateFrame('Frame');AuctionHouseFrame.AuctionsFrame=CreateFrame('Frame');ns.goldPanel=nil
ns.UndercutRows=function()return {},0 end;ns.PriceItems=function()return {}end;ns.Today=function()return 20261204 end
ns.UndercutLines=function()return {}end
ns.ToneHex=function(_,role,obj)assert(obj~=nil);return '|cffaaaaaa'end
local pre='local min,max=math.min,math.max;local function Num(v)if type(v)=="number"then return v end end;local function Ask(f,...)return f(...)end;local function OwnedAuctions()return {}end'
run(ns,excerpt(core('EconomyMarket'),'do\n    local panel, rows = nil, {}','-- At login and when a profession is learned'),pre)
local underEv,underDriver=frames[#frames],frames[#frames-1]
local function underEvent(e)underEv.scripts.OnEvent(underEv,e)end
local function underTick()underDriver.scripts.OnUpdate(underDriver,.5)end
test('undercut combat polling never builds panel',function()combat=true;underEvent('AUCTION_HOUSE_SHOW');underTick();assert(not named('FantasyGlassUIUndercut'));combat=false;underTick();assert(named('FantasyGlassUIUndercut').visible)end)
test('undercut setting change does not strand driver after close',function()ns.db.auctionHelper=false;underTick();assert(not named('FantasyGlassUIUndercut').visible);underEvent('AUCTION_HOUSE_CLOSED');assert(not underDriver.visible)end)
test('undercut opens after enabling setting while auction house is open',function()underEvent('AUCTION_HOUSE_SHOW');underTick();assert(not named('FantasyGlassUIUndercut').visible);ns.db.auctionHelper=true;underTick();assert(named('FantasyGlassUIUndercut').visible);underEvent('AUCTION_HOUSE_CLOSED')end)
-- Gold panel's actual draw and asynchronous completion code; use a prebuilt mocked window.
pending() -- drain the previous panel's delayed Starcut setup before this isolated fixture
local gold='FantasyGlassUI_Gold/Gold.lua'
local goldNs={SafeNumber=ns.SafeNumber,Guard=ns.Guard,After=ns.After,Today=ns.Today,Tr=ns.Tr,GoldWeights=function()return 1 end,GoldContext=function()return {}end,GoldRank=function(list)return {ranked={},now=list}end,PriceFreshText=function()return 'Price time' end,PriceHouse=function()return {}end}
local callbacks={};local busy=false
goldNs.GoldCollect=function(_,fn)if busy then return false end;busy=true;callbacks[#callbacks+1]=fn;return true end
local function complete(ideas)busy=false;local f=table.remove(callbacks,1);assert(f);f(ideas)end
local goldPanel=CreateFrame('Frame');goldPanel.suiGoldOn=true;goldPanel.title=CreateFrame('FontString');goldPanel.footer=CreateFrame('FontString');goldPanel.rows={}
for i=1,10 do local row=CreateFrame('Frame');row.title=CreateFrame('FontString');row.amount=CreateFrame('FontString');row.sub=CreateFrame('FontString');goldPanel.rows[i]=row end
goldNs.fixture=goldPanel
local prefix='local P=ns.fixture;local PANEL_ROWS,PANEL_ROW_H=10,34;local panel={gen=1,again=false,drawn={}};local function Ask()return 1 end;local function Amount(idea)return tostring(idea.total)end;local function Words()return "words"end;local function BuildPanel()return P end;local function ScanAt()return 1 end;'
run(goldNs,excerpt(gold,'local function Shown(f, on)','local function Painted')..excerpt(gold,'local function DrawPanel()','local function BuildPanel()')..excerpt(gold,'function ns:GoldAuctionShow()','-- For the tests:')..'\nns.fixtureDraw=DrawPanel;ns.fixtureCollect=CollectPanel;ns.fixtureState=panel',prefix)
local idea={title='One',where='auction',total=100}
test('gold auction panel wraps and spaces rows at measured text height',function()local p=goldPanel;goldNs.fixtureState.ideas={idea,{title='Two',where='auction',total=50}};p.rows[1].title.stringHeight=40;p.rows[1].sub.stringHeight=30;goldNs.fixtureDraw();assert(p.rows[1].height>=80 and p.rows[2].anchor[3]==p.rows[1].anchor[3]-p.rows[1].height and p.height>p.rows[1].height+p.rows[2].height)end)
test('gold collection completion does not schedule redraw after close',function()goldNs.fixtureCollect();goldPanel.suiGoldOn=false;complete({idea});assert(#deferred==0 and not goldNs.fixtureState.again)end)
test('gold reopening discards old session completion and schedules a fresh collection',function()goldPanel.suiGoldOn=true;goldNs.fixtureCollect();goldPanel.suiGoldOn=false;goldNs:GoldAuctionShow();assert(goldNs.fixtureState.again);complete({idea});assert(goldNs.fixtureState.ideas==nil);pending();assert(busy);complete({{title='Fresh',where='auction',total=50}});pending();assert(goldNs.fixtureState.ideas[1].title=='Fresh')end)
test('gold draw blocked in combat is marked for deferred redraw',function()combat=true;goldNs.fixtureDraw();assert(goldNs.fixtureState.redraw);combat=false;goldNs.fixtureDraw();assert(not goldNs.fixtureState.redraw)end)
print(n..' release polish named tests passed')
