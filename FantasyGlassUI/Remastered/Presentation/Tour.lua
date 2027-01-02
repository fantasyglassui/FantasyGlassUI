local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
-- (17.0 in Fantasy Glass UI: the "What changed" tour) A short guided tour the first time a player who used 16.2 opens
-- 17.0: six small cards (Back / Next / Skip tour, step dots drawn with textures), the studio step pointing at the
-- minimap button. Who sees it: a character with a 16.2 profile (F.legacy.offer) while the account has not finished or
-- skipped it (FantasyGlassUIRemastered27DB.tour, "done" or "skipped"). A new player gets 17.0's guided setup instead.
-- The first greeting (Bootstrap/Launch.lua) names it in place of the 16.2 step, and its last card offers that step.
-- Information only: nothing is pressed, cast or changed for the player. A fight closes it at once and /fgui tour picks
-- up the same step after; Escape closes it too. It never opens over the guided setup, the studio's Review or Move, and
-- steps aside when one of those opens.
local T={}
F.tour=T
T.steps={
    {title="17.0 leads now",
     text="New frames and one design across the whole screen. Your 16.2 settings are kept as they were."},
    {title="/fgui opens the studio",point="launcher",
     text="Designs, frames, placement and profiles in one place. Every change waits in Review until you press Apply, and /fgui undo takes the last one back. The minimap button opens it too."},
    {title="Move everything",
     text="/fgui move moves every piece and panel, one by one: drag it or use the arrow keys, then Review."},
    {title="Where the old settings went",
     text="/fgui classic opens the 16.x settings window, and /fgui classic <command> runs a 16.x command. Profiles > Legacy brings your 16.2 profile over, after a review."},
    {title="New extras, all off",
     text="Layouts by role and content, share codes, range fade, arena details, the interrupt mark, boss debuffs, dispel and aggro marks. Each stays off until you turn it on in the studio."},
    {title="Help",
     text="/fgui selftest checks the add-on and lists what passed. /fgui discord gives the invite to our Discord. /fgui tour plays this tour again."},
}
local WAITS="The tour waits. /fgui tour picks it up again."
local FIGHT="The tour waits until the fight is over."
local BUSY="Close the guided setup, Review or Move first, then type /fgui tour."
local W,H=560,300
local p
local function locked() return F.client.locked() end
-- The guided setup, the studio's Review and Move own the screen: the tour never sits over them.
function T.blocked()
    local hub=F.providers and F.providers.providers and F.providers.providers.Options
    if not hub then return false end
    if hub.moving then return true end
    if F.setup and F.workspace and F.workspace.active==F.setup then return true end
    return hub.page=="Review" and hub.panel~=nil and hub.panel:IsShown() and true or false
end
-- The account's answer, kept in 17.0's saved data: "done" or "skipped".
local function answered()
    local D=F.store
    return T.sessionDone or (D and type(D.root)=="table" and D.root.tour~=nil) or false
end
function T.due()
    if F.safe or answered() then return false end
    return F.legacy and F.legacy.offer and F.legacy.offer()~=nil or false
end
-- Saved with the account's 17.0 data, as the libraries are (Foundation/Storage.lua D.putLibrary): only into the root
-- this session read, never over a table that changed under it.
local function remember(answer)
    T.sessionDone=true
    local D=F.store
    if not F.writable or not D or not D.validRoot or not D.validRoot(D.root) then return end
    local db=_G.FantasyGlassUIRemastered27DB
    if db~=nil and db~=D.root then return end
    if db==nil and D.published~=nil then return end
    D.root.tour=answer
    D.published=D.root
    _G.FantasyGlassUIRemastered27DB=D.root
