local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,P,R=F.workspace,F.ui,F.T,F.providers,F.runtime
local B={}
F.sections=B
local p,owner,draw
local muted={.73,.84,.91}
local function clear(msg)
    if B.pack then B.pack.discard(B.preview) end
    B.preview=nil
    for _,r in ipairs(p.rows) do r:Hide() end
    for _,b in ipairs({p.prev,p.next,p.apply}) do b:Hide() end
    p.info:SetText(msg)
    p.page:SetText("")
end
draw=function()
    local v=B.preview
    if not v or v~=B.pack.preview() then clear("Review expired. Refresh to compare again.") return end
    for i,b in ipairs(p.rows) do
        local n=B.page*5+i
        local old,new=v.source[n],v.after[n]
        if old then
            b.id:SetText(n.."    /    "..old.map)
            b.name:SetText(old.name)
            b.proposed:SetText(new.name)
            b.tag:SetText(v.edges[n] and T("Fixed") or v.order[n]==n and "—" or "From "..v.order[n])
            U.paint(b.stripe,v.order[n]==n and {.14,.21,.28} or {1,.78,.38})
            b:Show()
        else b:Hide() end
    end
    local pages=math.ceil(#v.order/5)
    p.page:SetText((B.page+1).." / "..pages)
    if B.page>0 then p.prev:Show() else p.prev:Hide() end
    if B.page+1<pages then p.next:Show() else p.next:Hide() end
    B.seen[B.page]=true
    for i=0,pages-1 do if not B.seen[i] then p.apply:Hide() return end end
    p.apply:Show()
end
local function refresh()
    clear("")
    local pack,why=P.require("Planner")
    if not pack then clear(why) return end
    local t=P.data("Planner")
    if not t or not pack.valid(t) then clear("Route unavailable. Earlier data preserved.") return end
    local msg=pack.sections(t,true)
    B.pack,B.preview,B.seen,B.page=pack,pack.preview(),{},0
    if not B.preview then clear(msg) return end
    p.info:SetText(B.preview.improved.." / "..B.preview.runs.." sections shortened. Review every page to apply.")
    draw()
end
local function apply()
    if not B.preview or B.preview~=B.pack.preview() then clear("Preview changed. Refresh to compare again.") return end
    for i=0,math.ceil(#B.preview.order/5)-1 do if not B.seen[i] then return end end
    clear(P.run("Planner","apply"))
end
local function build()
    p=U.panel(1040,644)
    B.panel=p
    F.art.heading(p,460,T("Route sections"),"masthead")
    p.refresh=U.button(p,682,16,160,44,T("Refresh"),refresh)
    p.back=U.button(p,854,16,162,44,T("Back"),function() W.open(W.hub,F.atlas) end)
    p.info=U.label(p,24,78,988,48,"","subhead")
    for _,r in ipairs({{38,143,"Stop / Map"},{194,314,"Saved order"},{524,306,"Proposed order"},{855,139,"Change"}}) do
        U.label(p,r[1],126,r[2],44,T(r[3]),"copy",muted)
    end
    p.rows={}
    for i=1,5 do
        local b=U.box(p,24,176+(i-1)*60,992,54)
        U.rect(b,0,0,992,54,{.043,.085,.128})
        b.stripe=U.rect(b,0,0,4,54,muted,"BORDER")
        b.id=U.label(b,14,0,145,54,"","copy",muted)
        b.name=U.label(b,170,0,314,54,"","copy")
        b.proposed=U.label(b,500,0,306,54,"","copy")
        b.tag=U.label(b,831,0,145,54,"","copy",{1,.82,.51})
        p.rows[i]=b
    end
    p.prev=U.button(p,24,491,140,48,T("Previous"),function() B.page=B.page-1 draw() end)
    p.next=U.button(p,301,491,140,48,T("Next"),function() B.page=B.page+1 draw() end)
    p.page=U.label(p,165,491,135,48,"","copy",muted,"CENTER")
    p.apply=U.button(p,793,491,223,48,T("Apply order"),apply)
    U.label(p,24,550,987,70,"Each map visit keeps its first and last stop. Straight lines ignore terrain and travel time. Back discards the preview. Use /fgui plan undo to restore the previous order.","copy",muted)
end
owner=R.register("Sections",{wanted=function() return W.active==B end,
    start=function(o) R.on(o,"@route",function() clear("Route changed. Refresh to compare again.") end) end})
function B.open(hub)
    if not p then build() end
    F.art.panel(p,F.style.forView(F.settings.effective(hub.draft.values)))
    assert(R.start(owner))
    refresh()
end
function B.release()
    R.stop(owner,"Dormant")
    clear("")
    B.pack,B.seen=nil,nil
end
