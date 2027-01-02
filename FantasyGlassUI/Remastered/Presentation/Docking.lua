local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local L=F.layout
function L.separate(a,b)
    return not a or not b or a.x+a.w+8<=b.x or a.y+a.h+8<=b.y
        or b.x+b.w+8<=a.x or b.y+b.h+8<=a.y
end
local function bounds(v,sw,sh)
    local form=L.forms[v.layout] or {}
    local e=math.max(16,v.edge)
    return math.max(form.left or 0,e),e+(v.reserveTop or 0),sw-math.max(form.right or 0,e),sh-e-(v.reserveBottom or 0)
end
-- HUD has priority. Try the requested dock, then legal alternatives. A hidden
-- surface reserves no region. All coordinates are in the same UIParent space.
local function candidate(name,l,t,r,b,w,h,lead,roster)
    local x,y=l,t
    if name=="Top right" then x=r-w
    elseif name=="Bottom left" then y=b-h
    elseif name=="Bottom right" then x,y=r-w,b-h
    elseif name=="Inset" then x,y=math.max(24,l),math.max(t,180)
    elseif name=="Below roster" and roster then y=roster.y+roster.h+8
    elseif name~="Top left" then
        if not lead then return end
        x=math.min(r-w,math.max(l,lead.x+(lead.w-w)/2))
        y=math.min(b-h,math.max(t,lead.y+(lead.h-h)/2))
        if name=="Left" then x=lead.x-w-8
        elseif name=="Right" then x=lead.x+lead.w+8
        elseif name=="Above" then y=lead.y-h-8
        elseif name=="Below" then y=lead.y+lead.h+8
        else return end
    end
    local a={x=x,y=y,w=w,h=h,dock=name}
    if x>=l and y>=t and x+w<=r and y+h<=b and L.separate(a,lead) and L.separate(a,roster) then return a end
