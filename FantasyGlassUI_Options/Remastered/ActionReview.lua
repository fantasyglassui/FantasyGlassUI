local F=_G.FantasyGlassUI17
if not F then return end
local U,W,S,T,R,A=F.ui,F.workspace,F.settings,F.T,F.runtime,F.actionReadout
local B={}
F.actionView=B
local p,owner,draw
local muted={.72,.84,.94}
local function demo(i)
    local a={slot=i,present=true,usable=true,label="B"..i,key=T("Key").." "..i}
    if i==1 then a.left=6
    elseif i==2 then a.charges,a.maxCharges,a.count,a.inRange=1,2,37,true
    elseif i==3 then a.inRange=false
    elseif i==4 then a.lowPower,a.usable=true,false
    elseif i==5 then a.count=37
    elseif i==6 then a.present,a.usable=false,nil
    elseif i==7 then a.slot,a.present,a.usable=nil,nil,nil
    elseif i==8 then a.inRange=true
    elseif i==9 then a.usable=false
    elseif i==10 then a.charges,a.maxCharges,a.left=0,2,14
    elseif i==11 then a.usable=nil end
    return a
end
local function selectRow(i)
    B.index=i
    for k,b in ipairs(p.slots) do b:highlight(k==i) end
    local r=B.rows[i]
    local ability=r.lowPower and "Low power" or r.usable==true and "Usable flag" or r.usable==false and "Unavailable" or "Unknown"
    local range=r.inRange==true and "In range" or r.inRange==false and "Out of range" or "Unknown"
    local charges=r.charges and r.charges.." / "..r.maxCharges or "—"
    p.headingText:SetText(T("Button").." "..i.."    /    "..T("Slot").." "..(r.slot or "—").."    /    "..(r.key or T("No key observed")))
    p.values[1]:SetText(T(ability))
    p.values[2]:SetText(T(range))
    p.values[3]:SetText(charges)
    p.values[4]:SetText(r.left and string.format("%.1f s",r.left) or "—")
    p.values[5]:SetText(r.count and tostring(r.count) or "—")
end
local function invalidate()
    if B.sample or B.stale then return end
    B.stale=true
    B.rows={}
    for _,b in ipairs(p.slots) do b.caption:SetText("") b.label:SetText("") b:highlight(false) end
    for _,v in ipairs(p.values) do v:SetText("—") end
    p.headingText:SetText(T("Snapshot expired"))
    p.note:SetText(T("Actions or target changed. Refresh to inspect the current slots."))
end
draw=function()
    local d=B.work.values
    p.sample:highlight(B.sample)
    p.snapshot:highlight(not B.sample)
    p.source.caption:SetText(T(d.actionSource))
    p.page.caption:SetText(d.actionSource=="Fixed" and T("Fixed page").."   "..d.actionPage or T("Game page"))
    p.preference.caption:SetText(T("Details").."   /   "..T(d.actionPriority))
    p.detail.caption:SetText(T("Action details").."   /   "..S.display("actionDetails",d.actionDetails))
    p.title:SetText(B.sample and T("Fictional examples") or T("Snapshot at refresh").."    /    "..T(d.actionSource))
    B.rows,B.stale={},false
    for i,b in ipairs(p.slots) do
        local r=B.sample and demo(i) or A.inspect(i,d)
        B.rows[i]=r
        b.caption:SetText(string.format("%02d",i).."    /    "..(r.slot and T("Slot").." "..r.slot or "—"))
        local detail=d.actionDetails and A.detail(r,d.actionPriority)
        b.label:SetText(T(A.summary(r))..(detail and detail~="" and detail~="?" and "    ·    "..detail or ""))
    end
    p.note:SetText(T("Observed at refresh. Dashes mean no reading. A usable flag alone cannot establish readiness."))
    selectRow(B.index)
