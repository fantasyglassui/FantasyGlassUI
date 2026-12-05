-- Source-level lifecycle and contract tests. Client frames and events are mocked.
local total=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b)) end
local function test(name,fn) local ok,why=pcall(fn);assert(ok,name..': '..tostring(why));total=total+1;print('PASS closure: '..name) end
local function noop() end
local frames,clock,hidden,combat={},0,{},false
function GetTime()return clock end
function issecretvalue(v)return v==hidden end
function InCombatLockdown()return combat end
format=string.format
local function frame()
 local f={scripts={},hooks={},events={},shown=false}
 function f:SetScript(k,v)self.scripts[k]=v end
 function f:HookScript(k,v)if self.reject==k then return false end;self.hooks[k]=v end
 function f:RegisterEvent(e)self.events[e]=true end
 function f:UnregisterEvent(e)self.events[e]=nil end
 function f:UnregisterAllEvents()self.events={}end
 function f:IsShown()return self.shown end
 function f:IsVisible()return self.shown end
 function f:IsForbidden()return false end
 function f:IsProtected()return false end
 function f:Show()if self.shown then return end;self.shown=true;if self.hooks.OnShow then self.hooks.OnShow(self)end end
 function f:Hide()if not self.shown then return end;self.shown=false;if self.hooks.OnHide then self.hooks.OnHide(self)end end
 f.SetSize=noop;f.SetPoint=noop;f.ClearAllPoints=noop;f.SetFrameStrata=noop;f.SetBackdrop=noop;f.EnableMouse=noop;f.SetAllPoints=noop;f.SetTexture=noop;f.SetBlendMode=noop
 function f:CreateTexture()return frame()end
 function f:CreateAnimationGroup()return {Play=noop,Stop=function()self.animationStopped=true end,CreateAnimation=function()return {SetFromAlpha=noop,SetToAlpha=noop,SetDuration=noop}end,SetLooping=noop}end
 return f
