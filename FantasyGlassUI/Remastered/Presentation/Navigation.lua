local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
-- (17.0 in Fantasy Glass UI: words) The key-binding names go through 17.0's translations: in English here, and again in
-- the player's language once those load (Integration/Providers.lua, P.language).
function F.nameBindings()
    local T=F.T
    BINDING_HEADER_FANTASYGLASSUI17="Fantasy Glass UI 17.0"
    BINDING_NAME_FANTASYGLASSUI17_OPTIONS=T("Open Fantasy Glass Hub")
    BINDING_NAME_FANTASYGLASSUI17_MOVE=T("Preview HUD placement")
    BINDING_NAME_FANTASYGLASSUI17_NAVNEXT=T("Next choice")
    BINDING_NAME_FANTASYGLASSUI17_NAVPRESS=T("Press choice")
    BINDING_NAME_FANTASYGLASSUI17_COMFORT=T("Quick Comfort")
    BINDING_NAME_FANTASYGLASSUI17_NAVPREV=T("Previous choice")
    BINDING_NAME_FANTASYGLASSUI17_INPUT=T("Focus visible text input")
    BINDING_NAME_FANTASYGLASSUI17_WIZARD=T("Accessibility setup")
end
F.nameBindings()
local function active(b)
    return not b.inactive and b:IsVisible() and b:IsEnabled()
end
function F.ui.unfocus(panel)
    F.ui.hideHint(panel)
    local old=panel.focused
    if old then old.marker:Hide() end
    panel.focused=nil
end
function F.ui.focus(panel,b)
    if not b or not b.marker or not active(b) then return end
    F.ui.unfocus(panel)
    panel.focused=b
    b.marker:SetWidth(F.current.focusRing=="Strong" and 10 or 4)
    b.marker:Show()
    F.ui.hint(panel,b)
end
local function move(which)
    if F.client.locked() or F.client.get(GetCurrentKeyBoardFocus) then return end
    if F.inspect.box and F.inspect.box:IsShown() then return end
    if which=="wizard" then return F.command("wizard","") end
    if which=="home" then return F.command("","") end
    if which=="move" then return F.command("move","") end
    if which=="comfort" then return F.command("comfort","") end
    local panel=F.recovery.panel
    if not panel or not panel:IsShown() then
        local hub=F.providers.providers.Options
        panel=hub and (F.workspace.panel or hub.moving and hub.mover or F.rehearsal.active and F.rehearsal.panel or F.desk.active and F.desk.panel or hub.panel)
    end
    if not panel or not panel:IsShown() or (panel.input and panel.input:HasFocus()) then return end
    if which=="input" then
        if panel.input and panel.input:IsVisible() then
            F.ui.unfocus(panel)
            panel.input:SetFocus()
            panel.input:HighlightText()
        end
        return
    end
    local last=panel.focused
    if which=="choose" then
        if last and active(last) then last:Click("LeftButton") end
        return
    end
    local start=0
    for i,b in ipairs(panel.buttons) do if b==last then start=i break end end
    F.ui.unfocus(panel)
    local dir=which=="previous" and -1 or 1
    if dir==-1 and start==0 then start=1 end
    for n=1,#panel.buttons do
        local b=panel.buttons[(start+n*dir-1)%#panel.buttons+1]
        if active(b) then
            F.ui.focus(panel,b)
            return
        end
    end
end
function FantasyGlass17Navigate(which)
    local ok,msg=F.try("Navigation","move",move,which)
    if ok and msg then F.say(msg) end
end
