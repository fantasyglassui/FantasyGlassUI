local F=_G.FantasyGlassUI17
if not F or F.api~=1 then return end
-- (17.0 in Fantasy Glass UI: test mode) /fgui preview frames: every 17.0 frame the settings turn on, drawn in place with
-- sample units, so a player can see the whole layout without a group, a raid, a boss or an arena: the target, four party
-- rows, the raid roster (40 cells with 8 or 10 raid columns, else 20), focus, pet and target of target, the cast bars
-- part way through a cast, boss 1-5 and arena 1-3 (with their casts), the Mythic+ timer on retail, and the cues whose
-- settings are on (dispel border, aggro edge, boss debuffs, arena details, the interrupt mark). A piece already on
-- screen with real data stays as it is. The samples are plain frames on an overlay in the same places (Move.lua's
-- M.places): no secure button is given a fake unit, no attribute is set and nothing protected is touched, so the real
-- boss and arena buttons (and any click-cast party or raid buttons) keep their units. A bar at the top says so, with
-- Exit; Escape, Exit or /fgui preview frames again ends it. Out of combat only: it does not start in a fight, and a
-- fight starting ends it at once. When it ends every sample, cue, cast line and the bar go: nothing stays.
-- The 16.x /fgui test (and /fgui preview) keep the 16.x preview.
local U,L,T,C=F.ui,F.layout,F.T,F.client
local Tm={active=false,pool={},samples={}}
F.testMode=Tm
Tm.TITLE="Test mode: all frames shown with samples"
Tm.WAIT="Test mode waits until the fight ends."
Tm.ENDED="Test mode ended: a fight started."
Tm.MOVE="Close Move first, then type /fgui preview frames."
Tm.ON="Test mode on. Escape, Exit or /fgui preview frames ends it."
Tm.OFF="Test mode ended."
Tm.HUD="The 17.0 frames are off. Type /fgui hud on first."
local people={"Tess","Rowan","Linden","Nessa","Mira","Bran","Sel","Estel","Niles","Orrin"}
local classes={"PRIEST","HUNTER","WARRIOR","ROGUE","MAGE","DRUID","PALADIN","SHAMAN","WARLOCK","MONK"}
local roles={"HEALER","DAMAGER","TANK","DAMAGER","DAMAGER"}
local dispelKinds={Magic=true,Curse=true,Poison=true,Disease=true,Bleed=true}

local function pool(kind)
    Tm.pool[kind]=Tm.pool[kind] or {}
    return Tm.pool[kind]
