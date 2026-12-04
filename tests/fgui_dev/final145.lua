-- Final 14.5 release regressions; real addon functions with an isolated mocked client.
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS final145: '..name) end
local function read(file) local f=assert(io.open('FantasyGlassUI/'..file..'.lua'));local s=f:read('*a');f:close();return s end
local compile=loadstring or load
local function extract(ns,file,start,stop,prefix)
 local s=read(file); local a=assert(s:find(start,1,true));local b=assert(s:find(stop,a+1,true))-1
 assert(compile('local ns=...\n'..(prefix or '')..'\n'..s:sub(a,b)))(ns)
end
local function module(ns,file) assert(loadfile('FantasyGlassUI/'..file..'.lua'))('FantasyGlassUI',ns) end
local frames, named, buttons={}, {}, {}
local methods={}
function methods:RegisterEvent(e) self.events[e]=true end
function methods:UnregisterAllEvents() self.events={} end
function methods:SetScript(e,f) self.scripts[e]=f end
function methods:Hide() self.shown=false end
function methods:Show() self.shown=true end
function methods:IsShown() return self.shown end
function methods:SetShown(v) self.shown=v end
function methods:SetText(t) self.text=t end
function methods:GetStringHeight() return 14 end
for _,k in ipairs({'SetSize','SetBackdrop','EnableMouse','SetPoint','SetWidth','SetWordWrap','ClearAllPoints','SetHeight'}) do methods[k]=function()end end
function CreateFrame(_,name) local f=setmetatable({events={},scripts={},shown=true},{__index=methods});frames[#frames+1]=f;if name then named[name]=f end;return f end
local combat,clock=false,100
function InCombatLockdown() return combat end
function GetTime() return clock end
function time() return 200000 end
format=string.format
local hidden='hidden-fixture'
function issecretvalue(v) return v==hidden end
local function fixture()
 local logs={}
 local ns={db={},root={},IsSecret=function(_,v)return v==hidden end, Tr=function(_,v)return v end,Print=function(_,s)logs[#logs+1]=s end,Guard=function(_,_,f)return f end,NewModule=function()end,After=function()end,Every=function()end}
 return ns,logs
end
local ns=fixture(); local spoken,stops={},0
C_VoiceChat={GetTtsVoices=function()return {{voiceID=0}}end,SpeakText=function(_,s) spoken[#spoken+1]=s end,StopSpeakingText=function()stops=stops+1 end}
module(ns,'Access')
local whisperFrame=frames[1]
assert(whisperFrame.events.CHAT_MSG_WHISPER)
local function whisper(kind,text,sender) whisperFrame.scripts.OnEvent(whisperFrame,kind,text,sender) end
local s=read('Alerts');assert(compile(s:sub(1,assert(s:find('-- Custom alerts ---',1,true))-1)))('FantasyGlassUI',ns)
extract(ns,'More','function ns.Streaming()','-- names over heads switched off')
local function advance() clock=clock+5 end
local function stream(on) ns.db.streamerMode=on;ns:ApplyStreamer() end
test('private read-aloud works outside Streamer mode',function()whisper('CHAT_MSG_WHISPER','hello','Alice-Realm');local t,k=ns:ReadText('whisper');assert(t=='Alice: hello' and k=='whisper');assert(ns:ReadAloud('whisper')=='whisper' and spoken[#spoken]==t)end)
test('Streamer activation clears cached and spoken private accessibility content',function()stream(true);assert(not ns:ReadText('whisper') and not ns:ReadText() and not ns.speakLast and stops==1);stream(false);assert(not ns:ReadText('whisper'))end)
test('whispers received while streaming cannot be read or recovered after exit',function()stream(true);for _,e in ipairs({'CHAT_MSG_WHISPER','CHAT_MSG_BN_WHISPER'}) do whisper(e,'private','Alice');assert(not ns:ReadAloud('whisper') and not ns:ReadText())end;stream(false);assert(not ns:ReadText('whisper'))end)
test('direct privacy setting change fails closed before read',function()whisper('CHAT_MSG_WHISPER','private','A');ns.db.streamerMode=true;assert(not ns:ReadText('whisper'));ns.db.streamerMode=false;assert(not ns:ReadText('whisper'))end)
test('new non-private tooltip remains readable during Streamer mode',function()stream(true);GameTooltip={IsShown=function()return true end,NumLines=function()return 1 end};GameTooltipTextLeft1={GetText=function()return 'Public tooltip' end};advance();assert(ns:ReadAloud()=='tooltip' and spoken[#spoken]=='Public tooltip');GameTooltip=nil;GameTooltipTextLeft1=nil;stream(false)end)
test('list fallback remains readable while streaming',function()stream(true);ns.FrontList=function()return {titleText='Tools',lines={{left='Public item',right='OK'}}}end;local text,kind=ns:ReadText();assert(kind=='list' and text:find('Public item',1,true));ns.FrontList=nil;stream(false)end)
test('central speech boundary blocks explicit private text while streaming',function()stream(true);local c=#spoken;assert(not ns:Speak('private','whisper') and #spoken==c);stream(false)end)
test('test setter cannot insert a private cache while streaming',function()stream(true);ns.ReadSetLastWhisper('private');stream(false);assert(not ns:ReadText('whisper'))end)
test('restricted whisper text is never retained',function()whisper('CHAT_MSG_WHISPER',hidden,'Alice');assert(not ns:ReadText('whisper'))end)
test('new ordinary whispers still work after leaving Streamer mode',function()advance();whisper('CHAT_MSG_BN_WHISPER','after','Bob');assert(ns:ReadAloud()=='whisper' and spoken[#spoken]=='Bob: after')end)
test('failed speech submission remains eligible for private cleanup',function()advance();local old=C_VoiceChat.SpeakText;C_VoiceChat.SpeakText=function()error('engine failure')end;local count=stops;assert(not ns:Speak('private error','whisper'));stream(true);assert(stops==count+1 and not ns.speakLast);stream(false);C_VoiceChat.SpeakText=old end)
-- Actual posting helper: invoke the module initializer, event, polling and click callbacks.
local an,logs=fixture();frames,named,buttons={},{},{}
an.NewModule=function(_,_,fn)fn()end;an.NewText=function()return CreateFrame()end;an.CreateButton=function(_,_,name,_,_,fn)local b=CreateFrame();b.click=fn;buttons[name]=b;return b end
an.Paint=function()end;an.ButtonTip=function()end;an.Yes=function(v)return v==true end;an.Coins=function(_,p)return tostring(p)end;an.SignalHex=function()return '' end
an.Today=function()return 20261204 end;an.GetItemInfo=function(_,id)return 'Item '..id end;an.AuctionUsual=function()return nil,0 end;an.DaysBetween=function(a,b)return b-a end
local prices={[1]=101,[2]=201};an.PriceEntry=function(id)return prices[id] and {price=prices[id],day=an.Today()} or nil end
local itemID=1;local function page()return {visible=true,IsVisible=function(self)return self.visible end,GetItem=function()return itemID and {id=itemID} end,GetDuration=function()return 2 end,GetQuantity=function()return 1 end,PriceInput={GetAmount=function()return 100 end}}end
local item,commodity=page(),page();commodity.visible=false
AuctionHouseFrame={ItemSellFrame=item,CommoditiesSellFrame=commodity}
C_Item={GetItemID=function(loc)return loc.id end,GetItemCount=function()return 1 end}
local writes={};an.AuctionSetSellPrice=function(sf,price)writes[#writes+1]={page=sf,price=price};return true end
module(an,'AuctionPost')
local driver,ev=frames[1],frames[2]
local function event(e)ev.scripts.OnEvent(ev,e)end
local function poll()driver.scripts.OnUpdate(driver,.3)end
local function click()buttons['Fill in price'].click()end
local function count()return #writes end
local function refresh() for i=1,20 do poll()end end
test('auction open does not construct the posting panel without a sell item',function()itemID=nil;event('AUCTION_HOUSE_SHOW');poll();assert(driver:IsShown() and not named.FantasyGlassUIPostHelper)end)
test('selecting an item lazily creates the panel',function()itemID=1;poll();assert(named.FantasyGlassUIPostHelper:IsShown() and buttons['Fill in price']:IsShown())end)
test('unchanged visible recommendation fills expected price only on click',function()click();assert(count()==1 and writes[1].price==100 and writes[1].page==item)end)
test('stale item requires review before writing any price',function()itemID=2;click();assert(count()==1);click();assert(count()==2 and writes[2].price==200)end)
test('same-item market change requires review before writing',function()prices[2]=301;click();assert(count()==2);click();assert(count()==3 and writes[3].price==300)end)
test('switch between item and commodity page requires review',function()item.visible=false;commodity.visible=true;click();assert(count()==3);click();assert(count()==4 and writes[4].page==commodity)end)
test('vanished price cannot use old recommendation',function()prices[2]=nil;click();assert(count()==4 and not buttons['Fill in price']:IsShown());click();assert(count()==4);prices[2]=201;refresh()end)
test('combat refuses price writes',function()combat=true;click();combat=false;assert(count()==4)end)
test('selection change during calculation refuses price write',function()local old=an.PriceEntry;an.PriceEntry=function(id)itemID=1;return old(id)end;click();assert(count()==4 and not named.FantasyGlassUIPostHelper:IsShown());an.PriceEntry=old;poll()end)
test('cleared sell page invalidates stale plan and closes panel',function()itemID=nil;click();assert(count()==4 and not named.FantasyGlassUIPostHelper:IsShown())end)
test('closed auction house cancels polling and clears selection state',function()event('AUCTION_HOUSE_CLOSED');assert(not driver:IsShown() and not named.FantasyGlassUIPostHelper:IsShown());itemID=1;event('AUCTION_HOUSE_SHOW');poll();click();assert(count()==5 and writes[5].price==100)end)
test('fractional copper recommendation rejected',function()assert(not an.GoldPostPlan({entry={price=100.5,day=an.Today()},have=1}))end)
-- Shared price setter: no callbacks when the write is refused or unsafe.
extract(an,'Auction','local function SetSellPrice','function ns:UndercutOn', 'local Secret=function(v)return ns:IsSecret(v)end')
local setCalls,changeCalls=0,0;local p={PriceInput={SetAmount=function()setCalls=setCalls+1 end},OnPriceChanged=function()changeCalls=changeCalls+1 end}
test('shared price setter accepts a normal explicit user price',function()assert(an.AuctionSetSellPrice(p,100) and setCalls==1 and changeCalls==1)end)
test('shared price setter rejects invalid copper values',function()for _,v in ipairs({0,-1,1.5,math.huge,0/0,hidden})do assert(not an.AuctionSetSellPrice(p,v))end;assert(setCalls==1 and changeCalls==1)end)
test('shared price setter never signals a failed write',function()p.PriceInput.SetAmount=function()error('blocked')end;assert(not an.AuctionSetSellPrice(p,100) and changeCalls==1);p.PriceInput.SetAmount=function()return false end;assert(not an.AuctionSetSellPrice(p,100) and changeCalls==1)end)
test('shared price setter rejects combat',function()combat=true;assert(not an.AuctionSetSellPrice(p,100));combat=false;assert(changeCalls==1)end)
-- Real recovery store, separate character histories and preservation on rejection.
local dn,dlogs=fixture();module(dn,'NextRuntime');module(dn,'IntegrationData');module(dn,'PerfMore145');local D=dn.integrationData
dn.CharKey=function()return 'A' end
local function populate(id,cap)dn.db.autoCompact=false;assert(D.setRetention('characters',cap));for i=1,cap do assert(D.append('characters',id,{at=i*86400,day=i,gold=i},true))end end
local function compact(id,keep)local p=assert(D.compactPreview(id,keep));assert(D.compactCharacter(id,keep,p.token))end
local function append(id,i)return D.append('characters',id,{at=i*86400,day=i,gold=i},true)end
test('compaction recovery retained independently across characters',function()populate('A',10);populate('B',10);compact('A',3);compact('B',3);assert(D.hasCompactionUndo('A') and D.hasCompactionUndo('B'));assert(D.undoCompaction('CONFIRM','A'));assert(#D.history('characters','A')==10 and #D.history('characters','B')==3 and D.hasCompactionUndo('B'));assert(D.undoCompaction('CONFIRM','B'))end)
test('same-character compaction replaces only that character recovery',function()populate('C',10);compact('C',6);compact('C',3);assert(D.undoCompaction('CONFIRM','C') and #D.history('characters','C')==6 and not D.hasCompactionUndo('C'))end)
test('legacy latest undo survives compaction on another character',function()populate('D',10);compact('D',3);D.store('compactionUndo',false).byCharacter=nil;populate('E',10);compact('E',3);assert(D.undoCompaction('CONFIRM','D') and #D.history('characters','D')==10)end)
test('current character undo cannot restore another character',function()assert(not D.undoCompaction('CONFIRM','absent') and #D.history('characters','E')==3)end)
test('post-compaction changes invalidate undo without overwriting history',function()append('E',11);assert(not D.hasCompactionUndo('E') and not D.undoCompaction('CONFIRM','E') and #D.history('characters','E')==4)end)
test('forget removes recovery from archived per-character map',function()populate('F',10);compact('F',3);populate('G',10);compact('G',3);assert(D.hasCompactionUndo('F'));D.forgetCharacter('F');assert(not D.store('compactionUndo',false).byCharacter.F and D.hasCompactionUndo('G'))end)
test('combat refuses recovery without consuming it',function()combat=true;assert(not D.undoCompaction('CONFIRM','G'));combat=false;assert(D.hasCompactionUndo('G'))end)
test('invalid recovery map refuses new compaction without replacing history',function()populate('H',10);local u=D.store('compactionUndo',false);local old=u.byCharacter;u.byCharacter='damaged';local p=assert(D.compactPreview('H',3));assert(not D.compactCharacter('H',3,p.token) and #D.history('characters','H')==10 and u.byCharacter=='damaged');u.byCharacter=old end)
test('blocked automatic compaction warns once and preserves original records',function()populate('I',1);dn.db.autoCompact=true;local c=#dlogs;assert(not append('I',2) and not append('I',3));assert(#dlogs==c+1 and #D.history('characters','I')==1 and dlogs[#dlogs]:find('not saved',1,true))end)
test('successful snapshot resets warning suppression',function()dn.db.autoCompact=false;assert(append('I',2));dn.db.autoCompact=true;local c=#dlogs;assert(not append('I',3) and #dlogs==c+1)end)
test('malformed missing undo digest fails closed',function()local u=D.store('compactionUndo',false);u.latest.after=nil;assert(not D.hasCompactionUndo('G') and not D.undoCompaction('CONFIRM','G'))end)
-- Real arithmetic flag resolver; each known single flag, combined and malformed values.
extract(an,'BagShopMail','ns.BAG_FAMILY_ICONS =','-- free slots and family','local Num=function(v)if type(v)=="number" and not ns:IsSecret(v)then return v end end')
for _,entry in ipairs(an.BAG_FAMILY_ICONS) do test('bag family flag '..entry[1],function()assert(an.BagFamilyIcon(entry[1])==entry[2])end)end
test('combined family flags choose first matching known icon',function()assert(an.BagFamilyIcon(0x10000+0x20)==an.BAG_FAMILY_ICONS[6][2])end)
test('unrecognized and invalid flags are rejected',function()for _,v in ipairs({0,-1,0.5,math.huge,0/0,0x100000000,0x40000000,hidden}) do assert(not an.BagFamilyIcon(v))end end)
print(n..' final145 tests passed')
