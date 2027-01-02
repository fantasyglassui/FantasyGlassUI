local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.budgetBook=B
local p,owner,refresh,draw
local modes={"Project","All","Chain"}
local function invalidate(msg)
    B.book=nil
    p.title:SetText("") p.total:SetText("") p.change:SetText("")
    p.note:SetText(msg or "Budget expired. Refresh to check materials and quotes.")
    p.page:SetText("") p.next:Hide()
    for _,b in ipairs(p.rows) do b.row=nil b:Hide() end
end
local function stale()
    invalidate()
end
local function money(n)
    return n and string.format("%.0f",n) or "?"
end
local function delta(n)
    return n and string.format("%+.0f",n) or "–"
end
local function expired()
    local t=B.book and B.book.totals
    if not t or not t.untilTime then return false end
    local now=C.number(time)
    return not now or now<t.at or now>t.untilTime
end
local function market(self)
    local r=self.row
    if not r or expired() or C.count(r.id)~=r.actual then return stale() end
    if r.need>1e8 then p.note:SetText("Quantity exceeds the market limit.") return end
    W.open(W.hub,F.market,r.id.." "..r.need)
end
draw=function()
    if not B.book then return end
    local rows={}
    for _,r in ipairs(B.book.rows) do
        if not B.needed or r.missing~=0 then rows[#rows+1]=r end
    end
    B.pages=math.max(1,math.ceil(#rows/6))
    p.page:SetText(B.page.." / "..B.pages)
    if B.pages>1 then p.next:Show() else p.next:Hide() end
    p.filter:highlight(B.needed)
    for i,b in ipairs(p.rows) do
        local r=rows[6*(B.page-1)+i]
        b.row=r
        if r then
            b.title:SetText(F.index.title(r.id))
            b.id:SetText("#"..r.id)
            b.need:SetText((r.actual or "?").." / "..r.need)
            b.short:SetText(tostring(r.missing or "?"))
            b.cost:SetText(money(r.cost))
            b.change:SetText(delta(r.change))
            b.share:SetText(r.share and string.format("%.1f%%",100*r.share) or "–")
            b.helpText=(r.explanation or (r.missing==0 and "Covered." or "Counts or quotes unavailable.")).." Open Market for the full requirement."
            b:Show()
        else b:Hide() end
    end
end
refresh=function()
    invalidate("")
    p.mode.caption:SetText(T(modes[B.mode]))
    local w,why=P.require("Workbench")
    if not w then return invalidate(why or "Workbench unavailable.") end
    B.book,why=w.budget(P.data("Workbench"),modes[B.mode])
    if not B.book then return invalidate(why) end
    local t=B.book.totals
    p.title:SetText(B.book.title)
    if t then
        p.total:SetText((t.total and T("Total") or T("Subtotal")).."    "..money(t.known).." "..T("copper")..(t.balance or ""))
        p.change:SetText(T("Change").."    "..delta(t.change))
        p.note:SetText(string.format("%d / %d shortages priced    ·    %d with prior prices    ·    %d unknown bag counts",t.priced,t.short,t.matched,t.unknown))
    else
        p.total:SetText("Prices unavailable")
        p.note:SetText(B.book.reason or "Gold unavailable.")
    end
    B.page=1
    draw()
end
local function build()
    p=U.panel(1120,665) B.panel=p
    F.art.heading(p,407,T("Project budget"),"masthead")
    p.mode=U.button(p,436,16,148,44,"",function() B.mode=B.mode%3+1 refresh() end)
    p.mode.helpText="Compare the current project, all projects or the active production chain against items in bags."
    p.filter=U.button(p,596,16,199,44,T("Needed only"),function() B.page=1 B.needed=not B.needed draw() end)
    p.refresh=U.button(p,807,16,139,44,T("Refresh"),refresh)
    p.back=U.button(p,958,16,138,44,T("Back"),function() W.back("Field") end)
    p.title=U.label(p,24,79,1065,41,"","section",muted)
    p.total=U.label(p,24,124,738,46,"","banner")
    p.change=U.label(p,771,124,317,46,"","headline",amber,"RIGHT")
    p.note=U.label(p,24,173,1068,38,"","copy",muted)
    local fields={{"title","Item",14,233},{"id","ID",254,125},{"need","Bags / need",385,157},
        {"short","Short",549,86},{"cost","Cost",642,157},{"change","Change",806,145},{"share","Share",960,92}}
    for i,col in ipairs(fields) do U.label(p,24+col[3],220,col[4],32,T(col[2]),"lead",muted,i>2 and "RIGHT" or "LEFT") end
    p.rows={}
    for i=1,6 do
        local b=U.button(p,24,260+(i-1)*51,1072,45,"",market)
        for j,col in ipairs(fields) do
            b[col[1]]=U.label(b,col[3],0,col[4],45,"","copy",j==2 and muted or j==5 and amber or nil,j>2 and "RIGHT" or "LEFT")
        end
        p.rows[i]=b
    end
    p.funding=U.button(p,24,594,349,46,T("Project funding"),function()
        W.open(W.hub,F.funding,B.mode==2 and "all" or "active")
    end)
    p.recipes=U.button(p,388,594,184,46,T("Recipe steps"),function() W.open(W.hub,F.recipeView) end)
    p.allocate=U.button(p,587,594,185,46,T("Allocation"),function() W.open(W.hub,F.allocation) end)
    p.page=U.label(p,784,594,117,46,"","copy",muted,"CENTER")
    p.next=U.button(p,919,594,177,46,T("Next"),function() B.page=B.page%B.pages+1 draw() end)
end
owner=R.register("BudgetBook",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"@projects","BAG_UPDATE","BAG_UPDATE_DELAYED","PLAYER_MONEY","PLAYER_ENTERING_WORLD"}) do R.on(o,ev,stale) end
    local elapsed=0
    p:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=1 then elapsed=0 if expired() then stale() end end
    end)
end,stop=function() p:SetScript("OnUpdate",nil) end})
function B.open(hub,args)
    if not p then build() end
    B.mode,B.needed=args=="all" and 2 or args=="chain" and 3 or 1,false
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    assert(R.start(owner))
    refresh()
end
function B.release() R.stop(owner,"Dormant") invalidate("") end
