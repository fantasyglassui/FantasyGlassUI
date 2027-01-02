local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.auraWatch=B
local p,owner,draw
local M=F.readouts
local function stage()
    for _,k in ipairs({"auraPriority","auraList"}) do S.edit(W.hub.draft,k,B.work.values[k]) end
end
local function expire()
    B.rows=nil p.next:Hide()
    for _,b in ipairs(p.rows) do b:Hide() b.row=nil b.name:SetText("") b.icon:SetTexture(nil) end
    p.count:SetText("") p.note:SetText("Aura snapshot expired. Refresh to inspect current effects.")
end
local function scan()
    local v=F.copy(B.work.values)
    -- The source browser must still offer new entries while Only is selected.
    v.auraPriority="Off"
    return M.scan(B.unit,v,nil,true)
end
local function refresh()
    B.page=1 B.rows=scan() draw()
end
local function update()
    S.edit(B.work,"auraList",table.concat(B.ids,","))
    draw()
end
local function add(n)
    if not n then p.note:SetText("Enter one positive whole spell ID.") return end
    for _,id in ipairs(B.ids) do if id==n then p.note:SetText("Already on the list.") return end end
    if #B.ids>=8 then p.note:SetText("Remove an entry before adding another spell.") return end
    B.ids[#B.ids+1]=n
    p.input:SetText("") p.input:ClearFocus() update()
end
local function enter()
    local ids=S.spellList(p.input:GetText())
    add(ids and #ids==1 and ids[1] or nil)
end
local function adopt(self)
    local old=self.row
    if not B.rows or not old or not old.spell then p.note:SetText("Spell ID unavailable.") return end
    local now=scan()[self.pos]
    if not now or now.index~=old.index or now.spell~=old.spell or now.finish~=old.finish or now.own~=old.own or now.stacks~=old.stacks then
        return expire()
    end
    add(old.spell)
end
local modes={Off="The list is saved without changing the aura strip.",Mark="Show each matching spell's rank without changing its order.",
    First="Show the pin first, then listed spells in rank order, then other eligible effects.",
    Only="Show listed effects only. A pinned effect must also be listed. Normal filters still apply."}
draw=function()
    local mode=B.work.values.auraPriority
    p.mode.caption:SetText(T("Aura priority").."   /   "..T(mode))
    p.unit.caption:SetText(T(B.unit=="player" and "Player" or "Target"))
    p.title:SetText(T("Priority spells").."   "..#B.ids.." / 8")
    local ranks={}
    for i,b in ipairs(p.entries) do
        local id=B.ids[i]
        if id then
            ranks[id]=i b.caption:SetText(i.."      #"..id) b:Show() p.remove[i]:Show()
            if i>1 then p.raise[i]:Show() else p.raise[i]:Hide() end
        else b:Hide() p.remove[i]:Hide() p.raise[i]:Hide() end
    end
    p.note:SetText(mode=="Only" and #B.ids==0 and "The list is empty. Only would hide every aura." or modes[mode])
    if not B.rows then return end
    p.count:SetText(#B.rows==0 and "No readable effects. Add an ID manually." or T("Snapshot").."    "..B.page.." / "..math.ceil(#B.rows/5))
    for i,b in ipairs(p.rows) do
        b.pos=(B.page-1)*5+i
        local r=B.rows[b.pos] b.row=r
        if r then
            b.icon:SetTexture(r.icon)
            b.name:SetText(r.name or T("Unknown"))
            b.id:SetText((r.spell and "#"..r.spell or "—")..(r.pinned and "    ·    "..T("Pinned spell") or ""))
            b.mark:SetText(ranks[r.spell] and ("|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:0|t "..ranks[r.spell]) or r.spell and "+" or "—")
            b:highlight(ranks[r.spell]~=nil) b:Show()
        else b:Hide() end
    end
    if #B.rows>5 then p.next:Show() else p.next:Hide() end
end
local function build()
    p=U.panel(1136,696) B.panel=p
    F.art.heading(p,364,T("Aura priorities"),"masthead")
    p.mode=U.button(p,401,16,278,44,"",function() S.next(B.work,"auraPriority") draw() end)
    p.unit=U.button(p,690,16,127,44,"",function() B.unit=B.unit=="player" and "target" or "player" refresh() end)
    p.refresh=U.button(p,828,16,144,44,T("Refresh"),refresh)
    p.cancel=U.button(p,983,16,128,44,T("Cancel"),function() W.back("Layout") end)
    p.title=U.label(p,24,80,423,48,"","headline")
    p.count=U.label(p,503,80,602,48,"","entry",muted)
    U.rect(p,24,137,285,47,{.012,.026,.046})
    p.input=U.box(p,36,137,255,47,"EditBox")
    p.input:SetFontObject(GameFontHighlight) p.input:SetAutoFocus(false) p.input:SetMaxLetters(12)
    p.input:SetScript("OnEnterPressed",enter)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    p.add=U.button(p,320,137,149,47,T("Add ID"),enter)
    p.entries,p.raise,p.remove,p.rows={},{},{},{}
    for i=1,8 do
        local y=195+(i-1)*48
        local b=U.button(p,24,y,227,42,"",function(self)
            local id=table.remove(B.ids,self.index) table.insert(B.ids,1,id) update()
        end)
        b.index=i b.helpText="Move this spell to first place." p.entries[i]=b
        b=U.button(p,259,y,79,42,T("Up"),function(self)
            local j=self.index B.ids[j-1],B.ids[j]=B.ids[j],B.ids[j-1] update()
        end)
        b.index=i p.raise[i]=b
        b=U.button(p,346,y,123,42,T("Remove"),function(self) table.remove(B.ids,self.index) update() end)
        b.index=i p.remove[i]=b
    end
    for i=1,5 do
        local b=U.button(p,503,137+(i-1)*78,608,70,"",adopt)
        b.icon=b:CreateTexture(nil,"ARTWORK") W.move(b.icon,b,12,10) b.icon:SetSize(50,50)
        b.name=U.label(b,80,3,421,33,"","entry")
        b.id=U.label(b,80,35,421,31,"","lead",muted)
        b.mark=U.label(b,508,0,78,70,"","subhead",amber,"RIGHT")
        p.rows[i]=b
    end
    p.next=U.button(p,503,532,193,47,T("Next"),function() B.page=B.page%math.ceil(#B.rows/5)+1 draw() end)
    p.studio=U.button(p,710,532,401,47,T("Aura studio"),function() stage() W.open(W.hub,F.auraStudio,B.unit=="target" and "target" or "live") end)
    p.note=U.label(p,24,600,809,70,"","copy",muted)
    p.review=U.previewButton(p,855,611,256,50,T("Review"),function() stage() W.back("Review") end)
end
owner=R.register("AuraWatch",{wanted=function() return W.active==B end,start=function(o)
    R.on(o,"PLAYER_ENTERING_WORLD",expire)
    R.on(o,"PLAYER_TARGET_CHANGED",function() if B.unit=="target" then expire() end end)
    R.on(o,"UNIT_AURA",function(_,unit) if C.hidden(unit) or unit==B.unit then expire() end end)
    local elapsed=0
    p:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if not B.rows or elapsed<.25 then return end
        elapsed=0 local now=C.number(GetTime)
        for _,r in ipairs(B.rows) do if r.finish and (not now or r.finish<=now) then expire() return end end
    end)
end,stop=function() p:SetScript("OnUpdate",nil) end})
function B.open(hub,args)
    if not p then build() end
    B.work,B.unit=F.copy(hub.draft),args=="target" and "target" or "player"
    B.ids=S.spellList(B.work.values.auraList)
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values))) assert(R.start(owner)) refresh()
end
function B.release() R.stop(owner,"Dormant") expire() p.input:ClearFocus() p.input:SetText("") B.work,B.ids=nil,nil end