end
-- The studio button's highlight: four light edges around the minimap button, on its step only.
local function point(on)
    local b=_G.FantasyGlassUILauncher
    local show=on and type(b)=="table" and b.IsVisible and b:IsVisible() and true or false
    if show and not T.mark then
        local m=CreateFrame("Frame",nil,UIParent)
        m:SetFrameStrata("DIALOG")
        m.edges={}
        for i=1,4 do
            local t=m:CreateTexture(nil,"OVERLAY")
            t:SetColorTexture(1,.86,.45,.95)
            m.edges[i]=t
        end
        m.edges[1]:SetPoint("TOPLEFT") m.edges[1]:SetPoint("TOPRIGHT") m.edges[1]:SetHeight(2)
        m.edges[2]:SetPoint("BOTTOMLEFT") m.edges[2]:SetPoint("BOTTOMRIGHT") m.edges[2]:SetHeight(2)
        m.edges[3]:SetPoint("TOPLEFT") m.edges[3]:SetPoint("BOTTOMLEFT") m.edges[3]:SetWidth(2)
        m.edges[4]:SetPoint("TOPRIGHT") m.edges[4]:SetPoint("BOTTOMRIGHT") m.edges[4]:SetWidth(2)
        T.mark=m
    end
    local m=T.mark
    if not m then return end
    if show then
        m:ClearAllPoints()
        m:SetPoint("TOPLEFT",b,"TOPLEFT",-5,5)
        m:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",5,-5)
        m:Show()
    else m:Hide() end
end
local function draw()
    local U=F.ui
    local s=F.style.forView(F.current)
    local step=T.steps[T.step]
    U.paint(p.fill,s.bg)
    U.paint(p.line,s.accent)
    F.finishUI.frame(p,s)
    -- (17.0 in Fantasy Glass UI: one type system) in the design's heading face, drawn again for a new design or size
    U.font(p.heading,"heading",s) U.font(p.title,"title",s) U.font(p.text,"lead",s)
    p.heading:SetText(F.T("What changed in 17.0"))
    p.heading:SetTextColor(unpack(s.light or s.title))
    p.title:SetText(F.T(step.title))
    p.title:SetTextColor(unpack(s.title))
    p.text:SetText(F.T(step.text))
    -- step dots: the current one a longer bar in the accent, the others small and dim
    local x=W-24
    for i=#p.dots,1,-1 do
        local d=p.dots[i]
        d.lit=i==T.step
        local w=d.lit and 22 or 8
        x=x-w
        d:SetSize(w,8)
        F.layout.place(d,p,x,25)
        U.paint(d,d.lit and s.accent or s.light or s.title,d.lit and 1 or .35)
        x=x-6
    end
    local last=T.step==#T.steps
    local offer=last and F.legacy and F.legacy.offer and F.legacy.offer()~=nil
    p.back:available(T.step>1)
    if last then p.next:Hide() p.done:Show() p.skip:Hide() else p.next:Show() p.done:Hide() p.skip:Show() end
    if offer then p.bring:Show() else p.bring:Hide() end
    for _,b in ipairs(p.buttons) do
        b.normal,b.chosen=s.button,s.selection
        U.decorate(b,s)
    end
    point(step.point=="launcher")
end
local function hide()
    point(false)
    if p then
        T.closing=true
        p:Hide()
        T.closing=nil
    end
    local k=T.keyFrame
    if k then
        if k.EnableKeyboard and not locked() then pcall(k.EnableKeyboard,k,false) end
        k:Hide()
    end
end
-- Leave the tour, keeping the step for /fgui tour.
function T.close()
    if not T.shown() then return end
    T.held=true
    hide()
