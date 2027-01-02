local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local S,D,U=F.settings,F.store,F.ui
local H={}
F.recovery=H
function H.reason()
    if not F.health.ready.inspected then return "Waiting for character login. /fgui status" end
    if D.waiting then return D.reason.." Try /fgui resume when fully in the world." end
    if not F.writable then return D.reason or "Storage unavailable. Recovery only." end
    return "Safe Mode  ·  /fgui resume   /   /fgui comfort"
end
function H.status()
    local r=F.runtime
    local warnings={}
    if F.safe then warnings[#warnings+1]=H.reason() end
    if F.client.transitions==false then warnings[#warnings+1]=F.T("Combat events").."  /  "..F.T("Unavailable") end
    if F.health.missing.collections then warnings[#warnings+1]="Collections unavailable. Personal settings in use." end
    if F.health.missing.legacyJournal then warnings[#warnings+1]="Earlier journal needs review." end
    if F.raid.warning then warnings[#warnings+1]=F.raid.warning end
    if F.field.warning then warnings[#warnings+1]=F.field.warning end
    if F.units.warning and F.current and F.current.hud then warnings[#warnings+1]=F.units.warning end
    if F.health.english then warnings[#warnings+1]="English fallback" end
    local hud=r.owners.Units.state
    if hud=="Active" and (not F.units.root or not F.units.root:IsVisible()) then
        hud=hud.." / "..F.T("Hidden")
    end
    local last=F.health.issues[#F.health.issues]
    if last then warnings[#warnings+1]="Last incident · "..last end
    return table.concat({F.version,F.health.phase,"rev "..(F.revision or 0),
        "HUD "..hud,"Field "..r.owners.Field.state,"pending "..r.pending,
        "faults "..F.health.errors},"   ·   ").."   "..table.concat(warnings,"   ")
end
function H.mode(safe)
    local c=F.client
    if not safe then
        local boundary=c.boundary
        if c.locked(boundary) then return F.T("Restricted. Try again out of combat.") end
        H.retry()
        if c.locked(boundary) then return F.T("Restricted. Try again out of combat.") end
        if not F.writable then return H.reason() end
        if not F.safe then return "Core active. /fgui opens the Hub. /fgui hud on enables Starcut." end
        -- Entering Safe Mode during combat was session-only. Do not create a
        -- character record or a new history entry to reverse that choice.
        if not (D.row and D.row.safe) then
            H.sessionSafe,F.safe=nil,false
            F.try("Locales","resume",F.providers.language)
            S.refresh()
            return "Core resumed."
        end
    end
    if safe then
        H.sessionSafe,F.safe=true,true
        H.pending=nil
        F.providers.suspend()
        if F.trial then F.trial.reset() end
        S.refresh()
    end
    if not F.writable or safe and F.client.locked() then return "Safe Mode for this session. Data remains untouched." end
    local d=S.begin()
    d.safe=safe
    local ok,msg=D.commit(d,"safe")
    if not ok then return msg end
    if not safe then H.sessionSafe=nil F.try("Locales","resume",F.providers.language) end
    return safe and "Safe Mode active. Use /fgui resume when ready." or "Core resumed."
end
function H.quiet()
    F.quiet=not F.quiet
    S.refresh()
    return F.quiet and "Still and stronger contrast for this session." or "Saved comfort restored."
end
function H.requestRestore()
    H.pending=nil
    if F.client.locked() then return F.T("Restricted. Try again out of combat.") end
    local draft,err=D.from("point")
    if not draft then return err end
    H.pending=draft
    draft.checkpoint=D.row.point
    local changes=S.changed(draft)
    if #changes==0 then H.pending=nil return "Recovery point already matches." end
    return "Review · "..table.concat(changes,", ")..". Use /fgui restore confirm or /fgui cancel."
end
function H.restore()
    local d=H.pending
    H.pending=nil
    if F.client.locked() then return F.T("Restricted. Try again out of combat.") end
    if not d then return "Review with /fgui recover first." end
    if F.revision~=d.revision then return "Revision changed. Review again." end
    local now=D.from("point")
    if not now or D.row.point~=d.checkpoint or now.character~=d.character or now.revision~=d.revision then
        return "Checkpoint changed. Review again."
    end
    for k,v in pairs(now.values) do
        if d.values[k]~=v then return "Checkpoint changed. Review again." end
    end
    local _,msg=D.commit(now)
    return msg
end
function H.open()
    if F.client.locked() then return "Use /fgui quiet or /fgui safe. Open comfort outside combat." end
    local editor=F.providers.providers.Options
    if editor and editor.pause and editor.draft then
        F.try("Options","pause",editor.pause)
    else F.providers.close() end
    if not H.panel then
        local p=U.panel(548,376)
        H.panel=p
        p.title=U.label(p,22,14,500,38,"Fantasy Glass   /   "..F.T("Comfort"),22,{1,1,.7})
        p.separator=U.rect(p,22,152,504,1,{.4,.7,1},"BORDER")
        p.status=U.label(p,22,58,500,92,"",17)
        local function action(x,y,label,fn)
            local b=U.button(p,x,y,244,52,F.T(label),function()
                local msg=fn()
                if msg then p.status:SetText(msg) end
            end)
            U.font(b.caption,18)
        end
        action(22,166,"Quiet toggle",H.quiet)
        action(282,166,"Larger text",function()
            local d=S.begin()
            d.values.font=math.min(200,math.max(125,d.values.font+25))
            local _,msg=D.commit(d)
            return msg
        end)
        action(22,232,"Safe Mode",function() return H.mode(true) end)
        action(282,232,"Resume",function() return H.mode(false) end)
        action(22,298,"Undo",function() local _,msg=D.undo() return msg end)
        action(282,298,"Close",function() p:Hide() end)
    end
    U.unfocus(H.panel)
    local panel=H.panel
    local style=F.style.forView(F.current)
    U.paint(panel.fill,style.bg)
    U.paint(panel.line,style.accent)
    F.finishUI.frame(panel,style)
    U.paint(panel.separator,style.accent,.45)
    panel.title:SetTextColor(unpack(style.title))
    for _,b in ipairs(panel.buttons) do
        b.normal,b.chosen=style.button,style.selection
        U.decorate(b,style)
    end
    H.panel.status:SetText(H.status())
    U.fit(H.panel)
    H.panel:Show()
end
