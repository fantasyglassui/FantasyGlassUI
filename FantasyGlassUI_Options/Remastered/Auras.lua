local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client
local B={}
F.auraStudio=B
local p,owner,draw
local M=F.readouts
local muted={.7,.83,.93}
local keys={"auraView","auraOrder","auraFilter","auraCount","auraClock","auraUrgency"}
local function example()
    local names=B.unit=="player" and {"Prism Ward","Northwind","Hearthlight","Starlit Path","Dawn Veil","Sunrise","Ice Bloom"}
        or {"Frostbite","Sun Brand","Glass Shards","Fracture","Moon Dust","Cinders","Nightfall"}
    local result={}
    for i,name in ipairs(names) do
        result[i]={name=name,icon=F.style.root..({"gem_snow","gem_flame","gem_hex","gem_diamond","gem_star","gem_lantern","gem_tear"})[i],
            applications=({1,2,4,1,1,3,1})[i],sourceUnit=i%2==1 and "player" or "party1",
            spellId=900000+i,expirationTime=i==4 and 0 or C.now()+({42,8,17,0,146,4,6})[i]}
    end
    return result
end
local function clear()
    B.list=nil
    for _,b in ipairs(p.rows) do
        b:Hide() b.icon:SetTexture(nil) b.name:SetText("") b.hint:SetText("") b.timer:SetText("")
    end
    p.next:Hide() p.prev:Hide() p.page:SetText("")
end
local function choose(self)
    if not B.list or B.sample then return end
    local r=B.list[self.index]
    if not r or not r.spell then p.note:SetText("Spell ID unavailable.") return end
    local now=M.scan(B.unit,B.work.values,nil,true)[self.index]
    if not now or r.spell~=now.spell then clear() p.note:SetText("Aura changed. Refresh to inspect.") return end
    S.edit(B.work,"auraPin",B.work.values.auraPin==r.spell and 0 or r.spell)
    B.page=1
    draw()
end
local function refresh()
    B.page=1
    draw()
end
draw=function()
    clear()
    local v=B.work.values
    local s=F.style.forView(S.effective(v))
    F.art.panel(p,s)
    p.sample:highlight(B.sample) p.live:highlight(not B.sample)
    p.unit.caption:SetText(T(B.unit=="player" and "Buffs" or "Debuffs"))
    p.mine:highlight(v.targetMine)
    p.mine.caption:SetText(T("My debuffs").."   /   "..S.display("targetMine",v.targetMine))
    p.pin.caption:SetText(T("Pinned spell").."    /    "..S.display("auraPin",v.auraPin))
    for i,key in ipairs(keys) do
        p.settings[i].value:SetText(T(S.display(key,v[key])))
        p.settings[i]:highlight(v[key]~=W.hub.draft.values[key])
    end
    local mock=B.sample and example()
    local list=M.scan(B.unit,v,mock,true)
    B.list=list
    local n=#list
    local pages=math.max(1,math.ceil(n/5))
    B.page=math.min(pages,math.max(1,B.page))
    p.page:SetText(B.page.." / "..pages)
    if B.page>1 then p.prev:Show() end
    if B.page<pages then p.next:Show() end
    local clock=C.number(GetTime)
    for i,b in ipairs(p.rows) do
        local k=(B.page-1)*5+i
        local r=list[k]
        if r then
            b.index=k
            b.icon:SetTexture(r.icon)
            b.name:SetText(r.name or T("Unknown"))
            b.hint:SetText((r.own and "Mine" or "—").."   /   "..(r.stacks and r.stacks>1 and r.stacks.." stacks" or "—")..
                (not B.sample and r.spell and "   /   "..r.spell or ""))
            b.tag:SetText((r.pinned and "* " or "")..(k<=v.auraCount and "#"..k or "…"))
            b.timer:SetText(clock and r.finish and M.timer(math.max(0,r.finish-clock),v) or "—")
            b:highlight(r.pinned)
            b:Show()
        end
    end
    local name=B.unit=="player" and T("Player") or T("Target")
    p.status:SetText(name.."   /   "..n.." matches   /   "..math.min(v.auraCount,n).." preview slots")
    p.note:SetText(n==0 and "No readable matches. Try All or Sample." or B.sample and
        "Fictional effects. Use Snapshot to pin a readable spell." or "At refresh. Select a spell to pin or unpin it after filtering.")
