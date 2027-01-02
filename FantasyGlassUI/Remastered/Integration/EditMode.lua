local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
-- (17.0 retail: Edit Mode) With editModeFollow on (Layout, off), retail World of Warcraft's Edit Mode opening opens 17.0's
-- own placement, the same as /fgui move, so 17.0's frames are dragged while the game's are; Edit Mode closing closes it.
-- What was placed is applied when Edit Mode's layouts were saved in that session ("EditMode.SavedLayouts"); otherwise
-- (Edit Mode cannot tell add-ons a plain close from a revert) it is kept as a draft in 17.0's Review, to apply or
-- discard there. It only follows Edit Mode's own callbacks (EventRegistry: "EditMode.Enter", "EditMode.Exit"), which
-- the game runs apart from its own code; our frames are never made Edit Mode systems. Nothing opens or closes in a fight
-- (Edit Mode itself cannot open in one; 17.0 pauses its editor when a fight starts). On WoW: Forever it never starts.
local R,C=F.runtime,F.client
local E={}
F.editFollow=E
local EVENTS={"EditMode.Enter","EditMode.Exit","EditMode.SavedLayouts"}
local function registry()
    local r=rawget(_G,"EventRegistry")
    if type(r)=="table" and not C.hidden(r) and type(r.RegisterCallback)=="function" then return r end
end
local function hub()
    local h=F.providers and F.providers.providers and F.providers.providers.Options
    if type(h)=="table" and type(h.placing)=="function" and type(h.endMove)=="function" then return h end
end
function E.enter()
    E.saved=false
    if not E.active or C.locked() then return end
    local h=hub()
    if h and h.placing() then return end                       -- (already placing: left as it is)
    F.dispatch("move")
    h=hub()
    E.opened=h~=nil and h.placing()
end
function E.exit()
    local opened,saved=E.opened,E.saved
    E.opened,E.saved=false,false
    if not E.active or not opened or C.locked() then return end
    local h=hub()
    if not h or not h.placing() then return end                -- (closed by hand first)
    h.endMove(saved)
end
local function start(o)
    E.active=true
    E.opened,E.saved=false,false
    local r=registry()
    if not r then return end
    local calls={
        ["EditMode.Enter"]=function() if not R.schedule(o,"enter",1,E.enter) then E.enter() end end,
        ["EditMode.Exit"]=function() if not R.schedule(o,"exit",1,E.exit) then E.exit() end end,
        ["EditMode.SavedLayouts"]=function() E.saved=true end,
    }
    for _,ev in ipairs(EVENTS) do pcall(r.RegisterCallback,r,ev,calls[ev],E) end
    E.registry=r
end
R.register("EditModeFollow",{wanted=function()
    local v=F.current
    return type(v)=="table" and v.editModeFollow==true and C.retail()
end,start=start,stop=function()
    E.active=false
    E.opened,E.saved=false,false
    local r=E.registry
    E.registry=nil
    if r and type(r.UnregisterCallback)=="function" then
        for _,ev in ipairs(EVENTS) do pcall(r.UnregisterCallback,r,ev,E) end
    end
end})
