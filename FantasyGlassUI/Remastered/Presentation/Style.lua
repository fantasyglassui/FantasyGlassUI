local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local Style={}
F.style=Style
Style.root="Interface\\AddOns\\FantasyGlassUI\\Media\\starcut\\"
-- Accent, backing, secondary band. Text is always on its own reading surface.
Style.designs={
    Obsidian={"Glass",{.36,.86,1},{.035,.075,.13},{.33,.49,.85}},
    Glacier={"Glass",{.76,.96,1},{.08,.16,.23},{.35,.65,.85}},
    Sapphire={"Glass",{.45,.68,1},{.035,.075,.21},{.48,.43,.87}},
    ["Royal Sovereign"]={"Fantasy",{1,.80,.37},{.15,.075,.105},{.69,.39,.69}},
    Dragonfire={"Fantasy",{1,.53,.27},{.16,.045,.035},{.84,.60,.21}},
    ["Emerald Grove"]={"Fantasy",{.44,.94,.66},{.045,.13,.105},{.79,.68,.35}},
    Astral={"Celestial",{.77,.66,1},{.075,.065,.18},{.34,.78,.92}},
    Eclipse={"Celestial",{1,.74,.43},{.095,.055,.14},{.65,.46,.92}},
    Aurora={"Celestial",{.39,.98,.85},{.035,.11,.16},{.80,.54,.98}},
}
local seals={Obsidian="gem_diamond",Glacier="gem_snow",Sapphire="gem_hex",
    ["Royal Sovereign"]="gem_lantern",Dragonfire="gem_flame",["Emerald Grove"]="gem_tear",
    Astral="gem_star",Eclipse="star",Aurora="gem_diamond"}
local etching={Glass="facet_light",Fantasy="collar_runes",Celestial="const_ring"}
local rings={Glass="ring_frost",Fantasy="ring_bevel",Celestial="ring_stars"}
function Style.forView(v,design)
    if not Style.designs[design] then design=v.design end
    if not Style.designs[design] then design="Obsidian" end
    local d=Style.designs[design]
    local ring=rings[d[1]]
    if v.quality=="Performance" or v.quality=="Static" then ring="ring" end
    return F.art.describe({family=d[1],accent=v.contrast and {1,1,.65} or d[2],
        bg=v.contrast and {0,0,0} or d[3],secondary=v.contrast and {.25,.86,1} or d[4],
        ring=ring,mark=seals[design],etching=etching[d[1]], size=F.type.size("body",v),font=v.font},v,design)   -- (17.0 in Fantasy Glass UI: one type system)
end
-- One cancellable entrance per surface. Hidden surfaces retain no timer.
function Style.finish(panel)
    panel:SetScript("OnUpdate",nil)
    panel:SetAlpha(1)
end
function Style.enter(panel,v)
    Style.finish(panel)
    if v.motion=="Still" or F.client.locked() then return end
    local elapsed=0
    panel:SetAlpha(.86)
    panel:SetScript("OnUpdate",function(self,dt)
        elapsed=elapsed+dt
        if elapsed>=.12 or F.current.motion=="Still" or F.client.locked() then
            Style.finish(self)
        else self:SetAlpha(.86+.14*elapsed/.12) end
    end)
