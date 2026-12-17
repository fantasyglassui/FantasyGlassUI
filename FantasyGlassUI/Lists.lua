local _, ns = ...

------------------------------------------------------------------------------------------
-- Shared pieces for the smaller tools: a window that shows a list, a line that flashes in the
-- middle of the screen, an alert that is hard to miss, and lists of names kept with the settings.
------------------------------------------------------------------------------------------
local windows = {}
-- Passive lists can use a bounded viewport pool. Interactive/secret-bearing rows retain
-- the existing layout so keyboard navigation and secret rendering stay unchanged.
function ns.ListViewport(offsets, offset, height)
    local n=#offsets-1; if n<1 then return 1,0 end
    local function at(y)
        local a,b=1,n
        while a<b do local mid=math.floor((a+b)/2); if offsets[mid+1]<=y then a=mid+1 else b=mid end end
        return a
    end
    return math.max(1,at(offset)-1),math.min(n,at(offset+height)+1)
end
function ns.ListPoolStats()
    local count,rows,shown=0,0,0
    for _,w in pairs(windows) do count=count+1; rows=rows+#w.rows; if w.virtual then shown=shown+1 end end
    return {windows=count,pooledRows=rows,virtualizedWindows=shown}
end
local shownSeq = 0                                      -- (the order list windows were opened in: the newest is the front one)
-- A row's height: at least 22 (a click target), and room for its lettering at every font scale.
local function RowH() return math.max(22, math.ceil(12 * (tonumber(ns.fontScale) or 1)) + 8) end
ns.ListRowHeight = RowH
-- (15.0, idea 144) Past 150% a line too long for its row takes a second line instead of being cut short: the list
-- reflows. (15.0, idea 150) The second line's room grows with the space between lines (dyslexiaSpacing).
local function Wraps(line, width)
    if line.wrap then return true end
    local scale = tonumber(ns.fontScale) or 1
    if scale <= 1.5 or line.hasSecret then return false end
    local text = line.left or line[1]
    if type(text) ~= "string" or ns:IsSecret(text) then return false end
    local plain = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "  ")
    return #plain * 12 * scale * 0.5 > (tonumber(width) or 340) * 0.7
end
ns.ListLineWraps = Wraps
local function WrapExtra() return math.ceil(12 * (tonumber(ns.fontScale) or 1) * (1 + (ns.LineGapShare and ns.LineGapShare() or 0))) end
-- A colour of the theme as a text colour code ("|cff..."), for a word inside a line: "text", "dim", "faint", "@accent".
function ns:ToneHex(role, obj)
    local ok, r, g, b = pcall(ns.Role, ns, role, nil, obj)
    local function byte(v)
        if type(v) ~= "number" or ns:IsSecret(v) or v ~= v then return nil end
        return math.floor(math.max(0, math.min(1, v)) * 255 + 0.5)
    end
    if not ok then return "|cffffffff" end
    r, g, b = byte(r), byte(g), byte(b)
    if not (r and g and b) then return "|cffffffff" end
    return format("|cff%02x%02x%02x", r, g, b)
end
local SIGNALS = { good = true, bad = true, warn = true }
-- A line's own colour: its color, else an action's accent, else its tone (a theme colour, or good/bad/warn in the
-- colour-vision palette), else the theme's text colour (so a pale theme's rows still read).
local function LineColor(fs, line)
    local c = line.color
    if type(c) == "table" then
        ns:Unpaint(fs, "SetTextColor")
        fs:SetTextColor(c[1] or 1, c[2] or 1, c[3] or 1)
    elseif line.action then
        ns:Paint(fs, "SetTextColor", "@accentText")                    -- (15.5: deepened on a pale pane)
    elseif type(line.tone) == "string" and SIGNALS[line.tone] then
        ns:Unpaint(fs, "SetTextColor")
        fs:SetTextColor(ns:Signal(line.tone))
    else
        local tone = type(line.tone) == "string" and line.tone or "text"
        ns:Paint(fs, "SetTextColor", tone == "@accent" and "@accentText" or tone)      -- (15.5: a heading in the accent reads on a pale pane)
    end
end

