local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.errands=B
local p,owner,draw,refresh
local function clear(why)
    B.batch,B.route,B.plan,B.chosen,B.work,B.from,B.deadline,B.original=nil,nil,nil,nil,nil,nil,nil,nil
    for _,list in ipairs({p.items,p.stops,p.preview}) do
        for _,b in ipairs(list) do b.row=nil b:Hide() end
    end
    p.title:SetText("") p.detail:SetText("") p.total:SetText("")
    p.next:Hide() p.more:Hide() p.review:Hide() p.edit:Hide()
    p.note:SetText(why or "Route, project, guide or bag readings changed. Refresh before assigning stops.")
end
local function expired()
    if not B.deadline then return false end
    local now=C.number(time)
    return not now or now<B.from or now>B.deadline
end
local function inspect()
    if not B.batch or expired() or B.route~=P.data("Planner") or B.work~=P.data("Workbench") then return end
    if B.work.id~=B.original.id or B.work.need~=B.original.need or B.work.target~=B.original.target or B.work.yield~=B.original.yield then return end
    for id,n in pairs(B.work.parts or {}) do if B.original.parts[id]~=n then return end end
    for id,n in pairs(B.original.parts) do if not B.work.parts or B.work.parts[id]~=n then return end end
    for _,r in ipairs(B.original.rows) do if C.count(r.id)~=r.held then return end end
    return true
end
local function review()
    if not inspect() then return clear() end
    if B.plan then
        if not B.planner.sameRoute(B.route,B.plan.stops) or C.locked() then return clear() end
        local n=#B.plan.steps
        local ok,why=F.travel.commit(B.plan.draft)
        clear(ok and ("Added "..n.." steps to your guide. The route and project are unchanged.") or why)
        return
    end
    local why
    B.plan,why=B.planner.errands(B.route,B.batch.rows,B.chosen)
    if not B.plan then p.note:SetText(why) return end
    B.page=1 draw()
