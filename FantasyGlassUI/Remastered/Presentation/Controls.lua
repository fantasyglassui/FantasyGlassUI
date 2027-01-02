local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local U={created=0}
F.ui=U
function U.box(parent,x,y,w,h,kind)
    local f=CreateFrame(kind or "Frame",nil,parent)
    U.created=U.created+1
    f:SetSize(w,h)
    if x then f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y) end
    return f
end
function U.paint(t,c,a)
    if t.SetColorTexture then t:SetColorTexture(c[1],c[2],c[3],a or 1)
    else
        t:SetTexture("Interface\\Buttons\\WHITE8X8")
        t:SetVertexColor(c[1],c[2],c[3],a or 1)
    end
end
function U.rect(p,x,y,w,h,c,layer)
    local t=p:CreateTexture(nil,layer or "BACKGROUND")
    U.created=U.created+1
    t:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    t:SetSize(w,h)
    U.paint(t,c)
    return t
end
-- (17.0 in Fantasy Glass UI: one type system) n: a step of F.type (Presentation/Type.lua), in its own face, or a
-- pixel size in the words face. s: the style to draw with (F.current when nil).
function U.font(fs,n,s)
    F.type.set(fs,n or "label",s)
end
-- (17.0 in Fantasy Glass UI: studio text grows with Text size) A label's text is fitted to its box each time it
-- changes (F.type.refit): at a larger Text size a text that no longer fits shrinks back toward its size at 100.
local rawText,rawFormatted
local function fittedText(a,...)
    rawText(a,...)
    if a.uiFit and a.uiFull and a.uiFull>a.uiFloor then F.type.refit(a) end
end
local function fittedFormatted(a,...)
    rawFormatted(a,...)
    if a.uiFit and a.uiFull and a.uiFull>a.uiFloor then F.type.refit(a) end
