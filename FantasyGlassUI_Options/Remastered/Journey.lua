local F=_G.FantasyGlassUI17
if not F then return end
local U,W,R,T,J,M=F.ui,F.workspace,F.runtime,F.T,F.journal,F.travel
local V={tab="Places"}
F.journey=V
local p,draw,owner
local muted={.73,.84,.94}
local function clearInput()
    p.input:ClearFocus()
    p.input:SetText("")
    V.copy=nil
end
local function rows()
    return V.tab=="Places" and V.draft.j.places or V.draft.j.steps
end
local function tab(name)
    clearInput()
    V.tab,V.reveal,V.confirm=name,false,false
    U.unfocus(p)
    draw()
end
local function choose(i)
    V.selected[V.tab]=i
    V.confirm=false
    clearInput()
    draw()
end
local function disarm()
    if V.confirm then
        V.confirm=false
        p.save.caption:SetText(T("Save journal"))
    end
end
local function edit(op)
    disarm()
    if op=="rename" and p.input:GetText()=="" then
        local value=rows()[V.selected[V.tab]]
        if value then
            p.input:SetText(V.tab=="Places" and value.label or value)
            p.input:SetFocus()
            p.input:HighlightText()
            p.note:SetText("Edit the selected text, then choose the same button again.")
            return
        end
    end
    local id,msg=M.edit(V.draft,V.tab,V.selected[V.tab],op,p.input:GetText())
    if id then choose(id) end
    if msg then p.note:SetText(msg) end
end
local function prepare(kind)
    clearInput()
    if not M.current(V.draft) then p.note:SetText("Journal changed. Reopen the editor.") return end
    local j=V.draft.j
    local place=j.places[V.selected.Places] or j.pin
    local text,scope
    if kind=="location" and place then
        text=(V.reveal and place.label.."   /   " or "")..M.coordinates(place)
        scope=V.reveal and "Coordinates and label" or "Coordinates only"
    elseif kind=="step" then
        text,scope=j.steps[V.selected.Guide],"One step, including any personal text"
    elseif kind=="guide" then
        text,scope=M.export(j),"All "..#j.steps.." steps, including personal text"
    end
    if not text then p.note:SetText("No entry available. Choose one on the relevant tab.") return end
    V.copy=true
    p.input:SetText(text)
    p.input:SetFocus()
    p.input:HighlightText()
    p.note:SetText(scope..". Ctrl+C copies locally. Nothing is sent.")
