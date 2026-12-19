local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (16.0, batch C) Numbers you read in a fight.
--   numberHalo16      (idea 1) every number laid over a fill (meters, nameplate health, party and raid frames,
--                     totem, breath and swing timers) in white with a black outline, as the cast bar and XP bar
--                     have it since 15.7.1: it reads on the fill and on the empty track alike
--   combatNumSize16   (idea 2) one size for the numbers in a fight (health, power, cast timers, nameplate
--                     numbers), apart from the interface's text size
--   ns.HaloContrast   (idea 14) the worse of what white words with a black outline give against a fill and
--                     against the track under it (tests/dev156/C_16_readability.lua checks every pair)
-- The parts that make these numbers hand each font string to ns.HaloNumber as they make it. Nothing here
-- reads a value the game hides: it only sets how words are drawn.
------------------------------------------------------------------------------------------

ns.COMBAT_NUM_RANGE = { 70, 200 }
local halo = setmetatable({}, { __mode = "k" })            -- font strings worn white with an outline
local sized = setmetatable({}, { __mode = "k" })           -- font strings that take the combat number size
ns.haloNumbers16, ns.combatNumbers16 = halo, sized          -- (for the tests and /fgui check)

-- The combat number size as a share (1 is the interface's own size).
function ns.CombatNumScale()
    local v = ns.db and ns.db.combatNumSize16
    if Secret(v) then return 1 end
    v = tonumber(v) or 100
    if v ~= v then return 1 end
    v = math.max(ns.COMBAT_NUM_RANGE[1], math.min(ns.COMBAT_NUM_RANGE[2], math.floor(v + 0.5)))
    return v / 100
end

local function Outline(fs)
    if not (fs.GetFont and fs.SetFont) then return end
    local ok, path, size, flags = pcall(fs.GetFont, fs)
    if not ok or type(path) ~= "string" or Secret(size) or type(size) ~= "number" then return end
    flags = type(flags) == "string" and flags or ""
    if not flags:find("OUTLINE", 1, true) then
        pcall(fs.SetFont, fs, path, size, (flags ~= "" and (flags .. ",") or "") .. "OUTLINE")
    end
end
local function Whiten(fs)
    if ns.Unpaint then pcall(ns.Unpaint, ns, fs, "SetTextColor") end      -- (a theme change no longer paints it back)
    if fs.SetTextColor then pcall(fs.SetTextColor, fs, 1, 1, 1) end
    if fs.SetShadowColor then pcall(fs.SetShadowColor, fs, 0, 0, 0, 1) end
    if fs.SetShadowOffset then pcall(fs.SetShadowOffset, fs, 1, -1) end
end
function ns.NumberHaloOn() return not (ns.db and ns.db.numberHalo16 == false) end

-- A number over a fill. `sizeOnly`: it already has its outline (the cast bar's timer), or it does not sit on a
-- fill: only the combat number size. Returns true when the string was taken.
function ns.HaloNumber(fs, sizeOnly)
    if type(fs) ~= "table" or type(fs.SetFont) ~= "function" then return false end
    rawset(fs, "suiCombatNum", true)
    sized[fs] = true
    if not sizeOnly and ns.NumberHaloOn() then
        rawset(fs, "suiHalo", true)
        rawset(fs, "suiHaloFixed", true)                    -- (the fill check leaves it alone: AccessMore145.lua)
        halo[fs] = true
    end
    if ns.Refont then pcall(ns.Refont, fs) end
    if halo[fs] then Whiten(fs) end                         -- (after the refont, which gives a light theme's pale shadow)
    Outline(fs)
    return true
end
-- The game's own countdown on a cooldown swirl (the totem timers): only its outline can be set.
function ns.HaloCooldownText(cd)
    if type(cd) ~= "table" or type(cd.GetCountdownFontString) ~= "function" or not ns.NumberHaloOn() then return false end
    local ok, fs = pcall(cd.GetCountdownFontString, cd)
    if not ok or type(fs) ~= "table" then return false end
    Outline(fs)
    if fs.SetShadowColor then pcall(fs.SetShadowColor, fs, 0, 0, 0, 1) end
    halo[fs] = true
    return true
end

-- The combat number size changed: every number drawn again at it.
function ns:ApplyCombatNumbers16()
    local n = 0
    for fs in pairs(sized) do
        if ns.Refont then pcall(ns.Refont, fs) end
        if halo[fs] and rawget(fs, "suiHaloFixed") then Whiten(fs); Outline(fs) end
        n = n + 1
    end
    return n
end
-- A theme change paints words again: the haloed numbers go back to white.
if ns.OnTheme then
    ns:OnTheme(function()
        ns:After(0, function()
            for fs in pairs(halo) do if rawget(fs, "suiHaloFixed") then Whiten(fs); Outline(fs) end end
        end)
    end)
end

-- Contrast (idea 14) ---------------------------------------------------------------------------------
-- White words with a black outline: against a fill, whichever of the two reads better carries the edge of each
-- letter, so the words' contrast there is the better of white's and black's. A number over a bar meets the
-- mark when that holds against the fill and against the track (the empty part of the bar).
ns.HALO_CONTRAST = 4.5
function ns.HaloContrastOn(r, g, b)
    if not ns.ContrastRatio then return nil end
    local w = ns.ContrastRatio(1, 1, 1, r, g, b)
    local k = ns.ContrastRatio(0, 0, 0, r, g, b)
    if not (w and k) then return nil end
    return math.max(w, k)
end
function ns.HaloContrast(fill, track)
    if type(fill) ~= "table" or type(track) ~= "table" then return nil end
    local a = ns.HaloContrastOn(fill[1], fill[2], fill[3])
    local b = ns.HaloContrastOn(track[1], track[2], track[3])
    if not (a and b) then return nil end
    return math.min(a, b)
end
function ns.HaloReadable(fill, track)
    local c = ns.HaloContrast(fill, track)
    return c ~= nil and c >= ns.HALO_CONTRAST, c
end

-- The cast bar's timer and the target cast bar are made before we can mark them: marked once the game is up.
do
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", ns:Guard("Combat numbers", function(self)
        pcall(self.UnregisterAllEvents, self)
        ns:After(0.5, function()
            local words = ns.castBarWords
            if type(words) == "table" and words[2] then ns.HaloNumber(words[2], true) end
            local totems = _G.FantasyGlassUITotems
            if type(totems) == "table" and totems.GetChildren then
                for _, b in ipairs({ totems:GetChildren() }) do
                    if type(b) == "table" and b.cd then ns.HaloCooldownText(b.cd) end
                end
            end
        end)
    end))
end
