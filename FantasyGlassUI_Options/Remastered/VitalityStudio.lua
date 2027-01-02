local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.vitalityStudio=B
local p,owner,draw
local keys={"healthSurface","healthCue","healthEdge","displayHP","low","healthTicks","growth","barHeight","forecast","shields","forecastText"}
local tokens={"player","target","party1"}
local names={"Maelin","The Ash Keeper","Orin"}
local function withdraw()
    for _,card in ipairs(p.cards) do card:Hide() card.name:SetText("") card.amount:SetText("") end
    for _,t in ipairs(p.details) do t:SetText("") end
    if not B.sample then p.note:SetText("Readings changed. Select Snapshot to read again.") end
end
local function sample(i,v)
    local n=({.76,.29,.53})[(B.step+i-2)%3+1]
    local heal=({.14,.26,.61})[i]
    return {name=names[i],class=({"MAGE","ROGUE","PRIEST"})[i],hp=n,value=50000*n,maximum=50000,power=i*.27,
        incoming=v.forecast and math.min(heal,1-n) or nil,excess=v.forecast and math.max(0,heal+n-1)*50000 or nil,
        shield=v.shields and .18 or nil}
end
draw=function()
    local v=S.effective(B.work.values)
    for i,k in ipairs(keys) do
        local b=p.keys[i]
        b.value:SetText(T(S.display(k,B.work.values[k])))
        b:highlight(B.work.values[k]~=W.hub.draft.values[k])
    end
    p.sample:highlight(B.sample) p.live:highlight(not B.sample)
    if B.sample then p.advance:Show() else p.advance:Hide() end
    for i,f in ipairs(p.cards) do
        local unit,m
        if B.sample then m=sample(i,v)
        elseif C.get(UnitExists,tokens[i])==true then unit=tokens[i] m=F.units.read(unit,v)
        else m={name=T("Unavailable"),state="—"} end
        F.units.format(f,v,582,102,i==2,false,false)
        F.units.draw(f,m,unit)
        local expected=F.vitality.projection(m)
        local detail=expected and string.format("%.0f%%   +   %.0f%%    ~    %.0f%%",m.hp*100,m.incoming*100,expected*100) or "—"
        if m.excess and m.excess>0 then detail=detail.."    ·    "..T("Excess").."  "..math.floor(m.excess+.5) end
        p.details[i]:SetText(v.forecast and detail or "")
    end
    p.note:SetText(v.forecastText~="Off" and (v.forecast and "Projected uses ~. Remaining shows the gap after incoming heals. Bars and low warnings use current health. Shields stay separate." or "Turn on Incoming heals to use the heal display.") or
        v.healthSurface=="Faceted" and p.cards[1].surface=="Solid" and
        "Plain rendering uses a solid band. The faceted preference stays saved." or
        B.sample and "Samples use fictional health. The white rail shows absorbs. The lighter segment shows incoming heals." or
        "One reading of player, target and first party member. Dashes indicate unavailable values.")
end
local function stage()
    for _,k in ipairs(keys) do S.edit(W.hub.draft,k,B.work.values[k]) end
end
local function build()
    p=U.panel(1120,704) B.panel=p
    F.art.heading(p,394,T("Vitality studio"),"masthead")
    p.sample=U.button(p,418,16,133,44,T("Sample"),function() B.sample=true draw() end)
    p.live=U.button(p,561,16,144,44,T("Snapshot"),function() B.sample=false draw() end)
    p.roster=U.button(p,715,16,212,44,T("Roster health"),function() stage() W.open(W.hub,F.healthView) end)
    p.cancel=U.button(p,937,16,159,44,T("Cancel"),function() W.back("Layout") end)
    p.keys,p.cards,p.details={},{},{}
    for i,k in ipairs(keys) do
        local b=U.button(p,24,90+(i-1)*53,454,48,"",function(self) S.next(B.work,self.key) draw() end)
        b.key=k
        U.label(b,12,0,242,48,k=="low" and (T("Low").."  %") or T(S.fields[k].label),"copy")
        b.value=U.label(b,257,0,183,48,"","copy",muted,"RIGHT")
        p.keys[i]=b
    end
    for i,k in ipairs({"Player","Target","Party"}) do
        local y=88+(i-1)*152
        U.label(p,514,y,155,32,T(k),"entry",muted)
        p.details[i]=U.label(p,672,y,424,32,"","lead",amber,"RIGHT")
        local f=F.units.card(p)
        W.move(f,p,514,y+36)
        p.cards[i]=f
    end
    p.note=U.label(p,514,548,582,71,"","copy",muted)
    p.advance=U.button(p,514,637,204,45,T("Next sample"),function() B.step=B.step%3+1 draw() end)
    p.review=U.previewButton(p,856,637,240,45,T("Review"),function() stage() W.back("Review") end)
end
owner=R.register("VitalityStudio",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_HEAL_PREDICTION","UNIT_ABSORB_AMOUNT_CHANGED","UNIT_FLAGS",
        "UNIT_CONNECTION","UNIT_NAME_UPDATE","UNIT_POWER_UPDATE","PLAYER_TARGET_CHANGED","GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD"}) do
        R.on(o,ev,function(_,u)
            if not B.sample and (C.hidden(u) or type(u)~="string" or u=="player" or u=="target" or u=="party1") then withdraw() end
        end)
    end
end})
function B.open(hub,args)
    if not p then build() end
    B.step,B.sample,B.work=1,args~="live",F.copy(hub.draft)
    F.art.panel(p,F.style.forView(S.effective(B.work.values)))
    assert(R.start(owner)) draw()
end
function B.release() R.stop(owner,"Dormant") withdraw() B.work=nil end