end
-- (17.0 in Fantasy Glass UI: colour vision) The colours that carry a meaning, for the colour vision chosen in
-- colorVision (Typical / Protanopia / Deuteranopia / Tritanopia). Only these change: a design's accent, backing and
-- secondary band (Style.forView) stay as they are in every mode.
--   F.style.meaning(kind, key, v, typical) -> {r,g,b}, read only. v: the values to draw with (F.current when nil).
--   typical: the call site's own colour, returned unchanged while the vision is Typical, so a Typical screen is
--   exactly as it was; without it, the Typical row below. Kinds and keys:
--     health   high mid low              reaction friendly neutral hostile     threat safe losing lost
--     ready    ready waiting notready    warning  info caution urgent          cast   open locked
--     debuff   Magic Curse Poison Disease Bleed
--   An unknown key gives typical, or nil. F.style.vision(v) names the vision in use, or nil for Typical.
-- The sets start from the Okabe-Ito colour-blind safe colours and 16.x's own signal colours (Core.lua VISION), moved
-- until each group stays at least 20 CIE Lab units apart for that vision as simulated (Machado, Oliveira and
-- Fernandes 2009, full strength) and every colour keeps 3:1 or more on every design's backing
-- (tests/fgui_dev/colorblind17.lua checks both). Red-green (protanopia, deuteranopia): blue / yellow / light red,
-- 16.x's red-green good and caution with a lighter red for bad (16.x's orange bad is too close to its yellow for
-- deuteranopia). Tritanopia: 16.x's blue-yellow set, teal / pink / red.
-- Second cues, already drawn, so colour is never the only sign: health low puts "! " before the name and "Low" on a
-- party row; a party row names its debuff ("Magic"); raid low is a wider edge when very low; a cast line says Open,
-- Locked or "?" and a cast running out starts with "! "; a player's own interrupt mark is bright or grey.
-- While colorVision is Typical, 16.x's colour-blind option, when on, is the same choice: red-green reads as
-- Deuteranopia (the most common), blue-yellow as Tritanopia; its "no colour" kind has no palette here (17.0's High
-- contrast serves it).
Style.visions={"Typical","Protanopia","Deuteranopia","Tritanopia"}
local function signal(good,caution,bad,locked)
    return {health={high=good,mid=caution,low=bad},reaction={friendly=good,neutral=caution,hostile=bad},
        threat={safe=good,losing=caution,lost=bad},ready={ready=good,waiting=caution,notready=bad},
        warning={info=good,caution=caution,urgent=bad},cast={open=caution,locked=locked}}
end
local slate={.62,.66,.74}
local palettes={
    Typical=signal({.30,.90,.40},{1,.85,.20},{1,.25,.25},slate),
    Protanopia=signal({.30,.62,1},{1,.85,.20},{1,.45,.45},slate),
    Deuteranopia=signal({.30,.62,1},{1,.85,.20},{1,.45,.45},slate),
    Tritanopia=signal({.15,.80,.78},{1,.55,.80},{.95,.22,.25},slate),
}
-- 17.0's usual colours where it already had them (the party cue's inks, the health band's low colour, the warnings).
palettes.Typical.health.low={1,.49,.24}
palettes.Typical.warning={info={.59,.94,1},caution={1,.76,.36},urgent={1,.46,.25}}
palettes.Typical.cast.open={1,.78,.34}
palettes.Typical.debuff={Magic={.35,.7,1},Curse={.78,.45,1},Poison={.4,.88,.4},Disease={.9,.66,.3},Bleed={1,.45,.45}}
palettes.Protanopia.debuff={Magic={.55,.80,1},Curse={.75,.45,.95},Poison={.50,.90,.50},Disease={.94,.89,.26},Bleed={1,.45,.45}}
palettes.Deuteranopia.debuff={Magic={.35,.50,1},Curse={.90,.30,.75},Poison={.45,.95,.75},Disease={.94,.89,.26},Bleed={.95,.22,.25}}
palettes.Tritanopia.debuff={Magic={.35,.50,1},Curse={1,.55,.80},Poison={.45,.95,.75},Disease={.94,.89,.26},Bleed={.95,.22,.25}}
Style.palettes=palettes
local from16={redgreen="Deuteranopia",blueyellow="Tritanopia"}
function Style.vision(v)
    if type(v)~="table" then v=F.current end
    local want=type(v)=="table" and v.colorVision or nil
    if type(want)=="string" and want~="Typical" then return palettes[want] and want or nil end
    local ns=rawget(_G,"FantasyGlassUI")
    local ask=type(ns)=="table" and rawget(ns,"ColorVision")
    if type(ask)~="function" then return nil end
    local ok,kind=pcall(ask,ns)
    return ok and type(kind)=="string" and from16[kind] or nil
end
function Style.meaning(kind,key,v,typical)
    if type(key)~="string" or F.client.hidden(key) then return typical end
    local name=Style.vision(v)
    local set=name and palettes[name][kind]
    if set and set[key] then return set[key] end
    if typical then return typical end
    set=palettes.Typical[kind]
    return set and set[key] or nil
end
-- (end colour vision)
