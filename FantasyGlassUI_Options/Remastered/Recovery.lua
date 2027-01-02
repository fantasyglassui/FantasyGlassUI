local F=_G.FantasyGlassUI17
if not F then return end
local U,W,T,S,D=F.ui,F.workspace,F.T,F.settings,F.store
local B={}
F.recoveryView=B
local p,draw
local muted={.71,.82,.94}
local groups={"Appearance","Placement","Comfort","Readouts","Field"}
local placement={}
for _,id in ipairs({"reserveTop","reserveBottom","flexDock","layout","anchor","offsetX","offsetY","leadX","leadY","targetX","targetY","pairMode",
    "pairGap","frameWidth","frameHeight","snap","edge","fieldDock","raidDock","raidColumns","barColumns",
    "barAlign","barDock","barSize","barGap","plateDock"}) do placement[id]=true end
local function category(def)
    local k=def.id
    if k=="combatTrace" or k=="encounterNotes" or k=="pointLog" then return end
    if placement[k] then return 2 end
    if k=="motion" or def.group=="Comfort" then return 3 end
    if def.group=="Studio" or k=="design" then return 1 end
    if def.group=="Field" then return 5 end
    return 4
end
local function source(i,list)
    if i<=3 then return list and list[i] and list[i].prefs end
    if not D.row then return end
    if i==4 then return D.row.point end
    return D.row.undo
