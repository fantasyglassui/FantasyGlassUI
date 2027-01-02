local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local U,C,R,L=F.ui,F.client,F.runtime,F.layout
local M={rows={}}
F.readouts=M
local types={ROGUE={"ComboPoints","Combo"},DRUID={"ComboPoints","Combo"},PALADIN={"HolyPower","Holy"},
    MAGE={"ArcaneCharges","Arcane"},MONK={"Chi","Chi"},EVOKER={"Essence","Essence"},WARLOCK={"SoulShards","Shards"}}
local function field(t,k,unavailable)
    if type(t)~="table" or C.hidden(t) then return end
    local ok,v=pcall(function() return t[k] end)
    if ok and not C.hidden(v) then return v end
    return unavailable
end
local function whole(n,maximum)
    return F.finite(n) and n>=0 and n<=maximum and math.floor(n)==n
end
function M.observePoints()
    if C.get(UnitExists,"player")~=true then return end
    local resource=types[F.vitality.class("player")]
    if not resource then return end
    local key=field(Enum and Enum.PowerType,resource[1])
    if not whole(key,128) then return end
    local max=C.number(UnitPowerMax,"player",key)
    local n=C.number(UnitPower,"player",key)
    if not whole(max,10) or max<1 or not whole(n,max) then return end
    return {name=resource[2],value=n,max=max}
end
function M.pointStrip(parent,w,h)
    local p=U.box(parent,nil,nil,w,h)
    p:EnableMouse(false)
    p.caption=U.label(p,4,0,122,h,"",14)
    p.ticks={}
    p.marker=U.rect(p,0,0,3,h,{1,.77,.32},"OVERLAY")
    p.marker:Hide()
    p.track=U.rect(p,0,0,1,1,{.15,.18,.23},"BORDER")
    for i=1,10 do p.ticks[i]=U.rect(p,0,8,1,8,{1,1,1},"ARTWORK") end
    return p
end
local dim={.15,.18,.23}
local cueColour={1,.77,.32}
function M.threshold(r,v)
    local goal=v["goal"..r.name]
    if not goal or goal<1 or goal>r.max then return end
    if v.pointRule=="Exact" then return goal,r.value==goal end
    if v.pointRule=="At most" then return goal,r.value<=goal end
    return goal,r.value>=goal
end
function M.drawPoints(p,r,s,v)
    p:Hide()
    p.marker:Hide()
    if not r then return end
    local max,n=r.max,r.value
    local goal,hit=M.threshold(r,v)
    local cue=v.pointCue=="Full" and n==max or v.pointCue=="One short" and n==max-1 or v.pointCue=="Empty" and n==0
    if goal then cue=hit end
    local total=p:GetWidth()-134
    local h=p:GetHeight()
    local line=h>24 and 14 or 8
    local gap=v.pointGap
    local width=math.floor((total-(max-1)*gap)/max)
    if width<4 then return end
    local gem=v.pointShape=="Gems" and s.rims and width>=10
    local path=gem and "Interface\\AddOns\\FantasyGlassUI\\Resources\\"..s.design:lower():gsub(" ","_")
    local continuous=v.pointShape=="Continuous"
    if continuous then
        L.place(p.track,p,128,math.floor((h-line)/2))
        p.track:SetSize(total,line) p.track:Show()
    else p.track:Hide() end
    for i,t in ipairs(p.ticks) do
        if i>max or continuous and (i>1 or n==0) then
            t:Hide()
        else
            local idx=v.pointReverse and max-i or i-1
            local x,w,high=128+idx*(width+gap),width,line
            if continuous then
                w=math.max(1,math.floor(total*n/max))
                x=v.pointReverse and 128+total-w or 128
            end
            local active=continuous or i<=n
            local image=false
            if gem then
                local size=math.min(width,2*(h-3))
                if t:SetTexture(path)~=false then
                    image=true
                    t.gem=true
                    if active then t:SetVertexColor(1,1,1) else t:SetVertexColor(.27,.30,.36) end
                    x,w,high=x+math.floor((width-size)/2),size,math.floor(size/2)
                end
            end
            if not image then
                if t.gem then t:SetVertexColor(1,1,1) t.gem=nil end
                U.paint(t,active and (cue and cueColour or s.accent) or dim)
            end
            L.place(t,p,x,math.floor((h-high)/2))
            t:SetSize(w,high) t:Show()
        end
    end
    if goal then
        local centre=continuous and (goal-.5)*total/max or (goal-1)*(width+gap)+width/2
        local x=v.pointReverse and total-centre or centre
        L.place(p.marker,p,128+math.floor(x)-2,1)
        p.marker:SetSize(5,math.max(3,math.floor((h-line)/2)-2))
        U.paint(p.marker,hit and cueColour or s.light)
        p.marker:Show()
    end
    local numbers=n.." / "..max
    local label=v.pointText=="Name" and F.T(r.name) or v.pointText=="Numbers" and numbers or F.T(r.name).."   "..numbers
    p.caption:SetText((cue and "! " or "")..label)
    p.caption:SetTextColor(unpack(cue and cueColour or s.light))
    p:Show()
