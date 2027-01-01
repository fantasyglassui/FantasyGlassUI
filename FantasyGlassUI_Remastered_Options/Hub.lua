local F=_G.FantasyGlassUI17
if not F or F.api~=1 then return end
local U,S,D,T,M,A,W=F.ui,F.settings,F.store,F.T,F.menu,F.art,F.workspace
local Hub={page="Home",index=1}
local p,draw,beginMove
local pages={"Home","Studio","Layout","Comfort","Field","Search","Review"}
local pageNames={Home="Quick settings",Studio="Interface Studio",Review="Review changes"}
local function isPage(name)
    for _,key in ipairs(pages) do if key==name then return true end end
end
local function remember(row)
    if not isPage(Hub.page) then return end
    Hub.origin={page=Hub.page,index=Hub.index,topic=Hub.topic,query=Hub.query,row=row or Hub.lastRow}
end
function Hub.returnTo()
    local state=Hub.origin
    if not state then Hub.open("Home") return end
    Hub.open(state.page,nil,state.query)
    Hub.topic,Hub.index=state.topic or 1,state.index
    draw()
    local row=state.row and p.rows[state.row]
    if row and row:IsVisible() then
        p.focused=row
        row.marker:SetWidth(F.current.focusRing=="Strong" and 10 or 4)
        row.marker:Show()
    end
end
local function go(page)
    U.unfocus(p)
    p.input:ClearFocus()
    Hub.page,Hub.index,Hub.topic=page,1,1
    Hub.lastRow,Hub.confirm,Hub.missing=nil,nil,nil
    draw()
end
local function discard()
    Hub.draft=S.begin()
    Hub.query,Hub.reviewed,Hub.origin="",false,nil
    go("Home")
end
local function result(ok,msg)
    if ok then discard() end
    p.feedback:SetText(msg or "")
end
local function confirm(key,action)
    if Hub.confirm==key then Hub.confirm=nil action() return end
    Hub.confirm=key
    p.feedback:SetText(T(key=="undo" and "Press again to undo the last save." or "Press again to discard all changes."))
end
local function activate(def,mouse)
    Hub.confirm=nil
    if def.retail and not F.client.retail() then return end      -- (17.0 retail: a retail-only setting, on Forever)
    if def.kind then
        local msg=F.search.activate(def,Hub.draft)
        if msg then
            p.feedback:SetText(msg)
            if def.kind=="view" and p:IsShown() then
                Hub.missing=true
                p.install:Show()
            end
        end
        if def.kind~="view" then go("Review") end
        return
    end
    if def.id=="auraList" then W.open(Hub,F.auraWatch) return end
    if def.link then W.open(Hub,F.profileDesk,"Roles") return end   -- (17.0 in Fantasy Glass UI: role profiles) a role's linked profile
    if def.id=="watchSpells" then W.open(Hub,F.castWatch) return end
    if def.id=="starPattern" then W.open(Hub,F.starEditor) return end
    if def.id=="auraPin" then W.open(Hub,F.auraStudio) return end
    if def.id=="item" then
        if Hub.page~="Field" then go("Field") p.input:SetFocus() p.input:HighlightText() return end
        local n=tonumber(p.input:GetText())
        if not S.edit(Hub.draft,"item",n) then p.feedback:SetText(T("Enter an item ID above, or 0 to clear.")) return end
    else
        S.next(Hub.draft,def.id,mouse=="RightButton" and -1 or 1)
    end
    Hub.reviewed=false
    draw()
