local F=_G.FantasyGlassUI17
if not F then return end
local U,W,T,S,R,E=F.ui,F.workspace,F.T,F.settings,F.runtime,F.recap
local B={}
F.timeline=B
local p,draw,owner
local dim,party,gold={.74,.84,.95},{.78,.66,1},{1,.79,.41}
local function example()
    local t={bins={},index=29,personal=32,party=18,casts=0}
    for i=0,29 do
        local b={index=i,personal=math.floor(72+12*math.cos(i*.5)),party=math.floor(58+21*math.sin(i*.45)),
            gaps=0,casts=i%5==2 and 1 or 0,swaps=i==19 and 2 or 0,pages=i==9 and 1 or 0,changes=i==16 and 1 or 0}
        if i==12 then b.personal,b.party=32,18 end
        if i==22 then b.party,b.gaps=nil,2 end
        if i~=8 then t.bins[i+1]=b end
        t.casts=t.casts+b.casts
    end
    return t
end
local function pct(v) return v and v.."%" or "—" end
local function selectBin(i)
    local data=B.list[i]
    if not data then return end
    B.index=i
    for k,b in ipairs(p.bars) do b:highlight(i==k) end
    local time=data.index*2
    p.range:SetText(time.."–"..(time+2).." s")
    p.detail:SetText("You   "..pct(data.personal).."       Party   "..pct(data.party)..
        "       Cast starts   "..(data.casts or 0).."       Unreadable   "..(data.gaps or 0))
    p.events:SetText("Target changes   "..(data.swaps or 0).."       Page changes   "..(data.pages or 0).."       Roster changes   "..(data.changes or 0))
end
local function bar(block,parent,x,h)
    if not h then block:Hide() return end
    local height=math.max(2,h*1.64)
    W.move(block,parent,x,200-height)
    block:SetHeight(height)
    block:Show()
end
draw=function()
    local values=W.hub.draft.values
    local s=F.style.forView(S.effective(values))
    local t=B.sample and example() or E.last
    B.list=E.series(t) or {}
    p.sample:highlight(B.sample)
    p.last:highlight(not B.sample)
    p.erase:highlight(B.pending)
    p.erase.caption:SetText(B.pending and T("Confirm clear") or T("Clear recap"))
    p.toggle.caption:SetText(values.encounterNotes and values.combatTrace and T("Review disabling") or T("Review recording"))
    p.personal:SetTextColor(unpack(s.accent))
    p.range:SetText("")
    p.detail:SetText("")
    p.events:SetText("")
    p.scope:SetText(B.sample and "Fictional encounter   /   60 seconds" or "Last encounter   /   Session only")
    for i,b in ipairs(p.bars) do
        local data=B.list[i]
        if data then
            U.paint(b.you,s.accent)
            bar(b.you,b,4,data.personal)
            bar(b.group,b,17,data.party)
            b.casts:SetText(data.casts and data.casts>0 and tostring(data.casts) or "")
            local seconds=data.index*2
            local tick=seconds<1000 and tostring(seconds) or math.floor(seconds/60).."m"
            b.caption:SetText((data.gaps or 0)>0 and "?" or data.index%2==0 and tick or "")
            b:Show()
        else b:Hide() end
    end
    if #B.list==0 then
        p.empty:SetText(t and t.clockLost and "Clock unavailable. Check the summary in Client trial." or
            "No recorded timeline. Try Sample or review recording for the next encounter.")
        p.notice:SetText("Recording needs Encounter recap and Combat timeline. Both are off on a new profile.")
    else
        p.empty:SetText("")
        selectBin(B.sample and 13 or #B.list)
        p.notice:SetText(t.clockLost and "Clock changed. The timeline ends at the last reliable reading." or
            t.raid and "Raid interval. Party health is excluded." or
            "Two-second intervals. Blank bars have no reading. A question mark indicates unavailable health.")
    end
    if B.pending then p.notice:SetText("Clear the last session recap and timeline together?") end
end
local function build()
    p=U.panel(1100,668)
    B.panel=p
    F.art.heading(p,370,T("Combat timeline"),"masthead")
    p.sample=U.button(p,427,16,145,46,T("Sample"),function() B.sample,B.pending=true,false draw() end)
    p.last=U.button(p,582,16,169,46,T("Last combat"),function() B.sample,B.pending=false,false draw() end)
    p.erase=U.button(p,761,16,170,46,"",function()
        if B.pending then
            B.pending,B.sample=false,false
            E.command("clear")
        else B.pending=true draw() end
    end)
    p.back=U.button(p,941,16,135,46,T("Back"),function() W.back("Home") end)
    p.scope=U.label(p,26,77,560,50,"","headline")
    p.personal=U.label(p,560,77,146,50,T("Your low"),"copy")
    U.label(p,708,77,157,50,T("Party low"),"copy",party)
    U.label(p,875,77,201,50,T("Target cast starts"),"copy",gold)
    U.rect(p,24,132,1052,250,{.01,.02,.036})
    p.bars={}
    for i=1,30 do
        local index=i
        local b=U.button(p,40+(i-1)*34,141,31,232,"",function() selectBin(index) end)
        b.caption:SetHeight(25)
        W.move(b.caption,b,2,202)
        b.you=U.rect(b,4,33,10,1,{1,1,1},"ARTWORK")
        b.group=U.rect(b,17,33,10,1,party,"ARTWORK")
        b.casts=U.label(b,0,1,31,28,"","lead",gold,"CENTER")
        p.bars[i]=b
    end
    p.empty=U.label(p,80,215,940,80,"","subhead",dim,"CENTER")
    U.rect(p,24,400,1052,108,{.015,.03,.06})
    p.range=U.label(p,44,410,155,82,"","hero")
    p.detail=U.label(p,214,411,834,40,"","entry")
    p.events=U.label(p,214,455,834,36,"","copy",dim)
    p.notice=U.label(p,26,509,1048,62,"","copy",dim)
    p.prev=U.button(p,24,589,140,48,T("Previous"),function() selectBin((B.index or 1)-1) end)
    p.next=U.button(p,174,589,140,48,T("Next"),function() selectBin((B.index or 0)+1) end)
    U.label(p,339,579,482,66,"In memory only. No names or spell details.\nOnly the most recent 30 intervals are kept.","lead",dim)
    p.toggle=U.button(p,830,589,246,48,"",function()
        local d=W.hub.draft
        local enable=not (d.values.combatTrace and d.values.encounterNotes)
        S.edit(d,"combatTrace",enable)
        if enable then S.edit(d,"encounterNotes",true) end
        W.back("Review")
    end)
end
owner=R.register("Timeline",{
    wanted=function() return W.active==B end,
    start=function(o)
        R.on(o,"@recapCleared",function()
            B.pending=false
            draw()
        end)
    end})
function B.open(hub,section)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    assert(R.start(owner))
    B.sample,B.pending=section=="sample",false
    draw()
end
function B.release()
    R.stop(owner,"Dormant")
    B.list,B.index,B.pending=nil,nil,nil
    p.detail:SetText("")
    p.events:SetText("")
    for _,b in ipairs(p.bars) do b:Hide() end
end
