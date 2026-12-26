-- (16.2) Fewer, clearer settings (the core switch audit). Switches that do nearly the same thing are shown as one
-- row: a checklist (one chip per switch, each lit when on) or a choice (every mix of the switches it stands for has its
-- own name, so nobody's saved settings change meaning). The switches themselves stay as they were: every feature reads
-- the same saved setting as before, and old names still find the new row in the settings search.
-- Two families also get one on/off for all their extras; turning it off remembers what was on, turning it back on
-- brings exactly that back.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end
local R = ns.settingRows
if type(R) ~= "table" or type(ns.settingsCategories) ~= "table" then return end
local function DB() return ns.db or {} end

-- checklists: one row, one chip per switch
local MULTI = {
    mailMaterials = { label = "Mail: materials to send", desc = "Your Send by my rules button sends these kinds to the character you chose.",
        options = { { "mailCloth", "Cloth" }, { "mailLeather", "Leather" }, { "mailOre", "Ore and stone" }, { "mailHerbs", "Herbs" },
                    { "mailCooking", "Cooking" }, { "mailElemental", "Elemental" }, { "mailEnchanting", "Enchanting" },
                    { "mailGems", "Gems" }, { "mailPotions", "Potions and food" } } },
    bagSections = { label = "Bags: sections", desc = "The sections your bag window sorts items into.",
        options = { { "bagSecMine", "Your own" }, { "bagSecUpgrades", "Upgrades" }, { "bagSecSets", "Gear sets" }, { "bagSecBoE", "Bind on equip" },
                    { "bagSecMats", "Materials" }, { "bagSecConsumables", "Potions and food" }, { "bagSecRecipes", "Recipes" } } },
    bagMarks = { label = "Bags: marks on items", desc = "Small marks on items in your bags.",
        options = { { "bagBoE", "BoE tag" }, { "bagSetMark", "Gear sets" }, { "bagJunkIcon", "Junk coin" }, { "bagBindMarks", "Account-bound" },
                    { "bagSoulboundMark", "Soulbound" } } },
    bubbleMarks = { label = "Chat bubbles: mark what matters to me", desc = "Bubbles from these people, or with these words, stand out.",
        options = { { "bubbleTarget", "My target" }, { "bubbleFriends", "Friends" }, { "bubbleOwnBar", "My own" }, { "bubbleNameGlow", "My name" },
                    { "bubbleKeywords", "My keywords" } } },
    bubblePlaces = { label = "Chat bubbles: hide in these places", desc = "Bubbles are hidden here; fights have their own setting.",
        options = { { "bubbleHideRaid", "In a raid group" }, { "bubbleHideCity", "In cities" } } },
    gameSounds = { label = "Game sounds", desc = "Changes the game's own sound options.",
        options = { { "tweakMusic", "Mute music" }, { "tweakAmbience", "Mute ambience" }, { "tweakErrorVoice", "Mute error voice" },
                    { "tweakBgSound", "Sound when tabbed out" } } },
    bubbleEmotes = { label = "Chat bubbles: emotes", desc = "How emotes look in bubbles.",
        options = { { "bubbleEmoteIcons", "Pictures" }, { "bubbleEmoteSoft", "Softer" }, { "bubbleMyEmotes", "Mine over me" } } },
    shareGroup = { label = "Share with my group", desc = "What your group can see from you.",
        options = { { "lootNoteShare", "My wishlist" }, { "shareCons155", "My consumables" } } },
}
-- choices: every mix of two switches has a name
local PAIRS = {
    bubbleRepeats = { label = "Chat bubbles: repeated lines", a = "bubbleQuietRepeats", b = "bubbleRepeatCount",
        names = { FF = "Show every line", FT = "Count them", TF = "Quiet them", TT = "Quiet and count" } },
    bubbleSounds = { label = "Chat bubbles: sounds", a = "bubbleSound", b = "bubbleChimes",
        names = { FF = "Off", TF = "On yells", FT = "Chimes", TT = "Yells and chimes" } },
    plateHealthMode = { label = "Nameplate health", a = "plateHealth", b = "plateHealthPlate",
        names = { FF = "Off", TF = "Text", TT = "Text on a plate", FT = "Off" }, order = { "FF", "TF", "TT" } },
    starcutAnim = { label = "Starcut animations", a = "starcutMotion", b = "starcutCalmFights",
        names = { TF = "On", TT = "Off in fights", FF = "Off", FT = "Off" }, order = { "TF", "TT", "FF" } },
    snapTogether = { label = "Snap together", a = "snapWindows", b = "snapPanels",
        names = { FF = "Off", TF = "Windows", FT = "Panels", TT = "Windows and panels" } },
    getReady = { label = "Get ready when an action needs it", a = "autoStand", b = "autoDismount",
        names = { FF = "Off", TF = "Stand up", FT = "Dismount", TT = "Stand up and dismount" } },
    minimapGems = { label = "Minimap status gems", a = "starcutGemsMore", b = "minimapGemsRow",
        names = { FF = "As the theme has them", TF = "More gems", FT = "A row under a round map", TT = "More, in a row" } },
    errorLines = { label = "Red error lines", a = "quietErrors", b = "errorsShort16",           -- (the one open clash: hiding used to win silently)
        names = { FF = "As the game shows them", FT = "Shorter", TF = "Hidden", TT = "Hidden" }, order = { "FF", "FT", "TF" } },
}
-- families with one on/off for all their extras
local FAMILIES = {
    bubbleExtras = { label = "Chat bubble extras", desc = "Every chat bubble extra at once. Off remembers which were on; On brings exactly those back.",
        keys = { "bubbleNames", "bubbleMotion", "bubbleNameGlow", "bubbleShapes", "bubbleEmoteIcons", "bubbleTarget", "bubbleSound",
                 "bubbleQuietRepeats", "bubbleBossBig", "bubbleKeywords", "bubbleCalls", "bubbleMarkers", "bubbleFriends", "bubbleLanguage",
                 "bubbleOwnBar", "bubbleRepeatCount", "bubbleClassName", "bubbleEmoteSoft", "bubbleMood", "bubbleFold", "bubbleQuest",
                 "bubbleThreads", "bubblePortraits", "bubbleShorthand", "bubbleParty", "bubbleClicks", "bubbleGroupNotes", "bubbleWhisperPeek",
                 "bubbleMyEmotes", "bubbleChimes", "bubbleRoleplay", "bubbleVendorQuiet", "bubbleTyping" } },
    starcutExtras = { label = "Starcut extras", desc = "Every Starcut extra at once. Off remembers which were on; On brings exactly those back.",
        keys = { "starcutBadges", "starcutThreatRing", "starcutRaceArt", "starcutFacetLight", "starcutGlowAccent", "starcutOrnaments", "starcutSpellsTalents" } },
}
ns.MERGED_ROWS, ns.MERGED_PAIRS, ns.SETTING_FAMILIES = MULTI, PAIRS, FAMILIES

local function Bool(k)
    local v = DB()[k]
    if v == nil and ns.defaults then v = ns.defaults[k] end
    return v == true
end
local function PairCode(p) return (Bool(p.a) and "T" or "F") .. (Bool(p.b) and "T" or "F") end
function ns.PairChoice(key)                       -- the name a pair row shows now
    local p = PAIRS[key]; if not p then return nil end
    local c = PairCode(p)
    if p.order then for _, o in ipairs(p.order) do if p.names[o] == p.names[c] then return o end end end
    return c
end
function ns.SetPair(key, code)
    local p = PAIRS[key]; if not (p and type(code) == "string" and #code == 2) then return false end
    local db = DB()
    db[p.a] = code:sub(1, 1) == "T"
    db[p.b] = code:sub(2, 2) == "T"
    return true
end
function ns.FamilyOn(key)
    local f = FAMILIES[key]; if not f then return nil end
    for _, k in ipairs(f.keys) do if Bool(k) then return true end end
    return false
end
function ns.SetFamily(key, on)
    local f = FAMILIES[key]; if not f then return false end
    local db = DB()
    db.familyHold = type(db.familyHold) == "table" and db.familyHold or {}
    if on then
        local held = db.familyHold[key]
        for _, k in ipairs(f.keys) do
            if type(held) == "table" then db[k] = held[k] == true
            elseif ns.defaults then db[k] = ns.defaults[k] == true end
        end
        db.familyHold[key] = nil
    else
        local held = {}
        for _, k in ipairs(f.keys) do held[k] = Bool(k); db[k] = false end
        db.familyHold[key] = held
    end
    return true
end

local function After()                            -- what a change needs, as a switch row does it
    if ns.ApplyInstant then pcall(ns.ApplyInstant, ns) end
end
for key, m in pairs(MULTI) do
    R[key] = { kind = "multi", label = m.label, desc = m.desc, options = m.options, apply = After }
end
for key, p in pairs(PAIRS) do
    local order = p.order or { "FF", "TF", "FT", "TT" }
    R[key] = { kind = "cycle", label = p.label, choices = order, names = p.names,
               get = function() return ns.PairChoice(key) end, set = function(v) ns.SetPair(key, v) end, apply = After }
end
for key, f in pairs(FAMILIES) do
    R[key] = { kind = "cycle", label = f.label, desc = f.desc, choices = { "ON", "OFF" }, names = { ON = "On", OFF = "Off" },
               get = function() return ns.FamilyOn(key) and "ON" or "OFF" end, set = function(v) ns.SetFamily(key, v == "ON") end, apply = After }
end

-- the members leave the settings pages; the merged row takes the first one's place (and its nesting)
local members = {}
for key, m in pairs(MULTI) do for _, o in ipairs(m.options) do members[o[1]] = key end end
for key, p in pairs(PAIRS) do members[p.a] = key; members[p.b] = key end
local RETIRED = { tweakPlateStack = true }       -- (nameplate stacking by place took over in 16.0)
local nest = ns.settingsNest or {}
for _, cat in ipairs(ns.settingsCategories) do
    for _, sec in ipairs(cat.sections or {}) do
        if type(sec.rows) == "table" then
            local out, placed, fold = {}, {}, nil
            for i, name in ipairs(sec.rows) do
                local into = members[name]
                if RETIRED[name] then
                    -- left out
                elseif into then
                    if not placed[into] then
                        placed[into] = true
                        out[#out + 1] = into
                        if nest[name] and not nest[into] then nest[into] = nest[name] end
                    end
                else
                    out[#out + 1] = name
                end
                if sec.foldAt and i == sec.foldAt then fold = #out end     -- (the "More..." fold stays after the same rows)
            end
            sec.rows = out
            if sec.foldAt then sec.foldAt = (fold and fold > 0 and fold < #out) and fold or nil end
        end
    end
end
-- a pair whose first switch sat on no page still shows where its second did (handled above); the families go first in their pages
local function AddFirst(title, key)
    for _, cat in ipairs(ns.settingsCategories) do
        for _, sec in ipairs(cat.sections or {}) do
            if sec.title == title and type(sec.rows) == "table" then
                table.insert(sec.rows, 1, key)
                if sec.foldAt then sec.foldAt = sec.foldAt + 1 end       -- (the same rows stay above "More...")
                return true
            end
        end
    end
end
ns.MERGED_MEMBERS = members
-- a merged switch still has its place: the section of the row that holds it
local SectionOfRow = ns.SectionOfRow
if SectionOfRow then
    function ns:SectionOfRow(name)
        return SectionOfRow(self, name) or (members[name] and SectionOfRow(self, members[name])) or nil
    end
end
AddFirst("Chat bubbles", "bubbleExtras")
AddFirst("Starcut", "starcutExtras")
