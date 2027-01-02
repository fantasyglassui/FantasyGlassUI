local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.quoteView=B
local owner,p,draw,refresh
local modes={"Newest","Movers","Stale","Project"}
local function clear(msg)
    B.list,B.selected,B.expiry,B.at=nil,nil,nil,nil
    for _,b in ipairs(p.rows) do b.row=nil b:Hide() b.name:SetText("") b.cost:SetText("") b.change:SetText("") end
    for _,bar in ipairs(p.bars) do bar:Hide() end
    for _,label in ipairs({p.title,p.range,p.page,p.value,p.est}) do label:SetText("") end
    p.stock:Hide() p.market:Hide() p.next:Hide() p.sample:Hide()
    p.note:SetText(msg or "")
end
local function stale() clear("Quotes, inventory or time changed. Refresh to recalculate.") end
local function expired()
    local now=C.number(time)
    return B.at and (not now or now<B.at or B.expiry and now>B.expiry) or not B.at and now~=nil
end
local function handoff(view)
    local r=B.selected
    if not r then return end
    if expired() then return stale() end
    local qty=B.mode==4 and r.missing or 1
    if view==F.market and B.mode==4 then
        local pack=P.require("Workbench")
        local rows=pack and pack.shopping(P.data("Workbench"),"Project")
        local valid=false
        for _,line in ipairs(rows or {}) do
            if line.id==r.id and line.missing==r.missing and r.missing and r.missing>0 then valid=true end
        end
        if not valid then return stale() end
    end
    W.open(W.hub,view,tostring(r.id)..(view==F.market and " "..qty or ""))
