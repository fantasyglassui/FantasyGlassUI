local F=_G.FantasyGlassUI17
if not F then return end
-- (17.0 in Fantasy Glass UI: click-casting) The studio page for click-casting on 17.0's party rows and raid cells
-- (Gameplay/Clicks.lua). A grid of the mouse buttons (Left, Right, Middle, Button 4, Button 5) by modifier (none,
-- Shift, Ctrl, Alt); pick a cell, then pick what it does: Target, Menu, Remove, or one of the player's known helpful
-- spells from the spell book (F.clicks.spells). Each spec keeps its own list (clickSpec1-4); clickCast turns them on.
-- 16.x's click-casting list (Combat tab) can be brought over, spell names only. Nothing applies until Review saves
-- it, and the buttons change out of combat only (the game's rule); the page closes when a fight begins.
local W,U,T,S=F.workspace,F.ui,F.T,F.settings
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.clickView=B
local p,draw
local BUTTONS={"Left button","Right button","Middle button","Button 4","Button 5"}
local MODS={{"","No modifier"},{"s","Shift"},{"c","Ctrl"},{"a","Alt"}}
local ROWS=8
local keys={"clickCast","clickSpec1","clickSpec2","clickSpec3","clickSpec4"}
local function stage()
    for _,k in ipairs(keys) do S.edit(W.hub.draft,k,B.work.values[k]) end
end
-- The list as a string, always in the same order (button, then modifier).
local function write()
    local out={}
    for b=1,5 do
        for _,m in ipairs(MODS) do
            local e=B.map[m[1]..b]
            if e then
                local v=e.kind=="target" and "target" or e.kind=="menu" and "menu" or e.kind=="macro" and "m:"..e.value or tostring(e.value)
                out[#out+1]=m[1]..b.."="..v
            end
        end
    end
    local ok=S.edit(B.work,"clickSpec"..B.spec,table.concat(out,";"))
    if not ok then p.note:SetText(T("That binding cannot be saved.")) end
end
local function load()
    B.map={}
    for _,e in ipairs(S.clickList(B.work.values["clickSpec"..B.spec]) or {}) do B.map[e.key]=e end
end
local function set(entry)
    if entry then entry.key=B.sel entry.mod=B.sel:sub(1,-2) entry.button=tonumber(B.sel:sub(-1)) end
    B.map[B.sel]=entry
    write()
    draw()
end
local function cellName(key)
    local mod=key:sub(1,-2)
    local label=T(BUTTONS[tonumber(key:sub(-1))])
    for _,m in ipairs(MODS) do if m[1]==mod and mod~="" then return T(m[2]).." + "..label end end
    return label
end
-- Brings 16.x's list over (ns.db.clickCast: {mod="shift", button=1, spell="Renew"}), where the cell is still free.
local function bring()
    local ns=rawget(_G,"FantasyGlassUI")
    local old=type(ns)=="table" and type(ns.db)=="table" and ns.db.clickCast
    local added=0
    for _,e in ipairs(type(old)=="table" and old or {}) do
        local mod=type(e)=="table" and ({[""]="",shift="s",ctrl="c",alt="a"})[e.mod or ""]
        local button=type(e)=="table" and tonumber(e.button)
        if mod and button and type(e.spell)=="string" then
            local list=S.clickList(mod..button.."="..e.spell)
            local one=list and list[1]
            if one and not B.map[one.key] then B.map[one.key]=one added=added+1 end
        end
    end
    write()
    draw()
    p.note:SetText(added>0 and string.format(T("%d bindings brought over from 16.x."),added) or T("Nothing to bring over from 16.x."))
end
draw=function()
    local v=B.work.values
    p.power.caption:SetText(T("Click-casting").."   "..T(v.clickCast and "On" or "Off"))
    p.power:highlight(v.clickCast==true)
    p.specButton.caption:SetText(string.format(T("Spec %d"),B.spec)..(B.spec==F.clicks.spec() and "  ("..T("current")..")" or ""))
    for _,cell in ipairs(p.cells) do
        local e=B.map[cell.key]
        cell.value:SetText(e and F.clicks.describe(e) or (cell.key=="1" and T("Target") or cell.key=="2" and T("Menu") or "—"))
        cell.value:SetTextColor(unpack(e and amber or muted))
        cell:highlight(cell.key==B.sel)
    end
    p.detail:SetText(cellName(B.sel).."   >   "..(B.map[B.sel] and F.clicks.describe(B.map[B.sel]) or T("Not set")))
    local pages=math.max(1,math.ceil(#B.spells/ROWS))
    B.page=math.min(math.max(1,B.page),pages)
    p.pageLabel:SetText(B.page.." / "..pages)
    for i,row in ipairs(p.spells) do
        local s=B.spells[(B.page-1)*ROWS+i]
        row.spell=s
        if s then row.caption:SetText(s.name.."     #"..s.id) row:Show() else row:Hide() end
    end
    local sel=B.map[B.sel]
    local note
    if #B.spells==0 then note=T("No helpful spells in your spell book to list.")
    elseif B.sel=="1" and sel and sel.kind~="target" then note=T("A plain left click no longer targets. A modifier is usually the better choice.")
    elseif B.sel=="2" and sel and sel.kind~="menu" then note=T("A plain right click no longer opens the menu. A modifier is usually the better choice.")
    elseif not v.clickCast then note=T("Click-casting is off: clicks target and open the menu. Turn it on to use these.")
    else note=T("Changes apply out of combat. Each spec keeps its own bindings.") end
    p.note:SetText(note)
end
local function build()
    p=U.panel(1120,704) B.panel=p
    F.art.heading(p,422,T("Click-casting"),"masthead")
    p.power=U.button(p,456,16,220,44,"",function() S.next(B.work,"clickCast") draw() end)
    p.specButton=U.button(p,687,16,176,44,"",function() B.spec=B.spec%4+1 load() draw() end)
    p.review=U.previewButton(p,874,16,110,44,T("Review"),function() stage() W.back("Review") end)
    p.cancel=U.button(p,995,16,101,44,T("Cancel"),function() W.back("Layout") end)
    p.cells={}
    for c,name in ipairs(BUTTONS) do U.label(p,120+(c-1)*104,82,98,34,T(name),"lead",muted,"CENTER") end
    for r,m in ipairs(MODS) do
        U.label(p,24,122+(r-1)*66,92,60,T(m[2]),"lead",muted)
        for c=1,5 do
            local b=U.button(p,120+(c-1)*104,122+(r-1)*66,98,60,"",function(self) B.sel=self.key draw() end)
            b.key=m[1]..c
            b.value=U.label(b,4,0,90,60,"","label",amber,"CENTER")
            p.cells[#p.cells+1]=b
        end
    end
    p.detail=U.label(p,24,396,610,44,"","entry")
    U.label(p,660,82,436,34,T("Spell book"),"lead",muted)
    U.button(p,660,122,140,46,T("Target"),function() set({kind="target"}) end)
    U.button(p,808,122,140,46,T("Menu"),function() set({kind="menu"}) end)
    U.button(p,956,122,140,46,T("Remove"),function() set(nil) end)
    p.spells={}
    for i=1,ROWS do
        local b=U.button(p,660,180+(i-1)*48,436,42,"",function(self) if self.spell then set({kind="spell",value=self.spell.id}) end end)
        p.spells[i]=b
    end
    U.button(p,660,570,140,42,T("Previous"),function() B.page=B.page-1 draw() end)
    p.pageLabel=U.label(p,808,570,140,42,"","copy",muted,"CENTER")
    U.button(p,956,570,140,42,T("Next"),function() B.page=B.page+1 draw() end)
    U.button(p,660,624,436,46,T("Bring over 16.x bindings"),bring)
    p.note=U.label(p,24,452,610,120,"","copy",muted)
end
function B.open(hub)
    if not p then build() end
    B.work=F.copy(hub.draft)
    B.spec=F.clicks.spec()
    B.sel,B.page="s1",1
    B.spells=F.clicks.spells()
    load()
    F.art.panel(p,F.style.forView(S.effective(B.work.values)))
    draw()
end
function B.release() B.work,B.map,B.spells=nil,nil,nil end
-- (end click-casting)
