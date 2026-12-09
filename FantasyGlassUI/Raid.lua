local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- 11.7: am I ready for the raid, boss notes, and a death recap.
------------------------------------------------------------------------------------------

------------------------------------------------------------------------------------------
-- Am I ready? (/fgui ready me): one panel with what you would want before a raid. Food, a flask or
-- elixir, something on your weapon, your gear's repair, your class's reagents, bag space, and
-- which talent set and gear set you are in. Out of fights only: the game hides buffs in them.
------------------------------------------------------------------------------------------
ns.CLASS_REAGENTS = {
    PRIEST = { 17028, 17029 },          -- Holy Candle, Sacred Candle
    MAGE = { 17020, 17031, 17032 },     -- Arcane Powder, Rune of Teleportation, Rune of Portals
    DRUID = { 17026, 17034, 17035, 17036, 17037, 17038 },   -- Wild Thornroot, seeds for Rebirth
    PALADIN = { 21177, 17033 },         -- Symbol of Kings, Symbol of Divinity
    SHAMAN = { 17030 },                 -- Ankh
    WARLOCK = { 6265 },                 -- Soul Shard
    ROGUE = { 5140, 5530 },             -- Flash Powder, Blinding Powder
}
local DIM = "|cff9aa4b4"    -- (good and bad use ns:SignalHex, so the color-blind setting counts)
local function ItemName(id)
    local n = ns.GetItemInfo and ns:GetItemInfo(id)
    return (type(n) == "string" and not Secret(n)) and n or (ns:Tr("Item") .. " " .. id)
end
local function Count(id)
    local fn = C_Item.GetItemCount
    if type(fn) ~= "function" then return nil end
    local ok, n = pcall(fn, id)
    return (ok and type(n) == "number" and not Secret(n)) and n or nil
end
local function FreeSlots()
    local C = C_Container
    if not (C and C.GetContainerNumFreeSlots) then return nil end
    local free = 0
    for bag = 0, 4 do local ok, f = pcall(C.GetContainerNumFreeSlots, bag); if ok and type(f) == "number" and not Secret(f) then free = free + f end end
    return free
