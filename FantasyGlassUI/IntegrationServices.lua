-- (14.0) More for the tools already here: character progression, profile compare and merge, guide
-- revisions, the group overview and your gameplay history (/fgui character, profile, data history...).
local _, ns = ...
local D, R = ns.integrationData, ns.nextRuntime
local I = {}
ns.integration = I
local A = ns.api
local function tr(s) return ns:Tr(s) end
local function say(s)
    if ns.PrintRaw then ns:PrintRaw(tr(s)) end
end
local function str(v, max)
    v = R.string(v)
    if v and #v > 0 and #v <= (max or 200) and not v:find("[%c|]") then return v end
end
local function now() return R.number(R.ask(time)) end
local function list(key, title, rows, note)
    if R.inCombat() or not ns.ShowList then return false end
    return ns:ShowList(key, title, rows, note, 580, 360)
end
local function prefs(create) return D.store("preferences", create) end
function I.captureCharacter(key, entry, force)
    if R.inCombat() or not str(key) or not R.readable(entry) or type(entry) ~= "table" then return false end
    local p = prefs(false)
    if not force and (not p or p.trackCharacters ~= true) then return false end
    local at = R.number(R.field(entry, "at")) or now()
    if not at or at < 1 then return false end
    local row = { at = at, day = math.floor(at / 86400) }
    for _, k in ipairs({ "level", "ilvl", "rested", "gold" }) do row[k] = R.number(R.field(entry, k)) end
    if not (row.level or row.ilvl or row.gold or row.rested) then return false end
    return D.append("characters", key, row, true)
end
function I.characterHistory(key) return D.history("characters", key) end
function I.characterRows(key)
    local rows = {}
    local a = I.characterHistory(key)
    for i = #a, 1, -1 do
        local r = a[i]
        if type(r) == "table" and R.number(r.at) then
            local at = R.ask(date, "%Y-%m-%d", r.at) or tostring(r.day)
            rows[#rows + 1] = {
                left = at .. "   " .. tr("Level") .. " " .. tostring(r.level or "—") .. "   " .. tr("Item level") .. " " .. tostring(r.ilvl or "—"),
                right = r.gold and (math.floor(r.gold / 10000) .. "g") or "—",
            }
        end
    end
    return rows
