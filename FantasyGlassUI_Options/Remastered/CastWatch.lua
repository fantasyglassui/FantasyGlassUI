local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.castWatch=B
local p,owner,draw,observe
local units={"target","focus","boss1","player"}
local labels={"Target","Focus","Boss 1","Player"}
local keys={"watchMode","watchSpells","plateFilter","castPriority"}
local function stage()
    for _,k in ipairs(keys) do S.edit(W.hub.draft,k,B.work.values[k]) end
end
local function update()
    S.edit(B.work,"watchSpells",table.concat(B.ids,","))
    draw()
end
local function add(id)
    if not id then p.note:SetText("Enter a positive whole spell ID.") return end
    if #B.ids>=8 then p.note:SetText("Remove an entry first. Eight spells fit.") return end
    for _,n in ipairs(B.ids) do if id==n then p.note:SetText("That spell is already watched.") return end end
    B.ids[#B.ids+1]=id
    p.input:ClearFocus() p.input:SetText("")
    update()
end
local function enter()
    local list=S.spellList(p.input:GetText())
    add(list and #list==1 and list[1] or nil)
end
local function clear()
    B.casts={}
    for _,b in ipairs(p.casts) do b:Hide() b.title:SetText("") b.row=nil end
    p.note:SetText("Casts changed. Refresh the snapshot before adding a spell.")
end
local function adopt(self)
    local c=self.row
    if not c or not c.id then return end
    local now=F.encounter.observeCast(c.unit)
    if not now or now.id~=c.id or now.start~=c.start or now.finish~=c.finish or now.channel~=c.channel then return clear() end
    add(c.id)
end
local notes={Off="The list is saved with this character. Choose Mark, First or Only to use it.",
    Mark="Stars identify watched spells. The normal filter and priority stay in effect.",
    First="Watched spells sort first in the hostile list, after filtering. Unit cast bars also mark matches.",
    Only="Hostile warnings without a watched ID are hidden. Unit cast bars still show other casts."}
draw=function()
    local v=B.work.values
    for _,key in ipairs({"watchMode","plateFilter","castPriority"}) do
        p[key].caption:SetText(T(S.display(key,v[key])))
    end
    p.note:SetText(v.watchMode=="Only" and #B.ids==0 and "Empty watch list. Only would hide all hostile warnings." or notes[v.watchMode])
    p.count:SetText(T("Watched spells").."     "..#B.ids.." / 8")
    for i,b in ipairs(p.entries) do
        local id=B.ids[i]
        if id then b.caption:SetText("#"..id.."        "..T("Remove")) b:Show() else b:Hide() b.caption:SetText("") end
    end
    for i,b in ipairs(p.casts) do
        local c=B.casts[i]
        b.row=c
        if c then
            local match=F.warnings.watched(c,v)
            b.title:SetText((match and "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:0|t  " or "")..c.name)
            b.value:SetText(c.id and "#"..c.id or "—")
            b.detail:SetText(T(labels[i]).."    /    "..T(c.channel and "Channel" or "Cast").."    ·    "..T(c.flag))
            b:highlight(match) b:Show()
        else b:Hide() end
    end
end
observe=function()
    clear()
    local n=0
    for _,unit in ipairs(units) do
        local c=C.get(UnitExists,unit)==true and F.encounter.observeCast(unit)
        n=n+1
        if c then c.unit=unit B.casts[n]=c end
    end
    draw()
end
local function build()
    p=U.panel(1120,674) B.panel=p
    F.art.heading(p,422,T("Cast watch"),"masthead")
    p.refresh=U.button(p,456,16,156,44,T("Snapshot"),observe)
    p.studio=U.button(p,623,16,173,44,T("Cast studio"),function() stage() W.open(W.hub,F.castStudio) end)
    p.review=U.previewButton(p,807,16,145,44,T("Review"),function() stage() W.back("Review") end)
    p.cancel=U.button(p,963,16,133,44,T("Cancel"),function() W.back("Layout") end)
    p.count=U.label(p,24,87,382,40,"","headline")
    U.rect(p,24,136,231,46,{.016,.031,.055})
    p.input=U.box(p,38,136,207,46,"EditBox")
    p.input:SetFontObject(GameFontHighlight) p.input:SetAutoFocus(false) p.input:SetMaxLetters(12)
    p.input:SetScript("OnEnterPressed",enter)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    p.add=U.button(p,267,136,159,46,T("Add ID"),enter)
    p.entries,p.casts={},{}
    for i=1,8 do
        local b=U.button(p,24,194+(i-1)*49,402,43,"",function(self) table.remove(B.ids,self.index) update() end)
        b.index=i p.entries[i]=b
    end
    for i,k in ipairs({"watchMode","plateFilter","castPriority"}) do
        local x=457+(i-1)*217
        U.label(p,x,90,201,36,T(i==1 and "Watch mode" or S.fields[k].label),"copy",muted)
        local b=U.button(p,x,136,205,46,"",function(self) S.next(B.work,self.key) draw() end)
        b.key=k p[k]=b
    end
    U.label(p,458,198,636,47,"Choose a cast with a readable ID or enter its number on the left.","copy",muted)
    for i=1,4 do
        local b=U.button(p,458,251+(i-1)*81,638,71,"",adopt)
        b.title=U.label(b,16,3,420,34,"","subhead")
        b.detail=U.label(b,16,37,420,30,"","lead",muted)
        b.value=U.label(b,440,0,179,71,"","subhead",amber,"RIGHT")
        p.casts[i]=b
    end
    p.note=U.label(p,24,599,1072,56,"","copy",muted)
end
owner=R.register("CastWatch",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"PLAYER_TARGET_CHANGED","PLAYER_FOCUS_CHANGED","PLAYER_ENTERING_WORLD","INSTANCE_ENCOUNTER_ENGAGE_UNIT"}) do R.on(o,ev,clear) end
    for _,suffix in ipairs({"START","STOP","CHANNEL_START","CHANNEL_STOP","DELAYED","CHANNEL_UPDATE","FAILED","INTERRUPTED","INTERRUPTIBLE","NOT_INTERRUPTIBLE"}) do
        R.on(o,"UNIT_SPELLCAST_"..suffix,function(_,u)
            if C.hidden(u) or u=="player" or u=="target" or u=="focus" or u=="boss1" then clear() end
        end)
    end
end})
function B.open(hub,arg)
    if not p then build() end
    B.work=F.copy(hub.draft)
    B.ids=S.spellList(B.work.values.watchSpells)
    F.art.panel(p,F.style.forView(S.effective(B.work.values)))
    assert(R.start(owner)) observe()
    if type(arg)=="string" and arg:match("^%d+$") then p.input:SetText(arg) end
end
function B.release()
    R.stop(owner,"Dormant") clear() p.input:ClearFocus() p.input:SetText("")
    B.work,B.casts,B.ids=nil,nil,nil
end