end
local home={"design","experience","hud","font","menuDensity"}
local function rowSet()
    local items={}
    if Hub.page=="Home" then
        for _,key in ipairs(home) do items[#items+1]=S.fields[key] end
        return items
    end
    local q=F.search.fold(Hub.query or "")
    for _,d in ipairs(S.ordered) do
        local key=d.id
        local changed=Hub.draft.base[key]~=Hub.draft.values[key]
        if (Hub.page=="Review" and changed)
            or (Hub.page=="Search" and F.search.matches(q,d.label.." "..T(d.label).." "..key.." "..d.group.." "..T(d.group)))
            or (Hub.page==d.group and (Hub.topic==1 or Hub.topic==M.category[key])) then items[#items+1]=d end
    end
    if Hub.page=="Search" then
        F.search.more(items,q)
        -- An exact destination title outranks a partial field match.
        -- Keep slash-command and saved preset ordering unchanged.
        local term=q:match("^%s*(.-)%s*$")
        if term~="" and term:sub(1,1)~="/" then
            for i,entry in ipairs(items) do
                if entry.kind=="view" and (F.search.fold(T(entry.label))==term or F.search.fold(entry.label)==term) then
                    if i>1 then table.insert(items,1,table.remove(items,i)) end
                    break
                end
            end
        end
    end
    return items
end
local function visible(b,show)
    if show then b:Show() else b:Hide() end
end
local function ink(label,colour)
    label:SetTextColor(unpack(colour))
end
local Z=F.finishUI
local function showPreview(v,s)
    A.panel(p,s)
    local trim=Z.mix(s.title,{1,.91,.73},.32)
    local dark=Z.mix(s.bg,{.008,.016,.04},.55)
    local pale=s.clean and s.title or Z.mix(s.light,{1,1,1},.72)
    U.paint(p.left,dark,.8)
    U.paint(p.header,dark,.72)
    U.paint(p.split,trim,.19)
    U.paint(p.divider,trim,.27)
    U.paint(p.upper,trim,.24)
    U.paint(p.footer,dark,.92)
    U.paint(p.actionBand,s.button,.41)
    U.paint(p.actionLine,trim,.24)
    for _,line in ipairs(p.actionSeparators) do U.paint(line,trim,.20) end
    U.paint(p.sceneBase,s.bg)
    local decorated=A.layer(p,"menuScene",Z.scenery(s),862,103,384,492,1,"BORDER")
    -- With the scenery hidden, use the preview for a readable draft summary.
    W.move(p.previewLabel,p,881,decorated and 360 or 118)
    W.move(p.family,p,880,decorated and 384 or 143)
    W.move(p.sample,p,878,decorated and 437 or 197)
    for _,row in ipairs(p.readings) do
        visible(row.label,not decorated)
        visible(row.value,not decorated)
        visible(row.rule,not decorated)
        if not decorated then
            local value=S.display(row.key,v[row.key])
            row.value:SetText(type(v[row.key])=="string" and T(value) or value)
            ink(row.label,s.light)
            ink(row.value,pale)
            U.paint(row.rule,trim,.23)
        end
    end
    if decorated then
        Z.skin(p.fade,"Shade",dark,1)
        p.fade:Show()
    else p.fade:Hide() end
    Z.tint(p.sceneRim,trim,decorated and .74 or .26)
    local ornament=A.layer(p,"headerTrim",decorated and s.filigree,340,57,590,36,.92,"ARTWORK")
    if ornament then ornament:SetVertexColor(1,1,1) end
    local cap=A.layer(p,"headerSeal",decorated and s.starcut.."seal",29,9,66,66,1,"ARTWORK")
    W.move(p.brand,p,cap and 105 or 36,10)
    W.move(p.edition,p,cap and 108 or 38,45)
    A.font(p.brand,29,s,true) ink(p.brand,pale)
    ink(p.edition,trim)
    A.title(p.pageTitle,30,s)
    ink(p.pageTitle,pale)
    p.family:SetText(T(v.design))
    p.previewLabel:SetText(T(s.family).."    /    "..T("Preview"))
    A.title(p.family,28,s) ink(p.family,pale)
    -- A restrained palette line connects the illustration and the sample.
    for i,c in ipairs({s.accent,s.secondary,s.light}) do
        local t=p.palette[i]
        visible(t,decorated)
        if decorated then U.paint(t,c,.91) end
    end
    visible(p.sampleLine,decorated)
    if decorated then U.paint(p.sampleLine,trim,.26) end
    ink(p.previewLabel,s.light)
    W.move(p.previewSide,p,1104,decorated and 352 or 110)
    p.previewSide.caption:SetText(T(Hub.target and "Target" or "Player"))
    p.previewSide.helpText=T("Preview").."  /  "..T(Hub.target and "Player" or "Target")
    F.units.format(p.sample,v,352,96,Hub.target==true,false)
    local percent=Hub.target and 42 or 78
    F.units.draw(p.sample,{name="Mira",hp=percent/100,value=percent*100,maximum=10000,power=.64,class="MAGE",incoming=.11})
    local fit,err=F.layout.plan(v,UIParent:GetWidth(),UIParent:GetHeight(),v.party and 4 or 0)
    local size=fit and (fit.w.." × "..fit.h.."\n"..T(v.layout)) or err
    p.caption:SetText(decorated and T(v.quality).."  ·  "..T(v.motion).."  ·  "..v.font.."%" or T("Layout"))
    p.summary:SetText(size)
    local pending=#S.changed(Hub.draft)
    p.badge:SetText(tostring(pending))
    ink(p.badge,s.activeInk)
    visible(p.badge,pending>0)
    visible(p.badgeWell,pending>0)
    U.paint(p.badgeWell,s.accent,.18)
    for name,b in pairs(p.tabs) do
        local active=name==Hub.page
        b:highlight(active)
        visible(b.highlightBar,active)
        visible(b.pointer,active and (name~='Review' or pending==0))
        U.paint(b.highlightBar,s.accent)
        b.stripe:Hide()
        local colour=active and s.activeInk or s.light
        b.icon:SetVertexColor(unpack(colour))
        b.pointer:SetVertexColor(unpack(s.accent))
        ink(b.caption,active and pale or s.light)
        A.font(b.caption,math.max(17,s.controlSize),s,false)
    end
    ink(p.account,pale)
    ink(p.profile,s.light)
    ink(p.kicker,trim)
    ink(p.shortcutsTitle,trim)
    ink(p.caption,s.light)
    ink(p.summary,s.light)
    ink(p.info,s.muted)
    ink(p.help,s.muted)
    ink(p.pager,s.light)
    p.apply.symbol:SetVertexColor(unpack(s.clean and pale or {.05,.08,.15}))
    p.close.symbol:SetVertexColor(unpack(pale))
end
local function restore(def)
    local d=Hub.draft
    if not def or not def.id then return end
    local k=def.id
    local original=d.values[k]
    d.values[k]=d.base[k]
    if k=="experience" or S.experienceFields[k] then
        local matches=true
        for name in pairs(S.experienceFields) do
            if d.values[name]~=d.base[name] then matches=false break end
        end
        if matches then d.values.experience=d.base.experience
        elseif k=="experience" then
            if Hub.confirm~="experience" then
                d.values.experience=original
                Hub.confirm="experience"
                p.feedback:SetText(T("Press again to restore all experience settings."))
                return
            end
            for name in pairs(S.experienceFields) do d.values[name]=d.base[name] end
        else d.values.experience="Custom" end
    end
    draw()
end
local function slider(self)
    local b=self.row
    local def=b.definition
    if not def or not def.choices or Hub.page=="Review" or F.client.locked() then return end
    local x=F.client.number(GetCursorPosition)
    local scale=F.client.number(self.GetEffectiveScale,self)
    local left=F.client.number(self.GetLeft,self)
    if not x or not left or not scale or scale<=0 then return end
    local t=math.max(0,math.min(1,(x/scale-left-4)/(self:GetWidth()-8)))
    local n=math.floor(t*(#def.choices-1)+.5)+1
    if Hub.draft.values[def.id]==def.choices[n] then return end
    S.edit(Hub.draft,def.id,def.choices[n])
    draw()
end
local descriptions={design="Colours and materials",
    experience="Choose your feature preset",
    hud="Player and target frames",
    font="Reading scale",
    menuDensity="Space between settings",
    quality="Detail and visual effects",
    motion="Transitions and feedback",
    portraits="Faces in unit frames",
    portraitSize="Size of the portrait frame"}
local function sourceOf(d,def)
    local link=Hub.link
    if link and link.linked then
        local shared=link.groups[link.linked][def.id]
        if shared~=nil then
            local own=link.own[def.id]
            if d.values[def.id]~=d.base[def.id] then own=d.values[def.id]~=shared end
            return own and T("Personal override") or T("Inherited")
        end
    end
    if descriptions[def.id] and Hub.page~="Search" and Hub.page~="Review" then return T(descriptions[def.id]) end
    local topics=M.topics[def.group]
    return T(topics and topics[M.category[def.id]] or def.group)
end
-- Choices replace the middle list, so keyboard navigation cannot land on
-- a control underneath the picker. A dismissal makes no change to the draft.
local function closePicker()
    U.unfocus(p)
    Hub.picker=nil
    p.pick:Hide()
end
local function showPicker()
    local state,box=Hub.picker,p.pick
    if not state then return end
    local s=F.style.forView(S.effective(Hub.draft.values))
    local choices=state.choices
    local pages=math.ceil(#choices/6)
    state.page=math.min(pages,math.max(1,state.page))
    box.title:SetText(T(state.def and state.def.label or "Topics"))
    ink(box.title,s.title)
    for i,b in ipairs(box.list) do
        local n=(state.page-1)*6+i
        local value=choices[n]
        b.position=n
        visible(b,value~=nil)
        if value~=nil then
            local active=state.active==n
            b:highlight(active)
            local label=state.def and S.display(state.def.id,value) or value
            local design=state.def and state.def.id=="design" and F.style.designs[value]
            b.name:SetText(T(label))
            b.helpText=T(label)
            b.note:SetText(design and T(design[1]) or "")
            ink(b.name,active and s.activeInk or {1,1,1})
            ink(b.note,s.light)
            visible(b.swatch,design and not s.clean)
            visible(b.selectedText,active)
            if design then W.move(b.swatch,b,17,20) b.swatch:SetSize(20,20) U.paint(b.swatch,design[2]) end
            local art=design and s.starcut and not s.solid and not s.clean
            local tiny=A.layer(b,"thumb",art and Z.root.."Realms",6,4,68,51,1,"BORDER")
            if tiny then
                Z.thumbnail(tiny,value,design[1])
                W.move(b.swatch,b,74,4)
                b.swatch:SetSize(4,51)
            end
            W.move(b.name,b,tiny and 90 or design and 50 or 18,0)
            A.font(b.name,math.min(20,math.max(16,s.size)),s,false)
        end
    end
    box.page:SetText(state.page.."   /   "..pages)
    box.prev:available(state.page>1,T("First page"))
    box.next:available(state.page<pages,T("Last page"))
    box:Show()
    if state.trigger then
        local slot=(state.active or 1)-(state.page-1)*6
        U.focus(p,box.list[slot] or box.list[1])
    end
end
local function dismissPicker()
    local state=Hub.picker
    draw()
    if state and state.trigger and (not state.def or state.trigger.ownerRow.definition==state.def) then
        U.focus(p,state.trigger)
    end
end
local function startPicker(def,source)
    local list=def and def.choices or M.topics[Hub.page]
    if not list then return end
    local trigger=p.focused==source and source or nil
    U.unfocus(p)
    p.input:ClearFocus()
    Hub.confirm=nil
    local active=Hub.topic
    if def then
        active=nil
        for i,value in ipairs(list) do if value==Hub.draft.values[def.id] then active=i break end end
    end
    Hub.picker={def=def,trigger=trigger,choices=list,active=active,page=math.ceil((active or 1)/6)}
    for _,b in ipairs(p.rows) do b:Hide() end
    for _,b in ipairs({p.topic,p.prev,p.next,p.entry,p.help,p.empty,p.emptyAction,p.range,p.pager,p.pageTitle}) do b:Hide() end
    showPicker()
end
local function pick(button)
    local state=Hub.picker
    if not state or state.choices[button.position]==nil then return end
    if state.def then
        S.edit(Hub.draft,state.def.id,state.choices[button.position])
        Hub.reviewed=false
    else
        Hub.topic,Hub.index,Hub.lastRow=button.position,1,nil
    end
    dismissPicker()
end
local function buildPicker()
    local box=U.box(p,258,97,571,500)
    box.panel=p
    p.pick=box
    box.title=U.label(box,0,0,363,56,"",26)
    box.cancel=U.button(box,437,5,134,44,T("Back"),dismissPicker)
    box.list={}
    for i=1,6 do
        local b=U.button(box,0,62+(i-1)*65,571,59,"",pick)
        b.uiKind="choice"
        b.name=U.label(b,18,0,250,59,"",17)
        b.note=U.label(b,333,0,112,59,"",15)
        b.swatch=U.rect(b,17,20,20,20,{1,1,1},"ARTWORK")
        b.selectedText=U.label(b,449,0,112,59,T("Selected"),14,nil,"RIGHT")
        box.list[i]=b
    end
    box.prev=U.button(box,0,458,129,40,T("Previous"),function()
        if Hub.picker then Hub.picker.page=Hub.picker.page-1 showPicker() end
    end)
    box.page=U.label(box,174,458,222,40,"",16,nil,"CENTER")
    box.next=U.button(box,442,458,129,40,T("Next"),function()
        if Hub.picker then Hub.picker.page=Hub.picker.page+1 showPicker() end
    end)
    box.prev.uiKind,box.next.uiKind="pager","pager"
    box:Hide()
end
local function fill(b,def,s,top,height)
    local review=Hub.page=="Review"
    b.definition=def
    if not def then b:Hide() return end
    W.move(b,p,258,top)
    b:Show()
    if not def.choices or type(def.default)~="number" then b.track:SetScript("OnUpdate",nil) end
    local pad=math.floor((height-56)/2)
    b:SetHeight(height)
    b.surface:SetHeight(height)
    W.move(b.rule,b,0,height-1)
    U.paint(b.rule,s.light,.14)
    b.marker:SetHeight(height-2)
    W.move(b.stripe,b,0,height-2)
    if b.interaction then b.interaction:SetHeight(height) end
    if b.uiOutline then
        W.move(b.uiOutline[2],b,0,height-1)
        b.uiOutline[3]:SetHeight(height) b.uiOutline[4]:SetHeight(height)
    end
    local choice=def.id and def.choices and not review
    local retailOnly=def.retail and not F.client.retail()           -- (17.0 retail: no switch on Forever, only why)
    if retailOnly then choice=false end
    local toggle=choice and type(def.default)=="boolean"
    local number=choice and type(def.default)=="number"
    local step=choice and not toggle
    local key=def.id
    local d=Hub.draft
    local changed=key and d.base[key]~=d.values[key]
    b:highlight(changed)
    local size=math.max(18,math.min(21,s.size))
    local title=def.kind and (def.kind~="choice" and def.kind~="view") and def.label or T(def.label)
    b.title:SetText(title)
    local subtitle=def.kind and (def.kind=="view" and "/fgui "..def.value[2]..(def.value[3]~="" and " "..def.value[3] or "") or T("Preview")) or sourceOf(d,def)
    b.sub:SetText(subtitle)
    local function display(v)
        local label=S.display(key,v)
        if def.choices and type(v)=="string" then return T(label) end
        return label
    end
    local value=def.kind and def.description or display(d.values[key])
    if retailOnly then value=T("Retail only") end
    if review then
        value=display(d.base[key]).."  >  "..value
        if key=="auraList" and changed then
            local before,after=S.spellList(d.base[key]),S.spellList(d.values[key])
            local i=1
            while before[i] and before[i]==after[i] do i=i+1 end
            value="#"..i.."     "..(before[i] or "—").."   >   "..(after[i] or "—")
        end
    end
    local wide=def.kind or not step and not review
    local length=wide and 341 or 286
    b.title:SetSize(length,28) b.sub:SetWidth(length)
    W.move(b.title,b,10,pad+3) W.move(b.sub,b,10,pad+31)
    b.value:SetText(value)
    W.move(b.value,b,step and 358 or review and 221 or 359,pad+(number and -2 or 7))
    b.value:SetWidth(step and 154 or review and 235 or toggle and 135 or 200)
    b.value:SetJustifyH(step and "CENTER" or "RIGHT")
    if review then b.title:SetWidth(210) end
    A.font(b.title,size,s,false)
    if U.clipped(b.title) then
        -- Reclaim both lines for a long localised label. Focus still exposes its full value.
        b.sub:Hide()
        W.move(b.title,b,16,pad+1)
        b.title:SetHeight(54)
    else b.sub:Show() end
    A.font(b.sub,math.max(15,s.controlSize),s,false)
    local topics=M.topics[Hub.page]
    local repeated=subtitle==title or topics and Hub.topic>1 and subtitle==T(topics[Hub.topic])
    if b.sub:IsShown() and (repeated or U.clipped(b.sub)) then
        b.sub:Hide()
        W.move(b.title,b,10,pad+14)
    end
    A.font(b.value,review and 15 or math.min(18,size),s,false)
    ink(b.title,{1,1,1}) ink(b.value,s.activeInk) ink(b.sub,changed and s.activeInk or s.muted)
    visible(b.value,not step or number)
    b.helpText=title.."   /   "..value
    visible(b.prev,step) visible(b.next,step) visible(b.switch,toggle) visible(b.track,number)
    visible(b.restore,review)
    visible(b.choice,step and not number)
    if step and not number then
        W.move(b.choice,b,345,pad+7)
        b.choice.caption:SetText(value)
        A.font(b.choice.caption,math.max(16,s.controlSize),s,false)
        ink(b.choice.caption,s.light)
        b.choice.helpText=T("Choose").."   /   "..title
    end
    if step then
        W.move(b.prev,b,304,pad+8) W.move(b.next,b,527,pad+8)
        b.prev.helpText=T("Previous").."   /   "..title
        b.next.helpText=T("Next").."   /   "..title
        b.prev.symbol:SetVertexColor(unpack(s.title)) b.next.symbol:SetVertexColor(unpack(s.title))
    end
    if toggle then
        local on=d.values[key]
        W.move(b.switch,b,506,pad+15)
        W.move(b.knob,b.switch,on and 31 or 3,3)
        if s.clean or s.solid then
            U.paint(b.rail,on and s.title or s.muted) U.paint(b.knob,s.bg)
        else
            Z.skin(b.rail,"Track",on and s.accent or {.38,.47,.61})
            Z.skin(b.knob,"Knob",on and {1,1,1} or {.78,.82,.88})
        end
    end
    if number then
        W.move(b.track,b,358,pad+32)
        local index=1
        for i,item in ipairs(def.choices) do if d.values[key]==item then index=i end end
        local x=math.floor(142*(index-1)/math.max(1,#def.choices-1))
        U.paint(b.track.base,s.muted,.42) U.paint(b.track.fill,s.accent)
        b.track.fill:SetWidth(math.max(1,x))
        W.move(b.track.dot,b.track,x-3,3)
        Z.skin(b.track.dot,"Knob",s.light)
    end
    if review then W.move(b.restore,b,465,pad+8) b.restore.helpText=T("Restore").."   /   "..title end
end
local sets={
    Home={"setup","profiles","overview","gallery","migration","exchange"},
    Studio={"design","looks","components","stars","frames","exchange"},
    Layout={"move","arrange","frames","bars","position","formation"},
    Field={"book","atlas","overview","supplies","projects","ledger"},
    Comfort={"wizard","inspector","reading","performance","setup","ink"},
    Search={"install","profiles","wizard","design","book","trial"},
    Review={"profiles","exchange","design","position","setup","rehearsal"}}
local function shortcuts()
    for _,list in pairs(sets) do for _,key in ipairs(list) do p[key]:Hide() end end
    for i,key in ipairs(sets[Hub.page] or sets.Home) do
        local b=p[key]
        W.move(b,p,244+(i-1)*169,620)
        b:Show()
    end
end
draw=function()
    Hub.confirm=nil
    if Hub.picker then closePicker() end
    p.pageTitle:Show() p.pager:Show() p.prev:Show() p.next:Show()
    local v=S.effective(Hub.draft.values)
    local s=F.style.forView(v)
    local items=rowSet()
    local rows=M.count(v)
    local last=math.max(1,math.ceil(#items/rows))
    Hub.index=math.max(1,math.min(Hub.index,last))
    Hub.last,Hub.count,Hub.capacity=last,#items,rows
    local searching=Hub.page=="Search" or Hub.page=="Field"
    local topics=M.topics[Hub.page]
    p.pageTitle:SetText(T(pageNames[Hub.page] or Hub.page))
    visible(p.topic,topics)
    if topics then
        p.topic.caption:SetText(T(topics[Hub.topic]))
        p.topic:highlight(Hub.topic>1)
    end
    visible(p.entry,searching)
    visible(p.clearQuery,Hub.page=="Search")
    visible(p.range,(Hub.page=="Search" or Hub.page=="Review") and #items>0)
    if #items>0 then
        p.range:SetText(((Hub.index-1)*rows+1).."–"..math.min(#items,Hub.index*rows).."   /   "..#items)
        ink(p.range,s.light)
    end
    U.paint(p.entryLine,s.accent,.68)
    visible(p.help,not searching)
    if searching then
        local text=Hub.page=="Field" and tostring(Hub.draft.values.item) or Hub.query
        if not p.input:HasFocus() then p.input:SetText(text or "") end
        p.submit.caption:SetText(T(Hub.page=="Field" and "Track" or "Search"))
    else
        p.input:ClearFocus()
        p.help:SetText(T(Hub.page=="Review" and "Saved value to draft. Restore a row to undo its edit." or
            Hub.page=="Home" and "Choose a setting or explore a section." or "Use the arrows or click a value to change it."))
    end
    shortcuts()
    showPreview(v,s)
    local gap=2
    local stride=math.floor(356/rows)
    for i,b in ipairs(p.rows) do
        fill(b,i<=rows and items[(Hub.index-1)*rows+i] or nil,s,191+(i-1)*stride,stride-gap)
    end
    p.pager:SetText(Hub.index.."   /   "..last)
    if last==1 then p.prev:Hide() p.next:Hide() p.pager:SetText("") end
    p.prev:available(Hub.index>1,T("First page"))
    p.next:available(Hub.index<last,T("Last page"))
    p.empty:SetText(T(Hub.page=="Review" and "No changes to review." or "No matching settings."))
    visible(p.empty,#items==0)
    visible(p.emptyAction,#items==0 and (Hub.page=="Review" or Hub.page=="Search"))
    p.emptyAction.caption:SetText(T(Hub.page=="Review" and "Studio" or "Clear search"))
    p.kicker:SetText(T("Settings"))
    local changes=#S.changed(Hub.draft)
    local who=Hub.link and Hub.link.linked or T("Personal")
    p.account:SetText(F.character or "")
    p.profile:SetText(who)
    -- (17.0 in Fantasy Glass UI: the add-on's name and real version, no build label)
    p.info:SetText("Fantasy Glass UI   ·   "..F.version.."    /    r"..Hub.draft.revision)
    local review=Hub.page=="Review"
    p.feedback:SetText(changes==0 and T("No pending changes") or changes.."   /   "..T("Pending changes"))
    ink(p.feedback,changes>0 and s.title or s.light)
    p.apply.caption:SetText(T(review and "Apply" or "Review"))
    p.apply:highlight(true)
    p.apply:available(not review or changes>0,T("No pending changes"))
    p.discard:available(changes>0,T("No pending changes"))
    p.undo:available(changes==0 and D.row and D.row.undo~=nil,T("Undo requires a saved change and a clear draft."))
    Hub.reviewed=review
end
local function submit()
    if Hub.page=="Field" then activate(S.fields.item)
    else
        Hub.query=p.input:GetText()
        Hub.index=1
        Hub.lastRow=nil
        draw()
    end
    p.input:ClearFocus()
end
local function rowAction(b,mouse)
    if not b.definition then return end
    Hub.lastRow=b.index
    remember(b.index)
    if Hub.page=="Review" and b.definition.id~="auraList" then return end
    activate(b.definition,mouse)
end
local function buildRow(i)
    local b=U.button(p,258,191,571,70,"",rowAction)
    b.uiKind="setting"
    b.rule=U.rect(b,0,69,571,1,{1,1,1},"BORDER")
    b.index=i
    b.panel=p
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b.title=U.label(b,16,4,228,28,"",16)
    b.sub=U.label(b,16,33,222,22,"",14)
    b.value=U.label(b,280,8,200,42,"",16,nil,"RIGHT")
    b.prev=U.button(b,304,8,40,40,"",function() rowAction(b,"RightButton") end)
    b.next=U.button(b,527,8,40,40,"",function() rowAction(b,"LeftButton") end)
    b.prev.uiKind,b.next.uiKind="step","step"
    Z.icon(b.prev,25,8,8,24) Z.icon(b.next,26,8,8,24)
    b.choice=U.button(b,345,7,181,42,"",function() startPicker(b.definition,b.choice) end)
    b.choice.uiKind="picker"
    b.choice.caption:SetWidth(148)
    b.choice.ownerRow=b
    Z.icon(b.choice,27,148,11,20)
    b.switch=U.box(b,506,15,54,26)
    b.rail=U.rect(b.switch,0,0,54,26,{1,1,1})
    b.knob=U.rect(b.switch,3,3,20,20,{0,0,0},"ARTWORK")
    b.track=U.box(b,306,31,150,20,"Button")
    b.track.row=b
    b.track.base=U.rect(b.track,4,9,142,3,{1,1,1})
    b.track.fill=U.rect(b.track,4,9,12,3,{1,1,1},"BORDER")
    b.track.dot=U.rect(b.track,0,3,14,14,{1,1,1},"ARTWORK")
    -- Drag input is sampled only while the player holds this particular track.
    b.track:SetScript("OnMouseDown",function(self,key)
        if key~="LeftButton" then return end
        local def=self.row.definition
        self:SetScript("OnUpdate",function(track)
            if def~=track.row.definition or not track:IsVisible() or F.client.locked() then track:SetScript("OnUpdate",nil) return end
            F.try("Hub","drag",slider,track)
        end)
    end)
    local function stop(track) track:SetScript("OnUpdate",nil) end
    b.track:SetScript("OnHide",stop)
    b.track:SetScript("OnMouseUp",stop)
    b.track:SetScript("OnClick",function(self) F.try("Hub","slider",slider,self) end)
    b.restore=U.button(b,465,8,102,40,T("Restore"),function() restore(b.definition) end)
    p.rows[i]=b
end
local function jump(key)
    return function()
        remember()
        local msg=F.command(key,"")
        if msg then p.feedback:SetText(msg) end
    end
end
local function build()
    p=U.panel(1280,784)
    Hub.panel=p
    p.hubShell=true
    local light={.71,.84,.94}
    p.header=U.rect(p,6,6,1268,70,{0,0,0},"BACKGROUND")
    p.upper=U.rect(p,6,76,1268,1,light,"BORDER")
    p.brand=U.label(p,105,10,320,42,"Fantasy Glass",29)
    p.edition=U.label(p,108,45,271,21,"R E M A S T E R E D",12,light)
    p.account=U.label(p,603,11,365,32,"",18,light,"RIGHT")
    p.profile=U.label(p,603,41,365,22,"",14,light,"RIGHT")
    p.tools=U.button(p,982,19,190,42,T("Tools"),function() remember() F.desk.open(Hub) end)
    Z.icon(p.tools,28,15,10,22)
    W.move(p.tools.caption,p.tools,42,0)
    p.tools.caption:SetWidth(139)
    p.tools.captionFloor=16
    p.close=U.button(p,1190,16,48,48,"",function()
        if #S.changed(Hub.draft)>0 then confirm("close",Hub.close) else Hub.close() end
    end)
    p.close.helpText=T("Close")
    p.close.uiKind="link"
    Z.icon(p.close,24,10,10,28)
    p.left=U.rect(p,6,77,222,626,{0,0,0},"BACKGROUND")
    p.split=U.rect(p,228,77,1,626,light,"BORDER")
    p.divider=U.rect(p,6,703,1268,1,light,"BORDER")
    p.footer=U.rect(p,6,704,1268,74,{0,0,0},"BACKGROUND")
    p.kicker=U.label(p,39,102,174,30,"",14,light)
    p.tabs={}
    for i,page in ipairs(pages) do
        local b=U.button(p,17,146+(i-1)*58,208,52,T(page),function() go(page) end)
        b.uiKind="rail"
        b.icon=b:CreateTexture(nil,"ARTWORK")
        b.icon:SetSize(25,25)
        W.move(b.icon,b,18,13)
        b.icon:SetTexture(Z.root..page)
        W.move(b.caption,b,61,0)
        b.caption:SetWidth(119)
        b.caption:SetJustifyH("LEFT")
        b.highlightBar=U.rect(b,0,4,3,44,light,"ARTWORK")
        b.pointer=Z.icon(b,26,177,16,20)
        p.tabs[page]=b
    end
    p.badgeWell=U.rect(p.tabs.Review,165,13,34,26,light,"ARTWORK")
    p.badge=U.label(p.tabs.Review,165,13,34,26,"",15,light,"CENTER")
    p.railInstall=U.button(p,20,625,201,52,T("Installation review"),jump("install"))
    p.railInstall.uiKind="link"
    p.railInstall.captionFloor=15
    Z.icon(p.railInstall,30,14,12,26)
    W.move(p.railInstall.caption,p.railInstall,55,0)
    p.railInstall.caption:SetWidth(144)
    p.railInstall.caption:SetJustifyH("LEFT")
    p.pageTitle=U.label(p,258,93,354,52,"",30)
    p.topic=U.button(p,610,101,219,42,"",function(_,mouse)
        local sections=M.topics[Hub.page]
        if not sections then return end
        if mouse~="RightButton" then startPicker(nil,p.topic) return end
        Hub.topic=(Hub.topic-2)%#sections+1
        Hub.index,Hub.lastRow=1,nil
        draw()
    end)
    p.topic:RegisterForClicks("LeftButtonUp","RightButtonUp")
    p.topic.helpText=T("Choose a topic")
    p.topic.captionFloor=16
    p.topic.caption:SetWidth(175)
    Z.icon(p.topic,27,181,10,22)
    p.help=U.label(p,260,143,569,32,"",15,light)
    p.range=U.label(p,618,99,206,40,"",16,light,"RIGHT")
    p.entry=U.box(p,258,145,571,39)
    p.entry.panel=p
    U.rect(p.entry,0,0,428,39,{.009,.019,.037})
    Z.icon(p.entry,19,10,9,21)
    p.entryLine=U.rect(p.entry,0,38,428,1,light,"BORDER")
    p.input=U.box(p.entry,45,0,331,38,"EditBox")
    p.input:SetFontObject(GameFontHighlight)
    p.input:SetAutoFocus(false)
    p.input:SetMaxLetters(80)
    p.input:SetScript("OnEnterPressed",function() F.try("Hub","input",submit) end)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() self:SetText(Hub.page=="Field" and tostring(Hub.draft.values.item) or Hub.query or "") end)
    local function clearSearch()
        if Hub.page~="Search" then return end
        U.unfocus(p)
        p.input:SetText("")
        submit()
        p.input:SetFocus()
    end
    p.clearQuery=U.button(p.entry,383,0,42,38,"",clearSearch)
    p.clearQuery.uiKind="link"
    p.clearQuery.helpText=T("Clear search")
    Z.icon(p.clearQuery,24,11,9,20)
    p.submit=U.button(p.entry,439,0,132,39,T("Search"),submit)
    p.rows={}
    for i=1,6 do buildRow(i) end
    p.empty=U.label(p,250,230,480,100,"",18,light,"CENTER")
    p.prev=U.button(p,258,554,129,41,T("Previous"),function() Hub.index=Hub.index-1 Hub.lastRow=nil draw() end)
    p.next=U.button(p,700,554,129,41,T("Next"),function() Hub.index=Hub.index+1 Hub.lastRow=nil draw() end)
    p.prev.uiKind,p.next.uiKind="pager","pager"
    p.pager=U.label(p,432,554,222,41,"",16,nil,"CENTER")
    p.emptyAction=U.button(p,448,322,182,44,"",function()
        if Hub.page=="Review" then go("Studio") else clearSearch() end
    end)
    buildPicker()
    p.sceneBase=U.rect(p,862,103,384,492,{0,0,0},"BACKGROUND")
    p.fade=U.rect(p,862,103,384,492,{0,0,0},"ARTWORK")
    p.sceneRim=Z.edge(p,861,102,386,494)
    p.palette={}
    for i=1,3 do p.palette[i]=U.rect(p,881+31*(i-1),429,27,3,light,"OVERLAY") end
    p.sampleLine=U.rect(p,881,537,348,1,light,"OVERLAY")
    p.readings={}
    for i,key in ipairs({"quality","motion","font","menuDensity","hud"}) do
        local y=307+45*(i-1)
        p.readings[i]={key=key,
            label=U.label(p,881,y,197,44,T(S.fields[key].label),16,light),
            value=U.label(p,1082,y,147,44,"",16,light,"RIGHT"),
            rule=U.rect(p,881,y+44,348,1,light,"ARTWORK")}
    end
    p.previewSide=U.button(p,1104,352,125,37,"",function()
        Hub.target=not Hub.target
        local values=S.effective(Hub.draft.values)
        showPreview(values,F.style.forView(values))
    end)
    Z.icon(p.previewSide,6,9,9,19)
    W.move(p.previewSide.caption,p.previewSide,30,0)
    p.previewSide.caption:SetWidth(91)
    p.previewLabel=U.label(p,881,360,218,25,"",14,light)
    p.family=U.label(p,880,384,344,43,"",28)
    p.sample=F.units.card(p)
    p.sample.previewMira=true
    W.move(p.sample,p,878,437)
    p.caption=U.label(p,879,544,203,36,"",14,light)
    p.summary=U.label(p,1083,544,146,36,"",14,light,"RIGHT")
    p.actionLine=U.rect(p,229,614,1045,1,light,"ARTWORK")
    p.actionBand=U.rect(p,229,615,1045,88,light,"BACKGROUND")
    p.actionSeparators={}
    for i=1,5 do p.actionSeparators[i]=U.rect(p,243+169*i,633,1,51,light,"BORDER") end
    p.shortcutsTitle=U.label(p,37,583,180,32,T("Shortcuts"),14,light)
    local icons={setup=1,profiles=2,overview=3,gallery=4,migration=5,exchange=6,design=7,looks=8,
        components=9,stars=10,frames=11,bars=12,position=13,formation=14,book=15,atlas=16,
        supplies=17,projects=9,ledger=18,wizard=1,reading=15,inspector=19,performance=21,ink=20,
        install=30,trial=23,rehearsal=22,arrange=12,move=13}
    local function shortcut(key,label,fn)
        local b=U.button(p,242,620,168,75,T(label),fn)
        b.uiKind="link"
        b.captionFloor=16
        W.move(b.caption,b,3,35)
        b.caption:SetSize(162,38)
        Z.icon(b,icons[key],70,5,28)
        p[key]=b
    end
    local commands={
        {"setup","Setup","setup"},{"profiles","Profiles","profiles"},{"overview","Overview","overview"},
        {"gallery","Gallery","gallery"},{"migration","Migration","migrate"},{"exchange","Design exchange","exchange"},
        {"design","Design","design"},{"looks","Gallery","gallery"},{"components","Components","components"},
        {"stars","Constellation","stars"},{"frames","Frames","units"},{"bars","Action bars","bars"},
        {"position","Position","position"},{"formation","Raid formation","formation"},
        {"arrange","Layout Library","layouts"},{"book","Fieldbook","book"},{"atlas","Navigation","atlas"},
        {"supplies","Supplies","supplies"},{"projects","Project board","projects"},{"ledger","Ledger","ledger"},
        {"wizard","Accessibility Setup","wizard"},{"reading","Reading comparison","reading"},
        {"inspector","Inspect","inspector"},{"performance","Performance","performance"},{"ink","Contrast review","ink"},
        {"install","Installation review","install"},{"trial","Client trial","trial"},{"rehearsal","Rehearse","rehearse"}}
    for _,entry in ipairs(commands) do
        shortcut(entry[1],entry[2],jump(entry[3]))
    end
    shortcut("move","Move",function() remember() beginMove() end)
    p.feedback=U.label(p,41,716,700,32,"",16)
    p.info=U.label(p,41,746,700,22,"",14,light)
    p.undo=U.button(p,761,716,110,49,T("Undo"),function()
        if #S.changed(Hub.draft)==0 then confirm("undo",function() result(D.undo()) end) end
    end)
    p.discard=U.button(p,884,716,144,49,T("Discard"),function() confirm("discard",discard) end)
    p.apply=U.button(p,1045,714,195,53,T("Review"),function()
        if Hub.page~="Review" or not Hub.reviewed then go("Review") return end
        if #S.changed(Hub.draft)>0 then result(D.commit(Hub.draft)) end
    end)
    p.apply.uiKind="primary"
    p.apply.captionFloor=18
    p.apply.caption:SetWidth(151)
    Z.icon(p.apply,32,149,14,25)
    p.undo.uiKind="link"
    p.undo.captionFloor=16
    p.discard.uiKind="secondary"
    p.discard.captionFloor=16
    p:SetScript("OnHide",function(self)
        U.unfocus(self)
        F.style.finish(self)
        self.input:ClearFocus()
        for _,row in ipairs(self.rows) do row.track:SetScript("OnUpdate",nil) end
        if Hub.moving or F.rehearsal.active or F.desk.active or F.workspace.active then return end
        Hub.draft=nil
        Hub.query=nil
    end)
end
local function previewPlace()
    local v=S.effective(Hub.draft.values)
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local plan,err=F.layout.plan(v,w,h,v.party and 4 or 0)
    if not plan then return nil,err end
    local ghost=Hub.ghost
    ghost:SetSize(plan.w,plan.h)
    ghost.bg:SetSize(plan.w,plan.h)
    F.layout.place(ghost,UIParent,plan.x,plan.y)
    for i,card in ipairs(ghost.cards) do
        local x,y,width,height=plan.px,plan.py,plan.span,plan.height
        if i==2 then x,y=plan.tx,plan.ty
        elseif i>2 then x,y,height=plan.partyX,plan.partyY+(i-3)*(plan.row+8),plan.row end
        if i<=2 or v.party then
            F.layout.place(card,ghost,x,y)
            F.units.format(card,v,width,height,i==2,i>2,i>2)
            F.units.draw(card,{name=({"Mira","Warden","Tess","Rowan","Lark","Briar"})[i],
                hp=i==2 and .09 or i==3 and .41 or .78,power=.64,threshold=v.low,maximum=1000,value=i==2 and 90 or i==3 and 410 or 780,class=i==1 and "MAGE" or "WARRIOR",
                effect=i==4 and v.debuff~="Off" and v.debuff or nil})
        else card:Hide() end
    end
    Hub.plan=plan
    Hub.mover.readout:SetText("Sample   /   "..v.offsetX.." , "..v.offsetY)
    return true
end
local function finishMove(keep)
    if not keep then
        Hub.draft.values.offsetX=Hub.beforeX
        Hub.draft.values.offsetY=Hub.beforeY
    end
    Hub.ghost:StopMovingOrSizing()
    Hub.ghost:Hide()
    Hub.mover:Hide()
    Hub.moving=false
    Hub.reviewed=false
    p:Show()
    go(keep and "Review" or "Layout")
end
beginMove=function()
    if F.client.locked() then return end
    if not Hub.ghost then
        local ghost=U.box(UIParent,nil,nil,1,1)
        Hub.ghost=ghost
        ghost:Hide()
        ghost:SetFrameStrata("DIALOG")
        ghost:SetMovable(true)
        ghost:EnableMouse(true)
        ghost:RegisterForDrag("LeftButton")
        ghost.bg=U.rect(ghost,0,0,1,1,{.045,.085,.12})
        ghost.cards={}
        for i=1,6 do ghost.cards[i]=F.units.card(ghost) end
        ghost.cards[1].previewMira=true
        ghost:SetScript("OnDragStart",function(self)
            if not F.client.locked() then self:StartMoving() end
        end)
        ghost:SetScript("OnDragStop",function(self)
            self:StopMovingOrSizing()
            if not Hub.moving then return end
            local x=self:GetLeft()-Hub.plan.baseX
            local y=UIParent:GetHeight()-self:GetTop()-Hub.plan.baseY
            local step=math.max(1,Hub.draft.values.snap)
            S.edit(Hub.draft,"offsetX",math.floor(x/step+.5)*step)
            S.edit(Hub.draft,"offsetY",math.floor(y/step+.5)*step)
            previewPlace()
        end)
        local m=U.panel(636,64)
        Hub.mover=m
        m:ClearAllPoints()
        m:SetPoint("TOP",UIParent,"TOP",0,-8)
        m:SetFrameStrata("FULLSCREEN_DIALOG")
        m.readout=U.label(m,12,8,164,48,"",15)
        for i,label in ipairs({"<",">","^","v"}) do
            local key=i<=2 and "offsetX" or "offsetY"
            local step=i%2==0 and 10 or -10
            U.button(m,176+(i-1)*54,10,48,44,label,function()
                local scale=Hub.draft.values.snap
                S.edit(Hub.draft,key,Hub.draft.values[key]+(scale>0 and step/10*scale or step))
                previewPlace()
            end)
        end
        U.button(m,396,10,108,44,T("Discard"),function() finishMove(false) end)
        U.button(m,512,10,110,44,T("Review"),function() finishMove(true) end)
    end
    local ok,err=previewPlace()
    if not ok then p.feedback:SetText(err) return end
    Hub.beforeX,Hub.beforeY=Hub.draft.values.offsetX,Hub.draft.values.offsetY
    Hub.moving=true
    p:Hide()
    U.fit(Hub.mover)
    U.unfocus(Hub.mover)
    Hub.ghost:Show()
    Hub.mover:Show()
end
-- (17.0 retail: Edit Mode) Retail's Edit Mode closing closes this placement (Integration/EditMode.lua): apply
-- when Edit Mode saved its layouts and the draft holds nothing but the placement; otherwise the draft waits in Review.
function Hub.placing() return Hub.moving==true end
function Hub.endMove(apply)
    if not Hub.moving or F.client.locked() then return false end
    finishMove(true)
    local placementOnly=true
    for _,d in ipairs(S.ordered) do
        if Hub.draft.values[d.id]~=Hub.draft.base[d.id] and d.id~="offsetX" and d.id~="offsetY" then placementOnly=false end
    end
    if apply and placementOnly and #S.changed(Hub.draft)>0 then
        result(D.commit(Hub.draft))
        Hub.close()
    end
    return true
end
-- (end 17.0 retail: Edit Mode)
function Hub.open(page,draft,query)
    local boundary=F.client.boundary
    if F.client.locked(boundary) or F.safe then return end
    if not p then build() end
    if F.client.locked(boundary) then return end
    if Hub.moving then return "Review or discard placement first." end
    if draft and Hub.draft and #S.changed(Hub.draft)>0 then return "Review or discard the open draft first." end
    if p:IsShown() and not isPage(page) then remember() end
    F.workspace.close()
    if F.desk.active then F.desk.close() end
    if F.rehearsal.active then F.rehearsal.close() end
    if Hub.draft and Hub.draft.revision~=F.revision and #S.changed(Hub.draft)==0 then Hub.draft=nil end
    Hub.draft=draft or Hub.draft or S.begin()
    Hub.query=page=="Search" and query or Hub.query or ""
    Hub.reviewed=false
    Hub.link=F.collections.currentLink()
    U.fit(p)
    go(page=="Rehearse" and "Studio" or page=="Tools" and "Home" or page)
    if F.client.locked(boundary) or not Hub.draft then Hub.pause() return end
    p:Show()
    F.style.enter(p,F.current)
    if page=="Rehearse" then F.rehearsal.open(Hub) end
    if page=="Journey" then F.workspace.open(Hub,F.journey,query) end
    if page=="Atlas" then F.workspace.open(Hub,F.atlas) end
    if page=="Access" then F.workspace.open(Hub,F.access,query) end
    if page=="Arrange" then F.workspace.open(Hub,F.arrange) end
    if page=="Migration" then F.workspace.open(Hub,F.migration,query) end
    if page=="Frames" then F.workspace.open(Hub,F.frameDesigner,query) end
    if page=="Formation" then F.workspace.open(Hub,F.formation,query) end
    if page=="Timeline" then F.workspace.open(Hub,F.timeline,query) end
    if page=="Comparison" then F.workspace.open(Hub,F.comparison,query) end
    if page=="Recovery" then F.workspace.open(Hub,F.recoveryView,query) end
    if page=="ActionReview" then F.workspace.open(Hub,F.actionView,query) end
    if page=="Market" then F.workspace.open(Hub,F.market,query) end
    if page=="Components" then F.workspace.open(Hub,F.components,query) end
    if page=="Sections" then F.workspace.open(Hub,F.sections,query) end
    if page=="Trends" then F.workspace.open(Hub,F.trends,query) end
    if page=="Auras" then F.workspace.open(Hub,F.auraStudio,query) end
    if page=="Health" then F.workspace.open(Hub,F.healthView,query) end
    if page=="Gear" then F.workspace.open(Hub,F.gearView,query) end
    if page=="Signatures" then F.workspace.open(Hub,F.signatures,query) end
    if page=="Checks" then F.workspace.open(Hub,F.clientChecks,query) end
    if page=="Cooldowns" then F.workspace.open(Hub,F.cooldownView,query) end
    if page=="Compass" then F.workspace.open(Hub,F.compass,query) end
    if page=="Notices" then F.workspace.open(Hub,F.noticeView,query) end
    if page=="Stock" then F.workspace.open(Hub,F.stock,query) end
    if page=="BudgetBook" then F.workspace.open(Hub,F.budgetBook,query) end
    if page=="Casts" then F.workspace.open(Hub,F.castStudio,query) end
    if page=="Transfer" then F.workspace.open(Hub,F.transfer,query) end
    if page=="Profiler" then F.workspace.open(Hub,F.profileView,query) end
    if page=="Itinerary" then F.workspace.open(Hub,F.itinerary,query) end
    if page=="Allocation" then F.workspace.open(Hub,F.allocation,query) end
    if page=="Compatibility" then F.workspace.open(Hub,F.compatibility,query) end
    if page=="Resources" then F.workspace.open(Hub,F.resourceView,query) end
    if page=="Objectives" then F.workspace.open(Hub,F.objectiveView,query) end
    if page=="Recipes" then F.workspace.open(Hub,F.recipeView,query) end
    if page=="Basket" then F.workspace.open(Hub,F.basket,query) end
    if page=="RestoreView" then F.workspace.open(Hub,F.restoreView,query) end
    if page=="Benchmarks" then F.workspace.open(Hub,F.benchmarks,query) end
    if page=="VitalityStudio" then F.workspace.open(Hub,F.vitalityStudio,query) end
    if page=="Watch" then F.workspace.open(Hub,F.watchView,query) end
    if page=="Course" then F.workspace.open(Hub,F.course,query) end
    if page=="Alternatives" then F.workspace.open(Hub,F.alternatives,query) end
    if page=="LegacyProfiles" then F.workspace.open(Hub,F.legacyProfiles,query) end
    if page=="Stability" then F.workspace.open(Hub,F.stability,query) end
    if page=="Alerts" then F.workspace.open(Hub,F.alertView,query) end
    if page=="CastWatch" then F.workspace.open(Hub,F.castWatch,query) end
    if page=="Fit" then F.workspace.open(Hub,F.fitView,query) end
    if page=="Stacks" then F.workspace.open(Hub,F.stacks,query) end
    if page=="Quotes" then F.workspace.open(Hub,F.quoteView,query) end
    if page=="PairReview" then F.workspace.open(Hub,F.pairReview,query) end
    if page=="Bands" then F.workspace.open(Hub,F.bandView,query) end
    if page=="CastArt" then F.workspace.open(Hub,F.castArt,query) end
    if page=="QuestMap" then F.workspace.open(Hub,F.questMap,query) end
    if page=="Kits" then F.workspace.open(Hub,F.kitView,query) end
    if page=="Offers" then F.workspace.open(Hub,F.offerView,query) end
    if page=="Preflight" then F.workspace.open(Hub,F.preflight,query) end
    if page=="Bezels" then F.workspace.open(Hub,F.bezels,query) end
    if page=="AuraWatch" then F.workspace.open(Hub,F.auraWatch,query) end
    if page=="Batches" then F.workspace.open(Hub,F.batches,query) end
    if page=="Goals" then F.workspace.open(Hub,F.goals,query) end
    if page=="Layers" then F.workspace.open(Hub,F.layerView,query) end
    if page=="Reading" then F.workspace.open(Hub,F.readingView,query) end
    if page=="Duty" then F.workspace.open(Hub,F.duty,query) end
    if page=="Thresholds" then F.workspace.open(Hub,F.thresholds,query) end
    if page=="Styles" then F.workspace.open(Hub,F.styleReview,query) end
    if page=="Errands" then F.workspace.open(Hub,F.errands,query) end
    if page=="Runs" then F.workspace.open(Hub,F.runView,query) end
    if page=="Handoff" then F.workspace.open(Hub,F.handoff,query) end
    if page=="Triage" then F.workspace.open(Hub,F.triage,query) end
    if page=="Pulse" then F.workspace.open(Hub,F.pulse,query) end
    if page=="Vault" then F.workspace.open(Hub,F.vault,query) end
    if page=="Bundles" then F.workspace.open(Hub,F.offerView,{input=query}) end
    if page=="Floors" then F.workspace.open(Hub,F.floors,query) end
    if page=="Swatches" then F.workspace.open(Hub,F.swatches,query) end
    if page=="Reorder" then F.workspace.open(Hub,F.reorder,query) end
    if page=="Pantry" then F.workspace.open(Hub,F.pantry,query) end
    if page=="Pressure" then F.workspace.open(Hub,F.pressure,query) end
    if page=="Retest" then F.workspace.open(Hub,F.retest,query) end
    if page=="ProfileDesk" then F.workspace.open(Hub,F.profileDesk,query) end
    if page=="Transitions" then F.workspace.open(Hub,F.transitionView,query) end
    if page=="Legs" then F.workspace.open(Hub,F.legs,query) end
    if page=="Funding" then F.workspace.open(Hub,F.funding,query) end
    if page=="Ink" then F.workspace.open(Hub,F.ink,query) end
    if page=="Showcase" then F.workspace.open(Hub,F.showcase,query) end
    if page=="ClientReport" then F.workspace.open(Hub,F.clientReport,query) end
    if page=="RuntimeReport" then F.workspace.open(Hub,F.runtimeView,query) end
    if page=="Installation" then F.workspace.open(Hub,F.installView,query) end
    if page=="Exchange" then F.workspace.open(Hub,F.exchange,query) end
    if page=="Setup" then F.workspace.open(Hub,F.setup) end
    if page=="Overview" then F.workspace.open(Hub,F.overview) end
    if page=="Controls" then F.workspace.open(Hub,F.controls,query) end
    if page=="Trial" then F.workspace.open(Hub,F.trialView) end
    if page=="Stars" then F.workspace.open(Hub,F.starEditor) end
    if page=="Gallery" then F.workspace.open(Hub,F.gallery) end
    if page=="Design" then F.workspace.open(Hub,F.composer) end
    if page=="Supplies" then F.workspace.open(Hub,F.supplies,query) end
    if page=="Book" then F.workspace.open(Hub,F.fieldbook,query) end
    if page=="Ledger" then F.workspace.open(Hub,F.ledger,query) end
    if page=="Board" then F.workspace.open(Hub,F.board) end
    if page=="Tools" then F.desk.open(Hub,query=="performance" and "Activity" or "Experiences") end
    if query=="@move" and page=="Layout" then Hub.query="" beginMove() end
end
function Hub.pause()
    -- Keep reviewed values, never a previous confirmation or pending click.
    Hub.confirm,Hub.reviewed=nil,false
    local d=Hub.draft
    if Hub.moving then
        d.values.offsetX,d.values.offsetY=Hub.beforeX,Hub.beforeY
    end
    Hub.close()
    if d and #S.changed(d)>0 then
        Hub.draft=d
        F.say("Editor paused. Reopen /fgui to review your draft.")
    end
end
function Hub.close()
    F.workspace.close()
    F.desk.close()
    F.rehearsal.close()
    if Hub.moving then
        Hub.moving=false
        Hub.ghost:StopMovingOrSizing()
        Hub.ghost:Hide()
        Hub.mover:Hide()
    end
    if p then p:Hide() end
    Hub.target=nil
    Hub.draft,Hub.origin,Hub.query,Hub.link,Hub.picker=nil,nil,nil,nil,nil
    if p then p.pick:Hide() end
end
F.providers.register("Options",F.version,Hub)
