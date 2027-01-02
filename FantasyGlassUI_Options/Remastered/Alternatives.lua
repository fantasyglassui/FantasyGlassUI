local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.alternatives=B
local p,owner,draw,refresh
local function clear(msg)
    R.cancel(owner,"bags")
    B.source,B.result,B.scan=nil,nil,nil
    p.goal:SetText("") p.summary:SetText("")
    for _,list in ipairs({p.variants,p.items}) do
        for _,b in ipairs(list) do b:Hide() b.row=nil b.title:SetText("") b.note:SetText("") end
    end
    p.more:Hide() p.next:Hide()
    p.info:SetText(msg or "Inventory or projects changed. Refresh to compare.")
end
local function fresh()
    if not B.source or P.data("Workbench")~=B.source then return false end
    local q=B.result and B.result.quotes
    if not q or not q.untilTime then return true end
    local now=C.number(time)
    return now and now>=q.at and now<=q.untilTime
end
local function num(n) return n and string.format("%.0f",n) or "—" end
draw=function()
    if not fresh() then return clear() end
    local out=B.result
    local start=math.floor((B.focus-1)/5)*5
    p.goal:SetText(F.index.title(out.output).."    /    "..T("Target").."   "..out.target)
    for i,b in ipairs(p.variants) do
        local r=out.projects[start+i]
        b.row=r
        if r then
            b.index=start+i
            b.title:SetText(r.label)
            b.note:SetText(r.reason or (T("Batches").." "..r.root.batches.."     "..T("Surplus").." "..r.root.surplus))
            b.money:SetText(num(r.cost))
            b:highlight(b.index==B.focus) b:Show()
        else b:Hide() end
    end
    if #out.projects>5 then p.next:Show() end
    local selected=out.projects[B.focus]
    for i,b in ipairs(p.items) do
        local r=selected.lines[B.offset+i]
        b.row=r
        if r then
            b.title:SetText(F.index.title(r.id))
            b.note:SetText("#"..r.id.."    ·    "..T("Bags").." "..num(r.actual))
            b.need:SetText(num(r.need)) b.short:SetText(num(r.missing))
            b.money:SetText(num(r.cost)) b:Show()
        else b:Hide() end
    end
    if #selected.lines>5 then p.more:Show() else p.more:Hide() end
    local diff=selected.delta and string.format("   ·   %+.0f vs active",selected.delta) or ""
    p.summary:SetText(selected.reason or (selected.short.." short    ·    "..selected.unknown.." unknown"..diff))
    p.info:SetText(out.reason or (#out.projects==1 and "Only one recipe. Assign the same output ID to another Workbench project to compare."
        or "Each alternative uses the same stock and target independently. Prices are in copper for missing materials, before fees."))
end
refresh=function()
    clear()
    p.prices:highlight(B.prices)
    local w,why=P.require("Workbench")
    if not w then return clear(why or "Workbench unavailable.") end
    local t=P.data("Workbench")
    if not t or not w.valid(t) or not t.output then return clear("Set an active project and output using /fgui workbench output <item ID>.") end
    local ids=w.materialIDs(t)
    local scan={at=1,counts={}}
    B.scan,B.source=scan,t
    local function step()
        if scan~=B.scan then return end
        if not fresh() then return clear() end
        local stop=math.min(#ids,scan.at+15)
        for i=scan.at,stop do scan.counts[ids[i]]=C.count(ids[i]) end
        scan.at=stop+1
        if stop<#ids then
            p.info:SetText(T("Bags").."   "..stop.." / "..#ids)
            if not R.schedule(owner,"bags",2,step) then clear() end
            return
        end
        B.scan=nil
        local report,msg=w.alternatives(t,scan.counts,B.prices)
        if not report then return clear(msg) end
        B.result,B.focus,B.offset=report,1,0 draw()
    end
    step()
end
local function build()
    p=U.panel(1136,674) B.panel=p
    F.art.heading(p,447,T("Recipe comparison"),"masthead")
    p.prices=U.button(p,493,16,131,44,T("Prices"),function() B.prices=not B.prices refresh() end)
    p.recipes=U.button(p,636,16,173,44,T("Recipe steps"),function() W.open(W.hub,F.recipeView) end)
    p.refresh=U.button(p,821,16,145,44,T("Refresh"),refresh)
    p.back=U.button(p,978,16,134,44,T("Back"),function() W.back("Field") end)
    p.goal=U.label(p,24,85,1088,43,"","banner")
    for _,c in ipairs({{"Alternatives",38,251},{"Cost",300,122},{"Material",477,249},{"Need",738,104},{"Short",851,96},{"Cost",956,140}}) do
        U.label(p,c[2],136,c[3],36,T(c[1]),"copy",muted,(c[2]==38 or c[2]==477) and "LEFT" or "RIGHT")
    end
    p.variants,p.items={},{}
    for i=1,5 do
        local y=181+(i-1)*70
        local b=U.button(p,24,y,417,62,"",function(self) B.focus,B.offset=self.index,0 draw() end)
        b.title=U.label(b,14,2,260,30,"","entry")
        b.note=U.label(b,14,33,268,26,"","label",muted)
        b.money=U.label(b,276,0,122,62,"","copy",amber,"RIGHT")
        p.variants[i]=b
        local r=U.button(p,461,y,651,62,"",function(self)
            if not fresh() or not self.row or self.row.actual~=C.count(self.row.id) then return clear() end
            W.open(W.hub,F.stock,tostring(self.row.id))
        end)
        r.title=U.label(r,16,2,245,30,"","entry")
        r.note=U.label(r,16,33,245,26,"","label",muted)
        r.need=U.label(r,277,0,104,62,"","copy",nil,"RIGHT")
        r.short=U.label(r,390,0,96,62,"","copy",amber,"RIGHT")
        r.money=U.label(r,495,0,140,62,"","copy",muted,"RIGHT")
        p.items[i]=r
    end
    p.next=U.button(p,24,542,144,45,T("Next"),function()
        B.focus=(math.floor((B.focus-1)/5)+1)*5+1
        if B.focus>#B.result.projects then B.focus=1 end
        B.offset=0 draw()
    end)
    p.summary=U.label(p,455,540,508,47,"","copy",amber)
    p.more=U.button(p,969,542,143,45,T("More"),function()
        B.offset=B.offset+5
        if B.offset>=#B.result.projects[B.focus].lines then B.offset=0 end
        draw()
    end)
    p.info=U.label(p,24,601,1088,50,"","copy",muted)
end
owner=R.register("Alternatives",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"@projects","BAG_UPDATE","BAG_UPDATE_DELAYED","PLAYER_ENTERING_WORLD"}) do R.on(o,ev,function() clear() end) end
    local elapsed=0
    p:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=1 then elapsed=0 if B.result and not fresh() then clear() end end
    end)
end,stop=function() p:SetScript("OnUpdate",nil) end})
function B.open(hub,args)
    if not p then build() end
    B.prices=args=="prices"
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    assert(R.start(owner)) refresh()
end
function B.release() R.stop(owner,"Dormant") clear("") end