end
function CreateFrame()local f=frame();frames[#frames+1]=f;return f end
local function loadmod(n,name)assert(loadfile('FantasyGlassUI/'..name..'.lua'))('FantasyGlassUI',n)end
local function fresh()
 frames={};clock=0;combat=false
 local n={db={},root={},loaded={},modules={},errors={},api={},defaults={},PrintRaw=noop,Print=noop,Tr=function(_,s)return s end,TrN=function(_,v,a,b)return v==1 and a or b end,IsSecret=function(_,v)return v==hidden end,Usable=function()return true end,NewModule=noop,OnTheme=noop,RegisterPreview=noop,Paint=noop,Motion=function()return true end,SafeBool=function(f,k)local ok,v=pcall(f[k],f);if ok and type(v)=='boolean'then return v end end,SafeName=function()return nil end,Coins=function(_,v)return tostring(v)end,ButtonTip=noop}
 loadmod(n,'CallbackGuards');loadmod(n,'SharedTimers');return n,frames[#frames]
end
local function tick(driver,dt)clock=clock+dt;if driver.scripts.OnUpdate then driver.scripts.OnUpdate(driver,dt)end end
test('visible timer starts on show and stops on hide across repeated opens',function()
 local n,d=fresh();local f=frame();local calls,closes=0,0
 assert(n:VisibleEvery(f,.5,'visibility',function()calls=calls+1 end,function()closes=closes+1 end));eq(n.LegacyTimerCount(),0)
 for i=1,5 do f:Show();eq(n.LegacyTimerCount(),1);tick(d,.5);eq(calls,i);f:Hide();eq(n.LegacyTimerCount(),0);tick(d,1);eq(calls,i);eq(closes,i)end
end)
test('already-visible frame starts once',function()local n,d=fresh();local f=frame();f:Show();local calls=0;assert(n:VisibleEvery(f,.5,'visible',function()calls=calls+1 end));eq(n.LegacyTimerCount(),1);tick(d,.5);eq(calls,1);f:Hide();eq(n.LegacyTimerCount(),0)end)
test('partial hook failure preserves one fallback job and inert hooks',function()local n,d=fresh();local f=frame();f.reject='OnShow';local calls,closes=0,0;eq(n:VisibleEvery(f,.5,'fallback',function()calls=calls+1 end,function()closes=closes+1 end),false);eq(n.LegacyTimerCount(),1);f:Show();f:Hide();tick(d,.5);eq(calls,1);eq(closes,0);eq(n.LegacyTimerCount(),1)end)
test('unknown visibility preserves old timer instead of losing feature',function()local n,d=fresh();local f=frame();f.IsShown=function()return hidden end;eq(n:VisibleEvery(f,.5,'unknown',noop),false);eq(n.LegacyTimerCount(),1)end)
test('failed initializer leaves visibility hooks inert and cancels timer',function()local n=fresh();local f=frame();assert(not n:StartFeature({key='visibleBad',fn=function()assert(n:VisibleEvery(f,1,'scoped',noop));f:Show();error('startup')end}));eq(n.LegacyTimerCount(),0);f:Hide();f:Show();eq(n.LegacyTimerCount(),0);eq(n.startupStatus.visibleBad.cleanupFailures,0)end)
test('scoped controller can rearm when wrapper failed and job was removed',function()local n,d=fresh();n.Guard=function(_,_,fn)return fn end;local first=true;local calls=0;local start,stop=n:ScopedEvery(1,'retry',function()if first then first=false;error('wrapper')end;calls=calls+1 end);assert(start());tick(d,1);eq(n.LegacyTimerCount(),0);assert(start());tick(d,1);eq(calls,1);assert(stop())end)
test('bank pointer uses operation timer only and clears on close or expiry',function()
 local n,d=fresh();loadmod(n,'BagShopMail');local target=frame();n.GameBankBuyButton=function()return target end;eq(n.LegacyTimerCount(),0)
 assert(n:BankPointAtPurchase(1));eq(n.LegacyTimerCount(),1);local ptr=frames[#frames];assert(ptr.shown)
 assert(n:BankPointAtPurchase(1));eq(n.LegacyTimerCount(),1);tick(d,21);eq(n.LegacyTimerCount(),0);assert(not ptr.shown and ptr.animationStopped)
 assert(n:BankPointAtPurchase(1));for _,f in ipairs(frames)do if f.events.BANKFRAME_CLOSED and f.scripts.OnEvent then f.scripts.OnEvent(f,'BANKFRAME_CLOSED')end end;eq(n.LegacyTimerCount(),0);assert(not ptr.shown)
 target=nil;assert(not n:BankPointAtPurchase(1));eq(n.LegacyTimerCount(),0)
end)
test('stale mail step cannot consume new collection after reopen',function()
 local n,d=fresh();MailFrame=frame();InboxFrame=frame();InboxFrame:Show();local pending,clicks,looted={}, {},{}
 GetInboxNumItems=function()return 2 end;GetInboxHeaderInfo=function()return nil,nil,nil,nil,1,0,nil,false end;TakeInboxMoney=function(i)looted[#looted+1]=i end;AutoLootMailItem=noop;OpenAllMail={}
 n.CreateButton=function(_,_,name,_,_,fn)clicks[name]=fn;return frame()end;n.After=function(_,_,fn)pending[#pending+1]=fn end
 n.NewModule=function(_,key,fn)if key=='mailTools'then fn()end end
 loadmod(n,'Mail');eq(n.LegacyTimerCount(),0);MailFrame:Show();clicks['Collect gold']();eq(#looted,1);local stale=pending[1];MailFrame:Hide();eq(n.LegacyTimerCount(),0);MailFrame:Show();clicks['Collect gold']();eq(#looted,2);stale();eq(#looted,2);pending[2]();eq(#looted,3);eq(looted[3],1);pending[3]();MailFrame:Hide();MailFrame=nil;InboxFrame=nil;OpenAllMail=nil
end)
local function plugin()
 local n=fresh();loadmod(n,'NextRuntime');n.nextGathering={};n.nextEconomy={};loadmod(n,'NextAPI');return n,n.api.Extensions,n.nextRuntime
end
test('plugin cannot dispose while a registration is in flight',function()local n,x,r=plugin();local p=assert(x.RegisterPlugin('pending','1'));local removed=0;r.every=function()eq(p.Dispose(),false);return function()removed=removed+1;return true end end;local off=assert(p.Every('job',1,noop));eq(x.DescribePlugin('pending').handles,1);assert(p.Dispose());eq(removed,1);eq(off(),false);eq(x.DescribePlugin('pending'),nil)end)
test('plugin failed registration releases pending reservation and remains disposable',function()local n,x,r=plugin();local p=assert(x.RegisterPlugin('retry','1'));r.every=function()error('registration')end;assert(not p.Every('job',1,noop));assert(p.Dispose());assert(x.RegisterPlugin('retry','1'))end)
test('plugin pending registrations count toward handle quota',function()local n,x,r=plugin();local p=assert(x.RegisterPlugin('quota','1'));local called=0;r.every=function()called=called+1;if called<33 then local off=p.Every('nested'..called,1,noop);if called<32 then assert(off)end end;return function()return true end end;assert(p.Every('root',1,noop));eq(called,32);eq(x.DescribePlugin('quota').handles,32);assert(p.Dispose())end)
test('unreadable cancellation result leaves retryable owned handle',function()local n,x,r=plugin();local p=assert(x.RegisterPlugin('hidden','1'));local value=hidden;r.every=function()return function()return value end end;local off=assert(p.Every('job',1,noop));eq(off(),false);eq(x.DescribePlugin('hidden').handles,1);value=true;assert(off());assert(p.Dispose())end)
test('module graph accepts repeated provider groups and copied edges',function()local n=fresh();n.modules={{key='provider',fn=noop},{key='consumer',fn=noop,requires={'provider'}},{key='provider',fn=noop}};local a=n:ModuleDependencyAudit();eq(#a.issues,0);eq(a.groups.provider,2);eq(#a.edges,1);a.edges[1].provider='other';eq(n:ModuleDependencyAudit().edges[1].provider,'provider')end)
test('module graph reports forward, missing and cyclic requirements without invoking functions',function()local n=fresh();local bad=function()error('must not execute')end;n.modules={{key='a',fn=bad,requires={'b'}},{key='b',fn=bad,requires={'a','missing'}}};local a=n:ModuleDependencyAudit();eq(#a.issues,3);eq(#a.edges,3);assert(table.concat(a.issues,' '):find('cycle',1,true))end)
test('keyboard label survives throwing parent and region accessors',function()local n=fresh();loadmod(n,'WindowKeys');local b=frame();b.GetRegions=function()error('forbidden')end;b.GetParent=function()error('forbidden')end;eq(n.WindowKeysLabel(b),'Button');eq(n.WindowKeysLabel(hidden),nil);b.suiNavLabel='Readable';eq(n.WindowKeysLabel(b),'Readable')end)
test('keyboard label skips secret region but reads visible readable font string',function()local n=fresh();loadmod(n,'WindowKeys');local b=frame();local fs=frame();fs:Show();fs.IsObjectType=function(_,kind)return kind=='FontString'end;fs.GetText=function()return 'Label'end;b.GetRegions=function()return hidden,fs end;eq(n.WindowKeysLabel(b),'Label')end)
local function excerpt(n,file,a,b)
 local f=assert(io.open('FantasyGlassUI/'..file..'.lua'));local s=f:read('*a');f:close();local i=assert(s:find(a,1,true));local j=assert(s:find(b,i+#a,true));assert((loadstring or load)('local ns=...\n'..s:sub(i,j-1)))(n)
end
test('optional dependency declarations remain non-gating and audited',function()
 local n=fresh();excerpt(n,'Core','function ns:NewModule','-- Bag helpers');n:NewModule('consumer',noop,nil,{'provider'});n:NewModule('provider',noop);local a=n:ModuleDependencyAudit();eq(#a.issues,0);eq(#a.edges,0);eq(#a.optional,1);eq(a.optional[1].provider,'provider');assert(n:StartFeature(n.modules[1]));eq(n.startupStatus.consumer.state,'loaded')
end)
test('dependency declaration rejects duplicates across optional and hard lists',function()local n=fresh();excerpt(n,'Core','function ns:NewModule','-- Bag helpers');assert(not pcall(n.NewModule,n,'consumer',noop,{'provider'},{'provider'}));eq(#n.modules,0);assert(not pcall(n.NewModule,n,'consumer',noop,nil,{'consumer'}));eq(#n.modules,0)end)
test('dependency declaration audit reports absent optional provider',function()local n=fresh();excerpt(n,'Core','function ns:NewModule','-- Bag helpers');n:NewModule('consumer',noop,nil,{'absent'});local a=n:ModuleDependencyAudit();eq(#a.issues,1);eq(#a.optional,1);assert(n:StartFeature(n.modules[1]))end)
test('shared planner helpers retain number, text and setting semantics',function()local n=fresh();n.Trim=function(s)return s:match('^%s*(.-)%s*$')end;excerpt(n,'PlannerRecorders','function ns.PlannerReadNumber','-- Which of the choices');eq(n.PlannerReadNumber(42),42);eq(n.PlannerReadNumber('42'),nil);eq(n.PlannerCleanText(' A|B@C '),'A B C');eq(n.PlannerCleanText(hidden),nil);eq(n.PlannerSettingOn('flag'),true);n.db.flag=false;eq(n.PlannerSettingOn('flag'),false)end)
test('Russian mail and talent counts preserve a numeric placeholder',function()local n=fresh();n.locales={};FantasyGlassUI=n;assert(loadfile('FantasyGlassUI_Locales/Locales.lua'))();excerpt(n,'Skin','function ns:TrN','-- Which language');n.seenStrings={};n.activeLocale='ruRU';n.L=n.locales.ruRU;for _,key in ipairs({'%d letter emptied','%d talent point to spend','%d piece missing'})do for _,entry in ipairs({{0,3},{1,1},{2,2},{11,3},{21,1},{24,2}})do local got=n:TrN(entry[1],key,key..'s');eq(got,n.pluralRussian[key][entry[2]]);assert(string.format(got,entry[1]):find(tostring(entry[1]),1,true))end end end)
print(total..' closure tests passed')
