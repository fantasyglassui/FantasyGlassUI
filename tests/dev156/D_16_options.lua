-- 16.0 batch D: every new extra starts off, has a place in the settings, and is translated in all eight languages.
local function read(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local core, cats, feats = read("FantasyGlassUI/Core.lua"), read("FantasyGlassUI_Options/Categories.lua"), read("FantasyGlassUI_Options/FeatureList.lua")
local switches = { "barCdStyle16", "barIdleFade16", "durabilityLow16", "errorsShort16", "errorsMove16", "readingRulerGame16", "hitAreas32",
                   "chatTabCounts16", "whisperDetails16", "tipCompact16", "tipStatDiff16", "moveGuides16", "edgeDock16", "trackerBars16" }
for _, k in ipairs(switches) do
    assert(core:find("\n    " .. k .. " +=%s*false,"), k .. " starts off in the defaults")
    assert(cats:find('"' .. k .. '"', 1, true), k .. " has a place in the settings")
end
for k, v in pairs({ barCdSize16 = "15", barCdMin16 = "0", barIdleAlpha16 = "40", chatStamps16 = '"game"', tipPlace16 = '"game"', tipCorner16 = '"BOTTOMRIGHT"', moveGrid16 = "8" }) do
    assert(core:find("\n    " .. k .. " +=%s*" .. v:gsub("%p", "%%%0") .. ","), k .. " defaults to what was there before")
    assert(cats:find("\n        " .. k .. " = { kind = ", 1, true), k .. " is a settings row")
end
for _, k in ipairs(switches) do
    if k ~= "hitAreas32" then assert(feats:find('{ "' .. k .. '",', 1, true), k .. " is a switch with a label and help") end
end
print("PASS D16 options: every extra off by default, each with its own switch and place")

-- the translations: every English text of the batch in every language
local ns = { locales = { deDE = {}, frFR = {}, esES = {}, ruRU = {}, ptBR = {}, itIT = {}, koKR = {}, zhCN = {} } }
_G.FantasyGlassUI = ns
assert(loadfile("FantasyGlassUI_Locales/Locales16_D.lua"))()
local count
for lang, t in pairs(ns.locales) do
    local n = 0
    for en, tr in pairs(t) do
        n = n + 1
        assert(type(tr) == "string" and tr ~= "", lang .. ": " .. en)
        local function marks(s) local m = {}; for f in s:gmatch("%%[ds]") do m[#m + 1] = f end; return table.concat(m) end
        assert(marks(en) == marks(tr), lang .. " keeps the %d/%s of: " .. en)
    end
    count = count or n
    assert(n == count and n > 60, lang .. " has every text (" .. n .. ")")
end
assert(read("FantasyGlassUI_Locales/FantasyGlassUI_Locales.toc"):find("Locales16_D.lua", 1, true), "listed in the translations' toc")
for _, k in ipairs({ "No mana", "Bar pages", "Chat timestamps", "If you wear this instead:", "Action bars: dim out of a fight" }) do
    assert(ns.locales.deDE[k] and ns.locales.zhCN[k], k)
end
print("PASS D16 options: " .. count .. " texts in all eight languages, placeholders kept")
local toc = read("FantasyGlassUI/FantasyGlassUI.toc")
for _, f in ipairs({ "Bars16.lua", "Screen16.lua", "Chat16.lua", "Tips16.lua", "Layout16.lua" }) do assert(toc:find("\n" .. f, 1, true), f .. " in the toc") end
print("PASS D16 options: the batch's files are loaded")
