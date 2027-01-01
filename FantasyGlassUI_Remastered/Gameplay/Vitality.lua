local _,F=...
if F~=_G.FantasyGlassUI17 then return end
local V,C={},F.client
F.vitality=V
local emblems="Interface\\AddOns\\FantasyGlassUI\\Media\\emblem\\"
local classes={}
for token in ("HUNTER PRIEST MAGE WARLOCK ROGUE DRUID MONK WARRIOR DEATHKNIGHT SHAMAN PALADIN EVOKER DEMONHUNTER"):gmatch("%S+") do
    classes[token]=true
end
function V.class(unit)
    if type(UnitClass)~="function" then return end
    local ok,_,class=pcall(UnitClass,unit)
    if ok and not C.hidden(class) and classes[class] then return class end
end
local function setImage(image,asset)
    local ok,result=pcall(image.SetTexture,image,asset)
    return ok and not C.hidden(result) and result~=false
end
local function seal(card,image)
    image:SetTexCoord(0,1,0,1)
    if setImage(image,F.style.root..card.sampleArt) then image:Show() else image:Hide() end
end
-- (17.0 in Fantasy Glass UI) The class picture is Fantasy Glass UI's own medallion (the core's emblem: a glass
-- disc, the class's moving sigil in the class colour, a breathing glow), cut to the portrait's opening. It
-- replaced a single still cell of the sigil sheet on a pale seal, which read badly (the user, 1 January 2027).
local function medal(card,p,class)
    local core=rawget(_G,"FantasyGlassUI")
    if type(core)~="table" or type(core.CreateEmblem)~="function" then return false end
    if not p.medal then
        local ok,m=pcall(core.CreateEmblem,core,p)
        if not ok or type(m)~="table" then return false end
        p.medal=m
    end
    local m=p.medal
    local colours=rawget(_G,"RAID_CLASS_COLORS")
    local c=type(colours)=="table" and colours[class] or nil
    local r,g,b=1,1,1
    if type(c)=="table" and F.finite(c.r) then r,g,b=c.r,c.g,c.b end
    pcall(function()
        if card.opening=="Diamond" or card.opening==nil then m:FillShape(p,"diamond",p:GetWidth()) else m:FillShape(nil,nil,nil,0) end
        m:SetClass(class,r,g,b)
    end)
    m:Show()
    return true
end
local function nomedal(p) if p.medal then p.medal:Hide() end end
function V.picture(card,model,unit)
    if not card.showPortrait or not card.portraitDirty then return end
    local p=card.portrait
    nomedal(p)
    card.shownSource="Seal"
    -- Reset the crop even when a failing portrait API has already changed it.
    p.image:SetTexCoord(0,1,0,1)
    p.image:Show()
    if card.source=="Seal" and p.seal then
        if not setImage(p.image,p.seal) then seal(card,p.image) end
    elseif card.source=="Class" and p.canPicture then
        local class=model.class
        if unit then class=V.class(unit) end
        if class and classes[class] and medal(card,p,class) then
            p.image:Hide()                                  -- (the medallion stands in for the picture)
            card.shownSource="Class"
        elseif class and classes[class] and setImage(p.image,emblems..class.."_"..card.family:lower()) then
            -- Each class sheet contains sixteen 64px cells in a 4 by 4 grid.
            -- Use one static emblem with a texel inset to avoid adjacent cells.
            p.image:SetTexCoord(65/256,127/256,129/256,191/256)
            card.shownSource="Class"
        else seal(card,p.image) end
    elseif card.source=="Portrait" and not unit and card.previewMira and p.canPicture then
        if setImage(p.image,F.finishUI.root.."Mira") then
            local inset=card.crop=="Close" and .09 or 0
            p.image:SetTexCoord(inset,1-inset,inset,1-inset)
            card.shownSource="Sample"
        else seal(card,p.image) end
    elseif card.source=="Portrait" and unit and p.canPicture and type(SetPortraitTexture)=="function" then
        local ok,result=pcall(SetPortraitTexture,p.image,unit)
        if ok and not C.hidden(result) and result~=false then
            local inset=({Full=0,Standard=.12,Close=.22})[card.crop] or .12
            p.image:SetTexCoord(inset,1-inset,inset,1-inset)
            card.shownSource="Portrait"
        else seal(card,p.image) end
    else seal(card,p.image) end
    card.portraitDirty=false
end

