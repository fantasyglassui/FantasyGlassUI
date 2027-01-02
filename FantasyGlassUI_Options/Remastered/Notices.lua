local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.noticeView=B
local A=F.signals
local p,owner,draw
local keys={"Party","Raid","Instance","Warnings"}
local function summary(row)
    local out={}
    for _,k in ipairs(keys) do out[#out+1]=T(k).."  "..(row[k] or 0) end
    return table.concat(out,"      /      ")
end
draw=function()
    local h=A.history()
    B.history=h
    local enabled=A.mode=="Group" or A.mode=="Both"
    if enabled then p.pause:Show() p.clear:Show() else p.pause:Hide() p.clear:Hide() end
    p.pause.caption:SetText(T(A.paused and "Resume" or "Pause"))
    p.clear.caption:SetText(T(B.confirm and "Confirm" or "Clear"))
    p.mode.caption:SetText(T("Activity cues").."    /    "..T(B.work.values.signals))
    local v=B.work.values
    p.caption.caption:SetText(T("Group captions").."   /   "..T(v.captionMode))
    p.duration.caption:SetText(T("Caption duration").."   /   "..v.captionLife.." s")
    local example=v.captionMode=="All" and T("Party").."    × 3" or "!  "..T("Warnings").."    × 2"
    local group=v.signals=="Group" or v.signals=="Both"
    p.preview:SetText(v.captionMode=="Off" and "" or group and T("Sample").."    ·    "..example or T("Enable group cues"))
    p.mode:highlight(B.work.values.signals~=W.hub.draft.values.signals)
    p.state:SetText(T("Live").."    /    "..T(A.mode or "Off")..(A.paused and "    /    "..T("Paused") or ""))
    p.totals:SetText(enabled and summary(A.counts) or "Enable Group or Both, review and apply to count group activity.")
    local peak=1
    for _,row in ipairs(h or {}) do peak=math.max(peak,row.total or 0) end
    for i,b in ipairs(p.columns) do
        local row=h and h[i]
        if row then
            local n=row.total
            b.value:SetText(n and ((row.Warnings and "! " or "")..n) or "–")
            if n then
                local height=math.max(2,139*n/peak)
                W.move(b.bar,b,19,181-height) b.bar:SetSize(36,height)
                U.paint(b.bar,row.Warnings and {1,.48,.21} or B.style.accent)
                b.bar:Show()
            else b.bar:Hide() end
            b:highlight(B.selected==i)
            b:Show()
        else b:Hide() end
    end
    if h then
        local row=h[B.selected]
        p.detail:SetText(T("Interval").." "..B.selected.."      ·      "..(row.total and summary(row) or "No recorded activity in this interval."))
    else p.detail:SetText(enabled and "Clock unavailable." or "Counting is off. No activity history retained.") end
    local result=B.analytics and B.analytics.activity(h)
    if result and result.index then
        p.analysis:SetText(result.total.." recorded    /    "..result.active.." active intervals    /    Peak "..result.peak.." in interval "..result.index)
    else p.analysis:SetText(B.reason or "Only category counts are held in memory. World entry or a mode change clears them.") end
end
local function build()
    p=U.panel(1040,688) B.panel=p
    F.art.heading(p,411,T("Group notices"),"masthead")
    p.pause=U.button(p,438,16,136,44,"",function()
        B.confirm=nil p.note:SetText(A.report(A.paused and "resume" or "pause")) draw()
    end)
    p.pause.helpText="Pause the live cue. Category counts continue. Resume shows a summary of activity during the pause."
    p.clear=U.button(p,586,16,136,44,"",function()
        if B.confirm then A.report("clear") B.confirm=nil p.note:SetText("Category counts cleared.")
        else B.confirm=true p.note:SetText("Clear all group counts, including paused activity?") end
        draw()
    end)
    p.refresh=U.button(p,734,16,136,44,T("Refresh"),function() B.confirm=nil draw() end)
    p.back=U.button(p,882,16,134,44,T("Back"),function() W.back("Field") end)
    p.state=U.label(p,25,85,340,45,"","headline")
    p.totals=U.label(p,369,85,646,45,"","entry",muted,"RIGHT")
    U.label(p,25,141,990,34,"Ten-second intervals    /    Oldest to newest at last update    /    ! marks a raid warning","copy",muted)
    p.columns={}
    for i=1,12 do
        local b=U.button(p,25+(i-1)*83,188,74,221,"",function(self) B.selected=self.index draw() end)
        b.index=i
        b.value=U.label(b,1,4,72,30,"","lead",nil,"CENTER")
        b.bar=U.rect(b,19,36,36,139,muted,"ARTWORK")
        U.label(b,1,186,72,30,tostring(i),"label",muted,"CENTER")
        p.columns[i]=b
    end
    p.detail=U.label(p,25,417,990,40,"","entry")
    p.analysis=U.label(p,25,459,990,39,"","copy",muted)
    p.note=U.label(p,25,499,990,43,"","copy",amber)
    p.caption=U.button(p,25,551,352,46,"",function() S.next(B.work,"captionMode") draw() end)
    p.duration=U.button(p,389,551,295,46,"",function() S.next(B.work,"captionLife") draw() end)
    p.preview=U.label(p,697,551,318,46,"","copy",amber,"RIGHT")
    p.mode=U.button(p,25,614,419,47,"",function() S.next(B.work,"signals") draw() end)
    p.insight=U.button(p,456,614,277,47,T("Analytics"),function()
        B.analytics,B.reason=P.require("Analytics") draw()
    end)
    p.insight.helpText="Load Analytics to summarise the displayed counts. Nothing is added to saved sessions."
    p.review=U.previewButton(p,745,614,270,47,T("Review"),function()
        for _,key in ipairs({"signals","captionMode","captionLife"}) do S.edit(W.hub.draft,key,B.work.values[key]) end
        W.back("Review")
    end)
end
owner=R.register("NoticeView",{wanted=function() return W.active==B end,start=function(o)
    R.on(o,"@signals",function() R.schedule(o,"refresh",2,draw) end)
    R.on(o,"PLAYER_ENTERING_WORLD",function() B.confirm=nil p.note:SetText("") end)
end})
function B.open(hub)
    if not p then build() end
    B.work,B.selected=F.copy(hub.draft),12
    B.style=F.style.forView(S.effective(B.work.values))
    F.art.panel(p,B.style)
    p.note:SetText("")
    assert(R.start(owner))
    draw()
end
function B.release()
    R.stop(owner,"Dormant")
    B.work,B.history,B.analytics,B.reason,B.confirm=nil,nil,nil,nil,nil
    for _,b in ipairs(p.columns) do b.value:SetText("") b:Hide() end
    for _,v in ipairs({p.totals,p.detail,p.analysis,p.note}) do v:SetText("") end
end
