local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end
local function Fighting() return ns.Yes(InCombatLockdown and InCombatLockdown()) end

------------------------------------------------------------------------------------------
-- (15.0) Look, themes and Starcut, ideas 121 to 140 (group G). The pieces that live elsewhere call in here:
--   121 zone themes            Journey.lua ApplyPlaceTheme asks ns.ZoneThemeNow ("Everywhere else" by zone)
--   122 class color themes     Core.lua's class themes ask ns.ThemeClassToken (any class's color)
--   123 nameplate threat edges Nameplates.lua ns.PlateEdge calls ns.PlateThreatBold
--   124 border shimmer         Skin.lua DressNow calls ns.BorderShimmer on our own windows
--   126 lettering per part     Skin.lua FaceOf asks ns.FontPartFace; chat and tooltips set here
--   128 minimap cuts           Companion.lua ApplyMinimapShape asks ns.MinimapCutFile
--   129 weather sky            Skin.lua DressCelestial calls ns.WeatherVeil on the large sky windows
--   130 day and night light    Core.lua BuildPalette calls ns.DayLightAdjust
--   131 theme try-on           LookPage.lua's theme tiles call ns:TryOnTheme on hover
--   134 action bar skins       ThemeCharacter.lua IconEdge and Skin.lua FacetApply ask ns.ButtonEdgeStyle / ns.ButtonFacetForce
--   135 cast bar styles        CastBar.lua hands its bar over (ns.playerCastBar)
--   137 screenshot frame       around /fgui showcase
--   138 login splash by family Journey.lua loginSplash calls ns.SplashFamily
-- Nothing here moves, shows or hides a protected frame; decoration waits out a fight where it would redraw.
------------------------------------------------------------------------------------------

