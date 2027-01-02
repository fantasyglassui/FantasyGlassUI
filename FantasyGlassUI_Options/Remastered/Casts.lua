local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.castStudio=B
local E=F.encounter
local p,owner,draw,read
local options={"castFlow","castTime","castState","castTicks","castCue","castLatency"}
local units={"player","target","focus","pet"}
local sample={
    {name="Starfall",start=0,finish=4,flag="Open"},
    {name="Glacial veil",start=0,finish=3,flag="Locked",channel=true},
    {name="Amber shield",start=0,finish=2.5,flag="Open"},
    {name="Wind song",flag="?"}}
local function clear()
    B.rows,B.latency=nil,nil
    for _,r in ipairs(p.meters) do E.clearMeter(r) end
    p.message:SetText("Snapshot expired. Refresh to inspect the current casts.")
    p.summary:SetText("")
end
local function invalidate(_,unit)
    if B.sample then return end
    if not C.hidden(unit) and type(unit)=="string" and unit~="player" and unit~="target" and unit~="focus" and unit~="pet" then return end
    clear()
end
draw=function()
    local v=B.draft.values
    for i,key in ipairs(options) do
        local b=p.options[i]
        b.value:SetText(T(S.display(key,v[key])))
        b:highlight(v[key]~=W.hub.draft.values[key])
    end
    p.sample:highlight(B.sample) p.live:highlight(not B.sample)
    if B.sample then p.advance:Show() else p.advance:Hide() end
    if not B.rows then return end
    local count=0
    for i,m in ipairs(p.meters) do
        E.clearMeter(m)
        local r=B.rows[i]
        if r and E.meter(r,B.now,v) then
            m:Show()
            E.drawMeter(m,v,r,B.now,i==1 and B.latency or nil)
            count=count+1
        end
        if m:IsShown() then p.empty[i]:Hide() else p.empty[i]:Show() end
    end
    p.summary:SetText(B.sample and string.format("Sample    /    %.2f s",B.now) or T("Snapshot").."    /    "..count.." observed")
    p.message:SetText(v.castLatency and (B.latency and ("Player network reading    /    "..B.latency.." ms"..(B.sample and "    ·    example" or "")) or "Player network reading unavailable.")
        or "Open and Locked describe the reported interrupt state. A question mark means unknown.")
end
read=function(useSample)
    clear()
    B.sample=useSample
    if useSample then B.rows,B.now,B.latency=sample,1.75,175
    else
        B.rows={}
        for i,unit in ipairs(units) do
            if C.get(UnitExists,unit)==true then B.rows[i]=E.observeCast(unit) end
        end
        B.now=C.number(GetTime)
        if B.draft.values.castLatency then B.latency=E.latency() end
    end
    draw()
end
local function build()
    p=U.panel(1100,662) B.panel=p
    F.art.heading(p,432,T("Cast studio"),"marquee")
    p.sample=U.button(p,457,16,146,44,T("Sample"),function() read(true) end)
    p.live=U.button(p,614,16,144,44,T("Snapshot"),function() read(false) end)
    p.refresh=U.button(p,769,16,145,44,T("Refresh"),function() read(B.sample) end)
    p.back=U.button(p,925,16,151,44,T("Cancel"),function() W.back("Layout") end)
    U.label(p,24,84,365,42,T("Cast bars"),"banner")
    p.summary=U.label(p,445,84,388,42,"","subhead",muted)
    p.advance=U.button(p,908,84,168,42,"+ 0.25 s",function() B.now=(B.now+.25)%4.25 draw() end)
    p.meters,p.empty,p.options={},{},{}
    local tips={"Natural fills a normal cast and drains a channel. Elapsed fills both. Remaining drains both.",
        "Percent always shows time left. An unavailable duration has no timer or fill.",
        "O means open, L means locked. A question mark is an unknown interrupt state.",
        "Divisions mark fractions of the duration. They do not indicate channel ticks.",
        "Add an exclamation mark in the final seconds. Zero disables the cue.",
        "The gold segment is a single network delay reading on the player's own bar. It cannot predict when a spell will land."}
    for i,k in ipairs(options) do
        local b=U.button(p,24,144+(i-1)*64,384,56,"",function(self)
            S.next(B.draft,self.key)
            if not B.sample and self.key=="castLatency" then read(false) else draw() end
        end)
        b.key,b.helpText=k,tips[i]
        U.label(b,14,0,205,56,T(S.fields[k].label),"copy")
        b.value=U.label(b,223,0,146,56,"","copy",muted,"RIGHT")
        p.options[i]=b
    end
    for i,title in ipairs({"Player","Target","Focus","Pet"}) do
        local y=141+(i-1)*97
        U.label(p,446,y,610,30,T(title),"lead",muted)
        p.empty[i]=U.label(p,448,y+34,592,48,"No current reading","copy",muted)
        local m=U.box(p,445,y+33,631,53)
        U.rect(m,0,0,631,53,{.015,.028,.052})
        m.caption=U.label(m,16,0,375,46,"","subhead")
        m.note=U.label(m,393,0,218,46,"","entry",amber,"RIGHT")
        m.progress=U.rect(m,0,47,1,6,muted,"ARTWORK")
        E.track(m)
        p.meters[i]=m
    end
    p.message=U.label(p,24,531,1052,42,"","copy",muted)
    p.watch=U.button(p,24,587,198,50,T("Cast watch"),function()
        for _,k in ipairs(options) do S.edit(W.hub.draft,k,B.draft.values[k]) end
        W.open(W.hub,F.castWatch)
    end)
    p.art=U.button(p,235,587,361,50,T("Cast artwork"),function()
        for _,k in ipairs(options) do S.edit(W.hub.draft,k,B.draft.values[k]) end
        W.open(W.hub,F.castArt)
    end)
    p.resources=U.button(p,609,587,211,50,T("Resource studio"),function()
        for _,k in ipairs(options) do S.edit(W.hub.draft,k,B.draft.values[k]) end
        W.open(W.hub,F.resourceView)
    end)
    p.review=U.previewButton(p,835,587,241,50,T("Review"),function()
        for _,k in ipairs(options) do S.edit(W.hub.draft,k,B.draft.values[k]) end
        W.back("Review")
    end)
end
owner=R.register("CastStudio",{wanted=function() return W.active==B end,start=function(o)
    for _,suffix in ipairs({"START","STOP","DELAYED","FAILED","INTERRUPTED","INTERRUPTIBLE","NOT_INTERRUPTIBLE",
        "CHANNEL_START","CHANNEL_UPDATE","CHANNEL_STOP"}) do R.on(o,"UNIT_SPELLCAST_"..suffix,invalidate) end
    for _,ev in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_TARGET_CHANGED","PLAYER_FOCUS_CHANGED","UNIT_PET"}) do
        R.on(o,ev,function() if not B.sample then clear() end end)
    end
end})
function B.open(hub,args)
    if not p then build() end
    B.draft=F.copy(hub.draft)
    local style=F.style.forView(S.effective(B.draft.values))
    F.art.panel(p,style)
    for _,m in ipairs(p.meters) do m.accent=style.accent E.surface(m,B.draft.values,style) end
    assert(R.start(owner))
    read(args~="live")
end
function B.release() R.stop(owner,"Dormant") clear() B.draft=nil end
