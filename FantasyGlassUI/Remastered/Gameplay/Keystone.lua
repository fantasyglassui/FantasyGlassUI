local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
-- (17.0 retail: Mythic+ timer) During a Mythic+ keystone run on retail World of Warcraft, a small panel in the 17.0
-- design: the dungeon and key level, the time run against the map's time limit (C_ChallengeMode.GetMapUIInfo) with the
-- +3 (60 %), +2 (80 %) and +1 (the limit) marks and the time left to each, enemy forces (the scenario's weighted
-- criterion, C_ScenarioInfo), deaths and the time they cost (C_ChallengeMode.GetDeathCount), and the affixes. It sits
-- near the quest list, where the game's own timer block stands; while ours shows, that block is faded out, out of
-- combat only (in a fight the change waits for it to end), and faded back when ours goes. keystoneTimer (Field,
-- off) turns it on; on WoW: Forever it never starts. A value the game hides (secret) goes straight to a FontString or
-- StatusBar and is never compared or worked with: then the marks are left out.
local R,C,U=F.runtime,F.client,F.ui
local K={}
F.keystone=K
K.plus={{3,.6},{2,.8},{1,1}}
local W,H=268,150

-- A call whose results may be hidden: they come back as they are (nil on a failed or missing call).
local function call(fn,...)
    if type(fn)~="function" then return end
    local r={pcall(fn,...)}
    if not r[1] then return end
    return r[2],r[3],r[4],r[5]
end
-- There at all (a hidden value counts): never compares a hidden one.
local function present(x) return C.hidden(x) or x~=nil end
local function plainNumber(x) if not C.hidden(x) and F.finite(x) then return x end end
-- A table's field, as it is (hidden or not); nil when the table itself is hidden or refuses.
local function raw(t,key)
    if type(t)~="table" or C.hidden(t) then return nil end
    local ok,x=pcall(function() return t[key] end)
    if ok then return x end
end
local function plainField(t,key) local x=raw(t,key) if not C.hidden(x) then return x end end
-- Text from the game: readable parts joined here; with a hidden one, the game writes it (SetFormattedText).
local function put(label,fmt,...)
    local hidden=false
    for i=1,select("#",...) do if C.hidden((select(i,...))) then hidden=true end end
    if not hidden then label:SetText(fmt:format(...)) return end
    if not pcall(label.SetFormattedText,label,fmt,...) then label:SetText("") end
end
local function fill(bar,low,high,value)
    if not pcall(function() bar:SetMinMaxValues(low,high) bar:SetValue(value) end) then bar:SetValue(0) end
end
function K.clock(seconds)
    seconds=math.max(0,math.floor(seconds+.5))
    local h,m,s=math.floor(seconds/3600),math.floor(seconds/60)%60,seconds%60
    if h>0 then return string.format("%d:%02d:%02d",h,m,s) end
    return string.format("%02d:%02d",m,s)