end
-- A fight (or the studio's setup, Review or Move opening) closes it; it says once where to pick it up.
function T.pause(why)
    if not T.shown() then return end
    T.close()
    if why then F.say(F.T(WAITS)) end
end
local function finish(answer)
    remember(answer)
    T.held,T.step,T.wait=nil,nil,nil
    hide()
end
function T.skip() finish("skipped") end
function T.done() finish("done") end
function T.go(i)
    if not p or i<1 or i>#T.steps then return end
    T.step=i
    draw()
end
function T.next() T.go((T.step or 1)+1) end
function T.back() T.go((T.step or 1)-1) end
local function build()
    local U=F.ui
    p=U.panel(W,H)
    T.panel=p
    p:ClearAllPoints()
    p:SetPoint("TOP",UIParent,"TOP",0,-140)
    p.heading=U.label(p,26,16,360,26,"","heading")
    p.title=U.label(p,26,50,W-52,40,"","title")
    p.text=U.label(p,26,96,W-52,124,"","lead",{.86,.91,.98})
    p.text:SetJustifyV("TOP")
    p.dots={}
    for i=1,#T.steps do p.dots[i]=U.rect(p,0,25,8,8,{1,1,1},"ARTWORK") end
    p.skip=U.button(p,24,H-66,150,44,F.T("Skip tour"),T.skip)
    p.skip.uiKind="link"
    p.bring=U.button(p,24,H-66,250,44,F.T("Bring your 16.2 settings"),function()
        if locked() or not (F.legacy and F.legacy.offer and F.legacy.offer()) then return end
        T.done()
        local msg=F.command("legacyreview","")
        if msg then F.say(msg) end
    end)
    p.bring.helpText=F.T("Review your 16.2 profile for this character. Nothing changes until you apply it.")
    p.back=U.button(p,W-290,H-66,128,44,F.T("Back"),T.back)
    p.next=U.button(p,W-152,H-66,128,44,F.T("Next"),T.next)
    p.next.uiKind="primary"
    p.done=U.button(p,W-152,H-66,128,44,F.T("Done"),T.done)
    p.done.uiKind="primary"
    -- Something else hid it (the interface hidden, a loading screen): the step waits for /fgui tour.
    p:SetScript("OnHide",function()
        if F.style.finish then F.style.finish(p) end
        if not T.closing and T.step then T.held=true point(false) end
    end)
    -- Keys: only Escape is the tour's (it closes it); every other key goes on to the game.
    local k=CreateFrame("Frame",nil,UIParent)
    T.keyFrame=k
    k:Hide()
    k:SetScript("OnKeyDown",function(self,key)
        if not T.shown() then return end
        local mine=key=="ESCAPE"
        if self.SetPropagateKeyboardInput and not locked() then pcall(self.SetPropagateKeyboardInput,self,not mine) end
        if mine then T.close() end
    end)
    -- The login wait and the watch over the setup, Review and Move.
    p:SetScript("OnUpdate",function(_,elapsed) T.tick(elapsed) end)
end
function T.shown() return p~=nil and p:IsShown() and true or false end
function T.open(at)
    if locked() then return F.T(FIGHT) end
    if T.blocked() then return F.T(BUSY) end
    if not p then build() end
    T.wait=nil
    T.step=at or T.step or 1
    T.held=nil
    draw()
    F.ui.unfocus(p)
    F.ui.fit(p)
    p:Show()
    local k=T.keyFrame
    k:Show()
    if k.EnableKeyboard then pcall(k.EnableKeyboard,k,true) end
    if k.SetPropagateKeyboardInput then pcall(k.SetPropagateKeyboardInput,k,true) end
end
-- /fgui tour: the same step after a fight or Escape, else from the start (also once finished or skipped).
function T.command()
    if T.shown() then return end
    return T.open(T.held and T.step or 1)
end
-- The first login with 17.0: after the greeting, once the fight (if any) is over and nothing else owns the screen.
local waiter
function T.login()
    if not T.due() or T.shown() then return end
    T.wait,T.waited=4,0
    if not waiter then
        waiter=CreateFrame("Frame",nil,UIParent)
        waiter:SetScript("OnUpdate",function(_,elapsed) T.tick(elapsed) end)
    end
    waiter:Show()
end
function T.tick(elapsed)
    elapsed=F.finite(elapsed) and elapsed or 0
    if T.wait then
        T.wait=T.wait-elapsed
        T.waited=(T.waited or 0)+elapsed
        if T.wait<=0 then
            if not T.due() or T.waited>600 then T.wait=nil
            elseif locked() or T.blocked() then T.wait=1
            else T.open(1) end
        end
    end
    if not T.wait and waiter then waiter:Hide() end
    if T.shown() then
        T.watch=(T.watch or 0)+elapsed
        if T.watch>=.25 then
            T.watch=0
            if locked() then T.pause("combat")
            elseif T.blocked() then T.pause("aside") end
        end
    end
end