end
local function build()
    p=U.panel(1088,680)
    B.panel=p
    F.art.heading(p,390,T("Aura studio"),"masthead")
    p.sample=U.button(p,445,16,133,44,T("Sample"),function() B.sample=true refresh() end)
    p.live=U.button(p,587,16,150,44,T("Snapshot"),function() B.sample=false refresh() end)
    p.unit=U.button(p,746,16,159,44,"",function() B.unit=B.unit=="player" and "target" or "player" refresh() end)
    p.refresh=U.button(p,914,16,150,44,T("Refresh"),refresh)
    U.label(p,26,80,375,47,T("Aura strip"),"headline")
    p.status=U.label(p,445,80,618,47,"","entry",muted)
    p.settings,p.rows={},{}
    for i,key in ipairs(keys) do
        local b=U.button(p,24,133+(i-1)*62,393,54,"",function(self) S.next(B.work,self.key) refresh() end)
        b.key=key
        U.label(b,14,1,210,50,T(S.fields[key].label),"copy")
        b.value=U.label(b,225,1,150,50,"","copy",muted,"RIGHT")
        p.settings[i]=b
    end
    p.mine=U.button(p,247,507,170,49,"",function() S.next(B.work,"targetMine") B.unit="target" refresh() end)
    p.pin=U.button(p,24,507,214,49,"",function() S.edit(B.work,"auraPin",0) refresh() end)
    for i=1,5 do
        local b=U.button(p,445,133+(i-1)*74,619,66,"",choose)
        b.icon=b:CreateTexture(nil,"ARTWORK")
        W.move(b.icon,b,14,9) b.icon:SetSize(48,48)
        b.name=U.label(b,77,4,364,31,"","entry")
        b.hint=U.label(b,77,33,364,28,"","label",muted)
        b.tag=U.label(b,442,0,70,66,"","entry",{1,.82,.45},"CENTER")
        b.timer=U.label(b,515,0,85,66,"","subhead",nil,"RIGHT")
        p.rows[i]=b
    end
    p.prev=U.button(p,445,507,140,49,T("Previous"),function() B.page=B.page-1 draw() end)
    p.page=U.label(p,597,507,303,49,"","copy",muted,"CENTER")
    p.next=U.button(p,924,507,140,49,T("Next"),function() B.page=B.page+1 draw() end)
    p.note=U.label(p,445,560,620,45,"","lead",muted)
    U.label(p,24,560,390,45,"Select Pinned spell to clear the pin.","lead",muted)
    p.cancel=U.button(p,24,611,150,46,T("Cancel"),function() W.back("Layout") end)
    U.label(p,193,606,395,57,"Enable the HUD and strip for live use. Up to 12 entries are checked.","lead",muted)
    p.priority=U.button(p,601,611,239,46,T("Aura priorities"),function()
        for _,k in ipairs(keys) do S.edit(W.hub.draft,k,B.work.values[k]) end
        S.edit(W.hub.draft,"auraPin",B.work.values.auraPin)
        S.edit(W.hub.draft,"targetMine",B.work.values.targetMine)
        W.open(W.hub,F.auraWatch,B.unit)
    end)
    p.review=U.previewButton(p,851,611,213,46,T("Review"),function()
        for _,k in ipairs(keys) do S.edit(W.hub.draft,k,B.work.values[k]) end
        S.edit(W.hub.draft,"auraPin",B.work.values.auraPin)
        S.edit(W.hub.draft,"targetMine",B.work.values.targetMine)
        W.back("Review")
    end)
end
owner=R.register("AuraStudio",{wanted=function() return W.active==B end,
    start=function(o)
        for _,ev in ipairs({"UNIT_AURA","PLAYER_TARGET_CHANGED","PLAYER_ENTERING_WORLD"}) do
            R.on(o,ev,function(event,unit)
                if B.sample or not B.list or event=="UNIT_AURA" and (C.hidden(unit) or unit~=B.unit)
                    or event=="PLAYER_TARGET_CHANGED" and B.unit=="player" then return end
                clear() p.status:SetText("Snapshot expired") p.note:SetText("Refresh to inspect the current effects.")
            end)
        end
    end})
function B.open(hub,query)
    if not p then build() end
    B.work,B.sample,B.unit=F.copy(hub.draft),query~="live" and query~="target",query=="target" and "target" or "player"
    assert(R.start(owner))
    refresh()
end
function B.release()
    R.stop(owner,"Dormant")
    clear()
    B.work=nil
end