end
draw=function()
    if not B.batch then return end
    local rows=B.batch.rows
    local n,total=0,0
    for _,r in ipairs(rows) do
        if B.chosen[r.id] then
            n=n+1
            if total and r.buy and total+r.buy<9e15 then total=total+r.buy else total=nil end
        end
    end
    p.review:Show()
    p.review.caption:SetText(T(B.plan and "Confirm" or "Review"))
    p.total:SetText(T("Assigned").."   "..n.." / "..#rows.."      ·      "..T("Purchase cost").."   "..(total and string.format("%.0f",total) or "?").." "..T("copper"))
    local pages=math.ceil((B.plan and #B.plan.steps or #rows)/6)
    if pages>1 then p.next.caption:SetText(T("Next").."    "..B.page.." / "..pages) p.next:Show() else p.next:Hide() end
    for i=1,6 do
        local b,c=p.items[i],p.stops[i]
        b:Hide() c:Hide() p.preview[i]:Hide()
        local j=(B.page-1)*6+i
        if B.plan then
            local entry=B.plan.steps[j]
            if entry then p.preview[i]:SetText(j.."     "..entry.label) p.preview[i]:Show() end
        else
            local r=rows[j]
            if r then
                b.row=r b.title:SetText(F.index.title(r.id).."    × "..r.missing)
                b.text:SetText("#"..r.id.."     ·     "..(r.buy and string.format("%.0f",r.buy) or "?").." "..T("copper"))
                b.dest:SetText(B.chosen[r.id] and ">  "..B.chosen[r.id] or "—")
                b:highlight(B.selected==r.id) b:Show()
            end
            local k=6*(B.start-1)+i
            local w=B.route[k]
            if w then
                c.row=k c.title:SetText(k.."     "..w.name)
                c.text:SetText(string.format("%s %d    /    %.1f, %.1f",T("Map"),w.map,w.x*100,w.y*100))
                c:highlight(B.chosen[B.selected]==k) c:Show()
            end
        end
    end
    if B.plan then
        p.more:Hide() p.edit:Show()
        p.title:SetText(T("Guide steps").."   /   "..n)
        p.detail:SetText(T("Total").."   "..#B.plan.draft.j.steps.." / 50")
        p.note:SetText("Confirm appends the listed steps in route order. No prices, inventory observations or order changes are saved to Planner.")
    else
        p.edit:Hide()
        if #B.route>6 then p.more:Show() p.more.caption:SetText(T("Stops").."   "..B.start.." / "..math.ceil(#B.route/6)) else p.more:Hide() end
        p.title:SetText(B.work.label.."    /    "..T("Missing"))
        p.detail:SetText(T("Stops").."    ·    #"..B.selected)
        p.note:SetText("Choose a shortage and its stop. Select the same stop again to remove it. No vendor stock is implied. Unknown bag counts omitted    /    "..B.unknown)
    end
end
refresh=function()
    clear()
    p.prices:highlight(B.prices)
    local w,why=P.require("Workbench")
    if not w then return clear(why) end
    local a,msg=P.require("Planner")
    if not a then return clear(msg) end
    local src,t=P.data("Workbench"),P.data("Planner")
    if not src or not w.valid(src) or not src.id then return clear("Add a Workbench project first.") end
    if not a.valid(t) or #t==0 then return clear("Add a route stop with /fgui plan add NAME first.") end
    local price,age
    if B.prices then
        local g=P.require("Gold")
        if g then price,why,age=g.estimator() end
    end
    local batch=w.batch(src,math.ceil((src.target or 1)/(src.yield or 1)),nil,price)
    local rows,unknown={},0
    for _,r in ipairs(batch.rows) do
        if r.missing==nil then unknown=unknown+1 elseif r.missing>0 then rows[#rows+1]=r end
    end
    if #rows==0 then return clear("No confirmed direct shortages. Unknown counts    /    "..unknown) end
    if age then B.from,B.deadline=age() end
    B.route,B.work,B.batch,B.planner,B.unknown=t,src,batch,a,unknown
    B.original={rows=batch.rows,id=src.id,need=src.need,target=src.target,yield=src.yield,parts=F.copy(src.parts or {})}
    batch.rows=rows
    B.chosen,B.selected,B.start,B.page={},rows[1].id,1,1 draw()
    if B.prices and not price then p.note:SetText("Gold unavailable. Assignments still work without estimates.") end
end
local function build()
    p=U.panel(1142,700) B.panel=p
    F.art.heading(p,408,T("Shopping route"),"masthead")
    p.prices=U.button(p,374,16,179,44,T("Prices"),function()
        B.prices=not B.prices
        local chosen,source,route=B.chosen,B.work,B.route
        refresh()
        if chosen and B.work==source and B.route==route and B.batch then
            for _,r in ipairs(B.batch.rows) do B.chosen[r.id]=chosen[r.id] end
            draw()
        end
    end)
    p.refresh=U.button(p,565,16,151,44,T("Refresh"),refresh)
    p.refresh.helpText="Refresh clears all unconfirmed assignments."
    p.back=U.button(p,873,16,114,44,T("Back"),function() W.back("Field") end)
    p.costs=U.button(p,728,16,133,44,T("Batch costs"),function() W.open(W.hub,F.batches) end)
    p.edit=U.button(p,999,16,119,44,T("Edit"),function() B.plan=nil B.page=1 draw() end)
    p.title=U.label(p,26,82,525,48,"","section")
    p.detail=U.label(p,596,82,516,48,"","subhead",muted)
    p.items,p.stops,p.preview={},{},{}
    for i=1,6 do
        local y=139+(i-1)*64
        local b=U.button(p,24,y,536,58,"",function(self) B.selected=self.row.id draw() end)
        b.title=U.label(b,14,1,398,30,"","copy") b.text=U.label(b,14,29,398,26,"","label",muted)
        b.dest=U.label(b,419,0,96,58,"","subhead",amber,"RIGHT") p.items[i]=b
        local c=U.button(p,582,y,536,58,"",function(self)
            local k=B.selected
            if B.chosen[k]==self.row then B.chosen[k]=nil else B.chosen[k]=self.row end
            draw()
        end)
        c.title=U.label(c,14,1,504,30,"","copy") c.text=U.label(c,14,29,504,26,"","label",muted)
        p.stops[i]=c
        p.preview[i]=U.label(p,35,y,1068,56,"","entry")
    end
    p.next=U.button(p,24,537,199,44,"",function()
        B.page=B.page%math.ceil((B.plan and #B.plan.steps or #B.batch.rows)/6)+1 draw()
    end)
    p.total=U.label(p,235,537,665,44,"","copy",amber,"CENTER")
    p.more=U.button(p,922,537,196,44,"",function() B.start=B.start%math.ceil(#B.route/6)+1 draw() end)
    p.note=U.label(p,24,595,817,85,"","copy",muted)
    p.review=U.button(p,864,612,254,52,"",review)
end
owner=R.register("ShoppingRoute",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"@projects","@route","@journal","BAG_UPDATE","BAG_UPDATE_DELAYED","PLAYER_ENTERING_WORLD"}) do R.on(o,ev,function() if B.batch then clear() end end) end
    local elapsed=0
    p:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=.5 then elapsed=0 if expired() then clear() end end
    end)
end,stop=function() p:SetScript("OnUpdate",nil) end})
function B.open(hub)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    B.prices=false assert(R.start(owner)) refresh()
end
function B.release() R.stop(owner,"Dormant") clear("") B.planner=nil end
