local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.goals=B
local p,owner,refresh
local function signed(n) return n and string.format("%+.0f",n) or "—" end
local function pick(i)
    if not B.report or not B.report.rows[i] then return end
    local row=B.report.rows[i]
    for j,b in ipairs(p.bars) do b:highlight(i==j) end
    local desc=row.rate and (T("Rate").."   "..signed(row.rate).." / h"..
        (B.report.goal>0 and "      "..T("Difference").."   "..signed(row.value).." / h" or ""))
        or (not row.net and "No observed balance change available." or "No elapsed time.")
    p.detail:SetText("#"..row.index.."      "..string.format("%.0f s",row.duration).."      "..T("Net").."   "..signed(row.net).."      /      "..desc)
end
local function reset()
    B.report=nil
    p.detail:SetText("") p.axis:Hide()
    for _,b in ipairs(p.bars) do b:Hide() end
    for _,v in ipairs(p.values) do v:SetText("—") end
end
refresh=function()
    reset()
    local goal=B.work.values.rateGoal
    p.goal.caption:SetText(T("Hourly goal").."   /   "..(goal>0 and goal.." "..T("copper") or T("Off")))
    p.window.caption:SetText(T("Last").."   "..B.n)
    local a,why=P.require("Analytics")
    if a then B.report,why=a.goal(P.data("Analytics"),B.n,goal) end
    local r=B.report
    if not r then p.note:SetText(why or "Analytics unavailable.") return end
    if r.count==0 then p.note:SetText("Use /fgui analytics start and /fgui analytics stop to record your first interval.") return end
    p.values[1]:SetText(r.used.." / "..r.count)
    p.values[2]:SetText(string.format("%.0f s",r.seconds))
    p.values[3]:SetText(signed(r.rate))
    p.values[4]:SetText(signed(r.delta))
    p.values[5]:SetText(goal>0 and r.used>0 and r.met.." / "..r.used or "—")
    p.axis:Show()
    local pitch=math.floor(1060/r.count)
    for i,row in ipairs(r.rows) do
        local b=p.bars[i]
        W.move(b,p,28+(i-1)*pitch,228) b:SetWidth(pitch-5)
        local w=math.min(65,pitch-16)
        local x=(pitch-5-w)/2
        b.surface:SetWidth(pitch-5) b.stripe:SetWidth(pitch-5)
        if b.uiCorner then W.move(b.uiCorner,b,pitch-19,0) end
        if b.uiOutline then
            b.uiOutline[1]:SetWidth(pitch-5) b.uiOutline[2]:SetWidth(pitch-5)
            W.move(b.uiOutline[4],b,pitch-6,0)
        end
        W.move(b.rule,b,1,106) b.rule:SetWidth(pitch-7)
        b.index:SetWidth(pitch-5) b.index:SetText("#"..row.index)
        b.sign:SetWidth(pitch-5)
        local v=row.value
        b.sign:SetText(v and (v==0 and "=" or v>0 and "+" or "-") or "?")
        if v and v~=0 then
            local h=math.max(2,math.abs(v)*98/r.peak)
            b.fill:SetSize(w,h)
            W.move(b.fill,b,x,v>0 and 106-h or 108)
            U.paint(b.fill,v>0 and {.32,.86,.77} or {.98,.64,.42})
            b.fill:Show()
        else b.fill:Hide() end
        b:Show()
    end
    pick(r.count)
    p.axis:SetText(goal>0 and "Hourly difference from goal   /   oldest to newest" or "Copper per hour   /   oldest to newest")
    p.note:SetText(string.format("Rate uses total net over covered time. %d unknown, %d untimed. Values rounded to copper. Select a column for details.",r.missing,r.zero))
end
local function build()
    p=U.panel(1116,680) B.panel=p
    F.art.heading(p,315,T("Session goals"),"masthead")
    p.goal=U.button(p,342,16,322,44,"",function() S.next(B.work,"rateGoal") refresh() end)
    p.window=U.button(p,675,16,133,44,"",function() B.n=B.n==5 and 10 or B.n==10 and 20 or 5 refresh() end)
    p.refresh=U.button(p,819,16,131,44,T("Refresh"),refresh)
    p.cancel=U.button(p,961,16,131,44,T("Cancel"),function() W.back("Field") end)
    p.values,p.bars={},{}
    for i,k in ipairs({"Covered","Time","Rate / h","Net vs goal","Goal met"}) do
        local x=24+(i-1)*215
        U.rect(p,x,88,206,86,{.012,.026,.046})
        U.label(p,x+13,93,180,33,T(k),"copy",muted)
        p.values[i]=U.label(p,x+13,126,185,38,"","subhead",amber)
    end
    p.axis=U.label(p,26,181,1054,39,"","copy",muted)
    for i=1,20 do
        local b=U.button(p,28,228,50,266,"",function(self) pick(self.i) end)
        b.i=i b.rule=U.rect(b,0,106,46,2,muted,"ARTWORK")
        b.fill=U.rect(b,0,0,36,85,amber,"ARTWORK")
        b.sign=U.label(b,0,211,50,25,"","entry",nil,"CENTER")
        b.index=U.label(b,0,237,50,25,"","label",muted,"CENTER")
        p.bars[i]=b
    end
    p.detail=U.label(p,26,501,1060,49,"","subhead")
    p.note=U.label(p,26,546,1060,55,"","copy",muted)
    p.ledger=U.button(p,24,610,174,46,T("Ledger"),function() W.open(W.hub,F.ledger,"Analytics") end)
    p.runs=U.button(p,210,610,249,46,T("Session groups"),function() W.open(W.hub,F.runView) end)
    p.review=U.previewButton(p,871,610,221,46,T("Review"),function()
        S.edit(W.hub.draft,"rateGoal",B.work.values.rateGoal) W.back("Review")
    end)
end
owner=R.register("SessionGoals",{wanted=function() return W.active==B end,start=function(o)
    R.on(o,"@ledger",function(_,source) if source=="Analytics" then refresh() end end)
end})
function B.open(hub)
    if not p then build() end
    B.work,B.n=F.copy(hub.draft),5
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values))) assert(R.start(owner)) refresh()
end
function B.release() R.stop(owner,"Dormant") reset() B.work=nil end
