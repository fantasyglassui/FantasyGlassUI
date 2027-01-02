local F=_G.FantasyGlassUI17
if not F then return end
local U,W,T,A,S=F.ui,F.workspace,F.T,F.trial,F.settings
local B={}
F.trialView=B
local p,draw
local function build()
    p=U.panel(1020,654)
    B.panel=p
    U.label(p,24,15,207,48,T("Client trial"),"poster")
    p.checks=U.button(p,236,16,150,44,T("Client checks"),function() W.open(W.hub,F.clientChecks) end)
    p.timeline=U.button(p,395,16,120,44,T("Timeline"),function() W.open(W.hub,F.timeline) end)
    p.refresh=U.button(p,524,16,110,44,T("Refresh"),function() draw() end)
    p.frames=U.button(p,644,16,196,44,T("Unit Frame Designer"),function() W.open(W.hub,F.frameDesigner) end)
    p.back=U.button(p,850,16,146,44,T("Back"),function() W.back("Home") end)
    p.version=U.label(p,24,72,970,38,"","copy",{.79,.89,1})
    U.rect(p,24,122,466,451,{.012,.024,.046})
    U.rect(p,504,122,492,451,{.012,.024,.046})
    U.label(p,42,132,410,38,T("Interaction review"),"section")
    p.owner=U.label(p,42,176,434,60,"","lead")
    p.rows={}
    for i=1,12 do
        local y=242+(i-1)*26
        local row={}
        for k,box in ipairs({{43,48},{95,68},{166,178},{350,120}}) do
            row[k]=U.label(p,box[1],y,box[2],25,"","label",k==3 and {.65,.87,1} or nil)
        end
        p.rows[i]=row
    end
    U.label(p,524,132,442,38,T("Trial counters"),"section")
    p.stats=U.label(p,524,169,452,125,"","lead")
    for i,op in ipairs({"start","stop","clear"}) do
        local key=op
        p[key]=U.button(p,524+(i-1)*155,300,143,42,T(({"Start","Stop","Clear"})[i]),function()
            A.command(key)
            draw()
        end)
    end
    U.label(p,524,359,414,40,T("Encounter recap"),"section")
    p.notes=U.label(p,524,402,449,110,"","lead")
    p.toggle=U.button(p,524,516,274,40,"",function()
        local draft=W.hub.draft
        S.edit(draft,"encounterNotes",not draft.values.encounterNotes)
        W.back("Review")
    end)
    p.erase=U.button(p,808,516,164,40,T("Clear"),function()
        F.recap.command("clear")
        draw()
    end)
    p.info=U.label(p,26,577,966,68,"","lead",{.77,.87,.99})
end
draw=function()
    local boundary=F.client.boundary
    if F.client.locked(boundary) or W.active~=B then return end
    local rows,n,k=A.actions()
    local version=A.client()
    local stats=A.command("report")
    if F.client.locked(boundary) or W.active~=B then return end
    p.version:SetText(version.."     /     "..F.version)
    p.owner:SetText("Visible game buttons   ·   "..n.."/12 mapped   ·   "..k.." keys read\nButton   /   Slot        Key                               Contents")
    for i,row in ipairs(rows) do
        local r=p.rows[i]
        r[1]:SetText("B"..i)
        r[2]:SetText(row.slot and "S"..row.slot or "—")
        r[3]:SetText(row.key or "Unknown")
        r[4]:SetText(row.state)
    end
    local t=A.run or A.last
    if t then
        local count=(t.gap or t.missing>0 or A.evidence()=="?") and "?" or (t.pulls.." / "..t.combat)
        stats=stats.."\n"..T("Raid frames").."  40/40    ·    "..count.."    ·    "..math.floor(t.seconds).." s"
    end
    p.stats:SetText(stats)
    p.start:highlight(A.run~=nil)
    p.notes:SetText(F.recap.report())
    p.toggle.caption:SetText(W.hub.draft.values.encounterNotes and "Review disabling recap" or "Review enabling recap")
    p.info:SetText("Snapshot only. Game controls and external bindings remain in place. Refresh after changing pages. Trial counts stay in memory and do not verify successful actions.")
end
function B.open(hub)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    draw()
end
function B.release()
    if not p then return end
    p.stats:SetText("")
    p.notes:SetText("")
    for _,row in ipairs(p.rows) do for _,label in ipairs(row) do label:SetText("") end end
end
