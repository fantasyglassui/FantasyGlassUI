local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.bandView=B
local G=F.group
local p,owner,draw
local keys={"bandMetric","raidOrder","low"}
local function clear()
    R.cancel(owner,"batch")
    B.groups,B.summary=nil,nil
    for _,b in ipairs(p.rows) do b:Hide() b.reading:SetText("") end
    for _,b in ipairs(p.units) do b:Hide() b.name:SetText("") end
    p.note:SetText("Roster changed. Refresh the snapshot.")
    p.summary:SetText("") p.detail:SetText("")
end
draw=function()
    local v=B.work.values
    for i,k in ipairs(keys) do p.controls[i].value:SetText(T(S.display(k,v[k]))) end
    p.live:highlight(not B.sample) p.sample:highlight(B.sample)
    if not B.groups then return end
    local mode=v.bandMetric=="Off" and "Lowest" or v.bandMetric
    p.summary:SetText(T(mode).."    /    "..T("Known").."    /    "..T("Low"))
    B.summary={}
    for i,b in ipairs(p.rows) do
        local rows=B.groups[i]
        if rows then
            local a=G.band(rows,v.low)
            B.summary[i]=a
            b.reading:SetText(G.bandText(a,mode,v.low).."       "..a.known.." / "..a.count.."       "..(a.known>0 and v.low>0 and a.low or "—"))
            for j,t in ipairs(b.bars) do
                local r=rows[j]
                if r and r.hp and not r.state then
                    U.paint(t,r.hp<=v.low/100 and v.low>0 and amber or B.style.accent)
                    t:SetHeight(math.max(1,math.floor(29*r.hp))) W.move(t,b,59+26*j,40-t:GetHeight()) t:Show()
                else t:Hide() end
            end
            b:highlight(B.selected==i) b:Show()
        else b:Hide() end
    end
    local a=B.summary[B.selected]
    if not a then return end
    p.detail:SetText("G"..B.selected.."     "..T("Mean").."   "..G.bandText(a,"Mean",v.low).."     ·     "..T("Dead").." "..a.dead.."     ·     "..T("Offline").." "..a.offline.."     ·     ? "..a.unknown)
    for j,b in ipairs(p.units) do
        local r=B.groups[B.selected][j]
        if r then
            b.name:SetText(r.name)
            b.value:SetText(r.state and T(r.state) or not r.hp and "?" or F.vitality.label(r,"Percent"))
            b.low:SetText(r.hp and not r.state and v.low>0 and r.hp<=v.low/100 and T("Low") or "")
            b:Show()
        else b:Hide() end
    end
    p.note:SetText((v.bandMetric=="Off" and "Previewing Lowest. Choose a reading for live headers. " or "")..
        (v.raidOrder~="Bands" and "Select Bands for subgroup headers. " or "")..
        "* excludes unavailable, dead or offline members. The live roster must be enabled and have room for bands.")
end
local function load(sample)
    clear() B.sample=sample draw()
    local n=sample and 40 or C.number(GetNumGroupMembers)
    if not sample and (C.get(IsInRaid)~=true or not n or n<1 or n>40 or n%1~=0) then
        p.note:SetText("No readable raid. Use the sample or refresh in a raid.") return
    end
    local groups,done={},0
    local function batch()
        for i=done+1,(sample and n or math.min(done+10,n)) do
            local k=sample and math.ceil(i/5) or G.subgroup(i)
            if not k or groups[k] and #groups[k]>=5 then p.note:SetText("Unverified subgroup assignments. Refresh after the roster settles.") return end
            local rows=groups[k] or {}
            local r
            if sample then
                local name=({"Mira","Rowan","Isla","Kian","Dara"})[#rows+1]
                r={name=name.." "..k,hp=((i*37)%83+17)/100}
                if i%11==0 then r.state="Offline" elseif i%13==0 then r.state="Dead" elseif i%17==0 then r.hp=nil end
            else
                local unit="raid"..i
                r=C.get(UnitExists,unit)==true and F.units.read(unit) or {name=T("Unknown")}
            end
            groups[k]=rows rows[#rows+1]=r done=i
        end
        if done<n then
            if not R.schedule(owner,"batch",2,batch) then clear() end
        else
            for i=1,8 do if groups[i] then B.selected=i break end end
            B.groups=groups draw()
        end
    end
    p.note:SetText("Reading subgroups…")
    batch()
end
local function build()
    p=U.panel(1120,704) B.panel=p
    F.art.heading(p,411,T("Subgroup health"),"masthead")
    p.sample=U.button(p,442,16,174,44,T("Sample"),function() load(true) end)
    p.live=U.button(p,628,16,238,44,T("Snapshot"),function() load(false) end)
    p.back=U.button(p,878,16,218,44,T("Cancel"),function() W.back("Layout") end)
    p.controls,p.rows,p.units={},{},{}
    for i,k in ipairs(keys) do
        local b=U.button(p,24+(i-1)*361,82,350,54,"",function(self) S.next(B.work,self.key) draw() end)
        b.key=k U.label(b,14,0,201,54,T(S.fields[k].label),"copy")
        b.value=U.label(b,215,0,121,54,"","copy",amber,"RIGHT") p.controls[i]=b
    end
    p.summary=U.label(p,28,146,497,43,"","entry",muted,"RIGHT")
    p.detail=U.label(p,564,146,531,43,"","copy",muted)
    for i=1,8 do
        local b=U.button(p,24,195+(i-1)*50,509,44,"",function(self) B.selected=self.index draw() end)
        b.index=i b.bars={}
        U.label(b,15,0,59,44,"G"..i,"subhead")
        for j=1,5 do b.bars[j]=U.rect(b,59+j*26,10,19,30,amber,"ARTWORK") end
        b.reading=U.label(b,223,0,268,44,"","entry",nil,"RIGHT") p.rows[i]=b
    end
    for i=1,5 do
        local b=U.box(p,564,195+(i-1)*70,532,62)
        U.rect(b,0,0,532,62,{.019,.043,.072})
        b.name=U.label(b,16,0,241,62,"","subhead")
        b.low=U.label(b,260,0,109,62,"","copy",amber)
        b.value=U.label(b,368,0,145,62,"","entry",nil,"RIGHT") p.units[i]=b
    end
    p.alert=U.button(p,564,544,532,46,T("Group alerts"),function()
        for _,key in ipairs(keys) do S.edit(W.hub.draft,key,B.work.values[key]) end
        W.open(W.hub,F.alertView)
    end)
    p.note=U.label(p,25,602,778,83,"","copy",muted)
    p.review=U.previewButton(p,826,617,270,52,T("Review"),function()
        for _,key in ipairs(keys) do S.edit(W.hub.draft,key,B.work.values[key]) end
        W.back("Review")
    end)
end
owner=R.register("Subgroups",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD","UNIT_CONNECTION","UNIT_NAME_UPDATE","UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_FLAGS"}) do
        R.on(o,ev,function(e,u)
            if B.sample then return end
            if e:match("^UNIT_") and not C.hidden(u) and type(u)=="string" and not u:match("^raid%d+$") then return end
            clear()
        end)
    end
end})
function B.open(hub,args)
    if not p then build() end
    B.work=F.copy(hub.draft)
    B.style=F.style.forView(S.effective(hub.draft.values)) F.art.panel(p,B.style)
    assert(R.start(owner)) load(args~="live")
end
function B.release() clear() R.stop(owner,"Dormant") B.work=nil end
