local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.objectiveView=B
local p,owner,refresh,draw,filter
local I=F.index
local function unarm()
    B.arm=nil
    p.route.caption:SetText(T("Add to route"))
end
local function resetDetail()
    unarm()
    B.lines=nil
    p.title:SetText("") p.stats:SetText("")
    for _,b in ipairs(p.objectives) do b:Hide() b.text:SetText("") end
    for _,b in ipairs({p.mark,p.more,p.keep,p.route}) do b:Hide() end
end
local function stale()
    R.cancel(owner,"quests")
    B.all,B.list,B.selected,B.journal=nil,nil,nil,nil
    resetDetail()
    p.next:Hide() p.page:SetText("")
    for _,b in ipairs(p.rows) do b:Hide() b.label:SetText("") b.row=nil end
    p.note:SetText("Quest log or journal changed. Refresh before continuing.")
end
local function details()
    local q=B.selected
    if not q then return end
    p.title:SetText(q.label)
    p.keep.caption:SetText(T(B.favs[q.id] and "Unfavorite" or "Favorite"))
    if B.journal then p.keep:Show() end
    if q.absent then p.stats:SetText("Outside this log snapshot. The saved ID can be removed.") return end
    B.lines=I.objectives(q)
    if not B.lines then return stale() end
    p.mark:Show()
    if B.places[q.id] then p.route:Show() end
    local count=#B.lines
    local pages=math.max(1,math.ceil(count/4))
    if pages>1 then p.more:Show() end
    p.stats:SetText("#"..q.id.."    ·    "..T(q.state).."    /    "..(count==0 and "No readable objectives" or T("Objectives").."   "..B.detail.." / "..pages))
    for i,b in ipairs(p.objectives) do
        local r=B.lines[(B.detail-1)*4+i]
        if r then
            b.text:SetText(r.text)
            b.value:SetText(r.done and T("Complete") or r.max and r.n.." / "..r.max or r.done==false and "…" or "?")
            if r.max and r.n>0 or r.done then
                b.bar:SetWidth(r.done and 550 or math.max(1,550*r.n/r.max))
                U.paint(b.bar,B.style.accent) b.bar:Show()
            else b.bar:Hide() end
            b:Show()
        end
    end