end
function U.label(p,x,y,w,h,s,n,c,align)
    local a=p:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    U.created=U.created+1
    a:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    a:SetSize(w,h)
    a:SetJustifyH(align or "LEFT")
    a:SetJustifyV("MIDDLE")
    rawText,rawFormatted=rawText or a.SetText,rawFormatted or a.SetFormattedText
    a.SetText,a.SetFormattedText,a.uiFit=fittedText,fittedFormatted,true
    U.font(a,n or "label")
    if p.headings and n and ((F.type.base(n) or 0)>=19 or F.type.kind(n)=="heading") then p.headings[#p.headings+1]={a,n} end
    a:SetTextColor(unpack(c or {1,1,1}))
    a:SetText(s or "")
    return a
end
-- Keep the keyboard marker separate from the active selection.
function U.decorate(b,s)
    local w,h=b:GetWidth(),b:GetHeight()
    if s.skin=="Outline" and not b.uiOutline then
        b.uiOutline={U.rect(b,0,0,w,1,s.accent,"BORDER"),U.rect(b,0,h-1,w,1,s.accent,"BORDER"),
            U.rect(b,0,0,1,h,s.accent,"BORDER"),U.rect(b,w-1,0,1,h,s.accent,"BORDER")}
    end
    if b.uiOutline then
        for _,line in ipairs(b.uiOutline) do
            if s.skin=="Outline" then U.paint(line,s.accent,s.clean and .84 or .52) line:Show() else line:Hide() end
        end
    end
    F.finishUI.control(b,s)
    b.uiMark,b.uiAccent=s.selectionMark,s.accent
    b.largeCaption=s.largeCaption
    if b.marker and s.focus then U.paint(b.marker,s.focus) end
    U.paint(b.stripe,s.accent)
    b:highlight(b.selected)
end
local function selection(b)
    local extra=b.selected and b.uiMark and b.uiMark~="Edge"
    if not extra then
        if b.uiCap then b.uiCap:Hide() b.uiCorner:Hide() end
        return
    end
    local w=b:GetWidth()
    if not b.uiCap then
        b.uiCap=U.rect(b,0,0,w,2,b.uiAccent,"ARTWORK")
        b.uiCorner=U.rect(b,w-14,0,14,2,b.uiAccent,"ARTWORK")
    end
    U.paint(b.uiCap,b.uiAccent)
    b.uiCap:SetWidth(b.uiMark=="Double" and w or 14)
    b.uiCap:Show()
    if b.uiMark=="Corners" then
        U.paint(b.uiCorner,b.uiAccent)
        b.uiCorner:Show()
    else b.uiCorner:Hide() end
end
-- Measure only when a button receives focus. No polling or saved captions.
function U.clipped(fs)
    if not fs then return end
    local cut=F.client.get(fs.IsTruncated,fs)
    if type(cut)=="boolean" then return cut end
    local width=F.client.number(fs.GetWidth,fs)
    local used=F.client.number(fs.GetStringWidth,fs)
    local height=F.client.number(fs.GetHeight,fs)
    local high=F.client.number(fs.GetStringHeight,fs)
    if (width and width>0 and used and used>width+1) or (height and height>0 and high and high>height+1) then return true end
    -- Without a truncation signal, a short measured line alone cannot prove fit.
end
function U.hideHint(p,source)
    if p and p.helpTip and (not source or p.hintOwner==source) then
        p.helpTip:Hide()
        p.helpTip.text:SetText("")
        p.hintOwner=nil
    end
end
function U.hint(p,b)
    U.hideHint(p)
    if not b or not F.current or not F.current.hoverTips or F.client.locked() or not b:IsVisible() then return end
    local message=b.unavailable or b.helpText
    local enlarged=b.largeCaption
    if enlarged==nil then enlarged=F.current.controlSize>=17 or F.current.font>=150 end
    if b.title and b.value and (U.clipped(b.title) or U.clipped(b.value)) then
        local label,value=F.client.get(b.title.GetText,b.title),F.client.get(b.value.GetText,b.value)
        if F.clean(label,160) and F.clean(value,200) then message=label.."\n"..value end
    end
    if b.caption and (U.clipped(b.caption) or (enlarged and p.focused==b)) then
        local text=F.client.get(b.caption.GetText,b.caption)
        if F.clean(text,160) then
            message=message and text~=message and text.."\n"..message or text
        end
    end
    if not message then return end
    local width=math.min(554,p:GetWidth()-32)
    if width<280 then return end
    local t=p.helpTip
    if not t then
        t=U.box(p,nil,nil,width,92)
        p.helpTip=t
        t:EnableMouse(false)
        if t.SetFrameLevel and p.GetFrameLevel then t:SetFrameLevel(p:GetFrameLevel()+8) end
        t.ground=U.rect(t,0,0,width,92,{.01,.018,.032})
        t.edge=U.rect(t,0,0,4,92,{1,.81,.4},"BORDER")
        t.text=U.label(t,17,4,width-34,84,"","copy")
        t.text.uiFit=nil    -- the hint's box is sized to its text: it never shrinks
    end
    local a,z=F.client.number(p.GetTop,p),F.client.number(b.GetTop,b)
    local lower=a and z and a-z>p:GetHeight()/2
    local step=enlarged and "section" or "copy"
    U.font(t.text,step)
    local size=F.type.size(step)
    t.text:SetText(message)
    local cap=math.max(50,math.min(224,p:GetHeight()/2-16))
    local measured=F.client.number(t.text.GetStringHeight,t.text)
    local estimate=math.ceil(#message/math.max(12,math.floor((width-34)/size*.95)))+1
    local needed=measured and measured>0 and math.ceil(measured)+16 or (size+4)*estimate+14
    local height=math.min(cap,math.max(92,needed))
    t:SetSize(width,height)
    t.ground:SetSize(width,height)
    t.edge:SetHeight(height)
    t.text:SetSize(width-34,height-8)
    F.layout.place(t,p,(p:GetWidth()-width)/2,lower and 12 or p:GetHeight()-height-12)
    p.hintOwner=b
    t:Show()
end
function U.button(p,x,y,w,h,label,fn)
    local b=U.box(p,x,y,w,h,"Button")
    if p.crestTitle and y and y<=25 and h>=30 and h<=52 then b.uiKind="section" end
    b.surface=U.rect(b,0,0,w,h,{.09,.17,.25})
    b.caption=U.label(b,4,0,w-8,h,label,"label",nil,"CENTER")
    b.stripe=U.rect(b,0,h-2,w,2,{.46,.85,1},"ARTWORK")
    b.stripe:Hide()
    local panel=p.panel or p
    if panel.buttons then
        panel.buttons[#panel.buttons+1]=b
        b.marker=U.rect(b,1,1,4,h-2,{1,.91,.42},"OVERLAY")
        b.marker:Hide()
    end
    local function tone(self)
        local colour=self.selected and (self.chosen or {.11,.30,.41}) or self.normal or {.09,.17,.25}
        F.finishUI.face(self,colour)
        if self.interaction then
            if self.inactive then self.interaction:Hide()
            elseif self.pressed or self.hovered then
                U.paint(self.interaction,self.pressed and {0,0,0} or self.uiAccent or {1,1,1},self.pressed and .32 or .09)
                self.interaction:Show()
            else self.interaction:Hide() end
        end
    end
    function b:available(on,why)
        self.inactive=not on
        self.unavailable=not on and why or nil
        if self.inactive and panel.focused==self then U.unfocus(panel) end
        self:SetAlpha(on and 1 or .65)
        if not on and not self.disabledBar and not self.uiKind then self.disabledBar=U.rect(self,6,math.floor(h/2),7,2,{.86,.91,.98},"OVERLAY") end
        if self.disabledBar then if on then self.disabledBar:Hide() else self.disabledBar:Show() end end
        tone(self)
    end
    function b:highlight(active)
        self.selected=active
        tone(self)
        selection(self)
        if active and self.uiKind~="primary" and self.uiKind~="setting" then self.stripe:Show() else self.stripe:Hide() end
    end
    b:SetScript("OnEnter",function(self)
        if not self.inactive then
            if not self.interaction then self.interaction=U.rect(self,0,0,w,h,{1,1,1},"BORDER") end
            self.interaction:SetSize(self:GetWidth(),self:GetHeight())
            self.hovered=true
            tone(self)
        end
        U.hint(panel,self)
    end)
    b:SetScript("OnMouseDown",function(self) if not self.inactive then self.pressed=true tone(self) end end)
    b:SetScript("OnMouseUp",function(self) self.pressed=nil tone(self) end)
    local function leave(self)
        self.hovered,self.pressed=nil,nil
        U.hideHint(panel,self)
        if self.interaction then self.interaction:Hide() end
    end
    b:SetScript("OnHide",function(self)
        leave(self)
        if panel.focused==self then U.unfocus(panel) end
    end)
    b:SetScript("OnLeave",leave)
    b:SetScript("OnClick",function(self,mouse)
        U.hideHint(panel)
        -- A release can arrive after the owning editor has been dismissed.
        if self.inactive or F.client.locked() or not panel:IsVisible() or not self:IsVisible() then return end
        local bar=panel.previewReview and panel.menuBar
        local before=bar and bar.draws
        if not F.try("Controls","activate",fn,self,mouse) then F.say("Control unavailable. Try /fgui help.")
        elseif bar and bar.draws==before and panel:IsVisible() and not F.client.locked() then
            -- Some local editors redraw their rows without repainting the shell.
            F.try("Controls","pending",F.menu.pending,panel)
        end
    end)
    return b
end
-- Resize the hit area, hover, focus, selected mark and outline together.
function U.sizeButton(b,w,h)
    b:SetSize(w,h)
    b.surface:SetSize(w,h)
    b.caption:SetSize(w-8,h)
    F.layout.place(b.stripe,b,0,h-2)
    b.stripe:SetWidth(w)
    if b.marker then b.marker:SetHeight(h-2) end
    if b.interaction then b.interaction:SetSize(w,h) end
    if b.uiOutline then
        local lines=b.uiOutline
        lines[1]:SetWidth(w) lines[2]:SetWidth(w)
        lines[3]:SetHeight(h) lines[4]:SetHeight(h)
        F.layout.place(lines[2],b,0,h-1)
        F.layout.place(lines[4],b,w-1,0)
    end
    if b.uiCorner then F.layout.place(b.uiCorner,b,w-14,0) end
end
-- Only register actions which transfer local edits to the Hub draft.
function U.previewButton(p,...)
    local b=U.button(p,...)
    p.previewReview=b
    b.uiKind="primary"
    return b
end
function U.panel(w,h)
    local p=U.box(UIParent,nil,nil,w,h)
    p.detailShell=F.workspace and F.workspace.active~=nil
    p.buttons={}
    p.headings={}
    p:Hide()
    p:SetPoint("CENTER")
    p:SetFrameStrata("DIALOG")
    p:SetClampedToScreen(true)
    p:EnableMouse(true)
    p.fill=U.rect(p,0,0,w,h,{.03,.05,.085})
    p.line=U.rect(p,0,0,w,3,{.46,.85,1},"BORDER")
    p:SetScript("OnHide",F.style.finish)
    return p
end
local fitted=setmetatable({},{__mode="k"})
function U.refit()
    if F.client.locked() then return end
    for panel in pairs(fitted) do
        if panel:IsVisible() then
            U.hideHint(panel)
            U.fit(panel)
        end
    end
end
function U.fit(p)
    fitted[p]=true
    if UIParent:GetWidth()<=16 or UIParent:GetHeight()<=16 then return end
    p:SetScale(math.min(1,(UIParent:GetWidth()-16)/p:GetWidth(),(UIParent:GetHeight()-16)/(p:GetHeight()+(p.dockHeight or 0))))
end
