-- Versioned, data-only exchange with the curated website catalog. No network or execution.
local _, ns = ...
local R, S, A = ns.nextRuntime, ns.fantasy15, ns.api
local W = S.workbench
local X = {}
S.exchange = X
local function T(s) return ns.Tr and ns:Tr(s) or s end
local function split(s, sep)
    local a = {}
    for p in (s .. sep):gmatch("(.-)" .. sep) do a[#a + 1] = p end
    return a
end
local function integer(s)
    if type(s) ~= "string" or not s:match("^%d+$") or #s > 5 then return nil end
    return tonumber(s)
end
local function milli(v) return math.floor(v * 1000 + 0.5) end
function X.encode(kind, data)
    if kind == "layout" then
        local a = W.validate(data)
        if not a then return nil, "Invalid layout" end
        local out = { "FGN1", "L" }
        for _, p in ipairs(a) do
            out[#out + 1] = table.concat({ p.id, p.kind, milli(p.x), milli(p.y), milli(p.w), milli(p.h) }, ",")
        end
        local code = table.concat(out, ";")
        if not X.decode(code) then return nil, "Invalid layout" end
        return code
    elseif kind == "animation" then
        local v = W.validateAnimation(data)
        if not v then return nil, "Invalid animation" end
        return table.concat({ "FGN1", "A", v.mode, milli(v.duration), milli(v.opacity) }, ";")
    end
    return nil, "Invalid exchange code"
end
function X.decode(code)
    code = R.string(code)
    if not code or #code > 4096 or not code:match("^[A-Za-z0-9_%,;%-]+$") then return nil, "Invalid exchange code" end
    local parts = split(code, ";")
    if parts[1] ~= "FGN1" then return nil, "Invalid exchange code" end
    if parts[2] == "L" and #parts >= 3 and #parts <= 18 then
        local out = {}
        for i = 3, #parts do
            local p = split(parts[i], ",")
            if #p ~= 6 then return nil, "Invalid exchange code" end
            local x, y, w, h = integer(p[3]), integer(p[4]), integer(p[5]), integer(p[6])
            if not (x and y and w and h) then return nil, "Invalid exchange code" end
            out[#out + 1] = { id = p[1], kind = p[2], x = x / 1000, y = y / 1000, w = w / 1000, h = h / 1000 }
        end
        local v, e = W.validate(out)
        if not v then return nil, e end
        return { kind = "layout", data = v }
    elseif parts[2] == "A" and #parts == 5 then
        local d, o = integer(parts[4]), integer(parts[5])
        if not (d and o) then return nil, "Invalid exchange code" end
        local v, e = W.validateAnimation({ mode = parts[3], duration = d / 1000, opacity = o / 1000 })
        if not v then return nil, e end
        return { kind = "animation", data = v }
    end
    return nil, "Invalid exchange code"
end
function X.apply(code)
    if R.inCombat() then return nil, "Outside combat only" end
    local v, e = X.decode(code)
    if not v then return nil, e end
    if v.kind == "layout" then return W.save(v.data) end
    return W.animation(v.data)
end
local panel, box, status, pending
function X.show()
    if R.inCombat() then return end
    if not panel then
        panel = CreateFrame("Frame", nil, UIParent, ns.template)
        panel:SetSize(570, 275)
        panel:SetPoint("CENTER")
        panel:SetFrameStrata("DIALOG")
        A.Style(panel)
        local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT")
        local title = panel:CreateFontString(nil, "OVERLAY")
        A.StyleText(title, 16, true)
        title:SetPoint("TOPLEFT", 16, -12)
        title:SetText(T("Community marketplace"))
        local url = panel:CreateFontString(nil, "OVERLAY")
        A.StyleText(url, 12)
        url:SetPoint("TOPLEFT", 16, -44)
        url:SetText("https://fantasyglassui.com/marketplace/")
        box = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
        box:SetSize(520, 28)
        box:SetPoint("TOPLEFT", 25, -83)
        box:SetAutoFocus(false)
        box:SetMaxLetters(4096)
        status = panel:CreateFontString(nil, "OVERLAY")
        A.StyleText(status, 12)
        status:SetPoint("TOPLEFT", 16, -125)
        status:SetPoint("RIGHT", -16, 0)
        status:SetJustifyH("LEFT")
        status:SetWordWrap(true)
        box:SetScript("OnTextChanged", function()
            pending = nil
            status:SetText(T("Preview before applying"))
        end)
        local function button(t, x, y, fn)
            local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
            b:SetSize(166, 26)
            b:SetPoint("TOPLEFT", x, y)
            b:SetText(T(t))
            b:SetScript("OnClick", function()
                if not R.inCombat() then fn() end
            end)
        end
        button("Export layout", 16, -175, function()
            local c = X.encode("layout", W.load())
            if c then
                box:SetText(c)
                box:HighlightText()
                box:SetFocus()
            end
        end)
        button("Export animation", 196, -175, function()
            local c = X.encode("animation", W.animation())
            if c then
                box:SetText(c)
                box:HighlightText()
                box:SetFocus()
            end
        end)
        button("Preview", 376, -175, function()
            local c = box:GetText()
            local v, e = X.decode(c)
            pending = v and c or nil
            status:SetText(v and (T(v.kind == "layout" and "Layout panels" or "Animation preview") .. ": " .. (v.kind == "layout" and #v.data or T(({ none = "None", fade = "Fade", glow = "Glow" })[v.data.mode]))) or T(e or "Unavailable"))
        end)
        button("Apply", 376, -220, function()
            if pending and pending == box:GetText() then
                local ok, e = X.apply(pending)
                pending = nil
                status:SetText(T(ok and "Saved" or e or "Unavailable"))
            else
                status:SetText(T("Preview before applying"))
            end
        end)
    end
    pending = nil
    status:SetText(T("Preview before applying"))
    panel:Show()
end
A.RegisterCommand("nexus", X.show, "Community marketplace")
A.RegisterToolWindow("Community marketplace", X.show, { id = "fgui:nexus", category = "The add-on itself" })