end
local function MyBuffNames()
    local names = {}
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return nil end
    for i = 1, 40 do
        local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
        if not ok or type(a) ~= "table" then break end
        if Secret(a.name) then return nil end
        if type(a.name) == "string" then names[#names + 1] = a.name end
    end
    return names
end
local function HasWord(names, words)
    for _, n in ipairs(names) do
        local low = n:lower()
        for _, w in ipairs(words) do if low:find(w:lower(), 1, true) then return true end end
    end
    return false
end
-- The checks, from what is known: facts = { buffs, weapon, durability, reagents = { {id, n} }, free,
-- talentSet, talentName, gearSet }. Returns { { label, ok, text } }.
function ns.ReadyMeLines(f)
    local out = {}
    local function add(label, ok, text) out[#out + 1] = { label = label, ok = ok, text = text } end
    if f.buffs then
        add("Food", HasWord(f.buffs, ns.READY_WORDS.food), nil)
        add("Flask or elixir", HasWord(f.buffs, ns.READY_WORDS.flask), nil)
    else
        add("Food", nil, "could not be read"); add("Flask or elixir", nil, "could not be read")
    end
    if f.weapon ~= nil then add("Weapon oil, stone or imbue", f.weapon and true or false, nil) end
    if type(f.durability) == "number" then add("Repair", f.durability >= 50, format("%d%%", math.floor(f.durability + 0.5))) end
    for _, r in ipairs(f.reagents or {}) do add(r.name, (r.n or 0) > 0, tostring(r.n or 0)) end
    if type(f.free) == "number" then add("Bag space", f.free >= 5, format(ns:Tr("%d free"), f.free)) end
    if f.talentSet then add("Talent set", true, tostring(f.talentSet) .. (f.talentName and ("  " .. f.talentName) or "")) end
    if f.gearSet ~= nil then add("Gear set", f.gearSet and true or nil, f.gearSet or ns:Tr("none fully on")) end
    if type(f.consumables) == "table" then add("Raid consumables", f.consumables.short == 0, f.consumables.text) end     -- (15.0) /fgui raidcons
    return out
end
function ns:ReadyMeFacts()
    local _, class = UnitClass("player")
    local f = { buffs = MyBuffNames(), reagents = {} }
    local ok, mh = pcall(ns.WeaponEnchantInfo)
    if ok and not Secret(mh) then f.weapon = mh and true or false end
    if ns.LowestDurability then local ok, d = pcall(ns.LowestDurability, ns); if ok then f.durability = d end end
    for _, id in ipairs(ns.CLASS_REAGENTS[class] or {}) do
        local n = Count(id)
        if n and n > 0 then f.reagents[#f.reagents + 1] = { id = id, name = ItemName(id), n = n } end
    end
    if #f.reagents == 0 and ns.CLASS_REAGENTS[class] then      -- none of them at all: say so for the first
        local id = ns.CLASS_REAGENTS[class][1]
        f.reagents[1] = { id = id, name = ItemName(id), n = 0 }
    end
    f.free = FreeSlots()
    if ns.TalentSet then f.talentSet = ns:TalentSet() end
    if ns.EquipmentSets then
        f.gearSet = false
        local ok, sets = pcall(ns.EquipmentSets, ns)
        for _, s in ipairs(ok and sets or {}) do if s.worn then f.gearSet = s.name end end
    end
    if ns.RaidCons15Short then local okC, c = pcall(ns.RaidCons15Short); if okC then f.consumables = c end end     -- (15.0)
    return f
end
function ns:ReadyMe()
    if ns.Yes(InCombatLockdown and InCombatLockdown()) then ns:Print("Not during a fight: the game hides buffs from add-ons until it is over."); return false end
    local lines, short = {}, 0
    for _, l in ipairs(ns.ReadyMeLines(ns:ReadyMeFacts())) do
        local right
        if l.ok == true then right = ns:SignalHex("good") .. (l.text or ns:Tr("yes")) .. "|r"
        elseif l.ok == false then right = ns:SignalHex("bad") .. (l.text or ns:Tr("missing")) .. "|r"; short = short + 1
        else right = DIM .. ns:Tr(l.text or "?") .. "|r" end
        lines[#lines + 1] = { left = ns:Tr(l.label), right = right }
    end
    ns:ShowList("ReadyMe", short == 0 and "Ready for the raid" or "Not quite ready", lines,
        "Food, flask, weapon, repairs, reagents, bag space, talents, gear and your raid consumables (/fgui raidcons). Again before the pull to check.", 380, math.min(420, 80 + #lines * 18))
    return short
end

------------------------------------------------------------------------------------------
-- Boss notes: a note of your own for each boss (a tactic, who soaks, when to use a cooldown).
-- It opens when you target that boss, when the fight starts, or when a pull timer starts with
-- it targeted. The group's leader (or an assistant) can send theirs to everyone in the group who
-- has the add-on; a note sent to you is kept beside your own, never over it.
--   /fgui bossnote               your target's note, to read or write
--   /fgui bossnote <boss>        that boss's note
--   /fgui bossnote send          send your target's note to the group
--   /fgui bossnote list          every boss with a note
------------------------------------------------------------------------------------------
local function NoteStore()
    if type(ns.root) ~= "table" then return {}, {} end
    ns.root.bossNotes = type(ns.root.bossNotes) == "table" and ns.root.bossNotes or {}
    ns.root.bossNotesSent = type(ns.root.bossNotesSent) == "table" and ns.root.bossNotesSent or {}
    return ns.root.bossNotes, ns.root.bossNotesSent
end
function ns.BossKey(name)
    if type(name) ~= "string" or Secret(name) then return nil end
    local k = ns.Trim(name):lower()
    return k ~= "" and k or nil
end
function ns:BossNote(name)
    local mine, sent = NoteStore()
    local key = ns.BossKey(name)
    if not key then return nil end
    return mine[key], sent[key]
end
function ns:SetBossNote(name, text)
    local mine = NoteStore()
    local key = ns.BossKey(name)
    if not key then return false end
    text = type(text) == "string" and ns.Trim(text) or ""
    mine[key] = (text ~= "") and { name = ns.Trim(name), text = text, t = time and time() or 0 } or nil
    return true
end
-- Is the target a boss? Its name, or nil.
function ns.TargetBoss()
    if not ns.Yes(UnitExists("target")) or ns.Yes(UnitIsPlayer("target")) then return nil end
    local isBoss = false
    local okC, c = pcall(UnitClassification, "target")
    if okC and not Secret(c) and c == "worldboss" then isBoss = true end
    local okL, lvl = pcall(UnitLevel, "target")
    if okL and type(lvl) == "number" and not Secret(lvl) and lvl == -1 then isBoss = true end
    for i = 1, 5 do if ns.Yes(UnitIsUnit and UnitIsUnit("target", "boss" .. i)) then isBoss = true end end
    if not isBoss then return nil end
    local okN, name = pcall(UnitName, "target")
    return (okN and type(name) == "string" and not Secret(name)) and name or nil
end

-- Boss guide (11.17): the boss's abilities from the game's dungeon journal, one line each, shown
-- under your note when you target or pull it. Only where the game has a journal; the journal is not
-- touched while you have it open yourself.
local guideCache = {}
local function SectionInfo(id)
    if C_EncounterJournal and C_EncounterJournal.GetSectionInfo then
        local ok, info = pcall(C_EncounterJournal.GetSectionInfo, id)
        if ok and type(info) == "table" then return info end
    end
end
-- Short: the first sentence of a description, without its color codes, at most `max` letters.
function ns.GuideShort(text, max)
    if type(text) ~= "string" or Secret(text) then return "" end
    local t = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("%$bullet;?", ""):gsub("%s+", " ")
    t = ns.Trim(t)
    local first = t:match("^(.-[%.!])%s") or t
    max = max or 90
    if #first > max then first = first:sub(1, max - 3):gsub("%s+%S*$", "") .. "..." end
    return first
end
-- The abilities of a boss by name: { { icon, title, text } } (at most 8), or nil.
function ns.BossGuide(name)
    if type(name) ~= "string" or Secret(name) or ns.db.bossGuide == false then return nil end
    if guideCache[name] ~= nil then return guideCache[name] or nil end
    if type(EJ_GetInstanceByIndex) ~= "function" or type(EJ_GetEncounterInfoByIndex) ~= "function" or type(EJ_SelectInstance) ~= "function" then return nil end
    local root
    pcall(function()
        if EJ_SelectTier and EJ_GetCurrentTier then EJ_SelectTier(EJ_GetCurrentTier()) end
        for _, raid in ipairs({ false, true }) do
            for i = 1, 60 do
                local id = EJ_GetInstanceByIndex(i, raid)
                if not id then break end
                for j = 1, 30 do
                    local bossName, _, _, rootSection = EJ_GetEncounterInfoByIndex(j, id)
                    if not bossName then break end
                    if bossName == name then root = rootSection; return end
                end
            end
        end
    end)
    local out = {}
    local function Walk(id, depth)
        local guard = 0
        while id and id > 0 and #out < 8 and guard < 40 do
            guard = guard + 1
            local info = SectionInfo(id)
            if not info then return end
            if not info.filteredByDifficulty then
                local icon = info.abilityIcon
                if type(icon) == "number" and icon > 0 or type(icon) == "string" and icon ~= "" then
                    out[#out + 1] = { icon = icon, title = info.title, text = ns.GuideShort(info.description) }
                end
                if depth < 4 and info.firstChildSectionID then Walk(info.firstChildSectionID, depth + 1) end
            end
            id = info.siblingSectionID
        end
    end
    if root then pcall(Walk, root, 0) end
    guideCache[name] = #out > 0 and out or false
    return #out > 0 and out or nil
end

local panel, editor
local function Panel()
    if panel then return panel end
    panel = CreateFrame("Frame", "FantasyGlassUIBossNote", UIParent, ns.template)
    panel:SetSize(320, 120)
    panel:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -260, -220)
    panel:SetBackdrop(ns.BACKDROP)
    ns:Paint(panel, "SetBackdropColor", "window", 0.94)
    ns:Paint(panel, "SetBackdropBorderColor", "@accent", 1)
    ns:Dress(panel, true)
    panel.title = ns:NewText(panel, 13, "LEFT", true)
    panel.title:SetPoint("TOPLEFT", 10, -8)
    ns:Paint(panel.title, "SetTextColor", "@accent")
    panel.text = ns:NewText(panel, 12, "LEFT")
    panel.text:SetPoint("TOPLEFT", 10, -28)
    panel.text:SetWidth(300)
    if panel.text.SetJustifyV then panel.text:SetJustifyV("TOP") end
    local close = ns:CreateButton(panel, "X", 20, 18, function() panel:Hide() end)
    close:SetPoint("TOPRIGHT", -6, -6)
    local edit = ns:SizeToLabel(ns:CreateButton(panel, "Edit", 200, 18, function() ns:EditBossNote(panel.boss) end), 50)
    ns:ButtonTip(edit, "Change this boss's note. It shows again each time you fight the boss.")
    edit:SetPoint("RIGHT", close, "LEFT", -4, 0)
    panel:Hide()
    if type(UISpecialFrames) == "table" then ns.GameInsert(UISpecialFrames, "UISpecialFrames", "FantasyGlassUIBossNote") end      -- (Escape puts it away)
    local entry = ns:RegisterMovable(panel, "bossNote", "Boss note")
    if type(entry) == "table" then entry.offPage = true end
    return panel
end
function ns:ShowBossNote(name, quietIfNone)
    local mine, sent = ns:BossNote(name)
    local guide = ns.BossGuide(name)
    if not mine and not sent and not (guide and quietIfNone) then
        if not quietIfNone then ns:Print("No note for %s yet: |cffffff00/fgui bossnote|r with it targeted writes one.", tostring(name)) end
        return false
    end
    local p = Panel()
    p.boss = name
    p.title:SetText((mine and mine.name) or (sent and sent.name) or tostring(name))
    local parts = {}
    if mine then parts[#parts + 1] = mine.text end
    if sent then parts[#parts + 1] = "|cff9aa4b4" .. format(ns:Tr("From %s:"), tostring(sent.from)) .. "|r " .. sent.text end
    if guide then
        local g = { ns:AccentHex() .. ns:Tr("From the journal:") .. "|r" }
        for _, a in ipairs(guide) do
            g[#g + 1] = "|T" .. tostring(a.icon) .. ":14:14:0:0:64:64:5:59:5:59|t |cffffd100" .. tostring(a.title) .. "|r" .. ((a.text ~= "") and (" - " .. a.text) or "")
        end
        parts[#parts + 1] = table.concat(g, "\n")
    end
    p.text:SetText(table.concat(parts, "\n\n"))
    local h = p.text.GetStringHeight and p.text:GetStringHeight()
    p:SetHeight(math.max(60, math.min(400, ((type(h) == "number" and not Secret(h)) and h or 60) + 40)))
    p:Show()
    return true
end
function ns:EditBossNote(name)
    if type(name) ~= "string" or name == "" then ns:Print("Target the boss first, or type its name: /fgui bossnote Ragnaros"); return false end
    if not editor then
        local w = CreateFrame("Frame", "FantasyGlassUIBossNoteEditor", UIParent, ns.template)
        w:SetSize(420, 260)
        w:SetPoint("CENTER")
        w:SetFrameStrata("DIALOG")
        w:SetBackdrop(ns.BACKDROP)
        ns:Paint(w, "SetBackdropColor", "window", 0.97)
        ns:Paint(w, "SetBackdropBorderColor", "@border", 1)
        ns:Dress(w)
        w:EnableMouse(true); w:SetMovable(true); if w.SetClampedToScreen then w:SetClampedToScreen(true) end; w:RegisterForDrag("LeftButton")
        w:SetScript("OnDragStart", function(self) self:StartMoving() end)
        if ns.SnapWindow then ns:SnapWindow(w) end      -- (14.5, idea 202: snaps to the add-on's other windows)
        ns:KeepPlace(w, "BossNoteEdit")
        if type(UISpecialFrames) == "table" then ns.GameInsert(UISpecialFrames, "UISpecialFrames", "FantasyGlassUIBossNoteEditor") end
        w.title = ns:NewText(w, 14, "LEFT", true)
        w.title:SetPoint("TOPLEFT", 14, -12)
        ns:Paint(w.title, "SetTextColor", "@accent")
        local close = ns:CreateButton(w, "X", 22, 20, function() w:Hide() end)
        close:SetPoint("TOPRIGHT", -8, -8)
        local scroll = CreateFrame("ScrollFrame", "FantasyGlassUIBossNoteScroll", w, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 14, -40)
        scroll:SetPoint("BOTTOMRIGHT", -32, 44)
        local box = CreateFrame("EditBox", nil, scroll)
        box:SetMultiLine(true)
        box:SetAutoFocus(false)
        box:SetWidth(360)
        box:SetMaxLetters(1000)
        if box.SetFontObject and _G.ChatFontNormal then box:SetFontObject(_G.ChatFontNormal) end
        box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        scroll:SetScrollChild(box)
        w.box = box
        -- the writing area looks like the add-on's other text boxes, and a click anywhere in it puts the
        -- cursor in the note (an empty note is only one line tall, so it would be hard to hit)
        local field = CreateFrame("Frame", nil, w, ns.template)
        field:SetPoint("TOPLEFT", scroll, "TOPLEFT", -4, 4)
        field:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", 4, -4)
        field:SetFrameLevel(math.max(0, (scroll:GetFrameLevel() or 1) - 1))
        if field.SetBackdrop then
            field:SetBackdrop(ns.BACKDROP)
            ns:Paint(field, "SetBackdropColor", "field", 1)
            ns:Paint(field, "SetBackdropBorderColor", "@border", 1)
        end
        box:SetHeight(180)
        scroll:EnableMouse(true)
        scroll:SetScript("OnMouseDown", function() box:SetFocus() end)
        local save = ns:CreateButton(w, "Save", 80, 22, function()
            ns:SetBossNote(w.boss, box:GetText())
            ns:Print("Note for %s saved.", tostring(w.boss))
            w:Hide()
        end)
        save:SetPoint("BOTTOMLEFT", 14, 12)
        local send = ns:CreateButton(w, "Send to my group", 140, 22, function()
            ns:SetBossNote(w.boss, box:GetText())
            ns:SendBossNote(w.boss)
        end)
        send:SetPoint("LEFT", save, "RIGHT", 8, 0)
        ns:ButtonTip(send, "Everyone in your group with Fantasy Glass UI gets this note for the boss, and sees it when the fight starts.")
        editor = w
    end
    local mine = ns:BossNote(name)
    editor.boss = name
    editor.title:SetText(format(ns:Tr("Note for %s"), name))
    editor.box:SetText(mine and mine.text or "")
    editor:Show()
    editor.box:SetFocus()                                    -- (ready to type)
    return editor
end
function ns:SendBossNote(name)
    local mine = ns:BossNote(name)
    if not mine then ns:Print("No note for %s to send.", tostring(name)); return false end
    local ch = ns.GroupChannel and ns.GroupChannel()
    if not ch then ns:Print("You are not in a group."); return false end
    local lead = ns.Yes(UnitIsGroupLeader and UnitIsGroupLeader("player")) or ns.Yes(UnitIsGroupAssistant and UnitIsGroupAssistant("player"))
    if not lead then ns:Print("Only the group's leader or an assistant can send boss notes."); return false end
    local whole = (mine.name .. "\n" .. mine.text):gsub("\n", "~n~")     -- (no line breaks in an add-on message)
    local parts = ns.ShareChunks(whole)
    local id = format("%x", math.random(4096, 65535))
    for i, piece in ipairs(parts) do
        ns:After((i - 1) * 0.15, function() ns.GroupSend(format("BN:%s:%d:%d:%s", id, i, #parts, piece), ch) end)
    end
    ns:Print("Sending your note for %s to the group.", mine.name)
    return #parts
end
-- (14.5) A note from someone else is words only: every "|" is written out as itself, so it cannot carry a link,
-- a picture, a color or anything else the game would draw from an escape code; control characters other than the
-- line break go, and it is cut to the length a note of your own can have (1000 letters; 60 for a name).
function ns.BossNoteSafe(text, max)
    if type(text) ~= "string" or Secret(text) then return nil end
    text = text:gsub("[%z\1-\9\11-\31\127]", ""):sub(1, max or 1000)
    return (text:gsub("|", "||"))
end
-- A note from the group's leader, put back together: kept beside yours.
function ns:ReceiveBossNote(from, whole)
    if type(whole) ~= "string" or Secret(whole) then return false end
    whole = whole:gsub("~n~", "\n")
    local name, text = whole:match("^([^\n]+)\n(.*)$")
    name, text = ns.BossNoteSafe(name, 60), ns.BossNoteSafe(text)
    from = ns.BossNoteSafe(type(from) == "string" and from or "?", 60) or "?"
    local key = ns.BossKey(name)
    if not key or not text or text == "" then return false end
    local _, sent = NoteStore()
    sent[key] = { name = name, text = text, from = from, t = time and time() or 0 }
    ns:Print("%s sent the group a note for %s.", tostring(from), name)
    return true
end
function ns:BossNoteCommand(text)
    text = ns.Trim(text or "")
    local low = text:lower()
    if low == "list" then
        local mine, sent = NoteStore()
        local lines = {}
        local seen = {}
        local armed                                          -- (right-click twice to delete: a note can't be brought back)
        local function Click(n, store, key)
            return function(button)
                if button == "RightButton" then
                    if armed == key then
                        store[key] = nil; armed = nil
                        ns:Print("Note for %s deleted.", n.name)
                        ns:BossNoteCommand("list")
                    else
                        armed = key
                        ns:Print("Right-click %s again to delete its note.", n.name)
                    end
                else
                    ns:ShowBossNote(n.name)
                end
            end
        end
        for key, n in pairs(mine) do seen[key] = true; lines[#lines + 1] = { left = n.name, right = DIM .. ns:Tr("yours") .. "|r", click = Click(n, mine, key) } end
        for key, n in pairs(sent) do if not seen[key] then lines[#lines + 1] = { left = n.name, right = DIM .. format(ns:Tr("from %s"), tostring(n.from)) .. "|r", click = Click(n, sent, key) } end end
        table.sort(lines, function(a, b) return a.left < b.left end)
        if #lines == 0 then lines[1] = { left = ns:Tr("No boss notes yet. Target a boss and type /fgui bossnote.") } end
        ns:ShowList("BossNotes", "Boss notes", lines, "Click one to read it. Right-click twice to delete it.", 360, math.min(420, 80 + #lines * 18))
        return #lines
    end
    local boss = ns.TargetBoss() or (ns.Yes(UnitExists("target")) and select(2, pcall(UnitName, "target"))) or nil
    if type(boss) ~= "string" or Secret(boss) then boss = nil end
    if low == "send" then return ns:SendBossNote(boss) end
    local name = (text ~= "") and text or boss
    if not name then ns:Print("Target the boss first, or type its name: /fgui bossnote Ragnaros"); return false end
    if not ns:ShowBossNote(name, true) then ns:EditBossNote(name) end
    return name
end
ns:NewModule("bossNotes", function()
    local incoming = {}
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "ENCOUNTER_START", "ENCOUNTER_END", "CHAT_MSG_ADDON" }) do pcall(ev.RegisterEvent, ev, e) end
    local shownFor
    ev:SetScript("OnEvent", ns:Guard("Boss notes", function(_, event, a, b, c, d)
        if event == "PLAYER_TARGET_CHANGED" then
            local boss = ns.TargetBoss()
            if boss and boss ~= shownFor then shownFor = boss; ns:ShowBossNote(boss, true) end
        elseif event == "ENCOUNTER_START" then
            if type(b) == "string" and not Secret(b) then ns:ShowBossNote(b, true) end
        elseif event == "ENCOUNTER_END" then                   -- the fight is over: the note has done its job
            shownFor = nil
            if panel and panel.Hide then panel:Hide() end
        elseif event == "CHAT_MSG_ADDON" then
            if Secret(a) or Secret(b) or Secret(d) or a ~= "FGUI" or type(b) ~= "string" then return end
            local id, i, n, piece = b:match("^BN:(%w+):(%d+):(%d+):(.*)$")
            if not id then return end
            local from = ns.GroupShortName and ns.GroupShortName(d) or d
            if from == UnitName("player") then return end
            i, n = tonumber(i), tonumber(n)
            local now = GetTime()
            for oldId, old in pairs(incoming) do                -- (a note that never finished arriving is let go)
                if now - (old.at or now) > 60 then incoming[oldId] = nil end
            end
            local t = incoming[id] or { parts = {}, got = 0, n = n, at = now }
            if not t.parts[i] then t.parts[i] = piece; t.got = t.got + 1 end
            incoming[id] = t
            if t.got >= t.n then incoming[id] = nil; ns:ReceiveBossNote(from, table.concat(t.parts)) end
        end
    end))
    ns.bossNoteTest = { Panel = Panel }
end)

------------------------------------------------------------------------------------------
-- Death recap: the last hits and heals you took before you died, from what the game tells your
-- own frame (no combat log is needed). Amounts the game hides during a fight are shown as the
-- game gives them. "You died" in chat says to type /fgui death; /fgui death shows it again.
------------------------------------------------------------------------------------------
local KEEP = 20
local recap = { list = {}, last = nil, long = {} }
ns.DEATH_REPLAY = { keep = 160, within = 60 }                  -- (15.0) a minute of the same, for /fgui death replay
-- The longer list: the same notes, kept to DEATH_REPLAY.keep.
function ns.DeathReplayNote(list, action, flag, amount, now, school)
    local short = {}
    if not ns.DeathRecapNote(short, action, flag, amount, now, school) then return false end
    list[#list + 1] = short[1]
    while #list > ns.DEATH_REPLAY.keep do table.remove(list, 1) end
    return true
end
ns.deathRecap = recap
local KINDS = { WOUND = "Hit", HEAL = "Heal", DODGE = "Dodged", PARRY = "Parried", MISS = "Missed", BLOCK = "Blocked",
    RESIST = "Resisted", IMMUNE = "Immune", ABSORB = "Absorbed", ENERGIZE = nil }
-- the kind of damage (the game's own words where it has them)
local SCHOOLS = { [1] = { "STRING_SCHOOL_PHYSICAL", "Physical" }, [2] = { "STRING_SCHOOL_HOLY", "Holy" }, [4] = { "STRING_SCHOOL_FIRE", "Fire" },
    [8] = { "STRING_SCHOOL_NATURE", "Nature" }, [16] = { "STRING_SCHOOL_FROST", "Frost" }, [32] = { "STRING_SCHOOL_SHADOW", "Shadow" },
    [64] = { "STRING_SCHOOL_ARCANE", "Arcane" } }
function ns.DamageSchool(mask)
    if type(mask) ~= "number" or Secret(mask) then return nil end
    local s = SCHOOLS[mask]
    if not s then return nil end
    local word = _G[s[1]]
    return (type(word) == "string" and word ~= "") and word or s[2]
end
function ns.DeathRecapNote(list, action, flag, amount, now, school)
    if Secret(action) then action = "WOUND" end
    local kind = KINDS[action]
    if not kind then return false end
    local crit = not Secret(flag) and flag == "CRITICAL"
    list[#list + 1] = { kind = kind, crit = crit, amount = amount, t = now, school = (kind == "Hit") and ns.DamageSchool(school) or nil }
    while #list > KEEP do table.remove(list, 1) end
    return true
end
-- The lines for the window: the last ones before `deathAt`, newest last.
function ns.DeathRecapLines(list, deathAt, within)
    within = within or 12
    local out = {}
    for _, e in ipairs(list) do
        if e.t <= deathAt + 0.5 and e.t >= deathAt - within then out[#out + 1] = e end
    end
    return out
end
-- (14.5) The last five hits with who or what dealt them, from the game's own death recap (C_DeathRecap), where the
-- client keeps one. Newest first. A name, spell or amount the game hides is shown as it is or left out, never tested.
-- events: the game's list; each { timestamp, sourceName, spellName, spellId, amount, school, critical, event }.
ns.RECAP_HITS = 5
function ns.DeathRecapHits(events, keep)
    keep = keep or ns.RECAP_HITS
    local list = {}
    local ordered = true
    for _, e in ipairs(type(events) == "table" and events or {}) do
        if type(e) == "table" and (Secret(e.amount) or type(e.amount) == "number") then
            if Secret(e.timestamp) or type(e.timestamp) ~= "number" then ordered = false end
            list[#list + 1] = e
        end
    end
    if ordered then table.sort(list, function(a, b) return a.timestamp > b.timestamp end) end      -- (newest first)
    local newest = list[1] and (not Secret(list[1].timestamp)) and tonumber(list[1].timestamp) or nil
    local out = {}
    for i = 1, math.min(keep, #list) do
        local e = list[i]
        local source = (type(e.sourceName) == "string" and not Secret(e.sourceName) and e.sourceName ~= "") and e.sourceName or nil
        local spell = (type(e.spellName) == "string" and not Secret(e.spellName) and e.spellName ~= "") and e.spellName or nil
        if not spell and not Secret(e.event) and type(e.event) == "string" and e.event:find("^SWING") then spell = (type(_G.MELEE) == "string" and _G.MELEE) or "Melee" end
        local ago = (newest and not Secret(e.timestamp) and type(e.timestamp) == "number") and math.max(0, newest - e.timestamp) or nil
        out[#out + 1] = { source = source, spell = spell, amount = e.amount, ago = ago, crit = ns.Is(e.critical, true),
                          school = ns.DamageSchool(e.school), spellId = (not Secret(e.spellId) and type(e.spellId) == "number") and e.spellId or nil,
                          hp = (not Secret(e.currentHP) and type(e.currentHP) == "number") and e.currentHP or nil }     -- (15.0: health after it)
    end
    return out
end
-- The game's recap of your last death, or nil where the client keeps none. (15.0: `keep` hits, five unless asked)
function ns.DeathRecapFromGame(keep)
    local R = C_DeathRecap
    if type(R) ~= "table" or type(R.GetRecapEvents) ~= "function" then return nil end
    if type(R.HasRecapEvents) == "function" then
        local ok, has = pcall(R.HasRecapEvents)
        if ok and not Secret(has) and has == false then return nil end
    end
    local ok, events = pcall(R.GetRecapEvents)
    if not ok or type(events) ~= "table" then return nil end
    local hits = ns.DeathRecapHits(events, keep)
    return #hits > 0 and hits or nil
end
local function HitLines(hits)
    local lines = { { left = ns:AccentHex() .. format(ns:TrN(#hits, "The last hit, with what dealt it", "The last %d hits, with what dealt them"), #hits) .. "|r" } }
    for i, h in ipairs(hits) do
        local what = h.spell or ns:Tr("Hit")
        if h.source then what = format(ns:Tr("%s from %s"), what, h.source) end
        local when = h.ago and (DIM .. format("-%.1fs", h.ago) .. "|r  ") or ""
        local tag = (i == 1) and ("  |cffffd100" .. ns:Tr("killing blow") .. "|r") or ""
        local line = { left = when .. what .. (h.school and (" (" .. h.school .. ")") or "") .. (h.crit and (" |cffffd100" .. ns:Tr("critical") .. "|r") or "") .. tag,
                       color = { 1, 0.8, 0.75 } }
        if Secret(h.amount) then line.secretRight, line.hasSecret = h.amount, true
        elseif type(h.amount) == "number" and h.amount > 0 then
            line.right = (type(BreakUpLargeNumbers) == "function" and BreakUpLargeNumbers(h.amount)) or tostring(h.amount)
        end
        lines[#lines + 1] = line
    end
    lines[#lines + 1] = { left = " " }
    return lines
end
function ns:ShowDeathRecap()
    local d = recap.last
    if not d then ns:Print("Nothing to show yet: you have not died this session."); return false end
    local lines = {}
    if type(d.hits) == "table" and #d.hits > 0 then for _, l in ipairs(HitLines(d.hits)) do lines[#lines + 1] = l end end
    local top = #lines + 1                                            -- (where your own frame's list begins)
    for _, e in ipairs(d.events) do
        local when = format("-%.1fs", math.max(0, d.at - e.t))
        local label = DIM .. when .. "|r  " .. ns:Tr(e.kind) .. (e.school and (" (" .. e.school .. ")") or "") .. (e.crit and (" |cffffd100" .. ns:Tr("critical") .. "|r") or "")
        local line = { left = label, color = (e.kind == "Heal") and { 0.4, 1, 0.5 } or { 1, 0.8, 0.75 } }
        if Secret(e.amount) then line.secretRight, line.hasSecret = e.amount, true
        elseif type(e.amount) == "number" and e.amount > 0 then
            line.right = (type(BreakUpLargeNumbers) == "function" and BreakUpLargeNumbers(e.amount)) or tostring(e.amount)     -- (12,345)
        end
        lines[#lines + 1] = line
    end
    if #d.events == 0 then
        if top == 1 then lines[#lines + 1] = { left = ns:Tr("Nothing hit you in the last few seconds.") } end
    else
        local taken, first = 0, nil                                  -- (on top: what it all came to; hidden amounts are left out)
        for _, e in ipairs(d.events) do
            if e.kind == "Hit" and not Secret(e.amount) and type(e.amount) == "number" then taken = taken + e.amount; first = first or e.t end
        end
        if taken > 0 then
            local n = (type(BreakUpLargeNumbers) == "function" and BreakUpLargeNumbers(taken)) or tostring(taken)
            table.insert(lines, top, { left = ns:AccentHex() .. format(ns:Tr("Damage taken in the last %.1f seconds"), math.max(0, d.at - first)) .. "|r", right = n })
        end
    end
    -- (14.5 polish) one size: a list window keeps the size it was first made with, so a width for sources (or a height
    -- from a short first recap) set later never took; wide enough for the sources, and the list scrolls when longer
    ns:ShowList("DeathRecap", "What happened", lines, "Your last moments, oldest first.", 420, 380)
    return #d.events
end
ns:NewModule("deathRecap", function()
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_COMBAT", "player")
    pcall(ev.RegisterEvent, ev, "PLAYER_DEAD")
    ev:SetScript("OnEvent", ns:Guard("Death recap", function(_, event, _, action, flag, amount, school)
        if event == "UNIT_COMBAT" then
            ns.DeathRecapNote(recap.list, action, flag, amount, GetTime(), school)
            ns.DeathReplayNote(recap.long, action, flag, amount, GetTime(), school)     -- (15.0)
        else
            local now = GetTime()
            recap.last = { at = now, events = ns.DeathRecapLines(recap.list, now), replay = ns.DeathRecapLines(recap.long, now, ns.DEATH_REPLAY.within) }     -- (15.0: replay)
            recap.list, recap.long = {}, {}
            local d = recap.last
            ns:After(0.5, function()                                  -- (14.5: the game's recap, with who hit you, once it is written)
                local ok, hits = pcall(ns.DeathRecapFromGame)
                if ok and hits and recap.last == d then d.hits = hits end
                local okA, all = pcall(ns.DeathRecapFromGame, 40)          -- (15.0) all the game kept, for the replay
                if okA and all and recap.last == d then d.allHits = all end
                if C_DeathRecap and type(C_DeathRecap.GetRecapMaxHealth) == "function" then
                    local okM, m = pcall(C_DeathRecap.GetRecapMaxHealth)
                    if okM and type(m) == "number" and not Secret(m) and m > 0 then d.maxHealth = m end
                end
            end)
            ns:Print("You died. |cffffff00/fgui death|r shows what hit you.")
        end
    end))
end)

------------------------------------------------------------------------------------------
-- (14.5) Ready check in one line: when a ready check ends, one line in chat (yours only) says how it went:
-- "Ready check: all 5 ready." or "Ready check: 3 of 5 ready. Not ready: Bram. No answer: Ilsa." The answers are
-- the game's own (READY_CHECK_CONFIRM); whoever started it counts as ready. Nothing is sent to anyone.
------------------------------------------------------------------------------------------
-- entries: { { name, status = "ready" | "notready" | nil (no answer) } } -> the line
function ns.ReadySummaryLine(entries)
    local ready, notReady, none = 0, {}, {}
    for _, e in ipairs(type(entries) == "table" and entries or {}) do
        if e.status == "ready" then ready = ready + 1
        elseif e.status == "notready" then notReady[#notReady + 1] = tostring(e.name)
        else none[#none + 1] = tostring(e.name) end
    end
    local total = ready + #notReady + #none
    if total == 0 then return nil end
    if ready == total then return format(ns:Tr("Ready check: all %d ready."), total) end
    local line = format(ns:Tr("Ready check: %d of %d ready."), ready, total)
    table.sort(notReady); table.sort(none)
    if #notReady > 0 then line = line .. " " .. format(ns:Tr("Not ready: %s."), table.concat(notReady, ", ")) end
    if #none > 0 then line = line .. " " .. format(ns:Tr("No answer: %s."), table.concat(none, ", ")) end
    return line
end
local function PlainName(unit)
    local ok, name = pcall(UnitName, unit)
    if ok and type(name) == "string" and not Secret(name) and name ~= "" then return name end
    return nil
end
ns:NewModule("readySummary", function()
    local answers, running = {}, false
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "READY_CHECK", "READY_CHECK_CONFIRM", "READY_CHECK_FINISHED" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Ready check summary", function(_, event, a, b)
        if event == "READY_CHECK" then
            answers, running = {}, true
            if type(a) == "string" and not Secret(a) then answers[(a:gsub("%-.*$", ""))] = "ready" end     -- (who started it)
        elseif event == "READY_CHECK_CONFIRM" then
            if not running or type(a) ~= "string" or Secret(a) or Secret(b) then return end
            local name = PlainName(a)
            if name then answers[name] = b and "ready" or "notready" end
        elseif running then
            running = false
            if not ns.Yes(IsInGroup and IsInGroup()) then return end
            local entries = {}
            local me = PlainName("player")
            if me then entries[1] = { name = me, status = answers[me] or "ready" } end      -- (your own answer, or you asked)
            for _, m in ipairs(ns:GroupMembers()) do
                local short = m.name:gsub("%-.*$", "")
                local status = answers[short]
                if not status and m.unit and GetReadyCheckStatus then             -- (the game may still hold it)
                    local ok, s = pcall(GetReadyCheckStatus, m.unit)
                    if ok and not Secret(s) and (s == "ready" or s == "notready") then status = s end
                end
                entries[#entries + 1] = { name = short, status = (m.online and status) or (not m.online and "notready") or nil }
            end
            local line = ns.ReadySummaryLine(entries)
            if line then ns:PrintRaw(line) end
            ns.readySummaryLast = line
        end
    end))
end)

------------------------------------------------------------------------------------------
-- (14.5) Before the pull: when a pull countdown starts (yours or the leader's), outside a fight, a line in the
-- middle of the screen if you have no food buff, no flask or elixir, or nothing on your weapon. Only in a group,
-- and quiet when all is well. The same checks as /fgui ready me.
------------------------------------------------------------------------------------------
ns.PULL_CHECKS = { "Food", "Flask or elixir", "Weapon oil, stone or imbue" }
-- From /fgui ready me's checks: the labels of those missing (ok == false; one that could not be read is no news).
function ns.PullMissing(lines)
    local want, out = {}, {}
    for _, k in ipairs(ns.PULL_CHECKS) do want[k] = true end
    for _, l in ipairs(type(lines) == "table" and lines or {}) do
        if want[l.label] and l.ok == false then out[#out + 1] = l.label end
    end
    return out
end
function ns:PullCheck()
    if ns.Yes(InCombatLockdown and InCombatLockdown()) then return nil end
    local ok, facts = pcall(ns.ReadyMeFacts, ns)
    if not ok or type(facts) ~= "table" then return nil end
    local missing = ns.PullMissing(ns.ReadyMeLines(facts))
    if #missing == 0 then return missing end
    for i, w in ipairs(missing) do missing[i] = ns:Tr(w) end
    local r, g, b = ns:Signal("warn")
    ns:Flash(format(ns:Tr("Before the pull, missing: %s"), table.concat(missing, ", ")), r, g, b)
    return missing
end
ns:NewModule("pullCheck", function()
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "START_TIMER")
    ev:SetScript("OnEvent", ns:Guard("Before the pull", function(_, _, timerType)
        if not (ns.IsPullCountdown and ns.IsPullCountdown(timerType)) then return end
        if not ns.Yes(IsInGroup and IsInGroup()) then return end
        ns:PullCheck()
    end))
end)
