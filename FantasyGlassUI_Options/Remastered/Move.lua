local F=_G.FantasyGlassUI17
if not F or F.api~=1 then return end
-- (17.0 in Fantasy Glass UI: one Move for everything) /fgui move and the studio's Move shortcut. The screen stays as it
-- is: no backdrop. Each 17.0 piece has a handle over it (a light accent fill, a 1 px accent edge and a name chip);
-- hover brightens it, a click selects it, a drag moves it. A piece that is not on screen now (party rows when solo,
-- the boss and arena column, the Mythic+ timer, cast bars) shows a faint sample inside its handle, so you can see where
-- it would stand. Every piece moves on its own, as its own 17.0 settings edited in the studio's draft (Hub.draft):
-- nothing changes until Review and Apply, and /fgui undo goes back. The 16.x panel movers (the core's
-- FantasyGlassUI/MoveMode.lua, the minimap, bags, quest list, chat and 16.x bars) open and close with it; the
-- bar's Frames / Panels / All chips choose which show. Nothing opens in a fight, and a fight starting ends it, keeping
-- the draft. The real 17.0 frames stay visible behind their handles, a little faded.
local U,S,L,T,C=F.ui,F.settings,F.layout,F.T,F.client
local M={handles={},view="All",list={}}
F.moveMode=M
M.WAIT="Moving waits until the fight ends. Your moves are kept: type /fgui move again after it."
M.pieces={
    {key="hud",label="Whole HUD",x="offsetX",y="offsetY"},
    {key="lead",label="Your frame",x="leadX",y="leadY",pair="target"},
    {key="target",label="Target",x="targetX",y="targetY",pair="lead"},
    {key="party",label="Party",x="partyDX",y="partyDY"},
    {key="links",label="Focus and linked rows",x="linkDX",y="linkDY"},
    {key="cast",label="Cast bars",x="castDX",y="castDY"},
    {key="bar",label="Action bar",x="barDX",y="barDY"},
    {key="raid",label="Raid roster",x="raidDX",y="raidDY"},
    {key="opponents",label="Boss and arena",x="opponentDX",y="opponentDY"},
    {key="keystone",label="Mythic+ timer",x="keystoneDX",y="keystoneDY"},
    {key="groupCd",label="Battle res and Bloodlust",x="groupCdDX",y="groupCdDY"},   -- (17.0 in Fantasy Glass UI: group cooldowns)
}
M.byKey,M.keys={},{}
for i,piece in ipairs(M.pieces) do
    piece.index=i
    M.byKey[piece.key]=piece
    M.keys[piece.x],M.keys[piece.y]=true,true
end
local function limit(k)
    if k=="offsetX" or k=="offsetY" then return 4096 end
    if k=="leadX" or k=="leadY" or k=="targetX" or k=="targetY" then return 1024 end
    return 2000
end
local function shown(f)
    if type(f)~="table" or type(f.IsShown)~="function" then return false end
    local ok,on=pcall(f.IsShown,f)
    return ok and on==true
end
local function accent()
    local s=F.style.forView(F.current)
    return s.accent or {.46,.85,1},s
end
-- The 16.x core and its panel movers (FantasyGlassUI/MoveMode.lua), when the core is loaded.
local function core()
    local c=rawget(_G,"FantasyGlassUI")
    if type(c)=="table" and type(c.MovePanels17)=="function" and type(c.ShowMovePanels17)=="function" then return c end