end
-- On an axis-aligned display, an available box can slide to a display or
-- companion edge. At most six positions per axis for two occupied regions.
local function free(l,t,r,b,w,h,lead,roster)
    if w>r-l or h>b-t then return end
    local xs,ys={l,r-w},{t,b-h}
    local function edges(a)
        if not a then return end
        xs[#xs+1]=a.x-w-8 xs[#xs+1]=a.x+a.w+8
        ys[#ys+1]=a.y-h-8 ys[#ys+1]=a.y+a.h+8
    end
    edges(lead) edges(roster)
    for _,y in ipairs(ys) do
        for _,x in ipairs(xs) do
            local a={x=x,y=y,w=w,h=h,dock="Free space",fallback=true}
            if x>=l and y>=t and x+w<=r and y+h<=b and L.separate(a,lead) and L.separate(a,roster) then return a end
        end
    end
end
function L.field(v,sw,sh,height,lead,roster)
    local l,t,r,b=bounds(v,sw,sh)
    for _,dock in ipairs({v.fieldDock,"Inset","Top left","Top right","Bottom left","Bottom right",
            "Left","Right","Above","Below","Below roster"}) do
        local box=candidate(dock,l,t,r,b,360,height,lead,roster)
        if box then box.fallback=v.fieldDock~="Auto" and dock~=v.fieldDock return box end
    end
    if v.flexDock then return free(l,t,r,b,360,height,lead,roster) end
end
local function dockRoster(v,sw,sh,n,lead,groups)
    if n<1 or n>40 or n%1~=0 then return end
    local width=math.max(160,math.ceil(v.font*1.32))
    if v.raidCues then width=math.max(width,math.ceil(v.font*1.68),224) end
    local base,line=L.groupMetrics(v)
    local height=base+(v.groupDetail and line or 0)
    local l,t,r,b=bounds(v,sw,sh)
    -- Each band reserves a left label and an independent row for a verified
    -- subgroup. Preview without identifiers uses full groups of five.
    local bandReason
    if v.raidOrder=="Bands" then
        local counts,rows={},{}
        local widest=0
        for i=1,n do
            local k=groups and groups[i] or (not groups and math.ceil(i/5))
            if not F.finite(k) or k%1~=0 or k<1 or k>8 or (counts[k] or 0)>=5 then
                bandReason="Subgroups unavailable"
                break
            end
            counts[k]=(counts[k] or 0)+1
            widest=math.max(widest,counts[k])
        end
        if not bandReason then
            for k=1,8 do if counts[k] then rows[#rows+1]=k end end
            local gutter=math.max(38,math.ceil(v.font*.32))
            if v.bandMetric and v.bandMetric~="Off" then gutter=math.max(65,math.ceil(v.font*.5)) end
            local w,h=gutter+widest*(width+6)-6,#rows*(height+10)-10
            if w<=r-l and h<=b-t then
                for _,dock in ipairs({v.raidDock,"Top left","Top right","Bottom left","Bottom right","Above","Below"}) do
                    local a=candidate(dock,l,t,r,b,w,h,lead)
                    if a then
                        a.columns,a.width,a.height=widest,width,height
                        a.bands,a.gutter=rows,gutter
                        a.fallback=v.raidDock~="Auto" and dock~=v.raidDock
                        return a
                    end
                end
            end
            if v.flexDock then
                local a=free(l,t,r,b,w,h,lead)
                if a then
                    a.columns,a.width,a.height=widest,width,height
                    a.bands,a.gutter=rows,gutter
                    return a
                end
            end
            bandReason="Subgroup rows do not fit"
        end
    end
    local maxColumns=math.min(v.raidColumns,n,math.floor((r-l+6)/(width+6)))
    for _,dock in ipairs({v.raidDock,"Top left","Top right","Bottom left","Bottom right","Above","Below"}) do
        for cols=maxColumns,1,-1 do
            local w,h=cols*(width+6)-6,math.ceil(n/cols)*(height+6)-6
            if h>b-t then break end
            local a=candidate(dock,l,t,r,b,w,h,lead)
            if a then
                a.columns,a.width,a.height=cols,width,height
                if bandReason then a.adjustment=bandReason..". Using compact grid." end
                a.fallback=v.raidDock~="Auto" and dock~=v.raidDock
                return a
            end
        end
    end
    if v.flexDock then
        local function try(cols)
            local w,h=cols*(width+6)-6,math.ceil(n/cols)*(height+6)-6
            local a=free(l,t,r,b,w,h,lead)
            if a then
                a.columns,a.width,a.height=cols,width,height
                if bandReason then a.adjustment=bandReason..". Using compact grid."
                elseif cols>v.raidColumns then a.adjustment="Additional raid columns" end
                return a
            end
        end
        for cols=maxColumns,1,-1 do local a=try(cols) if a then return a end end
        for cols=maxColumns+1,math.min(n,10) do local a=try(cols) if a then return a end end
    end
end
-- (17.0 in Fantasy Glass UI: one Move for everything) raidDX/raidDY move the roster from where its dock puts it
-- (Move mode), held on the screen; the dock, its fallbacks and its fit are chosen as before.
function L.roster(v,sw,sh,n,lead,groups)
    local a=dockRoster(v,sw,sh,n,lead,groups)
    if a then
        a.x=a.x+L.hold(v.raidDX,a.x,a.w,sw)
        a.y=a.y+L.hold(v.raidDY,a.y,a.h,sh)
    end
    return a
end
function L.fieldHeight(v)
    local rows=(v.guideStep and 3 or 0)+(v.showPin and 2 or 0)+(v.guide and 1 or 0)+(v.item>0 and 1 or 0)
        +(v.routeGuide and 4 or 0)+2*(v.watchCount or 0)+(v.pinDirection and 2 or 0)+(v.signals~="Off" and 2 or 0)
    if rows==0 then return end
    return math.max(96,rows*(F.style.forView(v).size+7)+18)
end
function L.simulate(v,w,h,n)
    local out={warnings={}}
    local function record(key,label,rect)
        out[key]=rect
        local warning=not rect and "hidden" or rect.adjustment or rect.reflow and "bar reflowed" or rect.clamped and "moved inside margin" or rect.fallback and "alternate dock"
        if warning then out.warnings[#out.warnings+1]=label.." · "..warning end
    end
    if v.hud then record("lead","HUD",L.plan(v,w,h,n==0 and v.party and 4 or 0)) end
    if v.raid and n>0 then record("raid","Raid",L.roster(v,w,h,n,out.lead)) end
    local height=L.fieldHeight(v)
    if height then record("field","Field",L.field(v,w,h,height,out.lead,out.raid)) end
    return out
end
