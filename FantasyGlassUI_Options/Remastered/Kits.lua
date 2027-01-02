local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.kitView=B
local p,owner,draw,refresh
local I,G,D=F.index,F.comparison,F.store
local function disarm()
    B.pending=nil
    p.save.caption:SetText(T(B.all and B.all[B.index] and "Replace" or "Save"))
    p.remove.caption:SetText(T("Remove"))
end
local function clear(msg)
    B.all,B.ref,B.snapshot,B.entries,B.who=nil,nil,nil,nil,nil
    disarm()
    for _,b in ipairs(p.rows) do b:Hide() b.slot=nil b.current:SetText("") b.was:SetText("") end
    for _,b in ipairs(p.slots) do b:Hide() b.caption:SetText("") end
    for _,b in ipairs({p.next,p.save,p.remove,p.input,p.filter}) do b:Hide() end
    p.status:SetText("") p.page:SetText("") p.note:SetText(msg or "")
end
local function stale() clear("Equipment or saved kit changed. Refresh to compare again.") end
local function read(slot)
    local r=I.equipped(slot)
    if not r then return end
    local _,wear=G.condition(slot)
    return {id=r.id,level=I.level(r),wear=wear}
end
local function equal(a,b)
    return a==b or a and b and a.id==b.id and a.level==b.level and a.wear==b.wear
end
local function valid()
    local all,ref=D.kits()
    if not all or B.ref~=ref or not B.snapshot or B.who~=C.character() then return false end
    for _,s in ipairs(G.slots) do
        if not equal(read(s[1]),B.snapshot[s[1]]) then return false end
    end
    return true
end
local function write(remove)
    p.input:ClearFocus()
    if not valid() then return stale() end
    local name=p.input:GetText()
    if not remove and not F.clean(name,36) then p.note:SetText("Choose a name up to 36 bytes.") return end
    if not B.pending or B.pending.remove~=remove or B.pending.name~=name then
        disarm() B.pending={name=name,remove=remove}
        local b=remove and p.remove or p.save
        b.caption:SetText(T("Confirm"))
        p.note:SetText(remove and "Confirm removal of the selected saved snapshot." or "Confirm saving the current visible item readings to this slot. Any previous snapshot here will be replaced.")
        return
    end
    local entry
    if not remove then entry={name=name,slots=B.snapshot} end
    local ok,why=D.putKit(B.index,entry,B.ref,B.who)
    if ok then refresh() else clear(why) end
end
local function describe(r)
    if not r then return "—" end
    return "#"..r.id.."     /     "..(r.level or "?").."     /     "..(r.wear and math.floor(r.wear*100+.5).."%" or "?")
