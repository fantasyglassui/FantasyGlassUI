local _, ns = ...

------------------------------------------------------------------------------------------
-- (14.0) The rest of the game's own windows in the theme, and cut by Starcut.
--
-- Windows.lua knows the big windows by name and Polish.lua goes through the busiest ones piece by
-- piece. This file is the list of what was still left in the game's own dress: the achievements
-- window, the calendar's side windows, the small dialogs, the battleground score, the queue and
-- ready-check pieces, the friend toast, the durability figure, the vehicle seats, the chat frames'
-- corners, error and raid-warning lettering, a plate behind a tooltip's first line, and the small
-- controls inside any window (tick boxes, sliders, dropdowns, resize grips).
--
-- Every one is painted with the same helpers as its neighbours (ns:SkinWindow, ns:PaintPanel,
-- kit.Tint, ns:Paint), so it follows a theme change by itself, and whatever is painted as a panel is
-- cut by Starcut like every other window. Nothing here shows, hides, moves or sizes a game frame, and
-- nothing protected is touched: only textures and lettering.
--
-- ns.GAME_WINDOWS is the list: { key, ideas (the plan's numbers), frames (names; some load on demand),
-- skin(frame, name) }. An entry with widget = true has no names: it is met inside other windows.
------------------------------------------------------------------------------------------
local kit = ns.kit
local IsTexture, Hide, Tint = kit.IsTexture, kit.Hide, kit.Tint
local SC = ns.MEDIA .. "starcut\\"
local ART_LAYERS = { BACKGROUND = true, BORDER = true, ARTWORK = true }
local NINE = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge", "Center" }

local function HideNamed(name, suffixes)
    if type(name) ~= "string" then return end
    for _, s in ipairs(suffixes) do Hide(_G[name .. s]) end
end
local function With(list, more)
    local out = {}
    for _, k in ipairs(list) do out[#out + 1] = k end
    for _, k in ipairs(more) do out[#out + 1] = k end
    return out
end
local function Protected(f)
    if type(f) ~= "table" or not f.IsProtected then return false end
    local ok, p = pcall(f.IsProtected, f)
    return not ok or p == true
end

-- A window: the game's art off, our panel on (which Starcut then cuts). `o`:
--   kill   = keys of pieces to hide            named = name suffixes of pieces to hide
--   strip  = true: the art drawn straight on the window goes too (only before our panel is on it)
--   kids   = keys of child frames whose own art goes (a title plate: its lettering stays)
local function Window(frame, name, o)
    o = o or {}
    if o.strip and not frame.suiPainted then pcall(ns.StripArt, ns, frame, ART_LAYERS) end
    pcall(ns.SkinWindow, ns, frame, o.kill)
    if o.kill and frame.suiWindow then                      -- (a window already painted by Windows.lua: its extra pieces still go)
        for _, k in ipairs(o.kill) do Hide(frame[k]) end
    end
    if o.named then HideNamed(name, o.named) end
    for _, k in ipairs(o.kids or {}) do
        local kid = frame[k]
        if type(kid) == "table" and kid.GetRegions then pcall(ns.StripArt, ns, kid) end
    end
end
-- A small piece (a toast, a status box, a figure): the slim panel a tooltip wears, with small cuts.
local function Slim(frame, alpha)
    Hide(frame.NineSlice); Hide(frame.Border)
    if pcall(ns.PaintPanel, ns, frame, alpha or 0.94, true) and ns.StarcutWindow then pcall(ns.StarcutWindow, frame, "tip") end
end

------------------------------------------------------------------------------------------
-- A cut for a frame whose paint does not sit on its own edges (a chat frame's tint reaches 4 past
-- them; the chat edit box's sits 2 inside). ns.StarcutWindow cuts at the frame's edge, which would
-- cut such a rim clean off; this one cuts where the paint is. `fill`: the tint; `rim`: its outline
-- (ns:Outline), whose color the lines along the cuts follow, also when it changes.
------------------------------------------------------------------------------------------
local padCuts = setmetatable({}, { __mode = "k" })
local CORNERS = { { "TOPLEFT", 0, 1, 0, 1, -1, 1 }, { "TOPRIGHT", 1, 0, 0, 1, 1, 1 }, { "BOTTOMLEFT", 0, 1, 1, 0, -1, -1 }, { "BOTTOMRIGHT", 1, 0, 1, 0, 1, -1 } }
local function PadApply(frame, on)
    local c = padCuts[frame]
    if not c or c.dead then return end
    if on and not c.mask then
        local ok, m = pcall(frame.CreateMaskTexture, frame)
        if not ok or type(m) ~= "table" or type(m.SetTextureSliceMargins) ~= "function" then c.dead = true; return end   -- (masks that cannot be sliced: square corners stay)
        local d = c.pad + 2
        m:SetPoint("TOPLEFT", -d, d); m:SetPoint("BOTTOMRIGHT", d, -d)
        m:SetTexture(SC .. "tip_cut", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        pcall(m.SetTextureSliceMargins, m, 6, 6, 6, 6)
        if m.SetTextureSliceMode then pcall(m.SetTextureSliceMode, m, 0) end
        c.mask, c.lines = m, {}
        local th = ns.theme.border
        local r, g, b, a = th[1], th[2], th[3], 1
        local first = type(c.rim) == "table" and c.rim[1]
        if type(first) == "table" and first.GetVertexColor then
            local r2, g2, b2, a2 = ns.SafeColor(first)         -- (14.5: a type check is no guard against a hidden value)
            if r2 then r, g, b, a = r2, g2, b2, a2 end
        end
        for i, k in ipairs(CORNERS) do
            local l = frame:CreateTexture(nil, "BORDER", nil, 7)
            l.sui = true
            l:SetTexture(SC .. "cut_line_tip")
            l:SetTexCoord(k[2], k[3], k[4], k[5])
            l:SetSize(6, 6)
            l:SetPoint(k[1], frame, k[1], k[6] * d, k[7] * d)
            l:SetVertexColor(r, g, b, a)
            c.lines[i] = l
        end
        if type(c.rim) == "table" and type(c.rim.SetColor) == "function" and hooksecurefunc then
            hooksecurefunc(c.rim, "SetColor", function(_, cr, cg, cb, ca)
                for _, l in ipairs(c.lines) do l:SetVertexColor(cr, cg, cb, ca or 1) end
            end)
        end
    end
    if not c.mask or c.on == on then return end
    c.on = on
    for _, t in ipairs(c.textures) do
        if on then pcall(t.AddMaskTexture, t, c.mask) else pcall(t.RemoveMaskTexture, t, c.mask) end
    end
    for _, l in ipairs(c.lines) do l:SetShown(on) end
end
function ns.StarcutPadCut(frame, pad, fill, rim)
    if type(frame) ~= "table" or not frame.CreateMaskTexture or padCuts[frame] then return end
    local textures = {}
    if type(fill) == "table" then textures[#textures + 1] = fill end
    for i = 1, 4 do if type(rim) == "table" and type(rim[i]) == "table" then textures[#textures + 1] = rim[i] end end
    if #textures == 0 then return end
    padCuts[frame] = { pad = pad or 0, textures = textures, rim = rim, on = false }
    PadApply(frame, ns.StarcutOn())
    return padCuts[frame]
end
ns:OnFrameStyle(function(on) for frame in pairs(padCuts) do pcall(PadApply, frame, on) end end)

------------------------------------------------------------------------------------------
-- The small controls inside any window. ns:AutoSkin hands each piece it walks past to ns.SkinWidget.
-- Their shapes stay the game's; the gold is drained and the theme's color put on (kit.Tint, which
-- repaints itself on a theme change). Secure buttons and anything carrying an icon are left alone.
------------------------------------------------------------------------------------------
local function Small(f, most)
    local okW, w = pcall(f.GetWidth, f)
    local okH, h = pcall(f.GetHeight, f)
    return okW and okH and type(w) == "number" and type(h) == "number" and not ns:IsSecret(w) and not ns:IsSecret(h)
        and w > 0 and w <= most and h > 0 and h <= most
end
local function Regions(f, fn)
    if not f.GetRegions then return end
    for _, r in ipairs({ f:GetRegions() }) do
        if IsTexture(r) and not r.sui then fn(r) end
    end
end
local function TickBox(f)
    local checked = f.GetCheckedTexture and f:GetCheckedTexture()
    local dis = f.GetDisabledCheckedTexture and f:GetDisabledCheckedTexture()
    if IsTexture(checked) then Tint(checked, "@accent", 1) end
    local box = {}
    Regions(f, function(r)
        if r ~= checked and r ~= dis and ns.DrawLayer(r) ~= "HIGHLIGHT" then Tint(r); box[#box + 1] = r end
    end)
    -- (14.0, Starcut ideas 243 and 245: under Starcut the box is a diamond, its tick or radio dot a gem)
    if ns.StarcutTickBox then ns:StarcutTickBox(f, IsTexture(checked) and checked or nil, IsTexture(dis) and dis or nil, box) end
end
local function HSlider(f)
    local thumb = (f.GetThumbTexture and f:GetThumbTexture()) or f.Thumb
    if IsTexture(thumb) then Tint(thumb, "@accent", 1) end
    Regions(f, function(r) if r ~= thumb then Tint(r) end end)
end
local function Dropdown(f)
    if IsTexture(f.Background) and IsTexture(f.Arrow) then Tint(f.Background); Tint(f.Arrow); return end
    Tint(f.Left); Tint(f.Middle); Tint(f.Right)                -- (the older kind: a box in three pieces and a button)
    local b = f.Button
    if type(b) == "table" and not Protected(b) then
        for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture" }) do
            local t = b[get] and b[get](b)
            if IsTexture(t) then Tint(t) end
        end
    end
end
local function Grip(f)
    for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture" }) do
        local t = f[get] and f[get](f)
        if IsTexture(t) then Tint(t, "@accent", 0.9) end
    end
end
-- What a piece is: "tickbox", "slider", "dropdown", "grip", or nil for anything else.
function ns.WidgetKind(f, kind)
    if type(f) ~= "table" or f.suiControl or f.suiPolish or f.suiBoxDone then return nil end
    local name = f.GetName and f:GetName()
    if kind == "CheckButton" then
        if IsTexture(f.Icon) or IsTexture(f.icon) or IsTexture(f.IconTexture) or IsTexture(f.LeftActive) or IsTexture(f.LeftDisabled) then return nil end
        if not (f.GetCheckedTexture and Small(f, 34)) then return nil end
        return "tickbox"
    elseif kind == "Slider" then
        local okO, o = pcall(function() return f.GetOrientation and f:GetOrientation() end)
        return (okO and o == "HORIZONTAL") and "slider" or nil
    elseif kind == "Button" then
        if type(name) == "string" and name:find("ResizeButton$") then return "grip" end
        if IsTexture(f.Arrow) and IsTexture(f.Background) and not f.Left and not IsTexture(f.Icon) then return "dropdown" end
    elseif kind == "Frame" then
        if IsTexture(f.Left) and IsTexture(f.Middle) and IsTexture(f.Right) and type(f.Button) == "table" and type(f.Text) == "table"
            and type(name) == "string" and name:find("DropDown") then return "dropdown" end
    end
    return nil
end

------------------------------------------------------------------------------------------
-- A plate behind a tooltip's first line (its heading), in the accent, with a fine line under it.
-- Only on a tooltip with more than its heading, and only while "Tooltips: heading plate" is on.
------------------------------------------------------------------------------------------
function ns.TipHeaderShown(lines)
    return ns.db ~= nil and ns.db.tipHeader ~= false and type(lines) == "number" and not ns:IsSecret(lines) and lines >= 2
end
local function TipHeader(tip, name)
    local line = type(name) == "string" and _G[name .. "TextLeft1"]
    if type(line) ~= "table" or not tip.CreateTexture or tip.suiHeadPlate then return end
    local band = tip:CreateTexture(nil, "BACKGROUND", nil, -6)
    band.sui, band.ignoreInLayout = true, true
    band:SetTexture(ns.FLAT)
    -- (14.5, idea 196) as wide as the name on the first line, not the whole tooltip (a long name, or a size the
    -- game keeps hidden in a fight: the whole width, as before)
    local function Fit(self)
        local okW, tw = pcall(function() return line:GetStringWidth() end)
        local okT, w = pcall(function() return self:GetWidth() end)
        local want = ns.TipHeadWidth and ns.TipHeadWidth(okW and tw, okT and w) or nil
        band:ClearAllPoints()
        band:SetPoint("TOPLEFT", tip, "TOPLEFT", 2, -2)
        if want then band:SetWidth(want) else band:SetPoint("TOPRIGHT", tip, "TOPRIGHT", -2, -2) end
        band:SetPoint("BOTTOM", line, "BOTTOM", 0, -4)
        band.suiFit = want or false
    end
    Fit(tip)
    ns:Paint(band, "SetVertexColor", "@accent", 0.11)
    local under = tip:CreateTexture(nil, "BACKGROUND", nil, -5)
    under.sui, under.ignoreInLayout = true, true
    under:SetTexture(ns.FLAT)
    under:SetHeight(1)
    under:SetPoint("TOPLEFT", band, "BOTTOMLEFT", 0, 0)
    under:SetPoint("TOPRIGHT", band, "BOTTOMRIGHT", 0, 0)
    ns:Paint(under, "SetVertexColor", "@accent", 0.32)
    band:Hide(); under:Hide()
    tip.suiHeadPlate = band
    local function Look(self)
        local ok, n = pcall(function() return self.NumLines and self:NumLines() end)
        local show = ok and ns.TipHeaderShown(n) and self.suiPanel == true or false   -- (only on a tooltip wearing our panel)
        if show then Fit(self) end
        band:SetShown(show); under:SetShown(show)
    end
    if tip.HookScript then
        pcall(tip.HookScript, tip, "OnShow", ns:Guard("Tooltip heading", Look))
        pcall(tip.HookScript, tip, "OnSizeChanged", ns:Guard("Tooltip heading", Look))    -- (lines are added after it shows)
    end
end

------------------------------------------------------------------------------------------
-- (14.0, S217) A raid warning on a plate: a slim panel behind each line while it shows, as large as its
-- words and fading with them, cut by Starcut when Starcut is on. The plate is drawn on the warning frame's
-- own bottom layer, under its lettering; the game's colors and lines stay as they are.
------------------------------------------------------------------------------------------
function ns.RaidPlateSize(w, h)
    if ns:IsSecret(w) or ns:IsSecret(h) then return nil end
    w, h = tonumber(w), tonumber(h)
    if not w or not h or not (w > 0 and w < math.huge and h > 0 and h < math.huge) then return nil end
    return math.floor(w + 40 + 0.5), math.floor(h + 12 + 0.5)
end
-- How strong the plate is: none for a hidden line, an empty one or one the game keeps hidden from add-ons.
function ns.RaidPlateAlpha(shown, text, alpha)
    if shown ~= true or type(text) ~= "string" or text == "" or ns:IsSecret(text) then return 0 end
    alpha = tonumber(alpha)
    if not alpha or ns:IsSecret(alpha) then return 0 end
    return math.max(0, math.min(1, alpha)) * 0.85
end
local function RaidPlate(frame, slot)
    if type(slot) ~= "table" or not frame.CreateTexture or rawget(slot, "suiPlate") then return end
    local fill = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
    fill.sui = true
    fill:SetTexture(ns.FLAT)
    fill:SetPoint("CENTER", slot, "CENTER", 0, 0)
    ns:Paint(fill, "SetVertexColor", "@bg", 0.8)
    local rim = frame:CreateTexture(nil, "BACKGROUND", nil, -5)
    rim.sui = true
    rim:SetPoint("TOPLEFT", fill, "TOPLEFT", -1, 1); rim:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 1, -1)
    rim:SetTexture(ns.FLAT)
    ns:Paint(rim, "SetVertexColor", "@border", 0.9)
    local mask, cut
    local ok, m = pcall(frame.CreateMaskTexture, frame)
    if ok and type(m) == "table" and type(m.SetTextureSliceMargins) == "function" then
        m:SetPoint("TOPLEFT", rim, "TOPLEFT", 0, 0); m:SetPoint("BOTTOMRIGHT", rim, "BOTTOMRIGHT", 0, 0)
        m:SetTexture(SC .. "tip_cut", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        pcall(m.SetTextureSliceMargins, m, 6, 6, 6, 6)
        if m.SetTextureSliceMode then pcall(m.SetTextureSliceMode, m, 0) end
        mask = m
    end
    slot.suiPlate = fill
    local function Cut(on)
        if not mask or cut == on then return end
        cut = on
        for _, t in ipairs({ fill, rim }) do
            if on then pcall(t.AddMaskTexture, t, mask) else pcall(t.RemoveMaskTexture, t, mask) end
        end
    end
    local watch, acc = CreateFrame("Frame", nil, frame), 0
    watch:SetScript("OnUpdate", function(_, e)
        acc = acc + (tonumber(e) or 0)
        if acc < 0.03 then return end
        acc = 0
        local okS, shown = pcall(slot.IsShown, slot)
        local okT, text = pcall(slot.GetText, slot)
        local okA, alpha = pcall(slot.GetAlpha, slot)
        local a = ns.RaidPlateAlpha(okS and shown, okT and text, okA and alpha)
        if a > 0 then
            local okW, sw = pcall(slot.GetStringWidth, slot)
            local okH, sh = pcall(slot.GetStringHeight, slot)
            local w, h = ns.RaidPlateSize(okW and not ns:IsSecret(sw) and sw, okH and not ns:IsSecret(sh) and sh)
            if not w then a = 0 else fill:SetSize(w, h) end
        end
        fill:SetAlpha(a); rim:SetAlpha(a * 0.9)
        fill:SetShown(a > 0); rim:SetShown(a > 0)
        Cut(ns.StarcutOn() and true or false)
    end)
end

------------------------------------------------------------------------------------------
-- (14.0, theme 279) The game's alert toasts (an achievement, loot won, money, a new recipe...): their
-- background keeps its shape and loses its gold, tinted in the theme. The icon, its quality border, the
-- lettering and the game's shine stay. Met as the game adds a toast (AlertFrame:AddAlertFrame, hooked).
------------------------------------------------------------------------------------------
local TOAST_ART = { "Background", "background", "BG", "Bg", "Border", "BackgroundTexture", "ToastBackground" }
local function AlertToast(frame)
    for _, k in ipairs(TOAST_ART) do
        local t = frame[k]
        if IsTexture(t) then Tint(t) end
    end
end

------------------------------------------------------------------------------------------
-- (14.0, theme idea 170) The level-up banner. On this client the game's event toasts (EventToastManagerFrame)
-- carry "You have reached level N" and the other big banners: their dark band takes the theme's panel color,
-- the gold lines above and below it the accent, and the words the theme's heading face at the game's own size
-- and color. Met as each toast shows (DisplayToast, hooked, where the client has it). Nothing is shown, hidden
-- or moved, and the game's own animation is left as it is.
------------------------------------------------------------------------------------------
local TOAST_WORDS = { "Title", "SubTitle", "Description", "Text" }
function ns.LevelUpFace(fs)
    if type(fs) ~= "table" or not fs.GetFont or not fs.SetFont or not ns.TITLEFONT then return false end
    local ok, _, size, flags = pcall(fs.GetFont, fs)
    if not ok or type(size) ~= "number" or ns:IsSecret(size) or size <= 0 then return false end
    return pcall(fs.SetFont, fs, ns.TITLEFONT, size, flags or "")
end
local function LevelUpToast(toast)
    if type(toast) ~= "table" then return end
    for _, k in ipairs(TOAST_WORDS) do ns.LevelUpFace(toast[k]) end
end
local function LevelUpBanner(frame)
    Tint(frame.BlackBG, "@bg", 0.8)
    Tint(frame.GLine, "@accent", 1)
    Tint(frame.GLine2, "@accent", 1)
    LevelUpToast(frame.currentDisplayingToast)
    if hooksecurefunc and type(frame.DisplayToast) == "function" and not frame.suiLevelUpHook then
        frame.suiLevelUpHook = true
        pcall(hooksecurefunc, frame, "DisplayToast", function(self) pcall(LevelUpToast, self.currentDisplayingToast) end)
    end
end

------------------------------------------------------------------------------------------
-- The list.
------------------------------------------------------------------------------------------
local CALENDAR_ART = { "TopLeftTexture", "TopMiddleTexture", "TopRightTexture", "LeftTopTexture", "LeftMiddleTexture", "LeftBottomTexture",
                       "RightTopTexture", "RightMiddleTexture", "RightBottomTexture", "BottomLeftTexture", "BottomMiddleTexture", "BottomRightTexture" }
local DIALOG = { kill = { "Border" }, kids = { "Header" } }
local function Dialog(frame, name) Window(frame, name, DIALOG) end
local function ChatFrames()
    local out = {}
    for i = 1, 10 do out[i] = "ChatFrame" .. i end
    return out
end

ns.GAME_WINDOWS = {
    -- Achievements: the wood and metal frame go, the title plate's art goes (its lettering and the shield stay).
    { key = "achievements", ideas = "263, S211", addon = "Blizzard_AchievementUI", frames = { "AchievementFrame" },
      skin = function(frame, name)
          Window(frame, name, { strip = true, kill = { "Background", "BackgroundBlackCover" }, kids = { "Header" },
              named = { "MetalBorderTop", "MetalBorderBottom", "MetalBorderLeft", "MetalBorderRight", "MetalBorderTopLeft", "MetalBorderTopRight",
                        "MetalBorderBottomLeft", "MetalBorderBottomRight", "WoodBorderTopLeft", "WoodBorderTopRight", "WoodBorderBottomLeft",
                        "WoodBorderBottomRight", "WaterMark" } })
          local shield = type(frame.Header) == "table" and frame.Header.Shield
          if IsTexture(shield) then shield:SetAlpha(1) end
          for _, n in ipairs({ "AchievementFrameCategoriesBG", "AchievementFrameStatsBG" }) do Tint(_G[n], "inset", 1) end
      end },
    -- Calendar: the stone frame round the month goes; the windows that open beside it are dialogs like any other.
    { key = "calendar", ideas = "260, S210", addon = "Blizzard_Calendar", frames = { "CalendarFrame" },
      skin = function(frame, name) Window(frame, name, { named = CALENDAR_ART }) end },
    { key = "calendarDialogs", ideas = "260, S210", addon = "Blizzard_Calendar",
      frames = { "CalendarCreateEventFrame", "CalendarViewEventFrame", "CalendarViewHolidayFrame", "CalendarViewRaidFrame",
                 "CalendarEventPickerFrame", "CalendarTexturePickerFrame", "CalendarMassInviteFrame" },
      skin = Dialog },
    -- Friends: the small windows round the list.
    { key = "friends", ideas = "261, S208", frames = { "AddFriendFrame", "FriendsFriendsFrame", "QuickJoinRoleSelectionFrame", "RaidParentFrame" }, skin = Dialog },
    -- Guild: the invitation.
    { key = "guildInvite", ideas = "262, S209", frames = { "GuildInviteFrame" },
      skin = function(frame, name)
          Window(frame, name, { named = { "Background", "Bg", "TopBorder", "BottomBorder", "LeftBorder", "RightBorder",
                                          "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner" } })
      end },
    -- Dressing room: the narrow one that opens beside the auction house and the vendor.
    { key = "sideDressUp", ideas = "S214", frames = { "SideDressUpFrame" },
      skin = function(frame, name) Window(frame, name, { named = { "BackgroundTop", "BackgroundBot", "Top" } }) end },
    -- Popups and confirms beyond the four confirmation boxes.
    { key = "popups", ideas = "S226", frames = { "ColorPickerFrame", "OpacityFrame", "ReportFrame" }, skin = Dialog },
    { key = "stackSplit", ideas = "S226", frames = { "StackSplitFrame" },
      skin = function(frame, name) Window(frame, name, { kill = { "SingleItemSplitBackground", "MultiItemSplitBackground" } }) end },
    { key = "iconPickers", ideas = "S226", frames = { "MacroPopupFrame", "GearManagerPopupFrame", "GuildBankPopupFrame" },
      skin = function(frame, name) Window(frame, name, { kill = { "BG" }, kids = { "BorderBox" } }) end },
    -- Battleground and arena score.
    { key = "score", ideas = "S223", addon = "Blizzard_PVPMatch", frames = { "PVPMatchScoreboard", "PVPMatchResults" },
      skin = function(frame, name) Window(frame, name, { kill = With(NINE, { "Background" }) }) end },
    -- Group finder: the invitation, the "your battle is ready" box, and the queue's status box.
    { key = "queuePopups", ideas = "S224", frames = { "LFGInvitePopup", "PVPReadyDialog" },
      skin = function(frame, name) Window(frame, name, { kill = { "Border", "background", "filigree", "bottomArt" }, named = { "Background", "BottomArt" } }) end },
    { key = "queueStatus", ideas = "S224", frames = { "QueueStatusFrame" }, skin = function(frame) Slim(frame, 0.95) end },
    -- Ready check: the piece inside the window that carries the game's frame.
    { key = "readyCheck", ideas = "S225", frames = { "ReadyCheckListenerFrame" },
      skin = function(frame)
          for _, k in ipairs({ "TitleBg", "TopTileStreaks", "PortraitContainer" }) do Hide(frame[k]) end
          if type(frame.NineSlice) == "table" then Hide(frame.NineSlice) end
          Tint(frame.Bg, "inset", 1)
      end },
    -- Toasts: "a friend has come online".
    { key = "friendToast", ideas = "279, S216", frames = { "BNToastFrame" }, skin = function(frame) Slim(frame, 0.95) end },
    -- The durability figure and the vehicle seats: a slim plate behind them, cut small.
    { key = "durability", ideas = "S220", frames = { "DurabilityFrame" }, skin = function(frame) Slim(frame, 0.55) end },
    { key = "vehicleSeats", ideas = "S221", frames = { "VehicleSeatIndicator" }, skin = function(frame) Slim(frame, 0.55) end },
    -- Chat frames (the combat log is one of them): the tint's corners cut, the resize grip in the accent.
    { key = "chatFrames", ideas = "274, S228, S229", frames = ChatFrames(),
      skin = function(frame, name)
          local fill = frame.suiChatFill
          if type(fill) == "table" then ns.StarcutPadCut(frame, 4, fill, fill.rim) end
          local grip = (type(name) == "string" and _G[name .. "ResizeButton"]) or frame.ResizeButton
          if type(grip) == "table" and not Protected(grip) then Grip(grip) end
      end },
    { key = "chatEditBox", ideas = "S227", frames = (function() local t = ChatFrames(); for i, n in ipairs(t) do t[i] = n .. "EditBox" end; return t end)(),
      skin = function(frame)
          if type(frame.suiFill) == "table" then ns.StarcutPadCut(frame, -2, frame.suiFill, frame.suiRim) end
      end },
    -- The combat log's own bar of filters, above its lines.
    { key = "combatLogBar", ideas = "S229", addon = "Blizzard_CombatLog", frames = { "CombatLogQuickButtonFrame_Custom" },
      skin = function(frame, name)
          Regions(frame, function(r) Tint(r, "@bg", 0.85) end)
          Tint(type(name) == "string" and _G[name .. "Texture"] or nil, "@bg", 0.85)
      end },
    -- Error messages and raid warnings: the theme's lettering (their colors are the game's: they carry meaning).
    { key = "errors", ideas = "266", frames = { "UIErrorsFrame" }, skin = function(frame) pcall(ns.Font, ns, frame, 16) end },
    { key = "raidWarnings", ideas = "267", frames = { "RaidWarningFrame" },
      skin = function(frame, name)
          for i = 1, 2 do
              local slot = frame["slot" .. i] or (type(name) == "string" and _G[name .. "Slot" .. i]) or nil
              if type(slot) == "table" and slot.SetFont then pcall(ns.Font, ns, slot, 20, true) end
              if type(slot) == "table" and slot.GetStringWidth then pcall(RaidPlate, frame, slot) end     -- (14.0, S217) on a plate
          end
      end },
    -- (14.0) The game's alert toasts: the theme's tint on their background.
    { key = "alertToasts", ideas = "279", widget = true, skin = AlertToast },
    -- (14.0) The level-up banner and the game's other event toasts.
    { key = "levelUpBanner", ideas = "170", frames = { "EventToastManagerFrame" }, skin = LevelUpBanner },
    -- Tooltips: the heading plate (their border already takes the item's quality color: Tooltip.lua).
    { key = "tooltipHeading", ideas = "276", frames = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2" }, skin = TipHeader },
    -- The small controls, wherever a window holds them.
    { key = "tickbox",  ideas = "270", widget = true, skin = TickBox },
    { key = "slider",   ideas = "270", widget = true, skin = HSlider },
    { key = "dropdown", ideas = "271", widget = true, skin = Dropdown },
    { key = "grip",     ideas = "274", widget = true, skin = Grip },
}
local byKey = {}
for _, e in ipairs(ns.GAME_WINDOWS) do byKey[e.key] = e end
function ns.GameWindowSkinner(key) return byKey[key] and byKey[key].skin or nil end

-- Run a skinner on a frame: once per frame, never on a frame add-ons may not touch. Gives back whether
-- it ran clean (and the error, if it did not), or nil when there was nothing to do.
function ns.GameWindowSkin(key, frame, name)
    local e = byKey[key]
    if not e or type(frame) ~= "table" or not ns:Usable(frame) then return nil end
    local done = frame.suiGame
    if not done then done = {}; frame.suiGame = done end
    if done[key] then return nil end
    done[key] = true
    local ok, err = pcall(e.skin, frame, name)
    if not ok and ns.SkinRetry then ns.SkinRetry(key .. " (" .. tostring(name or "a window") .. ")", function() e.skin(frame, name) end, err) end   -- (14.5) once more, out of a fight
    return ok, err
end
-- From ns:AutoSkin: a piece inside a window being dressed.
function ns.SkinWidget(f, kind)
    local ok, what = pcall(ns.WidgetKind, f, kind)
    if not ok or not what or Protected(f) then return nil end
    ns.GameWindowSkin(what, f)
    return what
end

ns:NewModule("windows", function()
    local pending = {}
    for _, e in ipairs(ns.GAME_WINDOWS) do
        for _, name in ipairs(e.frames or {}) do pending[#pending + 1] = { e.key, name } end
    end
    local function Try()
        for i = #pending, 1, -1 do
            local f = _G[pending[i][2]]
            if type(f) == "table" then
                ns.GameWindowSkin(pending[i][1], f, pending[i][2])
                table.remove(pending, i)
            end
        end
    end
    Try()
    -- (14.0) each alert toast as the game puts it up (they are made as needed and used again)
    if hooksecurefunc and type(AlertFrame) == "table" and type(AlertFrame.AddAlertFrame) == "function" then
        pcall(hooksecurefunc, AlertFrame, "AddAlertFrame", function(_, toast)
            if type(toast) == "table" and not Protected(toast) then ns.GameWindowSkin("alertToasts", toast) end
        end)
    end
    local ev = CreateFrame("Frame")                         -- (windows the game loads when first opened)
    ev:RegisterEvent("ADDON_LOADED")
    ev:SetScript("OnEvent", ns:Guard("Game windows", Try))
end)
