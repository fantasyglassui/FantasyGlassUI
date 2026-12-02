-- Part of Fantasy Glass UI's options folder (see Config.lua): the Alerts section of the settings window
-- (Look and themes > Alerts; 14.0, the owner's Rule Studio). A switch to watch them, a sentence to build one
-- ("When [Frame rate] is [below] [20], tell me [...], at most every [1 min]"), whether it would fire right
-- now, three ready-made ones, and the list with an on/off and Remove for each. What is saved and checked is
-- FantasyGlassUI/FantasyRuleStudio.lua's (S.rules.save: data only, the same checks as ever).
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.FeatureExtras) ~= "table" then return end

local W, ROWS, ROW_H = 736, 6, 30
-- The next (or, with `back`, the one before) of a list, from the one now; the first when it is not in it.
function ns.AlertsStep(list, now, back)
    local at
    for i, v in ipairs(list) do if v == now then at = i end end
    if not at then return list[1] end
    if back then return list[(at - 2) % #list + 1] end
    return list[at % #list + 1]
end
-- The saved alerts in a steady order (by id: alert1, alert2, ...), as { id, rule }.
function ns.AlertsSorted(rules)
    local out = {}
    for id, rule in pairs(type(rules) == "table" and rules or {}) do
        if type(rule) == "table" then out[#out + 1] = { id = id, rule = rule } end
    end
    table.sort(out, function(a, b)
        local na, nb = tonumber(tostring(a.id):match("(%d+)$")), tonumber(tostring(b.id):match("(%d+)$"))
        if na and nb and na ~= nb then return na < nb end
        return tostring(a.id) < tostring(b.id)
    end)
    return out
end

ns.FeatureExtras.alerts = function(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(W, 100)
    local S = ns.fantasy15
    local Q = S and S.rules
    if not (Q and Q.fromDraft) then
        local missing = f:CreateFontString(nil, "OVERLAY")
        ns:Font(missing, 12)
        missing:SetPoint("TOPLEFT", 0, 0)
        missing:SetWidth(W)
        missing:SetJustifyH("LEFT")
        missing:SetText(ns:Tr("Unavailable"))
        ns:Paint(missing, "SetTextColor", "dim")
        f.Refresh = function() end
        return f, 30
    end
    local R = ns.nextRuntime
    local O = ns.optUI
    -- (14.0) a button's label at its full size, for buttons sized to their words (German and Russian are longer)
    local function LabelW(b, text)
        if O and O.TextWidth then return O.TextWidth(b, ns:Tr(text), 12) end
        return 0
    end
    local function InFight() return R and R.inCombat() end
    local function Text(size, role, bold)
        local t = f:CreateFontString(nil, "OVERLAY")
        ns:Font(t, size or 12, bold)
        t:SetJustifyH("LEFT")
        if t.SetWordWrap then t:SetWordWrap(false) end
        ns:Paint(t, "SetTextColor", role or "text")
        return t
    end
    local function Heading(text, y)
        local t = Text(12, "@accent", true)
        t:SetPoint("TOPLEFT", 0, y)
        t:SetText(ns:Tr(text))
        return t
    end
    local function Relabel(b, text) if b.text then b.text:SetText(text) end end
    local draft, editing, page = nil, nil, 1
    local status

    -- the switch: Alerts watch only when the player says so (S.switch: out of a fight, the module started)
    local watch = ns:CreateCheckbox(f, "Watch my alerts", Q.watching(), function(on)
        local ok, e = Q.watch(on)
        if not ok then
            f.watch:SetChecked(Q.watching())
            status:SetText(ns:Tr(e or "Unavailable"))
        end
        f.Refresh()
    end)
    watch:SetWidth(300)
    watch:SetPoint("TOPLEFT", 0, 0)
    f.watch = watch
    local how = Text(11, "dim")
    how:SetPoint("TOPLEFT", 310, -1)
    how:SetWidth(W - 310)
    if how.SetWordWrap then how:SetWordWrap(true) end
    how:SetText(ns:Tr("Checked every two seconds, never in a fight. Shown as a notification or a speech note, whichever you have on; otherwise in chat."))

    -- the sentence
    Heading("New alert", -40)
    local y1, y2 = -62, -92
    local function Word(text, prev, y)
        local t = Text(12, "text")
        if prev then t:SetPoint("LEFT", prev, "RIGHT", 6, 0) else t:SetPoint("TOPLEFT", 0, y - 5) end
        t:SetText(ns:Tr(text))
        return t
    end
    local function Choice(w, prev, step)
        local b = ns:CreateButton(f, "", w, 24, function(_, which)
            step(which == "RightButton")
            f.Draw()
        end)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:SetPoint("LEFT", prev, "RIGHT", 6, 0)
        ns:ButtonTip(b, "Click for the next, right-click for the one before.")
        return b
    end
    local when = Word("When", nil, y1)
    local source = Choice(150, when, function(back) draft.source = ns.AlertsStep(S.sourceList(), draft.source, back) end)
    local is = Word("is", source)
    local opKeys = {}
    for i, o in ipairs(Q.OPS) do opKeys[i] = o[1] end
    local op = Choice(96, is, function(back) draft.op = ns.AlertsStep(opKeys, draft.op, back) end)
    local number = ns:CreateEditBox(f, 80, 22, "number")
    number:SetPoint("LEFT", op, "RIGHT", 6, 0)
    number:SetMaxLetters(12)
    local unit = Word("", number)
    local tell = Word("tell me", nil, y2)
    local message = ns:CreateEditBox(f, 300, 22, "what to tell you")
    message:SetPoint("LEFT", tell, "RIGHT", 6, 0)
    message:SetMaxLetters(160)
    local every = Word("at most every", message)
    local cooldown = Choice(80, every, function(back) draft.cooldown = ns.AlertsStep(Q.COOLDOWNS, draft.cooldown, back) end)
    local now = Text(12, "dim")
    now:SetPoint("TOPLEFT", 0, -124)
    now:SetWidth(W)

    local function Fresh()
        local s = Q.STARTERS[1]
        return { source = s.source, op = s.op, number = s.number, message = "", cooldown = s.cooldown, enabled = true }
    end
    draft = Fresh()
    local typing                                              -- (the boxes filled by the page, not the player)
    local function Fill()
        typing = true
        number:SetText(tostring(draft.number or ""))
        message:SetText(draft.message or "")
        typing = nil
    end
    number:HookScript("OnTextChanged", function(self)
        if typing then return end
        draft.number = self:GetText()
        f.DrawNow()
    end)
    message:HookScript("OnTextChanged", function(self)
        if typing then return end
        draft.message = self:GetText()
    end)

    -- add or save, and clear
    local add
    add = ns:CreateButton(f, "Add alert", 130, 24, function()
        if InFight() then status:SetText(ns:Tr("Not in a fight.")); return end
        draft.number, draft.message = number:GetText(), message:GetText()
        local def, why = Q.fromDraft(draft)
        if not def then status:SetText(ns:Tr(why)); return end
        local id = editing or Q.newId()
        local ok, e = Q.save(id, def)
        if not ok then status:SetText(ns:Tr(e == "section limit" and "You have the most alerts there can be (64)." or "This alert can't be saved.")); return end
        status:SetText(ns:Tr(editing and "Alert saved." or (Q.watching() and "Alert added." or "Alert added. Switch on Watch my alerts above to hear it.")))
        editing = nil
        draft = Fresh()
        Fill()
        f.Refresh()
    end)
    add:SetPoint("TOPLEFT", 0, -150)
    local addW = math.max(130, LabelW(add, "Add alert") + 16, LabelW(add, "Save alert") + 16)      -- (14.0: either label whole)
    add:SetWidth(addW)
    local clear = ns:CreateButton(f, "Clear", 90, 24, function()
        editing = nil
        draft = Fresh()
        Fill()
        status:SetText("")
        f.Draw()
    end)
    clear:SetPoint("LEFT", add, "RIGHT", 8, 0)
    local clearW = math.max(90, LabelW(clear, "Clear") + 16)
    clear:SetWidth(clearW)
    status = Text(12, "@accent")
    status:SetPoint("LEFT", clear, "RIGHT", 12, 0)
    status:SetWidth(W - addW - clearW - 20)

    -- ready-made
    local ready = Word("Ready-made:", nil, -186)
    local prev = ready
    local starters = {}
    for _, s in ipairs(Q.STARTERS) do
        local starter = s
        local b = ns:CreateButton(f, starter.name, 170, 24, function()
            editing = nil
            draft = { source = starter.source, op = starter.op, number = starter.number, message = ns:Tr(starter.message),
                      cooldown = starter.cooldown, enabled = true }
            Fill()
            status:SetText(ns:Tr("Change it if you like, then Add alert."))
            f.Draw()
        end)
        b:SetPoint("LEFT", prev, "RIGHT", 8, 0)
        prev = b
        starters[#starters + 1] = b
    end
    -- (14.0) each as wide as its name, all three within the page after "Ready-made:"
    if O and O.RowWidths then
        local wants = {}
        for i, b in ipairs(starters) do wants[i] = math.max(170, LabelW(b, Q.STARTERS[i].name) + 16) end
        local widths = O.RowWidths(wants, W - LabelW(f, "Ready-made:") - 8, 8, 60)
        for i, b in ipairs(starters) do b:SetWidth(widths[i]) end
    end

    -- the list
    local yours = Heading("Your alerts", -226)
    local count = Text(12, "dim")
    count:SetPoint("LEFT", yours, "RIGHT", 12, 0)            -- (14.0: after the heading, however long it is in your language)
    count:SetWidth(300)
    local nextPage = ns:CreateButton(f, "Next", 70, 22, function() page = page + 1; f.Refresh() end)
    nextPage:SetPoint("TOPRIGHT", f, "TOPLEFT", W, -222)
    local prevPage = ns:CreateButton(f, "Previous", 90, 22, function() page = page - 1; f.Refresh() end)
    prevPage:SetPoint("RIGHT", nextPage, "LEFT", -6, 0)
    local none = Text(12, "dim")
    none:SetPoint("TOPLEFT", 0, -256)
    none:SetWidth(W)
    none:SetText(ns:Tr("No alerts yet. Build one above, or start from a ready-made one."))
    local rows = {}
    for i = 1, ROWS do
        local y = -250 - (i - 1) * ROW_H
        local row = {}
        row.switch = ns:CreateCheckbox(f, "", false, function(on)
            local ok = not InFight() and Q.setEnabled(row.id, on)
            if not ok then
                row.switch:SetChecked(not on)
                status:SetText(ns:Tr(InFight() and "Not in a fight." or "This alert can't be saved."))
            end
        end)
        row.switch:SetPoint("TOPLEFT", 0, y)
        row.edit = ns:CreateButton(f, "Edit", 64, 22, function()
            local d = Q.toDraft(Q.list()[row.id])
            if not d then return end
            editing, draft = row.id, d
            Fill()
            status:SetText(ns:Tr("Editing an alert: change it, then Save alert."))
            f.Draw()
        end)
        row.remove = ns:CreateButton(f, "Remove", 74, 22, ns:ConfirmClick(function()
            if InFight() then status:SetText(ns:Tr("Not in a fight.")); return end
            S.backup("rules")                                  -- (one copy kept: /fgui fg15 restore rules)
            Q.remove(row.id)
            if editing == row.id then editing = nil end
            f.Refresh()
        end))
        -- (14.0) Edit and Remove as wide as their labels ("Bearbeiten"), and the alert's sentence the rest
        local rw = math.max(74, LabelW(row.remove, "Remove") + 16)
        local ew = math.max(64, LabelW(row.edit, "Edit") + 16)
        row.remove:SetWidth(rw); row.edit:SetWidth(ew)
        row.remove:SetPoint("TOPLEFT", W - rw, y)
        row.edit:ClearAllPoints()
        row.edit:SetPoint("TOPLEFT", W - rw - 6 - ew, y)
        row.switch:SetWidth(W - rw - ew - 12)
        rows[i] = row
    end
    local height = 250 + ROWS * ROW_H

    -- drawing
    function f.DrawNow()
        local src = S.sourceInfo(draft.source)
        local n = tonumber(draft.number)
        if src and n then
            now:SetText(Q.nowLine({ source = draft.source, op = draft.op, threshold = n * src.scale }))
            return
        end
        local v = S.read(draft.source)
        if src and v then
            now:SetText((ns:Tr("Would this fire right now? %s is %s%s now; type a number to know.")):format(ns:Tr(src.label), S.showValue(draft.source, v) or "?",
                        src.unit and (" " .. ns:Tr(src.unit)) or ""))
        else
            now:SetText(Q.nowLine({ source = draft.source, op = draft.op, threshold = 0 }))
        end
    end
    local sourceW
    function f.Draw()
        local src = S.sourceInfo(draft.source)
        if not sourceW then                                  -- (14.0) as wide as the longest source's name, up to 240
            sourceW = 150
            for _, key in ipairs(S.sourceList()) do
                local info = S.sourceInfo(key)
                if info and info.label then sourceW = math.max(sourceW, math.min(240, LabelW(source, info.label) + 16)) end
            end
            source:SetWidth(sourceW)
        end
        Relabel(source, ns:Tr(src and src.label or "?"))
        Relabel(op, ns:Tr(Q.opName(draft.op)))
        Relabel(cooldown, Q.cooldownName(draft.cooldown))
        unit:SetText(src and src.unit and ns:Tr(src.unit) or "")
        Relabel(add, ns:Tr(editing and "Save alert" or "Add alert"))
        f.DrawNow()
    end
    function f.Refresh()
        f.watch:SetChecked(Q.watching())
        local list = ns.AlertsSorted(Q.list())
        local pages = math.max(1, math.ceil(#list / ROWS))
        page = math.max(1, math.min(page, pages))
        count:SetText(("%d / 64"):format(#list) .. (Q.watching() and "" or ("   " .. ns:Tr("(not watching)"))))
        none:SetShown(#list == 0)
        nextPage:SetShown(pages > 1)
        prevPage:SetShown(pages > 1)
        if nextPage.SetEnabled then nextPage:SetEnabled(page < pages); prevPage:SetEnabled(page > 1) end
        for i, row in ipairs(rows) do
            local item = list[(page - 1) * ROWS + i]
            row.id = item and item.id
            for _, part in ipairs({ row.switch, row.edit, row.remove }) do part:SetShown(item ~= nil) end
            if item then
                row.switch.label:SetText(Q.sentence(item.rule))
                row.switch:SetChecked(item.rule.enabled ~= false)
            end
        end
        f.Draw()
    end
    -- the line on whether it would fire follows the game while the page is open (once a second)
    local since = 0
    f:SetScript("OnUpdate", function(_, elapsed)
        since = since + (tonumber(elapsed) or 0)
        if since < 1 then return end
        since = 0
        pcall(f.DrawNow)
    end)
    Fill()
    f:SetSize(W, height)
    f.rows = rows                                            -- (the tests read these)
    ns.alertsPage = f
    return f, height
end
