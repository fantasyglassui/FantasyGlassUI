local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.restoreView=B
local D,V=F.store,F.recoveryView
local labels={"Point 1","Point 2","Point 3","Checkpoint","Undo"}
local p,draw,selectSource
-- Moving just one member of the fitted pair can invalidate a placement.
local linked={}
for _,k in ipairs({"layout","anchor","offsetX","offsetY","leadX","leadY","targetX","targetY","pairMode","pairGap","frameWidth","frameHeight"}) do linked[k]=true end
local function choose(key,on)
    for _,r in ipairs(B.rows) do
        if r.key==key or linked[key] and linked[r.key] then B.checked[r.key]=on or nil end
    end
end
local function proposal()
    local list=D.points()
    local src=V.readSource(B.slot,list)
    local point=list and list[B.slot]
    if (point and point.origin)~=B.origin then return end
    if not B.snapshot or B.source~=src or not S.validate(src) or B.rev~=F.revision
        or B.char~=F.character or C.character()~=B.char or C.locked() or F.safe then return end
    local d=F.copy(W.hub.draft)
    local n=0
    for _,def in ipairs(S.ordered) do
        local k=def.id
        if B.snapshot[k]~=src[k] or B.start[k]~=d.values[k] then return end
        if B.checked[k] then
            if not V.category(def) or not D.pointHasField(point,def) or k=="experience" or not S.edit(d,k,src[k]) then return end
            n=n+1
        end
    end
    if S.validate(d.values) then return d,n end
end
local function clearRow(b)
    b:Hide() b.key=nil
    for _,v in ipairs(b.cells) do v:SetText("") end
end
draw=function()
    local d,n=proposal()
    B.filter={}
    for _,r in ipairs(B.rows) do
        if B.group==0 or B.group==r.group then B.filter[#B.filter+1]=r end
    end
    p.slot.caption:SetText(T(labels[B.slot]))
    p.group.caption:SetText(T(V.groups[B.group] or "All"))
    local pages=math.max(1,math.ceil(#B.filter/7))
    p.page:SetText(B.page.." / "..pages)
    if d and B.page>1 then p.prev:Show() else p.prev:Hide() end
    if d and B.page<pages then p.next:Show() else p.next:Hide() end
    for i,b in ipairs(p.rows) do
        local r=B.filter[(B.page-1)*7+i]
        if d and r then
            local key=r.key
            b.key=key
            b.cells[1]:SetText(T(B.checked[key] and "Yes" or "No"))
            b.cells[2]:SetText(T(r.label)..(linked[key] and "  *" or ""))
            b.cells[3]:SetText(T(S.display(key,B.start[key])))
            b.cells[4]:SetText(T(S.display(key,B.snapshot[key])))
            b:highlight(B.checked[key]) b:Show()
        else clearRow(b) end
    end
    if n and n>0 then p.review:Show() else p.review:Hide() end
    if d and #B.filter>0 then p.select:Show() else p.select:Hide() end
    p.note:SetText(not d and (B.snapshot and "Source or draft changed. Reopen the comparison." or "No usable point here. Choose another source or save a recovery point.")
        or #B.filter==0 and "No differences in this group."
        or n.." / "..#B.rows.." selected across groups.   * Pair placement changes together. Experience edits use Custom.")
end
selectSource=function(slot)
    B.slot,B.page,B.group=slot,1,0
    B.start,B.rev,B.char=F.copy(W.hub.draft.values),F.revision,F.character
    local list=D.points()
    B.source=V.readSource(slot,list)
    local point=list and list[slot]
    B.origin=point and point.origin
    B.snapshot=S.validate(B.source) and F.copy(B.source) or nil
    B.rows,B.checked={},{}
    if B.snapshot then
        for _,def in ipairs(S.ordered) do
            local k,group=def.id,V.category(def)
            local v=B.snapshot[k]
            if group and D.pointHasField(point,def) and k~="experience" and v~=nil and B.start[k]~=v then
                B.rows[#B.rows+1]={key=k,label=def.label,group=group}
            end
        end
    end
    draw()
end
local function build()
    p=U.panel(1112,680) B.panel=p
    F.art.heading(p,377,T("Restore fields"),"masthead")
    p.slot=U.button(p,415,16,181,44,"",function() selectSource(B.slot%5+1) end)
    p.slot.helpText="Switch between three points, Checkpoint and Undo. Changing source clears your selection."
    p.group=U.button(p,607,16,173,44,"",function() B.group,B.page=(B.group+1)%6,1 draw() end)
    p.reset=U.button(p,791,16,146,44,T("Clear"),function() B.checked={} draw() end)
    p.back=U.button(p,948,16,140,44,T("Back"),function() W.open(W.hub,V) end)
    local cols={{"Use",17,78},{"Setting",106,372},{"Current draft",490,266},{"Saved value",771,278}}
    for _,v in ipairs(cols) do U.label(p,24+v[2],81,v[3],36,T(v[1]),"copy",muted) end
    p.rows={}
    for i=1,7 do
        local b=U.button(p,24,126+(i-1)*58,1064,51,"",function(self)
            if self.key then choose(self.key,not B.checked[self.key]) draw() end
        end)
        b.cells={}
        for j,v in ipairs(cols) do b.cells[j]=U.label(b,v[2],0,v[3],51,"","entry",j==4 and amber or nil) end
        p.rows[i]=b
    end
    p.note=U.label(p,24,535,1064,50,"","copy",muted)
    p.prev=U.button(p,24,602,145,48,T("Previous"),function() B.page=B.page-1 draw() end)
    p.page=U.label(p,181,602,100,48,"","entry",nil,"CENTER")
    p.next=U.button(p,292,602,131,48,T("Next"),function() B.page=B.page+1 draw() end)
    p.select=U.button(p,498,602,298,48,T("Select filtered"),function()
        for _,r in ipairs(B.filter) do choose(r.key,true) end
        draw()
    end)
    p.review=U.button(p,836,602,252,48,T("Review"),function()
        local d,n=proposal()
        if not d or n==0 then return draw() end
        W.hub.draft.values=d.values W.back("Review")
    end)
end
function B.open(hub,args)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    local slot=tonumber(args)
    selectSource(slot and labels[slot] and slot or 1)
end
function B.release()
    B.start,B.checked,B.source,B.snapshot,B.rows,B.filter,B.char=nil,nil,nil,nil,nil,nil,nil
    for _,b in ipairs(p.rows) do clearRow(b) end
end
