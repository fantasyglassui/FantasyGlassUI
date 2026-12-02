-- Part of Fantasy Glass UI's options (see FeaturesPage.lua for how this folder is loaded).
-- (14.0) Tools › Commands: every /fgui command in one list, the same directory as /fgui tools commands
-- (CommandRegistry.lua). A search box; your favorites first, then the commands you used lately (only while
-- "Remember the commands I use" is on, and never what you typed after them), then the rest. A click puts
-- the command in the chat box and runs nothing; a right-click stars it. Nothing here works in a fight.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.FeatureExtras) ~= "table" then return end

local ROW, W = 20, 716

ns.FeatureExtras.commandDirectory = function(parent)
    local C = ns.commandRegistry
    local H = 430
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(736, H)
    local search = ns:CreateEditBox(f, 340, 22, "Search commands")
    search:SetPoint("TOPLEFT", 0, 0)
    f.search = search
    local function Fight() return not ns.nextRuntime or ns.nextRuntime.inCombat() end
    local remember
    local function Sync() if C and not Fight() then remember:SetChecked(C.isTracking()) end end
    remember = ns:CreateCheckbox(f, "Remember the commands I use", C and C.isTracking(), function(on)
        if Fight() then
            remember:SetChecked(not on)                     -- (not in a fight: the switch springs back)
            return
        end
        if C then C.tracking(on) end
        Sync()                                              -- (what was saved: damaged settings keep it as it was)
        if f.Refresh then f.Refresh() end
    end)
    remember:SetPoint("TOPLEFT", 360, 0)
    remember:SetWidth(736 - 360)                            -- (14.0: to the page's edge, so a long label in your language is whole)
    f.remember = remember
    local note = f:CreateFontString(nil, "OVERLAY")
    ns:Font(note, 11)
    note:SetPoint("TOPLEFT", 0, -30)
    note:SetWidth(W)
    if note.SetJustifyH then note:SetJustifyH("LEFT") end
    ns:Paint(note, "SetTextColor", "dim")
    f.note = note
    local area, sheet = ns:ScrollArea(f, W, H - 56)
    area:SetPoint("TOPLEFT", 0, -52)
    local rows = {}
    f.rows = rows

    local draw
    local query = ""
    -- A click on line i: the left button puts the command in the chat box, the right one stars it.
    function f.Press(i, button)
        local row = rows[i]
        local path = row and rawget(row, "path")
        if not path or not C then return false end
        if button == "RightButton" then
            C.favorite(path)
            draw()
            return true
        end
        return C.prepare(path)
    end
    local function Row(i)
        local row = rows[i]
        if row then return row end
        row = CreateFrame("Button", nil, sheet)
        row:SetSize(W, ROW)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
        row.right = ns:NewText(row, 11, "RIGHT")
        row.right:SetPoint("RIGHT", -4, 0)
        row.right:SetWidth(math.floor(W * 0.6))                -- (14.0 polish: a long description is cut short in its row; the tooltip has it whole)
        ns:Paint(row.right, "SetTextColor", "dim")
        row.left = ns:NewText(row, 12, "LEFT")
        row.left:SetPoint("LEFT", 2, 0)
        row.left:SetPoint("RIGHT", row.right, "LEFT", -8, 0)
        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetTexture(ns.FLAT)
        ns:Paint(hl, "SetVertexColor", "@accent", 0.14)
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row:SetScript("OnClick", function(_, button) f.Press(i, button) end)
        row:SetScript("OnEnter", function(self)
            local r = rawget(self, "entry")
            if not r then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(ns:Tr(r.label))
            GameTooltip:AddLine(ns:Tr("Click to prepare; right-click to toggle favorite"), 1, 1, 1, true)
            GameTooltip:AddLine(ns:Tr(C.available(r) and "Available" or "Unavailable"), 0.7, 0.7, 0.7)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        rows[i] = row
        return row
    end
    draw = function()
        local lines = C and C.sections(query) or {}
        f.lines = lines
        for i, line in ipairs(lines) do
            local row = Row(i)
            row.path, row.entry = nil, nil
            if line.head then
                ns:Font(row.left, 12, true)
                ns:Paint(row.left, "SetTextColor", "@accent")
                row.left:SetText(ns:Tr(line.head))
                row.right:SetText("")
            else
                local r = line.entry
                row.path, row.entry = r.path, r
                ns:Font(row.left, 12)
                ns:Paint(row.left, "SetTextColor", "text")
                row.left:SetText(C.rowText(r, line.favorite))
                row.right:SetText(ns:Tr(r.label))
            end
            row:Show()
        end
        for i = #lines + 1, #rows do
            rows[i].path, rows[i].entry = nil, nil
            rows[i]:Hide()
        end
        area:SetContentHeight(#lines * ROW)
        if #lines == 0 then
            note:SetText(ns:Tr("No matching commands"))
        elseif Fight() then
            note:SetText(ns:Tr("Outside combat only"))
        else
            note:SetText(ns:Tr("Click a command to put it in the chat box (nothing runs until you press Enter); right-click to star it."))
        end
    end
    -- What the search box holds, and the list again.
    function f.Search(text)
        query = type(text) == "string" and text or ""
        draw()
    end
    search:HookScript("OnTextChanged", function(self) f.Search(self:GetText()) end)
    f.Refresh = function()
        Sync()
        draw()
    end
    return f, H
end
