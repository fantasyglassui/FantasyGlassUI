local F=_G.FantasyGlassUI17
if not F then return end
-- One child surface owns focus. The Hub remains the sole draft owner.
local W={}
F.workspace=W
function W.close()
    local child=W.active
    W.active=nil
    W.panel=nil
    if child then
        if child.panel then
            F.ui.unfocus(child.panel)
            if child.panel.input then child.panel.input:ClearFocus() end
            child.panel:Hide()
        end
        if child.release then child.release() end
    end
end
function W.open(hub,child,section)
    local boundary=F.client.boundary
    if not child or F.safe or F.client.locked(boundary) or hub.moving then return end
    W.close()
    if F.client.locked(boundary) then return end
    W.hub=hub
    W.active=child
    local ok=F.try("Workspace","open",child.open,hub,section)
    if W.active~=child then return end
    if F.client.locked(boundary) then hub.pause() return end
    if not ok or not child.panel then
        W.close()
        hub.panel:Show()
        F.say("View unavailable. Your settings draft is unchanged.")
        return
    end
    W.panel=child.panel
    hub.panel:Hide()
    F.ui.unfocus(child.panel)
    F.menu.attach(hub,child.panel)
    F.ui.fit(child.panel)
    if F.client.locked(boundary) or W.active~=child then
        if W.active==child then hub.pause() end
        return
    end
    child.panel:Show()
end
function W.back(page)
    if F.client.locked() then return end
    local hub=W.hub
    W.close()
    hub.open(page or "Home")
end
function W.art(parent,file,x,y,w,h,colour,alpha)
    local t=parent:CreateTexture(nil,"ARTWORK")
    t:SetTexture(F.style.root..file)
    t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    t:SetSize(w,h)
    t:SetVertexColor(colour[1],colour[2],colour[3],alpha or 1)
    return t
end
function W.move(obj,parent,x,y)
    F.layout.place(obj,parent,x,y)
end
