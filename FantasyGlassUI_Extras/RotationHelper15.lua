local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.0, idea 79) Rotation helper: a small strip (one big icon, two small) showing the ability to use
-- next, by your class's priority list (RotationData15.lua): only spells you know, off cooldown, usable
-- (resources, procs), and with what each one asks for (combo points, the target's health, your buffs,
-- your debuffs on the target). It only shows: it never casts or presses anything, and its icons are
-- plain pictures. Where the game hides a value it needs (in boss fights), it shows nothing rather than
-- guess. Off as it comes (rotationHelper); reorder the list with /fgui rotation; Shift-drag to move it.
------------------------------------------------------------------------------------------
local HIDDEN = {}                                         -- (a value the game hid: nothing is shown past it)
ns.ROTATION_HIDDEN = HIDDEN

-- The class's list in your order: the saved keys first, then any default entry not in them (a spell
-- added in an update), each with .key and .off (skipped by you).
function ns.RotationList(class, saved, off)
    local base = type(class) == "string" and ns.ROTATION_DEFAULTS[class]
    if type(base) ~= "table" then return {} end
    local byKey, order, used = {}, {}, {}
    for i, e in ipairs(base) do
        local k = ns.RotationEntryKey(base, i)
        byKey[k] = e
        order[#order + 1] = k
    end
    local out = {}
    local function Put(k)
        local e = byKey[k]
        if not e or used[k] then return end
        used[k] = true
        local copy = {}
        for kk, vv in pairs(e) do copy[kk] = vv end
        copy.key = k
        copy.off = type(off) == "table" and off[k] == true or false
        out[#out + 1] = copy
    end
    if type(saved) == "table" then for _, k in ipairs(saved) do if type(k) == "string" then Put(k) end end end
    for _, k in ipairs(order) do Put(k) end
    return out
end

-- Does one entry stand? true / false / HIDDEN. `read` answers the questions (see ns.ROTATION_READ). The
-- questions the game seldom hides come first, so a "no" there spares asking the others.
local function Stands(e, id, read)
    local function Hid(v) return v == HIDDEN end
    if e.form then
        local f = read.form(); if Hid(f) then return HIDDEN end
        if f ~= e.form then return false end
    end
    local left = read.cooldown(id); if Hid(left) then return HIDDEN end
    if type(left) ~= "number" or left ~= left or left < 0 or left > 0 then return false end
    local usable = read.usable(id); if Hid(usable) then return HIDDEN end
    if usable ~= true then return false end
    if e.power then
        local p = read.power(); if Hid(p) then return HIDDEN end
        if type(p) ~= "number" or p < e.power then return false end
    end
    if e.combo then
        local c = read.combo(); if Hid(c) then return HIDDEN end
        if type(c) ~= "number" or c < e.combo then return false end
    end
    if e.buff then
        local has = read.buff(type(e.buff) == "table" and e.buff or { e.id }); if Hid(has) then return HIDDEN end
        if has then return false end
    end
    if e.debuff then
        local has = read.debuff(type(e.debuff) == "table" and e.debuff or { e.id }); if Hid(has) then return HIDDEN end
        if has then return false end
    end
    if e.below or e.above then
        local h = read.health(); if Hid(h) then return HIDDEN end
        if type(h) ~= "number" then return false end
        if e.below and h >= e.below then return false end
        if e.above and h <= e.above then return false end
    end
    return true
end

-- Up to `want` spells to show, best first: { spell IDs }. Reading stops at the first value the game hides,
-- keeping what came before it (those are sure); hidden before the first: nil, "hidden".
function ns.RotationPick(list, read, want)
    want = want or 3
    local picks, seen = {}, {}
    for _, e in ipairs(list or {}) do
        if not e.off then
            local id = read.known(e.id)
            if id == HIDDEN then return (#picks > 0) and picks or nil, "hidden" end
            if id and not seen[id] then
                local ok = Stands(e, id, read)
                if ok == HIDDEN then return (#picks > 0) and picks or nil, "hidden" end
                if ok then
                    seen[id] = true
                    picks[#picks + 1] = id
                    if #picks >= want then break end
                end
            end
        end
    end
    if #picks == 0 then return nil, "none" end
    return picks
end

-- Moving an entry in your order (saved as keys, per class): from place `from` to place `to`.
function ns.RotationMove(class, from, to)
    if type(class) ~= "string" then return false end
    local list = ns.RotationList(class, ns:SavedList("rotationOrder")[class], ns:SavedList("rotationOff")[class])
    from, to = tonumber(from), tonumber(to)
    if not from or not to or from ~= from or to ~= to or math.abs(from) == math.huge or math.abs(to) == math.huge or from < 1 or from > #list or #list == 0 then return false end
    to = math.max(1, math.min(#list, math.floor(to)))
    from = math.floor(from)
    local e = table.remove(list, from)
    table.insert(list, to, e)
    local keys = {}
    for i, x in ipairs(list) do keys[i] = x.key end
    ns:SavedList("rotationOrder")[class] = keys
    return true, e
end
-- Skipping an entry, or using it again.
function ns.RotationToggle(class, i)
    if type(class) ~= "string" then return nil end
    local list = ns.RotationList(class, ns:SavedList("rotationOrder")[class], ns:SavedList("rotationOff")[class])
    local e = list[tonumber(i) or 0]
    if not e then return nil end
    local offs = ns:SavedList("rotationOff")
    offs[class] = type(offs[class]) == "table" and offs[class] or {}
    offs[class][e.key] = (not e.off) or nil
    return not e.off
end
function ns.RotationReset(class)
    if type(class) ~= "string" then return end
    ns:SavedList("rotationOrder")[class] = nil
    ns:SavedList("rotationOff")[class] = nil
end
local function MyClass()
    local ok, _, class = pcall(UnitClass, "player")
    if ok and not Secret(class) and type(class) == "string" then return class end
end
function ns.RotationMine()
    local class = MyClass()
    return ns.RotationList(class, ns:SavedList("rotationOrder")[class], ns:SavedList("rotationOff")[class]), class
end

-- The game, read safely ---------------------------------------------------------------------------------
local function SpellName(id)
    if not (C_Spell and C_Spell.GetSpellName) then return nil end
    local ok, n = pcall(C_Spell.GetSpellName, id)
    if ok and not Secret(n) and type(n) == "string" and n ~= "" then return n end
end
ns.RotationSpellName = SpellName
local knownCache = {}
local function Knows(id)
    for _, fn in pairs({ C_SpellBook and C_SpellBook.IsSpellKnown, C_SpellBook and C_SpellBook.IsSpellInSpellBook }) do
        if type(fn) == "function" then
            local ok, v = pcall(fn, id)
            if ok and ns.Is(v, true) then return true end
        end
    end
    return false
end
-- The spell you know for this entry (by its ID, or a rank of it by its name), or nil.
local function Known(id)
    local c = knownCache[id]
    if c ~= nil then return c or nil end
    local found = false
    if Knows(id) then found = id
    else
        local name = SpellName(id)
        if name and C_Spell and C_Spell.GetSpellInfo then
            local ok, info = pcall(C_Spell.GetSpellInfo, name)
            local sid = ok and not Secret(info) and type(info) == "table" and rawget(info, "spellID") or nil
            if sid and not Secret(sid) and type(sid) == "number" and Knows(sid) then found = sid end
        end
    end
    knownCache[id] = found
    return found or nil
end
function ns.RotationForgetSpells() for k in pairs(knownCache) do knownCache[k] = nil end end
local function Plain(v)
    if Secret(v) then return HIDDEN end
    return v
end
local function Cooldown(id)
    if not (C_Spell and C_Spell.GetSpellCooldown) then return HIDDEN end
    local ok, cd = pcall(C_Spell.GetSpellCooldown, id)
    if not ok or Secret(cd) then return HIDDEN end
    if type(cd) ~= "table" then return 0 end
    local start, dur = rawget(cd, "startTime"), rawget(cd, "duration")
    if Secret(start) or Secret(dur) then return HIDDEN end
    if type(start) ~= "number" or type(dur) ~= "number" or dur <= 1.5 then return 0 end     -- (the global cooldown is not a wait)
    local now = GetTime()
    if Secret(now) or type(now) ~= "number" then return HIDDEN end
    return math.max(0, start + dur - now - 0.2)
end
local function Usable(id)
    if not (C_Spell and C_Spell.IsSpellUsable) then return HIDDEN end
    local ok, u = pcall(C_Spell.IsSpellUsable, id)
    if not ok or Secret(u) then return HIDDEN end
    return u == true
end
local function Health()
    local okH, h = pcall(UnitHealth, "target")
    local okM, m = pcall(UnitHealthMax, "target")
    if not okH or not okM or Secret(h) or Secret(m) or type(h) ~= "number" or type(m) ~= "number" or m <= 0 then return HIDDEN end
    return h / m * 100
end
local function Combo()
    if GetComboPoints then
        local ok, c = pcall(GetComboPoints, "player", "target")
        if ok then return Plain(c) end
    end
    local PT = Enum and Enum.PowerType or {}
    local ok, c = pcall(UnitPower, "player", PT.ComboPoints or 4)
    if not ok then return HIDDEN end
    return Plain(c)
end
local function Power()
    local ok, p = pcall(UnitPower, "player")
    if not ok then return HIDDEN end
    return Plain(p)
end
local function Aura(unit, ids, filter)
    local find = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
    if not find then return HIDDEN end
    for _, id in ipairs(ids) do
        local name = SpellName(id)
        if name then
            local ok, a = pcall(find, unit, name, filter)
            if not ok or Secret(a) then return HIDDEN end
            if a then return true end
        end
    end
    return false
end
local FORMS = { [1] = "cat", [5] = "bear", [8] = "bear", [31] = "caster" }
local function Form()
    if not GetShapeshiftFormID then return "caster" end
    local ok, f = pcall(GetShapeshiftFormID)
    if not ok or Secret(f) then return HIDDEN end
    if f == nil or f == 0 then return "caster" end
    return FORMS[f] or "other"
end
ns.ROTATION_READ = {
    known = Known, cooldown = Cooldown, usable = Usable, health = Health, combo = Combo, power = Power, form = Form,
    buff = function(ids) return Aura("player", ids, "HELPFUL") end,
    debuff = function(ids) return Aura("target", ids, "HARMFUL|PLAYER") end,
}
-- Is there something to fight? (an enemy you can attack, alive)
function ns.RotationTarget()
    local okE, e = pcall(UnitExists, "target")
    if not okE or not ns.Yes(e) then return false end
    local okA, a = pcall(UnitCanAttack, "player", "target")
    if not okA or not ns.Yes(a) then return false end
    local okD, d = pcall(UnitIsDeadOrGhost, "target")
    if okD and ns.Yes(d) then return false end
    return true
end

-- The strip ---------------------------------------------------------------------------------------------
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"
local function Texture(id)
    if not (C_Spell and C_Spell.GetSpellTexture) then return QUESTION end
    local ok, t = pcall(C_Spell.GetSpellTexture, id)
    if ok and (Secret(t) or t ~= nil) then return t end           -- (a hidden picture is handed on, never compared)
    return QUESTION
end
ns.rotationState = { picks = nil, why = "off" }
ns:NewModule("rotationHelper", function()
    local BIG, SMALL, GAP = 40, 26, 5
    local holder = CreateFrame("Frame", "FantasyGlassUIRotationHelper", UIParent)
    holder:SetSize(BIG + GAP + SMALL * 2 + GAP, BIG)
    holder:SetPoint("CENTER", UIParent, "CENTER", 0, -120)
    holder:SetMovable(true)
    if holder.SetClampedToScreen then holder:SetClampedToScreen(true) end
    holder:EnableMouse(true)
    holder:RegisterForDrag("LeftButton")
    holder:SetScript("OnDragStart", function(self)
        if IsShiftKeyDown() and not InCombatLockdown() then self:StartMoving() end
    end)
    ns:KeepPlace(holder, "RotationHelper")
    local icons = {}
    local function Icon(i, size)
        local b = CreateFrame("Frame", nil, holder)
        b:SetSize(size, size)
        b.tex = b:CreateTexture(nil, "ARTWORK")
        b.tex:SetAllPoints()
        b.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        ns:AddBorder(b)
        if ns.StarcutSlot then ns:StarcutSlot(b, b.tex) end          -- (Starcut: cut like a bag slot)
        b:Hide()
        icons[i] = b
        return b
    end
    local big = Icon(1, BIG)
    big:SetPoint("LEFT", holder, "LEFT", 0, 0)
    Icon(2, SMALL):SetPoint("BOTTOMLEFT", big, "BOTTOMRIGHT", GAP, 0)
    Icon(3, SMALL):SetPoint("LEFT", icons[2], "RIGHT", GAP, 0)
    local fade = big:CreateAnimationGroup()
    local a = fade:CreateAnimation("Alpha")
    a:SetFromAlpha(0.35); a:SetToAlpha(1); a:SetDuration(0.18)
    local shownFirst, mouseOn
    holder:SetScript("OnEnter", function(self)
        local id = self.picks and self.picks[1]
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        local name = id and SpellName(id)
        GameTooltip:AddLine(ns:AccentHex() .. ns:Tr("Rotation helper") .. "|r")
        if name then GameTooltip:AddLine(ns:Tr("Next") .. ": " .. name, 1, 1, 1) end
        GameTooltip:AddLine(ns:Tr("Shift-drag to move it. Right-click: change the order."), 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    holder:SetScript("OnLeave", function() GameTooltip:Hide() end)
    holder:SetScript("OnMouseUp", function(_, button) if button == "RightButton" then ns:ShowRotationEditor() end end)
    local function Show(picks)
        holder.picks = picks
        for i = 1, 3 do
            local id, b = picks and picks[i], icons[i]
            if id then
                if b.shownId ~= id then b.shownId = id; pcall(b.tex.SetTexture, b.tex, id == true and QUESTION or Texture(id)) end
                b:Show()
            else b:Hide() end
        end
        local first = picks and picks[1]
        if first and first ~= shownFirst and ns:Motion() then fade:Stop(); fade:Play() end
        shownFirst = first
        holder:SetShown(picks ~= nil)
    end
    local function Update()
        local fighting = InCombatLockdown()
        if mouseOn ~= not fighting then mouseOn = not fighting; holder:EnableMouse(mouseOn) end   -- (in a fight, clicks go through it)
        if ns.db.rotationHelper == false then ns.rotationState = { why = "off" }; Show(nil); return nil end
        local editing = ns.rotationEditor and ns.rotationEditor:IsShown()
        if (ns.moving or editing) and not fighting then Show({ true, true, true }); ns.rotationState = { why = "placing" }; return nil end
        if not ns.RotationTarget() then ns.rotationState = { why = "no target" }; Show(nil); return nil end
        local list = ns.RotationMine()
        local picks, why = ns.RotationPick(list, ns.ROTATION_READ, 3)
        ns.rotationState = { picks = picks, why = why or "shown" }
        Show(picks)
        return picks
    end
    ns.rotationTest = { Update = Update, holder = holder, icons = icons }
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "PLAYER_LEVEL_UP" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Rotation helper", function() ns.RotationForgetSpells() end))
    holder:Hide()
    ns:Every(0.2, "Rotation helper", Update)
end)

-- The editor: your list in order; click to move one up, right-click down, Shift-click to skip it. ---------
local function Wants(e)
    local out = {}
    local F = { cat = "in cat form", bear = "in bear form", caster = "out of forms" }
    if e.form then out[#out + 1] = ns:Tr(F[e.form] or e.form) end
    if e.buff then out[#out + 1] = ns:Tr("when missing") end
    if e.debuff then out[#out + 1] = ns:Tr("when not on the target") end
    if e.combo then out[#out + 1] = format(ns:Tr("%d combo points"), e.combo) end
    if e.power then out[#out + 1] = format(ns:Tr("%d power"), e.power) end
    if e.below then out[#out + 1] = format(ns:Tr("target under %d%%"), e.below) end
    if e.above then out[#out + 1] = format(ns:Tr("target over %d%%"), e.above) end
    return table.concat(out, ", ")
end
function ns.RotationEditorLines(list, known)
    local lines = {}
    for i, e in ipairs(list) do
        local name = SpellName(e.id) or ("#" .. e.id)
        local has = known(e.id)
        local right = Wants(e)
        if e.off then right = ns:Tr("skipped")
        elseif not has then right = ns:Tr("not learned yet") end
        lines[#lines + 1] = { left = i .. ". " .. name, right = right, tone = (e.off or not has) and "faint" or nil, index = i,
                              tip = { name, ns:Tr("Click: up. Right-click: down. Shift-click: skip it, or use it again.") } }
    end
    return lines
end
function ns:ShowRotationEditor()
    if InCombatLockdown() then ns:Print("Not during a fight."); return false end
    local list, class = ns.RotationMine()
    local w = ns:ListWindow("RotationEditor", "Rotation helper",
        "The order the helper follows, top first. It only shows the next ability; it never presses anything.", 380, 380)
    ns.rotationEditor = w
    local function Refresh()
        list = ns.RotationMine()
        local lines = ns.RotationEditorLines(list, Known)
        for _, line in ipairs(lines) do
            local i = line.index
            line.click = function(button)
                if InCombatLockdown() then return end
                if IsShiftKeyDown() then ns.RotationToggle(class, i)
                elseif button == "RightButton" then ns.RotationMove(class, i, i + 1)
                else ns.RotationMove(class, i, i - 1) end
                Refresh()
            end
        end
        if #lines == 0 then
            lines[1] = { left = ns:Tr("There is no list for your class yet.") }
        else
            lines[#lines + 1] = { left = ns:Tr("Back to the default order"), action = true,
                                  click = function() ns.RotationReset(class); Refresh() end }
        end
        if not (ns.db and ns.db.rotationHelper) then
            lines[#lines + 1] = { left = ns:Tr("The rotation helper is off: turn it on under Combat, Cooldowns."), tone = "dim", wrap = true }
        end
        w:SetLines(lines)
    end
    Refresh()
    w:Show()
    if w.Raise then w:Raise() end
    return true, #list
end
-- /fgui rotation: the editor; "/fgui rotation 3 1" moves the third to the top; "/fgui rotation reset".
function ns:RotationCommand(text)
    local t = ns.Trim(text or ""):lower()
    local list, class = ns.RotationMine()
    if t == "reset" then
        if class then ns.RotationReset(class) end
        ns:Print("Rotation helper: back to the default order.")
        return true
    end
    local from, to = t:match("^(%d+)%s+(%d+)$")
    if from then
        local ok, e = ns.RotationMove(class, from, to)
        if not ok then ns:Print("Rotation helper: there is no place %s (1 to %d).", from, #list); return false end
        ns:Print("Rotation helper: %s moved to place %d.", SpellName(e.id) or ("#" .. e.id), math.max(1, math.min(#list, tonumber(to))))
        return true
    end
    return ns:ShowRotationEditor()
end
ns.FolderFileDone("extras", "RotationHelper15.lua")