end
M.core=core
-- (17.0 in Fantasy Glass UI: one Move, finished) The 16.x panels save as they are dragged, so Move notes where every
-- panel stood when it opened (the core's PanelPlaces17). Discard puts them back with the pieces; Review leaves them
-- and the draft carries the note (draft.panels), so the studio's Discard puts them back too, and after Apply
-- /fgui undo does (Foundation/Storage.lua keeps the note with that commit's undo).
local function places(c) return c and type(c.PanelPlaces17)=="function" and type(c.RestorePanels17)=="function" end
function M.restore(draft)
    local c=core()
    local snap=type(draft)=="table" and draft.panels
    if type(snap)~="table" or not places(c) then return false end
    draft.panels=nil
    local ok,r=pcall(c.RestorePanels17,c,snap,"putting the panels back")
    return ok and r
end

-- Where each piece stands (UIParent units, from the top left), for the values v on a w x h screen, with what to draw
-- as its sample when it is not on screen now.
function M.places(v,w,h)
    local out={}
    local E,units=F.encounter or {},F.units or {}
    local cards=units.cards or {}
    local plan=v.hud and L.plan(v,w,h,v.party and 4 or 0)
    M.plan=plan
    if plan then
        local X,Y=plan.x,plan.y
        out.hud={x=X,y=Y,w=plan.w,h=plan.h,live=true}
        out.lead={x=X+plan.px,y=Y+plan.py,w=plan.span,h=plan.height,live=true}
        out.target={x=X+plan.tx,y=Y+plan.ty,w=plan.span,h=plan.height,live=shown(cards.target),
            samples={{kind="card",x=0,y=0,w=plan.span,h=plan.height,target=true,name="Warden",hp=.62,who="target"}}}
        if v.party and plan.partyCount>0 then
            local p={x=X+plan.partyX,y=Y+plan.partyY,w=plan.span,h=plan.partyCount*(plan.row+8)-8,live=shown(cards.party1),samples={}}
            local names={"Tess","Rowan","Lark","Briar","Mira"}
            for i=1,plan.partyCount do
                p.samples[i]={kind="card",x=0,y=(i-1)*(plan.row+8),w=plan.span,h=plan.row,party=true,name=names[i],hp=1-i*.13,who="party"}
            end
            out.party=p
        end
        if (plan.linkRows or 0)>0 then
            local p={x=X+plan.linkX,y=Y+plan.linkY,w=plan.span,h=plan.linkRows*(plan.linkRow+8)-8,
                live=shown(E.additional and E.additional[1]),samples={}}
            for i=1,plan.linkRows do
                p.samples[i]={kind="card",x=0,y=(i-1)*(plan.linkRow+8),w=plan.span,h=plan.linkRow,party=true,
                    name=({"Focus","Pet","Target of target","Opponent","Opponent"})[i] or "Focus",hp=.8}
            end
            out.links=p
        end
        if v.cast or v.playerCast then
            local bars={}
            if v.playerCast then bars[#bars+1]={X+plan.playerCastX,Y+plan.playerY} end
            if v.cast then bars[#bars+1]={X+plan.targetCastX,Y+plan.castY} end
            local l,t,r,b=math.huge,math.huge,-math.huge,-math.huge
            for _,c in ipairs(bars) do
                l,t,r,b=math.min(l,c[1]),math.min(t,c[2]),math.max(r,c[1]+plan.span),math.max(b,c[2]+36)
            end
            local p={x=l,y=t,w=r-l,h=b-t,samples={}}
            local cb=E.castBars or {}
            p.live=shown(cb.player) or shown(cb.target)
            for i,c in ipairs(bars) do p.samples[i]={kind="bar",x=c[1]-l,y=c[2]-t,w=plan.span,h=36} end
            out.cast=p
        end
        if v.buttons then
            local bar=plan.bar
            local p={x=X+bar.x,y=Y+plan.actionY+8,w=bar.w,h=bar.h,live=shown(E.slots and E.slots[1]),samples={}}
            for i=1,12 do
                local sx,sy=L.slot(bar,i)
                p.samples[i]={kind="slot",x=sx-bar.x,y=sy,w=bar.size,h=bar.size}
            end
            out.bar=p
        end
    end
    if v.raid then
        local grid=F.raid
        local live=type(grid)=="table" and shown(grid.root)
        local count=live and grid.count or 20
        local r=L.roster(v,w,h,count,plan)
        if r then
            local p={x=r.x,y=r.y,w=r.w,h=r.h,live=live,samples={}}
            local cols=math.max(1,r.columns or 5)
            for i=1,math.min(count,40) do
                local c,row=(i-1)%cols,math.floor((i-1)/cols)
                p.samples[i]={kind="cell",x=c*((r.width or 160)+6),y=row*((r.height or 48)+6),w=r.width or 160,h=r.height or 48}
            end
            out.raid=p
        end
    end
    local O=F.opponents
    if O and v.hud and (v.bossFrames or v.arenaFrames) then
        local cw,base,step,x,y=O.geometry(v,w,h)
        local both=v.bossFrames==true and v.arenaFrames==true
        local wide=both and 2*cw+12 or cw
        local p={x=w+x-wide,y=h/2-y,w=wide,h=5*step-8,samples={}}
        local b=O.buttons or {}
        p.live=shown(b.boss1) or shown(b.arena1)
        local sets={}
        if v.bossFrames then sets[#sets+1]={"Boss 1","Boss 2","Boss 3",right=true} end
        if v.arenaFrames then sets[#sets+1]={"Arena 1","Arena 2","Arena 3"} end
        for _,set in ipairs(sets) do
            local sx=(both and set.right) and cw+12 or 0
            for i,name in ipairs(set) do
                p.samples[#p.samples+1]={kind="card",x=sx,y=(i-1)*step,w=cw,h=base,target=true,name=name,hp=1-i*.2}
            end
        end
        out.opponents=p
    end
    local K=F.keystone
    if K and v.keystoneTimer and C.retail() then
        local kx,ky=K.spot(v,w,h)
        local size=K.size or {268,150}
        out.keystone={x=w+kx-size[1],y=-ky,w=size[1],h=size[2],live=shown(K.panel),
            samples={{kind="panel",x=0,y=0,w=size[1],h=size[2],text="Mythic+"}}}
    end
    -- (17.0 in Fantasy Glass UI: group cooldowns) the battle res and lust panel (Gameplay/GroupCooldowns.lua G.spot)
    local G=F.groupCd
    if G and G.modes[v.groupCooldowns] then
        local gx,gy=G.spot(v,w,h)
        local gw,gh=G.size[1],G.height()
        out.groupCd={x=w+gx-gw,y=-gy,w=gw,h=gh,live=shown(G.panel),
            samples={{kind="panel",x=0,y=0,w=gw,h=gh,text="Battle res and Bloodlust"}}}
    end
    -- (end group cooldowns)
    return out
end

-- Drawing ------------------------------------------------------------------------------------------------------------
local function paint(t,c,a) U.paint(t,c,a) end
local function edges(h,w,ht)
    local e=h.edges
    e[1]:SetSize(w,1) L.place(e[1],h,0,0)
    e[2]:SetSize(w,1) L.place(e[2],h,0,ht-1)
    e[3]:SetSize(1,ht) L.place(e[3],h,0,0)
    e[4]:SetSize(1,ht) L.place(e[4],h,w-1,0)
end
local function tone(h)
    local a=accent()
    local fill=(M.selected==h.piece.key) and .16 or h.hovered and .15 or .11
    paint(h.fill,a,fill)
    for _,e in ipairs(h.edges) do paint(e,a,(M.selected==h.piece.key or h.hovered) and 1 or .75) end
    paint(h.chip.bg,M.selected==h.piece.key and a or {0,0,0},M.selected==h.piece.key and .9 or .62)
    h.chip.text:SetTextColor(unpack(M.selected==h.piece.key and {0,0,0} or a))
end
local function sample(h,spec,v,s,i)
    if spec.kind=="card" then
        local card=h.cards[i]
        if not card then
            card=F.units.card(h.sample)
            h.cards[i]=card
        end
        L.place(card,h.sample,spec.x,spec.y)
        F.units.format(card,v,spec.w,spec.h,spec.target==true,spec.party==true,spec.party==true)
        local m={name=spec.name,hp=spec.hp or .8,power=.6,threshold=v.low,maximum=1000,
            value=math.floor((spec.hp or .8)*1000),class="WARRIOR"}
        -- (17.0 in Fantasy Glass UI: previews show you) the target's sample: your target; party rows: your members
        if spec.who=="target" then m=F.preview.target(m,v)
        elseif spec.who=="party" then m=F.preview.member(i,m,v) end
        F.preview.draw(card,m)
        card:Show()
        return
    end
    local r=h.rects[i]
    if not r then
        r=U.rect(h.sample,0,0,1,1,s.bg or {0,0,0},"BORDER")
        h.rects[i]=r
    end
    r:SetSize(spec.w,spec.h)
    L.place(r,h.sample,spec.x,spec.y)
    paint(r,spec.kind=="bar" and (s.secondary or s.accent) or s.bg or {0,0,0},spec.kind=="panel" and .55 or .7)
    r:Show()
    if spec.text then
        h.sampleText:SetText(T(spec.text))
        h.sampleText:Show()
    end
end
local function handle(piece)
    local h=M.handles[piece.key]
    if h then return h end
    h=U.box(UIParent,nil,nil,10,10)
    M.list[#M.list+1]=h
    h.piece=piece
    h:Hide()
    h:SetFrameStrata("FULLSCREEN")
    if h.SetFrameLevel then h:SetFrameLevel(piece.key=="hud" and 2 or 10+piece.index) end
    h:SetMovable(true)
    h:EnableMouse(true)
    h:RegisterForDrag("LeftButton")
    h:SetClampedToScreen(true)
    h.sample=U.box(h,0,0,10,10)
    h.sample:EnableMouse(false)
    h.sample:SetAlpha(.5)
    h.sampleText=U.label(h.sample,10,8,200,20,"","label")
    h.cards,h.rects={},{}
    local a=accent()
    h.fill=U.rect(h,0,0,10,10,a,"BACKGROUND")
    h.edges={U.rect(h,0,0,1,1,a,"OVERLAY"),U.rect(h,0,0,1,1,a,"OVERLAY"),U.rect(h,0,0,1,1,a,"OVERLAY"),U.rect(h,0,0,1,1,a,"OVERLAY")}
    local label=T(piece.label)
    local cw=math.min(260,math.ceil(#label*F.type.size("caption")*.58)+18)   -- (17.0 in Fantasy Glass UI: one type system)
    h.chip=U.box(h,0,0,cw,18)
    h.chip:EnableMouse(false)
    h.chip.bg=U.rect(h.chip,0,0,cw,18,{0,0,0},"ARTWORK")
    h.chip.text=U.label(h.chip,6,0,cw-10,18,label,"caption")
    h.chip.width=cw
    h:SetScript("OnEnter",function(self) self.hovered=true tone(self) end)
    h:SetScript("OnLeave",function(self) self.hovered=nil tone(self) end)
    h:SetScript("OnMouseDown",function(self) if M.active then M.select(self.piece.key) end end)
    h:SetScript("OnDragStart",function(self)
        if not M.active or C.locked() then return end
        M.select(self.piece.key)
        self.startLeft,self.startTop=self:GetLeft(),self:GetTop()
        self:StartMoving()
    end)
    h:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        local l,t=self:GetLeft(),self:GetTop()
        local sl,st=self.startLeft,self.startTop
        self.startLeft,self.startTop=nil,nil
        if not M.active or not sl or not F.finite(l) or not F.finite(t) then M.refresh() return end
        M.drag(self.piece.key,l-sl,st-t)
    end)
    M.handles[piece.key]=h
    return h
end
function M.refresh()
    local d=M.host and M.host.draft
    if not M.active or not d then return end
    local v=S.effective(d.values)
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local places=M.places(v,w,h)
    local a,s=accent()
    for _,piece in ipairs(M.pieces) do
        local spot=places[piece.key]
        local hd=spot and handle(piece) or M.handles[piece.key]
        if hd then
            if spot and M.view~="Panels" then
                hd:ClearAllPoints()
                hd:SetSize(math.max(24,spot.w),math.max(18,spot.h))
                L.place(hd,UIParent,spot.x,spot.y)
                local hw,hh=hd:GetWidth(),hd:GetHeight()
                hd.fill:SetSize(hw,hh)
                edges(hd,hw,hh)
                hd.sample:SetSize(hw,hh)
                L.place(hd.chip,hd,piece.key=="hud" and 0 or 2,piece.key=="hud" and -20 or 2)
                for _,c in ipairs(hd.cards) do c:Hide() end
                for _,r in ipairs(hd.rects) do r:Hide() end
                hd.sampleText:Hide()
                if not spot.live and spot.samples then
                    for i,spec in ipairs(spot.samples) do sample(hd,spec,v,s,i) end
                    hd.sample:Show()
                else hd.sample:Hide() end
                tone(hd)
                hd.chip:Show()
                hd:Show()
            else hd:Hide() end
        end
    end
    M.spots=places
    -- Your frame and the target too close, or past the safe area: the layout keeps its own places and says why.
    if M.plan and M.plan.adjustment and not M.note then M.note=T(M.plan.adjustment) end
    if M.selected and not places[M.selected] then M.selected=nil end
    M.readout()
    if M.gridOn then M.drawGrid() end
    if a and M.bar.line then paint(M.bar.line,a) end
end

-- Editing ------------------------------------------------------------------------------------------------------------
function M.readout()
    local bar=M.bar
    if not bar then return end
    local d=M.host and M.host.draft
    local piece=M.selected and M.byKey[M.selected]
    -- (17.0 in Fantasy Glass UI: one type system) the place in the number face (tabular digits: it holds still as it
    -- counts), in the draft's design and Text size
    F.type.set(bar.readout,"readout",d and d.values) F.type.set(bar.note,"small",d and d.values)
    if piece and d then
        local v=d.values
        bar.readout:SetText(T(piece.label).."   "..tostring(v[piece.x] or 0).." , "..tostring(v[piece.y] or 0))
    else
        bar.readout:SetText(T("Click a piece to select it"))
    end
    bar.note:SetText(M.note or T("Drag a piece, or use the arrow keys (Shift: 10 px)"))
    M.note=nil
    local snap=d and d.values.snap or 0
    bar.snap.caption:SetText(snap>0 and (T("Snap").." "..snap) or (T("Snap").." "..T("Off")))
    bar.grid:highlight(M.gridOn==true)
    for name,b in pairs(bar.chips) do b:highlight(M.view==name) end
    bar.resetPiece:available(piece~=nil)
end
function M.select(key)
    if key and not M.byKey[key] then return end
    M.selected=key
    for _,h in pairs(M.handles) do if h:IsShown() then tone(h) end end
    M.readout()
end
-- Moves a piece by dx, dy (pixels, right and down). snap: round to the Move grid (the snap setting), as a drag does.
function M.move(key,dx,dy,snap)
    local piece=M.byKey[key]
    local d=M.host and M.host.draft
    if not piece or not d or not M.active or C.locked() then return false end
    local v=d.values
    if piece.pair and v.pairMode=="Locked" then
        M.note=T("Positions are locked.")
        M.refresh()
        return false
    end
    local step=snap and math.max(1,v.snap or 0) or 1
    local function to(k,delta)
        if not F.finite(delta) or delta==0 then return 0 end
        local cur=v[k] or S.fields[k].default
        local want=cur+delta
        want=math.floor(want/step+.5)*step
        local cap=limit(k)
        want=math.max(-cap,math.min(cap,want))
        if not S.edit(d,k,want) then return 0 end
        return want-cur
    end
    local mx,my=to(piece.x,dx),to(piece.y,dy)
    if piece.pair and v.pairMode=="Linked" then
        local other=M.byKey[piece.pair]
        to(other.x,mx)
        to(other.y,my)
    end
    M.selected=key
    M.refresh()
    return true
end
function M.drag(key,dx,dy) return M.move(key,dx,dy,true) end
function M.nudge(dx,dy)
    if not M.selected then return false end
    local n=(IsShiftKeyDown and IsShiftKeyDown()) and 10 or 1
    return M.move(M.selected,dx*n,dy*n,false)
end
local function reset(piece)
    local d=M.host.draft
    if piece.pair and d.values.pairMode=="Locked" then return end
    S.edit(d,piece.x,S.fields[piece.x].default)
    S.edit(d,piece.y,S.fields[piece.y].default)
end
function M.resetPiece()
    local piece=M.selected and M.byKey[M.selected]
    if not piece or not M.active then return end
    reset(piece)
    M.refresh()
end
function M.resetAll()
    if not M.active then return end
    for _,piece in ipairs(M.pieces) do reset(piece) end
    M.refresh()
end
function M.filter(name)
    if name~="Frames" and name~="Panels" and name~="All" then return end
    M.view=name
    local c=core()
    if c and M.active then pcall(c.ShowMovePanels17,c,name~="Frames") end
    M.refresh()
end

-- The faint grid: lines as far apart as the snap setting (never closer than 16 px).
function M.drawGrid()
    local g=M.grid
    local d=M.host and M.host.draft
    local step=math.max(1,d and d.values.snap or 0)
    if step<8 then step=32 end
    while step<16 do step=step*2 end
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local a=accent()
    local n=0
    local function line(x,y,lw,lh)
        n=n+1
        local t=g.lines[n]
        if not t then
            t=U.rect(g,0,0,1,1,a,"BACKGROUND")
            g.lines[n]=t
        end
        t:SetSize(lw,lh)
        L.place(t,g,x,y)
        paint(t,a,.08)
        t:Show()
    end
    for x=step,w,step do line(x,0,1,h) end
    for y=step,h,step do line(0,y,w,1) end
    for i=n+1,#g.lines do g.lines[i]:Hide() end
    g:Show()
end
function M.toggleGrid()
    if not M.active then return end
    M.gridOn=not M.gridOn
    if M.gridOn then M.drawGrid() else M.grid:Hide() end
    M.readout()
end

-- The frames -----------------------------------------------------------------------------------------------------------
local function build()
    if M.bar then return end
    local g=U.box(UIParent,nil,nil,1,1)
    g:SetAllPoints(UIParent)
    g:SetFrameStrata("FULLSCREEN")
    if g.SetFrameLevel then g:SetFrameLevel(1) end
    g:EnableMouse(false)
    g.lines={}
    g:Hide()
    M.grid=g
    M.list[#M.list+1]=g
    local bar=U.panel(900,104)
    M.bar=bar
    M.list[#M.list+1]=bar
    bar:ClearAllPoints()
    bar:SetPoint("TOP",UIParent,"TOP",0,-8)
    bar:SetFrameStrata("FULLSCREEN_DIALOG")
    U.paint(bar.fill,{.03,.05,.085},.92)
    bar.readout=U.label(bar,14,8,250,40,"","readout")
    local arrows={{"<",-1,0},{">",1,0},{"^",0,-1},{"v",0,1}}
    for i,a in ipairs(arrows) do
        U.button(bar,268+(i-1)*46,8,42,40,a[1],function() M.nudge(a[2],a[3]) end)
    end
    bar.snap=U.button(bar,456,8,104,40,T("Snap"),function()
        if M.host and M.host.draft then S.next(M.host.draft,"snap",1) M.refresh() end
    end)
    bar.grid=U.button(bar,566,8,70,40,T("Grid"),function() M.toggleGrid() end)
    bar.resetPiece=U.button(bar,642,8,120,40,T("Reset piece"),function() M.resetPiece() end)
    bar.resetAll=U.button(bar,768,8,118,40,T("Reset all"),function() M.resetAll() end)
    bar.chips={}
    for i,name in ipairs({"All","Frames","Panels"}) do
        local key="Move filter: "..name     -- (its own words: "Frames" alone already means windows elsewhere)
        local caption=T(key)
        local b=U.button(bar,14+(i-1)*84,56,80,40,caption==key and name or caption,function() M.filter(name) end)
        b.uiKind="link"
        bar.chips[name]=b
    end
    bar.note=U.label(bar,270,56,380,40,"","small",{.78,.84,.92})
    bar.discard=U.button(bar,658,56,110,40,T("Discard"),function() if M.host then M.host.finish(false) end end)
    bar.discard.uiKind="secondary"
    bar.review=U.button(bar,776,56,110,40,T("Review"),function() if M.host then M.host.finish(true) end end)
    bar.review.uiKind="primary"
    -- Keys: only while Move is open. Arrows nudge, Escape ends (the draft waits in Review), all others go on to the game.
    local k=CreateFrame("Frame",nil,UIParent)
    M.keyFrame=k
    M.list[#M.list+1]=k
    k:Hide()
    k:SetScript("OnKeyDown",function(self,key)
        if not M.active then return end
        local arrow=({LEFT={-1,0},RIGHT={1,0},UP={0,-1},DOWN={0,1}})[key]
        local mine=arrow~=nil or key=="ESCAPE"
        if self.SetPropagateKeyboardInput and not C.locked() then pcall(self.SetPropagateKeyboardInput,self,not mine) end
        if key=="ESCAPE" then
            if M.host then M.host.finish(true) end
        elseif arrow then M.nudge(arrow[1],arrow[2]) end
    end)
    -- A fight starting ends Move, keeping the draft.
    k:SetScript("OnEvent",function(_,event)
        if event=="PLAYER_REGEN_DISABLED" and M.active then
            local host=M.host
            if host and host.pause then host.pause() else M.close(true) end
        end
    end)
end
-- The real 17.0 frames, a little faded while their handles are over them (plain frames only: nothing secure).
local function fade(on)
    local list={F.units and F.units.root,F.raid and F.raid.root}
    -- (17.0 in Fantasy Glass UI: clickable party and raid frames) the party and raid cards sit in secure buttons: each card
    if F.units and F.units.partyCards then F.units.partyCards(function(card) list[#list+1]=card end) end
    for _,card in ipairs(F.raid and F.raid.all or {}) do list[#list+1]=card end
    for _,f in ipairs(list) do
        if type(f)=="table" and type(f.SetAlpha)=="function" then pcall(f.SetAlpha,f,on and .45 or 1) end
    end
end
function M.frames() return M.list end
-- host: {draft=<the studio's draft>, finish=function(keep) (Review: true; Discard: false), pause=function() (a fight)}.
function M.open(host)
    if M.active or C.locked() or type(host)~="table" or type(host.draft)~="table" then return false end
    if F.testMode and F.testMode.active then F.testMode.stop() end   -- (17.0 in Fantasy Glass UI: test mode) Move takes its place
    build()
    M.host=host
    M.before={}
    for k in pairs(M.keys) do M.before[k]=host.draft.values[k] end
    local c=core()
    if places(c) then
        local ok,snap=pcall(c.PanelPlaces17,c)
        M.panelsBefore=ok and type(snap)=="table" and snap or nil
    end
    M.active=true
    M.view="All"
    M.selected,M.note=nil,nil
    for _,name in ipairs({"All","Panels"}) do if c then M.bar.chips[name]:Show() else M.bar.chips[name]:Hide() end end
    if not c then M.view="Frames" end
    U.fit(M.bar)
    M.bar:Show()
    local k=M.keyFrame
    k:Show()
    if k.EnableKeyboard then pcall(k.EnableKeyboard,k,true) end
    if k.SetPropagateKeyboardInput then pcall(k.SetPropagateKeyboardInput,k,true) end
    k:RegisterEvent("PLAYER_REGEN_DISABLED")
    fade(true)
    M.refresh()
    if c then pcall(c.MovePanels17,c,true) end
    return true
end
-- Ends Move. keep false: every piece goes back to where it stood when Move opened (the rest of the draft stays).
function M.close(keep)
    local was=M.active
    M.active=false
    if was and keep==false and M.host and M.before then
        for k,v in pairs(M.before) do M.host.draft.values[k]=v end
    end
    for _,h in pairs(M.handles) do
        h:StopMovingOrSizing()
        h.hovered,h.startLeft,h.startTop=nil,nil,nil
        h:Hide()
    end
    if M.grid then M.grid:Hide() end
    M.gridOn=nil
    if M.bar then M.bar:Hide() end
    local k=M.keyFrame
    if k then
        k:UnregisterEvent("PLAYER_REGEN_DISABLED")
        if k.EnableKeyboard then pcall(k.EnableKeyboard,k,false) end
        k:Hide()
    end
    if was then
        fade(false)
        local c=core()
        if c then pcall(c.MovePanels17,c,false) end
        local snap,d=M.panelsBefore,M.host and M.host.draft
        if snap and places(c) then
            if keep==false then
                pcall(c.RestorePanels17,c,snap,"putting the panels back")
            elseif type(d)=="table" and d.panels==nil then
                local ok,same=pcall(c.SamePanelPlaces17,c,snap)
                if ok and same==false then d.panels=snap end      -- (the first Move on this draft keeps its note)
            end
        end
    end
    M.host,M.before,M.selected,M.panelsBefore=nil,nil,nil,nil
    return was
end
-- /fgui move again: ends Move, the draft waiting in Review.
function M.toggle()
    if M.active and M.host then M.host.finish(true) return true end
    return false
end
-- (17.0 in Fantasy Glass UI: previews show you) a roster or target change while Move is open redraws its samples
F.preview.watch(function() if M.active then M.refresh() end end)
