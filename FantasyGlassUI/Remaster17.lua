local _, ns = ...
------------------------------------------------------------------------------------------
-- (17.0) The remaster. What the redrawn designs wear that 16.x did not:
--   portrait bezels: the design's own ornate frame round the portrait, in four shapes (portraitShape17),
--     on the player, target and focus frames (portraitBezel17 turns them off). The art comes from the
--     Remastered build; the masks, one per shape, are its openings (tools/art17/make_art17.py).
--   the minimap's slim ring: a thin ring in the accent with tick marks and an N at the top, in place of a
--     compass face, so the whole map shows (minimapRing17).
-- Only our own textures are made, sized, shown and hidden here; nothing in a fight (the callers wait).
------------------------------------------------------------------------------------------
local type = type

local BEZEL = ns.MEDIA .. "starcut\\bezel\\"
-- the designs the Remastered build drew bezels for (their folders)
local BEZEL_DESIGNS = { astral = true, aurora = true, dragonfire = true, eclipse = true, emerald_grove = true,
                        glacier = true, obsidian = true, royal_sovereign = true, sapphire = true }
ns.PORTRAIT_SHAPES17 = { "DIAMOND", "ROUNDED", "CLIPPED", "SQUARE" }
local SHAPE = { DIAMOND = "diamond", ROUNDED = "rounded", CLIPPED = "clipped", SQUARE = "square" }
-- each bezel is 128 across; its opening is 98 across for the diamond and 108 for the others
local OPENING = { diamond = 98, rounded = 108, clipped = 108, square = 108 }

local function Shape(v) return SHAPE[v] or "diamond" end

local function Folder(key)
    local meta = ns.SignatureTheme and ns.SignatureTheme(key) or nil
    if not meta then return nil end
    if type(meta.parts) == "table" then meta = ns.SignatureTheme(meta.parts.rims) or nil end   -- (a mixed design: its rims')
    local folder = meta and ns.SignatureFolder and ns.SignatureFolder(meta)
    return (type(folder) == "string" and BEZEL_DESIGNS[folder]) and folder or nil
end

-- The bezel of theme `key` in `shape`, or nil when the theme has none.
function ns.BezelArt17(key, shape)
    if type(key) ~= "string" then return nil end
    local folder = Folder(key)
    return folder and (BEZEL .. folder .. "_" .. Shape(shape)) or nil
end

-- For a portrait S across: the bezel's size, its mask (under starcut\), and the 3D model's inset
-- (the model can't be cut to shape, so it sits in the largest square inside the opening).
function ns.BezelGeometry17(shape, S)
    local s = Shape(shape)
    local size = S * 128 / OPENING[s]
    local inset = (s == "diamond") and (S / 4 + 1) or 3
    return size, "bezel\\mask_" .. s, inset
end

-- The bezel frame `f` wears now, or nil.
function ns.BezelFor17(f)
    local db = ns.db
    if type(db) ~= "table" or db.portraitBezel17 == false then return nil end
    if ns.StarcutKind and ns.StarcutKind(f) == "party" then return nil end
    if ns.StarcutFrames and not ns.StarcutFrames(f) then return nil end
    return ns.BezelArt17(db.theme, db.portraitShape17)
end

function ns.MapRingArt17() return ns.MEDIA .. "starcut\\map_ring17" end
function ns.MapRingOn17()
    local db = ns.db
    return type(db) == "table" and db.minimapRing17 ~= false
end

-- The slim ring on a round minimap. It stands in for the round map's ring (its alpha goes to nothing, so the
-- code that shows it keeps working); on a square, diamond or cut map it hides. Our own frame on the map:
-- sizing it is allowed in a fight, but it is only ever called from the map's shape code, out of one.
local ring
function ns:ApplyMinimapRing17()
    if type(Minimap) ~= "table" or not CreateFrame then return false end
    local on = ns.MapRingOn17() and ns.minimapShape == "ROUND"
    local old = ns.MinimapRings16 and ns.MinimapRings16()
    if type(old) == "table" and old.SetAlpha then old:SetAlpha(on and 0 or 1) end
    if not on then
        if ring then ring:Hide() end
        return false
    end
    if not ring then
        ring = CreateFrame("Frame", nil, Minimap)
        ring:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 4)
        local t = ring:CreateTexture(nil, "OVERLAY")
        t:SetTexture(ns.MapRingArt17())
        t:SetAllPoints(ring)
        if ns.Paint then ns:Paint(t, "SetVertexColor", "@accent", 1) end
        ring.tex = t
        local function Fit()
            -- the ring's band is 86.5 of the picture's 115 half-width, just outside the map's edge (83 of 115)
            local w = ns.SafeWidth and ns.SafeWidth(Minimap) or 0
            w = (type(w) == "number" and w > 0) and w or 140
            local half = w / 2 * 115 / 83
            ring:ClearAllPoints()
            ring:SetPoint("CENTER", Minimap, "CENTER", 0, 0)
            ring:SetSize(half * 2, half * 2)
        end
        ring.Fit = Fit
        if ns.HookScriptOn then ns:HookScriptOn("minimap", Minimap, "OnSizeChanged", Fit) end
    end
    ring.Fit()
    ring:Show()
    return true
end
