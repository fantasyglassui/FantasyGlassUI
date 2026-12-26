-- Part of Fantasy Glass UI, kept in a second folder that the game loads only when it is needed (the
-- first time the options, the setup or the self-check is asked for). The main add-on shares its
-- table as the global FantasyGlassUI; everything here hangs off that.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end
local O = ns.optUI
local DESC, INSTANT = ns.featureDesc, ns.featureInstant
local LOCKED_HIDE, LOCKED_LABEL = O.LOCKED_HIDE, O.LOCKED_LABEL

-- The page a section of the settings window is shown on (12.0). At the top, where it is and a line on
-- what is in it; then its rows, one setting to a line with what it does and its switch or slider;
-- then its larger pieces (see Categories.lua): slices of the other pages, the frame and bar designers,
-- your lists and rules.

-- The "Send to" boxes of the mail section: a character's name for each kind of material.
local EXTRAS = {}
EXTRAS.mailTargets = function(parent)
    local f = CreateFrame("Frame", nil, parent)
    local title = f:CreateFontString(nil, "OVERLAY")
    ns:Font(title, 12, true)
    title:SetPoint("TOPLEFT", 0, 0)
    title:SetText(ns:Tr("Send to"))
    ns:Paint(title, "SetTextColor", "@accent")
    local LABEL = { cloth = "Cloth", leather = "Leather", ore = "Ore and stone", herbs = "Herbs", cooking = "Cooking ingredients",
        elemental = "Elemental", enchanting = "Enchanting materials", gems = "Gems", potions = "Potions and food" }
    f.boxes = {}
    local targets = ns.MailTargets and ns.MailTargets() or {}
    for i, sw in ipairs(ns.MAIL_SWITCHES or {}) do
        local kind = sw[2]
        local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
        local x, y = col * 245, -22 - row * 46
        local label = f:CreateFontString(nil, "OVERLAY")
        ns:Font(label, 11)
        label:SetPoint("TOPLEFT", x, y)
        label:SetText(ns:Tr(LABEL[kind]))
        ns:Paint(label, "SetTextColor", "dim")
        local box = ns:CreateEditBox(f, 230, 22, "a character's name")
        box:SetPoint("TOPLEFT", x, y - 16)
        box:SetText(targets[kind] or "")
        local function Save()
            local t = ns.MailTargets()
            local v = strtrim(box:GetText() or "")
            t[kind] = (v ~= "") and v or nil
        end
        box:HookScript("OnTextChanged", function(_, user) if user ~= false then Save() end end)
        box:HookScript("OnEditFocusLost", Save)
        box.kind = kind
        f.boxes[kind] = box
    end
    local h = 22 + math.ceil(#(ns.MAIL_SWITCHES or {}) / 3) * 46
    f.Refresh = function()
        local t = ns.MailTargets()
        for kind, box in pairs(f.boxes) do if not box:HasFocus() then box:SetText(t[kind] or "") end end
    end
    f:SetSize(736, h)
    return f, h
end
ns.FeatureExtras = EXTRAS
-- (12.3) The blocks lent from the older pages are laid out for 736 px. Each sits on a card with this
-- padding at either side, and the card stops this far short of the page's right; the window's least
-- width is worked out from these (Config.lua), so none is ever cut.
O.LEGACY_W, O.BLOCK_PAD, O.CARD_GAP = 736, 18, 12

-- A setting's name, whichever kind it is.
function O.RowLabel(name)
    local def = ns.settingRows[name]
    if def then return def.label end
    local label = ns.featureLabels and ns.featureLabels[name]
    return label and ((ns.aurasLocked and LOCKED_LABEL[name]) or label) or nil
end
function O.RowDesc(name)
    local def = ns.settingRows[name]
    return def and def.desc or DESC[name] or ""
end

local SLIDER_H, BUTTON_H, MIN_H, PAD = 66, 58, 58, 16     -- (12.3) a switch row grows with its description; the others are this tall
local NEST, MORE_H = 20, 44                               -- (14.0) how far a row under its own is set in; the "More..." line's height
local function Ind(row) return PAD + (row.indent or 0) end
local function BuildSections(page)
    page.rows = {}                                            -- every row, made once: { [name] = frame }
    page.boxes = {}                                           -- a feature's switch, by its key
    local area = page.area

    -- the top (12.3): where this is (12, secondary), its name (24), a line on what is in it, the All / On /
    -- Off filter at the title's right and the sample frames button under it. ("Reset ..." is in the
    -- window's footer, see Config.lua.)
    local crumb = page:CreateFontString(nil, "OVERLAY")
    ns:Font(crumb, 12)
    crumb:SetPoint("TOPLEFT", 0, 0)
    ns:Paint(crumb, "SetTextColor", "dim")
    local heading = page:CreateFontString(nil, "OVERLAY")
    ns:Font(heading, 24, true)
    heading:SetPoint("TOPLEFT", 0, -18)
    ns:Paint(heading, "SetTextColor", "text")
    heading:SetJustifyH("LEFT")
    if heading.SetWordWrap then heading:SetWordWrap(true) end      -- (a long title wraps under itself, clear of the filter)
    local newTag = ns.NewTag(page)
    newTag:SetPoint("TOPLEFT", heading, "TOPLEFT", 0, -8)          -- (put after the title's text by page.Show)
    local intro = page:CreateFontString(nil, "OVERLAY")
    ns:Font(intro, 13)
    intro:SetPoint("TOPLEFT", 0, -54)                              -- (moved under a title that wraps by page.Show)
    intro:SetWidth(520)
    intro:SetJustifyH("LEFT")
    ns:Paint(intro, "SetTextColor", "dim")
    page.heading, page.crumb, page.intro, page.newTag = heading, crumb, intro, newTag

    page.filter = "all"
    page.filterButtons = {}
    function page.DrawFilter()
        for mode, b in pairs(page.filterButtons) do
            ns:Paint(b, "SetBackdropBorderColor", (page.filter == mode) and "@accent" or "@border", 1)
        end
    end
    local function SetFilter(mode)
        page.filter = mode
        page.DrawFilter()
        if page.section then page.Show(page.section) end
    end
    local FILTER_W = 3 * 56 + 2 * 6                           -- (the filter's width, at the title's right)
    local prev
    for i = 3, 1, -1 do
        local mode = ({ "all", "on", "off" })[i]
        local b = ns:CreateButton(page, ({ "All", "On", "Off" })[i], 56, 24, function() SetFilter(mode) end)
        if prev then b:SetPoint("RIGHT", prev, "LEFT", -6, 0) else b:SetPoint("TOPRIGHT", page, "TOPRIGHT", -12, -14) end
        page.filterButtons[mode] = b
        prev = b
    end
    page.DrawFilter()
    local sampleBtn = ns:CreateButton(page, "", 170, 22, function()
        if ns.TogglePreview then ns:TogglePreview() end
        page.DrawSamples()
    end)
    sampleBtn:SetPoint("TOPRIGHT", page, "TOPRIGHT", -12, -48)
    O.Tip(sampleBtn, "Show sample frames", "Made-up party, raid and boss frames, bars and alerts, so you can see what you change. Click again to put them away.")
    local sampleNote = page:CreateFontString(nil, "OVERLAY")
    ns:Font(sampleNote, 12)
    sampleNote:SetPoint("TOPRIGHT", sampleBtn, "BOTTOMRIGHT", 0, -4)
    ns:Paint(sampleNote, "SetTextColor", "@accent")
    page.sampleButton = sampleBtn
    function page.DrawSamples()
        sampleBtn.text:SetText(ns:Tr(ns.previewing and "Hide sample frames" or "Show sample frames"))
        sampleNote:SetText(ns.previewing and ns:Tr("Showing sample frames") or "")
    end

    -- The card the rows sit in (rounded where the theme rounds, flat otherwise), one rule between rows.
    local function NewCard()
        local c = CreateFrame("Frame", nil, page, ns.template)
        c:SetBackdrop(ns.BACKDROP)
        ns:Paint(c, "SetBackdropColor", "card", 1)
        ns:Paint(c, "SetBackdropBorderColor", "rule", 1)
        c:SetFrameLevel(page:GetFrameLevel() or 1)
        if ns:CanRound() then
            ns:Round(c)
        elseif ns.StarcutWindow then                          -- (where the theme cannot round: the Starcut cut, small)
            pcall(ns.StarcutWindow, c, "tip")
        end
        c:Hide()
        return c
    end
    local card = NewCard()
    page.card = card
    page.blockCards = {}                                      -- a card behind each block of another page's settings
    page.lentFrames = {}
    local function RowWidth()
        local w = page.GetWidth and page:GetWidth()   -- (plain: our own page)
        return (type(w) == "number" and w > 300) and (w - O.CARD_GAP) or (O.LEGACY_W + 2 * O.BLOCK_PAD)
    end
    -- the height of a text: what the game says, or an estimate where it cannot (before it is drawn)
    local function TextHeight(fs, size, width)
        local h = fs.GetStringHeight and fs:GetStringHeight()
        if type(h) == "number" and h > 0 then return h end
        local scale = ns.fontScale or 1
        local chars = #(fs.GetText and fs:GetText() or "")
        local lines = math.max(1, math.ceil(chars * 0.5 * size * scale / math.max(80, width)))
        return lines * size * scale * 1.25
    end

    -- a slider or button row: its description sits at the right of the control, wraps, and the row grows to hold it
    local function GrowTo(row, desc, x, minH, top)
        local w = math.max(120, RowWidth() - x - PAD)
        desc:SetWidth(w)
        local dh = TextHeight(desc, 13, w)
        local h = math.max(minH, top + dh + 14)
        row:SetHeight(h)
        return h
    end

    -- (14.0) A row's explanation stands beside the settings window, level with the row, on the side with room: over the
    -- window it covered the rows and buttons near it (a long one, such as Look's, was pushed down over its own).
    function O.PlaceRowTip(row)
        GameTooltip:ClearAllPoints()
        local ok, wr, wl, rr, rl, we, te, ue, sw, tw = pcall(function()
            local win = O.frame
            return win:GetRight(), win:GetLeft(), row:GetRight(), row:GetLeft(), win:GetEffectiveScale(),
                   GameTooltip:GetEffectiveScale(), UIParent:GetEffectiveScale(), UIParent:GetRight(), GameTooltip:GetWidth()
        end)
        local plain = ok
        for _, v in ipairs({ wr or false, wl or false, rr or false, rl or false, we or false, te or false, ue or false, sw or false, tw or false }) do
            if type(v) ~= "number" or ns:IsSecret(v) then plain = false end
        end
        if not plain or te <= 0 then
            GameTooltip:SetPoint("BOTTOMLEFT", row, "TOPLEFT", 0, 4)
            return
        end
        -- in screen pixels: the window's sides, the tooltip's width and the screen's
        local winRight, winLeft, tipW, screenW, gap = wr * we, wl * we, tw * te, sw * ue, 8 * te
        if winRight + gap + tipW <= screenW then
            GameTooltip:SetPoint("TOPLEFT", row, "TOPRIGHT", ((wr - rr) * we + gap) / te, 0)
        elseif winLeft - gap - tipW >= 0 then
            GameTooltip:SetPoint("TOPRIGHT", row, "TOPLEFT", ((wl - rl) * we - gap) / te, 0)
        else
            GameTooltip:SetPoint("BOTTOMLEFT", row, "TOPLEFT", 0, 4)    -- (no room at either side: above the row, as before)
        end
    end

    -- Rows ---------------------------------------------------------------------------------------
    local function Hover(row, on)
        if on then row.wash:Show() else row.wash:Hide() end
    end
    local function Explain(row, tip)
        tip = tip or GameTooltip                             -- (14.5, idea 186: or the explanation kept open)
        local name = row.name
        tip:SetOwner(row, "ANCHOR_NONE")
        tip:AddLine(ns:Tr(O.RowLabel(name) or name))
        local desc = O.RowDesc(name)
        if desc ~= "" then tip:AddLine(ns:Tr(desc), 1, 1, 1, true) end
        local def = ns.settingRows[name]
        if def and def.detail then
            local ok, more = pcall(def.detail)
            if ok and type(more) == "string" then tip:AddLine(more, 0.8, 0.8, 0.8, true) end
        end
        for _, cond in pairs({ ns.settingsNest and ns.settingsNest[name] or false, ns.settingsDimBy and ns.settingsDimBy[name] or false }) do     -- (14.0)
            if cond and cond ~= (ns.featureNeeds and ns.featureNeeds[name]) and not ns:SettingsCondition(cond) then
                local key = cond:gsub("^!", "")
                local fmt = (cond:sub(1, 1) == "!") and "Has no effect while \"%s\" is on." or "Needs \"%s\" switched on."
                tip:AddLine(format(ns:Tr(fmt), ns:Tr(O.RowLabel(key) or key)), 1, 0.82, 0, true)
            end
        end
        if row.feature then
            local needs = ns.featureNeeds and ns.featureNeeds[name]
            if needs and not ns.db[needs] then
                tip:AddLine(format(ns:Tr("Needs \"%s\" switched on."), ns:Tr(O.RowLabel(needs) or needs)), 1, 0.82, 0, true)
            end
            tip:AddLine(ns:Tr(INSTANT[name] and "Takes effect at once." or "Takes effect after a /reload."), 0.6, 0.6, 0.6)
        end
        if tip == GameTooltip then tip:AddLine(ns:Tr("Right-click: keep this open."), 0.5, 0.5, 0.5) end     -- (14.5, idea 186)
        tip:Show()
        if tip == GameTooltip then O.PlaceRowTip(row) end
    end
    -- (14.5, idea 186) A right-click on a setting's row keeps its explanation open beside the window, at its foot,
    -- while the setting is changed (it follows the setting's value). A right-click on the row again lets it go; on
    -- another row, that one's is kept instead. It goes with the row or the window.
    local pinTip
    function O.PinExplain(row, again)
        if type(row) ~= "table" or not row.name then return nil end
        if not pinTip then
            pinTip = CreateFrame("GameTooltip", "FantasyGlassUIPinnedTip", O.frame, "GameTooltipTemplate")
            if ns.TooltipPanel then pcall(ns.TooltipPanel, pinTip) end
            local acc = 0
            pinTip:HookScript("OnUpdate", function(self, dt)
                acc = acc + (tonumber(dt) or 0)
                if acc < 0.5 or not self.row then return end
                acc = 0
                local now = ns.db[self.row.name]
                if now ~= self.value then self.value = now; O.PinExplain(self.row, true) end
            end)
        end
        if again ~= true and pinTip.row == row and ns.Yes(pinTip:IsShown()) then
            pinTip.row = nil
            pinTip:Hide()
            return false
        end
        pinTip.row, pinTip.value = row, ns.db[row.name]
        GameTooltip:Hide()
        Explain(row, pinTip)
        pinTip:AddLine(ns:Tr("Kept open. Right-click the setting again to let it go."), 0.5, 0.5, 0.5, true)
        pinTip:Show()
        pinTip:ClearAllPoints()
        local ok, wr, sw, tw, we, te, ue = pcall(function()
            return O.frame:GetRight(), UIParent:GetRight(), pinTip:GetWidth(), O.frame:GetEffectiveScale(), pinTip:GetEffectiveScale(), UIParent:GetEffectiveScale()
        end)
        local plain = ok
        for _, v in ipairs({ wr or false, sw or false, tw or false, we or false, te or false, ue or false }) do
            if type(v) ~= "number" or ns:IsSecret(v) then plain = false end
        end
        if not plain or wr * we + 8 * te + tw * te <= sw * ue then pinTip:SetPoint("BOTTOMLEFT", O.frame, "BOTTOMRIGHT", 8, 0)
        else pinTip:SetPoint("BOTTOMRIGHT", O.frame, "BOTTOMLEFT", -8, 0) end
        O.pinnedRow = row
        return true
    end
    local function Base(name, h)
        local row = CreateFrame("Button", nil, page)
        row:SetHeight(h)
        row.name = name
        row.wash = row:CreateTexture(nil, "BACKGROUND")
        row.wash:SetAllPoints()
        row.wash:SetTexture(ns.FLAT)
        ns:Paint(row.wash, "SetVertexColor", "select", 1)
        row.wash:Hide()
        row.line = row:CreateTexture(nil, "BORDER")
        row.line:SetTexture(ns.FLAT)
        row.line:SetHeight(1)
        row.line:SetPoint("TOPLEFT", PAD, 0)
        row.line:SetPoint("TOPRIGHT", -PAD, 0)
        ns:Paint(row.line, "SetVertexColor", "rule", 1)
        row.baseH = h
        row.Layout = function() row:SetHeight(h); return h end
        row:SetScript("OnEnter", function(self) Hover(self, true); Explain(self) end)
        row:SetScript("OnLeave", function(self) Hover(self, false); GameTooltip:Hide() end)
        row:HookScript("OnMouseUp", function(self, button) if button == "RightButton" then O.PinExplain(self) end end)     -- (14.5, idea 186)
        row:Hide()
        page.rows[name] = row
        return row
    end
    local function Words(row, name)
        row.words = strlower(ns:Tr(O.RowLabel(name) or name) .. " " .. ns:Tr(O.RowDesc(name)) .. " " .. name)
    end
    local function MakeSwitchRow(name, feature)
        local row = Base(name, MIN_H)
        row.feature = feature
        local def = ns.settingRows[name]
        row.title = row:CreateFontString(nil, "OVERLAY")
        ns:Font(row.title, 14)
        row.title:SetPoint("TOPLEFT", PAD, -14)
        row.title:SetJustifyH("LEFT")
        if row.title.SetWordWrap then row.title:SetWordWrap(false) end
        ns:Paint(row.title, "SetTextColor", "text")
        row.title:SetText(ns:Tr(O.RowLabel(name)))
        row.desc = row:CreateFontString(nil, "OVERLAY")
        ns:Font(row.desc, 13)
        row.desc:SetJustifyH("LEFT")
        row.desc:SetJustifyV("TOP")
        if row.desc.SetWordWrap then row.desc:SetWordWrap(true) end
        ns:Paint(row.desc, "SetTextColor", "dim")
        local text = ns:Tr(O.RowDesc(name))
        if feature and not INSTANT[name] then text = (text ~= "" and (text .. "  -  ") or "") .. ns:Tr("after /reload") end
        row.desc:SetText(text)
        row.reserve = PAD + 38 + PAD                          -- (the switch, and a button before it for a setting that opens more)
        if def and def.setup then
            local setup = ns:CreateButton(row, "Set up", 76, 24, function() def.setup() end)
            setup:SetPoint("RIGHT", row, "RIGHT", -(PAD + 38 + 12), 0)
            setup:HookScript("OnEnter", function() Hover(row, true); Explain(row) end)
            setup:HookScript("OnLeave", function() Hover(row, false); GameTooltip:Hide() end)
            row.setup = setup
            row.reserve = row.reserve + 76 + 12
        end
        row.Layout = function()
            local w = RowWidth() - Ind(row) - row.reserve
            row.title:SetWidth(w)
            row.desc:SetWidth(w)
            local th = TextHeight(row.title, 14, w)
            local dh = (text ~= "") and TextHeight(row.desc, 13, w) or 0
            row.title:ClearAllPoints()
            row.title:SetPoint("TOPLEFT", row, "TOPLEFT", Ind(row), -14)
            row.desc:ClearAllPoints()
            row.desc:SetPoint("TOPLEFT", row, "TOPLEFT", Ind(row), -(14 + th + 4))
            local h = math.max(MIN_H, 14 + th + ((dh > 0) and (4 + dh) or 0) + 14)
            row:SetHeight(h)
            return h
        end
        local sw = ns:CreateCheckbox(row, O.RowLabel(name), ns.db[name], function(v)
            ns.db[name] = v
            if feature then
                if INSTANT[name] then ns:ApplyInstant() else O.NeedReload(name) end
                if page.Dim then page.Dim() end
                if O.RefreshCounts then O.RefreshCounts() end
            else
                local def = ns.settingRows[name]
                if def and def.apply then pcall(def.apply, v) end
                if ns.ApplyInstant then pcall(ns.ApplyInstant, ns) end
                if page.Dim then page.Dim() end                   -- (14.0: the rows under it follow)
            end
            O.NoteChange()
        end)
        sw:SetWidth(sw.suiSwitch and 38 or 36)
        sw.label:Hide()
        sw:ClearAllPoints()
        sw:SetPoint("RIGHT", row, "RIGHT", -PAD, 0)
        sw.key, sw.row = name, row
        sw:HookScript("OnEnter", function() Hover(row, true); Explain(row) end)
        sw:HookScript("OnMouseUp", function(_, button) if button == "RightButton" then O.PinExplain(row) end end)     -- (14.5, idea 186)
        sw:HookScript("OnLeave", function() Hover(row, false); GameTooltip:Hide() end)
        row.switch = sw
        row:SetScript("OnClick", function() sw:Click() end)
        Words(row, name)
        sw.words = row.words
        if feature then page.boxes[name] = sw end
        return row
    end
    local function MakeSliderRow(name, def)
        local row = Base(name, SLIDER_H)
        local value = def.get and def.get() or tonumber(ns.db[name]) or def.default or def.min
        local syncing = false
        local s = ns:CreateSlider(row, def.label, def.min, def.max, def.step, value, "%d", function(v)
            if syncing then return end
            if def.set then def.set(v) else ns.db[name] = v end
            if def.apply then def.apply(v) end
            O.NoteChange()
        end, 300)
        s:SetPoint("TOPLEFT", PAD, -12)
        row.slider = s
        row.Sync = function()
            local v = def.get and def.get() or tonumber(ns.db[name]) or def.default or def.min
            syncing = true; pcall(s.SetValue, s, v); syncing = false
        end
        row.desc = row:CreateFontString(nil, "OVERLAY")
        ns:Font(row.desc, 13)
        row.desc:SetPoint("TOPLEFT", 352, -14)
        row.desc:SetJustifyH("LEFT")
        row.desc:SetJustifyV("TOP")
        if row.desc.SetWordWrap then row.desc:SetWordWrap(true) end
        ns:Paint(row.desc, "SetTextColor", "dim")
        row.desc:SetText(ns:Tr(def.desc or ""))
        row.Layout = function()
            s:ClearAllPoints()
            s:SetPoint("TOPLEFT", Ind(row), -12)
            return GrowTo(row, row.desc, 352, SLIDER_H, 14)
        end
        if s.slider then s.slider:HookScript("OnEnter", function() Hover(row, true); Explain(row) end); s.slider:HookScript("OnLeave", function() Hover(row, false); GameTooltip:Hide() end) end
        s.row = row
        Words(row, name)
        s.words = row.words
        return row
    end
    local function MediaNames(kind)
        local lib = ns.SharedMedia and ns.SharedMedia()
        if not lib then return nil end
        local ok, names = pcall(lib.List, lib, kind)
        return (ok and type(names) == "table") and names or {}
    end
    local function MakeButtonRow(name, def)
        local row = Base(name, BUTTON_H)
        local b
        local function Value()
            if def.get then return def.get() end
            local v = ns.db[name]
            if v == nil then v = def.default end
            return v
        end
        local function Draw()
            if def.kind == "cycle" then
                local v = Value()
                b.text:SetText(ns:Tr(def.label) .. ":  " .. ns:Tr((def.names and def.names[v]) or tostring(v)))
            elseif def.kind == "media" then
                b.text:SetText(ns:Tr(def.label) .. ":  " .. (ns.db[name] and tostring(ns.db[name]) or ns:Tr("ours")))
            else
                b.text:SetText(ns:Tr(def.label))
            end
        end
        b = ns:CreateButton(row, def.label, 290, 24, function(self, button)
            if def.kind == "cycle" then
                local at = 1
                for i, c in ipairs(def.choices) do if c == Value() then at = i end end
                at = (button == "RightButton") and ((at - 2) % #def.choices + 1) or (at % #def.choices + 1)
                if def.set then def.set(def.choices[at]) else ns.db[name] = def.choices[at] end
                if def.apply then def.apply() end
            elseif def.kind == "media" then
                local names = MediaNames(def.media)
                if names then
                    ns.db[name] = ns.NextChoice and ns.NextChoice(names, ns.db[name], button == "RightButton") or names[1]
                    if ns.Retheme then pcall(ns.Retheme, ns) end
                end
            elseif def.run then
                def.run(self)
            end
            Draw()
            O.NoteChange()
        end)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:SetPoint("TOPLEFT", PAD, -17)
        ns:Font(b.text, 12)
        b:HookScript("OnEnter", function() Hover(row, true); Explain(row) end)
        b:HookScript("OnLeave", function() Hover(row, false); GameTooltip:Hide() end)
        b.row = row
        row.button, row.Sync = b, Draw
        row.desc = row:CreateFontString(nil, "OVERLAY")
        ns:Font(row.desc, 13)
        row.desc:SetPoint("TOPLEFT", 332, -19)
        row.desc:SetJustifyH("LEFT")
        row.desc:SetJustifyV("TOP")
        if row.desc.SetWordWrap then row.desc:SetWordWrap(true) end
        row.Layout = function()
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", Ind(row), -17)
            return GrowTo(row, row.desc, 332, BUTTON_H, 19)
        end
        ns:Paint(row.desc, "SetTextColor", "dim")
        local desc = def.desc or ""
        if def.kind == "media" and not (ns.SharedMedia and ns.SharedMedia()) then desc = "No add-on here brings LibSharedMedia, so there is nothing to choose from yet." end
        row.desc:SetText(ns:Tr(desc))
        Draw()
        Words(row, name)
        b.words = row.words
        return row
    end

    -- (14.0) a choice made in one click: a button for each, the one in use lit, and "Back" when the def has one
    -- (the Look presets). Its words say which is in use, or "Your own".
    local function MakeChoiceRow(name, def)
        local row = Base(name, BUTTON_H)
        row.chips = {}
        local n = #def.choices + (def.back and 1 or 0)
        local gap = 6
        local w = math.floor((290 - gap * (n - 1)) / n)
        local function Now() local ok, v = pcall(def.get); return ok and v or nil end
        local function Draw()
            local now = Now()
            for i, c in ipairs(def.choices) do ns:Paint(row.chips[i], "SetBackdropBorderColor", (c == now) and "@accent" or "@border", 1) end
            if row.back then row.back:SetAlpha((def.canBack and def.canBack()) and 1 or 0.45) end
            local said = ns:Tr((def.names and def.names[now or "CUSTOM"]) or tostring(now))
            row.desc:SetText(ns:Tr(def.desc or "") .. "  " .. format(ns:Tr("Now: %s."), said))
        end
        local function Pick(v)
            if v == "BACK" then
                if not (def.canBack and def.canBack()) then return end
                pcall(def.back)
            else
                pcall(def.set, v)
            end
            if def.apply then pcall(def.apply) end
            Draw()
            if page.Dim then page.Dim() end
            O.NoteChange()
        end
        local function Hook(b)
            b:HookScript("OnEnter", function() Hover(row, true); Explain(row) end)
            b:HookScript("OnLeave", function() Hover(row, false); GameTooltip:Hide() end)
            b.row = row
            ns:Font(b.text, 12)
        end
        for i, c in ipairs(def.choices) do
            local b = ns:CreateButton(row, (def.names and def.names[c]) or c, w, 24, function() Pick(c) end)
            Hook(b)
            row.chips[i] = b
        end
        if def.back then
            row.back = ns:CreateButton(row, def.backLabel or "Back", w, 24, function() Pick("BACK") end)
            Hook(row.back)
        end
        row.desc = row:CreateFontString(nil, "OVERLAY")
        ns:Font(row.desc, 13)
        row.desc:SetPoint("TOPLEFT", 332, -19)
        row.desc:SetJustifyH("LEFT")
        row.desc:SetJustifyV("TOP")
        if row.desc.SetWordWrap then row.desc:SetWordWrap(true) end
        ns:Paint(row.desc, "SetTextColor", "dim")
        row.Layout = function()
            local all = {}
            for _, b in ipairs(row.chips) do all[#all + 1] = b end
            if row.back then all[#all + 1] = row.back end
            -- (14.5) each as wide as its label (four looks and Back share the 290), narrowing together when they must
            local wants = {}
            for i, b in ipairs(all) do wants[i] = math.max(36, (O.LabelWidth and O.LabelWidth(b) or w) + 14) end
            local widths = O.RowWidths and O.RowWidths(wants, 290, gap, 30) or {}
            local x = 0
            for i, b in ipairs(all) do
                local bw = widths[i] or w
                b:SetWidth(bw)
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT", Ind(row) + x, -17)
                x = x + bw + gap
            end
            row.chipWidths = widths
            return GrowTo(row, row.desc, 332, BUTTON_H, 19)
        end
        -- the settings window's keys: Enter and Space step to the next look, Left and Right step either way
        row.button = { GetScript = function()
            return function(_, button)
                local at = 0
                local now = Now()
                for i, c in ipairs(def.choices) do if c == now then at = i end end
                if button == "RightButton" then at = (at <= 1) and #def.choices or (at - 1) else at = at % #def.choices + 1 end
                Pick(def.choices[at])
            end
        end }
        row.Sync = Draw
        Draw()
        Words(row, name)
        for _, b in ipairs(row.chips) do b.words = row.words end
        if row.back then row.back.words = row.words end
        return row
    end

    -- (16.2) a checklist: one chip per switch, lit when that switch is on; clicking a chip turns that one switch on or off.
    -- The chips wrap onto more lines when they need the room. Its words name every switch, so old names still find it.
    local function MakeMultiRow(name, def)
        local row = Base(name, BUTTON_H)
        row.chips = {}
        local function On(k)
            local v = ns.db[k]
            if v == nil and ns.defaults then v = ns.defaults[k] end
            return v == true
        end
        local function Draw()
            local n, names = 0, {}
            for i, o in ipairs(def.options) do
                local on = On(o[1])
                ns:Paint(row.chips[i], "SetBackdropBorderColor", on and "@accent" or "@border", 1)
                row.chips[i]:SetAlpha(on and 1 or 0.7)
                if on then n = n + 1; names[#names + 1] = ns:Tr(o[2]) end
            end
            row.desc:SetText(ns:Tr(def.label) .. ".  " .. ns:Tr(def.desc or "") .. "  " .. format(ns:Tr("On: %s."), n > 0 and table.concat(names, ", ") or ns:Tr("none")))
        end
        local function Toggle(k)
            local v = not On(k)
            ns.db[k] = v
            if ns.featureLabels[k] and not ns.settingRows[k] then
                if INSTANT[k] then ns:ApplyInstant() else O.NeedReload(k) end
            elseif def.apply then pcall(def.apply, v) end
            Draw()
            if page.Dim then page.Dim() end
            if O.RefreshCounts then O.RefreshCounts() end
            O.NoteChange()
        end
        for i, o in ipairs(def.options) do
            local b = ns:CreateButton(row, o[2], 80, 22, function() Toggle(o[1]) end)
            ns:HookScriptOn("Settings", b, "OnEnter", function() Hover(row, true); Explain(row) end)
            ns:HookScriptOn("Settings", b, "OnLeave", function() Hover(row, false); GameTooltip:Hide() end)
            b.row, b.key = row, o[1]
            ns:Font(b.text, 12)
            row.chips[i] = b
        end
        row.desc = row:CreateFontString(nil, "OVERLAY")
        ns:Font(row.desc, 13)
        row.desc:SetPoint("TOPLEFT", 332, -19)
        row.desc:SetJustifyH("LEFT")
        row.desc:SetJustifyV("TOP")
        if row.desc.SetWordWrap then row.desc:SetWordWrap(true) end
        ns:Paint(row.desc, "SetTextColor", "dim")
        row.Layout = function()
            local x, y, gap = 0, 0, 5
            for _, b in ipairs(row.chips) do
                local bw = math.min(290, math.max(40, (O.LabelWidth and O.LabelWidth(b) or 60) + 14))
                if x > 0 and x + bw > 290 then x, y = 0, y + 26 end
                b:SetWidth(bw)
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT", Ind(row) + x, -17 - y)
                x = x + bw + gap
            end
            return GrowTo(row, row.desc, 332, 17 + y + 22 + 12, 19)
        end
        row.button = { GetScript = function() return function() if row.chips[1] then row.chips[1]:Click() end end end }
        row.Sync = Draw
        Draw()
        Words(row, name)
        for _, b in ipairs(row.chips) do b.words = row.words end
        return row
    end

    -- Index settings without constructing frames. A row is built on first display and reused.
    local indexed = {}
    local function RowExists(name)
        return ns.settingRows[name] ~= nil or (not (ns.aurasLocked and LOCKED_HIDE[name]) and ns.featureLabels[name] ~= nil)
    end
    local function IsSwitch(name)
        local def = ns.settingRows[name]
        return RowExists(name) and (not def or def.kind == "check")
    end
    local function EnsureRow(name, sec)
        local row = page.rows[name]
        if not row and RowExists(name) then
            local def = ns.settingRows[name]
            if not def then row = MakeSwitchRow(name, true)
            elseif def.kind == "check" then row = MakeSwitchRow(name, false)
            elseif def.kind == "slider" then row = MakeSliderRow(name, def)
            elseif def.kind == "choice" then row = MakeChoiceRow(name, def)
            elseif def.kind == "multi" then row = MakeMultiRow(name, def)
            else row = MakeButtonRow(name, def) end
        end
        if row then
            row.section = sec
            local control = row.switch or row.slider or row.button
            if control then control.section = sec end
        end
        return row
    end
    page.EnsureRow = EnsureRow
    ns.indexingTab = "sections"
    for _, cat in ipairs(ns.settingsCategories) do
        for _, sec in ipairs(cat.sections or {}) do
            for _, name in ipairs(sec.rows) do
                if RowExists(name) and not indexed[name] then
                    indexed[name] = true
                    local def = ns.settingRows[name]
                    local label = O.RowLabel(name)
                    local words = strlower(ns:Tr(label) .. " " .. ns:Tr(O.RowDesc(name)) .. " " .. O.RowDesc(name) .. " " .. name)
                    local meta = { name = name, key = name, section = sec, words = words, deferredSetting = true }
                    ns:IndexOption(label, meta)
                    if def and def.kind == "choice" then
                        for _, choice in ipairs(def.choices) do ns:IndexOption((def.names and def.names[choice]) or choice, meta) end
                        if def.back then ns:IndexOption(def.backLabel or "Back", meta) end
                    end
                    if def and def.kind == "multi" then               -- (16.2) each switch it holds, by its own name and its old one
                        for _, o in ipairs(def.options) do
                            ns:IndexOption(o[2], meta)
                            local old = ns.featureLabels[o[1]] or (ns.settingRows[o[1]] and ns.settingRows[o[1]].label)
                            if old then ns:IndexOption(old, meta) end
                        end
                    end
                    if name == "plateStack16" then                    -- (16.2) the retired game tweak's name still finds the setting that took over
                        local old = ns.featureLabels.tweakPlateStack or (ns.settingRows.tweakPlateStack and ns.settingRows.tweakPlateStack.label)
                        if old then ns:IndexOption(old, meta) end
                    end
                    if def and def.kind == "cycle" and ns.MERGED_PAIRS and ns.MERGED_PAIRS[name] then
                        local p = ns.MERGED_PAIRS[name]
                        for _, k in ipairs({ p.a, p.b }) do
                            local old = ns.featureLabels[k] or (ns.settingRows[k] and ns.settingRows[k].label)
                            if old then ns:IndexOption(old, meta) end
                        end
                    end
                    if def and def.setup then ns:IndexOption("Set up", meta) end
                end
            end
        end
    end
    ns.indexingTab = nil

    -- a switch whose parent is off is dimmed (it can still be set, ready for when the parent is on)
    -- (14.0) and a row under its own (ns.settingsNest), or one that another setting makes moot (ns.settingsDimBy), likewise
    function page.Dim()
        local needs = ns.featureNeeds or {}
        local nest, by = ns.settingsNest or {}, ns.settingsDimBy or {}
        for name, row in pairs(page.rows) do
            if row.SetAlpha then
                local parent = row.feature and needs[name]
                local off = (parent and not ns.db[parent]) or not ns:SettingsCondition(nest[name]) or not ns:SettingsCondition(by[name])
                row:SetAlpha(off and 0.5 or 1)
            end
        end
    end

    -- (14.0) "More...": a section with `fold` shows its first rows, and the rest after one click. The search, the On and
    -- Off filter and a row found from elsewhere open it. Made when first needed, so the search never lists it.
    page.unfolded = {}
    local function MoreRow()
        local row = page.rows.__more
        if row then return row end
        row = Base("__more", MORE_H)
        row.text = row:CreateFontString(nil, "OVERLAY")
        ns:Font(row.text, 13, true)
        row.text:SetPoint("LEFT", row, "LEFT", PAD, 0)
        ns:Paint(row.text, "SetTextColor", "@accent")
        row:SetScript("OnEnter", function(self) Hover(self, true) end)
        row:SetScript("OnClick", function() page.ToggleFold() end)
        row.button = { GetScript = function() return function() page.ToggleFold() end end }
        row.suiNoStep = true
        row.Layout = function() row:SetHeight(MORE_H); return MORE_H end
        row.Sync = function() end
        return row
    end
    function page.ToggleFold()
        local sec = page.section
        if not (sec and sec.foldAt) then return end
        page.unfolded[sec.id] = (not page.unfolded[sec.id]) or nil
        page.Show(sec, true)
    end
    -- Open the fold when `row` (a row, or a control of one) is under it.
    function O.UnfoldFor(sec, row)
        if type(sec) ~= "table" or not sec.foldAt or type(row) ~= "table" then return false end
        local name = rawget(row, "name") or (type(rawget(row, "row")) == "table" and rawget(row.row, "name")) or rawget(row, "key")
        for i, r in ipairs(sec.rows or {}) do
            if r == name and i > sec.foldAt then page.unfolded[sec.id] = true; return true end
        end
        return false
    end

    -- Blocks -------------------------------------------------------------------------------------
    -- Each block is lent to the section while it shows, and given back when another is chosen.
    local lent = {}
    local function GiveBack()
        for i = #lent, 1, -1 do pcall(lent[i]); lent[i] = nil end
    end
    local function Wheel(inner)                               -- (the wheel over a block scrolls the whole section)
        if not inner.suiOwnWheel then inner.suiOwnWheel = inner:GetScript("OnMouseWheel") or false end
        inner:SetScript("OnMouseWheel", function(_, delta) area:Scroll(-(tonumber(delta) or 0) * 42) end)
        return function() inner:SetScript("OnMouseWheel", inner.suiOwnWheel or nil) end
    end
    local BX, BY = O.BLOCK_PAD, 14                            -- (12.3) a block's padding inside its card
    local function BW() return math.max(300, RowWidth() - 2 * BX) end
    local function Lend(frame, y, height)
        local parent = frame:GetParent()
        local points = {}
        local n = tonumber(frame.GetNumPoints and frame:GetNumPoints()) or 0
        for i = 1, n do points[i] = { frame:GetPoint(i) } end
        local shown = frame.IsShown and frame:IsShown()
        local w0, h0 = frame.GetWidth and frame:GetWidth(), frame.GetHeight and frame:GetHeight()
        frame:SetParent(page)
        frame.lentTo = page
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", page, "TOPLEFT", BX, y)
        if height and frame.SetHeight then frame:SetHeight(height) end
        frame:Show()
        page.lentFrames[#page.lentFrames + 1] = frame
        lent[#lent + 1] = function()
            frame.lentTo = nil
            frame:SetParent(parent)
            frame:ClearAllPoints()
            for _, p in ipairs(points) do frame:SetPoint(unpack(p)) end
            if type(w0) == "number" and type(h0) == "number" and w0 > 0 and h0 > 0 and frame.SetSize then frame:SetSize(w0, h0) end
            if not shown then frame:Hide() end
        end
    end
    local hidden = {}                                         -- headings hidden while the section shows (its own name)
    local function HideHead(sheet, title)
        for _, h in ipairs(rawget(sheet, "allHeads") or {}) do
            if h.text == title and h.fs and h.fs.Hide then
                h.fs:Hide()
                hidden[#hidden + 1] = h.fs
            end
        end
    end
    local function HostBlock(block, y, sec)
        local host = O.EnsureHost and O.EnsureHost(block.host) or O.pages[block.host]
        if not host or not host.area then return 0 end
        local sheet = host.sheet
        local top, height = O.Band(sheet, block.from, block.to)
        if not top then return 0 end
        if block.from == sec.title then HideHead(sheet, block.from) end
        local inner = host.area
        Lend(inner, y, height)
        inner:SetWidth(BW())
        sheet:SetWidth(BW())                                  -- (the lent page follows the card's width: the theme grid reflows)
        if sheet.FollowWidth then pcall(sheet.FollowWidth, BW()) end
        inner:SetBand(top, height)
        lent[#lent + 1] = Wheel(inner)
        lent[#lent + 1] = function() inner:SetBand(nil) end
        if host.Refresh then pcall(host.Refresh) end
        page.shownHosts[block.host] = true
        return height
    end
    -- the frame and bar designers: a row of buttons to choose between them, then the one chosen
    local chips = {}
    local function Chip(i)
        local b = chips[i]
        if not b then
            b = ns:CreateButton(page, "", 100, 22, function(self) if self.pick then self.pick() end end)
            ns:Font(b.text, 11)
            chips[i] = b
        end
        return b
    end
    local function BarsBlock(block, y)
        local host = O.EnsureHost and O.EnsureHost("bars") or O.pages.bars
        local T = ns.barsPage
        if not (host and host.area and T) then return 0 end
        local items, at = host.sheet.navItems or {}, {}
        local nBars = (type(ns.barHandles) == "table") and #ns.barHandles or 0
        if T.empty then nBars = 0 end
        for i, item in ipairs(items) do
            local t = item.title
            if block.bars == "bars" then if i <= nBars then at[#at + 1] = i end
            elseif block.bars == "frames" then
                if i > nBars and t ~= "Nameplates" and t ~= "Raid frames" then at[#at + 1] = i end
            elseif t == block.bars then at[#at + 1] = i end
        end
        if #at == 0 then return 0 end
        local h = 0
        if #at > 1 then
            local x, row = BX, 0
            for n, i in ipairs(at) do
                local b = Chip(n)
                b.text:SetText(ns:Tr(items[i].title))
                local w = b.text.GetStringWidth and b.text:GetStringWidth()
                if type(w) ~= "number" or w <= 0 then w = #ns:Tr(items[i].title) * 7 end
                w = math.floor(w + 20)
                if x + w > BX + BW() then x = BX; row = row + 1 end
                b:SetWidth(w)
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT", page, "TOPLEFT", x, y - row * 26)
                b:Show()
                page.lentFrames[#page.lentFrames + 1] = b
                b.pick = function()
                    host.sheet.NavSelect(i)
                    for k = 1, #at do
                        local c = chips[k]
                        if k == n then ns:Paint(c, "SetBackdropBorderColor", "@accent", 1) else ns:Paint(c, "SetBackdropBorderColor", "@border", 1) end
                    end
                end
                x = x + w + 6
                lent[#lent + 1] = function() b:Hide() end
            end
            h = (row + 1) * 26 + 8
            page.chipCount = #at
            chips[1].pick()
        else
            host.sheet.NavSelect(at[1])
        end
        local inner = host.area
        Lend(inner, y - h, 540)
        inner:SetWidth(BW())
        inner:SetBand(0, 540)
        lent[#lent + 1] = Wheel(inner)
        page.shownHosts.bars = true
        return h + 540
    end
    local extras = {}
    page.extras = extras
    local function ToolBlock(frame, y)
        if not frame then return 0 end
        Lend(frame, y)
        if frame.Refresh then pcall(frame.Refresh) end
        local h = frame.GetHeight and frame:GetHeight()   -- (plain: our own window)
        return (type(h) == "number" and h > 0) and h or 200
    end
    local function BlockRaw(block, y, sec)
        if block.host then return HostBlock(block, y, sec)
        elseif block.bars then return BarsBlock(block, y)
        elseif block.list then
            if O.EnsureHost then O.EnsureHost("tools") end
            return ToolBlock(ns.toolsPage and ns.toolsPage.GetBlock("list", block.list), y)
        elseif block.rule then
            if O.EnsureHost then O.EnsureHost("tools") end
            return ToolBlock(ns.toolsPage and ns.toolsPage.GetBlock("rule", block.rule), y)
        elseif block.extra and EXTRAS[block.extra] then
            local e = extras[block.extra]
            if not e then
                local f, h = EXTRAS[block.extra](page)
                e = { frame = f, height = h }
                extras[block.extra] = e
            end
            e.frame:ClearAllPoints()
            e.frame:SetPoint("TOPLEFT", page, "TOPLEFT", BX, y)
            if e.frame.Refresh then e.frame.Refresh() end
            e.frame:Show()
            page.lentFrames[#page.lentFrames + 1] = e.frame
            lent[#lent + 1] = function() e.frame:Hide() end
            return e.height
        end
        return 0
    end

    -- (12.3) what another page makes is shown on a card of its own, as the rows above
    local function Block(block, y, sec)
        local h = BlockRaw(block, y - BY, sec)
        if not (h and h > 0) then return h end
        page.blockUsed = page.blockUsed + 1
        page.blockInner = { left = BX, top = BY, width = BW() }
        local c = page.blockCards[page.blockUsed]
        if not c then c = NewCard(); page.blockCards[page.blockUsed] = c end
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", page, "TOPLEFT", 0, y)
        c:SetPoint("TOPRIGHT", page, "TOPRIGHT", -O.CARD_GAP, y)
        c:SetHeight(h + 2 * BY)
        c:Show()
        return h + 2 * BY
    end

    -- Showing a section ----------------------------------------------------------------------------
    -- Simple settings: a section's everyday switches, and its other rows.
    function page.RowShown(name)
        if ns:FeatureHidden(name) then return false end
        if ns:SettingsSimple() and not ns:ReforgedFocusedFeature(name) then return false end
        if ns.settingRows[name] then return true end
        return not ns:SettingsSimple() or ns.simpleFeatures[name] == true
    end
    -- (14.5, idea 189) the line under a section's title: the category's, and on Themes the theme in use's why
    -- ("Wearing Frost because: ..."), as the picker's preview says it
    function O.SectionIntro(sec)
        local text = ns:Tr(sec and sec.category and sec.category.desc or "")
        if sec and ns.SettingsSection and sec == ns:SettingsSection("look:Themes") and ns.ThemeReason then
            local ok, r = pcall(ns.ThemeReason, ns)
            if ok and type(r) == "table" and type(r.line) == "string" and r.line ~= "" then text = (text ~= "" and (text .. "\n") or "") .. r.line end
        end
        return text
    end
    function page.Show(sec, keepScroll)                       -- (keepScroll: laid out again where it is, for a new width)
        local was = keepScroll and area.offset or 0
        GiveBack()
        page.focused = nil
        if page.focusRing then page.focusRing:Hide() end
        for _, fs in ipairs(hidden) do fs:Show() end
        hidden = {}
        for _, row in pairs(page.rows) do row:Hide() end
        page.shownHosts, page.chipCount = {}, 0
        page.lentFrames = {}                                  -- (what the blocks put on the page, for the width test)
        if page.section ~= sec then page.filter = "all"; page.DrawFilter() end
        page.section, page.category = sec, sec.category
        card:Hide()
        for _, c in ipairs(page.blockCards) do c:Hide() end
        page.blockUsed = 0
        crumb:SetText(ns:Tr(sec.category.title))
        heading:SetText(ns:Tr(sec.title))
        newTag:SetShown(ns:SectionIsNew(sec))
        ns:SeeSection(sec)
        intro:SetText(O.SectionIntro and O.SectionIntro(sec) or ns:Tr(sec.category.desc or ""))     -- (14.5, idea 189: Themes says why)
        local resetBtn = O.resetButton
        if resetBtn then
            resetBtn.suiFull = format(ns:Tr("Reset %s to how it came"), ns:Tr(sec.category.title))
            resetBtn.text:SetText(resetBtn.suiFull)
            resetBtn.suiArmed, resetBtn.suiLabel = false, nil
            local w = resetBtn.text.GetStringWidth and resetBtn.text:GetStringWidth()
            if type(w) == "number" and w > 0 then resetBtn:SetWidth(math.min(260, math.floor(w + 24))) end
            resetBtn:SetShown(not sec.category.noReset and #(sec.category.sections or {}) > 0 and O.CategoryHasSettings(sec.category))
            if O.LayoutFooter then O.LayoutFooter() end           -- (in a narrow window the label is cut to "Reset")
        end
        sampleBtn:SetShown(sec.category.samples and ns.TogglePreview ~= nil)
        page.DrawSamples()
        -- the title keeps clear of the All / On / Off filter at its right (and the NEW tag after it): a long
        -- one wraps, and the line under it and the card move down
        local hasFilter = false
        for _, name in ipairs(sec.rows or {}) do
            if IsSwitch(name) and page.RowShown(name) then hasFilter = true; break end
        end
        local tagW = 0
        if newTag:IsShown() then
            local w = newTag:GetWidth()   -- (plain: our own tag)
            tagW = ((type(w) == "number" and w > 0) and w or 34) + 10
        end
        local right = math.max(hasFilter and FILTER_W or 0, sampleBtn:IsShown() and (sampleBtn:GetWidth() or 170) or 0)   -- (the filter, and the sample frames button under it)
        local headW = math.max(160, RowWidth() - ((right > 0) and (right + 16) or 0) - tagW)
        heading:SetWidth(headW)
        local textW = heading.GetStringWidth and heading:GetStringWidth()
        textW = (type(textW) == "number" and textW > 0) and math.min(textW, headW) or headW
        newTag:ClearAllPoints()
        newTag:SetPoint("TOPLEFT", heading, "TOPLEFT", math.floor(textW + 10), -8)
        local headH = TextHeight(heading, 24, headW)
        local introY = -math.max(54, 18 + math.ceil(headH) + 8)
        intro:ClearAllPoints()
        intro:SetPoint("TOPLEFT", page, "TOPLEFT", 0, introY)
        page.headWidth, page.headHeight, page.introY, page.filterWidth = headW, headH, introY, FILTER_W
        -- the line under the title keeps clear of the sample frames button, and the card starts under it
        local introW = math.min(520, RowWidth() - (sampleBtn:IsShown() and (170 + 24) or 0))
        intro:SetWidth(introW)
        page.introWidth = introW
        local introH = (sec.category.desc and sec.category.desc ~= "") and TextHeight(intro, 13, introW) or 0
        local top = math.min(-92, introY - introH - 16)
        local y = top
        local shown, switches = {}, 0
        local foldAt = sec.foldAt
        local open = not foldAt or page.unfolded[sec.id] or page.filter ~= "all"
        local folded, past, placed = 0, 0, {}
        for i, name in ipairs(sec.rows) do
            local eligible = RowExists(name) and page.RowShown(name)
            local under = foldAt and i > foldAt and eligible
            if under then past = past + 1 end
            if under and not open then
                folded = folded + 1
            elseif eligible then
                local isSwitch = IsSwitch(name)
                if isSwitch then switches = switches + 1 end
                local off = isSwitch and page.filter ~= "all" and ((ns.db[name] and true or false) ~= (page.filter == "on"))
                if not off then
                    local row = EnsureRow(name, sec)
                    row:ClearAllPoints()
                    row:SetPoint("TOPLEFT", page, "TOPLEFT", 0, y)
                    row:SetPoint("RIGHT", page, "RIGHT", -12, 0)
                    if row.switch then row.switch:SetChecked(ns.db[name]) end
                    if row.Sync then row.Sync() end
                    row.line:SetShown(#shown > 0)
                    local own = ns.settingsNest and ns.settingsNest[name]           -- (14.0) set in under its own row
                    own = own and own:gsub("^!", "")
                    row.indent = (own and placed[own]) and NEST or 0
                    if row.indent > 0 and not row.nestMark then
                        row.nestMark = row:CreateTexture(nil, "BORDER")
                        row.nestMark:SetTexture(ns.FLAT)
                        row.nestMark:SetWidth(2)
                        row.nestMark:SetPoint("TOPLEFT", PAD + 4, -12)
                        row.nestMark:SetPoint("BOTTOMLEFT", PAD + 4, 12)
                        ns:Paint(row.nestMark, "SetVertexColor", "@accent", 0.45)
                    end
                    if row.nestMark then row.nestMark:SetShown(row.indent > 0) end
                    placed[name] = true
                    -- (12.1) "Bigger controls": taller lines and larger switches and buttons
                    local big = ns.db.bigControls
                    local h = row.Layout() + (big and 12 or 0)
                    row:SetHeight(h)
                    local control = row.switch or row.button or (row.slider and row.slider.slider)
                    if control and control.SetScale then control:SetScale(big and 1.35 or 1) end
                    row:Show()
                    y = y - h
                    shown[#shown + 1] = name
                end
            end
        end
        if foldAt and page.filter == "all" and past > 0 then               -- (14.0) the "More..." line, or "Fewer" when open
            local more = MoreRow()
            more.text:SetText(open and ns:Tr("Fewer") or (ns:Tr("More…") .. "  (" .. folded .. ")"))
            more:ClearAllPoints()
            more:SetPoint("TOPLEFT", page, "TOPLEFT", 0, y)
            more:SetPoint("RIGHT", page, "RIGHT", -12, 0)
            more.line:SetShown(#shown > 0)
            local h = more.Layout()
            more:Show()
            y = y - h
            shown[#shown + 1] = "__more"
        end
        for _, b in pairs(page.filterButtons) do b:SetShown(switches > 0) end
        if #shown > 0 then
            card:ClearAllPoints()
            card:SetPoint("TOPLEFT", page, "TOPLEFT", 0, top)
            card:SetPoint("TOPRIGHT", page, "TOPRIGHT", -12, top)
            card:SetHeight(top - y)
            card:Show()
        end
        page.shownKeys = shown
        if #shown > 0 then y = y - 18 end
        for _, block in ipairs(sec.blocks or {}) do
            local h = Block(block, y, sec)
            if h and h > 0 then y = y - h - 18 end
        end
        if #shown == 0 and #(sec.blocks or {}) == 0 then
            y = y - 10
        end
        page.Dim()
        page.contentHeight = -y + 20
        area:SetContentHeight(page.contentHeight)
        area:ScrollTo(was)
        if ns.db and ns.KeysOn("keyNav") and not keepScroll and #shown > 0 then page.Focus(1) end      -- (14.5) the ring shows at once: you always see where the keys are
        return #shown
    end
    page.GiveBack = GiveBack

    -- Moving through the settings with the keyboard (12.1, "Hands and keys") ---------------------------------
    -- The focus is a ring round one line; Tab and the arrows move it, Space and Enter use it, Left
    -- and Right move a slider or step a choice. Page Up and Page Down go to the section before or after.
    local focusRing = CreateFrame("Frame", nil, page, ns.template)
    focusRing:SetBackdrop({ edgeFile = ns.FLAT, edgeSize = 2 })
    ns:Paint(focusRing, "SetBackdropBorderColor", "@accent", 1)
    focusRing:SetFrameLevel((page:GetFrameLevel() or 1) + 20)
    focusRing:Hide()
    page.focusRing = focusRing
    function page.Focus(i)
        local list = page.shownKeys or {}
        if #list == 0 then focusRing:Hide(); page.focused = nil; return nil end
        i = ((i - 1) % #list) + 1
        page.focused = i
        local row = page.rows[list[i]]
        focusRing:ClearAllPoints()
        focusRing:SetPoint("TOPLEFT", row, "TOPLEFT", -3, 3)
        focusRing:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 3, -3)
        focusRing:Show()
        local top, mine = page:GetTop(), row:GetTop()
        if type(top) == "number" and type(mine) == "number" then area:ScrollToShow(top - mine - 12, (row:GetHeight() or 40) + 24) end
        if ns.db and ns.KeysOn("keyNavSay") and ns.Speak then page.SayRow(list[i], i, #list) end      -- (14.5) each setting said as the keys reach it (15.0: and where, in screen reader mode)
        return list[i]
    end
    -- (14.5) What is said for a line: its name, and on or off, or its value.
    function page.SayRow(name, at, of)
        local label = name == "__more" and ns:Tr("More...") or ns:Tr(O.RowLabel(name) or name)
        local def, state = ns.settingRows[name], nil
        local row = page.rows[name]
        if row and row.switch then state = ns:Tr(ns.db[name] and "on" or "off")
        elseif def and (def.kind == "slider" or def.kind == "cycle") then
            local v = def.get and def.get() or ns.db[name]
            if v == nil then v = def.default end
            if v ~= nil then state = ns:Tr((def.names and def.names[v]) or tostring(v)) end
        end
        local text = ns.FocusSpeech and ns.FocusSpeech(label, state) or label
        if ns.db.screenReader and at and of then text = format(ns:Tr("%s, %d of %d"), text, at, of) end      -- (15.0)
        if ns.StopReading then pcall(ns.StopReading, ns) end
        ns:Speak(text)
        return text
    end
    function page.Use(step)
        local list = page.shownKeys or {}
        local name = page.focused and list[page.focused]
        local row = name and page.rows[name]
        if not row then return false end
        if step then                                          -- Left / Right
            if row.slider and row.slider.slider then
                local s = row.slider.slider
                local def = ns.settingRows[name]
                local v = tonumber(s:GetValue()) or def.min
                s:SetValue(math.max(def.min, math.min(def.max, v + step * def.step)))
                return true
            elseif row.button and not row.suiNoStep then      -- (an action row, row.suiNoStep: the arrows never press it)
                local click = row.button:GetScript("OnClick")
                rawset(row.button, "suiByKey", true)              -- (14.5: a key, so "hold to confirm" asks for two presses instead)
                if click then click(row.button, step < 0 and "RightButton" or "LeftButton") end
                rawset(row.button, "suiByKey", nil)
                return true
            end
            return false
        end
        if row.switch then row.switch:Click(); return true end
        if row.button then
            local click = row.button:GetScript("OnClick")
            rawset(row.button, "suiByKey", true)                  -- (14.5: a key, so "hold to confirm" asks for two presses instead)
            if click then click(row.button, "LeftButton") end
            rawset(row.button, "suiByKey", nil)
            return true
        end
        return false
    end
    page.Refresh = function()
        for name, row in pairs(page.rows) do
            if row.switch then row.switch:SetChecked(ns.db[name]) end
            if row.Sync and row:IsShown() then row.Sync() end
        end
        page.Dim()
        page.DrawSamples()
        for id in pairs(page.shownHosts or {}) do
            local host = O.pages[id]
            if host and host.Refresh then pcall(host.Refresh) end
        end
    end
    ns.featuresPage = page
end
O.BuildSections = BuildSections

-- A small NEW pill.
function ns.NewTag(parent)
    local f = CreateFrame("Frame", nil, parent, ns.template)
    f:SetSize(34, 14)
    f:SetBackdrop(ns.BACKDROP)
    ns:Paint(f, "SetBackdropColor", "@accent", 0.25)
    ns:Paint(f, "SetBackdropBorderColor", "@accent", 0.9)
    f.text = f:CreateFontString(nil, "OVERLAY")
    ns:Font(f.text, 9, true)
    f.text:SetPoint("CENTER", 0, 0)
    f.text:SetText(ns:Tr("NEW"))
    ns:Paint(f.text, "SetTextColor", "@accent")
    local w = f.text.GetStringWidth and f.text:GetStringWidth()
    if type(w) == "number" and w > 0 then f:SetWidth(math.floor(w + 12)) end
    f:Hide()
    return f
end