------------------------------------------------------------------------------------------
-- 121: zone themes. Each levelling zone has a look of its own in every family, from the themes that are
-- already there (a zone's own theme where there is one, else one of its colour). With Theme by place on and
-- "Zone themes" chosen, "Everywhere else" wears the zone's theme. Zones not listed keep your choice.
--   [uiMapID] = { Glass, Fantasy, Celestial }
------------------------------------------------------------------------------------------
ns.ZONE_LOOKS = {
    [1429] = { "ELWYNN", "HUMAN", "C_GROVE" },               -- Elwynn Forest
    [1426] = { "DUNMOROGH", "DWARF", "C_WINTER" },           -- Dun Morogh
    [1438] = { "MOONWELL", "DREAM", "C_NIGHTELF" },          -- Teldrassil
    [1411] = { "SUNSET", "ORC", "C_DESERT" },                -- Durotar
    [1412] = { "NATURE", "TAUREN", "C_HARVEST" },            -- Mulgore
    [1420] = { "GRAPHITE", "PLAGUE", "C_UNDEAD" },           -- Tirisfal Glades
    [1436] = { "HONEY", "WESTFALL", "C_HARVEST" },           -- Westfall
    [1432] = { "E_EARTH", "IRONFORGE", "C_STARLIGHT" },      -- Loch Modan
    [1433] = { "COPPER", "AUTUMN", "C_DAWN" },               -- Redridge Mountains
    [1431] = { "OBSIDIAN", "SHADOW", "C_DUSKWOOD" },         -- Duskwood
    [1439] = { "MORNINGMIST", "ABYSS", "C_DARKSHORE" },      -- Darkshore
    [1440] = { "LAVENDER", "TWILIGHT", "C_ASHENVALE" },      -- Ashenvale
    [1413] = { "MOCHA", "SAND", "C_DESERT" },                -- The Barrens
    [1421] = { "STORM", "STEEL", "C_SHADOWFANG" },           -- Silverpine Forest
    [1442] = { "E_EARTH", "VERDIGRIS", "C_HARVEST" },        -- Stonetalon Mountains
    [1437] = { "DUSTWALLOW", "VERDIGRIS", "C_TIDES" },       -- Wetlands
    [1424] = { "E_AIR", "OAK", "C_BLUEHOUR" },               -- Hillsbrad Foothills
    [1441] = { "E_EARTH", "SAND", "C_DESERT" },              -- Thousand Needles
    [1443] = { "GRAPHITE", "ASHEN", "C_ECLIPSE" },           -- Desolace
    [1416] = { "FROSTED", "TUNDRA", "C_WINTER" },            -- Alterac Mountains
    [1417] = { "E_AIR", "AUTUMN", "C_SKYBORNE" },            -- Arathi Highlands
    [1434] = { "NATURE", "STRANGLETHORN", "C_EMERALD" },     -- Stranglethorn Vale
    [1445] = { "DUSTWALLOW", "TIDAL", "C_TIDES" },           -- Dustwallow Marsh
    [1418] = { "COPPER", "FORGE", "C_REDPLANET" },           -- Badlands
    [1435] = { "DUSTWALLOW", "JUNGLE", "C_GROVE" },          -- Swamp of Sorrows
    [1444] = { "FERALAS", "JUNGLE", "C_EMERALD" },           -- Feralas
    [1425] = { "NATURE", "HINTERLANDS", "C_GROVE" },         -- The Hinterlands
    [1446] = { "HONEY", "TANARIS", "C_DESERT" },             -- Tanaris
    [1427] = { "E_FIRE", "MOLTEN", "C_COMET" },              -- Searing Gorge
    [1447] = { "AZSHARA", "TIDAL", "C_ARCANE" },             -- Azshara
    [1419] = { "CRIMSON", "BLOOD", "C_BLASTED" },            -- Blasted Lands
    [1449] = { "LIME", "UNGORO", "C_EMERALD" },              -- Un'Goro Crater
    [1448] = { "LIME", "FEL", "C_FELWOOD" },                 -- Felwood
    [1428] = { "E_FIRE", "BLACKROCK", "C_ECLIPSE" },         -- Burning Steppes
    [1422] = { "STORM", "PLAGUE", "C_UNDEAD" },              -- Western Plaguelands
    [1423] = { "OBSIDIAN", "PLAGUE", "C_NAXX" },             -- Eastern Plaguelands
    [1452] = { "WINTERSPRING", "TUNDRA", "C_WINTER" },       -- Winterspring
    [1451] = { "TOPAZ", "AHNQIRAJ", "C_DESERT" },            -- Silithus
    [1450] = { "MOONWELL", "DREAM", "C_MOONGLADE" },         -- Moonglade
    [1430] = { "VOID", "SHADOW", "C_VOID" },                 -- Deadwind Pass
}
local FAMILY_AT = { GLASS = 1, FANTASY = 2, CELESTIAL = 3 }
-- The zone's theme in a family, or nil (a zone not listed, or its theme gone).
function ns.ZoneTheme(mapID, family)
    local row = type(mapID) == "number" and not Secret(mapID) and ns.ZONE_LOOKS[mapID]
    local key = row and row[FAMILY_AT[family or "FANTASY"] or 2]
    local t = key and ns.themes and ns.themes[key]
    if t and (t.style or "FANTASY") == (family or "FANTASY") then return key end
    return nil
end
-- The zone's theme now, when zone themes are chosen (Theme by place asks for its "Everywhere else").
function ns.ZoneThemeNow()
    if not (ns.db and ns.db.zoneThemes) then return nil end
    local map = C_Map and C_Map.GetBestMapForUnit
    if type(map) ~= "function" then return nil end
    local ok, id = pcall(map, "player")
    if not ok or Secret(id) then return nil end
    return ns.ZoneTheme(id, ns.style)
end

------------------------------------------------------------------------------------------
-- 122: class color themes in any class's color. The three class themes (Glass, Fantasy, Celestial) and the
-- "class color" accent take your own class's color, or the one chosen here (themeClassColor).
------------------------------------------------------------------------------------------
function ns.ThemeClassToken()
    local want = ns.db and ns.db.themeClassColor
    if type(want) == "string" and want ~= "MINE" and ns:DefaultClassRGB(want) then return want end
    local ok, _, class = pcall(UnitClass, "player")
    if ok and not Secret(class) then return class end
    return nil
end
function ns.ThemeClassChoices()
    local out = { "MINE" }
    for _, c in ipairs(ns.classOrder or {}) do if ns:DefaultClassRGB(c) then out[#out + 1] = c end end
    return out
end
function ns.ThemeClassNames()
    local names = { MINE = "My own class" }
    local loc = type(LOCALIZED_CLASS_NAMES_MALE) == "table" and LOCALIZED_CLASS_NAMES_MALE or {}
    for _, c in ipairs(ns.classOrder or {}) do names[c] = loc[c] or (c:sub(1, 1) .. c:sub(2):lower()) end
    return names
end

------------------------------------------------------------------------------------------
-- 123: Starcut nameplates, clearer threat edges. When a plate's edge takes the threat color (Threat on the edge),
-- the dark line round its cut takes it too, so the edge reads twice as thick, and the cut glows softly in that
-- color. Your target keeps the accent; with the switch off the edge is as before.
------------------------------------------------------------------------------------------
function ns.PlateThreatClearOn() return not (ns.db and ns.db.plateThreatClear == false) end
function ns.PlateThreatBold(bar, color)
    local sc = type(bar) == "table" and rawget(bar, "sc")
    if type(sc) ~= "table" or not sc.dark then return false end
    local on = type(color) == "table" and ns.PlateThreatClearOn() and sc.edge and ns.Yes(sc.edge:IsShown()) or false
    if on then
        sc.dark:SetVertexColor(color[1], color[2], color[3], 1)
        local glow = sc.glow
        if glow and ns.StarcutGlowFit and (not ns.StarcutQuality or ns.StarcutQuality() >= 2) then
            local okW, w = pcall(bar.GetWidth, bar)
            local okH, h = pcall(bar.GetHeight, bar)
            if okW and okH and type(w) == "number" and type(h) == "number" and not Secret(w) and not Secret(h) and w > 1 and h > 0 then
                ns.StarcutGlowFit(bar, w, h)
                glow:SetVertexColor(color[1], color[2], color[3], 0.55)
                glow:Show()
                bar.scThreatGlow = true
            end
        end
    elseif rawget(bar, "scThreatBold") then
        sc.dark:SetVertexColor(0, 0, 0, 0.9)
        if rawget(bar, "scThreatGlow") and sc.glow then sc.glow:Hide() end
        bar.scThreatGlow = nil
    end
    bar.scThreatBold = on or nil
    return on
end

------------------------------------------------------------------------------------------
-- 124: a gentle shimmer on our windows' borders: a fine line of the accent along each edge that slowly
-- brightens and fades, each window out of step with the others. On with the Rich and Showcase looks, off with
-- Calm and Minimal (borderShimmer, one of the Look presets' settings). Still with Reduce motion and in a fight.
------------------------------------------------------------------------------------------
local shimmerLoops, shimmerFight, shimmerWatch = {}, false, false
local shimmerCount = 0
function ns.BorderShimmerOn()
    return (ns.db and ns.db.borderShimmer ~= false) and ns:Motion() and not shimmerFight or false
end
local function ShimmerApply()
    local on = ns.BorderShimmerOn()
    for _, g in ipairs(shimmerLoops) do
        if on then if not g.suiPlaying then g.suiPlaying = true; pcall(g.Play, g) end
        elseif g.suiPlaying then g.suiPlaying = nil; pcall(g.Stop, g) end
    end
    for _, t in ipairs(shimmerLoops.lines or {}) do t:SetShown(on) end
    return on
end
ns.ApplyBorderShimmer = ShimmerApply
local function WatchShimmer()
    if shimmerWatch then return end
    shimmerWatch = true
    if ns.Every then ns:Every(2, "Border shimmer", ShimmerApply) end
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_DISABLED")
    pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", ns:Guard("Border shimmer", function(_, event)
        shimmerFight = event == "PLAYER_REGEN_DISABLED"
        ShimmerApply()
    end))
end
-- Four fine lines just inside the rim, stepped in from the corners (cut or rounded corners stay clean).
local SHIM_EDGES = {
    { "TOPLEFT", 14, -1, "TOPRIGHT", -14, -1, true }, { "BOTTOMLEFT", 14, 1, "BOTTOMRIGHT", -14, 1, true },
    { "TOPLEFT", 1, -14, "BOTTOMLEFT", 1, 14, false }, { "TOPRIGHT", -1, -14, "BOTTOMRIGHT", -1, 14, false },
}
function ns.BorderShimmer(frame)
    if type(frame) ~= "table" or not frame.CreateTexture or rawget(frame, "suiShimmer") or rawget(frame, "suiNoRound") then return nil end
    shimmerCount = shimmerCount + 1
    local made = {}
    shimmerLoops.lines = shimmerLoops.lines or {}
    for i, e in ipairs(SHIM_EDGES) do
        local t = frame:CreateTexture(nil, "BORDER", nil, 4)
        t.sui, t.ignoreInLayout = true, true
        t:SetTexture(ns.FLAT)
        t:SetPoint(e[1], frame, e[1], e[2], e[3])
        t:SetPoint(e[4], frame, e[4], e[5], e[6])
        if e[7] then t:SetHeight(1) else t:SetWidth(1) end
        if t.SetBlendMode then t:SetBlendMode("ADD") end
        ns:Paint(t, "SetVertexColor", "@accent", 0.55)
        t:SetAlpha(0)
        local g = t.CreateAnimationGroup and t:CreateAnimationGroup()
        if g then
            if g.SetLooping then g:SetLooping("BOUNCE") end
            local a = g:CreateAnimation("Alpha")
            a:SetFromAlpha(0)
            a:SetToAlpha(1)
            a:SetDuration(4.5 + ((shimmerCount + i) % 4) * 0.6)                -- (slow: several seconds each way)
            if a.SetStartDelay then a:SetStartDelay(((shimmerCount * 3 + i) % 5) * 0.7) end
            if a.SetSmoothing then a:SetSmoothing("IN_OUT") end
            shimmerLoops[#shimmerLoops + 1] = g
        end
        shimmerLoops.lines[#shimmerLoops.lines + 1] = t
        made[#made + 1] = t
    end
    frame.suiShimmer = made
    WatchShimmer()
    ShimmerApply()
    return made
end
-- (a look chosen before 15.0 keeps its word: Calm and Minimal had no decorative motion)
function ns.BorderShimmerMigrate(db)
    if type(db) ~= "table" or db.borderShimmer ~= nil then return nil end
    local b = db.lookBefore
    local applied = type(b) == "table" and b.applied
    if applied == "CALM" or applied == "MINIMAL" then db.borderShimmer = false; return false end
    return nil
end

------------------------------------------------------------------------------------------
-- 126: lettering for each part. Your unit frames, chat and tooltips can each wear a lettering of their own
-- (fontFrames, fontChat, fontTips: a key of ns.fontStyles, or "" for the add-on's lettering as everywhere).
-- Chat and tooltips are the game's: their faces are changed and their sizes kept; "" gives the game's face back.
------------------------------------------------------------------------------------------
ns.FONT_PARTS = { "fontFrames", "fontChat", "fontTips" }
local LATIN = { enUS = 1, enGB = 1, deDE = 1, frFR = 1, esES = 1, esMX = 1, itIT = 1, ptBR = 1, ptPT = 1 }
-- The file of a lettering for this language (title: its heading face), or nil (none chosen, or it lacks the letters).
function ns.PartFontFile(key, title, locale)
    local style = type(key) == "string" and key ~= "" and ns.fontStyles and ns.fontStyles[key]
    if type(style) ~= "table" then return nil end
    if not locale then local ok, l = pcall(GetLocale); locale = ok and l or "enUS" end
    local cjk = locale == "koKR" or locale == "zhCN" or locale == "zhTW"
    if not ((style.wide and not cjk) or LATIN[locale]) then return nil end
    local file = (title and style.title) or style.body or style.title
    if not file then return nil end                             -- ("Game fonts": the game's own, handled by the caller)
    return ns.MEDIA .. file
end
function ns.PartFontChoices()
    local out = { "" }
    for _, k in ipairs(ns.fontOrder or {}) do if k ~= "CLASSIC" then out[#out + 1] = k end end
    return out
end
function ns.PartFontNames()
    local names = { [""] = "As everywhere" }
    for k, s in pairs(ns.fontStyles or {}) do names[k] = s.name or k end
    return names
end
-- The face for one of our font strings when it sits in a part with a lettering of its own (Skin.lua FaceOf).
function ns.FontPartFace(fs, title)
    local key = ns.db and ns.db.fontFrames
    if type(key) ~= "string" or key == "" or type(fs) ~= "table" or not fs.GetParent then return nil end
    local p, steps = fs, 0
    while p and steps < 7 do
        local ok, up = pcall(p.GetParent, p)
        if not ok or type(up) ~= "table" then return nil end
        if rawget(up, "suiFontPart") == "frames" then return ns.PartFontFile(key, title) end
        p, steps = up, steps + 1
    end
    return nil
end
local gameFaces = {}                                         -- the game's own face for each object, kept the first time
local function SetFace(obj, file)
    if type(obj) ~= "table" or not obj.GetFont or not obj.SetFont then return false end
    local ok, face, size, flags = pcall(obj.GetFont, obj)
    if not ok or Secret(face) or Secret(size) or Secret(flags) or type(size) ~= "number" or type(face) ~= "string" then return false end
    if gameFaces[obj] == nil then gameFaces[obj] = face end
    local want = file or gameFaces[obj]
    if want == face then return true end
    return pcall(obj.SetFont, obj, want, size, flags or "") and true or false
end
function ns:ApplyPartFonts()
    if not ns.db or Fighting() then ns.partFontsPending = true; return false end
    ns.partFontsPending = nil
    local chat = ns.PartFontFile(ns.db.fontChat, false)
    for i = 1, 10 do
        local cf = _G["ChatFrame" .. i]
        if type(cf) == "table" and (chat or gameFaces[cf]) then SetFace(cf, chat) end
    end
    local tipBody, tipHead = ns.PartFontFile(ns.db.fontTips, false), ns.PartFontFile(ns.db.fontTips, true)
    for _, o in ipairs({ { GameTooltipHeaderText, tipHead }, { GameTooltipText, tipBody }, { GameTooltipTextSmall, tipBody } }) do
        if type(o[1]) == "table" and (o[2] or gameFaces[o[1]]) then SetFace(o[1], o[2]) end
    end
    if ns.Repaint then pcall(ns.Repaint, ns) end                -- (our frames' own lettering, through FaceOf)
    return true
end

------------------------------------------------------------------------------------------
-- 127: tooltip layouts in one click. Detailed (as the add-on comes), Compact (the name, level, health and who it
-- targets) or Minimal (level and health bar only). They set the tooltip switches, which stay yours to change.
------------------------------------------------------------------------------------------
ns.TIP_LAYOUT_KEYS = { "tipTitle", "tipRealm", "tipGuild", "tipGuildRank", "tipLevel", "tipFaction", "tipPvP", "tipHealthBar",
                       "tipTarget", "tipRole", "tipFriend", "tipHealth", "tooltipIDs", "tooltipExtras", "itemCounts" }
ns.TIP_LAYOUTS = {
    COMPACT = { tipTitle = false, tipRealm = false, tipGuild = true, tipGuildRank = false, tipLevel = true, tipFaction = false, tipPvP = false,
                tipHealthBar = true, tipTarget = true, tipRole = true, tipFriend = true, tipHealth = false, tooltipIDs = false, tooltipExtras = true, itemCounts = true },
    MINIMAL = { tipTitle = false, tipRealm = false, tipGuild = false, tipGuildRank = false, tipLevel = true, tipFaction = false, tipPvP = false,
                tipHealthBar = true, tipTarget = false, tipRole = false, tipFriend = false, tipHealth = false, tooltipIDs = false, tooltipExtras = false, itemCounts = false },
}
ns.TIP_LAYOUT_ORDER = { "DETAILED", "COMPACT", "MINIMAL" }
function ns.TipLayoutValue(layout, key)
    local l = ns.TIP_LAYOUTS[layout]
    if l then return l[key] end
    if layout == "DETAILED" then return ns.defaults and ns.defaults[key] and true or false end   -- (as the add-on comes)
    return nil
end
function ns.TipLayoutNow(db)
    db = db or ns.db
    if type(db) ~= "table" then return "DETAILED" end
    for _, layout in ipairs(ns.TIP_LAYOUT_ORDER) do
        local same = true
        for _, k in ipairs(ns.TIP_LAYOUT_KEYS) do
            local v = db[k]
            if v == nil then v = ns.defaults and ns.defaults[k] end
            if (v and true or false) ~= ns.TipLayoutValue(layout, k) then same = false; break end
        end
        if same then return layout end
    end
    return "CUSTOM"
end
function ns.SetTipLayout(layout, db)
    db = db or ns.db
    if type(db) ~= "table" or not (layout == "DETAILED" or ns.TIP_LAYOUTS[layout]) then return false end
    for _, k in ipairs(ns.TIP_LAYOUT_KEYS) do db[k] = ns.TipLayoutValue(layout, k) end
    return true
end

------------------------------------------------------------------------------------------
-- 128: minimap cuts, a hexagon or a shield beside round and diamond (minimapCut: "NONE", "HEX", "SHIELD").
-- A cut takes the place of the other shapes while it is chosen. Art: tools/minimap_shapes_15.py.
------------------------------------------------------------------------------------------
local CUT_FILES = { HEX = "minimap_hex", SHIELD = "minimap_shield" }
ns.MINIMAP_CUTS = { "NONE", "HEX", "SHIELD" }
function ns.MinimapCutFile(cut)
    cut = cut or (ns.db and ns.db.minimapCut)
    local f = CUT_FILES[cut or ""]
    return f and (ns.MEDIA .. f) or nil
end
local cutRim
function ns:MinimapCutRim(on)
    if type(Minimap) ~= "table" then return nil end
    local file = on and ns.MinimapCutFile()
    if file and not cutRim then
        cutRim = CreateFrame("Frame", nil, Minimap)
        cutRim:SetAllPoints()
        cutRim:SetFrameLevel((tonumber(Minimap:GetFrameLevel()) or 1) + 3)
        cutRim.tex = cutRim:CreateTexture(nil, "OVERLAY")
        cutRim.tex:SetAllPoints()
        ns:Paint(cutRim.tex, "SetVertexColor", "@scRing", 1)
    end
    if cutRim then
        if file then cutRim.tex:SetTexture(file .. "_rim") end
        cutRim:SetShown(file ~= nil)
    end
    return file ~= nil
end

------------------------------------------------------------------------------------------
-- 129: weather in the Celestial sky. While it rains, snows or a sandstorm blows in your zone, a veil of cloud
-- in that weather's color lies over the stars of the large Celestial windows (weatherSky). The game says the
-- weather through C_Weather; where it cannot, the sky stays clear.
------------------------------------------------------------------------------------------
ns.WEATHER_TINT = { rain = { 0.42, 0.47, 0.56, 0.42 }, snow = { 0.86, 0.89, 0.96, 0.34 }, sand = { 0.78, 0.62, 0.40, 0.40 }, misc = { 0.62, 0.64, 0.68, 0.30 } }
-- The kind of weather ("clear", "rain", "snow", "sand" or "misc") and its strength (0 to 1), from what the game gave.
function ns.WeatherKind(a, b)
    local kind, strength = a, b
    if type(a) == "table" then kind = a.weatherType or a.type or a[1]; strength = a.intensity or a.weatherIntensity or a[2] end
    if Secret(kind) or Secret(strength) then return "clear", 0 end
    if type(kind) == "number" then
        local enum = Enum and Enum.WeatherType
        local name
        if type(enum) == "table" then for k, v in pairs(enum) do if v == kind then name = k end end end
        kind = name
    end
    kind = type(kind) == "string" and kind:lower() or "clear"
    if kind == "sandstorm" then kind = "sand" elseif kind == "miscellaneous" then kind = "misc" end
    if not ns.WEATHER_TINT[kind] then kind = "clear" end
    strength = tonumber(strength)
    if not strength or strength ~= strength then strength = 1 end
    if strength > 1 then strength = strength / 100 end
    strength = math.max(0, math.min(1, strength))
    if kind ~= "clear" and strength == 0 then strength = 0.5 end
    if kind == "clear" then strength = 0 end
    return kind, strength
end
function ns.WeatherNow()
    local api = C_Weather and C_Weather.GetCurrentWeather
    if type(api) ~= "function" then return "clear", 0 end
    local ok, a, b = pcall(api)
    if not ok then return "clear", 0 end
    return ns.WeatherKind(a, b)
end
local veils = setmetatable({}, { __mode = "k" })
local function VeilPaint(v, kind, strength)
    local c = ns.WEATHER_TINT[kind]
    local on = c ~= nil and ns.db and ns.db.weatherSky and ns.style == "CELESTIAL"
    if on then
        v:SetVertexColor(c[1], c[2], c[3], c[4] * (0.55 + 0.45 * strength))
        local f = v:GetParent()
        local okW, w = pcall(f.GetWidth, f)
        local okH, h = pcall(f.GetHeight, f)
        if okW and okH and type(w) == "number" and type(h) == "number" and not Secret(w) and not Secret(h) and w > 0 and h > 0 then
            pcall(v.SetTexCoord, v, 0, w / 256, 0, h / 256)
        end
    end
    v:SetShown(on and true or false)
end
function ns.WeatherVeil(frame)
    if type(frame) ~= "table" or not frame.CreateTexture or rawget(frame, "suiWeather") then return nil end
    local v = frame:CreateTexture(nil, "BACKGROUND", nil, 6)
    v.sui, v.ignoreInLayout = true, true
    v:SetPoint("TOPLEFT", 1, -1)
    v:SetPoint("BOTTOMRIGHT", -1, 1)
    if not pcall(v.SetTexture, v, ns.MEDIA .. "sky_clouds.tga", "REPEAT", "REPEAT") then v:SetTexture(ns.MEDIA .. "sky_clouds.tga") end
    v:Hide()
    frame.suiWeather = v
    veils[v] = true
    VeilPaint(v, ns.weatherKind or "clear", ns.weatherStrength or 0)
    return v
end
function ns:ApplyWeatherSky()
    local kind, strength = "clear", 0
    if ns.db and ns.db.weatherSky then kind, strength = ns.WeatherNow() end
    ns.weatherKind, ns.weatherStrength = kind, strength
    for v in pairs(veils) do pcall(VeilPaint, v, kind, strength) end
    return kind, strength
end

------------------------------------------------------------------------------------------
-- 130: day and night light. Panels warm a little at dawn and dusk and cool at night, by the game's clock
-- (dayLight). A small shift only: words keep their contrast. Looked at once a minute, never redrawn in a fight.
------------------------------------------------------------------------------------------
ns.DAY_SHIFT = { dawn = { 0.016, 0.008, -0.008 }, day = { 0, 0, 0 }, dusk = { 0.018, 0.004, -0.012 }, night = { -0.008, -0.002, 0.016 } }
function ns.DayPhase(hour)
    hour = tonumber(hour)
    if not hour then return "day" end
    if hour >= 5 and hour < 8 then return "dawn" end
    if hour >= 8 and hour < 17 then return "day" end
    if hour >= 17 and hour < 20 then return "dusk" end
    return "night"
end
function ns.DayHour()
    if type(GetGameTime) == "function" then
        local ok, h = pcall(GetGameTime)
        if ok and type(h) == "number" and not Secret(h) then return h end
    end
    return tonumber(date("%H")) or 12
end
local PANEL_ROLES = { "bg", "bg2", "bg3", "bg4", "window", "inset", "field", "trough", "plate", "plate2" }
local function Shifted(c, s)
    if type(c) ~= "table" then return c end
    local out = {}
    for i = 1, 3 do out[i] = math.max(0, math.min(1, (tonumber(c[i]) or 0) + s[i])) end
    out[4] = c[4]
    return out
end
-- New tables only (the palette's default path hands on the theme's own color tables).
function ns.DayLightAdjust(parts, colors, phase)
    if not (ns.db and ns.db.dayLight) then return parts, colors end
    phase = phase or ns.DayPhase(ns.DayHour())
    local s = ns.DAY_SHIFT[phase]
    ns.dayPhaseWorn = phase
    if not s or (s[1] == 0 and s[2] == 0 and s[3] == 0) then return parts, colors end
    if type(parts) == "table" and parts.bg then parts.bg = Shifted(parts.bg, s) end
    if type(colors) == "table" then for _, r in ipairs(PANEL_ROLES) do if colors[r] then colors[r] = Shifted(colors[r], s) end end end
    return parts, colors
end
local function DayTick()
    if not (ns.db and ns.db.dayLight) then
        if ns.dayPhaseWorn and not Fighting() then ns.dayPhaseWorn = nil; pcall(ns.Retheme, ns) end
        return
    end
    if Fighting() then return end
    local phase = ns.DayPhase(ns.DayHour())
    if phase ~= ns.dayPhaseWorn and ns.Retheme then pcall(ns.Retheme, ns) end
end
ns.DayLightTick = DayTick

------------------------------------------------------------------------------------------
-- 131: try a theme on your real interface. With themeHoverLive on, resting the mouse on a tile in the theme
-- picker for a moment puts that theme on every frame; moving away puts yours back. Only themes of the family
-- you wear (another family needs a /reload) and not your own made themes; never in a fight. Nothing is kept:
-- your theme is noted first and put back on logout too.
------------------------------------------------------------------------------------------
local tryOn = { want = nil, worn = nil, real = nil }
ns.tryOnState = tryOn
function ns.CanTryOn(key)
    local t = type(key) == "string" and ns.themes and ns.themes[key]
    if not t or t.custom or t.accent == "CUSTOM" then return false end
    return (t.style or "FANTASY") == (ns.style or "FANTASY")
end
local function TryRestore(quiet)
    local real = tryOn.real
    if not (real and ns.db) then return false end
    tryOn.real, tryOn.worn = nil, nil
    ns.db.theme, ns.db.accent, ns.db.customAccent = real.theme, real.accent, real.customAccent
    ns.db.themeTryOn = nil
    if not quiet and ns.Retheme then pcall(ns.Retheme, ns) end
    return true
end
ns.EndTryOn = TryRestore
local function TryWear(key)
    if not (ns.db and ns.db.themeHoverLive) or Fighting() or not ns.CanTryOn(key) then return false end
    if key == tryOn.worn then return true end
    if not tryOn.real then
        local ca = ns.db.customAccent
        tryOn.real = { theme = ns.db.theme, accent = ns.db.accent, customAccent = type(ca) == "table" and { ca[1], ca[2], ca[3] } or ca }
        ns.db.themeTryOn = tryOn.real
    end
    if key == tryOn.real.theme then return TryRestore() end
    ns.db.theme, ns.db.accent = key, ns.themes[key].accent or ns.db.accent
    tryOn.worn = key
    if ns.Retheme then pcall(ns.Retheme, ns) end
    return true
end
-- key: the tile under the mouse, or nil when it leaves. Wears it after a short rest; leaving puts yours back
-- unless the mouse is on another tile by then.
function ns:TryOnTheme(key)
    if not (ns.db and ns.db.themeHoverLive) then return false end
    tryOn.want = key
    ns:After(key and 0.45 or 0.3, function()
        if tryOn.want ~= key then return end
        if key then TryWear(key) else TryRestore() end
    end)
    return true
end
-- Putting a theme on for real ends the try-on first, so "Back" and Recent see your own theme.
do
    local use = ns.UseTheme
    if type(use) == "function" then
        function ns:UseTheme(key, accent)
            tryOn.want = nil
            TryRestore(true)
            return use(self, key, accent)
        end
    end
end

------------------------------------------------------------------------------------------
-- 133: a role's layout by name: /fgui rolelayout tank | healer | damage (the Layout page's button uses your role).
------------------------------------------------------------------------------------------
local ROLE_WORDS = { tank = "TANK", healer = "HEALER", heal = "HEALER", damage = "DAMAGE", dps = "DAMAGE" }
function ns.RoleLayoutWord(text)
    local w = type(text) == "string" and text:lower():match("^%s*(%a+)") or nil
    return w and ROLE_WORDS[w] or nil
end
function ns:RoleLayoutCommand(text)
    local role = ns.RoleLayoutWord(text)
    if not role then ns:Print("Which role? /fgui rolelayout tank, healer or damage."); return false end
    if ns.ApplyRoleLayout then ns:ApplyRoleLayout(role) end
    return true
end

------------------------------------------------------------------------------------------
-- 134: action bar skins (barSkin): "AUTO" follows the frame style and the family; "GEM" cuts every action button
-- like a gem (Starcut's facet) even with Classic frames; "GLASS" and "FANTASY" keep a square button with that
-- family's edge (a line of light, or four studs) whatever the theme.
------------------------------------------------------------------------------------------
ns.BAR_SKINS = { "AUTO", "GEM", "GLASS", "FANTASY" }
function ns.ButtonEdgeStyle()
    local v = ns.db and ns.db.barSkin
    if v == "GLASS" or v == "FANTASY" then return v end
    return ns.style or "FANTASY"
end
function ns.ButtonFacetForce()
    local v = ns.db and ns.db.barSkin
    if v == "GEM" then return true end
    if v == "GLASS" or v == "FANTASY" then return false end
    return nil
end
function ns:ApplyBarSkin()
    if Fighting() then ns.barSkinPending = true; return false end
    ns.barSkinPending = nil
    for btn in pairs(ns.buttonLooks or {}) do
        if ns.IconEdge then pcall(ns.IconEdge, ns, btn) end
    end
    if ns.ApplyThemeDetails then pcall(ns.ApplyThemeDetails, ns) end
    if ns.ApplyFrameStyle then pcall(ns.ApplyFrameStyle, ns) end
    return true
end

------------------------------------------------------------------------------------------
-- 135: cast bar styles (castStyle): "AUTO" as the frame style has it; "THIN" a slim bar with small words; "BOLD" a
-- tall bar with large words; "STARCUT" cut to points even with Classic frames. Only the add-on's own cast bar.
------------------------------------------------------------------------------------------
ns.CAST_STYLES = { "AUTO", "THIN", "BOLD", "STARCUT" }
ns.CAST_SIZES = { AUTO = { 20, 12 }, THIN = { 10, 10 }, BOLD = { 28, 14 }, STARCUT = { 20, 12 } }
function ns.CastStyleSize(style)
    local s = ns.CAST_SIZES[style or "AUTO"] or ns.CAST_SIZES.AUTO
    return s[1], s[2]
end
function ns:ApplyCastStyle()
    local bar = ns.playerCastBar
    if type(bar) ~= "table" then return false end
    local style = ns.db and ns.db.castStyle or "AUTO"
    local h, size = ns.CastStyleSize(style)
    bar.suiCastH = h
    pcall(bar.SetHeight, bar, h)
    local p = rawget(bar, "suiCastParts") or {}
    if p.spark then pcall(p.spark.SetSize, p.spark, 2, h) end
    for _, fs in ipairs({ p.name, p.timer }) do if fs then ns:Font(fs, size) end end
    if ns.CastFitText then ns.CastFitText() end
    if style == "STARCUT" then bar.scForce = true else bar.scForce = nil end
    if ns.StarcutStyleBar then ns:StarcutStyleBar(bar, true) end           -- (the cut, the icon and the words' inset again)
    return true
end

------------------------------------------------------------------------------------------
-- 137: a frame round screenshot mode (showcaseFrame): a fine border in the accent round the screen, with the
-- family's corners (gold brackets on Fantasy, stars on Celestial, a line of light on Glass). Only while
-- /fgui showcase is on; it takes no clicks.
------------------------------------------------------------------------------------------
local shot
local function ShotFrame()
    if shot then return shot end
    shot = CreateFrame("Frame", nil, UIParent)
    shot:SetAllPoints(UIParent)
    shot:SetFrameStrata("FULLSCREEN_DIALOG")
    if shot.EnableMouse then shot:EnableMouse(false) end
    shot:Hide()
    shot.lines = {}
    for _, e in ipairs({ { "TOPLEFT", "TOPRIGHT", true }, { "BOTTOMLEFT", "BOTTOMRIGHT", true }, { "TOPLEFT", "BOTTOMLEFT", false }, { "TOPRIGHT", "BOTTOMRIGHT", false } }) do
        for k, inset in ipairs({ 6, 10 }) do
            local t = shot:CreateTexture(nil, "OVERLAY")
            t:SetTexture(ns.FLAT)
            local sx = (e[1]:find("RIGHT") and -inset) or inset
            local sy = (e[1]:find("BOTTOM") and inset) or -inset
            local ex = (e[2]:find("RIGHT") and -inset) or inset
            local ey = (e[2]:find("BOTTOM") and inset) or -inset
            t:SetPoint(e[1], shot, e[1], sx, sy)
            t:SetPoint(e[2], shot, e[2], ex, ey)
            local w = (k == 1) and 3 or 1
            if e[3] then t:SetHeight(w) else t:SetWidth(w) end
            ns:Paint(t, "SetVertexColor", k == 1 and "@accent" or "@border", k == 1 and 0.95 or 0.8)
            shot.lines[#shot.lines + 1] = t
        end
    end
    shot.marks = {}
    for _, p in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
        local s = shot:CreateTexture(nil, "OVERLAY", nil, 2)
        s:SetTexture(ns.MEDIA .. "sparkle.tga")
        s:SetSize(28, 28)
        local x = p:find("RIGHT") and -8 or 8
        local y = p:find("BOTTOM") and 8 or -8
        s:SetPoint("CENTER", shot, p, x, y)
        if s.SetBlendMode then s:SetBlendMode("ADD") end
        ns:Paint(s, "SetVertexColor", "@accent", 1)
        shot.marks[#shot.marks + 1] = s
    end
    return shot
end
-- The family's corners: Fantasy's brackets are made when first wanted (ns:Corners draws only on Fantasy).
local function ShotDress(f)
    local family = ns.style or "FANTASY"
    if family == "FANTASY" and not f.corners and ns.Corners then
        local ok, made = pcall(ns.Corners, ns, f, f, 64, 12)
        f.corners = ok and type(made) == "table" and made or {}
    end
    for _, t in ipairs(f.corners or {}) do t:SetShown(family == "FANTASY") end
    for _, s in ipairs(f.marks) do s:SetShown(family == "CELESTIAL") end
    return family
end
function ns.ShotFrameWanted() return (ns.showcasing and ns.db and ns.db.showcaseFrame) and true or false end
function ns:ApplyShotFrame()
    local want = ns.ShotFrameWanted()
    if not want and not shot then return false end
    local f = ShotFrame()
    if want then ShotDress(f) end
    f:SetShown(want)
    return want
end
do
    local toggle = ns.ToggleShowcase
    if type(toggle) == "function" then
        function ns:ToggleShowcase(force)
            local r = toggle(self, force)
            pcall(ns.ApplyShotFrame, ns)
            return r
        end
    end
end

------------------------------------------------------------------------------------------
-- 138: the login splash in your theme's family: the emblem, name and place sit on a card dressed as your
-- windows are (frosted glass, Fantasy's corners and grain, or a Celestial sky), cut to Starcut's corners.
------------------------------------------------------------------------------------------
function ns.SplashFamily(f)
    if type(f) ~= "table" or rawget(f, "suiCard") then return nil end
    local card = CreateFrame("Frame", nil, f, ns.template)
    card:SetSize(440, 300)
    card:SetPoint("CENTER", 0, 26)
    if card.SetBackdrop and ns.BACKDROP then card:SetBackdrop(ns.BACKDROP) end
    ns:Paint(card, "SetBackdropColor", "window", 0.95)
    ns:Paint(card, "SetBackdropBorderColor", "@accent", 1)
    if card.EnableMouse then card:EnableMouse(false) end
    local top = CreateFrame("Frame", nil, f)
    top:SetAllPoints(f)
    local lvl = tonumber(f:GetFrameLevel()) or 1
    card:SetFrameLevel(lvl + 1)
    top:SetFrameLevel(lvl + 3)
    if top.EnableMouse then top:EnableMouse(false) end
    for _, r in ipairs({ f.logo, f.title, f.name, f.place }) do
        if type(r) == "table" and r.SetParent then pcall(r.SetParent, r, top) end
    end
    if ns.Dress then pcall(ns.Dress, ns, card) end
    f.suiCard, f.suiCardTop = card, top
    card.family = ns.style
    return card
end

------------------------------------------------------------------------------------------
-- Settings changed (the options' instant switches and the choices call this), and the events that matter.
------------------------------------------------------------------------------------------
function ns:ApplyLooks15()
    pcall(ShimmerApply)
    pcall(ns.ApplyWeatherSky, ns)
    pcall(DayTick)
    pcall(ns.ApplyShotFrame, ns)
    if not (ns.db and ns.db.themeHoverLive) then pcall(TryRestore) end
    if ns.db and ns.db.zoneThemes and ns.db.themeByPlace and ns.ApplyPlaceTheme then pcall(ns.ApplyPlaceTheme, ns) end
    return true
end
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "WEATHER_CHANGED", "PLAYER_REGEN_ENABLED",
                         "PLAYER_REGEN_DISABLED", "PLAYER_LOGOUT" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Look ideas 15.0", function(_, event)
        if not ns.db then return end
        if event == "PLAYER_LOGOUT" then TryRestore(true); return end
        if event == "PLAYER_REGEN_DISABLED" then
            if tryOn.real then TryRestore(true); tryOn.restoreAfterFight = true end   -- (put back at once, drawn when it ends)
            pcall(ns.ApplyShotFrame, ns)
            return
        end
        if event == "PLAYER_LOGIN" then
            local left = ns.db.themeTryOn                                  -- (a try-on the last session did not end)
            if type(left) == "table" and type(left.theme) == "string" then
                ns.db.theme, ns.db.accent, ns.db.customAccent = left.theme, left.accent, left.customAccent
                ns.db.themeTryOn = nil
                if ns.Retheme then pcall(ns.Retheme, ns) end
            end
            ns.BorderShimmerMigrate(ns.db)
            if ns.Every then ns:Every(60, "Day and night light", DayTick) end
        end
        if event == "PLAYER_REGEN_ENABLED" then
            if tryOn.restoreAfterFight then tryOn.restoreAfterFight = nil; if ns.Retheme then pcall(ns.Retheme, ns) end end
            if ns.partFontsPending then pcall(ns.ApplyPartFonts, ns) end
            if ns.barSkinPending then pcall(ns.ApplyBarSkin, ns) end
            pcall(DayTick)
            return
        end
        if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
            for _, k in ipairs(ns.FONT_PARTS) do
                if (ns.db[k] or "") ~= "" then pcall(ns.ApplyPartFonts, ns); break end
            end
            if (ns.db.castStyle or "AUTO") ~= "AUTO" then pcall(ns.ApplyCastStyle, ns) end
        end
        pcall(ns.ApplyWeatherSky, ns)
    end))
end
