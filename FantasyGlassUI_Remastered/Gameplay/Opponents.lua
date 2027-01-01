local _,F=...
if F~=_G.FantasyGlassUI17 then return end
-- (17.0 in Fantasy Glass UI: boss and arena frames) 17.0's own frames for boss1-5 and arena1-5, in place of 16.x's and the
-- game's. Each is a secure unit button (a click targets it; an arena enemy's right-click sets focus, as 16.x did), made,
-- placed and given its attributes out of combat only, and shown by the game's unit watch whenever its unit exists, so it
-- comes and goes in a fight by itself. Inside is a 17.0 unit card (Units.card), drawn by 17.0's own code and art: a
-- hidden (secret) amount goes to its StatusBar fills (Vitality.lua). They stack down the right side, one column, where
-- 16.x's stood. bossFrames and arenaFrames (Layout) turn each set on; the core puts the game's frames away while they
-- show (ns.REPLACED17, FantasyGlassUI/Remaster17.lua). A change asked for in a fight waits for it to end.
local R,C,L=F.runtime,F.client,F.layout
local O={buttons={},order={},tokens={},readers={},on={}}
F.opponents=O
local kinds={{kind="boss",setting="bossFrames",name="Boss"},{kind="arena",setting="arenaFrames",name="Arena"}}
for _,k in ipairs(kinds) do
    for i=1,5 do
        local unit=k.kind..i
        O.order[#O.order+1]={unit=unit,kind=k,index=i}
        O.tokens[unit]=k
        O.readers[unit]=function() O.update(unit) end
    end
end
-- A fight, or no way to tell: nothing protected is touched.
local function locked() return C.get(InCombatLockdown)~=false end
-- Whether a set shows: the HUD is up (and not in safe mode) and its setting is on.
function O.wanted(setting)
    local v=F.current
    return O.active==true and not F.safe and type(v)=="table" and v.hud==true and v[setting]==true
end
-- One column down the right side, where 16.x's boss and arena frames stood. Rows are 17.0's group rows.
function O.geometry(v)
    local base=L.groupMetrics(v)
    local w=v.font>=150 and 300 or 260
    local edge=v.edge or 12
    return w,base,base+8,-(edge+98),180
end
function O.update(unit)
    local b=O.buttons[unit]
    local k=O.tokens[unit]
    if not b or not k or not O.on[k.setting] then return end
    local f=b.card
    if C.get(UnitExists,unit)~=true then
        f:Hide()
        f.portraitDirty=true
        return
    end
    F.units.draw(f,F.units.read(unit),unit)
end
local function tip(self)
    local t=rawget(_G,"GameTooltip")
    if type(t)~="table" or not self.unit17 then return end
    pcall(function()
        if type(GameTooltip_SetDefaultAnchor)=="function" then GameTooltip_SetDefaultAnchor(t,self) else t:SetOwner(self,"ANCHOR_LEFT") end
        t:SetUnit(self.unit17)
        t:Show()
    end)
end
local function untip()
    local t=rawget(_G,"GameTooltip")
    if type(t)=="table" and t.Hide then pcall(t.Hide,t) end
end
-- Out of combat only (the caller checks).
local function build()
    if O.built then return true end
    for _,e in ipairs(O.order) do
        local b=CreateFrame("Button","FantasyGlassUI17"..e.kind.name..e.index,UIParent,"SecureUnitButtonTemplate")
        b.unit17=e.unit
        b:SetAttribute("unit",e.unit)
        b:SetAttribute("*type1","target")
        b:SetAttribute("*type2",e.kind.kind=="arena" and "focus" or "togglemenu")
        b:RegisterForClicks("AnyUp")
        b:SetSize(260,48)
        b:Hide()
        local f=F.units.card(b)
        f:EnableMouse(false)
        L.place(f,b,0,0)
        b.card=f
        local unit=e.unit
        b:HookScript("OnShow",function() O.update(unit) end)
        b:SetScript("OnEnter",tip)
        b:SetScript("OnLeave",untip)
        O.buttons[unit]=b
    end
    O.built=true
    return true
end
-- Waits for the end of a fight with its own frame, so a stop asked for in one (safe mode, the HUD off) still lands.
local function wait()
    if not O.waiter then
        O.waiter=CreateFrame("Frame")
        O.waiter:SetScript("OnEvent",function(self)
            self:UnregisterEvent("PLAYER_REGEN_ENABLED")
            if O.dirty then F.try("Opponents","refresh",O.sync) end
        end)
    end
    O.waiter:RegisterEvent("PLAYER_REGEN_ENABLED")
end
-- Puts each set up or down as the settings say. Out of combat; in one, it is done when the fight ends.
function O.sync()
    local want={}
    local any=false
    for _,k in ipairs(kinds) do
        want[k.setting]=O.wanted(k.setting)
        any=any or want[k.setting]
    end
    if not O.built and not any then O.on={} return true end
    if locked() then O.dirty=true wait() return false end
    O.dirty=nil
    if not build() then return false end
    local v=F.current
    local w,h,step,x,y=O.geometry(v)
    local style=F.style.forView(v)
    for _,e in ipairs(O.order) do
        local b=O.buttons[e.unit]
        if want[e.kind.setting] then
            b:ClearAllPoints()
            b:SetPoint("TOPRIGHT",UIParent,"RIGHT",x,y-(e.index-1)*step)
            b:SetSize(w,h)
            F.units.format(b.card,v,w,h,true,true,nil,nil,style)
            b.card.portraitDirty=true
            if not b.watched then RegisterUnitWatch(b) b.watched=true end
        else
            if b.watched then UnregisterUnitWatch(b) b.watched=nil end
            b:Hide()
        end
    end
    O.on=want
    for _,e in ipairs(O.order) do O.update(e.unit) end
    return true
end
local function refresh(kind)
    for _,e in ipairs(O.order) do
        if not kind or e.kind.kind==kind then O.update(e.unit) end
    end
end
local function start(o)
    O.active=true
    for _,ev in ipairs({"@settings","PLAYER_ENTERING_WORLD","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED"}) do R.on(o,ev,O.sync) end
    R.on(o,"INSTANCE_ENCOUNTER_ENGAGE_UNIT",function() refresh("boss") end)
    R.on(o,"ARENA_OPPONENT_UPDATE",function() refresh("arena") end)
    R.on(o,"UNIT_TARGETABLE_CHANGED",function(_,u) if not C.hidden(u) and O.tokens[u] then O.update(u) end end)
    for _,event in ipairs({"UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_POWER_UPDATE","UNIT_MAXPOWER","UNIT_CONNECTION","UNIT_NAME_UPDATE",
        "UNIT_PORTRAIT_UPDATE","UNIT_MODEL_CHANGED","UNIT_DISPLAYPOWER","UNIT_FLAGS","UNIT_ABSORB_AMOUNT_CHANGED"}) do
        R.on(o,event,function(ev,u)
            if C.hidden(u) or not O.tokens[u] then return end
            local b=O.buttons[u]
            if ev=="UNIT_NAME_UPDATE" or ev=="UNIT_PORTRAIT_UPDATE" or ev=="UNIT_MODEL_CHANGED" then
                if b then b.card.portraitDirty=true end
                O.update(u)
            elseif not R.schedule(o,u,1,O.readers[u]) then O.update(u) end
        end,(event=="UNIT_HEALTH" or event=="UNIT_MAXHEALTH" or event=="UNIT_ABSORB_AMOUNT_CHANGED") and O.readers or nil,O.tokens)
    end
    O.sync()
end
R.register("Opponents",{world=true,wanted=function()
    local v=F.current
    return type(v)=="table" and v.hud==true and (v.bossFrames==true or v.arenaFrames==true)
end,start=start,stop=function()
    O.active=false
    O.sync()
end})