end
B.category,B.readSource,B.groups=category,source,groups
local function propose()
    local list=D.points()
    if B.character~=F.character or B.revision~=F.revision or F.client.character()~=B.character
        or not B.snapshot or source(B.index,list)~=B.source then return end
    local point=list and list[B.index]
    if not S.validate(B.source) or (point and point.origin)~=B.origin then return end
    for _,def in ipairs(S.ordered) do if B.source[def.id]~=B.snapshot[def.id] then return end end
    local d=F.copy(W.hub.draft)
    local counts={0,0,0,0,0}
    local changes={}
    local changedExperience=false
    for _,def in ipairs(S.ordered) do
        local key=def.id
        local group=category(def)
        local before,after=d.values[key],B.snapshot[key]
        if group and D.pointHasField(point,def) and after~=nil and before~=after then
            counts[group]=counts[group]+1
            if B.enabled[group] then
                if not S.valid(key,after) then return end
                d.values[key]=after
                if S.experienceFields[key] then changedExperience=true end
                changes[#changes+1]=T(def.label).."    "..S.display(key,before).."  >  "..S.display(key,after)
            end
        end
    end
    -- Mixed category selections must not claim to be an unchanged preset.
    if changedExperience or d.values.experience~=W.hub.draft.values.experience then
        for key in pairs(S.experienceFields) do
            if d.values[key]~=B.snapshot[key] then d.values.experience="Custom" break end
        end
    end
    return d,counts,changes
end
local function selectPoint(i)
    B.index,B.pending,B.page=i,false,1
    B.list=D.points()
    B.source=source(i,B.list)
    B.origin=B.list and B.list[i] and B.list[i].origin
    B.snapshot=B.source and S.validate(B.source) and F.copy(B.source) or nil
    B.enabled={true,true,false,false,false}
    draw()
end
draw=function()
    local d,counts,changes=propose()
    local count=changes and #changes or 0
    local point=B.list and B.list[B.index]
    for i,b in ipairs(p.slots) do
        local item=source(i,B.list)
        b:highlight(B.index==i)
        b.sub:SetText(item and S.validate(item) and ((item.design or "—").."   /   "..(item.layout or "—")) or "—")
    end
    for i,b in ipairs(p.options) do
        b:highlight(B.enabled[i])
        b.caption:SetText(T(groups[i]).."   "..(counts and counts[i] or 0))
    end
    p.capture.caption:SetText(T(B.pending and "Confirm replace" or point and "Replace point" or "Save point"))
    if B.index<=3 and B.list then p.capture:Show() else p.capture:Hide() end
    local at=point and point.at
    local now=F.client.number(time)
    local age=at and now and now>=at and "    /    "..math.floor((now-at)/60).." min ago" or ""
    p.title:SetText((point and "Revision "..point.rev..age.."    /    " or "")..count.." selected changes")
    B.pages=math.max(1,math.ceil(count/5))
    B.page=math.max(1,math.min(B.page,B.pages))
    for i,b in ipairs(p.lines) do
        b:SetText(changes and changes[(B.page-1)*5+i] or "")
    end
    p.page:SetText(B.page.." / "..B.pages)
    if count>0 then p.review:Show() else p.review:Hide() end
    local message="Choose sections, then review in the Hub. Recording preferences are kept."
    if B.pending then message="Replace this point with the current saved settings? Draft edits are excluded."
    elseif not B.list and B.index<=3 then message="Unreadable recovery library. Original records retained."
    elseif not B.source then message=B.index<=3 and "Empty slot. Save point captures applied settings only." or "No saved settings in this source."
    elseif not d then message="Settings or source changed. Reopen the workspace." end
    p.note:SetText(message)
end
local function capture()
    if B.index>3 or not B.list then return end
    local entry=B.list[B.index]
    if entry and not B.pending then B.pending=true draw() return end
    local ok,why=D.putPoint(B.index,entry,W.hub.draft,B.pending)
    B.pending=false
    if ok then
        selectPoint(B.index)
        p.note:SetText("Saved point "..B.index..". Pending edits, Undo and the original checkpoint are unchanged.")
    else draw() p.note:SetText(why) end
end
local function build()
    p=U.panel(1096,664)
    B.panel=p
    F.art.heading(p,447,T("Recovery points"),"masthead")
    p.character=U.label(p,457,14,399,48,"","copy",muted,"RIGHT")
    p.fields=U.button(p,873,16,199,44,T("Restore fields"),function()
        W.open(W.hub,F.restoreView,tostring(B.index))
    end)
    p.slots,p.options,p.lines={},{},{}
    for i,name in ipairs({"Point 1","Point 2","Point 3","Checkpoint","Undo"}) do
        local index=i
        local b=U.button(p,24,91+(i-1)*85,295,76,"",function() selectPoint(index) end)
        b.caption:SetHeight(36)
        b.caption:SetText(T(name))
        b.sub=U.label(b,8,35,279,31,"","label",muted,"CENTER")
        p.slots[i]=b
    end
    for i=1,5 do
        local index=i
        p.options[i]=U.button(p,341+(i-1)*148,91,140,55,"",function()
            B.pending,B.page=false,1
            B.enabled[index]=not B.enabled[index]
            draw()
        end)
    end
    U.rect(p,341,161,732,348,{.012,.026,.049})
    p.title=U.label(p,359,169,700,46,"","section")
    for i=1,5 do p.lines[i]=U.label(p,359,218+(i-1)*42,692,40,"","copy",muted) end
    p.prev=U.button(p,359,445,130,44,T("Previous"),function() B.pending=false B.page=B.page-1 draw() end)
    p.page=U.label(p,496,445,104,44,"","lead",muted,"CENTER")
    p.next=U.button(p,605,445,124,44,T("Next"),function() B.pending=false B.page=B.page+1 draw() end)
    p.capture=U.button(p,820,445,233,44,"",capture)
    p.note=U.label(p,26,518,1044,52,"","copy")
    p.back=U.button(p,24,585,151,48,T("Back"),function() W.back("Home") end)
    U.label(p,197,575,638,65,"Personal settings only. Guides, collections, specialist records and files on disk require a separate backup.","lead",muted)
    p.review=U.button(p,847,585,226,48,T("Review"),function()
        local d,_,changes=propose()
        if not d or #changes==0 then draw() return end
        W.hub.draft.values=d.values
        W.back("Review")
    end)
end
function B.open(hub)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    B.character,B.revision=F.character,F.revision
    p.character:SetText(F.character.."    /    r"..F.revision)
    selectPoint(1)
end
function B.release()
    B.snapshot,B.source,B.list,B.pending,B.character=nil,nil,nil,nil,nil
    p.character:SetText("")
    for _,b in ipairs(p.lines) do b:SetText("") end
    for _,b in ipairs(p.slots) do b.sub:SetText("") end
end