end
draw=function()
    resetDetail()
    p.favs:highlight(B.only)
    local pages=math.max(1,math.ceil(#B.list/6))
    p.page:SetText(B.page.." / "..pages)
    if pages>1 then p.next:Show() else p.next:Hide() end
    for i,b in ipairs(p.rows) do
        local q=B.list[(B.page-1)*6+i]
        b.row=q
        if q then
            b.label:SetText((B.favs[q.id] and "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:0|t  " or "")..q.label)
            b.status:SetText("#"..q.id.."    /    "..T(q.state)..(B.places[q.id] and "    ·    "..T("Bookmark") or ""))
            b:highlight(q==B.selected)
            b:Show()
        else b:Hide() end
    end
    p.note:SetText(B.message or "Favorites save up to eight quest IDs on this character. Mark here records your own location.")
    details()
end
filter=function(id)
    local result={}
    if B.only then
        for _,n in ipairs(B.order) do
            result[#result+1]=B.byID[n] or {id=n,label=T("Quest").." "..n,state="Unavailable",absent=true}
        end
    else
        for _,q in ipairs(B.all) do result[#result+1]=q end
    end
    B.list,B.page,B.selected,B.detail=result,1,result[1],1
    for i,q in ipairs(result) do if q.id==id then B.page=math.ceil(i/6) B.selected=q break end end
    draw()
    if #result==0 and not B.message then p.note:SetText(B.only and "No favorites. Select a quest in the full list." or "No visible quests.") end
end
refresh=function(id)
    stale()
    B.journal=F.travel.new()
    local j=B.journal and B.journal.j
    B.favs,B.places,B.all,B.byID,B.message={},{},{},{},nil
    B.order=j and j.favorites or {}
    for _,key in ipairs(B.order) do B.favs[key]=true end
    for _,point in ipairs(j and j.places or {}) do if point.questID then B.places[point.questID]=point end end
    local cursor=0
    local function batch()
        local rows,why,nextIndex=I.read("Quests",cursor,32)
        for _,q in ipairs(rows) do
            if not B.byID[q.id] then B.all[#B.all+1]=q B.byID[q.id]=q end
        end
        if nextIndex then
            cursor=nextIndex
            if not R.schedule(owner,"quests",2,batch) then stale() end
        else
            if why~="Visible entries only" then B.message=why end
            filter(id)
        end
    end
    p.note:SetText("Reading quest log…")
    batch()
end
local function current()
    local q=B.selected
    local row=q and not q.absent and I.recheck(q)
    if row and row.label==q.label then return row end
    stale()
end
local function favorite()
    local d,q=B.journal,B.selected
    if not q or not F.travel.current(d) then return stale() end
    if not q.absent and not current() then return end
    local fav=F.copy(B.order)
    if B.favs[q.id] then
        for i,n in ipairs(fav) do if n==q.id then table.remove(fav,i) break end end
    elseif #fav>=8 then p.note:SetText("Eight favorites saved. Remove one first.") return
    else fav[#fav+1]=q.id end
    d.j.favorites=fav d.dirty=true
    local ok,why=F.travel.commit(d)
    if ok then refresh(q.id) else stale() p.note:SetText(why) end
end
local function route()
    local q=current()
    if not q or not F.travel.current(B.journal) then return stale() end
    local pack,why=P.require("Planner")
    if not pack then p.note:SetText(why or "Planner unavailable.") return end
    local plan=P.data("Planner")
    if not plan or not pack.valid(plan) then return stale() end
    local point,msg=pack.bookmark(plan,q.id)
    if not point then p.note:SetText(msg) return end
    if not B.arm then
        B.arm={id=q.id,count=#plan,plan=plan}
        p.note:SetText(F.travel.coordinates(point).."    ·    Append this bookmark? Earlier visits stay completed.")
        p.route.caption:SetText(T("Confirm"))
    elseif B.arm.id~=q.id or #plan~=B.arm.count or #plan>0 and B.arm.plan~=plan then stale()
    else
        unarm()
        p.note:SetText(P.run("Planner","bookmark "..q.id.." confirm"))
    end
end
local function build()
    p=U.panel(1120,685) B.panel=p
    F.art.heading(p,418,T("Quest objectives"),"masthead")
    p.favs=U.button(p,460,16,172,44,T("Favorites"),function()
        B.only=not B.only if B.list then filter() else refresh() end
    end)
    p.refresh=U.button(p,644,16,146,44,T("Refresh"),function() refresh(B.selected and B.selected.id) end)
    p.log=U.button(p,802,16,146,44,T("Fieldbook"),function() W.open(W.hub,F.fieldbook,"Quests") end)
    p.back=U.button(p,960,16,136,44,T("Back"),function() W.back("Field") end)
    p.rows,p.objectives={},{}
    for i=1,6 do
        local b=U.button(p,24,92+(i-1)*75,448,67,"",function(self) B.selected,B.detail=self.row,1 draw() end)
        b.label=U.label(b,15,2,416,34,"","entry")
        b.status=U.label(b,15,35,417,26,"","lead",muted)
        p.rows[i]=b
    end
    p.title=U.label(p,507,86,589,52,"","banner")
    p.stats=U.label(p,507,138,589,36,"","lead",muted)
    for i=1,4 do
        local b=U.box(p,506,187+(i-1)*84,590,77)
        U.rect(b,0,0,590,77,{.013,.031,.05})
        b.text=U.label(b,18,1,419,64,"","copy")
        b.value=U.label(b,444,1,125,64,"","copy",amber,"RIGHT")
        b.bar=U.rect(b,18,66,1,4,muted,"ARTWORK")
        p.objectives[i]=b
    end
    p.page=U.label(p,24,553,86,43,"","copy",muted)
    p.next=U.button(p,132,553,148,44,T("Next"),function()
        B.page=B.page%math.ceil(#B.list/6)+1 B.selected=B.list[(B.page-1)*6+1] B.detail=1 draw()
    end)
    p.keep=U.button(p,292,553,180,44,T("Favorite"),favorite)
    p.more=U.button(p,506,553,159,44,T("More"),function() B.detail=B.detail%math.ceil(#B.lines/4)+1 draw() end)
    p.mark=U.button(p,678,553,194,44,T("Mark here"),function() local q=current() if q then W.open(W.hub,F.compass,q) end end)
    p.route=U.button(p,885,553,211,44,T("Add to route"),route)
    p.note=U.label(p,24,600,631,77,"","copy",muted)
    p.maps=U.button(p,667,614,206,44,T("Quest maps"),function() W.open(W.hub,F.questMap) end)
    p.watch=U.button(p,885,614,211,44,T("Quest watch"),function() W.open(W.hub,F.watchView) end)
end
owner=R.register("Objectives",{wanted=function() return W.active==B end,start=function(o)
    for _,event in ipairs({"QUEST_LOG_UPDATE","PLAYER_ENTERING_WORLD","@journal"}) do R.on(o,event,stale) end
    R.on(o,"@route",function() if B.arm then stale() end end)
end})
function B.open(hub,arg)
    if not p then build() end
    B.only=arg=="favorites"
    B.style=F.style.forView(S.effective(hub.draft.values))
    F.art.panel(p,B.style)
    assert(R.start(owner))
    refresh(tonumber(arg))
end
function B.release()
    stale() R.stop(owner,"Dormant") B.byID,B.order,B.places,B.favs=nil,nil,nil,nil
end
