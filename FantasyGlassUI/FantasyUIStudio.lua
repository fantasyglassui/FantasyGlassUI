local _,ns=...; local H,R,S,A=ns.roadmap,ns.nextRuntime,ns.fantasy15,ns.api
local U={}; S.studio=U
local function T(v) return ns.Tr and ns:Tr(v) or v end
function U.layout(id,panels)
    if not H.key(id) or type(panels)~='table' or #panels>16 then return nil,'invalid layout' end; local out,seen={},{}; for _,p in ipairs(panels) do if type(p)~='table' or not H.key(p.id) or seen[p.id] or not H.num(p.x,0,1) or not H.num(p.y,0,1) or not H.num(p.w,.01,1) or not H.num(p.h,.01,1) or p.x+p.w>1.000001 or p.y+p.h>1.000001 then return nil,'invalid panel' end; seen[p.id]=true; out[#out+1]={id=p.id,x=p.x,y=p.y,w=p.w,h=p.h} end; return S.put('layouts',id,out,24)
end
function U.collisions(id) local t=S.store('layouts'); local a=t and t[id]; if not a then return nil,'unknown layout' end; local out={}; for i,p in ipairs(a) do for j=i+1,#a do local q=a[j]; if p.x<q.x+q.w and q.x<p.x+p.w and p.y<q.y+q.h and q.y<p.y+p.h then out[#out+1]={first=p.id,second=q.id} end end end; return out end
function U.mode(mode) if mode~='normal' and mode~='streamer' and mode~='cinematic' then return nil,'invalid mode' end; return S.put('studio','mode',mode,8) end
local panel,fields,output
local function printResult(v,e) if not v then H.say(e or 'Unavailable'); return end; local n=0; local function visit(x,k,d) if n>=40 then return end; if type(x)=='table' and d<3 then for key,val in pairs(x) do visit(val,k..'.'..tostring(key),d+1) end elseif type(x)~='table' then n=n+1; H.say(k..': '..tostring(x)) end end; visit(v,'fg15',0); if v==true then H.say('OK') end end
function U.show()
    if R.inCombat() then return nil,'outside combat only' end
    if not panel then
        panel=CreateFrame('Frame',nil,UIParent,ns.template); panel:SetSize(510,350); panel:SetPoint('CENTER'); panel:SetClampedToScreen(true); panel:SetFrameStrata('DIALOG'); A.Style(panel)
        local title=panel:CreateFontString(nil,'OVERLAY'); title:SetPoint('TOPLEFT',16,-14); A.StyleText(title,16,true); title:SetText(T('Fantasy Rule Studio — alerts only'))
        local close=CreateFrame('Button',nil,panel,'UIPanelCloseButton'); close:SetPoint('TOPRIGHT'); fields={}
        local labels={{'Rule ID','bags-low'},{'Source: bags / fps / gold','bags'},{'Operator: lt / le / gt / ge / eq','lt'},{'Threshold','5'},{'Cooldown seconds','30'},{'Alert message','Bag space is low'}}
        for i,v in ipairs(labels) do local l=panel:CreateFontString(nil,'OVERLAY'); l:SetPoint('TOPLEFT',16,-42-(i-1)*38); A.StyleText(l,12); l:SetText(T(v[1])); local e=CreateFrame('EditBox',nil,panel,'InputBoxTemplate'); e:SetSize(230,24); e:SetPoint('TOPLEFT',260,-37-(i-1)*38); e:SetAutoFocus(false); e:SetMaxLetters(160); e:SetText(v[2]); fields[i]=e end
        output=panel:CreateFontString(nil,'OVERLAY'); output:SetPoint('BOTTOMLEFT',16,48); A.StyleText(output,12); output:SetText(T('Rules require explicit enablement.'))
        local save=CreateFrame('Button',nil,panel,'UIPanelButtonTemplate'); save:SetPoint('BOTTOMRIGHT',-16,14); save:SetSize(120,26); save:SetText(T('Save rule')); save:SetScript('OnClick',function() if R.inCombat() then return end; local ok,e=S.rules.save(fields[1]:GetText(),{source=fields[2]:GetText(),op=fields[3]:GetText(),threshold=tonumber(fields[4]:GetText()),cooldown=tonumber(fields[5]:GetText()),message=fields[6]:GetText()}); output:SetText(T(ok and 'Rule saved. Enable via /fgui fg15 enable rules.' or e or 'Unavailable')) end)
    end; panel:Show(); return true
end
local modules={rules='fg15rules',atlas='fg15atlas'}
local function command(arg)
    local cmd,rest=(arg or ''):match('^%s*(%S*)%s*(.-)%s*$'); local a={}; for x in rest:gmatch('%S+') do a[#a+1]=x end
    if cmd=='' or cmd=='rules' then printResult(U.show())
    elseif cmd=='enable' or cmd=='disable' then local key=a[1]; local on=cmd=='enable'; if not modules[key] then H.say('Choose rules or atlas'); return end; if R.inCombat() then H.say('Outside combat only'); return end; if on then local ok,e=H.enable(modules[key]); if not ok then printResult(ok,e); return end; H.start() else local ok,e=H.disable(modules[key]); if not ok then printResult(ok,e); return end end; printResult(S.flag(key,on)==on)
    elseif cmd=='report' then printResult(S.report()) elseif cmd=='list' then printResult(S.rules.list()) elseif cmd=='remove' then printResult(S.rules.remove(a[1]))
    elseif cmd=='observe' then local k,label=rest:match('^(%S+)%s+(.+)$'); printResult(S.atlas.here(k,label)) elseif cmd=='atlas' then printResult(S.atlas.list(tonumber(a[1]),a[2]))
    elseif cmd=='inventory' then local ok,e=S.inventory.scan(); if ok then printResult(S.inventory.summary()) else printResult(ok,e) end
    elseif cmd=='ledger' then printResult(S.market.statement()) elseif cmd=='record' then printResult(S.market.record(a[1],tonumber(a[2]),tonumber(a[3]),tonumber(a[4])))
    elseif cmd=='coach' then printResult(S.coach.review(tonumber(a[1]))) elseif cmd=='advisor' then printResult(S.advisor.recommend(tonumber(a[1]) or 30,a[2] or 'gold'))
    elseif cmd=='library' then printResult(S.nexus.list(a[1])) elseif cmd=='backup' then printResult(S.backup(a[1])) elseif cmd=='restore' then printResult(S.restore(a[1]))
    else H.say('fg15: rules, enable rules|atlas, disable rules|atlas, list, remove ID, report, observe KIND LABEL, atlas MAP KIND, inventory, record KIND COPPER ITEM QTY, ledger, coach INDEX, advisor MINUTES GOAL, library, backup SECTION, restore SECTION') end
end
A.RegisterCommand('fg15',command,'15.x advisory tools; /fgui fg15 help'); A.RegisterToolWindow('Fantasy Rule Studio',U.show,{id='fgui:rules',category='The add-on itself'})
A.Fantasy15={version=1,Report=S.report,Recommend=S.advisor.recommend,Rules={Save=S.rules.save,List=S.rules.list,Remove=S.rules.remove},Atlas={Observe=S.atlas.observe,List=S.atlas.list,Grid=S.atlas.grid},Market={Statement=S.market.statement,BreakEven=S.market.breakEven},Coach={Review=S.coach.review},Inventory={Summary=S.inventory.summary},Studio={Layout=U.layout,Collisions=U.collisions},Nexus={Register=S.nexus.negotiate,Publish=S.nexus.publish,List=S.nexus.list,Export=S.nexus.export}}
