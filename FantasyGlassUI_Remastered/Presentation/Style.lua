local _,F=...
if F~=_G.FantasyGlassUI17 then return end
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
        ring=ring,mark=seals[design],etching=etching[d[1]], size=math.max(12,math.floor(13*v.font/100+.5))},v,design)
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
