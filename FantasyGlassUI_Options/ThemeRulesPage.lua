-- Part of Fantasy Glass UI's options (see LookPage.lua, which places this under Theme by place).
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end
local O = ns.optUI

-- Theme rules (14.0, ThemeRules.lua): the rules in their order, each with Up and Remove, and a line to
-- add one: a condition to step through, and the theme in use as the one to wear.
-- Returns the block's height and the function that redraws it.
function O.ThemeRulesBlock(page, y)
    local MAX = ns.THEME_RULE_MAX or 8
    O.Header(page, "Theme rules", 0, y, { sub = true })
    local Refresh
    local function Did()
        if ns.ApplyThemeRules then ns:ApplyThemeRules() end
        Refresh()
    end
    local function Text(size, role, x, yy, width)
        local fs = page:CreateFontString(nil, "OVERLAY")
        ns:Font(fs, size)
        ns:Paint(fs, "SetTextColor", role)
        fs:SetPoint("TOPLEFT", x, yy)
        fs:SetWidth(width)
        fs:SetJustifyH("LEFT")
        if fs.SetWordWrap then fs:SetWordWrap(false) end
        return fs
    end
    local now = Text(12, "text", 0, y - 30, 720)
    local rows = {}
    for i = 1, MAX do
        local ry = y - 56 - (i - 1) * 26
        local row = { when = Text(12, "dim", 0, ry - 5, 330), theme = Text(12, "text", 340, ry - 5, 230) }
        row.up = ns:CreateButton(page, "Up", 56, 22, function() ns:ThemeRuleMove(i, -1); Did() end)
        row.up:SetPoint("TOPLEFT", 578, ry)
        row.remove = ns:CreateButton(page, "Remove", 84, 22, function() ns:ThemeRuleRemove(i); Did() end)
        row.remove:SetPoint("LEFT", row.up, "RIGHT", 6, 0)
        rows[i] = row
    end
    local ay = y - 56 - MAX * 26 - 8
    local pick = 1
    local whenButton
    local function Draft()                                       -- the rule the add line would make, where you stand now
        local def = ns.THEME_RULE_WHENS[pick]
        local state = ns:ThemeRuleState()
        local rule = { when = def[1], theme = ns.db.theme }
        if def.arg == "zone" then rule.arg = state.zone
        elseif def.arg == "spec" then rule.arg, rule.name = state.spec, state.specName end
        return rule, state, def
    end
    whenButton = ns:CreateButton(page, "When", 330, 22, function(_, button)
        local n = #ns.THEME_RULE_WHENS
        pick = (button == "RightButton") and ((pick - 2) % n + 1) or (pick % n + 1)
        Refresh()
    end)
    whenButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    whenButton:SetPoint("TOPLEFT", 0, ay)
    local add = ns:CreateButton(page, "Add: wear my current theme", 230, 22, function()
        local rule, _, def = Draft()
        local at, why = ns:ThemeRuleAdd(rule.when, rule.theme, rule.arg, rule.name)
        if not at then
            if why == "full" then ns:Print("That is as many theme rules as there is room for: remove one first.")
            elseif def.arg == "spec" then ns:Print("The game does not say which specialization you are in.")
            else ns:Print("The game does not say where you are just now.") end
        end
        Did()
    end)
    add:SetPoint("LEFT", whenButton, "RIGHT", 10, 0)
    if O.LabelWidth then add:SetWidth(math.min(736 - 340, math.max(230, O.LabelWidth(add) + 16))) end     -- (14.0: as wide as its label, to the page's edge)
    local hint = Text(11, "faint", 0, ay - 30, 720)
    hint:SetText(ns:Tr("The first rule that holds wins. A holiday's theme outranks them, nothing changes during a fight, and only themes of the family in use are worn."))
    if hint.SetWordWrap then hint:SetWordWrap(true) end
    page.themeRuleRows = rows
    Refresh = function()
        local list = ns:ThemeRuleList()
        local state = ns:ThemeRuleState()
        for i, row in ipairs(rows) do
            local rule = list[i]
            if rule then
                local key = ns.ThemeRuleTheme(rule, state)
                row.when:SetText(i .. ". " .. ns:ThemeRuleText(rule, state))
                local name = key and ns.themes[key] and ns:ThemeName(key, "plain") or "?"
                if rule.when == "daily" then name = ns:Tr("today:") .. " " .. name end
                row.theme:SetText(name)
                row.up:SetShown(i > 1)
                row.remove:Show()
            else
                row.when:SetText(i == #list + 1 and ns:Tr("(add a rule below)") or "")
                row.theme:SetText("")
                row.up:Hide(); row.remove:Hide()
            end
        end
        local draft = Draft()
        whenButton.text:SetText(ns:Tr("When") .. ":  " .. ns:ThemeRuleText(draft, state))
        now:SetText(ns.db.themeRules and ns:ThemeRulesWhy() or ns:Tr("Theme rules are off."))
    end
    return 56 + MAX * 26 + 8 + 22 + 8 + 30 + 16, function() Refresh() end
end