end
-- The run's world timer: the challenge-mode one, or the first when its kind is hidden.
function K.elapsed()
    local ids={call(GetWorldElapsedTimers)}
    local kinds=Enum and Enum.WorldElapsedTimerTypes
    local want=plainField(kinds,"ChallengeMode")
    local first
    for i=1,math.min(#ids,8) do
        local id=ids[i]
        if not C.hidden(id) and id~=nil then
            local _,elapsed,kind=call(GetWorldElapsedTime,id)
            if present(elapsed) then
                if C.hidden(kind) or want==nil then first=first or elapsed
                elseif kind==want then return elapsed end
            end
        end
    end
    return first
end
-- Enemy forces: the step's weighted criterion, a percentage (0-100), as the game has it.
function K.forces()
    local step=call(C.method(C_ScenarioInfo,"GetScenarioStepInfo"))
    local count=plainNumber(plainField(step,"numCriteria"))
    if not count then return end
    for i=1,math.min(count,16) do
        local c=call(C.method(C_ScenarioInfo,"GetCriteriaInfo"),i)
        if plainField(c,"isWeightedProgress")==true then return raw(c,"quantity") end
    end
end
-- The run as the game has it now, or nil outside one.
function K.read()
    local map=C.number(C.method(C_ChallengeMode,"GetActiveChallengeMapID"))
    if not map then return end
    local elapsed=K.elapsed()
    if not present(elapsed) then return end
    local st={map=map,elapsed=elapsed}
    local name,_,limit=call(C.method(C_ChallengeMode,"GetMapUIInfo"),map)
    st.name,st.limit=name,limit
    st.level,st.affixes=call(C.method(C_ChallengeMode,"GetActiveKeystoneInfo"))
    st.deaths,st.lost=call(C.method(C_ChallengeMode,"GetDeathCount"))
    st.forces=K.forces()
    local e,l=plainNumber(elapsed),plainNumber(limit)
    if e and l and l>0 then
        st.marks={}
        for i,tier in ipairs(K.plus) do st.marks[i]={plus=tier[1],at=l*tier[2],left=l*tier[2]-e} end
    end
    return st
end
function K.affixText(list)
    if type(list)~="table" or C.hidden(list) then return "" end
    local names={}
    for i=1,5 do
        local id=plainNumber(raw(list,i))
        if not id then break end
        local name=call(C.method(C_ChallengeMode,"GetAffixInfo"),id)
        if not C.hidden(name) and F.clean(name,64) then names[#names+1]=name end
    end
    return table.concat(names,"  ·  ")
end

local function bar(p,y,h)
    local track=U.rect(p,14,y,W-28,h,{1,1,1})
    local b=CreateFrame("StatusBar",nil,p)
    b:SetPoint("TOPLEFT",p,"TOPLEFT",14,-y)
    b:SetSize(W-28,h)
    b:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    b:SetMinMaxValues(0,1)
    b:SetValue(0)
    b:EnableMouse(false)
    b.track=track
    return b
end
-- (one Move for everything) Where the panel stands: near the quest list, moved by keystoneDX/keystoneDY (Move mode),
-- held on the screen. TOPRIGHT offsets from the screen's top right corner.
K.size={W,H}
function K.spot(v,sw,sh)
    local dx,dy=type(v)=="table" and v.keystoneDX or 0,type(v)=="table" and v.keystoneDY or 0
    local x,y=-86,-236
    if dx==0 and dy==0 then return x,y end
    sw=sw or UIParent:GetWidth()
    sh=sh or UIParent:GetHeight()
    local L=F.layout
    return x+L.hold(dx,sw+x-W,W,sw),y-L.hold(dy,-y,H,sh)
end
local function place(p)
    p:ClearAllPoints()
    p:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",K.spot(F.current))
end
local function make()                               -- (17.0 in Fantasy Glass UI: test mode) the live panel, or a sample one
    local p=U.box(UIParent,nil,nil,W,H)
    place(p)
    p:SetFrameStrata("MEDIUM")
    p:SetClampedToScreen(true)
    p:EnableMouse(false)
    p:Hide()
    p.bg=U.rect(p,0,0,W,H,{0,0,0})
    p.edge=U.rect(p,0,0,W,2,{1,1,1},"BORDER")
    p.title=U.label(p,14,6,W-28,20,"","heading")
    p.clock=U.label(p,14,27,W-28,24,"","figure")
    p.timeBar=bar(p,53,6)
    p.marks=U.label(p,14,61,W-28,20,"","label")
    p.forces=U.label(p,14,82,W-28,18,"","label")
    p.forceBar=bar(p,101,4)
    p.deaths=U.label(p,14,107,W-28,18,"","label")
    p.affixes=U.label(p,14,126,W-28,18,"","small")
    return p
end
local function build()
    if not K.panel then K.panel=make() end
    return K.panel
end
function K.paint(p,s)
    U.paint(p.bg,s.bg,.86)
    U.paint(p.edge,s.accent)
    U.paint(p.timeBar.track,s.light,.12)
    U.paint(p.forceBar.track,s.light,.12)
    p.timeBar:SetStatusBarColor(s.accent[1],s.accent[2],s.accent[3],1)
    p.forceBar:SetStatusBarColor(s.secondary[1],s.secondary[2],s.secondary[3],1)
    -- (17.0 in Fantasy Glass UI: one type system) the clock, marks, forces and deaths in the number face (tabular
    -- digits: the clock never shifts as it runs), the dungeon as a heading, the affixes as words.
    local number={kind="number"}
    for _,row in ipairs({{p.title,"heading",s.title},{p.clock,"figure",s.light},{p.marks,"label",s.light,number},
        {p.forces,"label",s.light,number},{p.deaths,"label",s.light,number},{p.affixes,"small",s.muted}}) do
        F.type.set(row[1],row[2],s,row[4])
        row[1]:SetTextColor(unpack(row[3]))
    end
end
function K.draw(st,p)
    p=p or build()
    local T=F.T
    if present(st.name) and present(st.level) then put(p.title,"%s   +%d",st.name,st.level)
    elseif present(st.name) then put(p.title,"%s",st.name)
    else p.title:SetText(T("Mythic+")) end
    local e,l=plainNumber(st.elapsed),plainNumber(st.limit)
    if st.marks then
        p.clock:SetText(K.clock(e).."  /  "..K.clock(l))
        fill(p.timeBar,0,l,math.min(e,l))
        local parts={}
        for i,m in ipairs(st.marks) do
            parts[i]="+"..m.plus.."  "..(m.left>0 and K.clock(m.left) or "--:--")
        end
        p.marks:SetText(table.concat(parts,"    "))
    else
        -- Hidden (or unreadable) time: the game's own numbers to the text and the bar; no marks.
        if present(st.limit) then fill(p.timeBar,0,st.limit,st.elapsed) end
        put(p.clock,"%d s",st.elapsed)
        p.marks:SetText("")
    end
    local f=st.forces
    if plainNumber(f) then
        p.forces:SetText(T("Enemy forces").."   "..string.format("%.1f%%",math.max(0,math.min(f,100))))
        fill(p.forceBar,0,100,math.max(0,math.min(f,100)))
    elseif present(f) then
        put(p.forces,"%s   %.1f%%",T("Enemy forces"),f)
        fill(p.forceBar,0,100,f)
    else
        p.forces:SetText(T("Enemy forces").."   --")
        fill(p.forceBar,0,100,0)
    end
    if present(st.deaths) then put(p.deaths,"%s %d   -%d s",T("Deaths"),st.deaths,present(st.lost) and st.lost or 0)
    else p.deaths:SetText("") end
    p.affixes:SetText(K.affixText(st.affixes))
end

-- (17.0 in Fantasy Glass UI: test mode) /fgui preview frames: a sample run on its own panel where the live one stands,
-- drawn and painted by the live panel's code (retail only, while keystoneTimer is on). The live panel and the game's
-- own timer block are not touched. on false: hidden.
K.sampleRun={level=12,elapsed=1104,limit=1980,forces=71.4,deaths=2,lost=10}
function K.sample(on)
    local p=K.samplePanel
    if not on then
        if p then p:Hide() end
        return nil
    end
    if not p then p=make() K.samplePanel=p end
    place(p)
    p:SetFrameStrata("HIGH")
    K.paint(p,F.style.forView(F.current))
    local st=F.copy(K.sampleRun)
    st.name=F.T("Mythic+")
    st.marks={}
    for i,tier in ipairs(K.plus) do st.marks[i]={plus=tier[1],at=st.limit*tier[2],left=st.limit*tier[2]-st.elapsed} end
    K.draw(st,p)
    p:Show()
    return p
end
-- (end test mode)
-- The game's own timer block, when it is there and not protected.
local function block()
    local tracker=rawget(_G,"ScenarioObjectiveTracker")
    local b=type(tracker)=="table" and not C.hidden(tracker) and raw(tracker,"ChallengeModeBlock")
    if type(b)~="table" or C.hidden(b) or type(b.SetAlpha)~="function" then return end
    local ok,protected=pcall(b.IsProtected,b)
    if not ok or C.hidden(protected) or protected then return end
    return b
end
local function fighting() return C.get(InCombatLockdown)~=false end
-- Fades the game's block out (on) or back (off); in a fight it waits for the fight to end.
function K.quiet(on)
    K.want=on
    if (K.faded~=nil)==on then return end
    if fighting() then
        if not K.waiter then
            K.waiter=CreateFrame("Frame")
            K.waiter:SetScript("OnEvent",function(self)
                self:UnregisterEvent("PLAYER_REGEN_ENABLED")
                K.quiet(K.want)
            end)
        end
        K.waiter:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    if on then
        local b=block()
        if b and pcall(b.SetAlpha,b,0) then K.faded=b end
    else
        local b=K.faded
        K.faded=nil
        pcall(b.SetAlpha,b,1)
    end
end
function K.hide()
    K.state=nil
    if K.panel then K.panel:Hide() end
    K.quiet(false)
end
function K.refresh()
    if not K.active or K.done then K.hide() return end
    local st=K.read()
    if not st then K.hide() return end
    K.state=st
    local p=build()
    if not p:IsShown() then K.paint(p,F.style.forView(F.current)) end
    K.draw(st)
    p:Show()
    K.quiet(true)
end
local function start(o)
    K.active=true
    K.done=nil
    -- (17.0 speed) the half-second clock on the shared ticker, while the panel is on screen (as its OnUpdate was)
    R.every("Keystone",.5,function() if K.panel and K.panel:IsVisible() then K.refresh() end end,o)
    R.on(o,"CHALLENGE_MODE_START",function() K.done=nil K.refresh() end)
    R.on(o,"CHALLENGE_MODE_COMPLETED",function() K.done=true K.hide() end)
    R.on(o,"CHALLENGE_MODE_RESET",function() K.done=true K.hide() end)
    R.on(o,"PLAYER_ENTERING_WORLD",function() K.done=nil K.refresh() end)
    for _,ev in ipairs({"SCENARIO_CRITERIA_UPDATE","WORLD_STATE_TIMER_START","WORLD_STATE_TIMER_STOP","CHALLENGE_MODE_DEATH_COUNT_UPDATED"}) do
        R.on(o,ev,K.refresh)
    end
    R.on(o,"@settings",function()
        if K.panel then place(K.panel) end
        if K.panel and K.panel:IsShown() then K.paint(K.panel,F.style.forView(F.current)) end
        K.refresh()
    end)
    K.refresh()
end
R.register("Keystone",{world=true,wanted=function()
    local v=F.current
    return type(v)=="table" and v.keystoneTimer==true and C.retail()
end,start=start,stop=function()
    K.active=false
    R.quiet("Keystone")
    K.hide()
end})
