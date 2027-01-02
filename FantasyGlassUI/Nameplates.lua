local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

-- Nameplate designer (11.0.1): what a nameplate shows and how big, from the Bars and frames tab.
-- Width and height are the game's own nameplate scale (plateW, plateH); the rest is ns.db.plateDesign.
ns.PLATE_DEFAULT = { nameSize = 10, nameShow = true, healthPos = "CENTER", healthSize = 9, castHeight = 8, castTextSize = 8,
                     auraSize = 18, auraMax = 5, auraMine = true, threat = true, threatEdge = true, highlight = true, questMarks = true }
function ns.PlateDesign()
    local d = type(ns.db and ns.db.plateDesign) == "table" and not Secret(ns.db.plateDesign) and ns.db.plateDesign or {}
    local out = {}
    for k, v in pairs(ns.PLATE_DEFAULT) do
        if d[k] == nil then out[k] = v else out[k] = d[k] end
    end
    local function clamp(k, lo, hi) out[k] = ns.LayoutNumber(out[k], lo, hi, ns.PLATE_DEFAULT[k], k == "auraMax") end
    clamp("nameSize", 6, 18); clamp("healthSize", 6, 18); clamp("castHeight", 4, 20); clamp("castTextSize", 6, 14)
    clamp("auraSize", 10, 32); clamp("auraMax", 0, 8)
    return out
end
-- (13.0.1) Where things sit round an enemy's bar, so none covers another:
--   the name over the bar, clear of the ring round your target;
--   the debuffs over the name;
--   at the bar's left, the level first, then the quest marks further out.
function ns.PlateNameGap()
    return 3 + ns.LayoutNumber(ns.db and ns.db.targetOutline, 0, 8, 0)
end
function ns.PlateAuraLift()
    local pd = ns.PlateDesign()
    if not pd.nameShow then return 16 end
    return math.max(16, ns.PlateNameGap() + math.ceil(pd.nameSize * 1.25 * math.max(1, tonumber(ns.fontScale) or 1)) + 2)
end
function ns.PlateLevelSlot()                                  -- room for "60" or "??", and the gap before the bar
    return ns.PlateSideGap() + math.ceil(ns.PlateDesign().nameSize * 1.3 * math.max(1, tonumber(ns.fontScale) or 1))
