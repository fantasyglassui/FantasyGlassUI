local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.reorder=B
local p,owner,draw,refresh
local function clear(why)
    B.d,B.result,B.reviewed,B.undo=nil,nil,nil,nil
    for _,b in ipairs(p.rows) do b:Hide() b.label:SetText("") end
    for _,b in ipairs({p.up,p.down,p.undo,p.confirm,p.next,p.reset}) do b:Hide() end
    for _,t in ipairs({p.title,p.header,p.value,p.old,p.new,p.state,p.change,p.page}) do t:SetText("") end
    p.note:SetText(why or "")
end
local function stale()
    if B.d then clear("The saved route or cursor changed. Refresh to edit again.") end
end
local function possible(n)
    local i,d=B.selected,B.d
    return i>=d.cursor and n>=d.cursor and d.section[i]==d.section[n]
end
local function shift(delta)
    local d,i=B.d,B.selected
    local n=i+delta
    if not possible(n) then return end
    if #B.undo==40 then table.remove(B.undo,1) end
    B.undo[#B.undo+1]={i=i,n=n}
    d.order[i],d.order[n]=d.order[n],d.order[i]
    B.selected=n draw()
end
draw=function()
    local d=B.d
    local out=B.api.orderPreview(d)
    if not out then return stale() end
    B.reviewed,B.result=nil,out
    local i=B.selected
    local pages=math.ceil(#d.order/6)
    local page=math.ceil(i/6)
    local w=out.stops[i]
    p.header:SetText(T("Current stop").."    "..d.cursor.." / "..#d.order.."      ·      "..T("Changes").."    "..out.changed)
    p.title:SetText(w.name)
    p.value:SetText(string.format("%s  %d      ·      %.1f, %.1f",T("Map"),w.map,100*w.x,100*w.y))
    p.state:SetText(T(i<d.cursor and "Visited" or i==d.cursor and "Current stop" or "Upcoming").."      /      "..T("Original order").."  "..d.order[i])
    p.page:SetText(page.." / "..pages)
    for j,b in ipairs(p.rows) do
        local k=j+6*(page-1)
        local row=out.stops[k]
        if row then
            b.index=k
            b.label:SetText(k.."     "..row.name)
            b.place:SetText(T("Map").."  "..row.map.."       ·       "..T("Original order").."  "..d.order[k])
            b.state:SetText(k<d.cursor and T("Visited") or k==d.cursor and T("Current stop") or d.order[k]~=k and T("Moved") or "")
            b:highlight(k==i) b:Show()
        else b:Hide() b.label:SetText("") end
    end
    p.old:SetText(T("Saved").."     "..string.format("%.3f",out.before))
    p.new:SetText(T("Draft").."     "..string.format("%.3f",out.after))
    p.change:SetText(out.before>0 and string.format("%+.1f%%",100*(out.after-out.before)/out.before) or "—")
    for _,x in ipairs({{p.up,possible(i-1)},{p.down,possible(i+1)},{p.confirm,out.changed>0},
        {p.undo,#B.undo>0},{p.reset,out.changed>0},{p.next,pages>1}}) do
        if x[2] then x[1]:Show() else x[1]:Hide() end
    end
    p.confirm.caption:SetText(T("Review"))
    p.note:SetText("Move unfinished stops within a single visit to one map. Remaining length sums coordinate distances. It excludes transitions between maps and terrain.")
end
local function save()
    if B.reviewed then
        local ok,why=B.api.commitOrder(B.d,B.reviewed)
        if ok then refresh() p.note:SetText("Order saved. Visited stops, guide and pin are unchanged.")
        else clear(why) end
        return
    end
    local view=B.api.orderPreview(B.d)
    if not view then return stale() end
    B.reviewed=view.stops
    p.confirm.caption:SetText(T("Confirm"))
    p.note:SetText("Save the displayed order? The next stop will be "..view.stops[B.d.cursor].name..".")
end
refresh=function()
    clear()
    B.api=P.require("Planner")
    if not B.api then return clear("Enable Planner to edit the route.") end
    local d,why=B.api.orderDraft()
    if not d then return clear(why) end
    if d.cursor>#d.order then return clear("Route complete. Use Route progress to undo a visit first.") end
    B.d,B.selected,B.undo=d,d.cursor,{} draw()
end
local function build()
    p=U.panel(1136,688) B.panel=p
    F.art.heading(p,352,T("Route order"),"masthead")
    p.refresh=U.button(p,395,16,151,44,T("Refresh"),refresh)
    p.reset=U.button(p,556,16,150,44,T("Reset"),refresh)
    p.undo=U.button(p,716,16,146,44,T("Undo"),function()
        local a=table.remove(B.undo) local o=B.d.order
        o[a.i],o[a.n]=o[a.n],o[a.i] B.selected=a.i draw()
    end)
    p.back=U.button(p,872,16,240,44,T("Route progress"),function() W.open(W.hub,F.itinerary) end)
    p.header=U.label(p,24,80,574,51,"","subhead",muted)
    p.rows={}
    for i=1,6 do
        local b=U.button(p,24,142+(i-1)*69,568,62,"",function(self) B.selected=self.index draw() end)
        b.label=U.label(b,15,0,381,33,"","entry")
        b.place=U.label(b,15,32,379,27,"","label",muted)
        b.state=U.label(b,401,1,153,59,"","lead",amber,"RIGHT")
        p.rows[i]=b
    end
    p.page=U.label(p,24,561,230,46,"","copy")
    p.next=U.button(p,385,561,207,46,T("Next"),function()
        B.selected=1+6*(math.ceil(B.selected/6)%math.ceil(#B.d.order/6)) draw()
    end)
    p.title=U.label(p,633,80,479,51,"","banner")
    U.rect(p,621,142,491,125,{.018,.033,.055})
    p.value=U.label(p,639,148,454,53,"","subhead")
    p.state=U.label(p,639,201,454,53,"","entry",amber)
    p.up=U.button(p,621,287,239,48,T("Move up"),function() shift(-1) end)
    p.down=U.button(p,873,287,239,48,T("Move down"),function() shift(1) end)
    U.label(p,633,361,457,41,T("Remaining length"),"subhead",muted)
    p.old=U.label(p,633,410,283,44,"","entry")
    p.new=U.label(p,633,457,283,44,"","entry")
    p.change=U.label(p,918,410,175,91,"","hero",amber,"RIGHT")
    p.confirm=U.button(p,621,532,491,61,T("Review"),save)
    p.note=U.label(p,24,617,1088,57,"","copy",muted)
end
owner=R.register("RouteOrder",{wanted=function() return W.active==B end,start=function(o)
    for _,event in ipairs({"@route","@progress","PLAYER_ENTERING_WORLD"}) do R.on(o,event,stale) end
end})
function B.open(hub)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values))) assert(R.start(owner)) refresh()
end
function B.release() R.stop(owner,"Dormant") clear() B.api=nil end
