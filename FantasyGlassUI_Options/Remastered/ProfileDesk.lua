local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.profileDesk=B
local A,D=F.profiles,F.store
local modes={"Overview","Characters","History","Legacy","Roles"}
local tabs={"Overview","Copy settings","History","16.2.1","Roles and content"}   -- (17.0 in Fantasy Glass UI: role and content profiles)
local filters={"All","Appearance","Placement","Comfort","Readouts"}
local p,draw,refresh,choose
local function visible(t,v) if v then t:Show() else t:Hide() end end
local function count(t)
    local n=0
    for _ in pairs(t or {}) do n=n+1 end
    return n
end
local function summary()
    local list,on=A.history()
    -- (17.0 in Fantasy Glass UI: saved-data numbers, no alpha build names)
    local source=D.inherited and T("Saved data").." "..D.inherited.schema or D.row and T("Saved data").." "..D.schema or T("Defaults")
    local snap=F.collections.snapshot()
    local pt=D.points()
    local names=A.characters()
    local old=F.legacy.profiles()
    local function readable(t) return t and T("Ready") or T("Unavailable") end
    local data={
        {T("Settings source"),source.."    /    r"..F.revision},
        {T("Collection"),snap and (snap.linked or T("Personal")) or T("Unavailable")},
        {T("Other characters"),names and #names or "—"},
        {T("Legacy profiles"),old and #old or "—"},
        {T("Pending"),#S.changed(W.hub.draft)},
        {T("History"),list and T(on and "On" or "Off").."    /    "..#list.." of 5" or T("Unavailable")},
        {T("Recovery points"),pt and count(pt).." / 3" or T("Unavailable")},
        {T("Checkpoint"),T(D.row and D.row.point and "Ready" or "Empty")},
        {T("Undo"),T(D.row and D.row.undo and "Ready" or "Empty")},
        {T("Journal"),readable(F.journal.get())}
    }
    for i,key in ipairs(P.names) do
        local version,status=P.origin(key)
        data[10+i]={key,version and (T("Saved data").." "..version.."   /   "..T(status)) or T(status=="Not loaded" and P.status(key) or status)}
    end
    for i,v in ipairs(data) do
        local b=p.info[i]
        b.name:SetText(v[1]) b.value:SetText(tostring(v[2]))
    end
    p.note:SetText("Check the source before copying settings. Pack status uses loaded data only. Back up the matching SavedVariables files with the game closed.")
end
local function manage(op)
    if op=="clear" and not B.confirm then
        B.confirm=true
        p.clear.caption:SetText(T("Confirm clear"))
        p.note:SetText("Clear all five history slots for this character? Manual recovery points and Undo will stay available.")
        return
    end
    local ok,msg=A.manage(B.control,op)
    refresh()
    if not ok then p.note:SetText(msg) end
end
local function setGroup()
    local v=B.view
    if not v then return end
    for _,r in ipairs(B.filtered) do A.select(v,r.key,not B.all) end
    draw()
end
local function stage()
    local d,why=A.stage(B.view,W.hub.draft)
    if not d then p.note:SetText(why) return end
    W.hub.draft=d W.back("Review")
end
local function selectRow(self)
    local v=B.view
    if v and self.key then A.select(v,self.key,not v.picks[self.key]) draw() end
end
local function clearRows()
    for _,r in ipairs(p.rows) do
        r.key=nil r:Hide()
        for _,node in ipairs({r.name,r.before,r.after,r.sign}) do node:SetText("") end
    end
    for _,r in ipairs(p.sources) do r.index=nil r.name:SetText("") r.info:SetText("") r:Hide() end
    p.selected:SetText("") p.message:SetText("") p.sourceTitle:SetText("")
end
draw=function()
    B.confirm=nil
    clearRows()
    local mode,entries,view=B.mode,B.entries,B.view
    local hist=mode=="History"
    local control=B.control
    local enabled=control and control.on
    p.clear.caption:SetText(T("Clear history"))
    p.toggle.caption:SetText(T(enabled and "Pause history" or "Enable history"))
    visible(p.clear,hist and control and #entries>0)
    visible(p.toggle,hist and control)
    local size=hist and 5 or 6
    local pages=math.ceil(#entries/size)
    p.sourceTitle:SetText(T(mode=="Legacy" and "Legacy profiles" or hist and "Earlier settings" or "Other characters").."    /    "..#entries)
    for i,b in ipairs(p.sources) do
        local index=(B.sourcePage-1)*size+i
        local r=entries[index]
        if r and i<=size then
            b.index=index b:highlight(index==B.index) b:Show()
            local line=hist and T("Revision").." "..r.rev or r.name
            local sub
            if hist then
                sub=(i==1 and T("Most recent") or T("Saved settings"))
                if r.at and type(date)=="function" then
                    local when=C.get(date,"%Y-%m-%d    %H:%M",r.at)
                    if F.clean(when,40) then sub=when end
                end
            elseif mode=="Legacy" then sub=r.linked and T("Linked") or T("Named profile")
            else sub=T("Saved data").." "..r.version.."     /     r"..r.rev end
            b.name:SetText(line) b.info:SetText(sub)
        end
    end
    visible(p.nextSource,pages>1)
    if pages>1 then p.nextSource.caption:SetText(T("Next").."    "..B.sourcePage.." / "..pages) end
    B.filtered={}
    local selected=0
    if view then
        for _,r in ipairs(view.rows) do
            if B.group==1 or r.group==B.group-1 then B.filtered[#B.filtered+1]=r end
            if view.picks[r.key] then selected=selected+1 end
        end
    end
    local n=#B.filtered
    B.all=n>0
    for _,r in ipairs(B.filtered) do if not view.picks[r.key] then B.all=false break end end
    local last=math.max(1,math.ceil(n/6))
    p.filter.caption:SetText(T(filters[B.group]).."    /    "..n)
    p.all.caption:SetText(T(B.all and "Clear selection" or "Select group"))
    p.next.caption:SetText(T("Next").."    "..B.page.." / "..last)
    p.selected:SetText(T("Selected").."    "..selected.." / "..(view and #view.rows or 0))
    visible(p.all,n>0) visible(p.next,last>1) visible(p.review,selected>0)
    for i,b in ipairs(p.rows) do
        local r=B.filtered[(B.page-1)*6+i]
        if r then
            local k=r.key
            b.key=k b:Show() b:highlight(view.picks[k])
            b.sign:SetText(view.picks[k] and "+" or "·")
            b.name:SetText((r.approx and "~  " or "")..T(S.fields[k].label))
            b.before:SetText(S.display(k,view.draft.values[k]))
            b.after:SetText(S.display(k,view.values[k]))
        end
    end
    if n==0 then
        local empty=hist and (enabled and "The next eligible change will save your previous settings." or "Enable history to keep the last five changes for this character.")
            or mode=="Legacy" and "No 16.2.1 profiles available." or "No other characters with readable settings."
        p.message:SetText(B.error or (view and T("No differences") or empty))
    end
    local note=mode=="Legacy" and "A tilde marks an approximate conversion. Choose fields explicitly. Open Migration for exported layouts."
        or hist and "History covers appearance, layout, comfort and readouts. Pausing keeps saved entries. Restoring stages a draft for review."
        or "Copy values into this draft only. Frame positions move together. Changes to linked appearance can become personal overrides."
    if B.skipped and B.skipped>0 then note=T("Skipped").."   "..B.skipped.."     /     "..note end
    p.note:SetText(note)
end
choose=function(i)
    B.index,B.page,B.group=i,1,1
    B.view=nil
    if B.entries[i] then B.view,B.error=A.preview(B.mode,B.entries[i],W.hub.draft) end
    draw()
end
-- (17.0 in Fantasy Glass UI: role profiles) Link a saved profile to each role and spec (Configuration/RoleProfiles.lua).
-- Each click edits the studio draft only; Review changes, then Apply, keeps it.
local RP=F.roleProfiles
-- (17.0 in Fantasy Glass UI: profiles by content) Dungeon, Raid, Arena, Battleground and Open world links in a third
-- column, the content switch and the order beside the role switch, and Save current as / Delete for the library.
-- Every row has a fixed slot: roles in the first column, specs in the second (hidden without specializations), content
-- in the third.
local slots={}
for _,k in ipairs({"TANK","HEALER","DAMAGER"}) do slots[#slots+1]={key=RP.roles[k][1],label=RP.roles[k][2],column=1} end
for i,key in ipairs(RP.specs) do slots[#slots+1]={key=key,spec=i,column=2} end
for _,c in ipairs(RP.contents) do slots[#slots+1]={key=c[2],label=c[3],column=3} end
local function drawRoles()
    local d=W.hub.draft
    local on=d.values.profileByRole==true
    local onContent=d.values.profileByContent==true
    p.roleToggle.caption:SetText(T("Profile by role").."    /    "..T(on and "On" or "Off"))
    p.roleToggle:highlight(on)
    p.contentToggle.caption:SetText(T("Profile by content").."    /    "..T(onContent and "On" or "Off"))
    p.contentToggle:highlight(onContent)
    p.order.caption:SetText(T(d.values.profileOrder or "Content first"))
    p.order:highlight(on and onContent)
    local at={}
    for _,r in ipairs(B.links) do at[r.key]=r end
    for i,b in ipairs(p.roleRows) do
        local r=at[slots[i].key]
        b.key=r and r.key
        if r then
            b.name:SetText(r.label)
            b.value:SetText(S.display(r.key,d.values[r.key]))
            b:highlight(d.values[r.key]~="")
            b:Show()
        else b:Hide() end
    end
    local _,names=F.library.readAll()
    local count=names and #names or 0
    p.roleNote:SetText(T(count==0 and "No saved profiles yet. Type a name under Save current as to save your applied settings, then link it here."
        or "Click to pick the saved profile for each; right-click goes back. It goes on when your role, spec or content changes, out of combat only."))
    p.savedList:SetText(count>0 and table.concat(names,"   ·   ") or "")
    visible(p.roleReview,#S.changed(d)>0)
end
local function rolesList()
    local list={}
    for _,slot in ipairs(slots) do
        if slot.spec then
            if RP.hasSpecs() then list[#list+1]={key=slot.key,label=RP.specName(slot.spec)} end
        else list[#list+1]={key=slot.key,label=T(slot.label)} end
    end
    return list
end
-- The next saved profile for a role (none, then each in name order); a name no longer saved counts as none.
function B.cycle(key,step)
    local d=W.hub.draft
    local _,names=F.library.readAll()
    local list={""}
    for _,name in ipairs(names or {}) do list[#list+1]=name end
    local at=1
    for i,name in ipairs(list) do if name==d.values[key] then at=i end end
    S.edit(d,key,list[(at-1+(step or 1))%#list+1])
    drawRoles()
end
function B.toggle()
    local d=W.hub.draft
    S.edit(d,"profileByRole",d.values.profileByRole~=true)
    drawRoles()
end
function B.toggleContent()
    local d=W.hub.draft
    S.edit(d,"profileByContent",d.values.profileByContent~=true)
    drawRoles()
end
function B.order()
    local d=W.hub.draft
    S.next(d,"profileOrder")
    drawRoles()
end
-- Save current as: the applied settings (what /fgui library save saves), under a checked name. A name already saved
-- asks first: the button turns to Overwrite, and the next click replaces it. Typing again asks again.
local function status(text) p.saveStatus:SetText(text or "") end
local function saveCaption()
    p.saveButton.caption:SetText(T(B.overwrite and "Overwrite" or "Save"))
    p.deleteButton.caption:SetText(T(B.deleting and "Confirm delete" or "Delete"))
end
local function typed()
    local name=(p.saveName:GetText() or ""):match("^%s*(.-)%s*$")
    if F.clean(name,40) then return name end
end
function B.saveAs()
    local name=typed()
    B.deleting=nil
    if not name then
        B.overwrite=nil saveCaption()
        status(T("Use a short name (up to 40 letters) with no special characters.")) return false
    end
    local copies=F.library.readAll()
    if copies and copies[name] and B.overwrite~=name then
        B.overwrite=name saveCaption()
        status(string.format(T("%s is already saved. Click Overwrite to replace it."),name)) return false
    end
    local ok,msg=F.library.save(name,B.overwrite==name)
    B.overwrite=nil saveCaption()
    if not ok then status(T(msg)) return false end
    p.saveName:SetText(name) p.saveName:ClearFocus()
    status(string.format(T("Saved as %s."),name))
    drawRoles()
    return true
end
function B.remove()
    local name=typed()
    B.overwrite=nil
    local copies=F.library.readAll()
    if not name or not copies or not copies[name] then
        B.deleting=nil saveCaption()
        status(name and string.format(T("No saved profile is called %s."),name) or T("Use a short name (up to 40 letters) with no special characters."))
        return false
    end
    if B.deleting~=name then
        B.deleting=name saveCaption()
        status(string.format(T("Delete %s? Click again to confirm."),name)) return false
    end
    B.deleting=nil saveCaption()
    local ok,msg=F.library.remove(name)
    if not ok then status(T(msg)) return false end
    p.saveName:SetText("")
    status(string.format(T("Deleted %s."),name))
    drawRoles()
    return true
end
refresh=function()
    local mode=B.mode
    for i,b in ipairs(p.tabs) do b:highlight(mode==modes[i]) end
    B.sourcePage,B.entries,B.view,B.error,B.skipped,B.control,B.confirm=1,{},nil,nil,nil,nil,nil
    clearRows()
    local overview=mode=="Overview"
    visible(p.overview,overview) visible(p.editor,not overview and mode~="Roles") visible(p.roles,mode=="Roles")
    if overview then summary() return end
    if mode=="Roles" then
        B.links=rolesList()
        B.overwrite,B.deleting=nil,nil saveCaption() status()
        p.note:SetText(T("Only profiles you saved are used. The switch waits for the end of a fight. /fgui undo goes back."))
        drawRoles()
        return
    end
    if mode=="History" then
        local rows=A.history()
        B.control=A.historyReview()
        if not rows then B.error="History unavailable. Existing data preserved." end
        for i,r in ipairs(rows or {}) do B.entries[i]={index=i,rev=r.rev,at=r.at,ref=r} end
    elseif mode=="Legacy" then B.entries,B.error,B.skipped=F.legacy.profiles()
    else B.entries,B.error,B.skipped=A.characters() end
    B.entries=B.entries or {}
    choose(1)
end
local function build()
    p=U.panel(1136,688) B.panel=p
    F.art.heading(p,210,T("Profiles"),"marquee")
    p.tabs={}
    for i,k in ipairs(tabs) do
        local mode=modes[i]
        -- (17.0 in Fantasy Glass UI: profiles by content) a wider last tab for "Roles and content"
        p.tabs[i]=U.button(p,246+(i-1)*110,16,i<5 and 104 or 150,44,T(k),function() B.mode=mode refresh() end)
    end
    p.refresh=U.button(p,842,16,127,44,T("Refresh"),refresh)
    p.back=U.button(p,978,16,134,44,T("Back"),function() W.back("Home") end)
    p.overview=U.box(p,24,91,1088,490)
    local o=p.overview o.panel=p
    p.info={}
    for i,title in ipairs({"Character","Recovery","Optional packs"}) do
        local x=(i-1)*366
        U.rect(o,x,0,356,416,{.014,.025,.05,.74})
        U.label(o,x+18,4,322,57,T(title),"banner",amber)
        U.rect(o,x+18,63,320,1,{.24,.37,.51})
    end
    for i=1,14 do
        local x,y=math.floor((i-1)/5)*366+18,72+((i-1)%5)*67
        p.info[i]={name=U.label(o,x,y,315,24,"","lead",muted),value=U.label(o,x,y+23,315,33,"","subhead")}
    end
    for i,item in ipairs({{"Upgrade review",F.handoff},{"Recovery points",F.recoveryView},{"Session review",F.preflight}}) do
        local view=item[2]
        U.button(o,(i-1)*366,432,356,51,T(item[1]),function() W.open(W.hub,view) end)
    end
    p.editor=U.box(p,24,82,1088,510)
    local e=p.editor e.panel=p
    p.sourceTitle=U.label(e,0,0,320,46,"","subhead",amber)
    p.sources={}
    for i=1,6 do
        local b=U.button(e,0,53+(i-1)*65,318,60,"",function(self) choose(self.index) end)
        b.name=U.label(b,15,3,286,29,"","entry")
        b.info=U.label(b,15,30,286,25,"","label",muted)
        p.sources[i]=b
    end
    p.nextSource=U.button(e,0,453,318,47,"",function()
        B.sourcePage=B.sourcePage%math.ceil(#B.entries/6)+1 choose((B.sourcePage-1)*6+1)
    end)
    p.toggle=U.button(e,0,389,318,47,"",function() manage(B.control.on and "pause" or "enable") end)
    p.clear=U.button(e,0,453,318,47,"",function() manage("clear") end)
    p.filter=U.button(e,347,0,244,45,"",function() B.group=B.group%#filters+1 B.page=1 draw() end)
    p.all=U.button(e,602,0,210,45,"",setGroup)
    p.selected=U.label(e,821,0,262,45,"","entry",amber,"RIGHT")
    U.label(e,395,52,260,53,T("Setting"),"copy",muted)
    U.label(e,664,52,196,53,T("Current draft"),"copy",muted)
    U.label(e,869,52,212,53,T("Proposed"),"copy",amber)
    p.rows={}
    for i=1,6 do
        local b=U.button(e,347,104+(i-1)*56,741,51,"",selectRow)
        b.sign=U.label(b,6,0,34,51,"","banner",amber,"CENTER")
        b.name=U.label(b,48,0,260,51,"","copy")
        b.before=U.label(b,317,0,192,51,"","copy",muted)
        b.after=U.label(b,522,0,208,51,"","copy")
        p.rows[i]=b
    end
    p.message=U.label(e,385,157,660,163,"","subhead",muted,"CENTER")
    p.next=U.button(e,347,453,214,47,"",function() B.page=B.page%math.ceil(#B.filtered/6)+1 draw() end)
    p.review=U.button(e,828,453,260,47,T("Review changes"),stage)
    -- (17.0 in Fantasy Glass UI: role profiles) the Roles tab
    p.roles=U.box(p,24,82,1088,510)
    local rb=p.roles rb.panel=p
    p.roleToggle=U.button(rb,0,0,356,50,"",function() B.toggle() end)
    p.roleToggle.helpText=T("Off by default. On: when your role or spec changes, its linked profile goes on, out of combat.")
    -- (17.0 in Fantasy Glass UI: profiles by content) the content switch, the order, a third column and Save current as
    p.contentToggle=U.button(rb,366,0,356,50,"",function() B.toggleContent() end)
    p.contentToggle.helpText=T("Off by default. On: entering a dungeon, raid, arena, battleground or the open world puts its linked profile on, out of combat.")
    p.order=U.button(rb,732,0,356,50,"",function() B.order() end)
    p.order.helpText=T("Which link wins when both are on. Content first: content, then spec, then role. Role first: spec, then role, then content.")
    p.roleRows={}
    local rowOf={0,0,0}
    for i,slot in ipairs(slots) do
        local c=slot.column
        rowOf[c]=rowOf[c]+1
        local b=U.button(rb,(c-1)*366,60+(rowOf[c]-1)*54,356,48,"",function(self,mouse)
            if self.key then B.cycle(self.key,mouse=="RightButton" and -1 or 1) end
        end)
        b.name=U.label(b,14,0,160,48,"","copy")
        b.value=U.label(b,176,0,166,48,"","copy",amber,"RIGHT")
        p.roleRows[i]=b
    end
    U.label(rb,0,336,356,30,T("Save current as"),"copy",amber)
    U.rect(rb,0,370,356,46,{.012,.025,.044})
    p.saveName=U.box(rb,12,370,336,46,"EditBox")
    p.saveName:SetFontObject(GameFontHighlight) p.saveName:SetAutoFocus(false)
    p.saveName:SetMaxLetters(60)
    p.saveName:SetScript("OnEnterPressed",function() B.saveAs() end)
    p.saveName:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    p.saveName:SetScript("OnTextChanged",function(_,user)
        if user and (B.overwrite or B.deleting) then B.overwrite,B.deleting=nil,nil saveCaption() status() end
    end)
    p.saveButton=U.button(rb,366,370,170,46,T("Save"),function() B.saveAs() end)
    p.saveButton.helpText=T("Saves your applied settings (not the unapplied draft) as a profile you can link. Out of combat only.")
    p.deleteButton=U.button(rb,546,370,176,46,T("Delete"),function() B.remove() end)
    p.deleteButton.helpText=T("Deletes the saved profile named in the box. A link to it then changes nothing.")
    p.saveStatus=U.label(rb,732,336,356,80,"","lead",muted)
    p.savedList=U.label(rb,0,420,800,30,"","label",muted)
    p.roleNote=U.label(rb,0,450,800,56,"","lead",muted)
    p.roleReview=U.button(rb,828,453,260,47,T("Review changes"),function() W.back("Review") end)
    p.note=U.label(p,25,597,1085,72,"","copy",muted)
end
function B.open(hub,mode)
    if not p then build() end
    B.mode=mode or "Overview"
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    refresh()
end
function B.release()
    clearRows()
    for _,b in ipairs(p.info) do b.value:SetText("") end
    B.entries,B.view,B.control,B.filtered,B.error,B.confirm=nil,nil,nil,nil,nil,nil
    p.note:SetText("")
end