end
local function build()
    p=U.panel(1090,672)
    B.panel=p
    F.art.heading(p,400,T("Action review"),"masthead")
    p.sample=U.button(p,448,15,144,45,T("Sample"),function() B.sample=true draw() end)
    p.snapshot=U.button(p,602,15,148,45,T("Snapshot"),function() B.sample=false draw() end)
    p.refresh=U.button(p,760,15,148,45,T("Refresh"),draw)
    p.cancel=U.button(p,918,15,148,45,T("Cancel"),function() W.back("Layout") end)
    p.title=U.label(p,25,80,430,46,"","subhead",muted)
    p.source=U.button(p,448,80,204,46,"",function() S.next(B.work,"actionSource") B.sample=false draw() end)
    p.page=U.button(p,662,80,194,46,"",function()
        if B.work.values.actionSource=="Fixed" then S.next(B.work,"actionPage") B.sample=false draw() end
    end)
    p.preference=U.button(p,866,80,200,46,"",function() S.next(B.work,"actionPriority") draw() end)
    p.slots,p.values={},{}
    for i=1,12 do
        local index=i
        local b=U.button(p,24+(i-1)%4*263,146+math.floor((i-1)/4)*80,253,71,"",function()
            if not B.stale then selectRow(index) end
        end)
        b.caption:SetHeight(31)
        b.label=U.label(b,8,29,237,35,"","entry",muted,"CENTER")
        p.slots[i]=b
    end
    p.summary=U.rect(p,24,399,1042,128,{.01,.024,.045})
    p.rule=U.rect(p,24,399,1042,1,muted,"ARTWORK")
    p.headingText=U.label(p,44,404,1000,42,"","section")
    for i,k in ipairs({"Usability","Target range","Charges","Cooldown","Count"}) do
        local x=44+(i-1)*205
        U.label(p,x,448,194,30,T(k),"lead",muted)
        p.values[i]=U.label(p,x,477,194,39,"","entry")
    end
    p.note=U.label(p,26,530,1040,55,"","lead",muted)
    p.detail=U.button(p,24,599,277,48,"",function() S.next(B.work,"actionDetails") draw() end)
    p.timers=U.button(p,319,599,230,48,T("Cooldown studio"),function()
        W.hub.draft.values=B.work.values W.open(W.hub,F.cooldownView)
    end)
    p.transitions=U.button(p,567,599,258,48,T("Gameplay transitions"),function()
        W.hub.draft.values=B.work.values W.open(W.hub,F.transitionView)
    end)
    p.review=U.previewButton(p,843,599,223,48,T("Review"),function()
        W.hub.draft.values=B.work.values
        W.back("Review")
    end)
end
owner=R.register("ActionReview",{
    wanted=function() return W.active==B end,
    start=function(o)
        for _,ev in ipairs({"ACTIONBAR_SLOT_CHANGED","ACTIONBAR_PAGE_CHANGED","ACTIONBAR_UPDATE_USABLE","UPDATE_BINDINGS",
            "@control","UPDATE_OVERRIDE_ACTIONBAR","UPDATE_VEHICLE_ACTIONBAR","UPDATE_BONUS_ACTIONBAR","UPDATE_SHAPESHIFT_FORM",
            "PLAYER_TARGET_CHANGED","ACTIONBAR_UPDATE_COOLDOWN","SPELL_UPDATE_CHARGES","PLAYER_ENTERING_WORLD"}) do R.on(o,ev,invalidate) end
    end})
function B.open(hub,section)
    if not p then build() end
    B.work,B.index,B.sample=F.copy(hub.draft),1,section=="sample"
    F.art.panel(p,F.style.forView(S.effective(B.work.values)))
    U.paint(p.summary,F.finishUI.mix(p.panelStyle.bg,p.panelStyle.button,.36))
    U.paint(p.rule,p.panelStyle.accent,.47)
    assert(R.start(owner))
    draw()
end
function B.release()
    R.stop(owner,"Dormant")
    B.sample=false
    invalidate()
    B.rows,B.work=nil,nil
end
