local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (14.5) Guides anyone can write: what a written guide's reader and writer get besides the editors (Guide.lua,
-- GuideEditor.lua). All of it is words and numbers: nothing in a guide is ever run.
--   Report a step (idea 136): the panel's "..." and a step's right-click menu give a line to copy, with the guide,
--     the step and where you are, to post on Discord or GitHub. Nothing is sent from the game.
--   A step's picture (idea 129): "picture: https://..." under a step; the menu gives its address to copy (the game
--     opens no web pages).
--   Recording (idea 130): besides quests, a recording takes the flights you take, the flight points you learn and
--     where you set your hearthstone.
------------------------------------------------------------------------------------------

-- Where the guide you follow is, and the number of `step` in it (the step you are on when `step` is nil).
local function Following(step)
    local st = ns.GuideState and ns.GuideState()
    local guide = st and ns:GuideGet(st.name)
    if type(guide) ~= "table" or type(guide.steps) ~= "table" then return nil end
    if step == nil then return guide, st.at or 1, guide.steps[st.at or 1] end
    for i, s in ipairs(guide.steps) do if s == step then return guide, i, s end end
    return guide, nil, step
end
local function Readable(v, kind) if type(v) == kind and not Secret(v) then return v end end

-- The report, one line to copy. `me`: { level, map, x, y } (any may be missing).
function ns.GuideReportText(guide, index, step, me)
    local name = type(guide) == "table" and guide.name
    if type(name) ~= "string" or (ns.GuideHiddenName and ns.GuideHiddenName(name)) then name = ns:Tr("Plan my route") end
    local parts = { "Fantasy Glass UI " .. tostring(ns.version or "") .. " guide report", "guide: " .. name }
    if type(guide) == "table" and type(guide.author) == "string" then parts[#parts + 1] = "author: " .. guide.author end
    if type(guide) == "table" and type(guide.version) == "number" then parts[#parts + 1] = "version: " .. guide.version end
    local ok, line = pcall(ns.GuideLine, step)
    parts[#parts + 1] = "step " .. tostring(index or "?") .. ": " .. ((ok and type(line) == "string") and line or "?")
    me = type(me) == "table" and me or {}
    if me.level then parts[#parts + 1] = "level " .. me.level end
    if me.map and me.x and me.y then parts[#parts + 1] = format("I am at %d:%.1f,%.1f", me.map, me.x, me.y) end
    parts[#parts + 1] = "what went wrong: "
    return (table.concat(parts, " / "):gsub("|", "/"))
end
function ns:GuideReportStep(step)
    local guide, index, s = Following(step)
    s = s or step
    if type(s) ~= "table" then return false end
    local me = { level = Readable(UnitLevel and UnitLevel("player"), "number") }
    if ns.GuideHere then me.map, me.x, me.y = ns.GuideHere() end
    ns:ShowCopyBox(ns.GuideReportText(guide, index, s, me),
        format(ns:Tr("Copy this (Ctrl+C), add what went wrong, and post it on Discord (%s) or GitHub."), tostring(ns.discordInvite or "")))
    return true
end
function ns:GuidePictureStep(step)
    local _, _, s = Following(step)
    s = s or step
    if type(s) ~= "table" or type(s.link) ~= "string" then return false end
    ns:ShowCopyBox(s.link, ns:Tr("The game opens no web pages: copy this (Ctrl+C) and open it in your browser."))
    return true
end
local function HasPicture(step) return type(step) == "table" and type(step.link) == "string" end
local function IsStep(step) return type(step) == "table" end
-- (14.5) on the planned route's panel a plain note (the planner's own words) has nothing to report: the panel's
-- right-click stays free there, as before
local function IsRouteStep(step) return type(step) == "table" and step.kind ~= "note" end
if ns.GuideRegisterAction then
    ns.GuideRegisterAction("panel", "guidePicture", "See the picture for this step", function(step) ns:GuidePictureStep(step) end, HasPicture, true)
    ns.GuideRegisterAction("step", "guidePicture", "See the picture for this step", function(step) ns:GuidePictureStep(step) end, HasPicture)
    ns.GuideRegisterAction("panel", "guideReport", "Report a problem with this step", function(step) ns:GuideReportStep(step) end, IsStep, true)
    ns.GuideRegisterAction("step", "guideReport", "Report a problem with this step", function(step) ns:GuideReportStep(step) end, IsRouteStep)
end

------------------------------------------------------------------------------------------
-- Recording flights and the hearthstone (idea 130)
------------------------------------------------------------------------------------------
-- The flight point in the flight master's slot `slot`: its number and name (the map must be open).
local function Node(slot)
    if type(slot) ~= "number" then return nil end
    local id, name
    if C_TaxiMap and C_TaxiMap.GetAllTaxiNodes then
        local map = GetTaxiMapID and Readable(select(2, pcall(GetTaxiMapID)), "number")
        local ok, list = pcall(C_TaxiMap.GetAllTaxiNodes, map)
        if ok and type(list) == "table" then
            for _, n in ipairs(list) do
                if type(n) == "table" and Readable(n.slotIndex, "number") == slot then
                    id, name = Readable(n.nodeID, "number"), Readable(n.name, "string")
                end
            end
        end
    end
    if not name and TaxiNodeName then
        local ok, t = pcall(TaxiNodeName, slot)
        name = ok and Readable(t, "string") or nil
    end
    return id, (name and name ~= "") and ns.GuideCleanText(name) or nil
end
-- The slot of the flight point you stand at, while the flight master's map is open.
local function CurrentSlot()
    if not (NumTaxiNodes and TaxiNodeGetType) then return nil end
    local ok, count = pcall(NumTaxiNodes)
    count = ok and Readable(count, "number") or 0
    for i = 1, count do
        local okT, t = pcall(TaxiNodeGetType, i)
        if okT and Readable(t, "string") == "CURRENT" then return i end
    end
end
-- Add a step to the recording, where you stand. True when it was added.
function ns.GuideRecordPlace(kind, fields)
    local rec = ns.guideRecording
    if type(rec) ~= "table" or type(rec.steps) ~= "table" or not ns.guideKinds[kind] then return false end
    local step = { kind = kind }
    for k, v in pairs(type(fields) == "table" and fields or {}) do step[k] = v end
    if ns.GuideHere then
        local map, x, y = ns.GuideHere()
        if map and x and y then step.map, step.x, step.y = map, x, y end
    end
    if kind == "learnflight" and type(step.node) ~= "number" then return false end
    local added = ns.GuideRecordStep(rec, step)
    if added then ns:GuideSave(rec) end
    return added
end
local newPathAt                                              -- (a flight point learned: when, until the map says which)
local function Now() return (GetTime and GetTime()) or 0 end
local function LearnedHere()
    local slot = CurrentSlot()
    if not slot then return false end
    local id, name = Node(slot)
    newPathAt = nil
    return ns.GuideRecordPlace("learnflight", { node = id, text = name })
end
ns.guideAuthoringTest = { Node = Node, CurrentSlot = CurrentSlot, LearnedHere = LearnedHere,
                          Pending = function(v) if v ~= nil then newPathAt = v or nil end; return newPathAt end }
if hooksecurefunc and type(TakeTaxiNode) == "function" then
    pcall(hooksecurefunc, "TakeTaxiNode", function(slot)
        if not ns.guideRecording then return end
        pcall(function()
            local id, name = Node(slot)
            ns.GuideRecordPlace("fly", { node = id, text = name })
        end)
    end)
end
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "UI_INFO_MESSAGE", "TAXIMAP_OPENED", "HEARTHSTONE_BOUND" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Guide recording places", function(_, event, a, b)
        if not ns.guideRecording then return end
        if event == "UI_INFO_MESSAGE" then
            local msg = Readable(b, "string") or Readable(a, "string")     -- (message type first on today's client)
            if msg and type(ERR_NEWTAXIPATH) == "string" and msg == ERR_NEWTAXIPATH then
                newPathAt = Now()
                LearnedHere()                                    -- (the map is often open already; else when it opens)
            end
        elseif event == "TAXIMAP_OPENED" then
            if newPathAt and Now() - newPathAt < 120 then LearnedHere() end
        elseif event == "HEARTHSTONE_BOUND" then
            local ok, where = pcall(function() return GetBindLocation and GetBindLocation() end)
            where = ok and Readable(where, "string") or nil
            ns.GuideRecordPlace("bind", { text = where and ns.GuideCleanText(where) or nil })
        end
    end))
end