-- All supplemental amounts are independently observed. Absorbs are not extra HP.
function V.health(unit,model,values)
    local v=values or F.current
    local current,cap=C.number(UnitHealth,unit),C.number(UnitHealthMax,unit)
    if not cap or cap<=0 or model.state then return end
    if current and current>=0 then
        model.hp=math.min(current/cap,1)
        model.value,model.maximum=current,cap
        if v.forecast then
            local incoming=C.number(UnitGetIncomingHeals,unit)
            if incoming and incoming>=0 then
                local gap=math.max(0,cap-current)
                model.incoming=math.min(incoming,gap)/cap
                model.excess=math.max(0,incoming-gap)
            end
        end
    end
    if v.shields then
        local shields=C.number(UnitGetTotalAbsorbs,unit)
        if shields and shields>=0 then model.shield=math.min(1,shields/cap) end
    end
end
local function compact(n)
    if n>=1e9 then return string.format("%.1fB",n/1e9) end
    if n>=1e6 then return string.format("%.1fM",n/1e6) end
    if n>=1e4 then return string.format("%.0fk",n/1000) end
    return tostring(math.floor(n+.5))
end
function V.label(m,mode)
    if m.state then return F.T(m.state) end
    if not m.hp then return "—" end
    if mode=="Current" then return m.value and compact(m.value) or "—" end
    if mode=="Deficit" then
        if not m.maximum or not m.value then return "—" end
        local delta=math.max(0,m.maximum-m.value)
        return delta>0 and "-"..compact(delta) or "0"
    end
    if mode=="Missing %" then
        local delta=math.floor(100*(1-m.hp)+.5)
        return delta>0 and "-"..delta.."%" or "0%"
    end
    return math.floor(100*m.hp+.5).."%"
end
-- Absorbs are a separate pool. Never add them to the heal estimate.
function V.projection(m)
    if m.state or not F.finite(m.hp) or not F.finite(m.incoming) or m.incoming<0 then return end
    local expected=math.min(1,m.hp+m.incoming)
    return expected,1-expected
end
function V.amount(m,mode,forecast)
    if m.state or forecast~="Projected" and forecast~="Remaining" then return V.label(m,mode) end
    local expected,left=V.projection(m)
    if not expected then return "—" end
    if forecast=="Projected" then return "~"..math.floor(100*expected+.5).."%" end
    local gap=math.ceil(100*left-1e-9)
    return gap>0 and "-"..gap.."%" or "0%"
end
local roles={TANK="T",HEALER="H",DAMAGER="D"}
-- Four reusable ticks. The threshold follows the chosen growth direction.
function V.ticks(f,v,band,origin,y,height)
    if f.healthGuides then for _,line in ipairs(f.healthGuides) do line:Hide() end end
    if not v.healthTicks or v.healthTicks=="Off" then return end
    f.healthGuides=f.healthGuides or {}
    local function tick(i,percent,critical)
        local width=critical and 3 or 1
        local step=(f.growLeft and 100-percent or percent)/100
        local x=origin+math.floor(band*step-width*.5+.5)
        local colour=critical and {1,.73,.31} or {.01,.02,.03}
        local line=f.healthGuides[i] or F.ui.rect(f,x,y,width,height,colour,"OVERLAY")
        f.healthGuides[i]=line
        F.layout.place(line,f,x,y)
        line:SetSize(width,height)
        F.ui.paint(line,colour,critical and 1 or .78)
        line:Show()
    end
    if v.healthTicks~="Low" then for i=1,3 do tick(i,i*25,false) end end
    if v.healthTicks~="Quarters" and v.low>0 then tick(4,v.low,true) end
end
function V.healthText(m,limit)
    if m.state then return F.T(m.state) end
    if not m.hp then return F.T("Unknown") end
    local low=limit>0 and m.hp<=limit/100
    local text=low and F.T("Low") or F.T("Health")
    if m.hp==1 then return F.T("Full health") end
    return text.."  /  "..V.label(m,"Missing %")