end
-- (14.0) Marks on nameplates (Starcut ideas 162-180), ns.db.plateMarks: small diamonds on the two points of
-- your target's bar (hollow ones on your focus's), a gem for an elite or a rare, the raid marker in a diamond,
-- a notch where "execute" begins, friendly plates a little slimmer and pets' plates shorter.
function ns.PlateMarksOn() return ns.db and ns.db.plateMarks ~= false or false end
-- (14.5) The dark plate behind the health text (Starcut) has its own switch, plateHealthPlate, no longer the marks'.
function ns.PlateHealthPlateOn() return ns.db and ns.db.plateHealthPlate ~= false or false end
-- How far from the bar's end the level (left) and whatever stands at the right begin: clear of the diamonds on its points.
function ns.PlateSideGap() return ns.PlateMarksOn() and 8 or 3 end
-- The gem beside an elite's or a rare's bar, as the diamond portraits say it: the tone of the gem and of the
-- rim round it (an elite's in the theme's ring color, a rare's silver, a rare elite's silver in gold, a boss's gold).
function ns.PlateGem(classification)
    if type(classification) ~= "string" or ns:IsSecret(classification) then return nil end
    if classification ~= "elite" and classification ~= "rare" and classification ~= "rareelite" and classification ~= "worldboss" then return nil end
    return ns.StarcutRingLook(classification)
end
-- What stands right of the bar, in a row: the gem, then the raid marker, then the resource text.
-- Returns where the gem's and the marker's middles are, and where the text begins.
function ns.PlateTray(gem, raid)
    local x = ns.PlateSideGap()
    local gemX, raidX
    if gem then gemX = x + 7; x = x + 16 end
    if raid then raidX = x + 10; x = x + 22 end
    return gemX, raidX, x
end
-- How much a plate's bar is drawn in from the game's: a friendly unit's a little slimmer, a pet's shorter.
function ns.PlateShapeFor(foe, pet)
    return pet and 14 or 0, ((not foe) and 2 or 0) + (pet and 1 or 0)
end
-- Where "execute" begins, as a share of health: the same as the execute line on the target frame, and shown
-- only while that is switched on (0: no notch).
function ns.PlateExecutePct()
    if not (ns.db and ns.db.executeLine and ns.PlateMarksOn()) then return 0 end
    return ns.ExecutePct and ns.ExecutePct() or math.max(1, math.min(99, math.floor(tonumber(ns.db.executePct) or 20)))     -- (14.5: by class)
end

-- (14.5) "Nameplate casts: important spells only" (plateCastImportant): a cast the game does not count as
-- important (C_Spell.IsSpellImportant) is kept out of sight. The game may hide the answer in a fight; then the
-- bar's alpha is set from it by the game itself. Where the game cannot say, every cast shows.
function ns.PlateCastImportantAlpha(bar, spellID)
    if not (ns.db and ns.db.plateCastImportant) then bar:SetAlpha(1); return 1 end
    local fn = C_Spell and C_Spell.IsSpellImportant
    if type(fn) ~= "function" or (not Secret(spellID) and spellID == nil) then bar:SetAlpha(1); return 1 end
    local ok, important = pcall(fn, spellID)
    if not ok then bar:SetAlpha(1); return 1 end
    if Secret(important) then
        if not (bar.SetAlphaFromBoolean and pcall(bar.SetAlphaFromBoolean, bar, important, 1, 0)) then bar:SetAlpha(1) end
        return true
    end
    local a = important and 1 or 0
    bar:SetAlpha(a)
    return a
end

-- Readable channels drain, while opaque client timings stay on the native absolute-time path.
function ns.PlateCastValue(nowMS, startMS, endMS, channel)
    if channel and not Secret(startMS) and not Secret(endMS) and type(startMS) == "number"
        and type(endMS) == "number" and endMS > startMS then
        return math.max(startMS, math.min(endMS, startMS + endMS - nowMS))
    end
    return nowMS
end

ns:NewModule("nameplates", function()
    if not (C_NamePlate and C_NamePlate.GetNamePlateForUnit) then return end
    local th = ns.theme
    local extrasOn = ns.db.plateExtras
    local getAura = ns.GetAura

    local function HealthBar(uf)
        return uf.healthBar or uf.healthbar or (uf.HealthBarsContainer and uf.HealthBarsContainer.healthBar)
    end

    local function Usable(frame)
        return type(frame) == "table" and not (frame.IsForbidden and frame:IsForbidden())
    end
    local IsTexture = ns.IsTextureObject

    -- "This is your target": the game marks it with a thick yellow box around the health bar and
    -- another around the level badge (both called selectedBorder). Those are hidden; the game still
    -- shows and hides them, so we read that and turn our own thin rims to the accent color instead.
    local plates = setmetatable({}, { __mode = "k" })        -- unit frame -> was it selected last time we looked
    local PlateMarks                                         -- (14.0: made below; your target's plate is marked from here too)
    -- (14.0) A bar color fitted to the theme, its meaning kept (ns.ThemeBar, as the unit frames do): only on a
    -- bar of ours on a real plate, only a color that can be read, and never with color-blind safe colors.
    local function Fit(own, r, g, b)
        if rawget(own, "suiThemed") ~= true or rawget(own, "sui17Raw") or type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number"
            or Secret(r) or Secret(g) or Secret(b) or not ns.ThemeBar or (ns.ColorVision and ns:ColorVision()) then return r, g, b end
        return ns.ThemeBar(r, g, b)
    end
    -- The rim round the bar (Starcut: its edge line): the accent on your target; otherwise, with
    -- "threat on the edge" on, the threat color (11.14: a tank sees which mob is slipping); otherwise plain.
    function ns.PlateEdge(bar, badge, selected)
        if not bar then return end
        local t = rawget(bar, "scThreat")
        bar = rawget(bar, "suiOwn") or bar                   -- (our own bar wears the colors)
        for _, rim in ipairs({ bar.suiBorder, badge and badge.suiBorder }) do
            if selected then ns:Paint(rim, "SetBackdropBorderColor", "@accent", 1)
            elseif t and rim == bar.suiBorder then ns:Unpaint(rim, "SetBackdropBorderColor"); rim:SetBackdropBorderColor(t[1], t[2], t[3], 1)
            else ns:Paint(rim, "SetBackdropBorderColor", "@border", 1) end           -- back to the rim every plate has
        end
        local edge = bar.sc and bar.sc.edge                  -- (Starcut has no box: its edge line takes the color)
        if edge then
            if selected then ns:Paint(edge, "SetVertexColor", "@accent", 1)
            elseif t then ns:Unpaint(edge, "SetVertexColor"); edge:SetVertexColor(t[1], t[2], t[3], 1)
            else ns:Paint(edge, "SetVertexColor", "@scRim", 0.8) end        -- (14.0: back to the theme's Starcut rim)
        end
        bar.scEdgeShown = selected and "target" or (t and "threat") or "plain"
        if ns.PlateThreatBold then ns.PlateThreatBold(bar, (not selected) and t or nil) end    -- (15.0, idea 123) clearer threat edges
        -- (12.1) "Outline round my target": a thick ring of its own, as wide as chosen, so the target
        -- stands out from a crowd of plates even at a glance
        local width = tonumber(ns.db and ns.db.targetOutline) or 0
        local ring = rawget(bar, "suiTargetRing")
        if selected and width > 0 then
            if not ring then
                ring = CreateFrame("Frame", nil, bar, ns.template)
                ring:SetFrameLevel((bar:GetFrameLevel() or 1) + 4)
                bar.suiTargetRing = ring
            end
            if ring.suiWidth ~= width then
                ring:SetBackdrop({ edgeFile = ns.FLAT, edgeSize = width })
                ring:ClearAllPoints()
                ring:SetPoint("TOPLEFT", bar, "TOPLEFT", -width - 1, width + 1)
                ring:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", width + 1, -width - 1)
                ring.suiWidth = width
            end
            if ns:ColorVision() == "none" then ns:Unpaint(ring, "SetBackdropBorderColor"); ring:SetBackdropBorderColor(1, 1, 1, 1)
            else ns:Paint(ring, "SetBackdropBorderColor", "@accent", 1) end
            ring:Show()
        elseif ring then
            ring:Hide()
        end
        if ns.PlateEdge17 then pcall(ns.PlateEdge17, bar, selected) end     -- (17.0: the target's glow in the design's accent, Plates17.lua)
        return bar
    end
    local function Marks(uf)
        local bar = uf.healthBar or uf.healthbar or (uf.HealthBarsContainer and uf.HealthBarsContainer.healthBar)
        local badge = uf.PlayerLevelDiffFrame
        return bar, (type(badge) == "table") and badge or nil
    end
    local lit = setmetatable({}, { __mode = "k" })            -- (13.5.9) the plates showing the target's edge now
    local function ShowSelection(uf)
        local bar, badge = Marks(uf)
        local mark = bar and bar.selectedBorder
        if not IsTexture(mark) then return end
        local badgeMark = badge and badge.selectedBorder
        if mark:GetAlpha() ~= 0 then mark:SetAlpha(0) end
        if IsTexture(badgeMark) and badgeMark:GetAlpha() ~= 0 then badgeMark:SetAlpha(0) end
        local selected = mark:IsShown() and true or false
        if not ns.PlateDesign().highlight then selected = false end
        if plates[uf] == selected then return end
        plates[uf] = selected
        lit[uf] = selected or nil
        ns.PlateEdge(bar, badge, selected)
        local unit = rawget(uf, "unit") or uf.unit
        if PlateMarks and type(unit) == "string" then pcall(PlateMarks, uf, unit) end       -- (14.0: the diamonds on its points)
    end

    -- (13.5.11) Our bar takes the game's bar color as it is now, when the two differ.
    function ns.PlateFollowColor(bar)
        local own = type(bar) == "table" and rawget(bar, "suiOwn")
        if not own then return end
        local okC, r, g, b = pcall(bar.GetStatusBarColor, bar)
        if not okC or r == nil then return end
        if type(r) ~= "number" or Secret(r) or Secret(g) or Secret(b) then   -- (a hidden color: passed on as it is)
            pcall(own.SetStatusBarColor, own, r, g, b)
            return
        end
        r, g, b = Fit(own, r, g, b)
        local r0, g0, b0 = ns.SafeColor(own, "GetStatusBarColor")      -- (14.5: all three plain, or nil)
        if r0 and math.abs(r0 - r) < 0.01 and math.abs(g0 - g) < 0.01
            and math.abs(b0 - b) < 0.01 then return end
        pcall(own.SetStatusBarColor, own, r, g, b)
    end
    -- (13.5.11) The game's own color back on its bar, after ours (threat, class) is taken off. The game
    -- notes the color it last set (bar.r, .g, .b) and sets it again only when that changes, so it would
    -- never undo ours: its note is read (not written, which would taint it) and put back.
    function ns.PlateGameColor(frame, bar, unit)
        if type(bar) ~= "table" then return end
        local r, g, b = rawget(bar, "r"), rawget(bar, "g"), rawget(bar, "b")
        if not (type(r) == "number" and type(g) == "number" and type(b) == "number") and UnitSelectionColor and unit then
            local ok, sr, sg, sb = pcall(UnitSelectionColor, unit)
            if ok then r, g, b = sr, sg, sb end
            local okT, denied = pcall(UnitIsTapDenied, unit)  -- (another player's mob: the game's gray)
            if okT and ns.Yes(denied) then r, g, b = 0.9, 0.9, 0.9 end
        end
        if r ~= nil then pcall(bar.SetStatusBarColor, bar, r, g, b) end
        ns.PlateFollowColor(bar)
    end
    -- (11.16) Our own nameplate: the game's health bar is kept running but out of sight, and a bar of
    -- our own stands in its place - our texture, a black backing (the game's tinted its backing in the
    -- bar's own color, so a red bar sat on red), our rim or the Starcut cut. Whatever the game puts on
    -- its bar - the health, its color - is passed straight on to ours, hidden values included.
    function ns.PlateOwnBar(uf, bar)
        if type(bar) ~= "table" or rawget(bar, "suiOwn") then return rawget(bar, "suiOwn") end
        -- (in the bar's own parent: where the game hides the whole health area for a name-only plate, ours goes too)
        local holder = (bar.GetParent and bar:GetParent()) or uf
        if type(holder) ~= "table" or not holder.CreateTexture or holder.suiKilled then holder = uf end
        local own = ns:NewStatusBar(holder, true)
        own:SetAllPoints(bar)
        own:SetFrameLevel((bar.GetFrameLevel and bar:GetFrameLevel() or 1) + 1)
        if own.bg then own.bg:SetVertexColor(0.04, 0.04, 0.05, 0.9) end
        ns:AddBorder(own, 0, 0, 0, 1)
        own.scFrame = true                                   -- (14.0: cut with "Starcut on frames only" too)
        own.scKind = "plates"                                -- (14.0: and with the nameplates' own Starcut switch)
        own.suiThemed = true                                 -- (14.0: its colors lean to the theme)
        ns:StarcutStyleBar(own, false)
        bar.suiOwn = own
        local okMM, lo, hi = pcall(bar.GetMinMaxValues, bar)
        if okMM then pcall(own.SetMinMaxValues, own, lo, hi) end
        local okV, v = pcall(bar.GetValue, bar)
        if okV then pcall(own.SetValue, own, v) end
        local okC, r, g, b = pcall(bar.GetStatusBarColor, bar)
        if okC and type(r) == "number" then pcall(own.SetStatusBarColor, own, Fit(own, r, g, b)) end
        if hooksecurefunc then
            hooksecurefunc(bar, "SetMinMaxValues", function(_, a, z) pcall(own.SetMinMaxValues, own, a, z) end)
            hooksecurefunc(bar, "SetValue", function(_, x) pcall(own.SetValue, own, x) end)
            hooksecurefunc(bar, "SetStatusBarColor", function(_, cr, cg, cb) pcall(own.SetStatusBarColor, own, Fit(own, cr, cg, cb)) end)
            -- where the game shows only a name (friendly plates), its bar is hidden: ours goes with it
            hooksecurefunc(bar, "Show", function() own:Show() end)
            hooksecurefunc(bar, "Hide", function() own:Hide() end)
            if bar.SetShown then hooksecurefunc(bar, "SetShown", function(_, on) own:SetShown(on and true or false) end) end
        end
        -- (13.5.11) the game can color its bar through the bar's texture, not SetStatusBarColor (a hostile
        -- mob's plate stayed grey while the game's bar was red): that is followed too
        local okT, tex = pcall(bar.GetStatusBarTexture, bar)
        if hooksecurefunc and okT and type(tex) == "table" and tex.SetVertexColor then
            hooksecurefunc(tex, "SetVertexColor", function() ns.PlateFollowColor(bar) end)
        end
        local okS, shown = pcall(bar.IsShown, bar)
        if okS and shown == false then own:Hide() end
        -- (13.5.1) the level and the health text are only written on a bar that is drawn: when ours comes
        -- back (the plate shows its bar again) or gets its size, they are written afresh
        if own.HookScript then
            local function Again() if ns.PlateBarChanged then pcall(ns.PlateBarChanged, uf) end end
            own:HookScript("OnShow", Again)
            own:HookScript("OnHide", Again)                -- (13.5.3: a friendly name goes back to the game's)
            own:HookScript("OnSizeChanged", Again)
        end
        ns:Kill(bar)                                           -- (the game's bar: out of sight, still running)
        if hooksecurefunc then                                 -- (and if the game fades it back in, straight back out)
            hooksecurefunc(bar, "SetAlpha", function(self, a)
                if a ~= 0 and not self.suiZeroing then self.suiZeroing = true; pcall(self.SetAlpha, self, 0); self.suiZeroing = nil end
            end)
        end
        return own
    end
    -- (13.0.1) An enemy or a neutral unit: one you could attack, or one that is not friendly to you.
    -- Its plate carries our own name over the bar; a friendly plate keeps the game's name.
    local function Foe(unit)
        if type(unit) ~= "string" then return false end
        local okA, can = pcall(UnitCanAttack, "player", unit)
        if okA and ns.Yes(can) then return true end
        local okR, reaction = pcall(UnitReaction, unit, "player")
        return okR and type(reaction) == "number" and not Secret(reaction) and reaction <= 4 or false
    end
    -- The game's own name on the plate: out of sight on an enemy's plate (ours is drawn instead), and
    -- on a friendly one as the designer's "Names on nameplates" says.
    local function GameName(uf)
        if not (uf and uf.name and uf.name.SetAlpha) then return end
        local on = ns.PlateDesign().nameShow and not rawget(uf, "suiFoe") and not rawget(uf, "suiNameOurs")
        uf.name:SetAlpha(on and 1 or 0)
    end
    -- (13.5.1) Is our bar drawn: shown, and wider than a sliver? Where the game shows only a name (a
    -- friendly player's name-only plate) it hides its bar, and ours with it; a bar of no width sits at a
    -- single point, the plate's middle, where the name is. Either way nothing is written beside or on it.
    -- (A width the game keeps hidden counts as not drawn: it cannot be checked.)
    local function BarDrawn(bar)
        if type(bar) ~= "table" then return false end
        local okS, shown = pcall(bar.IsShown, bar)
        if okS and shown == false then return false end
        local okW, w = pcall(bar.GetWidth, bar)
        if not okW or Secret(w) then return false end
        if type(w) == "number" and w <= 1 then return false end
        return true
    end
    ns.PlateBarDrawn = BarDrawn
    -- (13.5.3) Is the game's own name inside the bar, under ours? Its Modern and Block styles put a
    -- friendly unit's name inside the health bar when the bar is shown, on a layer under our bar (ours
    -- is a frame above the game's), so the name was covered or showed through in pieces. Its Classic
    -- style puts the name over the bar, where it can be read. Where it cannot be told (a position the
    -- game keeps hidden, a plate not laid out yet with anchors we cannot read), the game's name is kept.
    local function NameUnderBar(uf, bar)
        local name = Usable(uf) and uf.name
        if type(name) ~= "table" or not BarDrawn(bar) then return false end
        local okB, nb = pcall(name.GetBottom, name)
        local okT, bt = pcall(bar.GetTop, bar)
        if okB and okT and type(nb) == "number" and type(bt) == "number" and not Secret(nb) and not Secret(bt) then
            return nb < bt - 1
        end
        local okN, count = pcall(name.GetNumPoints, name)
        if not okN or type(count) ~= "number" or Secret(count) or count < 1 then return false end
        for i = 1, count do
            local point, _, relPoint = ns.SafePoint(name, i)     -- (14.5: nil when hidden)
            if type(point) ~= "string" or type(relPoint) ~= "string" then return false end
            if point:find("BOTTOM") and relPoint:find("TOP") then return false end      -- (over the bar)
        end
        return true
    end
    -- The bar a plate's own pieces hang on: ours, on the unit frame the plate has now. (The game hands
    -- its unit frames out from a pool: a plate can get a different one each time a unit is put on it,
    -- and its old one goes to another plate.)
    local function PlateBar(uf)
        if not Usable(uf) then return nil end
        local hb = HealthBar(uf)
        if type(hb) ~= "table" then return nil end
        return rawget(hb, "suiOwn") or hb
    end
    -- (13.5.1) A piece of ours on a plate (the health text, the name, the cast bar and debuffs, the quest
    -- count) moves onto the bar of the plate's present unit frame: placed by it, and hidden with it.
    -- They were placed by the bar of the first unit frame the plate had, and stayed there as that frame
    -- went to other plates, and were shown when the game had hidden the bar: a friendly player's
    -- health number sat in the middle of their name.
    local function Rehome(f, uf, lift, fill)
        local bar = PlateBar(uf)
        if not bar then return rawget(f, "suiHome") end
        if rawget(f, "suiHome") ~= bar then
            f:SetParent(bar)
            if fill ~= false then f:ClearAllPoints(); f:SetAllPoints(bar) end
            f.suiHome = bar
        end
        f:SetFrameLevel(((bar.GetFrameLevel and bar:GetFrameLevel()) or 1) + (lift or 3))
        return bar
    end
    -- Our level, in the game's difficulty color ("??" for a boss), just left of the bar at its middle, on
    -- every plate. (13.0.2) It is drawn on our own bar, so it goes wherever the bar goes: where the game
    -- shows only a name (a friendly player's name-only plate, a friendly NPC's), the bar is hidden and the
    -- level with it, as the game's own level is. It was beside the game's name on friendly plates, but
    -- that name's box is the bar's width (or none at all), not its text's, so the level landed in the
    -- middle of the name.
    local function PlateLevel(uf, unit)
        local bar = HealthBar(uf)
        bar = bar and (rawget(bar, "suiOwn") or bar)
        local t = rawget(uf, "suiLevel")
        if not (bar and bar.CreateFontString) then
            if t then t:SetText("") end
            return
        end
        if not t then
            t = ns:NewText(bar, ns.PlateDesign().nameSize, "RIGHT", true)
            if t.SetShadowOffset then t:SetShadowOffset(1, -1); t:SetShadowColor(0, 0, 0, 1) end
            uf.suiLevel = t
        end
        t:ClearAllPoints()
        t:SetPoint("RIGHT", bar, "LEFT", -ns.PlateSideGap(), 0)
        -- (13.5.1) no level where the bar is not drawn (a name-only plate, a bar of no width): there is
        -- nothing for it to stand beside, and the name is where it would land
        if type(unit) ~= "string" or Secret(unit) or not BarDrawn(bar) then t:SetText(""); return end
        local ok, lvl = pcall(UnitLevel, unit)
        if not ok or type(lvl) ~= "number" or Secret(lvl) or not ns.PlateDesign().nameShow then t:SetText(""); return end
        if lvl < 0 then t:SetText("??"); t:SetTextColor(1, 0.25, 0.2); return end
        t:SetText(lvl)
        local c = GetCreatureDifficultyColor and select(2, pcall(GetCreatureDifficultyColor, lvl))
        if type(c) == "table" and c.r then t:SetTextColor(c.r, c.g, c.b) else t:SetTextColor(1, 0.82, 0.3) end
    end
    ns.PlateLevel = PlateLevel

    -- (13.0.2) The game's threat flare: orange flames along the top of the bar (the atlas
    -- UI-HUD-Nameplates-Aggro-Flare, its "Progressive" threat display) while the unit is attacking you.
    -- Our plates show threat themselves, in the bar's color and on its edge, so while either of those is
    -- on the flare is kept out of sight, the way the game's cast bar is: its alpha held at 0 every frame,
    -- as the game fades it in. With both off, the game's flare is left to do the job.
    local function GameFlare(uf)
        local pd = ns.PlateDesign()
        local ours = pd.threat or pd.threatEdge
        for _, k in ipairs({ "aggroHighlightBase", "aggroHighlightAdditive" }) do
            local t = uf[k]
            if IsTexture(t) then
                if ours then ns:Kill(t, true) elseif rawget(t, "suiKilled") then ns:Unkill(t) end
            end
        end
    end
    ns.PlateFlare = GameFlare

    local function Skin(uf)
        if not Usable(uf) then return end
        local bar = HealthBar(uf)
        if bar and not bar.suiSkinned then
            bar.suiSkinned = true
            ns.PlateOwnBar(uf, bar)
        end
        -- the game's own levels: ours is left of the bar. (13.5.1) Both of them: its level badge, and the
        -- level its Classic style puts at the bar's right end, which it shows on name-only plates too
        for _, k in ipairs({ "PlayerLevelDiffFrame", "LevelFrame" }) do
            local lv = uf[k]
            if type(lv) == "table" and lv.SetAlpha and not lv.suiKilled then ns:Kill(lv) end
        end
        local own = bar and rawget(bar, "suiOwn")                -- (13.5.1) ours shown or hidden as the game's bar is now
        if own then
            local okS, shown = pcall(bar.IsShown, bar)
            if okS and shown == true then own:Show() elseif okS and shown == false then own:Hide() end
        end
        GameFlare(uf)
        if bar then
            plates[uf] = nil                                   -- a reused plate: look at its selection afresh
            pcall(ShowSelection, uf)
        end
        if uf.name and uf.name.SetFont then
            local pd = ns.PlateDesign()
            ns:Font(uf.name, pd.nameSize)
            GameName(uf)
            -- our rim makes the bar a little taller than Blizzard's, which put the name's lower edge
            -- behind it: lift the name by that much, once, keeping whatever anchor the game chose
            if not uf.name.suiLifted then
                uf.name.suiLifted = true
                pcall(function()
                    if uf.name:GetNumPoints() == 1 then
                        local point, rel, relPoint, x, y = uf.name:GetPoint(1)
                        if type(y) == "number" and not ns:IsSecret(y) then
                            uf.name:SetPoint(point, rel, relPoint, x, y + 3)
                        end
                    end
                end)
            end
        end
        if extrasOn then          -- runs on every plate (re)use          -- ours replace Blizzard's cast bar and aura icons on the plate
            local cb = uf.castBar or uf.CastBar
            if type(cb) == "table" then
                if cb.UnregisterAllEvents then cb:UnregisterAllEvents() end
                ns:Kill(cb, true)
            end
            ns:Kill(uf.BuffFrame); ns:Kill(uf.AurasFrame)
        end
    end

    local function Color(frame)
        if not Usable(frame) then return end
        local unit = frame.unit
        if Secret(unit) or type(unit) ~= "string" or not unit:find("^nameplate") then return end
        local bar = HealthBar(frame)
        if not bar then return end

        -- (17.0) while following, a player's bar in 17.0's class colours, kept as they are (Plates17.lua)
        local r, g, b
        if ns.PlateClass17 then r, g, b = ns.PlateClass17(unit) end
        local own17 = rawget(bar, "suiOwn")
        if type(own17) == "table" then own17.sui17Raw = r and true or nil end
        if not r then r, g, b = ns:ClassColor(unit) end
        local pd = ns.PlateDesign()
        local tr, tg, tb, threatState                                       -- the threat color, if any
        -- (17.0 in Fantasy Glass UI: nameplate extras) plateThreat16: the colours for the role you play now (PlatesPlus.lua)
        local t16 = ns.db.plateThreat16 == true and ns.PlateThreat16 or nil
        local tank, level16 = ns.db.role == "TANK", nil
        if not r and t16 and ns.Yes(UnitCanAttack("player", unit)) then
            local lv, s16, tank16 = t16(unit)
            tank = tank16 and true or false
            if lv then level16, threatState = lv, s16; tr, tg, tb = ns:Signal(lv) end
        elseif not r and (pd.threat or pd.threatEdge) and ns.Yes(UnitCanAttack("player", unit)) and UnitThreatSituation then
            local s = UnitThreatSituation("player", unit)
            if not ns:IsSecret(s) and s ~= nil then
                threatState = s
                if ns.db.role == "TANK" then
                    if s == 3 then tr, tg, tb = ns:Signal("good")
                    elseif s == 2 then tr, tg, tb = ns:Signal("warn")
                    else tr, tg, tb = ns:Signal("bad") end
                elseif s == 3 then tr, tg, tb = ns:Signal("bad")
                elseif s == 2 then tr, tg, tb = ns:Signal("warn") end
            end
        end
        if tr and (pd.threat or t16) then r, g, b = tr, tg, tb end
        if not r and ns.PlateVisionColor then r, g, b = ns.PlateVisionColor(unit) end     -- (15.0, idea 146: hostile, neutral, friendly in the color vision mode)
        if r then
            bar:SetStatusBarColor(r, g, b)
            bar.suiOurColor = true
        elseif rawget(bar, "suiOurColor") then                -- (13.5.11: the threat is over, or the plate has a new unit)
            bar.suiOurColor = nil
            ns.PlateGameColor(frame, bar, unit)
        end
        ns.PlateFollowColor(bar)
        -- (12.1) with the color-blind option the threat has a mark too, not only a color: "!" when it is
        -- slipping, "!!" when it is lost (for a tank) or when it is on you (for anyone else)
        local mark = rawget(bar, "suiThreatMark")
        local level
        if tr and ns.db.colorblind and level16 then
            level = (level16 == "warn" and "!") or (level16 == "bad" and "!!") or nil
        elseif tr and ns.db.colorblind then
            local s3 = threatState
            if not ns:IsSecret(s3) then
                if ns.db.role == "TANK" then level = (s3 == 2 and "!") or ((s3 == 0 or s3 == 1) and "!!") or nil
                else level = (s3 == 2 and "!") or (s3 == 3 and "!!") or nil end
            end
        end
        if level then
            if not mark then
                mark = bar:CreateFontString(nil, "OVERLAY")
                ns:Font(mark, 13, true)
                mark:SetPoint("LEFT", bar, "RIGHT", 3, 0)
                bar.suiThreatMark = mark
            end
            mark:SetText(level)
            mark:SetTextColor(tr, tg, tb)
            mark:Show()
        elseif mark then
            mark:Hide()
        end
        -- the edge: a tank's "good" (holding it) stays plain, so only the mobs slipping away stand out
        local edgeColor = (tr and (pd.threatEdge or t16) and not (tank and tr == (ns:Signal("good")))) and { tr, tg, tb } or nil
        local old = rawget(bar, "scThreat")
        if (old == nil) ~= (edgeColor == nil) or (old and edgeColor and (old[1] ~= edgeColor[1] or old[2] ~= edgeColor[2])) then
            bar.scThreat = edgeColor
            local _, badge = Marks(frame)
            ns.PlateEdge(bar, badge, plates[frame] == true)
        end
    end

    -- Extras: enemy cast bar + your own debuffs ----------------------------------------------------
    local extras = {}

    local function PlateCast(x)
        local bar, unit = x.cast, x.unit
        if not unit then bar.active = false; bar:Hide(); if ns.PlateCastClear16 then pcall(ns.PlateCastClear16, x) end; return end
        local name, _, texture, startMS, endMS, _, _, locked, spellID = UnitCastingInfo(unit)
        local channel = false
        if not Secret(name) and name == nil then
            name, _, texture, startMS, endMS, _, locked, spellID = UnitChannelInfo(unit)
            channel = true
        end
        if not Secret(name) and name == nil then bar.active = false; bar:Hide(); if ns.PlateCastClear16 then pcall(ns.PlateCastClear16, x) end; return end
        pcall(ns.PlateCastImportantAlpha, bar, spellID)             -- (14.5: only the important ones, when chosen)

        pcall(function() bar:SetMinMaxValues(startMS, endMS) end)
        bar.text:SetText(name)
        pcall(bar.icon.SetTexture, bar.icon, texture)
        if not (ns.PlateCast17 and ns.PlateCast17(bar, channel)) then     -- (17.0: the design's cast track while following, Plates17.lua)
            if channel then ns:Paint(bar, "SetStatusBarColor", "@castAccent2") else ns:Paint(bar, "SetStatusBarColor", "@castAccent") end
        end
        -- casts you cannot interrupt are grayed out
        if Secret(locked) then
            if not (bar.lock.SetAlphaFromBoolean and pcall(bar.lock.SetAlphaFromBoolean, bar.lock, locked, 0.8, 0)) then bar.lock:SetAlpha(0) end
        else
            bar.lock:SetAlpha(locked and 0.8 or 0)
        end
        bar.startMS = not Secret(startMS) and type(startMS) == "number" and startMS or nil
        bar.endMS = not Secret(endMS) and type(endMS) == "number" and endMS or nil
        bar.channel = channel
        bar.endsAt = bar.endMS and bar.endMS / 1000 or nil
        pcall(bar.SetValue, bar, ns.PlateCastValue(GetTime() * 1000, bar.startMS, bar.endMS, bar.channel))
        bar.active = true
        if ns.PlateCastExtras16 then pcall(ns.PlateCastExtras16, x, spellID, locked) end     -- (17.0 in Fantasy Glass UI: nameplate extras)
        bar:Show()
    end

    local function AuraIcon(x, i)
        local b = CreateFrame("Frame", nil, x)
        local size = ns.PlateDesign().auraSize
        b:SetSize(size, size)
        b:SetPoint("BOTTOMLEFT", x.auraRow, "BOTTOMLEFT", (i - 1) * (size + 3), 0)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetAllPoints()
        b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local ok, cd = pcall(CreateFrame, "Cooldown", nil, b, "CooldownFrameTemplate")
        if ok and cd then
            cd:SetAllPoints()
            if cd.SetReverse then cd:SetReverse(true) end
            if cd.SetDrawEdge then cd:SetDrawEdge(false) end
            if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(false) end
            b.cd = cd
        end
        ns:AddBorder(b, 0, 0, 0, 1)
        -- (14.0) how many times it is on them, and Starcut's cut corners
        local top = CreateFrame("Frame", nil, b)
        top:SetAllPoints()
        top:SetFrameLevel((b:GetFrameLevel() or 1) + 5)
        b.count = ns:NewText(top, 9, "RIGHT")
        b.count:SetPoint("BOTTOMRIGHT", 1, 0)
        if ns.StarcutAura then ns:StarcutAura(b, { icon = b.icon, cooldown = b.cd, count = b.count, numbers = true, frames = true }) end
        x.auras[i] = b
        return b
    end

    local function PlateAuras(x)
        local n = 0
        if getAura and x.unit and not ns.aurasLocked then       -- locked clients keep the game's own nameplate debuffs
            local pd = ns.PlateDesign()
            local most = pd.auraMax
            local filter = (pd.auraMine ~= false) and "HARMFUL|PLAYER" or "HARMFUL"      -- only the debuffs you applied, unless the designer says all
            for i = 1, 20 do
                if n >= most then break end
                local a = getAura(x.unit, i, filter)
                if not a then break end
                if ns.AuraBlocked and ns.AuraBlocked(a.name) then a = nil end
                if a then
                n = n + 1
                local b = x.auras[n] or AuraIcon(x, n)
                pcall(b.icon.SetTexture, b.icon, a.icon)
                if b.cd then ns.UpdateAuraCooldown(b.cd, a.expirationTime, a.duration) end
                local apps = a.applications
                if b.count then b.count:SetText((not Secret(apps) and type(apps) == "number" and apps > 1) and apps or "") end
                if ns.StarcutAuraLook then ns.StarcutAuraLook(b, a, true, pd.auraMine == false and ns.AuraIsMine(a), true) end
                if ns.Icon17Aura then ns.Icon17Aura(b, a.dispelName, true, "plate") end     -- (17.0: its ring, meaning colour, timer text)
                b:Show()
                end
            end
        end
        for i = n + 1, #x.auras do x.auras[i]:Hide() end
    end
    function ns:RefreshPlateAuras()
        local n = 0
        for _, x in pairs(extras) do if x.unit then pcall(PlateAuras, x); n = n + 1 end end
        return n
    end

    local function GetExtra(plate, uf)
        local x = extras[plate]
        if x then return x end
        local hb = HealthBar(uf)
        if not hb then return nil end
        x = CreateFrame("Frame", nil, plate)
        x:SetAllPoints(hb)
        x.auras = {}
        -- (13.5.1) everything below is placed by x, which goes with the plate's present bar (Rehome)

        local bar = ns:NewStatusBar(x, true)
        bar:SetHeight(ns.PlateDesign().castHeight)
        bar:SetPoint("TOPLEFT", x, "BOTTOMLEFT", 0, -4)
        bar:SetPoint("TOPRIGHT", x, "BOTTOMRIGHT", 0, -4)
        bar.lock = bar:CreateTexture(nil, "ARTWORK", nil, 3)
        bar.lock:SetAllPoints()
        bar.lock:SetTexture(ns.FLAT)
        bar.lock:SetVertexColor(0.45, 0.45, 0.5, 1)
        bar.lock:SetAlpha(0)
        bar.icon = bar:CreateTexture(nil, "ARTWORK")
        bar.icon:SetSize(12, 12)
        bar.icon:SetPoint("RIGHT", bar, "LEFT", -2, 0)
        bar.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        bar.text = ns:NewText(bar, ns.PlateDesign().castTextSize, "CENTER")
        bar.text:SetPoint("TOP", bar, "BOTTOM", 0, -1)
        local iconMask                                         -- the frame style: cut, its icon a small diamond
        bar.scAlso = { bar.lock }
        bar.scOnStyle = function(self, on)
            if on and not iconMask then iconMask = ns.StarcutMask(self, "diamond", self.icon, 0) end
            ns.StarcutMasked(self.icon, iconMask, on)
            self.icon:SetSize(on and 15 or 12, on and 15 or 12)
        end
        bar.scFrame, bar.scKind = true, "plates"
        ns:StarcutStyleBar(bar, false)
        bar:Hide()
        bar:SetScript("OnUpdate", ns:Guard("Nameplate casts", function(self)
            if not self.active then return end
            local now = GetTime()
            self:SetValue(ns.PlateCastValue(now * 1000, self.startMS, self.endMS, self.channel))
            if self.endsAt and now > self.endsAt + 0.3 then
                self.active = false; self:Hide()
                if ns.PlateCastClear16 then pcall(ns.PlateCastClear16, x) end
            elseif rawget(self, "suiKickOn") and ns.PlateKickTick16 then ns.PlateKickTick16(self, now) end     -- (the interrupt mark)
        end))
        x.cast = bar

        x.auraRow = CreateFrame("Frame", nil, x)
        x.auraRow:SetSize(105, 18)
        x.auraRow:SetPoint("BOTTOMLEFT", x, "TOPLEFT", 0, ns.PlateAuraLift())

        x:SetScript("OnEvent", ns:Guard("Nameplate extras", function(self, event)
            if event == "UNIT_AURA" then PlateAuras(self)
            elseif event == "UNIT_TARGET" then if ns.PlateCastTarget16 then ns.PlateCastTarget16(self) end     -- (who the cast is aimed at)
            else PlateCast(self) end
        end))
        extras[plate] = x
        return x
    end

    -- Nameplate size: width and height as a percentage of the game's own (Layout tab). The game sizes
    -- its nameplates through two settings of its own; these sliders set those. They are only touched
    -- once you have moved a slider, and cannot be changed during combat (the change waits).
    local SIZE_CVARS = { w = "NamePlateHorizontalScale", h = "NamePlateVerticalScale" }
    local function HasCVar(name)
        if C_CVar and C_CVar.GetCVar then
            local ok, v = pcall(C_CVar.GetCVar, name)
            return ok and v ~= nil
        end
        if GetCVar then
            local ok, v = pcall(GetCVar, name)
            return ok and v ~= nil
        end
        return false
    end
    ns.plateSizeSupport = (HasCVar(SIZE_CVARS.w) and HasCVar(SIZE_CVARS.h)) and "the game's nameplate scale settings" or nil
    local sizePending = false
    function ns:ApplyNameplateSize()
        if not ns.plateSizeSupport or not ns.db.plateSized then return false end
        if InCombatLockdown() then sizePending = true; return false end
        sizePending = false
        local w = math.max(60, math.min(180, tonumber(ns.db.plateW) or 100)) / 100
        local h = math.max(60, math.min(270, tonumber(ns.db.plateH) or 100)) / 100
        local set = (C_CVar and C_CVar.SetCVar) or SetCVar
        local okW = pcall(set, SIZE_CVARS.w, tostring(w))
        local okH = pcall(set, SIZE_CVARS.h, tostring(h))
        return okW and okH
    end
    function ns:NameplateSizeChanged() ns.db.plateSized = true; return ns:ApplyNameplateSize() end
    do
        local sizer = CreateFrame("Frame")
        sizer:RegisterEvent("PLAYER_REGEN_ENABLED")
        sizer:RegisterEvent("PLAYER_ENTERING_WORLD")
        sizer:SetScript("OnEvent", ns:Guard("Nameplates events", function(_, event)
            if event == "PLAYER_ENTERING_WORLD" or sizePending then pcall(ns.ApplyNameplateSize, ns) end
        end))
    end

    -- Health text on the plate's bar: a percentage, or the amount when "Health as numbers" is on (the
    -- same choice the unit frames follow). It has its own small frame on each plate, so it works
    -- whether or not casts and debuffs on plates are switched on, and on friendly plates too.
    local healthTexts = setmetatable({}, { __mode = "k" })
    -- (14.0) Starcut: the health text on a small dark plate, so it reads on a bar of any color
    local function HealthPlate(h, on)
        local p = rawget(h, "suiPlate")
        on = on and ns.PlateHealthPlateOn() and ns.StarcutFrames("plates") and ns.PlateDesign().healthPos ~= "OFF" or false
        if on and not p then
            p = h:CreateTexture(nil, "BACKGROUND")
            p:SetTexture(ns.MEDIA .. "starcut\\bar_mask")
            p:SetPoint("TOPLEFT", h.text, "TOPLEFT", -5, 1)
            p:SetPoint("BOTTOMRIGHT", h.text, "BOTTOMRIGHT", 5, -1)
            p:SetVertexColor(0.02, 0.02, 0.04, 0.5)
            h.suiPlate = p
        end
        if p then p:SetShown(on) end
    end
    local function WriteHealth(h)
        if not h.suiUnit or not ns.db.plateHealth or not BarDrawn(rawget(h, "suiHome")) then h.text:SetText(""); HealthPlate(h, false); return end
        local ok, gone = pcall(function() return UnitIsDeadOrGhost(h.suiUnit) end)
        if ok and ns.Is(gone, true) then h.text:SetText(""); HealthPlate(h, false); return end
        if ns.SetHealthText then ns.SetHealthText(h.text, h.suiUnit) end
        HealthPlate(h, true)
    end
    -- Resource percentage beside the bar, for units that have a resource (most beasts have none). Whether
    -- a unit has one can only be told while its amounts are readable. A plate that first appears in
    -- the middle of a fight, when they are hidden, is left blank: showing "0%" on every creature that
    -- has no mana at all would be worse than showing nothing.
    local function WritePower(h)
        local fs, unit = h.power, h.suiUnit
        if not unit or not ns.db.powerText or not ns.SetPowerPct or not BarDrawn(rawget(h, "suiHome")) then fs:SetText(""); return end
        local ok, max = pcall(UnitPowerMax, unit)
        if ok and not ns:IsSecret(max) then
            h.suiHasPower = (type(max) == "number" and max > 0)
        elseif h.suiHasPower == nil then
            -- The maximum is hidden, so it can't be asked directly. What can be told: players always
            -- have a resource, and among creatures it is the spell-casting kinds that carry mana.
            local okP, isPlayer = pcall(UnitIsPlayer, unit)
            local okC, _, class = pcall(UnitClass, unit)
            if okP and ns.Is(isPlayer, true) then
                h.suiHasPower = true
            elseif okC and not ns:IsSecret(class) then
                h.suiHasPower = (class == "MAGE" or class == "PALADIN")
            end
            -- (if the game hides the class as well, nothing is decided: it is asked again next time)
        end
        if not h.suiHasPower then fs:SetText(""); return end
        ns.SetPowerPct(fs, unit)
        fs:SetTextColor(ns:PowerTextColor(unit))
    end

    -- where the health text sits on a plate's bar, and how big
    function ns.PlaceHealthText(h)
        local pd = ns.PlateDesign()
        ns:Font(h.text, pd.healthSize)
        h.text:ClearAllPoints()
        h.text:SetAlpha(pd.healthPos == "OFF" and 0 or 1)
        if pd.healthPos == "LEFT" then h.text:SetPoint("LEFT", h, "LEFT", 3, 0); h.text:SetJustifyH("LEFT")
        elseif pd.healthPos == "RIGHT" then h.text:SetPoint("RIGHT", h, "RIGHT", -3, 0); h.text:SetJustifyH("RIGHT")
        else h.text:SetPoint("CENTER", h, "CENTER", 0, 0); h.text:SetJustifyH("CENTER") end
    end
    -- Quest mobs (11.15): a small mark at the left of the plate of a mob you still need for a quest,
    -- with how many are left. Read from the unit's tooltip, where the game lists the objectives it
    -- counts toward ("Defias Thug slain: 3/8"); where the game hides those lines, nothing is shown.
    local questMarks = {}
    local scanTip
    local function TooltipLines(unit)
        local out = {}
        if C_TooltipInfo and C_TooltipInfo.GetUnit then
            local ok, data = pcall(C_TooltipInfo.GetUnit, unit)
            if ok and type(data) == "table" and type(data.lines) == "table" then
                for _, l in ipairs(data.lines) do
                    if type(l) == "table" and type(l.leftText) == "string" and not ns:IsSecret(l.leftText) then out[#out + 1] = l.leftText end
                end
                return out
            end
        end
        if not scanTip then
            scanTip = CreateFrame("GameTooltip", "FantasyGlassUIQuestScan", nil, "GameTooltipTemplate")
        end
        if not (scanTip.SetOwner and scanTip.SetUnit) then return out end
        scanTip:SetOwner(WorldFrame, "ANCHOR_NONE")
        if not pcall(scanTip.SetUnit, scanTip, unit) then return out end
        for i = 2, math.min(12, scanTip:NumLines() or 0) do
            local fs = _G["FantasyGlassUIQuestScanTextLeft" .. i]
            local t = fs and fs.GetText and fs:GetText()
            if type(t) == "string" and not ns:IsSecret(t) then out[#out + 1] = t end
        end
        scanTip:Hide()
        return out
    end
    -- How many are still needed, from the lines: "3/8" counts 5; a "40%" counts as 1 until it is done.
    function ns.PlateQuestLeft(lines)
        local left, any = 0, false
        for _, t in ipairs(lines or {}) do
            local have, need = t:match("(%d+)%s*/%s*(%d+)")
            have, need = tonumber(have), tonumber(need)
            if have and need and need > 0 and need <= 250 then
                any = true
                if have < need then left = left + (need - have) end
            else
                local pct = tonumber(t:match("(%d+)%%%s*$") or t:match("%((%d+)%%%)"))
                if pct and t:find("^%s*%-") then any = true; if pct < 100 then left = left + 1 end end
            end
        end
        return any and left or nil
    end
    local function PlateQuest(plate, uf, unit)
        if not Usable(plate) then return end
        local q = questMarks[plate]
        if not unit or not ns.PlateDesign().questMarks then if q then q:Hide() end return end
        local okA, attackable = pcall(UnitCanAttack, "player", unit)
        local okP, isPlayer = pcall(UnitIsPlayer, unit)
        if not (okA and attackable == true) or (okP and isPlayer == true) then if q then q:Hide() end return end
        local left = ns.PlateQuestLeft(TooltipLines(unit))
        if not left or left <= 0 then if q then q:Hide() end return end
        if not q then
            local hb = HealthBar(uf)
            if not hb then return end
            q = CreateFrame("Frame", nil, plate)
            q:SetSize(30, 14)
            q.suiBar = hb
            q:SetFrameLevel((hb:GetFrameLevel() or 1) + 4)
            q.icon = q:CreateTexture(nil, "OVERLAY")
            q.icon:SetSize(12, 12)
            q.icon:SetPoint("RIGHT")
            if not pcall(q.icon.SetAtlas, q.icon, "QuestNormal") then q.icon:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon") end
            q.text = ns:NewText(q, 10, "RIGHT", true)
            q.text:SetPoint("RIGHT", q.icon, "LEFT", -1, 0)
            q.text:SetTextColor(1, 0.82, 0.25)
            if q.text.SetShadowOffset then q.text:SetShadowOffset(1, -1); q.text:SetShadowColor(0, 0, 0, 1) end
            questMarks[plate] = q
        end
        -- (13.5.1) on the bar of the plate's present unit frame, hidden with it
        local qb = Rehome(q, uf, 4, false)
        if qb then q.suiBar = qb end
        -- (13.0.1) out past the level and the quest "!" (QuestMarks.lua), so the three stand side by side
        q:ClearAllPoints()
        q:SetPoint("RIGHT", q.suiBar, "LEFT", -(ns.PlateLevelSlot() + 16), 0)
        q.text:SetText(tostring(left))
        q.left = left
        -- (14.0) the quest sign in a diamond, like the other marks
        local marks = ns.PlateMarksOn()
        if marks and not rawget(q, "dia") then
            q.dia = q:CreateTexture(nil, "BACKGROUND")
            q.dia:SetTexture(ns.MEDIA .. "starcut\\diamond")
            q.dia:SetSize(15, 15)
            q.dia:SetPoint("CENTER", q.icon, "CENTER", 0, 0)
            q.dia:SetVertexColor(0.04, 0.04, 0.06, 0.94)
            q.ring = q:CreateTexture(nil, "BORDER")
            q.ring:SetTexture(ns.MEDIA .. "starcut\\ring")
            if ns.SignatureBindArt then ns:SignatureBindArt(q.ring, "control_ring", "bars", ns.MEDIA .. "starcut\\ring") end
            q.ring:SetSize(17, 17)
            q.ring:SetPoint("CENTER", q.icon, "CENTER", 0, 0)
            ns:Paint(q.ring, "SetVertexColor", "@scRing", 1)
            q.glyph = q:CreateTexture(nil, "ARTWORK")
            q.glyph:SetSize(9, 9)
            q.glyph:SetPoint("CENTER", q.icon, "CENTER", 0, 0)
            if ns.BadgeGlyph then ns.BadgeGlyph(q.glyph, "quest") end
        end
        if rawget(q, "dia") then
            q.dia:SetShown(marks); q.ring:SetShown(marks); q.glyph:SetShown(marks)
        end
        q.icon:SetAlpha(marks and 0 or 1)
        q:Show()
    end
    ns.plateQuestCountTest = { PlateQuest = PlateQuest, marks = questMarks }   -- (15.7: its own name; QuestMarks.lua has plateQuestTest)
    local questDirty = false
    local qev = CreateFrame("Frame")
    for _, e in ipairs({ "QUEST_LOG_UPDATE", "UNIT_QUEST_LOG_CHANGED", "QUEST_WATCH_UPDATE" }) do pcall(qev.RegisterEvent, qev, e) end
    qev:SetScript("OnEvent", function() questDirty = true end)
    ns:Every(0.5, "Nameplate quest mobs", function()          -- (the log changes in bursts: one look after them)
        if not questDirty or not (C_NamePlate and C_NamePlate.GetNamePlates) then return end
        questDirty = false
        for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
            local uf = plate.UnitFrame
            local unit = uf and (rawget(uf, "unit") or uf.unit)
            if type(unit) == "string" and not ns:IsSecret(unit) then pcall(PlateQuest, plate, uf, unit) end
        end
    end)

    local function PlateHealth(plate, uf, unit)
        if not Usable(plate) then return end
        local h = healthTexts[plate]
        if not h then
            local hb = HealthBar(uf)
            if not hb then return end
            h = CreateFrame("Frame", nil, plate)
            h:SetAllPoints(hb)
            h:SetFrameLevel((hb:GetFrameLevel() or 1) + 4)
            h.text = ns:NewText(h, 9, "CENTER")
            h.text:SetPoint("CENTER", h, "CENTER", 0, 0)
            h.suiPlaced = nil
            h.text:SetTextColor(1, 1, 1)
            if h.text.SetShadowOffset then h.text:SetShadowOffset(1, -1); h.text:SetShadowColor(0, 0, 0, 1) end
            if ns.FillWords then pcall(ns.FillWords, rawget(hb, "suiOwn") or hb, { { fs = h.text, white = true } }) end   -- (14.5) readable on a pale (tapped, friendly) bar
            if ns.HaloNumber then ns.HaloNumber(h.text) end      -- (16.0) white with an outline, the combat number size (Readable16C.lua)
            h.power = ns:NewText(h, 8, "LEFT")               -- just outside the bar's right end
            if ns.HaloNumber then ns.HaloNumber(h.power, true) end
            h.power:SetPoint("LEFT", h, "RIGHT", 3, 0)
            if h.power.SetShadowOffset then h.power:SetShadowOffset(1, -1); h.power:SetShadowColor(0, 0, 0, 1) end
            h:SetScript("OnEvent", ns:Guard("Nameplate health", function(self, event)
                if event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then WriteHealth(self) else WritePower(self) end
            end))
            healthTexts[plate] = h
        end
        if uf then Rehome(h, uf, 3) end
        if not h.suiPlaced then ns.PlaceHealthText(h); h.suiPlaced = true end
        h:UnregisterAllEvents()
        h.suiUnit = unit
        h.suiHasPower = nil                                  -- a plate is reused for different units: learn afresh
        if unit then
            for _, e in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }) do
                pcall(h.RegisterUnitEvent, h, e, unit)
            end
            h:Show()
        else
            h:Hide()
        end
        WriteHealth(h)
        WritePower(h)
        return h
    end
    ns.PlateHealth = PlateHealth

    -- (13.0.1) The name over an enemy's or a neutral unit's bar, in the designer's name size, whenever
    -- its plate is up (the game shows a plate once you are near). The game's own name could not do it:
    -- in its Modern and Block styles the name sits inside the bar, under ours, and its "NPC names"
    -- setting hides it (in the Classic preset, until you target the unit). The name may be hidden from
    -- add-ons in a fight: it is then handed to the game to draw, never looked at.
    local plateNames = setmetatable({}, { __mode = "k" })
    local function WriteName(n)
        local fs, unit = n.text, n.suiUnit
        if not unit or not ns.PlateDesign().nameShow then fs:SetText(""); fs:Hide(); return end
        local ok, name = pcall(UnitName, unit)
        if ok and Secret(name) then fs:SetText(name)
        elseif ok and type(name) == "string" then fs:SetText(name)
        else fs:SetText("") end
        fs:Show()
    end
    local function PlaceName(n)
        local pd = ns.PlateDesign()
        local gap = ns.PlateNameGap()
        ns:Font(n.text, pd.nameSize)
        n.text:ClearAllPoints()
        n.text:SetPoint("BOTTOMLEFT", n, "TOPLEFT", 0, gap)       -- (as wide as the bar: a long name is cut short)
        n.text:SetPoint("BOTTOMRIGHT", n, "TOPRIGHT", 0, gap)
    end
    local function PlateName(plate, uf, unit)
        if not Usable(plate) then return end
        local foe = unit ~= nil and Foe(unit)
        -- (13.5.3) a friendly unit's plate with its bar shown, where the game's name is inside the bar
        -- (its Modern and Block styles): our name over the bar instead, as an enemy's has
        local over = not foe and unit ~= nil and NameUnderBar(uf, PlateBar(uf)) or false
        local ours = foe or over
        if Usable(uf) then uf.suiFoe = foe or nil; uf.suiNameOurs = over or nil; GameName(uf) end
        local n = plateNames[plate]
        if not n then
            if not ours then return end
            local hb = HealthBar(uf)
            if not hb then return end
            n = CreateFrame("Frame", nil, plate)
            n:SetAllPoints(hb)
            n:SetFrameLevel((hb:GetFrameLevel() or 1) + 4)
            n.text = ns:NewText(n, ns.PlateDesign().nameSize, "CENTER")
            n.text:SetTextColor(1, 1, 1)
            n:SetScript("OnEvent", ns:Guard("Nameplate names", function(self) WriteName(self) end))
            plateNames[plate] = n
        end
        Rehome(n, uf, 3)
        PlaceName(n)
        if n.text.SetShadowOffset then n.text:SetShadowOffset(1, -1); n.text:SetShadowColor(0, 0, 0, 1) end
        n:UnregisterAllEvents()
        n.suiUnit = ours and unit or nil
        if n.suiUnit then
            pcall(n.RegisterUnitEvent, n, "UNIT_NAME_UPDATE", unit)
            n:Show()
        else
            n:Hide()
        end
        WriteName(n)
        return n
    end
    ns.PlateName = PlateName

    -- (14.0) Marks on a plate. They hang on our own bar (never on the game's frames), so they go wherever it
    -- goes and are hidden with it. Whatever the game hides about the unit in a fight shows no mark.
    local SCM = ns.MEDIA .. "starcut\\"
    local function UnitIs(unit, other)
        local ok, same = pcall(UnitIsUnit, unit, other)
        return ok and ns.Yes(same)
    end
    local function IsPet(unit)
        local okO, other = pcall(UnitIsOtherPlayersPet, unit)
        if okO and ns.Yes(other) then return true end
        local okP, player = pcall(UnitIsPlayer, unit)
        local okC, controlled = pcall(UnitPlayerControlled, unit)
        if not (okP and okC) or Secret(player) or player then return false end
        return ns.Yes(controlled)
    end
    -- a friendly unit's bar a little slimmer, a pet's shorter: ours is drawn in from the game's
    local function PlateShape(uf, unit)
        if not Usable(uf) then return end
        local hb = HealthBar(uf)
        local own = type(hb) == "table" and rawget(hb, "suiOwn")
        if not own then return end
        local dx, dy = 0, 0
        if ns.PlateMarksOn() and type(unit) == "string" and not Secret(unit) then dx, dy = ns.PlateShapeFor(Foe(unit), IsPet(unit)) end
        local key = dx .. ":" .. dy
        if (rawget(own, "suiShape") or "0:0") == key then return end
        own.suiShape = key
        own:ClearAllPoints()
        if dx == 0 and dy == 0 then
            own:SetAllPoints(hb)
        else
            own:SetPoint("TOPLEFT", hb, "TOPLEFT", dx, -dy)
            own:SetPoint("BOTTOMRIGHT", hb, "BOTTOMRIGHT", -dx, dy)
        end
    end
    local function Diamond(layer, drawLayer, file, size, bar, point, x)
        local t = layer:CreateTexture(nil, drawLayer)
        t:SetTexture(SCM .. file)
        t:SetSize(size, size)
        t:SetPoint("CENTER", bar, point, x or 0, 0)
        t:Hide()
        return t
    end
    local function MakeMarks(bar)
        local m = { tips = {}, rings = {} }
        local layer = CreateFrame("Frame", nil, bar)
        layer:SetAllPoints()
        layer:SetFrameLevel((bar.GetFrameLevel and bar:GetFrameLevel() or 1) + 5)
        m.layer = layer
        for i, side in ipairs({ "LEFT", "RIGHT" }) do
            local dark = Diamond(layer, "BACKGROUND", "diamond", 11, bar, side)
            dark:SetVertexColor(0, 0, 0, 0.9)
            local fill = Diamond(layer, "ARTWORK", "diamond", 8, bar, side)
            ns:Paint(fill, "SetVertexColor", "@accent", 1)
            m.tips[i * 2 - 1], m.tips[i * 2] = dark, fill
            m.rings[i] = Diamond(layer, "OVERLAY", "ring", 14, bar, side)
            if ns.SignatureBindArt then ns:SignatureBindArt(m.rings[i], "control_ring", "bars", SCM .. "ring") end
        end
        m.gem2 = Diamond(layer, "BACKGROUND", "diamond", 14, bar, "RIGHT")
        m.gemDark = Diamond(layer, "BORDER", "diamond", 12, bar, "RIGHT")
        m.gemDark:SetVertexColor(0, 0, 0, 0.9)
        m.gem = Diamond(layer, "ARTWORK", "diamond", 9, bar, "RIGHT")
        m.raidBg = Diamond(layer, "BACKGROUND", "diamond", 20, bar, "RIGHT")
        m.raidBg:SetVertexColor(0.04, 0.04, 0.06, 0.94)
        m.raidRing = Diamond(layer, "BORDER", "ring", 22, bar, "RIGHT")
        if ns.SignatureBindArt then ns:SignatureBindArt(m.raidRing, "control_ring", "bars", SCM .. "ring") end
        ns:Paint(m.raidRing, "SetVertexColor", "@scRing", 1)
        m.raidIcon = layer:CreateTexture(nil, "ARTWORK")
        m.raidIcon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
        m.raidIcon:SetSize(11, 11)
        m.raidIcon:SetPoint("CENTER", m.raidBg, "CENTER", 0, 0)
        m.raidIcon:Hide()
        bar.suiMarks = m
        return m
    end
    -- the notch where "execute" begins: a bar of no color the same size as ours, filled to that share, carries
    -- the notch at its fill's end (so nothing about the plate's size or the unit's health is asked)
    local function ExecuteMark(bar, m)
        local ok, ex = pcall(CreateFrame, "StatusBar", nil, bar)
        if not ok or type(ex) ~= "table" then return nil end
        ex:SetAllPoints(bar)
        ex:SetFrameLevel((bar.GetFrameLevel and bar:GetFrameLevel() or 1) + 2)
        ex:SetStatusBarTexture(ns.FLAT)
        ex:SetStatusBarColor(0, 0, 0, 0)
        ex:SetMinMaxValues(0, 100)
        local fill = ex:GetStatusBarTexture()
        if type(fill) ~= "table" then return nil end
        local dark = ex:CreateTexture(nil, "ARTWORK")
        dark:SetTexture(ns.FLAT)
        dark:SetWidth(4)
        dark:SetPoint("TOP", fill, "TOPRIGHT", 0, 0)
        dark:SetPoint("BOTTOM", fill, "BOTTOMRIGHT", 0, 0)
        dark:SetVertexColor(0, 0, 0, 0.75)
        local notch = ex:CreateTexture(nil, "OVERLAY")
        notch:SetTexture(ns.FLAT)
        notch:SetWidth(2)
        notch:SetPoint("TOP", fill, "TOPRIGHT", 0, 0)
        notch:SetPoint("BOTTOM", fill, "BOTTOMRIGHT", 0, 0)
        notch:SetVertexColor(1, 1, 1, 0.95)
        m.exec = ex
        return ex
    end
    PlateMarks = function(uf, unit)
        if not Usable(uf) then return end
        local hb = HealthBar(uf)
        local bar = type(hb) == "table" and rawget(hb, "suiOwn")
        if not bar or not bar.CreateTexture then return end
        local m = rawget(bar, "suiMarks")
        local on = ns.PlateMarksOn() and type(unit) == "string" and not Secret(unit)
        if not on and not m then return end
        m = m or MakeMarks(bar)
        -- your target: a filled diamond in the accent on each point; your focus: a hollow one
        local target = on and (plates[uf] == true or UnitIs(unit, "target")) or false
        local focus = on and UnitIs(unit, "focus") or false
        for _, t in ipairs(m.tips) do t:SetShown(target) end
        for _, t in ipairs(m.rings) do
            t:SetShown(focus)
            if focus then t:SetVertexColor(ns.StarcutTone("silver")) end
        end
        m.shown = (target and "target" or "") .. (focus and "focus" or "")
        -- your target's bar glows in the accent (Starcut)
        local glow = bar.sc and bar.sc.glow
        if type(glow) == "table" and glow.SetVertexColor then
            local lit = target and ns.StarcutFrames("plates") and BarDrawn(bar)
            if lit then
                local okW, w = pcall(bar.GetWidth, bar)
                local okH, h = pcall(bar.GetHeight, bar)
                lit = okW and okH and type(w) == "number" and type(h) == "number" and not Secret(w) and not Secret(h) and w > 1 and h > 0
                if lit then
                    ns.StarcutGlowFit(bar, w, h)
                    local a = ns.theme.accent
                    glow:SetVertexColor(a[1], a[2], a[3], 0.7)
                    glow:Show()
                end
            end
            if not lit and m.glowOn then glow:Hide() end
            m.glowOn = lit or nil
        end
        -- an elite's or a rare's gem, then the raid marker in its diamond, right of the bar
        local tone, second
        if on then
            local okC, class = pcall(UnitClassification, unit)
            if okC then tone, second = ns.PlateGem(class) end
        end
        local idx
        if on and GetRaidTargetIndex then
            local okI, got = pcall(GetRaidTargetIndex, unit)
            if okI and type(got) == "number" and not Secret(got) then idx = got end
        end
        local gemX, raidX, pad = ns.PlateTray(tone ~= nil, idx ~= nil)
        m.gem:SetShown(tone ~= nil); m.gemDark:SetShown(tone ~= nil); m.gem2:SetShown(second ~= nil)
        if tone then
            for _, t in ipairs({ m.gem, m.gemDark, m.gem2 }) do t:ClearAllPoints(); t:SetPoint("CENTER", bar, "RIGHT", gemX, 0) end
            m.gem:SetVertexColor(ns.StarcutTone(tone))
            if second then m.gem2:SetVertexColor(ns.StarcutTone(second)) end
        end
        m.gemTone = tone
        if idx and SetRaidTargetIconTexture and pcall(SetRaidTargetIconTexture, m.raidIcon, idx) then
            m.raidBg:ClearAllPoints(); m.raidBg:SetPoint("CENTER", bar, "RIGHT", raidX, 0)
            m.raidRing:ClearAllPoints(); m.raidRing:SetPoint("CENTER", bar, "RIGHT", raidX, 0)
        else
            idx = nil
        end
        m.raidBg:SetShown(idx ~= nil); m.raidRing:SetShown(idx ~= nil); m.raidIcon:SetShown(idx ~= nil)
        -- the game's own marker steps back while ours is up (and comes back where the game hides which it is)
        local gr = uf.RaidTargetFrame
        if type(gr) == "table" and gr.SetAlpha then
            if idx then
                if not rawget(gr, "suiKilled") then ns:Kill(gr) end
            elseif rawget(gr, "suiKilled") then
                ns:Unkill(gr)
            end
        end
        -- the resource text begins after them
        local plate = uf.GetParent and uf:GetParent()
        local h = type(plate) == "table" and healthTexts[plate]
        if h and h.power and rawget(h, "suiPad") ~= pad then
            h.suiPad = pad
            h.power:ClearAllPoints()
            h.power:SetPoint("LEFT", h, "RIGHT", pad, 0)
        end
        -- where "execute" begins, on a unit you can attack
        local pct = on and rawget(uf, "suiFoe") == true and ns.PlateExecutePct() or 0
        if pct > 0 and not m.exec then ExecuteMark(bar, m) end
        if m.exec then
            m.exec:SetShown(pct > 0)
            if pct > 0 and m.execPct ~= pct then m.exec:SetValue(pct); m.execPct = pct end
        end
        return m
    end
    ns.PlateMarks, ns.PlateShape = PlateMarks, PlateShape
    local function EveryPlate(fn)
        if not C_NamePlate.GetNamePlates then return 0 end
        local n = 0
        for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
            local uf = plate.UnitFrame
            local unit = uf and (rawget(uf, "unit") or uf.unit)
            if type(unit) == "string" and not Secret(unit) then pcall(fn, plate, uf, unit); n = n + 1 end
        end
        return n
    end
    -- (17.0) what Plates17.lua needs to dress the plates in 17.0's look: every plate, their cast bars, their colours
    ns.PlateEach17 = EveryPlate
    ns.plateExtras17 = extras
    ns.PlateColor17 = Color
    -- the switch or the execute share changed: every plate on screen again
    function ns:ApplyPlateMarks()
        local n = EveryPlate(function(plate, uf, unit)
            PlateShape(uf, unit)
            PlateLevel(uf, unit)
            PlateMarks(uf, unit)
            PlateQuest(plate, uf, unit)
        end)
        if ns.RefreshPlateHealth then ns:RefreshPlateHealth() end
        return n
    end
    do
        local mk = CreateFrame("Frame")
        for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "RAID_TARGET_UPDATE", "UNIT_CLASSIFICATION_CHANGED" }) do
            pcall(mk.RegisterEvent, mk, e)
        end
        mk:SetScript("OnEvent", ns:Guard("Nameplate marks", function()
            EveryPlate(function(_, uf, unit) PlateMarks(uf, unit) end)
        end))
        ns:OnFrameStyle(function() EveryPlate(function(_, uf, unit) PlateMarks(uf, unit) end); if ns.RefreshPlateHealth then ns:RefreshPlateHealth() end end)
    end

    -- (13.5.1) our bar on a unit frame was shown again or resized: its level and its plate's health
    -- text are written afresh (or blanked, if the bar is not drawn)
    function ns.PlateBarChanged(uf)
        if not Usable(uf) then return end
        local unit = uf.unit
        pcall(PlateLevel, uf, unit)
        local plate = uf.GetParent and uf:GetParent()
        local h = type(plate) == "table" and healthTexts[plate]
        if h and rawget(h, "suiHome") == PlateBar(uf) then pcall(WriteHealth, h); pcall(WritePower, h) end
        -- (13.5.3) a friendly name: ours over a bar that is drawn, the game's on a name-only plate
        if type(plate) == "table" and type(unit) == "string" and rawget(plate, "UnitFrame") == uf then pcall(PlateName, plate, uf, unit) end
    end

    function ns:RefreshPlateHealth()                        -- the option changed: rewrite every plate showing
        for _, h in pairs(healthTexts) do pcall(WriteHealth, h); pcall(WritePower, h) end
    end
    -- the designer's changes, on every plate there is (new plates take them as they are made)
    function ns:ApplyPlateDesign()
        local pd = ns.PlateDesign()
        local n = 0
        for _, h in pairs(healthTexts) do ns.PlaceHealthText(h); n = n + 1 end
        for _, nm in pairs(plateNames) do PlaceName(nm); WriteName(nm) end
        for _, x in pairs(extras) do
            x.cast:SetHeight(pd.castHeight)
            ns:Font(x.cast.text, pd.castTextSize)
            x.auraRow:ClearAllPoints()
            x.auraRow:SetPoint("BOTTOMLEFT", x, "TOPLEFT", 0, ns.PlateAuraLift())
            for i, b in ipairs(x.auras) do
                b:SetSize(pd.auraSize, pd.auraSize)
                b:ClearAllPoints()
                b:SetPoint("BOTTOMLEFT", x.auraRow, "BOTTOMLEFT", (i - 1) * (pd.auraSize + 3), 0)
                if i > pd.auraMax then b:Hide() end
            end
        end
        for uf in pairs(plates) do
            if Usable(uf) and uf.name and uf.name.SetFont then
                ns:Font(uf.name, pd.nameSize)
                GameName(uf)
            end
            local lv = Usable(uf) and rawget(uf, "suiLevel")
            if lv then ns:Font(lv, pd.nameSize, true) end
            if Usable(uf) then GameFlare(uf) end                 -- (13.0.2: the threat switches decide the game's flare)
            plates[uf] = "again"                             -- (selection looked at afresh; kept in the list so it is still watched)
        end
        if ns.RefreshPlateAuras then pcall(ns.RefreshPlateAuras, ns) end     -- (more or fewer debuffs allowed: shown at once)
        ns.plateDesignApplied = n
        return n
    end

    local CAST_EVENTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
                          "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
                          "UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" }   -- (14.5: the gray lock follows)

    local function Attach(plate, uf, unit)
        if not Usable(plate) then return end
        local x = GetExtra(plate, uf)
        if not x then return end
        Rehome(x, uf, 1)
        x:UnregisterAllEvents()
        if ns.Yes(UnitCanAttack("player", unit)) then          -- (14.5: a hidden answer is never tested)
            x.unit = unit
            for _, e in ipairs(CAST_EVENTS) do pcall(x.RegisterUnitEvent, x, e, unit) end
            pcall(x.RegisterUnitEvent, x, "UNIT_AURA", unit)
            if ns.db.plateCastTarget16 == true then pcall(x.RegisterUnitEvent, x, "UNIT_TARGET", unit) end
            x:Show()
            PlateCast(x)
            PlateAuras(x)
        else
            x.unit = nil
            x:Hide()
        end
    end

    local function Detach(plate)
        local x = plate and extras[plate]
        if not x then return end
        x:UnregisterAllEvents()
        x.unit = nil
        x.cast.active = false
        x.cast.startMS, x.cast.endMS, x.cast.endsAt, x.cast.channel = nil, nil, nil, nil
        if ns.PlateCastClear16 then pcall(ns.PlateCastClear16, x) end     -- (17.0 in Fantasy Glass UI: nameplate extras)
        x.cast:Hide()
        for _, b in ipairs(x.auras) do b:Hide() end
        x:Hide()
    end

    if CompactUnitFrame_UpdateHealthColor then
        hooksecurefunc("CompactUnitFrame_UpdateHealthColor", ns:Guard("Nameplates", Color))
    end

    -- A unit-specific threat event need not recolor every crowded-city plate.
    -- Keep the full sweep for ambiguous events and combat exit.
    local function RefreshThreatPlates(event, unit)
        if event == "UNIT_THREAT_LIST_UPDATE" and not Secret(unit) and type(unit) == "string" and unit:match("^nameplate%d+$") then
            local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
            if ok and type(plate) == "table" and plate.UnitFrame and ns.Is(plate.UnitFrame.unit, unit) then
                Color(plate.UnitFrame)
                return
            end
        end
        if C_NamePlate.GetNamePlates then
            for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
                if plate.UnitFrame then Color(plate.UnitFrame) end
            end
        end
    end
    local f = CreateFrame("Frame")
    f:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    f:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
    f:RegisterEvent("UNIT_THREAT_LIST_UPDATE")
    f:RegisterEvent("PLAYER_REGEN_ENABLED")                   -- (13.5.11: out of the fight, the threat colors come off)
    f:SetScript("OnEvent", ns:Guard("Nameplates", function(_, event, unit)
        if event == "NAME_PLATE_UNIT_ADDED" then
            local plate = C_NamePlate.GetNamePlateForUnit(unit)
            local uf = plate and plate.UnitFrame
            if uf then
                if Usable(uf) then uf.suiFoe = Foe(unit) or nil end     -- (first: the name and the level go by it)
                Skin(uf); Color(uf)
                pcall(PlateLevel, uf, unit)
                if extrasOn then Attach(plate, uf, unit) end
                PlateHealth(plate, uf, unit)
                pcall(PlateName, plate, uf, unit)
                pcall(PlateQuest, plate, uf, unit)
                pcall(PlateShape, uf, unit)                   -- (14.0)
                pcall(PlateMarks, uf, unit)
                if ns.PlateDress17 then pcall(ns.PlateDress17, plate, uf, unit) end     -- (17.0: the design's look, Plates17.lua)
            end
        elseif event == "NAME_PLATE_UNIT_REMOVED" then
            local plate = C_NamePlate.GetNamePlateForUnit(unit)
            Detach(plate)
            if plate and healthTexts[plate] then PlateHealth(plate, plate.UnitFrame, nil) end
            if plate and plateNames[plate] then pcall(PlateName, plate, plate.UnitFrame, nil) end
            if plate and questMarks[plate] then questMarks[plate]:Hide() end
            if plate and plate.UnitFrame then pcall(PlateMarks, plate.UnitFrame, nil) end      -- (14.0: its marks go with the unit)
        else
            RefreshThreatPlates(event, unit)
        end
    end))
    -- (13.5.11) a theme or color setting changed (the color-blind switch among them): every plate's color again
    local previousFontScale = ns.fontScale
    ns:OnTheme(function()
        if previousFontScale ~= ns.fontScale then
            previousFontScale = ns.fontScale
            local lift = ns.PlateAuraLift()
            for _, x in pairs(extras) do
                x.auraRow:ClearAllPoints()
                x.auraRow:SetPoint("BOTTOMLEFT", x, "TOPLEFT", 0, lift)
            end
            local gap = ns.PlateLevelSlot() + 16
            for _, q in pairs(questMarks) do
                if q.suiBar then q:ClearAllPoints(); q:SetPoint("RIGHT", q.suiBar, "LEFT", -gap, 0) end
            end
        end
        if not C_NamePlate.GetNamePlates then return end
        for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
            if plate.UnitFrame then pcall(Color, plate.UnitFrame) end
        end
    end)
    -- which plate is your target: at once when you change target, and three times a second as well
    -- (for the moments the game moves a plate to another unit without saying so)
    local function Check(uf)
        if Usable(uf) and uf.IsVisible and uf:IsVisible() then
            pcall(ShowSelection, uf)
            pcall(ns.PlateFollowColor, HealthBar(uf))         -- (13.5.11: and its color, as the game has it now)
        end
    end
    local function Selection()
        for uf in pairs(plates) do Check(uf) end
    end
    local sel = CreateFrame("Frame")
    sel:RegisterEvent("PLAYER_TARGET_CHANGED")
    sel:SetScript("OnEvent", ns:Guard("Nameplates events", function() Selection() end))
    -- (13.5.9) Three times a second only the plates that can have changed are looked at: your target's,
    -- and those lit now; every plate once in 3 seconds (a busy city has dozens, nearly all unchanged).
    local sweep = 0
    ns.PlateSelectionTick = function()
        if not next(plates) then sweep=0; return end
        sweep = sweep + 1
        if sweep >= 10 then sweep = 0; Selection(); return end
        local ok, tp = pcall(C_NamePlate.GetNamePlateForUnit, "target")
        local tuf = ok and type(tp) == "table" and tp.UnitFrame or nil
        if tuf and plates[tuf] ~= nil then Check(tuf) end
        for uf in pairs(lit) do if uf ~= tuf then Check(uf) end end
    end
    ns:Every(0.3, "Nameplate selection", ns.PlateSelectionTick)
end)