end
local function save()
    if not V.draft.dirty then p.note:SetText("No changes to save.") return end
    if not V.confirm then
        V.confirm=true
        p.save.caption:SetText(T("Confirm save"))
        p.note:SetText("Save "..#V.draft.j.places.." places and "..#V.draft.j.steps.." steps? The selected pin and guide progress are included.")
        return
    end
    V.confirm=false
    local ok,why=M.commit(V.draft)
    if ok then V.draft=M.new() clearInput() end
    draw()
    p.note:SetText(why)
end
local function setButton(b,text,action)
    b.caption:SetText(T(text))
    b.action=action
    b:Show()
end
local function displayList()
    local list=rows()
    local places=V.tab=="Places"
    local index=math.max(1,math.min(#list,V.selected[V.tab]))
    V.selected[V.tab]=index
    local offset=math.floor((index-1)/5)*5
    for i,b in ipairs(p.rows) do
        local k=i+offset
        local value=list[k]
        b.id=k
        if value then
            b.num:SetText(string.format("%02d",k))
            b.label:SetText(places and value.label or value)
            local sub=places and (value.source.."   /   "..M.coordinates(value)) or V.draft.j.origins[k]
            if not places and V.draft.j.index==k then sub=T("Current step").."   /   "..sub end
            b.detail:SetText(sub)
            b:highlight(k==index)
            b:Show()
        else b:Hide() end
    end
    p.empty:SetText(#list==0 and (places and "Save your position or enter coordinates below." or "Write a step below or paste a guide code.") or "")
    p.pager:SetText((#list==0 and 0 or index).." / "..#list)
    local v=list[index]
    if places then p.selected:SetText(v and M.area(v.map) or T("Destinations"))
    elseif v and index~=V.draft.j.index then p.selected:SetText(index.."/"..#list.."   "..v)
    else p.selected:SetText(J.step(V.draft.j)) end
    p.description:SetText(places and (v and F.field.direction({pin=v}) or J.pin(V.draft.j)) or J.pin(V.draft.j))
    local btn=p.actions
    setButton(btn[1],places and "Save here" or "Add step",places and "here" or "add")
    setButton(btn[2],places and "Coordinates" or "Import code",places and "typed" or "import")
    setButton(btn[3],places and "Use as pin" or "Follow step","follow")
    setButton(btn[4],places and "Rename" or "Rewrite","rename")
    setButton(btn[5],"Up","up")
    setButton(btn[6],"Down","down")
    setButton(btn[7],"Remove","remove")
    setButton(btn[8],places and "Add to guide" or "Finish guide",places and "step" or "finish")
    if places then p.pin:Show() else p.pin:Hide() end
    p.hint:SetText(places and "Type a label to save here, or enter map ID, X, Y and label. Example 84 12.5 50 East Gate"
        or "Enter one step of up to 100 bytes, or paste an FG17J1 code to append a guide to the draft.")
end
draw=function()
    local review=V.tab=="Share"
    for name,b in pairs(p.tabs) do b:highlight(name==V.tab) end
    for _,a in ipairs(p.actions) do a:Hide() end
    for _,b in ipairs(p.rows) do b:Hide() end
    p.share:Hide()
    p.pin:Hide()
    p.save.caption:SetText(T("Save journal"))
    p.note:SetText(V.draft.dirty and "Unsaved journal changes. Saving is separate from Hub settings." or "Private to this character. Cancel discards the draft.")
    if not review then
        p.previous:Show() p.next:Show()
        displayList()
        return
    end
    p.previous:Hide() p.next:Hide()
    p.pager:SetText("")
    p.empty:SetText("")
    p.share:Show()
    local j=V.draft.j
    local place=j.places[V.selected.Places] or j.pin
    local group=M.group()
    p.selected:SetText(group=="Local" and "Private copy" or "Local copy   /   "..group)
    p.description:SetText("No chat destination selected. Check the recipient in game.")
    p.share.place:SetText(place and (V.reveal and place.label.."   /   " or "")..M.coordinates(place) or "No place or pin selected")
    p.share.step:SetText(j.steps[V.selected.Guide] or "No step selected")
    p.share.scope:SetText(#j.steps..(#j.steps==1 and " step." or " steps.").." The guide code includes every step as written. Review all pages on the Guide tab.")
    setButton(p.actions[1],"Copy location","location")
    setButton(p.actions[2],V.reveal and "Hide label" or "Include label","reveal")
    setButton(p.actions[3],"Copy step","step")
    setButton(p.actions[4],"Copy guide","guide")
    p.hint:SetText("Choose what to copy. No character, holdings or other destinations are added. Press Escape to clear.")
    p.note:SetText("Use the game chat to choose a recipient. A group change clears the copy box.")
end
local function build()
    p=U.panel(1104,684)
    V.panel=p
    F.art.heading(p,350,T("Travel journal"),"masthead")
    p.tabs={}
    for i,name in ipairs({"Places","Guide","Share"}) do
        local key=name
        p.tabs[key]=U.button(p,542+(i-1)*182,16,174,44,T(key),function() tab(key) end)
    end
    p.rows={}
    for i=1,5 do
        local row=U.button(p,24,88+(i-1)*73,626,66,"",function(b) choose(b.id) end)
        row.num=U.label(row,10,0,54,66,"","section",nil,"CENTER")
        row.label=U.label(row,74,1,535,40,"","lead")
        row.detail=U.label(row,74,40,535,22,"","small",muted)
        p.rows[i]=row
    end
    p.empty=U.label(p,44,201,582,80,"","entry",muted,"CENTER")
    p.previous=U.button(p,24,456,135,42,T("Previous"),function() choose(math.max(1,V.selected[V.tab]-5)) end)
    p.pager=U.label(p,160,456,122,42,"","copy",nil,"CENTER")
    p.next=U.button(p,284,456,130,42,T("Next"),function() choose(math.min(#rows(),V.selected[V.tab]+5)) end)
    p.pin=U.button(p,424,456,226,42,T("Save current pin"),function() edit("pin") end)
    U.rect(p,670,88,410,408,{.014,.028,.052},"BORDER")
    p.selected=U.label(p,686,99,378,72,"","entry")
    p.description=U.label(p,686,172,378,67,"","lead",muted)
    p.actions={}
    for i=1,8 do
        p.actions[i]=U.button(p,686+(i-1)%2*194,247+math.floor((i-1)/2)*60,184,51,"",function(b)
            disarm()
            if b.action=="reveal" then clearInput() V.reveal=not V.reveal draw()
            elseif V.tab=="Share" then prepare(b.action)
            else edit(b.action) end
        end)
    end
    p.share=U.box(p,24,88,626,408)
    for i,info in ipairs({{"Location","place"},{"Current selection","step"},{"Guide code","scope"}}) do
        local y=8+(i-1)*130
        U.label(p.share,16,y,590,36,T(info[1]),"subhead",muted)
        p.share[info[2]]=U.label(p.share,16,y+39,590,75,"","entry")
    end
    p.hint=U.label(p,26,503,1050,33,"","lead",muted)
    U.rect(p,24,540,1056,45,{.012,.021,.042},"BORDER")
    p.input=U.box(p,36,540,1032,45,"EditBox")
    p.input:SetAutoFocus(false)
    p.input:SetMaxLetters(5300)
    p.input:SetFontObject(GameFontHighlight)
    p.input:SetScript("OnTextChanged",function(_,userInput) if userInput then disarm() end end)
    p.input:SetScript("OnEscapePressed",clearInput)
    p.input:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    p.cancel=U.button(p,24,610,128,48,T("Cancel"),function() W.back("Field") end)
    p.undo=U.button(p,162,610,140,48,T("Undo edit"),function()
        V.confirm=false
        local _,msg=M.edit(V.draft,V.tab,1,"undo")
        clearInput()
        draw()
        if msg then p.note:SetText(msg) end
    end)
    p.note=U.label(p,319,594,557,80,"","lead",muted)
    p.save=U.button(p,886,610,194,48,T("Save journal"),save)
end
owner=R.register("TravelJournal",{
    wanted=function() return W.active==V end,
    start=function(o)
        local function invalidate(event)
            V.confirm=false
            if V.tab=="Share" then clearInput() V.reveal=false end
            draw()
            if event=="@journal" then p.note:SetText("The saved journal changed. Reopen to load it.")
            elseif V.tab=="Share" then p.note:SetText("Context changed. Review the destination and copy again.") end
        end
        for _,ev in ipairs({"GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","@journal"}) do R.on(o,ev,invalidate) end
    end,
    stop=function()
        clearInput()
        V.draft,V.confirm,V.reveal=nil,nil,nil
        for _,b in ipairs(p.rows) do b.label:SetText("") b.detail:SetText("") end
        for _,label in ipairs({p.share.place,p.share.step,p.share.scope,p.selected,p.description,p.note}) do label:SetText("") end
    end})
function V.open(hub,section)
    V.draft=M.new()
    if not V.draft then F.say("Journal unavailable. Earlier records preserved.") W.active=nil hub.panel:Show() return end
    if not p then build() end
    F.art.panel(p,F.style.forView(F.settings.effective(hub.draft.values)))
    V.selected={Places=1,Guide=math.min(#V.draft.j.steps,V.draft.j.index)}
    if V.selected.Guide<1 then V.selected.Guide=1 end
    local notice
    if type(section)=="table" then
        local id,why=M.edit(V.draft,"Places",1,"route",section)
        notice=why
        if id then V.selected.Places=id end
        section="Places"
    end
    assert(R.start(owner))
    tab(section or "Places")
    if notice then p.note:SetText(notice) end
end
function V.release() R.stop(owner,"Dormant") end
