local _, ns = ...

------------------------------------------------------------------------------------------
-- (14.0) The theme in the add-on's own corners (ideas 282-290, 300):
--   the route line on the map gets an edge in the theme's family (ns.RouteCasing; drawn in PlannerMap.lua),
--   the waypoint's band takes the theme's panel color (MapExtras.lua, ns.WaypointBand),
--   "Planner and gold windows in your theme" (toolWindowsTheme): those windows wear the theme's panel,
--   material and corners instead of the calm look of the settings window (ns.ToolWindowDress),
--   Alt-click on the minimap button opens the theme picker,
--   each theme's release notes in the picker's tooltip (ns.ThemeNotes; the data: ThemeNotesData.lua).
------------------------------------------------------------------------------------------

-- The route line's edge, under the accent line: { role, alpha, thickness, glow }.
-- Glass: a thin edge in the panel color; Fantasy: the rim's metal or wood; Celestial: a soft glow of the accent.
-- The high-contrast arrow and route: a heavy black edge.
local CASING = {
    GLASS     = { "@bg", 0.7, 6, false },
    FANTASY   = { "@border", 0.85, 6, false },
    CELESTIAL = { "@accent", 0.28, 9, true },
}
local CASING_CONTRAST = { false, 1, 9, false }
function ns.RouteCasing(style, contrast)
    if contrast then return CASING_CONTRAST end
    return CASING[style or ns.style] or CASING.GLASS
end
-- Paints an edge line (a texture made with CreateLine) as the casing says.
function ns.PaintRouteCasing(line)
    if type(line) ~= "table" then return end
    local c = ns.RouteCasing(ns.style, ns.db and ns.db.contrastArrow)
    if c[1] then
        ns:Paint(line, "SetVertexColor", c[1], c[2])
    else
        ns:Unpaint(line, "SetVertexColor")
        line:SetVertexColor(0, 0, 0, c[2])
    end
    if line.SetThickness then pcall(line.SetThickness, line, c[3]) end
    if line.SetBlendMode then pcall(line.SetBlendMode, line, c[4] and "ADD" or "BLEND") end
    line.suiCasing = c
    return c
end

-- The waypoint's band and lettering: the theme's panel and words, so a pale theme reads as well as a dark one.
-- With the high-contrast arrow: black, white words.
function ns.WaypointBand(band, alpha, words)
    if type(band) ~= "table" then return end
    local contrast = ns.db and ns.db.contrastArrow
    if contrast then
        ns:Unpaint(band, "SetVertexColor")
        band:SetVertexColor(0, 0, 0, alpha)
    else
        ns:Paint(band, "SetVertexColor", "@bg", alpha)
    end
    for _, fs in ipairs(words or {}) do
        if type(fs) == "table" and fs.SetTextColor then
            if contrast then ns:Unpaint(fs, "SetTextColor"); fs:SetTextColor(1, 1, 1) else ns:Paint(fs, "SetTextColor", fs.suiWayRole or "text") end
        end
    end
    return contrast and "black" or "theme"
end

-- "Planner and gold windows in your theme" (ns.db.toolWindowsTheme, off unless switched on): a window built with
-- the settings window's look drops it and is dressed as the guide panel and the setup are. Read when the window is
-- built, so a change shows after a reload. Returns whether it dressed the window.
function ns.ToolWindowThemed() return ns.db ~= nil and ns.db.toolWindowsTheme == true end
function ns.ToolWindowDress(f)
    if not ns.ToolWindowThemed() or type(f) ~= "table" or rawget(f, "suiToolThemed") then return false end
    f.suiToolThemed = true
    ns:SetLook(f, nil)
    if f.SetBackdropColor then ns:Paint(f, "SetBackdropColor", "window", ns:IsHighContrast() and 1 or 0.97) end
    if f.SetBackdropBorderColor then ns:Paint(f, "SetBackdropBorderColor", "@border", 1) end
    pcall(ns.Dress, ns, f)
    return true
end

-- Alt-click on the minimap button: the theme picker (Look and themes).
do
    local prevTip, prevClick = ns.LauncherTipExtra, ns.LauncherClickExtra
    function ns.LauncherTipExtra(tooltip)
        if prevTip then prevTip(tooltip) end
        if type(tooltip) == "table" and tooltip.AddLine then tooltip:AddLine(ns:Tr("Alt-click: the theme picker"), 1, 1, 1) end
    end
    function ns.LauncherClickExtra(button)
        if prevClick and prevClick(button) then return true end
        if not (IsAltKeyDown and ns.Yes(IsAltKeyDown())) then return false end
        ns:ToggleConfig("look")
        return true
    end
end

------------------------------------------------------------------------------------------
-- Each theme's release notes: when it came and when its colors or name changed, newest first.
------------------------------------------------------------------------------------------
local KINDS = { a = "added", c = "colors", n = "name" }
function ns.ThemeNotes(key)
    local out = {}
    local raw = type(key) == "string" and type(ns.THEME_NOTES) == "table" and ns.THEME_NOTES[key]
    if type(raw) ~= "string" then return out end
    for kind, ver in raw:gmatch("(%a)([%d%.]+)") do
        if KINDS[kind] then table.insert(out, 1, { kind = KINDS[kind], version = ver }) end
    end
    return out
end
-- The notes as lines to show (at most `most`, 3 unless said), translated.
function ns.ThemeNotesLines(key, most)
    local lines = {}
    for _, n in ipairs(ns.ThemeNotes(key)) do
        if #lines >= (most or 3) then break end
        if n.kind == "added" then lines[#lines + 1] = format(ns:Tr("New in version %s"), n.version)
        elseif n.kind == "colors" then lines[#lines + 1] = format(ns:Tr("Version %s: new colors"), n.version)
        else lines[#lines + 1] = format(ns:Tr("Version %s: a new name"), n.version) end
    end
    return lines
end
-- The picker's tooltip: the notes under the theme's name, dimmed.
function ns.ThemeNotesTip(tooltip, key)
    if type(tooltip) ~= "table" or not tooltip.AddLine then return 0 end
    local lines = ns.ThemeNotesLines(key)
    local r, g, b = ns:Role("dim")
    for _, l in ipairs(lines) do tooltip:AddLine(l, r, g, b) end
    return #lines
end