end
function I.showCharacters()
    if R.inCombat() then return false end
    local key = ns:CharKey()
    local e = ns:RecordCharacter()
    if e then I.captureCharacter(key, e, true) end
    local rows = I.characterRows(key)
    rows[#rows + 1] = { left = tr("Goals"), click = function() ns.toolsRegistry.openCommand("goal") end }
    rows[#rows + 1] = {
        left = tr("Reputations and currencies"),
        click = function() ns.toolsRegistry.openCommand("reps") end,
    }
    rows[#rows + 1] = { left = tr("Professions"), click = function() ns.toolsRegistry.openCommand("crafts") end }
    return list("FGCharacterHistory", "Character progression", rows, "Daily snapshots; unavailable values are not zero.")
end
local function scalar(v) return R.readable(v) and (type(v) == "boolean" or R.number(v) ~= nil or R.string(v) ~= nil) end
local function plain(v) return R.readable(v) and type(v) == "table" and getmetatable(v) == nil end
local function profile(name)
    if not str(name, 32) or not plain(ns.root) then return end
    local p = rawget(ns.root, "profiles")
    if not plain(p) then return end
    local v = rawget(p, name)
    if plain(v) then return v end
end
-- Match the creation API's trimmed name, but never treat a malformed occupied
-- slot (including false or a restricted value) as an available destination.
local function freeProfileName(name)
    if not str(name, 32) or not plain(ns.root) then return end
    name = name:match("^%s*(.-)%s*$")
    if name == "" then return end
    local p = rawget(ns.root, "profiles")
    if not plain(p) then return end
    local existing = rawget(p, name)
    if R.readable(existing) and existing == nil then return name end
end
local function selectedSettings(selected)
    if not plain(selected) or #selected < 1 or #selected > 100 then return end
    local n, seen, keys = 0, {}, {}
    for k, v in pairs(selected) do
        local index = R.number(k)
        if not index or index % 1 ~= 0 or index < 1 or index > #selected or not str(v, 100) or seen[v] then return end
        n = n + 1; seen[v] = true; keys[index] = v
    end
    if n == #selected then return keys end
end
-- Compare only recognized, shareable scalar settings. Complex profile data remains in existing import tools.
function I.compareProfiles(a, b)
    local x, y = profile(a), profile(b)
    if not x or not y then return nil end
    local out = {}
    for k, default in pairs(ns.defaults or {}) do
        if scalar(default) and not (ns.NotShared and ns.NotShared(k)) then
            local av, bv = rawget(x, k), rawget(y, k)
            if R.readable(av) and av == nil then av = default end
            if R.readable(bv) and bv == nil then bv = default end
            if scalar(av) and scalar(bv) and type(av) == type(default) and type(bv) == type(default) and av ~= bv then
                out[#out + 1] = { key = k, from = av, to = bv }
            end
        end
    end
    table.sort(out, function(m, n) return m.key < n.key end)
    return out
end
function I.mergeProfile(newName, base, source, selected)
    if R.inCombat() then return false end
    newName = freeProfileName(newName)
    selected = selectedSettings(selected)
    if not newName or not selected then return false end
    local differences = I.compareProfiles(base, source)
    local b = profile(base)
    if not differences or not b then return false end
    local out = D.copy(b)
    if not out then return false end
    local allowed = {}
    for _, d in ipairs(differences) do allowed[d.key] = d end
    local n = 0
    for _, k in ipairs(selected) do
        if not allowed[k] then return false end
        out[k] = allowed[k].to
        n = n + 1
    end
    if n == 0 then return false end
    return ns:NewProfile(newName, out)  -- never activates or reloads it
end
-- Nested top-level setting groups are explicitly selected, not silently merged into
-- the active profile. Merge recursively where both sides are maps; arrays are replaced.
function I.mergeNestedProfile(newName, base, source, selected)
    if R.inCombat() then return false end
    newName = freeProfileName(newName)
    local keys = selectedSettings(selected)
    if not newName or not keys then return false end
    local b, s = profile(base), profile(source)
    if not b or not s then return false end
    local out, src = D.copy(b), D.copy(s)
    if not out or not src then return false end
    local function merge(a, v)
        if type(v) ~= "table" then return v end
        if type(a) ~= "table" or #v > 0 or #a > 0 then return v end
        for k, x in pairs(v) do a[k] = merge(a[k], x) end
        return a
    end
    local seen = {}
    for _, k in ipairs(keys) do
        if not str(k, 100) or seen[k] or (ns.NotShared and ns.NotShared(k)) or ns.defaults[k] == nil or src[k] == nil or type(src[k]) ~= type(ns.defaults[k]) then
            return false
        end
        seen[k] = true
        out[k] = merge(out[k], src[k])
    end
    if not D.copy(out) then return false end
    return ns:NewProfile(newName, out)
end
function I.showProfileCompare(name)
    if R.inCombat() then return false end
    if not name or not profile(name) then
        local rows = {}
        for _, p in ipairs(ns:ProfileList()) do
            if p ~= ns.profile then
                local target = p
                rows[#rows + 1] = { left = p, click = function() I.showProfileCompare(target) end }
            end
        end
        return list("FGCompareProfile", "Compare profiles", rows, "Choose a profile to compare with the current profile.")
    end
    local rows = {}
    for _, d in ipairs(I.compareProfiles(ns.profile, name) or {}) do
        rows[#rows + 1] = { left = d.key, right = tostring(d.from) .. " > " .. tostring(d.to) }
    end
    return list("FGCompareProfile", "Compare profiles", rows, "Preview only. Use /fgui profile merge new | base | source | setting1,setting2 to create a copy.")
end
-- Route editor uses the existing parser; structural warnings are not claims about quest prerequisites.
function I.validateGuide(guide)
    local out = {}
    guide = D.copy(guide)
    if type(guide) ~= "table" or type(guide.steps) ~= "table" then return { { left = tr("Invalid guide") } } end
    if #guide.steps == 0 then out[#out + 1] = { left = tr("No guide steps") } end
    if #guide.steps > 2000 then return { { left = tr("Guide too large to validate") } } end
    local accepted = {}
    for i, s in ipairs(guide.steps) do
        local ok, line = pcall(ns.GuideLine, s)
        local parsed = ok and R.ask(ns.GuideParseLine, line)
        if not parsed then
            out[#out + 1] = { left = tr("Invalid guide step") .. " " .. i }
        elseif type(s.quest) == "number" then
            if s.kind == "accept" then
                accepted[s.quest] = true
            elseif s.kind == "turnin" and not accepted[s.quest] then
                out[#out + 1] = { left = tr("Turn-in before recorded acceptance") .. " " .. i, right = tostring(s.quest) }
            end
        end
    end
    return out
end
function I.recordGuide(guide)
    if R.inCombat() then return false end
    guide = D.copy(guide)
    if type(guide) ~= "table" or not str(guide.name, 100) or type(guide.steps) ~= "table" or #guide.steps > 2000 then
        return false
    end
    local ok, text = pcall(ns.GuideText, guide)
    if not ok or type(text) ~= "string" or #text > 16384 then return false end
    local a = D.get("guideVersions", guide.name, true)
    if not a then return false end
    if type(a[#a]) == "table" and a[#a].text == text then return true end
    return D.append("guideVersions", guide.name, { at = now() or 0, text = text, steps = #guide.steps })
end
function I.guideVersions(name)
    local a = D.history("guideVersions", name)
    local rows = {}
    for i = #a, 1, -1 do
        local r = a[i]
        if type(r) == "table" and R.string(r.text) then
            local text = r.text
            rows[#rows + 1] = {
                left = tr("Revision") .. " " .. i,
                right = tostring(r.steps or "?"),
                click = function() ns:ShowCopyBox(text, tr("Guide revision")) end,
            }
        end
    end
    return rows
end
function I.showGuideCheck(guide)
    if R.inCombat() then return false end
    local rows = I.validateGuide(guide)
    if #rows == 0 then rows[1] = { left = tr("No structural warnings") } end
    if ns.finalIntegration then
        local r = ns.finalIntegration.guidePrerequisites(guide)
        if r and not r.unavailable then
            rows[#rows + 1] = {
                left = tr("Quest prerequisite hints"),
                right = tostring(r.checked) .. " / " .. tostring(r.unknown) .. (r.truncated and "+" or ""),
            }
            for _, v in ipairs(r.rows) do
                rows[#rows + 1] = {
                    left = tr("Possible missing prerequisite") .. " " .. v.quest,
                    right = v.required and tostring(v.required) or tr("Alternative quests"),
                }
            end
        else
            rows[#rows + 1] = { left = tr("Quest prerequisite data unavailable") }
        end
    end
    if type(guide) == "table" and str(guide.name, 100) then
        local name = guide.name
        rows[#rows + 1] = {
            left = tr("Guide revisions"),
            click = function()
                list("FGGuideVersions", "Guide revisions", I.guideVersions(name), "Click to copy a revision. No live guide is overwritten.")
            end,
        }
    end
    return list("FGGuideCheck", "Guide validation", rows, "Local structure only; server quest prerequisites are not verified.")
end
function I.showGroup()
    if R.inCombat() then return false end
    local rows = {}
    local members = D.copy(R.ask(ns.GroupMembers, ns)) or {}
    for _, m in ipairs(members) do
        if str(m.name) then
            rows[#rows + 1] = {
                left = m.name,
                right = (R.string(m.class) or "—") .. " / " .. (m.online == true and tr("Online") or tr("Unavailable")),
            }
        end
    end
    return list("FGGroupSummary", "Group overview", rows, "Current readable roster only; no new social history is stored.")
end
function I.showData()
    local rows = {}
    for _, r in ipairs(D.report()) do
        rows[#rows + 1] = { left = r.name, right = tostring(r.count) .. " / " .. tostring(r.nodes or "—") .. (r.healthy == false and (" / " .. tr("Invalid input")) or ""), tone = r.healthy == false and "warn" or nil }
    end
    for _, r in ipairs(D.storageInventory()) do
        rows[#rows + 1] = { left = tr(r.label) .. " / " .. r.name, right = r.available and (tostring(r.count) .. (r.truncated and "+" or "")) or tr("Unavailable"), tone = r.available and "dim" or "warn" }
    end
    for _, section in ipairs({ "characters", "guideVersions" }) do
        local label = section == "characters" and "Character progression" or "Guide revisions"
        rows[#rows + 1] = { left = tr("Preview retention cleanup") .. " / " .. tr(label), action = true, click = function()
            local preview, commit = D.prepareRetention(section)
            if not preview then say("Unavailable"); return end
            list("FGRetentionPreview", "Preview retention cleanup", {
                { left = tr(label), right = tostring(preview.removed) },
                { left = tr("Apply retention cleanup"), action = true, click = function()
                    say(commit("CONFIRM") and "Saved" or "Unavailable")
                    I.showData()
                end },
            }, "Records removed from active history; one local undo is retained.")
        end }
        rows[#rows + 1] = { left = tr("Discard retention undo") .. " / " .. tr(label), click = function()
            list("FGRetentionDiscard", "Discard retention undo", {{ left = tr("Click to confirm"), action = true, click = function()
                say(D.discardRetentionUndo(section, "CONFIRM") and "Saved" or "Unavailable"); I.showData()
            end }}, "This permanently removes the retention undo copy, not the active history.")
        end }
        rows[#rows + 1] = { left = tr("Undo retention cleanup") .. " / " .. tr(label), click = function()
            -- A separate confirmation view prevents an accidental restore.
            list("FGRetentionUndo", "Undo retention cleanup", {{ left = tr("Click to confirm"), action = true, click = function()
                say(D.undoRetention(section, "CONFIRM") and "Saved" or "Unavailable"); I.showData()
            end }}, "Restore only if the history has not changed.")
        end }
    end
    return list("FGIntegratedData", "Gameplay history", rows, "Sections / approximate record nodes. /fgui data history retention, backup and export manage them.")
end
local function historyCommand(arg)
    local word, section, n = (arg or ""):match("^(%S+)%s*(%S*)%s*(%S*)")
    if word == "track" then
        local p = prefs(true)
        if p and not R.inCombat() and (section == "on" or section == "off") then
            p.trackCharacters = section == "on"
            say("Preference saved")
        end
    elseif word == "recent" then
        local disable
        if section == "off" then
            disable = true
        elseif section == "on" then
            disable = false
        end
        say(ns.toolsRegistry.clearRecent(disable) and "Preference saved" or "Unavailable")
    elseif word == "retention" then
        say(D.setRetention(section, tonumber(n)) and "Preference saved" or "Invalid input")
    elseif word == "backup" then
        say(D.backup(section) and "Saved" or "Unavailable")
    elseif word == "restore" then
        say(D.restore(section, n) and "Saved" or "Unavailable")
    elseif word == "export" then
        if section ~= "characters" and section ~= "guideVersions" and section ~= "preferences" and section ~= "weekly" then
            say("Invalid input")
            return
        end
        local t = D.store(section, false)
        local c = t and D.copy(t)
        if c and not R.inCombat() and ns.ShareEncode then
            local ok, text = pcall(ns.ShareEncode, c)
            if ok then ns:ShowCopyBox(text, tr("Local data export")) end
        end
    elseif word == "help" then
        say("/fgui data history track on|off; recent on|off|clear; retention characters|guideVersions N; backup SECTION; restore SECTION CONFIRM; export SECTION")
    else
        I.showData()
    end
end
A.RegisterCommand("characterhistory", I.showCharacters, "Record and view current character progression")
A.RegisterCommand("profilecompare", I.showProfileCompare, "Compare recognized scalar profile settings")
A.RegisterCommand("profilemerge", function(arg)
    local a, b, c, keys = (arg or ""):match("^%s*([^|]+)%|([^|]+)%|([^|]+)%|([^|]+)$")
    if not a then
        say("Invalid input")
        return
    end
    local sel = {}
    for k in keys:gmatch("[^,]+") do sel[#sel + 1] = ns.Trim(k) end
    say(I.mergeProfile(ns.Trim(a), ns.Trim(b), ns.Trim(c), sel) and "Saved" or "Invalid input")
end, "Create a new profile from explicitly selected settings")
A.RegisterCommand("guideversions", function(name)
    if str(name, 100) then
        list("FGGuideVersions", "Guide revisions", I.guideVersions(name), "Click to copy a revision. No live guide is overwritten.")
    end
end, "Show saved route-editor revisions")
A.RegisterCommand("groupoverview", I.showGroup, "Current readable group roster")
A.RegisterCommand("historydata", historyCommand, "Manage local integration history")
for _, d in ipairs({
    { "Character progression", I.showCharacters, "characters", "Your characters" },
    { "Compare profiles", I.showProfileCompare, "profilecompare", "The add-on itself" },
    { "Group overview", I.showGroup, "groupoverview", "Groups and raids" },
    { "Gameplay history", I.showData, "historydata", "The add-on itself" },
}) do
    A.RegisterToolWindow(d[1], d[2], { id = "fgui:" .. d[3], category = d[4] })
end
