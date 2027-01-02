local F=_G.FantasyGlassUI17
if not F then return end
local U,W,S,L,C,T=F.ui,F.workspace,F.settings,F.layout,F.client,F.T
local B={views={}}
F.controls=B
local tabs={"Bars","Bindings","Warnings","Position","Rules"}
local fields={
    Bars={"hud","buttons","actionSource","actionPage","barColumns","barSize","barGap","wellStyle","barAlign","barDock","actionDetails","cooldowns"},
    Warnings={"plateView","plateFilter","plateLimit","plateDock","signals","contrast","castPriority","castUrgency","castMarkers"},
    Position={"hud","layout","pairMode","snap","leadX","leadY","targetX","targetY","pairGap","anchor","fieldDock","raidDock"},
    Rules={"ruleMode","layout","ruleSolo","ruleParty","ruleRaid","ruleHealer","ruleTank","ruleCombat","adapt","adaptiveFX"}}
local labels={Bars="Action monitor",Bindings="Key bindings",Warnings="Enemy casts",Position="Frame placement",Rules="Adaptive layouts"}
local muted={.76,.85,.94}
local p,draw
local function saveStep()
    if #B.undo>=30 then table.remove(B.undo,1) end
    B.undo[#B.undo+1]=F.copy(B.draft.values)
end
function B.change(fn)
    if not B.draft or C.locked() then return end
    saveStep()
    local ok,why=fn(B.draft)
    if not ok then B.draft.values=table.remove(B.undo) end
    draw()
    if why then p.note:SetText(why) end
end
local function edit(key,delta)
    B.change(function(d)
        local a,b=key:match("^(lead)([XY])$")
        if not a then a,b=key:match("^(target)([XY])$") end
        if a and d.values.pairMode=="Locked" then return nil,"Positions are locked." end
        local old=d.values[key]
        local ok=S.next(d,key,delta)
        if ok and a and d.values.pairMode=="Linked" then
            local other=(a=="lead" and "target" or "lead")..b
            if not S.edit(d,other,d.values[other]+d.values[key]-old) then return nil,"Linked move out of range." end
        end
        return ok
    end)
end
local function makeView(tab,x,y,w,h)
    local frame=U.box(p,x,y,w,h)
    frame.panel=p
    frame.dark=U.rect(frame,0,0,w,h,{.013,.024,.047})
    B.views[tab]=frame
    return frame
end
local function centre(scene,parent,w,h,room)
    local scale=math.min(1,(parent:GetWidth()-30)/w,(room-20)/h)
    scene:SetScale(scale)
    scene:SetSize(w,h)
    L.place(scene,parent,(parent:GetWidth()/scale-w)/2,(room/scale-h)/2)
    return scale
end
local gems={"gem_star","gem_tear","gem_hex","gem_flame","gem_snow","gem_lantern","gem_diamond"}
local function sampleSlots(parent,slots,v,s,bar,y)
    for i=1,12 do
        local b=slots[i] or F.encounter.newSlot(parent)
        slots[i]=b
        F.encounter.styleSlot(b,v,s)
        local dx,dy=L.slot(bar,i)
        L.place(b,parent,dx,y+dy)
        b.icon:SetTexture(F.style.root..gems[(i-1)%#gems+1])
        b.icon:SetTexCoord(0,1,0,1)
        b.icon:SetVertexColor(unpack(i%2==1 and s.light or s.accent))
        b.number:SetText(v.actionSource=="Fixed" and "S"..((v.actionPage-1)*12+i) or "B"..i)
        b.status:SetText(v.cooldowns and i==3 and "7" or i==6 and "×" or "")
        b.extra:SetText(({[2]="2/3",[4]="Far",[6]="PWR",[9]="x4"})[i] or "")
        b:Show()
    end
end
local function buildBars()
    local a=makeView("Bars",484,144,628,371)
    a.slots={}
    a.scene=U.box(a,nil,nil,1,1)
    a.left=F.units.card(a.scene)
    a.left.previewMira=true
    a.right=F.units.card(a.scene)
    a.info=U.label(a,14,310,600,51,"","lead",muted,"CENTER")
    function a.draw(v,s)
        local plan,why=L.plan(v,UIParent:GetWidth(),UIParent:GetHeight(),v.party and 4 or 0)
        local wide=plan and plan.w or math.max(620,L.dimensions(v)*2+16)
        local bar=plan and plan.bar or L.bar(v,wide)
        local span,height=L.dimensions(v)
        local stacked=plan and plan.stacked
        local top=v.barDock=="Above"
        local y=top and bar.h+22 or 0
        local pair=stacked and height*2+10 or height
        local scale=centre(a.scene,a,wide,pair+bar.h+22,308)
        for i,c in ipairs({a.left,a.right}) do
            F.units.format(c,v,span,height,i==2)
            local m={name=i==1 and "Mira" or "Warden",class=i==1 and "MAGE" or "WARRIOR",
                hp=i==1 and .78 or .42,power=.62,maximum=100,value=i==1 and 78 or 42}
            F.preview.draw(c,i==1 and F.preview.self(m,v) or F.preview.target(m,v))   -- (previews show you)
            L.place(c,a.scene,i==1 and 0 or wide-span,y+(i==2 and stacked and height+10 or 0))
        end
        sampleSlots(a.scene,a.slots,v,s,bar,top and 0 or pair+22)
        a.info:SetText(bar.cols.." columns   /   "..bar.rows.." rows   /   "..bar.w.." × "..bar.h.."    ·    Preview "..math.floor(scale*100+.5).."%")
        p.title:SetText("Sample slots    /    "..v.design)
        p.note:SetText(why or (not v.hud or not v.buttons) and "To display the monitor, turn on both Companion HUD and Action monitor."
            or plan.reflow and "The bar needs fewer rows on this display. The preview uses the fitted shape."
            or bar.wrapped and "The bar wraps to fit this layout. A fixed page always tracks the same slots."
            or "Sample only. The monitor reads actions. Use the game buttons to activate them.")
    end
end
local function buildWarnings()
    local a=makeView("Warnings",484,144,628,371)
    a.scene=U.box(a,nil,nil,1,1)
    a.rows={}
    a.info=U.label(a,22,308,584,52,"","lead",muted,"CENTER")
    local examples={{"Rift Bolt","Open"},{"Shadow Ward","Locked"},{"Gale","?"},{"Stone Lance","Open"},{"Cinder","Locked"}}
    function a.draw(v,s)
        local states={}
        for i,pair in ipairs(examples) do
            local x={unit=i,name=pair[1],flag=pair[2],target=i==1,focus=i==2,start=0,finish=2+(i==1 and .8 or i==4 and .43 or i*.56),
                mark=i==1 and "Star" or i==4 and "Moon" or nil}
            if F.warnings.accept(x,v) then states[#states+1]=x end
        end
        F.warnings.order(states,v)
        local n=math.min(#states,v.plateLimit)
        for i=1,#examples do
            local row=a.rows[i] or F.warnings.make(a.scene)
            a.rows[i]=row
            if i<=n then
                F.warnings.paint(row,states[i],2,s,v)
                L.place(row,a.scene,0,(i-1)*54)
            else row:Hide() end
        end
        local scale=math.max(1,s.size/15)
        centre(a.scene,a,320*scale,(n*54-10)*scale,306)
        p.title:SetText("Sample casts    /    "..v.plateView)
        a.info:SetText("›  Target    ·    F  Focus    ·    !  Final seconds    ·    ?  Unknown")
        p.note:SetText("Only timed, readable hostile casts appear. Plates without verified coordinates have no overlay.")
    end
end
local function buildRules()
    local a=makeView("Rules",484,144,628,371)
    a.rows={}
    local cases={{"Solo",false,false,"NONE"},{"Party",true,false,"DAMAGER"},{"Raid",true,true,"DAMAGER"},
        {"Healer in a raid",true,true,"HEALER"},{"Tank in a party",true,false,"TANK"},{"Tank in combat",true,false,"TANK",true}}
    for i,c in ipairs(cases) do
        local y=16+(i-1)*57
        local row=U.box(a,13,y,602,51)
        row.bg=U.rect(row,0,0,602,51,{0,0,0})
        U.label(row,14,0,196,51,c[1],"copy")
        row.source=U.label(row,212,0,160,51,"","lead",muted)
        row.dest=U.label(row,378,0,205,51,"","subhead",nil,"RIGHT")
        a.rows[i]=row
    end
    function a.draw(v,s)
        v=F.copy(B.draft.values)
        for i,c in ipairs(cases) do
            local d=F.copy(v)
            if v.adapt and not F.pauseRules and c[2] then d.layout=c[3] and "Raid" or "Dungeon" end
            local result,why=F.rules.select(d,c[2],c[3],c[4],c[5] or false)
            local row=a.rows[i]
            local custom=why~="Base" and why~="Paused"
            U.paint(row.bg,custom and s.selection or s.bg)
            row.source:SetText(why=="Base" and d.layout~=v.layout and "Follow group" or why)
            row.dest:SetText(result)
            row.dest:SetTextColor(unpack(s.light))
        end
        p.title:SetText("Simulation    /    Context, winning rule and layout")
        p.note:SetText(F.pauseRules and "Paused for this session. Use /fgui rules resume to enable context changes."
            or "Combat overrides role, then group size. Keep passes through the earlier choice. /fgui rules pause holds your base layout.")
    end
end
-- Drag in scaled preview space. A mouse-up commits one local undo step.
local function cursor()
    if type(GetCursorPosition)~="function" then return end
    local ok,x,y=pcall(GetCursorPosition)
    if ok and not C.hidden(x) and not C.hidden(y) and F.finite(x) and F.finite(y) then return x,y end
end
local function translated(d,dx,dy,align)
    local v=d.values
    if v.pairMode=="Locked" then return nil,"Positions are locked." end
    local prefix=B.selection
    local other=prefix=="lead" and "target" or "lead"
    if align and v.pairMode=="Linked" then return nil,"Choose Separate to align a single frame." end
    local step=math.max(1,v.snap)
    for _,key in ipairs({"X","Y"}) do
        local k=prefix..key
        local delta=key=="X" and dx or dy
        if align=="reset" or align=="level" and key=="Y" then
            S.edit(d,k,align=="reset" and 0 or v[other..key])
        elseif delta~=0 then
            local value=math.floor((v[k]+delta)/step+.5)*step
            local shift=value-v[k]
            if not S.edit(d,k,value) or v.pairMode=="Linked" and not S.edit(d,other..key,v[other..key]+shift) then
                return nil,"This movement exceeds the offset limit."
            end
        end
    end
    local vv=S.effective(v)
    local plan=L.plan(vv,UIParent:GetWidth(),UIParent:GetHeight(),vv.party and 4 or 0)
    if not plan or plan.adjustment then return nil,plan and plan.adjustment or "No room for this placement." end
    return true
end
local function buildPosition()
    local a=makeView("Position",484,144,628,371)
    a.scene=U.box(a,nil,nil,1,1)
    a.targets={}
    for i,prefix in ipairs({"lead","target"}) do
        local tag=prefix
        local h=U.box(a.scene,nil,nil,1,1,"Button")
        h:EnableMouse(true)
        h.frame=F.units.card(h)
        L.place(h.frame,h,0,0)
        h.rule=U.rect(h,0,0,1,4,{1,1,1},"OVERLAY")
        h:RegisterForDrag("LeftButton")
        h:SetScript("OnClick",function() B.selection=tag draw() end)
        h:SetScript("OnDragStart",function()
            if C.locked() or not B.draft or B.draft.values.pairMode=="Locked" then return end
            B.selection=tag
            draw()
            local x,y=cursor()
            local scale=C.number(h.GetEffectiveScale,h)
            if x and scale and scale>0 then B.drag={x=x,y=y,scale=scale} end
        end)
        h:SetScript("OnDragStop",function()
            local d=B.drag
            B.drag=nil
            if not d then return end
            local x,y=cursor()
            if x then B.change(function(draft) return translated(draft,(x-d.x)/d.scale,(d.y-y)/d.scale) end) end
        end)
        a.targets[i]=h
    end
    a.select=U.button(a,14,249,153,44,"",function()
        B.selection=B.selection=="lead" and "target" or "lead"
        draw()
    end)
    a.arrows={}
    for i,item in ipairs({{"Left",-1,0},{"Right",1,0},{"Up",0,-1},{"Down",0,1}}) do
        local x,y=item[2],item[3]
        a.arrows[i]=U.button(a,176+(i-1)*111,249,105,44,T(item[1]),function()
            local step=math.max(1,B.draft.values.snap)
            B.change(function(d) return translated(d,x*step,y*step) end)
        end)
    end
    a.level=U.button(a,14,303,153,46,T("Align heights"),function()
        B.change(function(d) return translated(d,0,0,"level") end)
    end)
    a.reset=U.button(a,176,303,158,46,T("Centre frame"),function()
        B.change(function(d) return translated(d,0,0,"reset") end)
    end)
    a.info=U.label(a,345,302,264,50,"","lead",muted,"RIGHT")
    function a.draw(v,s)
        local plan,why=L.plan(v,UIParent:GetWidth(),UIParent:GetHeight(),v.party and 4 or 0)
        a.select.caption:SetText(B.selection=="lead" and "Player    ›" or "Target    ›")
        a.info:SetText(v[B.selection.."X"].." X    /    "..v[B.selection.."Y"].." Y    ·    Grid "..math.max(1,v.snap))
        p.title:SetText(v.layout.."    /    Drag a frame or use the arrows")
        if not plan then a.scene:Hide() p.note:SetText(why) return end
        a.scene:Show()
        local minY=math.min(plan.py,plan.ty)
        local maxY=math.max(plan.py,plan.ty)+plan.height
        centre(a.scene,a,plan.w,maxY-minY+10,238)
        for i,h in ipairs(a.targets) do
            local player=i==1
            local selected=player==(B.selection=="lead")
            local w=plan.span
            h:SetSize(w,plan.height)
            h.rule:SetWidth(w)
            U.paint(h.rule,selected and s.accent or s.bg)
            L.place(h,a.scene,player and plan.px or plan.tx,(player and plan.py or plan.ty)-minY+8)
            L.place(h.rule,h,0,-6)
            F.units.format(h.frame,v,w,plan.height,not player)
            local m={name=player and "Player" or "Target",class=player and "MAGE" or "WARRIOR",
                hp=player and .66 or .31,power=.54,maximum=100,value=player and 66 or 31}
            F.preview.draw(h.frame,player and F.preview.self(m,v) or F.preview.target(m,v))   -- (previews show you)
        end
        p.note:SetText(plan.adjustment and (plan.adjustment..". Showing the base pair. Reduce the offsets.")
            or plan.clamped and "HUD moved inside the safe area. Use Move to adjust the entire group."
            or "The line marks the selection. Offsets follow the HUD. Linked moves both frames. Use /fgui move for the entire HUD.")
    end
end
local bindingEvents={"UPDATE_BINDINGS","ACTIONBAR_PAGE_CHANGED","UPDATE_OVERRIDE_ACTIONBAR","UPDATE_BONUS_ACTIONBAR",
    "UPDATE_VEHICLE_ACTIONBAR","UPDATE_SHAPESHIFT_FORM","ACTIONBAR_SLOT_CHANGED"}
local function buildBindings()
    local a=makeView("Bindings",24,144,1088,371)
    a.cells={}
    for i=1,12 do
        local id=i
        local b=U.button(a,14+(i-1)%4*267,14+math.floor((i-1)/4)*83,259,75,"",function()
            B.index=id
            draw()
        end)
        b.command=U.label(b,12,4,234,30,"","label",muted)
        b.keys=U.label(b,12,32,234,36,"","copy")
        a.cells[i]=b
    end
    U.label(a,17,260,303,35,"Look up a key  /  e.g. SHIFT-2","lead",muted)
    U.rect(a,14,300,218,48,{.08,.16,.24},"BORDER")
    p.input=U.box(a,23,302,200,44,"EditBox")
    p.input:SetMaxLetters(48)
    p.input:SetAutoFocus(false)
    p.input:SetFontObject(GameFontNormal)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    p.input:SetScript("OnEnterPressed",function(self) self:ClearFocus() draw() end)
    p.input:SetScript("OnTextChanged",function() if B.tab=="Bindings" then a.check() end end)
    a.checkButton=U.button(a,242,300,130,48,"Check",function() p.input:ClearFocus() draw() end)
    a.game=U.button(a,862,300,210,48,"Game key bindings",function()
        local result=F.bindings.open()
        if result==true then W.hub.draft.values=B.draft.values W.hub.pause() else p.note:SetText(result) end
    end)
    a.message=U.label(a,384,291,466,66,"","lead")
    function a.check() a.message:SetText(F.bindings.check(p.input:GetText(),B.index)) end
    function a.draw(v,s)
        for i,b in ipairs(a.cells) do
            local row=F.bindings.read(i)
            b.command:SetText("Button "..i.."    /    "..(row.slot and "Slot "..row.slot or "Slot unavailable"))
            b.keys:SetText(row.keys~="" and row.keys or "No key reported")
            b:highlight(i==B.index)
        end
        local id=C.number(GetCurrentBindingSet)
        local scope=id==1 and "Account" or id==2 and "Character" or "Scope unknown"
        p.title:SetText(scope.."    /    ACTIONBUTTON"..B.index)
        a.check()
        p.note:SetText("Game buttons only. This checks standard assignments. The game controls remaps, overrides and saving.")
    end
    a:SetScript("OnEvent",function() if B.tab=="Bindings" and not C.locked() then draw() end end)
end
local function disconnect()
    if not p then return end
    local a=B.views.Bindings
    for _,event in ipairs(bindingEvents) do pcall(a.UnregisterEvent,a,event) end
    p.input:ClearFocus()
    p.input:SetText("")
    for _,b in ipairs(a.cells) do b.keys:SetText("") b.command:SetText("") end
end
local function selectTab(tab)
    disconnect()
    B.tab,B.drag=tab,nil
    if tab=="Bindings" then
        for _,event in ipairs(bindingEvents) do pcall(B.views.Bindings.RegisterEvent,B.views.Bindings,event) end
    end
    draw()
end
draw=function()
    local v=S.effective(B.draft.values)
    local s=F.style.forView(v)
    F.art.panel(p,s)
    p.heading:SetText(T(labels[B.tab]))
    if B.tab=="Bars" or B.tab=="Bindings" then p.inspect:Show() p.info:Hide()
    else p.inspect:Hide() p.info:Show() end
    for tab,button in pairs(p.tabs) do
        button:highlight(tab==B.tab)
        if tab==B.tab then B.views[tab]:Show() else B.views[tab]:Hide() end
    end
    for i,b in ipairs(p.fields) do
        local key=fields[B.tab] and fields[B.tab][i]
        b.key=key
        if key then
            local value=B.draft.values[key]
            b:Show()
            b.field:SetText(T(S.fields[key].label))
            b.value:SetText(S.display(key,value))
            b.value:SetTextColor(unpack(s.light))
            b:highlight(value~=W.hub.draft.values[key])
        else b:Hide() end
    end
    B.views[B.tab].draw(v,s)
    p.undo.caption:SetText("Undo edit   /   "..#B.undo)
    p.review.caption:SetText("Review   /   "..#S.changed(B.draft))
end
local function build()
    p=U.panel(1136,688)
    B.panel=p
    p.heading=U.label(p,24,12,330,54,"","masthead")
    p.tabs,p.fields={},{}
    for i,name in ipairs(tabs) do
        local tab=name
        p.tabs[tab]=U.button(p,363+(i-1)*151,16,144,44,T(name),function() selectTab(tab) end)
    end
    U.label(p,24,81,442,43,"INTERFACE STUDIO     /     COMBAT & LAYOUT","lead",muted)
    p.title=U.label(p,484,77,627,50,"","entry")
    for i=1,12 do
        local b=U.button(p,24+(i-1)%2*224,144+math.floor((i-1)/2)*74,216,66,"",function(self,mouse)
            if self.key then edit(self.key,mouse=="RightButton" and -1 or 1) end
        end)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b.field=U.label(b,12,2,191,27,"","label",muted)
        b.value=U.label(b,12,26,191,34,"","entry")
        p.fields[i]=b
    end
    buildBars()
    buildWarnings()
    buildRules()
    buildPosition()
    buildBindings()
    p.note=U.label(p,484,522,622,65,"","lead",muted)
    p.cancel=U.button(p,24,612,146,48,T("Cancel"),function() W.back("Layout") end)
    p.undo=U.button(p,180,612,172,48,"",function()
        if #B.undo>0 then B.draft.values=table.remove(B.undo) draw() end
    end)
    p.reset=U.button(p,362,612,176,48,T("Reset preview"),function()
        saveStep()
        B.draft=F.copy(W.hub.draft)
        draw()
    end)
    p.inspect=U.button(p,550,612,314,48,T("Action review"),function()
        W.hub.draft.values=B.draft.values
        W.open(W.hub,F.actionView)
    end)
    p.info=U.label(p,553,606,308,58,"Left or right click a setting to cycle.","label",muted,"CENTER")
    p.review=U.previewButton(p,878,612,234,48,T("Review"),function()
        W.hub.draft.values=B.draft.values
        W.back("Review")
    end)
end
function B.open(hub,tab)
    if not p then build() end
    B.draft,B.undo,B.selection,B.index=F.copy(hub.draft),{},"lead",1
    selectTab(B.views[tab] and tab or "Bars")
end
function B.release()
    B.tab,B.draft,B.undo,B.drag=nil,nil,nil,nil
    disconnect()
end
-- (17.0 in Fantasy Glass UI: previews show you) a roster or target change while open redraws the previews
F.preview.watch(function() if W.active==B and B.draft and p and p:IsShown() then draw() end end)
