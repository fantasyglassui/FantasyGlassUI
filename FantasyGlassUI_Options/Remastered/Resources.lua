local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.resourceView=B
local M=F.readouts
local p,owner,draw
local keys={"resources","pointShape","pointText","pointReverse","pointGap","pointCue"}
local demo={{"Combo",5},{"Holy",5},{"Arcane",4},{"Chi",6},{"Essence",6},{"Shards",5}}
local function live()
    B.live=M.observePoints()
    M.drawPoints(p.live,B.live,B.style,B.work.values)
    p.status:SetText(B.live and "Player at refresh" or "No readable class points")
end
draw=function()
    local v=B.work.values
    for i,k in ipairs(keys) do
        local b=p.options[i]
        b.value:SetText(T(S.display(k,v[k])))
        b:highlight(v[k]~=W.hub.draft.values[k])
    end
    for i,row in ipairs(demo) do
        local n=(B.step+i-1)%(row[2]+1)
        M.drawPoints(p.demo[i],{name=row[1],value=n,max=row[2]},B.style,v)
    end
    M.drawPoints(p.live,B.live,B.style,v)
    p.note:SetText(v.pointShape=="Gems" and not B.style.rims and "Plain rendering and low detail use solid segments. Your gem preference is preserved."
        or "Samples use fictional values. The live strip requires the HUD and readable class points. Review before applying.")
end
local function build()
    p=U.panel(1096,672) B.panel=p
    F.art.heading(p,419,T("Resource studio"),"masthead")
    p.advance=U.button(p,458,16,166,44,T("Next sample"),function() B.step=(B.step+1)%210 draw() end)
    p.refresh=U.button(p,636,16,158,44,T("Refresh"),live)
    p.casts=U.button(p,806,16,139,44,T("Cast studio"),function()
        for _,k in ipairs(keys) do S.edit(W.hub.draft,k,B.work.values[k]) end
        W.open(W.hub,F.castStudio)
    end)
    p.back=U.button(p,957,16,115,44,T("Cancel"),function() W.back("Layout") end)
    U.label(p,24,84,385,42,T("Class resources"),"banner")
    U.label(p,451,84,356,42,T("Sample"),"headline",muted)
    p.thresholds=U.button(p,822,84,250,42,T("Resource thresholds"),function()
        for _,k in ipairs(keys) do S.edit(W.hub.draft,k,B.work.values[k]) end
        W.open(W.hub,F.thresholds)
    end)
    p.demo,p.options={},{}
    local tips={"Show class points alongside the player frame. The HUD must also be active.",
        "Gems use a separate texture for each design. Small or plain displays use segments.",
        "Choose a name, a count or both. Exclamation marks remain available with all label formats.",
        "Fill from the right edge. Display direction leaves the resource reading unchanged.",
        "Spacing applies to independent segments and gems.",
        "Add an exclamation mark at maximum, one point below maximum or zero."}
    for i,k in ipairs(keys) do
        local b=U.button(p,24,140+(i-1)*64,392,55,"",function(self) S.next(B.work,self.key) draw() end)
        b.key,b.helpText=k,tips[i]
        U.label(b,14,0,221,55,T(S.fields[k].label),"copy")
        b.value=U.label(b,239,0,137,55,"","copy",muted,"RIGHT")
        p.options[i]=b
        local y=140+(i-1)*64
        U.rect(p,447,y,625,55,{.012,.024,.049},"BORDER")
        local strip=M.pointStrip(p,599,42)
        W.move(strip,p,457,y+6)
        p.demo[i]=strip
    end
    p.status=U.label(p,25,536,394,44,"","entry",muted)
    p.live=M.pointStrip(p,599,42)
    W.move(p.live,p,457,536)
    p.note=U.label(p,24,586,794,69,"","copy",muted)
    p.review=U.previewButton(p,844,601,228,47,T("Review"),function()
        for _,k in ipairs(keys) do S.edit(W.hub.draft,k,B.work.values[k]) end
        W.back("Review")
    end)
end
owner=R.register("ResourceStudio",{wanted=function() return W.active==B end,start=function(o)
    for _,event in ipairs({"PLAYER_ENTERING_WORLD","UNIT_DISPLAYPOWER","UNIT_POWER_UPDATE","UNIT_MAXPOWER","PLAYER_SPECIALIZATION_CHANGED"}) do
        R.on(o,event,function(_,unit)
            if not C.hidden(unit) and type(unit)=="string" and unit~="player" then return end
            B.live=nil p.live:Hide()
            p.status:SetText("Reading changed. Refresh for player values.")
        end)
    end
end})
function B.open(hub)
    if not p then build() end
    B.step,B.work=3,F.copy(hub.draft)
    B.style=F.style.forView(S.effective(B.work.values))
    F.art.panel(p,B.style)
    assert(R.start(owner))
    live() draw()
end
function B.release() R.stop(owner,"Dormant") B.work,B.live=nil,nil end