end
local function use(kind,f)
    local list=Tm.samples[kind]
    list[#list+1]=f
    return f
end
-- Everything a sample card may carry, taken off.
local function clear(f)
    if f.auras then f.auras:Hide() end
    if f.pvp then f.pvp:Hide() end
    if f.cast and F.encounter then F.encounter.clearMeter(f.cast) end
    if F.group and F.group.clearCue and f.base then F.group.clearCue(f) end
end
-- One sample card at (x, y) on the overlay, drawn as the HUD draws it (with no unit, so nothing live is read).
local function card(kind,i,x,y,w,h,v,o,m)
    local list=pool(kind)
    local c=list[i]
    if not c then
        c=F.units.card(Tm.root)
        c:EnableMouse(false)
        list[i]=c
    end
    clear(c)
    L.place(c,Tm.root,x,y)
    F.units.format(c,v,w,h,o.reverse==true,o.small==true,o.party,o.group,Tm.style)
    m.threshold=v.low
    m.maximum=1000
    m.value=math.floor((m.hp or .8)*1000+.5)
    F.preview.draw(c,m)
    c:SetAlpha(1)
    if o.group then F.group.cueSample(c,v,m.dispel,m.threat) end
    c:Show()
    return use(kind,c)
end
-- A cast line on its own frame at (x, y), part way through a sample cast.
local function bar(i,x,y,w,h,v,name,ratio)
    local list=pool("castHolder")
    local holder=list[i]
    if not holder then
        holder=U.box(Tm.root,nil,nil,w,h)
        holder:EnableMouse(false)
        list[i]=holder
    end
    L.place(holder,Tm.root,x,y)
    holder:SetSize(w,h)
    local p=F.encounter.fitCast(holder,w,h,0)
    F.encounter.castSample(p,v,name,ratio)
    holder:Show()
    return use("cast",p)
end
local function member(j,v)
    local m={name=people[(j-1)%10+1],class=classes[(j-1)%10+1],role=roles[(j-1)%5+1],hp=(j*17%60+38)/100,power=.35+(j%5)*.12}
    if j%6==2 then m.dispel=dispelKinds[v.debuff] and v.debuff or "Magic" end
    if j%9==3 then m.threat=3 elseif j%9==6 then m.threat=1 end
    if j%7==5 then m.status="Far" end
    return m
end

-- Draws every piece the settings turn on. Out of combat (Tm.start checks).
function Tm.draw(v)
    for _,list in pairs(Tm.pool) do for _,f in ipairs(list) do clear(f) f:Hide() end end
    for _,kind in ipairs({"target","party","raid","links","cast","boss","arena","keystone","bar"}) do Tm.samples[kind]={} end
    Tm.style=F.style.forView(v)
    local sw,sh=UIParent:GetWidth(),UIParent:GetHeight()
    local M=F.moveMode
    local places=M.places(v,sw,sh)
    local plan=M.plan
    local base,line=L.groupMetrics(v)
    local spot=places.target
    if spot and not spot.live then
        local m=F.preview.target({name="Warden",hp=.62,power=.4,class="WARRIOR"},v)
        card("target",1,spot.x,spot.y,spot.w,spot.h,v,{reverse=true},m)
    end
    spot=places.party
    if spot and not spot.live then
        for i,s in ipairs(spot.samples) do
            local m=member(i,v)
            m.hp=1-i*.13
            card("party",i,spot.x+s.x,spot.y+s.y,s.w,base,v,{small=true,party=true,group="Party"},m)
        end
    end
    spot=places.links
    if spot and not spot.live then
        for i,s in ipairs(spot.samples) do
            local c=card("links",i,spot.x+s.x,spot.y+s.y,s.w,plan and plan.baseRow or base,v,{small=true},
                {name=T(s.name),hp=.8-i*.08,power=.5})
            if i==1 and v.linkedCasts and plan and (plan.groupLine or 0)>0 then
                F.encounter.fitCast(c,s.w,plan.groupLine,plan.baseRow)
                F.encounter.castSample(c.cast,v,"Rift Bolt",.45)
            end
        end
    end
    spot=places.cast
    if spot and not spot.live then
        for i,s in ipairs(spot.samples) do bar(i,spot.x+s.x,spot.y+s.y,s.w,s.h,v,i==1 and "Frostbolt" or "Rift Bolt",i==1 and .35 or .6) end
    end
    spot=places.bar
    if spot and not spot.live then
        local list=pool("bar")
        for i,s in ipairs(spot.samples) do
            local r=list[i] or U.rect(Tm.root,0,0,1,1,Tm.style.bg or {0,0,0},"BORDER")
            list[i]=r
            r:SetSize(s.w,s.h)
            L.place(r,Tm.root,spot.x+s.x,spot.y+s.y)
            U.paint(r,Tm.style.bg or {0,0,0},.8)
            r:Show()
            use("bar",r)
        end
    end
    -- The raid roster: 40 cells for eight or ten raid columns, 20 for fewer.
    if v.raid and not (places.raid and places.raid.live) then
        local count=(v.raidColumns or 8)>=8 and 40 or 20
        local r=L.roster(v,sw,sh,count,plan)
        if r then
            local cols=math.max(1,r.columns or 5)
            for j=1,count do
                local x,y=(j-1)%cols*((r.width or 160)+6),math.floor((j-1)/cols)*((r.height or 48)+6)
                card("raid",j,r.x+x,r.y+y,r.width or 160,base,v,{small=true,party=v.raidCues,group="Raid"},member(j,v))
            end
        end
    end
    -- Boss 1-5 and arena 1-3 in their column(s), with their cast lines, debuff icons and the arena strip.
    spot=places.opponents
    local O=F.opponents
    if spot and not spot.live then
        local cw,_,step,_,_,cast=O.geometry(v,sw,sh)
        local both=v.bossFrames==true and v.arenaFrames==true
        local sets={}
        if v.bossFrames then sets[#sets+1]={kind="boss",x=both and cw+12 or 0,rows=F.preview.opponents("boss",{"Onyxia","Whelp","Whelp","Whelp","Whelp"},v)} end
        if v.arenaFrames then sets[#sets+1]={kind="arena",x=0,rows=F.preview.opponents("arena",{"Sel","Orrin","Nessa"},v)} end
        for _,set in ipairs(sets) do
            for i,row in ipairs(set.rows) do
                local c=card(set.kind,i,spot.x+set.x,spot.y+(i-1)*step,cw,base,v,{reverse=true,small=true},
                    {name=row.name,real=row.real,hp=1-i*.15,power=.5})
                if cast>0 then
                    F.encounter.fitCast(c,cw,cast,base)
                    F.encounter.castSample(c.cast,v,set.kind=="boss" and "Shadow Flame" or "Polymorph",.2+i*.12)
                end
                if set.kind=="arena" then O.detailsSample(c,v) end
                if F.bossAuras then F.bossAuras.sample(c,set.kind,v,cw,base+cast) end
            end
        end
    end
    spot=places.keystone
    if spot and not spot.live and F.keystone and C.retail() then use("keystone",F.keystone.sample(true)) end
end

local function build()
    if Tm.root then return end
    local root=CreateFrame("Frame",nil,UIParent)
    root:SetAllPoints(UIParent)
    root:SetFrameStrata("HIGH")
    root:EnableMouse(false)
    root:Hide()
    Tm.root=root
    local b=U.panel(640,56)
    Tm.bar=b
    b:ClearAllPoints()
    b:SetPoint("TOP",UIParent,"TOP",0,-8)
    b:SetFrameStrata("FULLSCREEN_DIALOG")
    U.paint(b.fill,{.03,.05,.085},.92)
    b.title=U.label(b,16,8,480,40,T(Tm.TITLE),"label")
    b.exit=U.button(b,516,8,110,40,T("Exit"),function() Tm.stop() end)
    b.exit.uiKind="primary"
    -- Keys while it shows: Escape ends it; every other key goes on to the game. A fight starting ends it.
    local k=CreateFrame("Frame",nil,UIParent)
    Tm.keys=k
    k:Hide()
    k:SetScript("OnKeyDown",function(self,key)
        if not Tm.active then return end
        if self.SetPropagateKeyboardInput and not C.locked() then pcall(self.SetPropagateKeyboardInput,self,key~="ESCAPE") end
        if key=="ESCAPE" then Tm.stop() end
    end)
    k:SetScript("OnEvent",function(_,event)
        if event=="PLAYER_REGEN_DISABLED" and Tm.active then
            Tm.stop()
            F.say(T(Tm.ENDED))
        end
    end)
end
function Tm.start()
    if Tm.active then return Tm.stop() end
    if C.locked() then return T(Tm.WAIT) end
    local M=F.moveMode
    if M and M.active then return T(Tm.MOVE) end
    local v=F.current
    if type(v)~="table" or not v.hud then return T(Tm.HUD) end
    build()
    Tm.active=true
    Tm.root:Show()
    if not F.try("TestMode","draw",Tm.draw,v) or C.locked() then
        Tm.stop()
        return T(Tm.OFF)
    end
    U.fit(Tm.bar)
    Tm.bar:Show()
    local k=Tm.keys
    k:Show()
    if k.EnableKeyboard then pcall(k.EnableKeyboard,k,true) end
    if k.SetPropagateKeyboardInput then pcall(k.SetPropagateKeyboardInput,k,true) end
    k:RegisterEvent("PLAYER_REGEN_DISABLED")
    return T(Tm.ON)
end
-- Ends it: every sample and its cues, cast lines and icons go, and the bar and key frame with them.
function Tm.stop()
    Tm.active=false
    for _,list in pairs(Tm.pool) do for _,f in ipairs(list) do clear(f) f:Hide() end end
    if F.keystone and F.keystone.sample then F.keystone.sample(false) end
    if Tm.root then Tm.root:Hide() end
    if Tm.bar then Tm.bar:Hide() end
    local k=Tm.keys
    if k then
        k:UnregisterEvent("PLAYER_REGEN_DISABLED")
        if k.EnableKeyboard then pcall(k.EnableKeyboard,k,false) end
        k:Hide()
    end
    return T(Tm.OFF)
end
function Tm.toggle()
    if Tm.active then return Tm.stop() end
    return Tm.start()
end
