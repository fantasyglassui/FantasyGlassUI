local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.cooldownView=B
local p,owner,draw,read
local A=F.actionReadout
local keys={"cooldowns","cooldownStyle","cooldownRail","cooldownCue","cooldownMin"}
local demo={{2,2.4,15},{4,12,60},{5,4.8,8},{7,26,30},{9,45,120},{11,1.3,6},{12,68,90}}
local function empty()
    B.data,B.list,B.at=nil,nil,nil
    for _,row in ipairs(p.rows) do
        row:Hide() row.label:SetText("") row.note:SetText("") row.time:SetText("")
    end
    p.next:Hide() p.page:SetText("")
end
local function invalidate()
    if B.sample or not B.data then return end
    empty()
    p.title:SetText("Snapshot expired. Refresh the current page.")
end
draw=function()
    if not B.data then return end
    local v=B.work.values
    local style=F.style.forView(S.effective(v))
    F.art.panel(p,style)
    local rows={}
    for _,r in ipairs(B.data) do
        local left=r.left-B.offset
        local text,ratio,cue=A.countdown(left,r.span,v)
        if text then rows[#rows+1]={r=r,left=left,text=text,ratio=ratio,urgent=cue} end
    end
    table.sort(rows,function(a,b)
        if B.ending and a.left~=b.left then return a.left<b.left end
        return a.r.slot<b.r.slot
    end)
    B.list=rows
    local pages=math.max(1,math.ceil(#rows/6))
    B.page=math.min(pages,B.page)
    for i,b in ipairs(p.rows) do
        local data=rows[(B.page-1)*6+i]
        if data then
            local r=data.r
            b.label:SetText(T("Slot").." "..r.slot)
            b.note:SetText(string.format("%.1f / %.1f s",data.left,r.span))
            b.time:SetText(data.text)
            b.time:SetTextColor(unpack(data.urgent and amber or style.light))
            if data.ratio then
                b.bar:SetWidth(math.max(1,301*data.ratio))
                U.paint(b.bar,data.urgent and amber or style.accent)
                b.bar:Show() b.track:Show()
            else b.bar:Hide() b.track:Hide() end
            b:Show()
        else b:Hide() end
    end
    p.title:SetText((B.sample and "Sample    + "..B.offset.." s" or "At refresh    /    "..v.actionSource).."    ·    "..#rows.." timers")
    p.sample:highlight(B.sample) p.snapshot:highlight(not B.sample)
    p.sort.caption:SetText(T(B.ending and "Ending" or "Slot"))
    p.page:SetText(B.page.." / "..pages)
    if pages>1 then p.next:Show() else p.next:Hide() end
    if B.sample then p.advance:Show() else p.advance:Hide() end
    for i,k in ipairs(keys) do
        local b=p.options[i]
        b.value:SetText(T(S.display(k,v[k])))
        b:highlight(v[k]~=W.hub.draft.values[k])
    end
end
read=function(sample)
    empty()
    B.sample,B.data,B.page,B.offset=sample,{},1,0
    if sample then
        for _,r in ipairs(demo) do B.data[#B.data+1]={slot=r[1],left=r[2],span=r[3]} end
    else
        for i=1,12 do
            local r=A.inspect(i,B.work.values)
            if r.left and (not r.charges or r.charges==0) then B.data[#B.data+1]=r end
        end
    end
    draw()
end
local function build()
    p=U.panel(1110,652)
    B.panel=p
    F.art.heading(p,425,T("Cooldown studio"),"masthead")
    p.sample=U.button(p,468,16,136,44,T("Sample"),function() read(true) end)
    p.snapshot=U.button(p,614,16,147,44,T("Snapshot"),function() read(false) end)
    p.snapshot.helpText="Read the twelve draft action slots once. No timer is a guarantee that the game will accept an action."
    p.refresh=U.button(p,771,16,138,44,T("Refresh"),function() read(B.sample) end)
    p.cancel=U.button(p,919,16,167,44,T("Cancel"),function() W.back("Layout") end)
    U.label(p,24,86,381,48,T("Action monitor"),"banner")
    p.title=U.label(p,451,86,475,48,"","entry",muted)
    p.sort=U.button(p,937,86,149,42,"",function() B.ending=not B.ending B.page=1 draw() end)
    p.options,p.rows={},{}
    local tips={"Controls the live cooldown text and bar. Enable the HUD and Action monitor separately.",
        "Auto rounds long durations up to minutes. Tenths uses one decimal below ten seconds.",
        "Remaining shrinks the bar as time passes. Elapsed fills it. Off keeps the numeric reading.",
        "An exclamation mark identifies the final seconds. Choose zero to turn it off.",
        "Filter on the original cooldown duration. A long cooldown remains visible down to its last second."}
    for i,key in ipairs(keys) do
        local b=U.button(p,24,150+(i-1)*68,397,59,"",function(self)
            S.next(B.work,self.key)
            if not B.data then read(B.sample) else draw() end
        end)
        b.key,b.helpText=key,tips[i]
        U.label(b,16,0,241,59,T(S.fields[key].label),"copy")
        b.value=U.label(b,253,0,127,59,"","copy",muted,"RIGHT")
        p.options[i]=b
    end
    for i=1,6 do
        local b=U.box(p,451,150+(i-1)*56,635,49)
        U.rect(b,0,0,635,49,{.014,.027,.046})
        b.label=U.label(b,14,0,94,49,"","copy")
        b.note=U.label(b,108,0,301,33,"","lead",muted)
        b.track=U.rect(b,108,33,301,5,{.15,.2,.27},"BORDER")
        b.bar=U.rect(b,108,33,1,5,muted,"ARTWORK")
        b.time=U.label(b,436,0,175,49,"","feature",nil,"RIGHT")
        p.rows[i]=b
    end
    p.advance=U.button(p,450,503,165,45,"+ 1 s",function() B.offset=(B.offset+1)%71 draw() end)
    p.page=U.label(p,708,503,172,45,"","copy",muted,"CENTER")
    p.next=U.button(p,918,503,168,45,T("Next"),function() B.page=B.page%math.ceil(#B.list/6)+1 draw() end)
    p.casts=U.button(p,228,503,193,45,T("Cast studio"),function()
        for _,k in ipairs(keys) do S.edit(W.hub.draft,k,B.work.values[k]) end
        W.open(W.hub,F.castStudio)
    end)
    p.actions=U.button(p,24,503,193,45,T("Action review"),function()
        for _,k in ipairs(keys) do S.edit(W.hub.draft,k,B.work.values[k]) end
        W.open(W.hub,F.actionView)
    end)
    U.label(p,24,563,832,62,"Sample uses fictional timers. Snapshot shows the last observation. Enable cooldown text, the action monitor and the HUD for live timers.","copy",muted)
    p.review=U.previewButton(p,876,574,210,49,T("Review"),function()
        for _,k in ipairs(keys) do S.edit(W.hub.draft,k,B.work.values[k]) end
        W.back("Review")
    end)
end
owner=R.register("CooldownStudio",{wanted=function() return W.active==B end,
    start=function(o)
        for _,e in ipairs({"ACTIONBAR_SLOT_CHANGED","ACTIONBAR_PAGE_CHANGED","ACTIONBAR_UPDATE_COOLDOWN","SPELL_UPDATE_CHARGES",
            "UPDATE_BONUS_ACTIONBAR","UPDATE_VEHICLE_ACTIONBAR","UPDATE_OVERRIDE_ACTIONBAR","UPDATE_SHAPESHIFT_FORM","PLAYER_ENTERING_WORLD"}) do
            R.on(o,e,invalidate)
        end
    end})
function B.open(hub,args)
    if not p then build() end
    B.work,B.ending=F.copy(hub.draft),true
    assert(R.start(owner))
    read(args~="live")
end
function B.release() R.stop(owner,"Dormant") empty() B.work=nil end