end
-- (17.0 in Fantasy Glass UI: secret amounts) When the client hides the points (secret values), the strip is one
-- StatusBar over the track that takes them as they are, as 16.x's combo bar does, and the game writes the
-- numbers. Single gems, goals and cues need a count or a comparison, so they stand aside.
local function hiddenPoints(p,s,v)
    if p.secretBar then p.secretBar:Hide() end
    if C.get(UnitExists,"player")~=true then return end
    local resource=types[F.vitality.class("player")]
    if not resource then return end
    local key=field(Enum and Enum.PowerType,resource[1])
    if not whole(key,128) then return end
    local raw=F.vitality.raw
    local hidCap,max=raw(UnitPowerMax,"player",key)
    local hidNow,n=raw(UnitPower,"player",key)
    if not hidCap and not hidNow then return end
    if not (hidCap or whole(max,10) and max>=1) or not (hidNow or whole(n,10)) then return end
    if not p.secretBar then
        local bar=CreateFrame("StatusBar",nil,p)
        bar:SetFrameLevel(p:GetFrameLevel()+1)
        bar:EnableMouse(false)
        p.secretBar=bar
    end
    local bar=p.secretBar
    local total,h=p:GetWidth()-134,p:GetHeight()
    local line=h>24 and 14 or 8
    if total<4 then return end
    for _,t in ipairs(p.ticks) do t:Hide() end
    L.place(p.track,p,128,math.floor((h-line)/2))
    p.track:SetSize(total,line) p.track:Show()
    L.place(bar,p,128,math.floor((h-line)/2))
    bar:SetSize(total,line)
    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    bar:SetStatusBarColor(s.accent[1],s.accent[2],s.accent[3],1)
    bar:SetReverseFill(v.pointReverse and true or false)
    if not pcall(function() bar:SetMinMaxValues(0,max) bar:SetValue(n) end) then return end
    bar:Show()
    local name=F.T(resource[2])
    local written=v.pointText~="Name" and pcall(function()
        if v.pointText=="Numbers" then p.caption:SetFormattedText("%d / %d",n,max)
        else p.caption:SetFormattedText("%s   %d / %d",name,n,max) end
    end)
    if not written then p.caption:SetText(name) end
    p.caption:SetTextColor(unpack(s.light))
    p:Show()
end
function M.power()
    if not M.strip then return end
    if not M.plan or not F.current.resources then M.strip:Hide() return end
    local r=M.observePoints()
    M.drawPoints(M.strip,r,M.style,F.current)
    if r then
        if M.strip.secretBar then M.strip.secretBar:Hide() end
    else hiddenPoints(M.strip,M.style,F.current) end  -- (17.0 in Fantasy Glass UI: secret amounts)
end
local function reset(cell)
    cell:Hide()
    cell.finish=nil
    cell.pin:Hide() cell.badge:Hide() cell.rank:Hide() cell.rank:SetText("")
    cell.icon:SetTexture(nil)
    cell.kind=nil
    cell.time:SetText("")
    cell.count:SetText("")
end
local function clear(row)
    row:Hide()
    for _,c in ipairs(row.cells) do reset(c) end
end
local function paint()
    local ticking=false
    local now=C.number(GetTime)
    for unit,row in pairs(M.rows) do
        if row:IsShown() then
            local any,expired=false,false
            for _,b in ipairs(row.cells) do
                if b.finish then
                    if not now or now>=b.finish then reset(b) expired=true
                    else
                        ticking=true
                        local text=M.timer(b.finish-now,F.current)
                        if b.time:GetText()~=text then b.time:SetText(text) end
                    end
                end
                if b:IsShown() then any=true end
            end
            if not any then row:Hide() end
            if expired and now and M.plan then
                local token=unit
                R.schedule(R.owners.Units,"auraStrip/"..token,1,function() M.auras(token) end)
            end
        end
    end
    if not ticking and M.clock then M.clock:SetScript("OnUpdate",nil) M.timing=nil end
    if ticking and not M.timing then
        M.clock=M.clock or CreateFrame("Frame",nil,F.units.root)
        M.timing=true
        local elapsed=0
        M.clock:SetScript("OnUpdate",function(_,dt)
            elapsed=elapsed+dt
            if elapsed>=.2 then elapsed=0 paint() end
        end)
    end
