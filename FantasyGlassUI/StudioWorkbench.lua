-- The Studio (14.0; the owner's workbench): a layout designer for a small dashboard of numbers, the dashboard
-- itself, and a preview of the theme's fade and glow. Own, non-secure frames only, all in the add-on's own
-- buttons and dressing (ns:CreateButton, A.Style / ns:Dress, so the theme, Starcut, Larger text and high
-- contrast reach them); nothing opens or moves in a fight.
local _, ns = ...
local H, R, S, A = ns.roadmap, ns.nextRuntime, ns.fantasy15, ns.api
local W = {}
S.workbench = W
local function T(s) return ns.Tr and ns:Tr(s) or s end
local function store() return S.store("workbench") end
local function bound(v, a, b) return math.max(a, math.min(b, v)) end
local function paint(obj, method, role, alpha) if ns.Paint then ns:Paint(obj, method, role, alpha) end end

-- (14.0) The panel kinds are the built-in sources of FantasySentinel.lua (the same numbers Alerts reads).
local widgets = {}
W.KINDS = {}
for _, k in ipairs(S.sourceList()) do
    local s = S.sourceInfo(k)
    if s.panel then
        widgets[k] = s.label
        W.KINDS[#W.KINDS + 1] = k
    end
end
W.widgets = widgets

function W.validate(panels)
    local out = S.layoutCheck(panels, { fewest = 1, least = 0.12, kinds = widgets })   -- (14.0: the one layout check)
    if not out then return nil, "Invalid layout" end
    return out
end
function W.default()
    return { { id = "fps", kind = "fps", x = 0.04, y = 0.04, w = 0.28, h = 0.24 }, { id = "bags", kind = "bags", x = 0.36, y = 0.04, w = 0.28, h = 0.24 } }
end
function W.load()
    local s = store()
    return s and W.validate(s.layout) or W.default()
end
function W.save(p)
    if R.inCombat() then return nil, "Outside combat only" end
    local v, e = W.validate(p)
    if not v then return nil, e end
    local s = store()
    if not s then return nil, "Unavailable" end
    s.previous = W.load()
    s.layout = v
    return true
end
function W.undo()
    local s = store()
    if not s or not s.previous then return nil, "Unavailable" end
    return W.save(s.previous)
end
local function metrics(kind) return S.showValue(kind, S.read(kind)) end

-- (14.0) In the designer a dropped panel lands on a grid of fiftieths, as panels snap in move mode
-- (Snap panels, ns.db.snapPanels; Shift places freely).
function W.snap(v)
    if type(ns.db) == "table" and ns.db.snapPanels == false then return v end
    if R.ask(IsShiftKeyDown) == true then return v end
    return math.floor(v * 50 + 0.5) / 50
end

local modes = { none = true, fade = true, glow = true }
function W.validateAnimation(v)
    if type(v) ~= "table" or not modes[v.mode] or not H.num(v.duration, 0.5, 5) or not H.num(v.opacity, 0.35, 1) then return nil, "Invalid animation" end
    return { mode = v.mode, duration = v.duration, opacity = v.opacity }
end
function W.animation(v)
    local s = store()
    if not s then return nil, "Unavailable" end
    if v then
        if R.inCombat() then return nil, "Outside combat only" end
        local a, e = W.validateAnimation(v)
        if not a then return nil, e end
        s.animation = a
    end
    return W.validateAnimation(s.animation) or { mode = "none", duration = 1, opacity = 0.7 }
end

-- (14.0) Motion: never in a fight, never with Reduce motion or Safe flashing, and while Starcut is worn only
-- when its animations may play (Starcut animations on, high detail, not in a fight with "No Starcut
-- animations in fights"); then at Starcut's speed, within its budget. Nil when all may move, else why not.
function W.stillReason()
    if R.inCombat() then return "Not in a fight." end
    local db = type(ns.db) == "table" and ns.db or {}
    if db.reduceMotion or (ns.Motion and not ns:Motion()) then return "Reduce motion is on, so nothing moves." end
    if db.safeFlash then return "Safe flashing is on, so nothing fades or glows." end
    if ns.StarcutFrames and ns.StarcutMotion and ns.StarcutFrames() and not ns.StarcutMotion() then
        return "Starcut animations are off (Frames and bars > Starcut), so nothing moves."
    end
    return nil
end
local function motionAllowed() return W.stillReason() == nil end
-- What would play for this animation: { from = alpha, duration = seconds, loop = true/false }, or nil.
function W.motionPlan(v)
    if type(v) ~= "table" or not modes[v.mode] or v.mode == "none" or not motionAllowed() then return nil end
    local d = v.duration
    if ns.StarcutFrames and ns.StarcutTime and ns.StarcutFrames() then d = bound(R.number(ns.StarcutTime(d)) or d, 0.25, 10) end
    return { from = v.opacity, duration = d, loop = v.mode == "glow" }
end

-- Pieces, in the add-on's own kit --------------------------------------------------------------------------
local owned = setmetatable({}, { __mode = "k" })
local function frame(parent, w, h, title, size)
    local f = CreateFrame("Frame", nil, parent, ns.template)
    f:SetSize(w, h)
    A.Style(f)
    f:SetClampedToScreen(true)
    local t = f:CreateFontString(nil, "OVERLAY")
    A.StyleText(t, size or 12, true)
    paint(t, "SetTextColor", "@accent")
    t:SetPoint("TOPLEFT", 8, -8)
    t:SetPoint("TOPRIGHT", -8, -8)
    t:SetText(T(title))
    f.title = t
    owned[f] = true
    return f
end
-- A themed button (a plain one only where the add-on's kit is missing, as in the developer tests).
local function newButton(parent, text, w, h, onClick)
    if ns.CreateButton then return ns:CreateButton(parent, text, w, h, onClick) end
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    b:SetText(T(text))
    b:SetScript("OnClick", onClick)
    return b
end
local function button(parent, text, x, y, fn, w)
    local b = newButton(parent, text, w or 90, 24, function() if not R.inCombat() then fn() end end)
    b:SetPoint("TOPLEFT", x, y)
    return b
end
local function label(parent, text, x, y, role)
    local t = parent:CreateFontString(nil, "OVERLAY")
    A.StyleText(t, 12)
    paint(t, "SetTextColor", role or "text")
    t:SetPoint("TOPLEFT", x, y)
    t:SetText(T(text))
    return t
end
local function canEdit(f) return owned[f] and R.frameWritable(f) end
local function canClean(f) return owned[f] and R.frameWritable(f, true) end
local function close(f)
    local b = newButton(f, "X", 22, 20, function() if canClean(f) then f:Hide() end end)
    b:SetPoint("TOPRIGHT", -6, -6)
    if f.title then
        f.title:ClearAllPoints()
        f.title:SetPoint("TOPLEFT", 8, -8)
        f.title:SetPoint("TOPRIGHT", b, "TOPLEFT", -8, -2)
        if f.title.SetWordWrap then f.title:SetWordWrap(false) end
    end
end
local function movable(f, key)                                   -- (a window: dragged where the player likes it)
    if ns.MakeWindowMovable then pcall(ns.MakeWindowMovable, ns, f, key) end
end

local designer, canvas, dashboard, preview, previewAnim, rows, draft, selected, status, anim
local function stopAnimation(f)
    if not f or not canClean(f) then return end
    if f.fguiAnim then f.fguiAnim:Stop() end
    f:SetAlpha(1)
end
local function play(f, v)
    if not v then return end
    if not owned[f] then return end
    stopAnimation(f)
    local plan = W.motionPlan(v)
    if not canEdit(f) or not plan then return end
    if ns.StarcutBudget and not ns.StarcutBudget(R.now()) then return end      -- (Starcut's budget of animations starting at once)
    if not f.fguiAnim then
        local g = f:CreateAnimationGroup()
        local a = g:CreateAnimation("Alpha")
        a:SetOrder(1)
        a:SetSmoothing("IN_OUT")
        f.fguiAnim = g
        f.fguiAlpha = a
    end
    f.fguiAlpha:SetFromAlpha(plan.from)
    f.fguiAlpha:SetToAlpha(1)
    f.fguiAlpha:SetDuration(plan.duration)
    f.fguiAnim:SetLooping(plan.loop and "BOUNCE" or "NONE")
    f.fguiAnim:Play()
end
local function position(f, p, host)
    if not canEdit(f) or not R.frameWritable(host) then return false end
    local w, h = R.number(R.frameRead(host, "GetWidth")), R.number(R.frameRead(host, "GetHeight"))
    if not w or not h or w <= 0 or h <= 0 then return false end
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", host, "TOPLEFT", p.x * w, -p.y * h)
    f:SetSize(p.w * w, p.h * h)
    return true
end
local function panel(host, pool, i)
    if pool[i] then return pool[i] end
    local f = frame(host, 100, 80, "", 11)
    f.value = f:CreateFontString(nil, "OVERLAY")
    A.StyleText(f.value, 18, true)
    paint(f.value, "SetTextColor", "text")
    f.value:SetPoint("TOPLEFT", 8, -28)
    pool[i] = f
    return f
end

-- The dashboard ------------------------------------------------------------------------------------------
local dashRows = {}
local cancelDash
local function updateDash()
    if not dashboard or not canEdit(dashboard) or R.boolean(R.frameRead(dashboard, "IsShown")) ~= true then return end
    for _, f in ipairs(dashRows) do
        if canEdit(f) and R.boolean(R.frameRead(f, "IsShown")) == true then
            f.value:SetText(metrics(f.kind) or T("Unavailable"))
            if not motionAllowed() then stopAnimation(f) end
        end
    end
end
function W.dashboard()
    if R.inCombat() then return nil, "Outside combat only" end
    if not dashboard then
        dashboard = frame(UIParent, 600, 350, "Studio dashboard", 14)
        dashboard:SetPoint("CENTER", 0, -180)
        close(dashboard)
        dashboard.host = CreateFrame("Frame", nil, dashboard)
        dashboard.host:SetSize(576, 300)
        dashboard.host:SetPoint("TOPLEFT", 12, -38)
        dashboard:SetScript("OnHide", function()
            if cancelDash then cancelDash(); cancelDash = nil end
            for _, f in ipairs(dashRows) do stopAnimation(f) end
        end)
        -- (14.0) one panel of move mode (/fgui move): dragged and snapped with the others, its place kept with
        -- theirs. The panels inside keep the designer's layout, which is a share of the dashboard (the
        -- layout codes shared on the website are written that way).
        if ns.RegisterMovable and type(ns.db) == "table" and type(ns.db.pos) == "table" and type(ns.db.scale) == "table" then
            pcall(ns.RegisterMovable, ns, dashboard, "studioDashboard", "Studio dashboard")
        end
    end
    if not canEdit(dashboard) or not R.frameWritable(dashboard.host) then return nil, "Unavailable" end
    for _, f in ipairs(dashRows) do
        if not canEdit(f) then return nil, "Unavailable" end
    end
    for _, f in ipairs(dashRows) do
        f:Hide()
        stopAnimation(f)
    end
    for i, p in ipairs(W.load()) do
        local f = panel(dashboard.host, dashRows, i)
        f.kind = p.kind
        f.title:SetText(T(widgets[p.kind]))
        if position(f, p, dashboard.host) then
            f:Show()
            play(f, W.animation())
        else
            f:Hide()
        end
    end
    dashboard:Show()
    updateDash()
    if not cancelDash then cancelDash = R.every("studio:metrics", 1, updateDash, true) end
    return true
end

-- Refresh only an already visible dashboard after an authorized workspace change.
function W.refreshVisible()
    if not dashboard or R.inCombat() or R.boolean(R.frameRead(dashboard,'IsShown'))~=true then return false end
    return W.dashboard()
end

-- The designer -----------------------------------------------------------------------------------------
local function render()
    if not canEdit(designer) or not R.frameWritable(canvas) then return end
    for _, f in ipairs(rows) do
        if not canEdit(f) then return end
    end
    for _, f in ipairs(rows) do f:Hide() end
    for i, p in ipairs(draft) do
        local f = panel(canvas, rows, i)
        f.title:SetText(T(widgets[p.kind]))
        f.value:SetText(metrics(p.kind) or T("Unavailable"))
        f.index = i
        if not position(f, p, canvas) then return end
        f:Show()
        paint(f, "SetBackdropBorderColor", i == selected and "@accent" or "@border", 1)     -- (the chosen panel's rim in the accent)
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnMouseDown", function(self)
            selected = self.index
            render()
        end)
        f:SetScript("OnDragStart", function(self)
            if canEdit(self) then
                selected = self.index
                self:StartMoving()
            end
        end)
        f:SetScript("OnDragStop", function(self)
            if not canClean(self) then return end
            self:StopMovingOrSizing()
            if not canEdit(self) or not R.frameWritable(canvas) then return end
            local q = draft[self.index]
            local l, t = R.number(R.frameRead(self, "GetLeft")), R.number(R.frameRead(self, "GetTop"))
            local cl, ct = R.number(R.frameRead(canvas, "GetLeft")), R.number(R.frameRead(canvas, "GetTop"))
            local w, h = R.number(R.frameRead(canvas, "GetWidth")), R.number(R.frameRead(canvas, "GetHeight"))
            if q and l and t and cl and ct and w and h and w > 0 and h > 0 then
                q.x = bound(W.snap((l - cl) / w), 0, 1 - q.w)
                q.y = bound(W.snap((ct - t) / h), 0, 1 - q.h)
            end
            render()
        end)
        if not f.handle then
            local g = CreateFrame("Button", nil, f)
            g:SetSize(16, 16)
            g:SetPoint("BOTTOMRIGHT", -2, 2)
            g:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
            if ns.StarcutGrip and g.GetNormalTexture then pcall(ns.StarcutGrip, ns, g:GetNormalTexture()) end   -- (Starcut: the gems in the corner)
            g:RegisterForDrag("LeftButton")
            f.handle = g
            g:SetScript("OnDragStart", function()
                if canEdit(f) and R.frameWritable(canvas) then
                    local w, h = R.number(R.frameRead(canvas, "GetWidth")), R.number(R.frameRead(canvas, "GetHeight"))
                    if not w or not h or w <= 0 or h <= 0 then return end
                    selected = f.index
                    f:SetResizable(true)
                    f:SetResizeBounds(w * 0.12, h * 0.12, w, h)
                    f:StartSizing("BOTTOMRIGHT")
                end
            end)
            g:SetScript("OnDragStop", function()
                if not canClean(f) then return end
                f:StopMovingOrSizing()
                if not canEdit(f) or not R.frameWritable(canvas) then return end
                local q = draft[f.index]
                local w, h = R.number(R.frameRead(f, "GetWidth")), R.number(R.frameRead(f, "GetHeight"))
                local cw, ch = R.number(R.frameRead(canvas, "GetWidth")), R.number(R.frameRead(canvas, "GetHeight"))
                if q and w and h and cw and ch and cw > 0 and ch > 0 then
                    q.w = bound(W.snap(w / cw), 0.12, 1 - q.x)
                    q.h = bound(W.snap(h / ch), 0.12, 1 - q.y)
                end
                render()
            end)
        end
    end
    local overlaps = #S.overlaps(draft)
    status:SetText(T("Overlaps") .. ": " .. overlaps)
    paint(status, "SetTextColor", overlaps > 0 and "@accent" or "dim")
end
-- Existing shared list windows retain their own drag behavior; the studio only
-- enables a bounded resize grip and a one-shot cosmetic fade on explicit request.
local listAnimations = setmetatable({}, { __mode = "k" })
function W.previewList(key)
    local f = ns.ListStudioFrame and ns.ListStudioFrame(key)
    if not f or not motionAllowed() then return false end
    local plan = W.motionPlan(W.animation())
    if not plan then return false end
    local a = listAnimations[f]
    if not a then
        local g = f:CreateAnimationGroup()
        local alpha = g:CreateAnimation("Alpha")
        alpha:SetOrder(1)
        alpha:SetSmoothing("IN_OUT")
        a = { g = g, alpha = alpha }
        listAnimations[f] = a
    end
    a.g:Stop()
    a.alpha:SetFromAlpha(plan.from)
    a.alpha:SetToAlpha(1)
    a.alpha:SetDuration(plan.duration)
    a.g:SetLooping("NONE")
    a.g:Play()
    return true
end
function W.existing()
    if R.inCombat() or not ns.ListStudioEntries or not ns.ShowList then return end
    local list = {}
    for _, v in ipairs(ns.ListStudioEntries()) do
        local key = v.key
        list[#list + 1] = { left = v.title, tip = { T("Click to edit window"), T("Right-click to preview fade") },
                            click = function(which) if which == "RightButton" then W.previewList(key) else ns:EditListWindow(key) end end }
    end
    return ns:ShowList("FGListStudio", "Existing tool windows", list, "Open a tool first. Only addon-owned list windows can be edited.", 540, 360)
end
function W.show()
    if R.inCombat() then return nil, "Outside combat only" end
    if not designer then
        designer = frame(UIParent, 660, 470, "Studio layout designer", 14)
        designer:SetPoint("CENTER")
        designer:SetFrameStrata("DIALOG")
        close(designer)
        movable(designer, "studioDesigner")
        rows = {}
        canvas = CreateFrame("Frame", nil, designer, ns.template)
        canvas:SetSize(620, 310)
        canvas:SetPoint("TOPLEFT", 20, -70)
        A.Style(canvas, 0.6)
        canvas:SetClipsChildren(true)
        status = label(designer, "Overlaps", 20, -393, "dim")
        for i, k in ipairs(W.KINDS) do
            local kind = k
            button(designer, widgets[k], 20 + (i - 1) * 155, -38, function()
                if #draft < 16 then
                    local id = 1
                    local used = {}
                    for _, p in ipairs(draft) do used[p.id] = true end
                    while used["panel" .. id] do id = id + 1 end
                    draft[#draft + 1] = { id = "panel" .. id, kind = kind, x = 0.05, y = 0.35, w = 0.25, h = 0.24 }
                    selected = #draft
                    render()
                end
            end, 145)
        end
        button(designer, "Remove", 20, -425, function()
            if selected and #draft > 1 then
                table.remove(draft, selected)
                selected = nil
                render()
            end
        end)
        button(designer, "Reset", 120, -425, function()
            draft = W.default()
            selected = nil
            render()
        end)
        button(designer, "Undo", 220, -425, function()
            if W.undo() then
                draft = W.load()
                render()
            end
        end)
        button(designer, "Save", 320, -425, function()
            local ok, e = W.save(draft)
            status:SetText(T(ok and "Saved" or e or "Unavailable"))
            if ok and dashboard and R.boolean(R.frameRead(dashboard, "IsShown")) == true then W.dashboard() end
        end)
        button(designer, "Dashboard", 420, -425, W.dashboard, 105)
        button(designer, "Tools", 535, -425, W.existing, 105)
        designer:SetScript("OnHide", function()
            for _, f in ipairs(rows) do
                if canClean(f) then f:StopMovingOrSizing() end
            end
        end)
    end
    draft = W.load()
    selected = nil
    render()
    designer:Show()
    return true
end

-- The animation preview --------------------------------------------------------------------------------
local modeButtons = {}
local function drawPreview()
    preview.settings:SetText(T("Duration") .. ": " .. ("%.1f"):format(anim.duration) .. "  " .. T("Opacity") .. ": " .. ("%.2f"):format(anim.opacity))
    preview.still:SetText(T(W.stillReason() or ""))
    for mode, b in pairs(modeButtons) do paint(b, "SetBackdropBorderColor", mode == anim.mode and "@accent" or "@border", 1) end
end
function W.showAnimation()
    if R.inCombat() then return nil, "Outside combat only" end
    if not preview then
        preview = frame(UIParent, 450, 300, "Studio animation preview", 14)
        preview:SetPoint("CENTER")
        preview:SetFrameStrata("DIALOG")
        close(preview)
        movable(preview, "studioAnimation")
        previewAnim = frame(preview, 400, 75, "Animation preview")
        previewAnim:SetPoint("TOPLEFT", 25, -42)
        local function adjust(key, delta, min, max)
            anim[key] = bound(anim[key] + delta, min, max)
            drawPreview()
            play(previewAnim, anim)
        end
        for i, k in ipairs({ "none", "fade", "glow" }) do
            local mode = k
            modeButtons[k] = button(preview, ({ none = "None", fade = "Fade", glow = "Glow" })[k], 20 + (i - 1) * 130, -130, function()
                anim.mode = mode
                drawPreview()
                play(previewAnim, anim)
            end, 120)
            if modeButtons[k].HookScript then modeButtons[k]:HookScript("OnLeave", drawPreview) end   -- (the chosen one keeps its rim)
        end
        preview.settings = label(preview, "", 20, -168)
        preview.still = label(preview, "", 20, -270, "dim")
        button(preview, "Duration -", 20, -191, function() adjust("duration", -0.5, 0.5, 5) end)
        button(preview, "Duration +", 120, -191, function() adjust("duration", 0.5, 0.5, 5) end)
        button(preview, "Opacity -", 220, -191, function() adjust("opacity", -0.1, 0.35, 1) end)
        button(preview, "Opacity +", 320, -191, function() adjust("opacity", 0.1, 0.35, 1) end)
        button(preview, "Preview", 20, -235, function() play(previewAnim, anim) end)
        button(preview, "Save", 120, -235, function()
            W.animation(anim)
            if dashboard and R.boolean(R.frameRead(dashboard, "IsShown")) == true then W.dashboard() end
        end)
        preview:SetScript("OnHide", function() stopAnimation(previewAnim) end)
        preview:SetScript("OnUpdate", function()
            if canClean(previewAnim) and not motionAllowed() and previewAnim.fguiAnim and R.boolean(R.frameRead(previewAnim.fguiAnim, "IsPlaying")) == true then
                stopAnimation(previewAnim)
            end
        end)
    end
    anim = W.animation()
    drawPreview()
    preview:Show()
    play(previewAnim, anim)
    return true
end

-- Stop cosmetic motion and editing on combat entry; no protected frames are manipulated.
R.subscribe("studio:combat", "PLAYER_REGEN_DISABLED", function()
    if designer and canClean(designer) then designer:Hide() end
    if preview and canClean(preview) then preview:Hide() end
    for _, f in ipairs(dashRows) do stopAnimation(f) end
    for f, a in pairs(listAnimations) do
        if R.frameWritable(f, true) then a.g:Stop() end
    end
end)
-- (the command lines keep single quotes: tests/fgui_dev/command_registry.lua reads them)
A.RegisterCommand('studio', W.show, "Studio layout designer")
A.RegisterCommand('animation', W.showAnimation, "Studio animation preview")
A.RegisterCommand('studiodash', W.dashboard, "Studio dashboard")
A.RegisterCommand('studiotools', W.existing, "Edit existing tool windows")
A.RegisterToolWindow("Studio layout designer", W.show, { id = "fgui:studio", category = "The add-on itself" })
A.RegisterToolWindow("Studio animation preview", W.showAnimation, { id = "fgui:animation", category = "The add-on itself" })
A.RegisterToolWindow("Studio dashboard", W.dashboard, { id = "fgui:studiodash", category = "The add-on itself" })
