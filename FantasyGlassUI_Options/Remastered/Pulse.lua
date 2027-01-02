local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.pulse=B
local H=F.pointLog
local p,draw
local function example()
    local list={}
    for i,n in ipairs({1,2,3,4,5,0,1,3,-1,2,4,5,1,3,5,0,2,3,4,2,5,0,2,4}) do
        local row={at=(i-1)*1.25}
        if n>=0 then row.name,row.max,row.value,row.goal,row.hit,row.rule="Combo",5,n,4,n>=4,"At least" end
        list[i]=row
    end
    return list
end
draw=function()
    B.confirm=nil p.clear.caption:SetText(T("Clear history"))
    p.source.caption:SetText(T(B.sample and "Sample" or "Last combat"))
    p.record.caption:SetText(T("Combat history").."   /   "..S.display("pointLog",B.work.values.pointLog))
    local rows=B.sample and example() or H.rows
    local t=H.summary(rows)
    p.count:SetText(#rows.."   /   "..H.limit.."      ·      "..T("Earlier changes").."   "..(B.sample and 0 or H.dropped))
    local values={t.up,t.down,t.entered,t.gaps}
    for i,b in ipairs(p.stats) do b:SetText(tostring(values[i])) end
    local pages=math.max(1,math.ceil(#rows/6))
    p.page:SetText(B.page.." / "..pages)
    for i,b in ipairs(p.bars) do
        local r=rows[i]
        if r then
            local step=1066/#rows
            local centre=math.floor(35+(i-.5)*step)
            local width=math.floor(step*.68)
            b:ClearAllPoints() b:SetPoint("BOTTOMLEFT",p,"TOPLEFT",centre-math.floor(width/2),-279)
            b:SetWidth(width)
            W.move(b.mark,p,centre-9,145)
            local h=r.name and math.max(3,math.floor(110*r.value/r.max)) or 2
            b:SetHeight(h) U.paint(b,r.hit and amber or r.name and B.style.accent or muted) b:Show()
            b.mark:SetText(not r.name and "?" or r.hit and "!" or "")
        else b:Hide() b.mark:SetText("") end
    end
    for i,r in ipairs(p.list) do
        local a=rows[#rows-6*(B.page-1)-i+1]
        r.time:SetText(a and string.format("+%.2f s",a.at) or "")
        r.resource:SetText(a and T(a.name or "Unknown") or "")
        r.value:SetText(a and a.name and a.value.." / "..a.max or "")
        r.rule:SetText(a and a.goal and T(a.rule).."  "..a.goal or "")
        r.hit:SetText(a and a.goal and (a.hit and "!  "..T("Reached") or T("Not met")) or "")
    end
    p.note:SetText(#rows==0 and "Enable combat history and apply it before combat. Only the latest fight stays in memory." or
        "Newest first. Bars show observed changes in order. ! marks a met condition and ? a gap. Rapid changes may merge. Totals exclude jumps across gaps.")
    if not B.sample and #rows>0 then p.clear:Show() else p.clear:Hide() end
end
local function build()
    p=U.panel(1136,688) B.panel=p
    F.art.heading(p,342,T("Resource history"),"poster")
    p.source=U.button(p,366,16,195,44,"",function() B.sample=not B.sample B.page=1 draw() end)
    p.record=U.button(p,571,16,277,44,"",function() S.next(B.work,"pointLog") draw() end)
    p.clear=U.button(p,858,16,254,44,"",function()
        if B.confirm then H.reset() B.page=1 draw() else B.confirm=true p.clear.caption:SetText(T("Confirm")) end
    end)
    p.stats,p.list,p.bars={},{},{}
    for i,k in ipairs({"Points gained","Points lost","Threshold entries","Gaps"}) do
        local x=24+(i-1)*274
        U.rect(p,x,81,265,52,{.018,.035,.056})
        U.label(p,x+11,81,181,52,T(k),"copy",muted)
        p.stats[i]=U.label(p,x+194,81,57,52,"","section",amber,"RIGHT")
    end
    U.rect(p,24,145,1088,144,{.013,.025,.041})
    for i=1,H.limit do
        local x=35+(i-1)*18
        local b=U.rect(p,0,0,12,1,amber,"ARTWORK")
        b.mark=U.label(p,x-3,145,18,23,"","label",amber,"CENTER") p.bars[i]=b
    end
    p.count=U.label(p,24,295,703,44,"","copy",muted)
    p.prev=U.button(p,731,297,144,40,T("Previous"),function() B.page=math.max(1,B.page-1) draw() end)
    p.page=U.label(p,877,295,90,44,"","copy",nil,"CENTER")
    p.next=U.button(p,970,297,142,40,T("Next"),function()
        local n=B.sample and 24 or #H.rows
        B.page=math.min(B.page+1,math.max(1,math.ceil(n/6))) draw()
    end)
    for i=1,6 do
        local y=346+(i-1)*34
        if i%2==1 then U.rect(p,24,y,1088,34,{.024,.042,.065}) end
        p.list[i]={time=U.label(p,38,y,174,34,"","copy",muted),resource=U.label(p,218,y,208,34,"","entry"),
            value=U.label(p,433,y,113,34,"","copy"),rule=U.label(p,569,y,235,34,"","copy",muted),hit=U.label(p,812,y,282,34,"","copy",amber,"RIGHT")}
    end
    p.note=U.label(p,24,551,1088,56,"","copy",muted)
    p.cancel=U.button(p,24,615,160,48,T("Cancel"),function() W.back("Field") end)
    p.targets=U.button(p,196,615,248,48,T("Resource thresholds"),function()
        S.edit(W.hub.draft,"pointLog",B.work.values.pointLog) W.open(W.hub,F.thresholds)
    end)
    p.review=U.previewButton(p,888,615,224,48,T("Review"),function()
        S.edit(W.hub.draft,"pointLog",B.work.values.pointLog) W.back("Review")
    end)
end
function B.open(hub,args)
    if not p then build() end
    B.sample,B.work,B.page=args=="sample",F.copy(hub.draft),1
    B.style=F.style.forView(S.effective(B.work.values))
    F.art.panel(p,B.style) draw()
end
function B.release() B.work,B.style,B.confirm=nil,nil,nil end
