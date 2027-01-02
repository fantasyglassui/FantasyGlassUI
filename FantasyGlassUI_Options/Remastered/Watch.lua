local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.watchView=B
local Q=F.questWatch
local p,owner,draw,refresh
local function stage()
    for _,key in ipairs({"watchCount","watchFilter"}) do S.edit(W.hub.draft,key,B.work.values[key]) end
end
draw=function()
    local v=B.work.values
    local chosen={}
    for i,r in ipairs(Q.pick(B.rows,v)) do chosen[r]=i end
    p.count.caption:SetText(T("Quest watch").."   "..S.display("watchCount",v.watchCount))
    p.filter.caption:SetText(T(v.watchFilter))
    for i,b in ipairs(p.rows) do
        local row=B.rows and B.rows[i]
        b.item=row
        if row then
            b.num:SetText(chosen[row] and tostring(chosen[row]) or "—")
            b.title:SetText(row.label)
            b.detail:SetText(row.focus and row.focus.text or T(row.state))
            b.progress:SetText(Q.status(row))
            b:highlight(chosen[row]~=nil) b:Show()
        else
            b:Hide() b.title:SetText("") b.detail:SetText("") b.progress:SetText("")
        end
    end
    p.note:SetText(B.reason or "Numbers show field order. Counts refer to the first unfinished objective. Select a row to review the quest.")
end
local function stale()
    R.cancel(owner,"favoriteLog")
    B.rows,B.reason=nil,"Quest log or favorites changed. Refresh to continue."
    draw()
end
refresh=function()
    B.rows,B.reason=nil,"Checking favorites…" draw()
    Q.start(owner,function(rows,why) B.rows,B.reason=rows,why draw() end)
end
local function build()
    p=U.panel(1112,680) B.panel=p
    F.art.heading(p,305,T("Quest watch"),"masthead")
    p.count=U.button(p,333,16,219,44,"",function() S.next(B.work,"watchCount") draw() end)
    p.filter=U.button(p,564,16,155,44,"",function() S.next(B.work,"watchFilter") draw() end)
    p.refresh=U.button(p,731,16,144,44,T("Refresh"),refresh)
    p.log=U.button(p,887,16,201,44,T("Objectives"),function() stage() W.open(W.hub,F.objectiveView) end)
    for _,x in ipairs({{"HUD",37,66},{"Favorites",116,346},{"Objective",478,399},{"Progress",902,160}}) do
        U.label(p,x[2],81,x[3],38,T(x[1]),"copy",muted,x[2]==902 and "RIGHT" or "LEFT")
    end
    p.rows={}
    for i=1,8 do
        local b=U.button(p,24,125+(i-1)*54,1064,48,"",function(self)
            local r=self.item
            if not r then return end
            if not r.absent and not F.index.recheck(r) then return stale() end
            stage() W.open(W.hub,F.objectiveView,r.absent and "favorites" or tostring(r.id))
        end)
        b.num=U.label(b,14,0,52,48,"","entry",amber)
        b.title=U.label(b,92,0,349,48,"","entry")
        b.detail=U.label(b,454,0,411,48,"","copy",muted)
        b.progress=U.label(b,878,0,161,48,"","copy",amber,"RIGHT")
        p.rows[i]=b
    end
    p.note=U.label(p,24,559,1064,43,"","copy",muted)
    p.cancel=U.button(p,24,611,152,46,T("Cancel"),function() W.back("Field") end)
    p.course=U.button(p,191,611,202,46,T("Route guide"),function() stage() W.open(W.hub,F.course) end)
    p.review=U.previewButton(p,862,611,226,46,T("Review"),function() stage() W.back("Review") end)
end
owner=R.register("WatchView",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"QUEST_LOG_UPDATE","@journal","PLAYER_ENTERING_WORLD"}) do R.on(o,ev,stale) end
end})
function B.open(hub)
    if not p then build() end
    B.work=F.copy(hub.draft)
    F.art.panel(p,F.style.forView(S.effective(B.work.values)))
    assert(R.start(owner)) refresh()
end
function B.release() R.stop(owner,"Dormant") stale() B.work=nil end
