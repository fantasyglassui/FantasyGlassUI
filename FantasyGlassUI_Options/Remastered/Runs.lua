local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.runView=B
local p,owner,draw
local function money(n) return n and string.format("%+.0f",n) or "—" end
local function seconds(n) return string.format("%.0f s",n) end
local function reset()
    B.list=nil
    for _,v in ipairs(p.values) do v:SetText("—") end
    for _,b in ipairs(p.rows) do b:Hide() end
    p.title:SetText("") p.more:Hide() p.prev:Hide() p.next:Hide()
    p.track:Hide() p.cover:Hide() p.timed:Hide()
end
draw=function()
    local g=B.list[B.index]
    local s=g.stats
    if B.index>1 then p.prev:Show() else p.prev:Hide() end
    if B.index<#B.list then p.next:Show() else p.next:Hide() end
    p.title:SetText(T("Group").."   "..B.index.." / "..#B.list.."      ·      #"..g.first.." – #"..g.last)
    for i,n in ipairs({seconds(g.span),seconds(g.pause),seconds(s.seconds),money(s.used>0 and s.net or nil),money(s.rate)}) do p.values[i]:SetText(n) end
    p.track:Show()
    for _,r in ipairs({{p.timed,g.elapsed},{p.cover,s.seconds}}) do
        if g.span>0 and r[2]>0 then r[1]:SetWidth(1060*r[2]/g.span) r[1]:Show() else r[1]:Hide() end
    end
    for i,row in ipairs(p.rows) do
        local r=g.rows[6*(B.page-1)+i]
        if r then
            row[1]:SetText("#"..r.index)
            row[2]:SetText(seconds(r.gap))
            row[3]:SetText(seconds(r.duration))
            row[4]:SetText(money(r.amount))
            row[5]:SetText(r.rate and money(r.rate) or T(r.amount==nil and "Unknown" or "Untimed"))
            row:Show()
        else row:Hide() end
    end
    if s.count>6 then p.more.caption:SetText(T("Next").."   "..B.page.." / "..math.ceil(s.count/6)) p.more:Show() else p.more:Hide() end
    p.note:SetText((g.overlap and "Clock overlap starts a new group. " or "")..s.used.." / "..s.count.." timed balances. Teal shows covered time, gold adds timing without balances. Gaps are excluded from the hourly rate.")
end
local function refresh()
    reset()
    p.gap.caption:SetText(T("Max break").."    /    "..(B.gap/60).." min")
    local a,why=P.require("Analytics")
    if a then B.list,why=a.runs(P.data("Analytics"),B.gap) end
    if not B.list or #B.list==0 then p.note:SetText(why or "Record at least one interval using /fgui analytics start and /fgui analytics stop.") return end
    B.index,B.page=#B.list,1 draw()
end
local function build()
    p=U.panel(1110,682) B.panel=p
    F.art.heading(p,371,T("Session groups"),"masthead")
    p.gap=U.button(p,410,16,240,44,"",function()
        B.gap=({[0]=300,[300]=900,[900]=1800,[1800]=0})[B.gap] refresh()
    end)
    p.refresh=U.button(p,662,16,151,44,T("Refresh"),refresh)
    p.goals=U.button(p,825,16,261,44,T("Session goals"),function() W.open(W.hub,F.goals) end)
    p.prev=U.button(p,24,83,170,44,T("Earlier"),function() B.index=B.index-1 B.page=1 draw() end)
    p.title=U.label(p,209,83,692,44,"","subhead",nil,"CENTER")
    p.next=U.button(p,916,83,170,44,T("Later"),function() B.index=B.index+1 B.page=1 draw() end)
    p.rows,p.values={},{}
    for i,k in ipairs({"Elapsed","Breaks","Covered","Net","Rate / h"}) do
        local x=24+(i-1)*214
        U.rect(p,x,145,205,72,{.014,.027,.05})
        U.label(p,x+13,150,180,28,T(k),"lead",muted)
        p.values[i]=U.label(p,x+13,178,185,34,"","subhead",amber)
    end
    p.track=U.rect(p,25,230,1060,8,{.18,.26,.34})
    p.timed=U.rect(p,25,230,1,8,amber,"BORDER")
    p.cover=U.rect(p,25,230,1,8,{.33,.89,.77},"ARTWORK")
    for i,k in ipairs({"Interval","Break before","Time","Net","Rate / h"}) do U.label(p,37+(i-1)*214,254,187,32,T(k),"copy",muted) end
    for i=1,6 do
        local row=U.box(p,24,291+(i-1)*45,1062,41)
        U.rect(row,0,0,1062,41,i%2==1 and {.038,.077,.128} or {.024,.054,.088})
        for j=1,5 do row[j]=U.label(row,13+(j-1)*214,0,187,41,"","copy",j==5 and amber or nil) end
        p.rows[i]=row
    end
    p.note=U.label(p,25,565,1055,45,"","lead",muted)
    p.back=U.button(p,24,619,174,44,T("Back"),function() W.back("Field") end)
    p.more=U.button(p,891,619,195,44,"",function() B.page=B.page%math.ceil(#B.list[B.index].rows/6)+1 draw() end)
end
owner=R.register("SessionGroups",{wanted=function() return W.active==B end,start=function(o)
    R.on(o,"@ledger",function(_,key) if key=="Analytics" then refresh() end end)
end})
function B.open(hub)
    if not p then build() end
    B.gap=300 F.art.panel(p,F.style.forView(S.effective(hub.draft.values))) assert(R.start(owner)) refresh()
end
function B.release() R.stop(owner,"Dormant") reset() end
