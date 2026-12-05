local ADDON, ns = ...

------------------------------------------------------------------------------------------
-- The public API (11.0): what other add-ons may use. Everything here is stable within one API
-- version; anything else in this add-on may change between releases. API.md describes it.
--
--   local FG = FantasyGlassUI_API
--   if FG and FG.version >= 1 then
--       FG.RegisterInfoPiece("myaddon:gold", "My add-on", function() return "42 things" end)
--   end
------------------------------------------------------------------------------------------
local API = { version = 1 }
_G.FantasyGlassUI_API = API
ns.api = API
API.addonVersion = ns.version

local function Check(cond, msg, level) if not cond then error("FantasyGlassUI_API: " .. msg, (level or 2) + 1) end end
-- (14.6) the hidden-value check, also where ClientValues isn't loaded (test fixtures and early callers)
local function Hidden(v) return ns.IsSecret ~= nil and ns:IsSecret(v) end
local function Clean(key) return tostring(key):gsub("[^%w_:%-]", "") end

-- A piece of text on the info bar. text() is called about once a second and returns a string (or nil
-- to show nothing). opts: defaultOff = true to start switched off. The piece appears in the bar's
-- right-click list under `label`, where it can be switched on and off.
ns.apiInfoPieces = ns.apiInfoPieces or {}
function API.RegisterInfoPiece(key, label, text, opts)
    Check(type(key) == "string" and key ~= "", "RegisterInfoPiece: key must be a string")
    Check(type(text) == "function", "RegisterInfoPiece: text must be a function")
    key = "api_" .. Clean(key)
    for _, p in ipairs(ns.apiInfoPieces) do
        if p.key == key then
            p.text, p.label = text, label ~= nil and tostring(label) or p.label
            for _, entry in ipairs(ns.infobarPieces or {}) do
                if entry[1] == key then entry[2] = p.label; break end
            end
            if ns.RefreshInfoBar then ns:RefreshInfoBar() end
            return key
        end
    end
    local piece = { key = key, label = tostring(label or key), text = text, defaultOff = opts and opts.defaultOff and true or false }
    ns.apiInfoPieces[#ns.apiInfoPieces + 1] = piece
    if ns.infobarPieces then                                 -- the bar is up already
        ns.infobarPieces[#ns.infobarPieces + 1] = { key, piece.label }
        if piece.defaultOff and ns.infobarDefaultOff then ns.infobarDefaultOff[key] = true end
        if ns.RefreshInfoBar then ns:RefreshInfoBar() end
    end
    return key
end

-- A theme on the Look tab. def = { style = "GLASS", "FANTASY" or "CELESTIAL", panel = { r, g, b }, rim = { r, g, b },
-- accent = { r, g, b } } with colors from 0 to 1. It is listed with the others of its family.
function API.RegisterTheme(key, name, def)
    Check(type(key) == "string" and key ~= "", "RegisterTheme: key must be a string")
    Check(type(def) == "table", "RegisterTheme: def must be a table")
    local id = "P:" .. Clean(key)
    local clean = ns.CleanThemeDef and ns:CleanThemeDef(def) or def
    local t = ns.ThemeFromDef(tostring(name or key), clean)
    t.custom, t.plugin = nil, true
    if not ns.themes[id] then ns.themeOrder[#ns.themeOrder + 1] = id end
    ns.themes[id] = t
    return id
end

-- A chat command: /fgui <word> ... runs fn(rest of the line). help: a line for /fgui help.
function API.RegisterCommand(word, fn, help)
    Check(not Hidden(word) and type(word) == "string" and word:match("^%w+$"), "RegisterCommand: word must be letters and numbers")
    Check(not Hidden(fn) and type(fn) == "function", "RegisterCommand: fn must be a function")
    word = word:lower()
    -- Validate and render metadata before publishing the command. A failed
    -- help conversion must not reserve the name or leave an invisible handler.
    local description
    Check(not Hidden(help), "RegisterCommand: help is unreadable")
    if help and ns.helpLines then
        local ok, value = pcall(tostring, help)
        Check(ok and not Hidden(value) and type(value) == "string", "RegisterCommand: invalid help")
        description = value
    end
    Check(not ns.toolCommands[word] and not (ns.commandRegistry and ns.commandRegistry.reservedWord(word)), "RegisterCommand: /fgui " .. word .. " is taken")
    ns.toolCommands[word] = fn
    if description then ns.helpLines[#ns.helpLines + 1] = { "/fgui " .. word, description } end
    if ns.commandRegistry then ns.commandRegistry.changed() end
    return word
end

-- A button on the Tools tab that opens your window: fn() is called when it is pressed.
function API.RegisterToolWindow(label, fn, meta)
    Check(type(label) == "string" and label ~= "", "RegisterToolWindow: label must be a string")
    Check(type(fn) == "function", "RegisterToolWindow: fn must be a function")
    local count = (ns.apiToolCount or 0) + 1
    local word = "plugin" .. count
    while ns.toolCommands[word] do count=count+1; word="plugin"..count end
    if ns.toolsRegistry then
        local id,why=ns.toolsRegistry.registerWindow(label,word,meta)
        Check(id,why or "tool registration failed")
    end
    ns.apiToolCount = count
    ns.toolCommands[word] = fn
    ns.apiToolWindows = ns.apiToolWindows or {}
    ns.apiToolWindows[#ns.apiToolWindows + 1] = { label, word }
    if ns.toolWindows then ns.toolWindows[#ns.toolWindows + 1] = { label, word } end
    return word
end

-- An answer for the Tools tab's "Ask the guide". topic = { title, text, keys = "words to match", command }.
ns.apiGuideTopics = ns.apiGuideTopics or {}
function API.RegisterGuideTopic(topic)
    Check(type(topic) == "table" and type(topic.title) == "string" and type(topic.text) == "string", "RegisterGuideTopic: title and text are needed")
    ns.apiGuideTopics[#ns.apiGuideTopics + 1] = { title = topic.title, text = topic.text, keys = tostring(topic.keys or topic.title):lower(), command = topic.command }
    return #ns.apiGuideTopics
end

-- A frame of yours that moves with /fgui move (its place is saved with the player's layout).
function API.RegisterPanel(frame, key, label)
    Check(type(frame) == "table" and frame.SetPoint, "RegisterPanel: frame must be a frame")
    Check(type(key) == "string" and key ~= "", "RegisterPanel: key must be a string")
    if ns.nextRuntime and not ns.nextRuntime.frameWritable(frame) then return false end
    local entry = ns:RegisterMovable(frame, "api_" .. Clean(key), tostring(label or key))
    if type(entry) == "table" then entry.offPage = true end
    return entry ~= nil
end

-- Look: the theme's colors ("accent", "border", "bg", "text", "dim", "faint"), its fonts, and a way to
-- dress a frame of yours as this add-on dresses its own (a frame made with BackdropTemplate).
function API.GetColor(role)
    local r, g, b = ns:Role((role == "accent" or role == "border" or role == "bg") and ("@" .. role) or tostring(role or "text"))
    return r, g, b
end
function API.GetFonts() return ns.FONT, ns.TITLEFONT end
function API.GetStyle() return ns.style, ns.db and ns.db.theme end
function API.Style(frame, alpha)
    Check(type(frame) == "table", "Style: frame must be a frame")
    if ns.nextRuntime and not ns.nextRuntime.frameWritable(frame) then return false end
    if not frame.SetBackdrop then return false end
    frame:SetBackdrop(ns.BACKDROP)
    ns:Paint(frame, "SetBackdropColor", "window", alpha or 0.95)
    ns:Paint(frame, "SetBackdropBorderColor", "@border", 1)
    if ns.Dress then ns:Dress(frame) end
    return true
end
function API.StyleText(fontString, size, title)
    Check(type(fontString) == "table" and fontString.SetFont, "StyleText: a font string is needed")
    ns:Font(fontString, size or 12, title)
    return true
end
-- fn() runs after every change of theme or accent.
function API.OnThemeChanged(fn)
    Check(type(fn) == "function", "OnThemeChanged: fn must be a function")
    ns:OnTheme(function() pcall(fn) end)
    return true
end

-- Messages: a notice in the corner, a line in the middle of the screen, a spoken line (if the player
-- has spoken alerts on), and chat with this add-on's name.
function API.Toast(title, text, icon) if ns.Toast then return pcall(ns.Toast, ns, icon, tostring(title or ""), tostring(text or "")) end end
function API.Flash(text, r, g, b) if ns.Flash then return ns:Flash(tostring(text or ""), r, g, b) end end
function API.Speak(text) if ns.Speak and ns.db and ns.db.speakAlerts then return ns:Speak(tostring(text or "")) end return false end

-- Is one of this add-on's features switched on? (The keys are the ones in /fgui check.)
function API.IsFeatureOn(key) return (ns.db and ns.db[key] and ns.loaded and ns.loaded[key]) and true or false end
-- The player's role as chosen in the setup: "TANK", "HEALER", "DAMAGE" or nil.
function API.GetRole() return ns.db and ns.db.role or nil end

-- (14.0, Starcut ideas 299 and 300) Starcut for other add-ons' frames: their windows, buttons and bars cut and
-- rimmed as this add-on's own, following the player's theme, the frame style and "Starcut on frames only".
-- Classic frames (or "frames only") put them back as they were. A frame that is forbidden is refused; in a
-- fight the work waits until it ends (so protected frames are safe). API.md describes it.
local scWaiting, scWaiter, scCandidate = {}, nil, nil
local function ScUsable(frame)
    if type(frame) ~= "table" or Hidden(frame) then return false end
    if not frame.IsForbidden then return true end
    local ok, forbidden = pcall(frame.IsForbidden, frame)
    return ok and not Hidden(forbidden) and forbidden == false
end
local function ScLocked()
    local ok, locked = pcall(InCombatLockdown)
    return not ok or Hidden(locked) or locked ~= false
end
local function ScDrain()
    if ScLocked() then return end
    local list = scWaiting
    scWaiting = {}
    for _, job in ipairs(list) do
        if ScLocked() then
            if #scWaiting < 128 then scWaiting[#scWaiting + 1] = job end
        else pcall(job) end
    end
end
local function ScEnsureWaiter()
    if scWaiter then return true end
    -- Retain an inert candidate for retries; game frames cannot be destroyed.
    local ok, ready = pcall(function()
        if not scCandidate then scCandidate = CreateFrame("Frame") end
        if not scCandidate then return false end
        if scCandidate:SetScript("OnEvent", ns:Guard("Starcut API", function(self)
            if self == scWaiter then ScDrain() end
        end)) == false then return false end
        if scCandidate:RegisterEvent("PLAYER_REGEN_ENABLED") == false then return false end
        return true
    end)
    if not ok or not ready then
        if scCandidate then
            pcall(scCandidate.UnregisterEvent, scCandidate, "PLAYER_REGEN_ENABLED")
            pcall(scCandidate.SetScript, scCandidate, "OnEvent", nil)
        end
        return false
    end
    scWaiter = scCandidate
    return true
end
local function ScWhenFree(frame, fn)
    local function apply()
        if not ScUsable(frame) or ScLocked() then return false end
        local ok = pcall(fn)
        return ok
    end
    if not ScLocked() then return apply() end
    if #scWaiting >= 128 or not ScEnsureWaiter() then return false end
    scWaiting[#scWaiting + 1] = apply
    return true
end
ns.apiStarcutWaiting = function() return #scWaiting end    -- (for tests)
function API.StarcutIsOn() return ns.StarcutOn() and true or false end
function API.StarcutSkinWindow(frame, kind)
    Check(type(frame) == "table" and frame.CreateTexture and frame.GetRegions, "StarcutSkinWindow: frame must be a frame")
    Check(kind == nil or kind == "window" or kind == "tip", "StarcutSkinWindow: kind must be \"window\" or \"tip\"")
    if not ScUsable(frame) then return false end
    return ScWhenFree(frame, function() ns.StarcutWindow(frame, kind or "window") end)
end
-- parts: { icon = texture, also = { more textures }, cooldown = cooldown frame, ownRim = true when you color the rim }
function API.StarcutSkinButton(button, parts)
    Check(type(button) == "table" and button.CreateTexture, "StarcutSkinButton: button must be a frame")
    Check(parts == nil or type(parts) == "table", "StarcutSkinButton: parts must be a table")
    if not ScUsable(button) then return false end
    return ScWhenFree(button, function() ns:StarcutFacet(button, parts or {}) end)
end
function API.StarcutSkinBar(bar, glow)
    Check(type(bar) == "table" and bar.GetStatusBarTexture and bar.CreateTexture, "StarcutSkinBar: bar must be a status bar")
    if not ScUsable(bar) then return false end
    return ScWhenFree(bar, function() ns:StarcutStyleBar(bar, glow) end)
end
-- The theme's Starcut colors: { rim, ring, shade, shine } as { r, g, b, a } (a copy), and the family.
function API.StarcutColors()
    local live, out = ns.StarcutLive(), { style = ns.style }
    for _, k in ipairs({ "rim", "ring", "shade", "shine" }) do
        local c = live[k]
        out[k] = { c[1], c[2], c[3], c[4] }
    end
    return out
end
-- A texture of yours as the theme's gem (one of FG.StarcutGemShapes for a fixed shape). Returns the shape.
API.StarcutGemShapes = ns.GEM_SHAPES
function API.StarcutGem(texture, shape)
    Check(type(texture) == "table" and texture.SetTexture, "StarcutGem: a texture is needed")
    if shape == nil then ns.SetGem(texture)
    else
        Check(ns.GEM_CELL[shape] ~= nil and shape:sub(1, 5) ~= "shard" and shape ~= "drop", "StarcutGem: no gem shape " .. tostring(shape))
        ns.GemOnto(texture, shape)
    end
    return texture.scGemShape
end
-- fn(isOn) runs when Starcut is switched (frame style, "frames only") and after every change of theme.
function API.OnStarcutChanged(fn)
    Check(type(fn) == "function", "OnStarcutChanged: fn must be a function")
    ns:OnFrameStyle(function(on) pcall(fn, on and true or false) end)
    ns:OnTheme(function() pcall(fn, ns.StarcutOn() and true or false) end)
    return true
end