end
-- Geometry and texture selection only run on layout changes.
function V.surface(f,v,s,band,x,y,h)
    local U,L=F.ui,F.layout
    f.surface,f.cue,f.limit="Solid",v.healthCue,v.low
    f.ink,f.tint=s.light,s.accent
    f.lastLow=nil
    f.hp:SetTexCoord(0,1,0,1)
    f.hp:SetVertexColor(1,1,1,1)
    U.paint(f.hp,s.accent)
    if v.healthSurface=="Family" and not s.clean then
        if f.sleek and f.hp:SetTexture("Interface\\AddOns\\FantasyGlassUI\\Frames\\bar_"..s.design:lower():gsub(" ","_"))~=false then
            f.surface="Family"
            f.tint={1,1,1}
        elseif f.hp:SetTexture(F.art.media.."bar_"..s.family:lower())~=false then
            f.surface="Family"
            f.hp:SetVertexColor(unpack(s.accent))
        else U.paint(f.hp,s.accent) end
    elseif v.healthSurface=="Faceted" and s.rims and h>=8 then
        local file="Interface\\AddOns\\FantasyGlassUI\\Vitality\\"..s.design:lower():gsub(" ","_")
        if f.hp:SetTexture(file)~=false then f.surface="Faceted" else U.paint(f.hp,s.accent) end
    end
    if f.dividers then for _,t in ipairs(f.dividers) do t:Hide() end end
    if v.healthSurface=="Banded" and band>=100 then
        f.surface="Banded"
        f.dividers=f.dividers or {}
        for i=1,9 do
            local t=f.dividers[i] or U.rect(f,0,0,2,h,{.02,.04,.07},"OVERLAY")
            f.dividers[i]=t
            L.place(t,f,x+math.floor(i*band/10)-1,y)
            t:SetHeight(h) t:Show()
        end
    end
    if v.healthEdge then
        f.cursor=f.cursor or U.rect(f,0,0,3,h,{1,1,1},"OVERLAY")
        f.cursor:SetHeight(h)
    end
    if f.cursor then f.cursor:Hide() end
    f.showCursor=v.healthEdge
end
local function segment(f,m,t,start,amount,y)
    if m.state or not amount or amount<=0 or not start then t:Hide() return end
    local band=t==f.power and f.powerBand or f.band
    local origin=t==f.power and f.powerOrigin or f.origin
    -- A forecast can end on a fractional pixel. Never back it over
    -- the measured health fill just to get a full pixel of width.
    local space=(1-start)*band
    if space<=0 then t:Hide() return end
    local w=math.min(space,math.max(1,amount*band))
    local x=f.growLeft and band-start*band-w or start*band
    F.layout.place(t,f,origin+math.max(0,math.min(band-w,x)),y)
    t:SetWidth(w)
    t:Show()
end
function V.draw(f,m)
    local role=f.roles and roles[m.role]
    if f.roleFile and f.roleShown~=m.role then
        local visible=role and f.roleIcon:SetTexture(f.roleFile..m.role:lower())~=false
        local inset=visible and f.roleSize or 0
        F.layout.place(f.name,f,f.nameX+(f.mirrorText and 0 or inset),f.labelTop)
        f.name:SetWidth(f.labelWidth-inset)
        if visible then f.roleIcon:Show() else f.roleIcon:Hide() end
        f.roleShown=m.role
    end
    if f.roleFile and f.roleMode=="Emblem" and f.roleIcon:IsShown() then role=nil end
    local low=f.cue and f.cue~="Off" and not m.state and m.hp and f.limit>0 and m.hp<=f.limit/100 or false
    f.name:SetText((low and "! " or "")..(role and "["..role.."]  " or "")..m.name)
    if f.lastLow~=low and f.ink then
        f.lastLow=low
        local warn=low and f.cue=="Mark and colour"
        f.amount:SetTextColor(unpack(warn and {1,.81,.47} or f.ink))
        if f.surface=="Faceted" then
            if warn then f.hp:SetVertexColor(1,.60,.54) else f.hp:SetVertexColor(1,1,1) end
        elseif f.surface=="Family" then f.hp:SetVertexColor(unpack(warn and {1,.49,.24} or f.tint))
        else F.ui.paint(f.hp,warn and {1,.49,.24} or f.tint) end
    end
    f.amount:SetText(V.amount(m,f.hpMode,f.forecastText))
    segment(f,m,f.hp,0,m.hp,f.bandY)
    if f.cursor then f.cursor:Hide() end
    if not m.state and m.hp and m.hp>0 then
        local ratio=math.min(m.hp,1)
        if f.surface=="Faceted" then
            if f.growLeft then f.hp:SetTexCoord(1-ratio,1,0,1)
            else f.hp:SetTexCoord(0,ratio,0,1) end
        end
        if f.showCursor then
            local x=math.floor(f.band*(f.growLeft and 1-ratio or ratio))-1
            F.layout.place(f.cursor,f,f.origin+math.max(0,math.min(f.band-3,x)),f.bandY)
            f.cursor:Show()
        end
    end
    segment(f,m,f.absorb,0,m.shield,f.bandY)
    segment(f,m,f.estimate,m.hp,f.prediction and m.incoming,f.bandY)
    segment(f,m,f.power,0,m.power,f.powerY)
    F.starcut.update(f,m)
end