-- A window holding a list of lines. Each line: { left, right, color = {r,g,b}, click = fn(button), tip = { ... } }, and
-- optionally: action = true (something to do: the accent colour, a wash under the mouse), tone = a theme colour
-- ("dim", "faint", "@accent") or "good"/"bad"/"warn", wrap = true (up to two lines), indent = pixels, link = an item.
-- Rows that do nothing are passed over by Tab and do not light up. Made once for each key; ask again to get the same one.
function ns:ListWindow(key, title, note, width, height)
    local w = windows[key]
    if not w then
        width, height = width or 380, height or 320
        local R = ns.nextRuntime
        local sizes = R and R.field(ns.root, "listSize")
        local size = R and R.field(sizes, key)
        local sw, sh = R and R.number(R.field(size, 1)), R and R.number(R.field(size, 2))
        if sw and sh and sw >= 300 and sw <= 1600 and sh >= 220 and sh <= 1200 then width, height = sw, sh end
        local name = "FantasyGlassUIList" .. key
        w = CreateFrame("Frame", name, UIParent, ns.template)
        w:SetSize(width, height)
        w:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
        w:SetFrameStrata("DIALOG")
        w:SetBackdrop(ns.BACKDROP)
        ns:Paint(w, "SetBackdropColor", "window", 0.97)
        ns:Paint(w, "SetBackdropBorderColor", "@border", 1)
        ns:Dress(w)
        if ns.TitlePlate then ns:TitlePlate(w, 34) end                    -- (14.0) an engraved plate or frosted strip under the title
        w:EnableMouse(true)
        w:SetMovable(true)
        if w.SetClampedToScreen then w:SetClampedToScreen(true) end        -- (a kept place can never leave it off the screen)
        w:RegisterForDrag("LeftButton")
        w:SetScript("OnDragStart", function(self) if not ns.nextRuntime or ns.nextRuntime.frameWritable(self) then self:StartMoving() end end)
        ns:KeepPlace(w, key)
        if type(UISpecialFrames) == "table" then ns.GameInsert(UISpecialFrames, "UISpecialFrames", name) end
        local Sound = ns.UISound
        w:Hide()                                                              -- (so the first Show is heard too)
        w:SetScript("OnShow", function() Sound("IG_CHARACTER_INFO_OPEN") end)       -- (the game's own window sounds)
        w:SetScript("OnHide", function() Sound("IG_CHARACTER_INFO_CLOSE") end)
        w.title = ns:NewText(w, 14, "LEFT")
        w.title:SetPoint("TOPLEFT", 14, -12)
        ns:Paint(w.title, "SetTextColor", "@accentText")                  -- (15.5: deepened on a pale pane)
        local close = ns:CreateButton(w, "X", 22, 20, function() if ns.FadeClose then ns:FadeClose(w) else w:Hide() end end)   -- (14.0: fades out)
        close.suiNavLabel = ns:Tr("Close")
        close.suiNavLast = true                                           -- (15.5) the keys reach the lines first, Close last
        close:SetPoint("TOPRIGHT", -8, -8)
        w.help = ns.AddWindowHelp and ns.AddWindowHelp(w, key, close) or nil     -- (15.5, idea 171) a "?": what this window is for
        w.title:SetPoint("RIGHT", w.help or close, "LEFT", -8, 0)       -- (a long title is cut short before the X)
        w.rowWidth = width - 34
        w.baseHeight = height
        w.area, w.sheet = ns:ScrollArea(w, width - 28, height - 40 - 30)
        w.area:SetPoint("TOPLEFT", 14, -40)
        w.note = ns:NewText(w, 11, "LEFT")
        w.note:SetPoint("BOTTOMLEFT", 14, 9)
        w.note:SetPoint("BOTTOMRIGHT", -14, 9)
        if ns.ChromeLayoutList then ns.ChromeLayoutList(w) end    -- (14.0) the family's spacing and title (WindowChrome.lua)
        if w.note.SetWordWrap then w.note:SetWordWrap(true) end
        if w.note.SetMaxLines then w.note:SetMaxLines(2) end
        ns:Paint(w.note, "SetTextColor", "dim")
        w.rows, w.lines = {}, {}
        function w:RenderLines(first,last)
            local rh, y = RowH(), self.offsets and self.offsets[first] or 0
            local count=0
            for index=first,last do
                local line=self.lines[index]; count=count+1; local i=count
                local row = self.rows[i]
                if not row then
                    row = CreateFrame("Button", nil, self.sheet)
                    row.right = ns:NewText(row, 12, "RIGHT")
                    row.right:SetPoint("RIGHT", -4, 0)
                    row.left = ns:NewText(row, 12, "LEFT")
                    row.left:SetPoint("LEFT", 2, 0)
                    row.left:SetPoint("RIGHT", row.right, "LEFT", -8, 0)
                    if row.left.SetWordWrap then row.left:SetWordWrap(false) end
                    if row.right.SetWordWrap then row.right:SetWordWrap(false) end
                    row.bar = row:CreateTexture(nil, "BACKGROUND")       -- (a line may carry a bar: line.bar from 0 to 1)
                    row.bar:SetPoint("TOPLEFT", 0, -1)
                    row.bar:SetPoint("BOTTOMLEFT", 0, 1)
                    row.bar:SetTexture(ns.FLAT)
                    ns:Paint(row.bar, "SetVertexColor", "@second", 0.3)      -- (14.0: the second accent with that switch)
                    row.hl = row:CreateTexture(nil, "HIGHLIGHT")
                    row.hl:SetAllPoints()
                    row.hl:SetTexture(ns.FLAT)
                    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
                    row:SetScript("OnClick", ns:Guard("List", function(r, button) if r.line and r.line.click then r.line.click(button) end end))
                    row:SetScript("OnEnter", function(r)
                        if ns.ReadingRuler then ns.ReadingRuler(w, r) end     -- (15.0, idea 149)
                        local link = r.line and r.line.link              -- (a line about an item: the item's own tooltip)
                        if not ns:IsSecret(link) and type(link) == "string" and link:find("|H", 1, true) then
                            GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
                            if pcall(GameTooltip.SetHyperlink, GameTooltip, link) then GameTooltip:Show() return end
                        end
                        local tip = r.line and r.line.tip
                        if type(tip) ~= "table" or #tip == 0 then
                            -- a line too long for the window: the whole of it, under the mouse
                            local cut = (r.left.IsTruncated and r.left:IsTruncated()) or (r.right.IsTruncated and r.right:IsTruncated())
                            if not cut then return end
                            GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
                            local left, right = r.left:GetText(), r.right:GetText()
                            if not ns:IsSecret(left) and type(left) == "string" then GameTooltip:AddLine(left, 1, 1, 1, true) end
                            if not ns:IsSecret(right) and type(right) == "string" and right ~= "" then GameTooltip:AddLine(right, 1, 1, 1, true) end
                            GameTooltip:Show()
                            return
                        end
                        GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
                        for n, text in ipairs(tip) do
                            if n == 1 then GameTooltip:AddLine(ns:AccentHex() .. tostring(text) .. "|r") else GameTooltip:AddLine(tostring(text), 1, 1, 1, true) end
                        end
                        GameTooltip:Show()
                    end)
                    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
                    self.rows[i] = row
                end
                if self.virtual and row.line~=line and GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(row) then GameTooltip:Hide() end
                row.line = line
                local wraps = Wraps(line, self.rowWidth)
                local h = wraps and (rh + WrapExtra()) or rh
                row:SetSize(self.rowWidth, h)
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", 0, -y)
                y = y + h
                local indent = tonumber(line.indent) or 0
                row.left:ClearAllPoints()
                row.left:SetPoint("LEFT", 2 + indent, 0)
                row.left:SetPoint("RIGHT", row.right, "LEFT", -8, 0)
                if row.left.SetWordWrap then row.left:SetWordWrap(wraps) end
                if row.left.SetMaxLines then row.left:SetMaxLines(wraps and 2 or 1) end
                row.suiNavLabel = not line.hasSecret and type(line.left or line[1]) == "string" and not ns:IsSecret(line.left or line[1]) and (line.left or line[1]) or nil
                row.suiNavSkip = not line.click or nil                      -- (Tab passes over a row that does nothing)
                row.hl:SetShown(line.click ~= nil)                    -- (only a row you can click lights up)
                if line.action then ns:Paint(row.hl, "SetVertexColor", "@accent", 0.12) else ns:Unpaint(row.hl, "SetVertexColor"); row.hl:SetVertexColor(1, 1, 1, 0.08) end
                if type(line.bar) == "number" and line.bar > 0 then
                    row.bar:SetWidth(math.max(1, self.rowWidth * math.min(1, line.bar)))
                    row.bar:Show()
                else
                    row.bar:Hide()
                end
                local Light = ns.ListLineText155                    -- (15.5) a light theme: fixed colors in the text read on the pale panel
                row.left:SetText(Light and Light(line.left or line[1] or "") or (line.left or line[1] or ""))
                if line.hasSecret then row.right:SetText(line.secretRight)      -- (a value the game hides: shown as it is, never tested)
                else row.right:SetText(Light and Light(line.right or line[2] or "") or (line.right or line[2] or "")) end
                -- the right side takes at most three fifths of the row, so the left always shows
                if row.right.SetWidth and row.right.GetStringWidth then
                    local most = math.floor(self.rowWidth * 0.6)
                    local okW, sw = pcall(row.right.GetStringWidth, row.right)
                    row.right:SetWidth((okW and type(sw) == "number" and not ns:IsSecret(sw) and sw > most) and most or 0)
                end
                LineColor(row.left, line)
                row:Show()
            end
            for i = count + 1, #self.rows do self.rows[i].line = nil; self.rows[i]:Hide() end
            if ns.ReadingRulerSync then ns.ReadingRulerSync(self) end     -- (15.0, idea 149: the ruler stays with its line)
        end
        function w:RefreshViewport(force)
            if not self.virtual or (not force and not self:IsShown()) then return end
            local R=ns.nextRuntime
            if not R or not R.frameWritable(self,true) then return end
            local view=R.number(R.frameRead(self.area,'GetHeight')); if not view or view<=0 then return end
            local first,last=ns.ListViewport(self.offsets,self.area.offset or 0,view)
            -- Do not allocate new frames during combat. The existing pool may still be reused.
            if R.inCombat() and last-first+1>#self.rows then return end
            if force or first~=self.first or last~=self.last then self.first,self.last=first,last; self:RenderLines(first,last) end
        end
        function w:SetLines(lines)
            self.layoutFontScale = tonumber(ns.fontScale) or 1
            self.lines=lines or {}; self.virtual=false; self.offsets=nil; self.first,self.last=nil,nil
            local R=ns.nextRuntime
            local virtual=R and not R.inCombat() and #self.lines>100
            if virtual then for _,line in ipairs(self.lines) do if line.click or line.link or line.hasSecret or line.action then virtual=false; break end end end
            local y,rh=0,RowH()
            if virtual then
                self.offsets={0}
                for _,line in ipairs(self.lines) do y=y+rh+(Wraps(line,self.rowWidth) and WrapExtra() or 0); self.offsets[#self.offsets+1]=y end
                self.virtual=true
            else
                self:RenderLines(1,#self.lines)
                for _,line in ipairs(self.lines) do y=y+rh+(Wraps(line,self.rowWidth) and WrapExtra() or 0) end
            end
            if self.area.SetContentHeight then self.area:SetContentHeight(y) end
            if self.virtual then self:RefreshViewport(true) end
            if ns.ChromeEmpty then pcall(ns.ChromeEmpty, self, #self.lines == 0 or self.lines.suiEmpty == true) end   -- (14.0) the family's empty picture
        end
        w.area.OnViewportChanged=function() w:RefreshViewport(false) end
        function w:RefreshFontLayout()
            if self.layoutFontScale == (tonumber(ns.fontScale) or 1) then return false end
            local R = ns.nextRuntime
            if R and not R.frameWritable(self) then return false end
            self:SetLines(self.lines)
            return true
        end
        w:HookScript('OnShow',function() if not w:RefreshFontLayout() then w:RefreshViewport(true) end end)
        windows[key] = w
        if key ~= "SelfTest" and ns.RegisterOwnedKeyWindow then ns.RegisterOwnedKeyWindow(w) end
    end
    w.titleText = ns:Tr(title or "")
    w.title:SetText(w.titleText)
    w.note:SetText(note and ns:Tr(note) or "")
    -- the list stops above the note, however many lines (up to two) the note takes
    local nh = 0
    if note then
        local ok, v = pcall(w.note.GetStringHeight, w.note)
        v = (ok and not ns:IsSecret(v)) and tonumber(v) or nil
        nh = (v and v > 0) and math.ceil(v) or math.ceil(11 * (tonumber(ns.fontScale) or 1))
    end
    w.area:SetHeight(w.baseHeight - (w.chromeTop or 40) - math.max(30, nh + 16))
    return w
end
-- Visible lists reflow when the theme changes font scale. Hidden lists reflow on
-- their next show; combat defers layout rather than constructing rows in combat.
function ns.RefreshListFontLayouts()
    local R = ns.nextRuntime
    if R and R.inCombat() then
        if ns.AfterFight then ns:AfterFight("List font layout", ns.RefreshListFontLayouts, true) end
        return
    end
    for _, w in pairs(windows) do
        if w:IsShown() and w.RefreshFontLayout then w:RefreshFontLayout() end
    end
end
if ns.OnTheme then ns:OnTheme(ns.RefreshListFontLayouts) end
-- Existing list windows can be edited from the integrated studio. Only frames created
-- by ListWindow are eligible; the normal KeepPlace and listSize stores are reused.
function ns.ListStudioEntries()
    local rows={}; for key,w in pairs(windows) do if key~='FGListStudio' then rows[#rows+1]={key=key,title=w.titleText or key} end end
    table.sort(rows,function(a,b) return a.title<b.title end); return rows
end
function ns.ListStudioFrame(key)
    local w=windows[key]; local R=ns.nextRuntime
    if key~='FGListStudio' and w and R and R.frameWritable(w) then return w end
end
function ns:EditListWindow(key)
    local w=ns.ListStudioFrame(key); if not w then return false end
    local R=ns.nextRuntime
    if not w.studioGrip then
        local screenW,screenH=R.number(R.ask(GetScreenWidth)),R.number(R.ask(GetScreenHeight))
        if not screenW or not screenH or screenW<320 or screenH<240 then return false end
        local maxW,maxH=math.min(1600,screenW-16),math.min(1200,screenH-16)
        if maxW<300 or maxH<220 then return false end
        w:SetResizable(true); w:SetResizeBounds(300,220,maxW,maxH)
        local grip=CreateFrame('Button',nil,w); grip:SetSize(18,18); grip:SetPoint('BOTTOMRIGHT',-3,3); grip:SetNormalTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up')
        grip:SetScript('OnMouseDown',function() if R.frameWritable(w) then w:StartSizing('BOTTOMRIGHT') end end)
        grip:SetScript('OnMouseUp',function()
            if not R.frameWritable(w,true) then return end; w:StopMovingOrSizing(); if not R.frameWritable(w) then return end
            local width,height=R.number(R.frameRead(w,'GetWidth')),R.number(R.frameRead(w,'GetHeight')); if not width or not height then return end
            if ns.root.listSize==nil then ns.root.listSize={} end; if type(ns.root.listSize)~='table' then return end
            ns.root.listSize[key]={math.floor(width+.5),math.floor(height+.5)}; w.rowWidth=width-34; w.baseHeight=height; w.area:SetWidth(width-28); w.area:SetHeight(math.max(1,height-80)); if ns.ChromeLayoutList then ns.ChromeLayoutList(w) end; w:SetLines(w.lines)
        end)
        w.studioGrip=grip
    end
    w:Show(); if w.Raise then w:Raise() end; return true
end
-- The list window in front (the one opened last that is still shown), or nil.
function ns:FrontList()
    local best, at = nil, -1
    for key, w in pairs(windows) do
        if key ~= "SelfTest" and ns.Yes(w:IsShown()) and (w.suiShownSeq or 0) > at then best, at = w, w.suiShownSeq or 0 end
    end
    return best
end
-- Close every list window (the self-test opens many).
function ns:HideLists()
    local n = 0
    for key, w in pairs(windows) do if key ~= "SelfTest" and w:IsShown() then w:Hide(); n = n + 1 end end
    return n
end
-- Open a list window with these lines (the usual case). `opts`: rawTitle / rawNote = the title or the
-- note is shown as it is, already translated or not meant to be (a name made from the game's data).
function ns:ShowList(key, title, lines, note, width, height, opts)
    if type(lines) ~= "table" or #lines == 0 then lines = { { left = ns:Tr("Nothing here yet."), tone = "dim" }, suiEmpty = true } end
    local rawTitle, rawNote = type(opts) == "table" and opts.rawTitle, type(opts) == "table" and opts.rawNote
    local w = ns:ListWindow(key, (not rawTitle) and title or nil, (not rawNote) and note or nil, width, height)
    if rawTitle then w.title:SetText(tostring(title or "")) end
    if rawNote then w.note:SetText(tostring(note or "")) end
    w:SetLines(lines)
    w:Show()
    if w.Raise then w:Raise() end                         -- (over the settings window, when it opened from there)
    shownSeq = shownSeq + 1
    w.suiShownSeq = shownSeq
    return w
end

-- A list line that asks for a second click: the first click arms it (its text becomes `again`), a second within
-- ns.CONFIRM_SECONDS runs fn(), and a later one only disarms it. redraw() after each click. `label` and `again`
-- are shown as they are: callers pass them translated.
ns.CONFIRM_SECONDS = 10
function ns.ConfirmLine(label, again, fn, redraw)
    local armedAt
    local line = { left = label, action = true }
    line.click = function(_, at)
        at = at or GetTime()
        if armedAt and at - armedAt <= ns.CONFIRM_SECONDS then
            armedAt = nil
            line.left = label
            fn()
        elseif armedAt then
            armedAt = nil
            line.left = label
        else
            armedAt = at
            line.left = again
        end
        if redraw then redraw() end
    end
    return line
end

------------------------------------------------------------------------------------------
-- A line in the middle of the screen for a moment. `arg`, when given, is put into `text` by the
-- game itself (so a value the game hides can still be shown).
------------------------------------------------------------------------------------------
local flash, flashTick
ns.FLASH_TIME = 1.8
function ns:Flash(text, r, g, b, arg)
    if not flash then
        flash = CreateFrame("Frame", "FantasyGlassUIFlash", UIParent)
        flash:SetSize(360, 30)
        flash:SetPoint("CENTER", UIParent, "CENTER", 0, 170)
        flash.text = ns:NewText(flash, 22, "CENTER")
        flash.text:SetPoint("CENTER")
        flash.band = flash:CreateTexture(nil, "BACKGROUND")          -- (12.1: "Dark band behind messages")
        flash.band:SetTexture(ns.FLAT)
        flash.band:SetVertexColor(0, 0, 0, 0.72)
        flash.band:SetPoint("TOPLEFT", flash.text, "TOPLEFT", -14, 6)
        flash.band:SetPoint("BOTTOMRIGHT", flash.text, "BOTTOMRIGHT", 14, -6)
        if flash.text.SetShadowOffset then flash.text:SetShadowOffset(1, -1); flash.text:SetShadowColor(0, 0, 0, 1) end
        flash.left = 0
        flashTick = function(self, elapsed)
            if ns.moving then self:SetAlpha(1) return end
            self.left = self.left - (elapsed or 0)
            if self.left <= 0 then self:SetAlpha(0); self:SetScript("OnUpdate", nil) else self:SetAlpha(math.min(1, self.left / 0.5)) end
        end
        local entry = ns:RegisterMovable(flash, "flash", "Alerts")
        if type(entry) == "table" then entry.offPage = true end        -- (scaled from its own right-click menu in move mode)
    end
    if arg ~= nil then
        if not pcall(flash.text.SetFormattedText, flash.text, text, arg) then flash.text:SetText(text) end
    else
        flash.text:SetText(text)
    end
    flash.text:SetTextColor(r or 1, g or 0.82, b or 0.2)
    flash.left = (ns.db and ns.db.calmMode) and math.max(ns.FLASH_TIME, 4) or ns.FLASH_TIME     -- (Calm mode: longer to read)
    if ns.db and ns.db.textBands then flash.band:Show() else flash.band:Hide() end
    flash:SetAlpha(1)
    flash:SetScript("OnUpdate", flashTick)
    ns.flashCount = (ns.flashCount or 0) + 1
    ns.flashLast = text
    return true
end

-- Something the game does not allow during a fight: done when the fight ends instead (once, however
-- many times it was asked for). Returns true when it was put off. It says so, unless `quiet`: something
-- you did not ask for (an automatic load) waits without a word.
local afterFight, afterFrame = {}, nil
function ns:AfterFight(label, fn, quiet)
    if not InCombatLockdown() then return false end
    if not afterFrame then
        afterFrame = CreateFrame("Frame")
        pcall(afterFrame.RegisterEvent, afterFrame, "PLAYER_REGEN_ENABLED")
        afterFrame:SetScript("OnEvent", ns:Guard("Lists events", function(_, event)
            if event ~= "PLAYER_REGEN_ENABLED" then return end
            local list = afterFight
            afterFight = {}
            for _, job in ipairs(list) do pcall(job.fn) end
        end))
    end
    for _, job in ipairs(afterFight) do if job.label == label then return true end end
    afterFight[#afterFight + 1] = { label = label, fn = fn }
    if not quiet then ns:Print("%s: not during a fight, so it happens as soon as the fight ends.", ns:Tr(label)) end
    return true
end
function ns.AfterFightCount() return #afterFight end

-- Something you must not miss: a sound that plays with the game in another window, the game's
-- icon flashing in the taskbar, and a notice.
function ns:LoudAlert(title, text, sound)
    if PlaySound and SOUNDKIT then pcall(PlaySound, sound or SOUNDKIT.READY_CHECK or 8960, "Master") end
    if FlashClientIcon then pcall(FlashClientIcon) end
    if ns.Toast then pcall(ns.Toast, ns, nil, ns:Tr(title), text and ns:Tr(text) or "", "!") end
    ns.loudAlertLast = title
    return true
end

------------------------------------------------------------------------------------------
-- Lists of names kept with the settings, changed from chat:
--   /fgui remind Lightning Shield      adds it, or removes it if it is there already
--   /fgui remind add X   /fgui remind remove X   /fgui remind (shows the list)
------------------------------------------------------------------------------------------
-- A window that stays where you drag it, for every character (kept under its key; list windows
-- and the add-on's other windows share the one table). Sets the window's OnDragStop.
local validAnchor = { TOPLEFT=true, TOP=true, TOPRIGHT=true, LEFT=true, CENTER=true, RIGHT=true, BOTTOMLEFT=true, BOTTOM=true, BOTTOMRIGHT=true }
local function savedOffset(v)
    if ns:IsSecret(v) then return nil end
    local n = tonumber(v)
    if n and n == n and math.abs(n) <= 10000 then return n end
end
function ns:KeepPlace(w, key)
    if type(w) ~= "table" or not w.SetScript then return end
    if ns.snapWindows then ns.snapWindows[w] = true end         -- (14.5, idea 202: the add-on's windows snap to each other)
    w:SetScript("OnDragStop", function(self)
        local R = ns.nextRuntime
        if R and not R.frameWritable(self, true) then return end
        self:StopMovingOrSizing()
        if R and R.inCombat() then return end
        if ns.SnapWindowNow then pcall(ns.SnapWindowNow, ns, self) end
        local point, _, rel, x, y = ns.SafePoint(self)
        if ns:IsSecret(point) or ns:IsSecret(rel) then return end
        x, y = savedOffset(x), savedOffset(y)
        if type(ns.root) == "table" and validAnchor[point] and (rel == nil or validAnchor[rel]) and x and y then
            ns.root.listPos = type(ns.root.listPos) == "table" and ns.root.listPos or {}
            ns.root.listPos[key] = { point, rel or point, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
        end
    end)
    local R = ns.nextRuntime
    local saved
    if R then saved = R.field(R.field(ns.root, "listPos"), key)
    elseif type(ns.root) == "table" and type(ns.root.listPos) == "table" then saved = ns.root.listPos[key] end
    if R and not R.frameWritable(w) then return end
    if ns:IsSecret(saved) or type(saved) ~= "table" or getmetatable(saved) then return end
    local point, relative = rawget(saved, 1), rawget(saved, 2)
    if not ns:IsSecret(point) and not ns:IsSecret(relative) and validAnchor[point] and (relative == nil or validAnchor[relative]) then
        local x, y = savedOffset(rawget(saved, 3)), savedOffset(rawget(saved, 4))
        if x and y then
            w:ClearAllPoints()
            w:SetPoint(point, UIParent, relative or point, x, y)
        end
    end
end

-- A window's size, kept like its place: the size saved under `key` is put back (never below the
-- smallest that still fits, `minW` x `minH`). Returns the size it set, or nil when none was kept.
function ns.WindowDimension(value, low, high, fallback)
    return ns.LayoutNumber(value, low, high, fallback)
end
function ns:KeepSize(w, key, minW, minH, maxW, maxH)
    if type(w) ~= "table" or not w.SetSize then return end
    local R = ns.nextRuntime
    local saved
    if R then
        if not R.frameWritable(w) then return end
        saved = R.field(R.field(ns.root, "listSize"), key)
    elseif type(ns.root) == "table" and type(ns.root.listSize) == "table" then saved = ns.root.listSize[key] end
    if ns:IsSecret(saved) or type(saved) ~= "table" or getmetatable(saved) then return end
    local width, height = rawget(saved, 1), rawget(saved, 2)
    local sw = ns.WindowDimension(width, minW or 1, maxW or 1600)
    local sh = ns.WindowDimension(height, minH or 1, maxH or 1200)
    if not sw or not sh then return end
    w:SetSize(sw, sh)
    return sw, sh
end
-- A corner to drag, which makes the window bigger or smaller and keeps the size under `key`.
function ns:AddSizeGrip(w, key, minW, minH, maxW, maxH)
    if type(w) ~= "table" then return end
    if w.SetResizable then pcall(w.SetResizable, w, true) end
    if w.SetResizeBounds then pcall(w.SetResizeBounds, w, minW, minH, maxW or 1600, maxH or 1200)
    elseif w.SetMinResize then pcall(w.SetMinResize, w, minW, minH) end
    local grip = CreateFrame("Button", nil, w)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -3, 3)
    grip.tex = grip:CreateTexture(nil, "OVERLAY")
    grip.tex:SetAllPoints()
    grip.tex:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    if ns.StarcutGrip then ns:StarcutGrip(grip.tex) end       -- (14.0, Starcut: three small gems in the corner)
    grip:SetScript("OnMouseDown", function()
        if w.StartSizing and (not ns.nextRuntime or ns.nextRuntime.frameWritable(w)) then w:StartSizing("BOTTOMRIGHT") end
    end)
    grip:SetScript("OnMouseUp", function()
        local R = ns.nextRuntime
        if R and not R.frameWritable(w, true) then return end
        if w.StopMovingOrSizing then w:StopMovingOrSizing() end
        if R and R.inCombat() then return end
        local gw, gh = ns.SafeSize(w)
        gw = ns.WindowDimension(gw, minW, maxW or 1600)
        gh = ns.WindowDimension(gh, minH, maxH or 1200)
        if type(ns.root) == "table" and gw and gh then
            ns.root.listSize = type(ns.root.listSize) == "table" and ns.root.listSize or {}
            ns.root.listSize[key] = { math.floor(gw + 0.5), math.floor(gh + 0.5) }
        end
    end)
    grip:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(ns:Tr("Drag to resize"))
        GameTooltip:Show()
    end)
    grip:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    w.grip = grip
    return grip
end

-- How long ago, in words: "just now", "12 min ago", "3 h ago", "5 days ago".
function ns.Ago(seconds)
    local ago = math.max(0, tonumber(seconds) or 0)
    if ago < 60 then return ns:Tr("just now") end
    if ago < 3600 then return format(ns:Tr("%d min ago"), math.floor(ago / 60)) end
    if ago < 86400 then return format(ns:Tr("%d h ago"), math.floor(ago / 3600)) end
    return format(ns:Tr("%d days ago"), math.floor(ago / 86400))
end
-- How long until, in words: "2 days 4 h", "3 h 20 min", "12 min".
function ns.TimeLeft(seconds)
    local left = math.max(0, tonumber(seconds) or 0)
    if left >= 86400 then return format(ns:Tr("%d d %d h"), math.floor(left / 86400), math.floor(left % 86400 / 3600)) end
    if left >= 3600 then return format(ns:Tr("%d h %d min"), math.floor(left / 3600), math.floor(left % 3600 / 60)) end
    return format(ns:Tr("%d min"), math.max(1, math.ceil(left / 60)))
end

local function Trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
ns.Trim = Trim

-- Change `list` as `text` asks. Returns "added" / "removed" / "list" / "missing", and the name.
function ns.ListEdit(list, text)
    text = Trim(text)
    if text == "" or text:lower() == "list" then return "list" end
    local want
    local first, rest = text:match("^(%S+)%s+(.+)$")
    if first then
        local f = first:lower()
        if f == "add" then want, text = "add", Trim(rest)
        elseif f == "remove" or f == "del" or f == "delete" then want, text = "remove", Trim(rest) end
    end
    local at
    for i, name in ipairs(list) do if tostring(name):lower() == text:lower() then at = i end end
    if at and want ~= "add" then
        table.remove(list, at)
        return "removed", text
    elseif at then
        return "added", list[at]
    elseif want == "remove" then
        return "missing", text
    end
    list[#list + 1] = text
    return "added", text
end
-- The list saved under this setting (made if it is not there).
function ns:SavedList(key, account)
    local home = account and ns.root or ns.db
    if type(home) ~= "table" then return {} end
    if type(home[key]) ~= "table" then home[key] = {} end
    return home[key]
end
-- A chat command that edits one of those lists and says what it did.
function ns:ListCommand(key, text, what, account)
    local list = ns:SavedList(key, account)
    local did, name = ns.ListEdit(list, text)
    if did == "added" then ns:Print("%s: added \"%s\".", ns:Tr(what), name)
    elseif did == "removed" then ns:Print("%s: removed \"%s\".", ns:Tr(what), name)
    elseif did == "missing" then ns:Print("%s: \"%s\" is not on the list.", ns:Tr(what), name)
    elseif #list == 0 then ns:Print("%s: the list is empty.", ns:Tr(what))
    else ns:PrintRaw(ns:Tr(what) .. ": " .. table.concat(list, ", ")) end
    ns.listChanged = (ns.listChanged or 0) + 1
    return did, name
end

-- "3:41" from seconds.
function ns.Clock(seconds)
    seconds = math.max(0, math.floor((tonumber(seconds) or 0) + 0.5))
    if seconds >= 3600 then return format("%d:%02d:%02d", math.floor(seconds / 3600), math.floor(seconds % 3600 / 60), seconds % 60) end
    return format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end
-- Today as a number that sorts: 20261115.
function ns.Today()
    local ok, d = pcall(date, "%Y%m%d")
    return (ok and tonumber(d)) or 0
end

-- One of the game's own sentences ("%s rolls %d (%d-%d)") as a pattern that takes it apart again.
function ns.GamePattern(template)
    if type(template) ~= "string" then return nil end
    local p = template:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
    p = p:gsub("%%%%s", "(.+)"):gsub("%%%%d", "(%%d+)"):gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
    return "^" .. p .. "$"
end