end
draw=function()
    disarm()
    local old=B.all[B.index]
    local list,changed,known={},0,0
    for _,s in ipairs(G.slots) do
        local a,b=old and old.slots[s[1]],B.snapshot[s[1]]
        local diff=a and b and not equal(a,b)
        if a and b then known=known+1 end
        if diff then changed=changed+1 end
        if not B.filter or diff then list[#list+1]={slot=s[1],label=s[2],a=a,b=b} end
    end
    B.entries=list
    local pages=math.max(1,math.ceil(#list/7)) B.page=math.min(B.page,pages)
    for i,b in ipairs(p.slots) do
        b.caption:SetText(i.."   "..(B.all[i] and B.all[i].name or T("Empty")))
        b:highlight(i==B.index) b:Show()
    end
    p.filter:highlight(B.filter)
    if old then
        p.status:SetText(known.."  "..T("Comparable").."     /     "..changed.."  "..T("Changed"))
        p.remove:Show() p.filter:Show()
    else p.status:SetText("Save current equipment to compare later.") p.remove:Hide() p.filter:Hide() end
    if next(B.snapshot) then p.save:Show() p.input:Show() else p.save:Hide() p.input:Hide() end
    p.page:SetText(T("Page").."   "..B.page.." / "..pages) p.page:Show()
    if pages>1 then p.next:Show() else p.next:Hide() end
    for i,b in ipairs(p.rows) do
        local r=list[7*(B.page-1)+i]
        if r then
            b.slot=r.slot b.title:SetText(T(r.label)) b.was:SetText(describe(r.a)) b.current:SetText(describe(r.b))
            local value="—"
            if r.a and r.b then
                if r.a.id~=r.b.id then value=T("Item changed")
                elseif r.a.level and r.b.level and r.a.level~=r.b.level then value=string.format("%+.1f",r.b.level-r.a.level)
                elseif r.a.wear and r.b.wear and r.a.wear~=r.b.wear then value=string.format("%+.1f pp",100*(r.b.wear-r.a.wear))
                elseif not equal(r.a,r.b) then value="?" else value="=" end
            end
            b.diff:SetText(value) b:Show()
        else b.slot=nil b:Hide() end
    end
    p.note:SetText(not next(B.snapshot) and "No equipment IDs available. Refresh after equipping an item or checking the client." or
        "Item ID / level / durability. Select a row to compare candidates. Missing slots are excluded. Matching readings do not establish identical variants.")
end
local function select(i)
    B.index,B.page,B.filter=i,1,false
    p.input:SetText(B.all[i] and B.all[i].name or T("Snapshot").." "..i)
    draw()
end
refresh=function()
    clear()
    B.all,B.ref=D.kits()
    if not B.all then return clear("Unreadable snapshot library preserved.") end
    B.snapshot,B.who={},F.character
    for _,s in ipairs(G.slots) do B.snapshot[s[1]]=read(s[1]) end
    select(B.index)
end
local function build()
    p=U.panel(1140,704) B.panel=p
    F.art.heading(p,425,T("Gear snapshots"),"masthead")
    p.filter=U.button(p,459,16,223,44,T("Changes only"),function() B.filter=not B.filter B.page=1 draw() end)
    p.refresh=U.button(p,694,16,196,44,T("Refresh"),refresh)
    p.back=U.button(p,902,16,213,44,T("Back"),function() W.back("Field") end)
    p.slots,p.rows={},{}
    for i=1,6 do
        local b=U.button(p,24+(i-1)*183,83,175,47,"",function(self) select(self.index) end)
        b.index=i p.slots[i]=b
    end
    p.status=U.label(p,24,138,416,48,"","copy",muted)
    U.rect(p,451,142,301,42,{.016,.031,.057})
    p.input=U.box(p,463,142,277,42,"EditBox") p.input:SetFontObject(GameFontHighlight)
    p.input:SetAutoFocus(false) p.input:SetMaxLetters(36)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    p.save=U.button(p,762,142,171,42,"",function() write(false) end)
    p.remove=U.button(p,944,142,171,42,T("Remove"),function() write(true) end)
    p.input:SetScript("OnTextChanged",disarm)
    for _,a in ipairs({{40,"Slot"},{208,"Saved"},{571,"Current"},{934,"Change"}}) do U.label(p,a[1],194,165,36,T(a[2]),"copy",muted) end
    for i=1,7 do
        local b=U.button(p,24,234+(i-1)*50,1091,44,"",function(self)
            if not valid() then return stale() end
            W.open(W.hub,G,tostring(self.slot))
        end)
        b.title=U.label(b,16,0,155,44,"","copy")
        b.was=U.label(b,184,0,345,44,"","copy",muted)
        b.current=U.label(b,547,0,345,44,"","copy")
        b.diff=U.label(b,910,0,165,44,"","copy",amber)
        p.rows[i]=b
    end
    p.note=U.label(p,24,592,701,89,"","copy",muted)
    p.page=U.label(p,759,614,167,44,"","copy")
    p.next=U.button(p,931,613,184,48,T("Next"),function() B.page=B.page%math.ceil(#B.entries/7)+1 draw() end)
end
owner=R.register("Kits",{wanted=function() return W.active==B end,start=function(o)
    for _,event in ipairs({"PLAYER_EQUIPMENT_CHANGED","UPDATE_INVENTORY_DURABILITY","PLAYER_ENTERING_WORLD","@kits"}) do R.on(o,event,stale) end
end})
function B.open(hub)
    if not p then build() end
    B.index=1 F.art.panel(p,F.style.forView(S.effective(hub.draft.values))) assert(R.start(owner)) refresh()
end
function B.release() clear() p.input:ClearFocus() p.input:SetText("") R.stop(owner,"Dormant") end