end
local function plot(r)
    local list=r.series
    local low,high=math.huge,0
    for _,q in ipairs(list) do low=math.min(low,q.cost) high=math.max(high,q.cost) end
    for i,bar in ipairs(p.bars) do
        local q=list[i]
        if q then
            local h=math.max(2,math.floor(q.cost/high*144))
            W.move(bar,p,626+60*(i-1),318-h) bar:SetSize(41,h)
            local col=i==B.sample and amber or B.style.accent
            bar:SetColorTexture(col[1],col[2],col[3],1) bar:Show()
        else bar:Hide() end
    end
    p.title:SetText(F.index.title(r.id).."   /   #"..r.id)
    if #list>0 then
        p.range:SetText(string.format("%s   %.0f – %.0f     /     %s",T("Unit copper"),low,high,T(r.fresh and "Fresh" or "Stale")))
        local q=list[B.sample]
        local now=C.number(time)
        local age=now and q.at<=now and math.floor((now-q.at)/60).." min" or "?"
        p.value:SetText(string.format("%d / %d     ·     %.0f copper     ·     %s",B.sample,#list,q.cost,age))
        p.sample:Show()
    else p.range:SetText(T("No quote")) p.value:SetText("") p.sample:Hide() end
    local change=r.delta and string.format("%+.0f copper    /    %+.1f%%",r.delta,r.percent) or "No comparable previous entry."
    if B.mode==4 then
        change=T("Missing").."   "..(r.missing or "?").."    /    "..(r.missing==0 and "Covered" or
            r.estimate and string.format("%.0f copper before fees",r.estimate) or "No verified estimate")
    end
    p.est:SetText(change)
    p.stock:Show()
    if B.mode~=4 or r.missing and r.missing>0 then p.market:Show() else p.market:Hide() end
end
draw=function()
    if not B.list then return end
    local pages=math.max(1,math.ceil(#B.list/7))
    p.page:SetText(#B.list.."   /   "..T("Page").." "..B.page.." / "..pages)
    if pages>1 then p.next:Show() else p.next:Hide() end
    for i,b in ipairs(p.rows) do
        local r=B.list[(B.page-1)*7+i]
        b.row=r
        if r then
            b.name:SetText(F.index.title(r.id))
            b.cost:SetText(r.cost and string.format("%.0f",r.cost) or "—")
            b.change:SetText(not r.cost and "—" or not r.fresh and T("Stale") or r.percent and string.format("%+.1f%%",r.percent) or "—")
            b:highlight(r==B.selected) b:Show()
        else b:Hide() end
    end
    if B.selected then plot(B.selected) else p.title:SetText(T("No matches")) end
end
refresh=function()
    clear()
    local mode=modes[B.mode]
    p.mode.caption:SetText(T(mode))
    local g,reason=P.require("Gold")
    if not g then return clear(reason or "Gold unavailable.") end
    local lines
    if mode=="Project" then
        local w,why=P.require("Workbench")
        if not w then return clear(why or "Workbench unavailable.") end
        lines,why=w.shopping(P.data("Workbench"),"Project")
        if not lines then return clear(why) end
    end
    local now=C.number(time)
    local list,why,expiry=g.notebook(P.data("Gold"),now,mode,lines)
    if not list then return clear(why) end
    B.at,B.expiry,B.list,B.page,B.selected=now,expiry,list,1,list[1]
    B.sample=list[1] and #list[1].series or 0
    p.note:SetText(#list==0 and "Save a manual price with /fgui gold quote <item ID> <unit copper>, or change the filter." or
        "Manual unit prices in entry order. Movers rank by absolute percentage change. Project estimates exclude prices older than 24 hours.")
    draw()
end
local function build()
    p=U.panel(1136,676) B.panel=p
    F.art.heading(p,391,T("Quote history"),"masthead")
    p.mode=U.button(p,442,16,221,44,"",function() B.mode=B.mode%4+1 refresh() end)
    p.refresh=U.button(p,675,16,194,44,T("Refresh"),refresh)
    p.back=U.button(p,881,16,231,44,T("Back"),function() W.back("Field") end)
    U.label(p,38,84,236,43,T("Item"),"entry",muted)
    U.label(p,279,84,155,43,T("Unit copper"),"copy",muted,"RIGHT")
    U.label(p,446,84,121,43,T("Change"),"copy",muted,"RIGHT")
    p.rows,p.bars={},{}
    for i=1,7 do
        local b=U.button(p,24,136+(i-1)*59,560,52,"",function(self) B.selected=self.row B.sample=#self.row.series draw() end)
        b.name=U.label(b,14,0,244,52,"","entry")
        b.cost=U.label(b,261,0,149,52,"","copy",nil,"RIGHT")
        b.change=U.label(b,418,0,125,52,"","copy",amber,"RIGHT")
        p.rows[i]=b
    end
    p.title=U.label(p,614,79,498,45,"","headline")
    p.range=U.label(p,614,124,498,35,"","copy",muted)
    U.rect(p,614,166,498,153,{.014,.029,.057})
    for i=1,8 do p.bars[i]=U.rect(p,614,175,40,100,amber,"ARTWORK") end
    p.value=U.label(p,614,327,498,43,"","entry")
    p.sample=U.button(p,614,379,498,47,T("Next entry"),function() B.sample=B.sample%#B.selected.series+1 plot(B.selected) end)
    p.est=U.label(p,614,433,498,64,"","copy",amber)
    p.stock=U.button(p,614,505,244,48,T("Stock finder"),function() handoff(F.stock) end)
    p.market=U.button(p,870,505,242,48,T("Market"),function() handoff(F.market) end)
    p.page=U.label(p,27,560,330,45,"","copy",muted)
    p.next=U.button(p,390,558,194,47,T("Next"),function()
        B.page=B.page%math.ceil(#B.list/7)+1 B.selected=B.list[(B.page-1)*7+1] B.sample=#B.selected.series draw()
    end)
    p.note=U.label(p,24,609,1088,56,"","lead",muted)
end
owner=R.register("QuoteHistory",{wanted=function() return W.active==B end,start=function(o)
    R.on(o,"@projects",stale) R.on(o,"PLAYER_ENTERING_WORLD",stale)
    for _,ev in ipairs({"BAG_UPDATE","BAG_UPDATE_DELAYED","BANKFRAME_CLOSED","PLAYERBANKSLOTS_CHANGED"}) do
        R.on(o,ev,function() if B.mode==4 then stale() end end)
    end
    local elapsed,minutes=0,0
    p:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=1 then
            minutes=minutes+elapsed elapsed=0
            if B.list and expired() then refresh()
            elseif minutes>=60 and B.selected then minutes=0 plot(B.selected) end
        end
    end)
end,stop=function() p:SetScript("OnUpdate",nil) end})
function B.open(hub,args)
    if not p then build() end
    B.style=F.style.forView(S.effective(hub.draft.values)) F.art.panel(p,B.style)
    B.mode=args=="project" and 4 or 1
    assert(R.start(owner)) refresh()
end
function B.release() R.stop(owner,"Dormant") clear() end