end
local function create(parent)
    local row=U.box(parent,nil,nil,288,46)
    row:EnableMouse(false)
    row.cells={}
    row.label=U.label(row,2,0,64,44,"",12,{.8,.91,1})
    for i=1,5 do
        local b=U.box(row,66+(i-1)*44,0,40,45)
        U.rect(b,0,0,40,45,{.012,.025,.04})
        b.icon=b:CreateTexture(nil,"ARTWORK")
        b.icon:SetSize(28,28)
        L.place(b.icon,b,6,1)
        b.icon:SetTexCoord(.08,.92,.08,.92)   -- (17.0 in Fantasy Glass UI: icons that match, the raw square's edge cropped)
        b.pin=U.rect(b,1,2,3,25,{1,.83,.33},"OVERLAY")
        b.pin:Hide()
        b.badge=U.rect(b,4,0,14,15,{.01,.02,.04},"OVERLAY") b.badge:Hide()
        b.rank=U.label(b,4,0,14,15,"",13,{1,1,1},"CENTER") b.rank:Hide()
        b.time=U.label(b,0,29,40,16,"",12,nil,"CENTER")
        b.count=U.label(b,0,6,38,22,"",14,{1,.87,.42},"RIGHT")
        row.cells[i]=b
    end
    return row
end
local function eligible(unit)
    local v=F.current.auraView
    return v=="Both" or v=="Target" and unit=="target" or v=="Player" and unit=="player"
end
-- Return only normalised, readable facts. Never keep references to client aura tables.
function M.scan(unit,v,examples,all)
    local records={}
    if unit~="target" and unit~="player" then return records end
    local query=C.method(C_UnitAuras,"GetAuraDataByIndex")
    if not examples and (type(query)~="function" or C.get(UnitExists,unit)~=true) then return records end
    local now=C.number(GetTime)
    local filter=unit=="player" and "HELPFUL" or "HARMFUL"
    local limit=v.auraCount
    local priority=v.auraPriority or "Off"
    local ranks
    if priority~="Off" then
        ranks={}
        for pos,id in ipairs(F.settings.spellList(v.auraList) or {}) do ranks[id]=pos end
    end
    local simple=v.auraOrder=="Index" and v.auraPin==0 and priority~="First"
    for i=1,12 do
        local r
        if examples then r=examples[i] else r=C.get(query,unit,i,filter) end
        if type(r)~="table" then break end
        local icon=field(r,"icon")
        local valid=(whole(icon,2147483647) and icon>0) or F.clean(icon,256)
        local count=field(r,"applications")
        if not whole(count,999) then count=nil end
        local expires,rate=field(r,"expirationTime"),field(r,"timeMod",false)
        local timed=now and F.finite(expires) and expires>0 and (rate==nil or rate==1)
        local source=field(r,"sourceUnit")
        local mine=source=="player"
        local include=v.auraFilter=="All" or v.auraFilter=="Timed" and timed or
            v.auraFilter=="Stacked" and count and count>1 or v.auraFilter=="Mine" and mine
        if unit=="target" and v.targetMine and not mine then include=false end
        if valid and include and (not timed or expires>now) then
            local id=field(r,"spellId")
            if not whole(id,2147483647) or id==0 then id=nil end
            local rank=ranks and ranks[id]
            if priority~="Only" or rank then
                local name=all and field(r,"name")
                local kind=field(r,"dispelName")   -- (a readable kind only: its border's meaning colour)
                records[#records+1]={index=i,icon=icon,spell=id,own=mine,stacks=count,rank=rank,
                    finish=timed and expires or nil,pinned=id~=nil and id==v.auraPin,
                    name=F.clean(name,128) and name or nil,kind=F.clean(kind,32) and kind or nil}
                if simple and not all and #records==limit then break end
            end
        end
    end
    if not simple then
        table.sort(records,function(a,b)
            if a.pinned~=b.pinned then return a.pinned end
            if priority=="First" and a.rank~=b.rank then return (a.rank or 9)<(b.rank or 9) end
            if v.auraOrder=="Ending" and a.finish~=b.finish then return (a.finish or math.huge)<(b.finish or math.huge) end
            if v.auraOrder=="Mine" and a.own~=b.own then return a.own end
            if v.auraOrder=="Stacks" and (a.stacks or 0)~=(b.stacks or 0) then return (a.stacks or 0)>(b.stacks or 0) end
            return a.index<b.index
        end)
    end
    return records
end
function M.timer(left,v)
    local n=math.ceil(left)
    local urgent=v.auraUrgency>0 and left<=v.auraUrgency
    if v.auraClock=="Off" then return urgent and "!" or "" end
    local value=n>=60 and v.auraClock=="Auto" and math.ceil(n/60).."m" or n>9999 and "9999+" or tostring(n)
    return (urgent and "!" or "")..value
end
-- (17.0 in Fantasy Glass UI: icons that match) An aura's border: the design's aura ring (auraTrim, with rims), or a
-- thin edge in the design's accent round the icon; a debuff of a known kind in its meaning colour (colour vision).
local white={1,1,1}
function M.border(cell,s,ink)
    if cell.trim and cell.trim:IsShown() then
        local c=ink or white
        cell.trim:SetVertexColor(c[1],c[2],c[3],1)
    end
    if cell.edge17 then for _,e in ipairs(cell.edge17) do U.paint(e,ink or s.accent,ink and 1 or .6) end end
end
function M.edge(cell,s,shown)
    if not shown then
        if cell.edge17 then for _,e in ipairs(cell.edge17) do e:Hide() end end
        return
    end
    if not cell.edge17 then
        cell.edge17={U.rect(cell,5,0,30,1,s.accent,"OVERLAY"),U.rect(cell,5,29,30,1,s.accent,"OVERLAY"),
            U.rect(cell,5,0,1,30,s.accent,"OVERLAY"),U.rect(cell,34,0,1,30,s.accent,"OVERLAY")}
    end
    for _,e in ipairs(cell.edge17) do e:Show() end
end
local function ink(unit,kind)
    if unit~="target" or not kind then return nil end
    local typical=F.units and F.units.effectInk and F.units.effectInk[kind]
    local m=F.style and F.style.meaning
    if m then return m("debuff",kind,nil,typical) end
    return typical
end
function M.auras(unit)
    local row=M.rows[unit]
    if not row then return end
    clear(row)
    if not M.plan or not eligible(unit) then paint() return end
    local list=M.scan(unit,F.current)
    for i=1,math.min(#list,F.current.auraCount) do
        local r,b=list[i],row.cells[i]
        b.icon:SetTexture(r.icon)
        if r.stacks and r.stacks>1 then b.count:SetText(tostring(r.stacks)) end
        b.finish=r.finish
        b.kind=r.kind
        if M.style then M.border(b,M.style,ink(unit,r.kind)) end
        if r.rank then b.badge:Show() b.rank:SetText(tostring(r.rank)) b.rank:Show() end
        if r.pinned then b.pin:Show() end
        b:Show()
    end
    if #list>0 then row:Show() end
    paint()
end
function M.invalidate(owner,unit)
    local row=M.rows[unit]
    if row and M.plan and eligible(unit) then
        -- (17.0 speed) an aura burst: the row is already cleared and its redraw queued for this frame
        if owner.jobs and owner.jobs["auraStrip/"..unit] and not row:IsShown() then return end
        clear(row)
        paint()
        R.schedule(owner,"auraStrip/"..unit,1,function() M.auras(unit) end)
    end
end
function M.stop()
    M.plan,M.style,M.timing=nil,nil,nil
    for _,row in pairs(M.rows) do clear(row) end
    if M.strip then M.strip:Hide() end
    if M.clock then M.clock:SetScript("OnUpdate",nil) end
end
function M.arrange(plan,s)
    local root=F.units.root
    M.plan,M.style=plan,s
    if F.current.resources then
        if not M.strip then
            M.strip=M.pointStrip(root,320,24)
        end
        L.place(M.strip,root,plan.px,plan.resourceY)
        M.strip:SetWidth(plan.span)
        M.power()
    end
    for _,unit in ipairs({"player","target"}) do
        if eligible(unit) then
            local row=M.rows[unit] or create(root)
            M.rows[unit]=row
            row.label:SetText(unit=="player" and F.T("Buffs") or F.T("Debuffs"))
            L.place(row,root,unit=="target" and plan.tx or plan.px,unit=="player" and plan.buffY or plan.debuffY)
            for _,cell in ipairs(row.cells) do
                local ring=F.art.layer(cell,"trim",F.current.auraTrim and s.rims and s.path.."aura_ring",3,0,34,30,.92,"OVERLAY")
                M.edge(cell,s,not ring)   -- (no ring: a thin edge in the design's colour)
            end
            M.auras(unit)
        end
    end
end
