local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local V,C={},F.client
F.vitality=V
-- (17.0 in Fantasy Glass UI: colour vision) a meaning colour for colorVision (Style.lua); the call site's own colour without it
local function meaning(kind,key,v,typical) local m=F.style and F.style.meaning if m then return m(kind,key,v,typical) end return typical end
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
    elseif card.source=="Portrait" and (unit or card.previewUnit) and p.canPicture and type(SetPortraitTexture)=="function" then
        -- (17.0 in Fantasy Glass UI: previews show you) a studio preview of a real person: their own portrait
        local ok,result=pcall(SetPortraitTexture,p.image,unit or card.previewUnit)
        if ok and not C.hidden(result) and result~=false then
            local inset=({Full=0,Standard=.12,Close=.22})[card.crop] or .12
            p.image:SetTexCoord(inset,1-inset,inset,1-inset)
            card.shownSource="Portrait"
        else seal(card,p.image) end
    else seal(card,p.image) end
    card.portraitDirty=false
end

-- (17.0 in Fantasy Glass UI: secret amounts) On WoW Forever the game hides health, power and absorb amounts
-- from add-ons (secret values). They may be kept and handed to the game, but never compared, counted or used
-- to size a texture, so C.number reads them as nil. raw() hands back such an amount as it is, with true, for the
-- card's StatusBar fills (V.fills) and the game's own text writers, as 16.x's frames do.
local function raw(fn,...)
    if type(fn)~="function" then return false end
    local ok,value=pcall(fn,...)
    if not ok then return false end
    return C.hidden(value),value
end
V.raw=raw
-- A hidden amount, or a plain one the bar can take. Never a comparison on the hidden one.
local function usable(hidden,value,positive)
    if hidden then return true end
    return F.finite(value) and (value>0 or not positive and value>=0)
end
local function hiddenHealth(unit,model,v)
    local hidNow,now=raw(UnitHealth,unit)
    local hidCap,cap=raw(UnitHealthMax,unit)
    if not hidNow and not hidCap then return false end
    if usable(hidNow,now) and usable(hidCap,cap,true) then
        model.hiddenHealth,model.unit=true,unit
        model.secretHealth,model.secretHealthMax=now,cap
        if v.shields then
            local hidShield,shield=raw(UnitGetTotalAbsorbs,unit)
            if usable(hidShield,shield) then model.hiddenShield,model.secretShield=true,shield end
        end
    end
    return true
end
function V.hiddenPower(unit,model)
    local hidNow,now=raw(UnitPower,unit)
    local hidCap,cap=raw(UnitPowerMax,unit)
    if (hidNow or hidCap) and usable(hidNow,now) and usable(hidCap,cap,true) then
        model.hiddenPower,model.secretPower,model.secretPowerMax=true,now,cap
    end
end
-- All supplemental amounts are independently observed. Absorbs are not extra HP.
function V.health(unit,model,values)
    local v=values or F.current
    local current,cap=C.number(UnitHealth,unit),C.number(UnitHealthMax,unit)
    if (not current or not cap) and not model.state and hiddenHealth(unit,model,v) then return end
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
        local colour=critical and meaning("health","low",v,{1,.73,.31}) or {.01,.02,.03}   -- (17.0 in Fantasy Glass UI: colour vision)
        local line=f.healthGuides[i] or F.ui.rect(f.lift or f,x,y,width,height,colour,"OVERLAY")  -- (17.0 in Fantasy Glass UI: over a StatusBar fill)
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
    if m.hiddenHealth then return F.T("Health") end      -- (17.0 in Fantasy Glass UI: a hidden amount has no low or missing share)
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
    f.meaningValues=v                                     -- (17.0 in Fantasy Glass UI: colour vision) a preview's own choice
    f.ink,f.tint=s.light,s.accent
    f.lastLow=nil
    f.hp:SetTexCoord(0,1,0,1)
    f.hp:SetVertexColor(1,1,1,1)
    U.paint(f.hp,s.accent)
    -- (17.0 in Fantasy Glass UI: secret amounts) The look is noted for the StatusBar fill that stands in for f.hp.
    f.hpFile,f.hpColour=nil,s.accent
    if v.healthSurface=="Family" and not s.clean then
        local design="Interface\\AddOns\\FantasyGlassUI\\Frames\\bar_"..s.design:lower():gsub(" ","_")
        local family=F.art.media.."bar_"..s.family:lower()
        if f.sleek and f.hp:SetTexture(design)~=false then
            f.surface="Family"
            f.tint={1,1,1}
            f.hpFile,f.hpColour=design,f.tint
        elseif f.hp:SetTexture(family)~=false then
            f.surface="Family"
            f.hp:SetVertexColor(unpack(s.accent))
            f.hpFile=family
        else U.paint(f.hp,s.accent) end
    elseif v.healthSurface=="Faceted" and s.rims and h>=8 then
        local file="Interface\\AddOns\\FantasyGlassUI\\Vitality\\"..s.design:lower():gsub(" ","_")
        if f.hp:SetTexture(file)~=false then f.surface="Faceted" f.hpFile,f.hpColour=file,{1,1,1} else U.paint(f.hp,s.accent) end
    end
    if f.dividers then for _,t in ipairs(f.dividers) do t:Hide() end end
    if v.healthSurface=="Banded" and band>=100 then
        f.surface="Banded"
        f.dividers=f.dividers or {}
        for i=1,9 do
            local t=f.dividers[i] or U.rect(f.lift or f,0,0,2,h,{.02,.04,.07},"OVERLAY")   -- (17.0 in Fantasy Glass UI: over a StatusBar fill)
            f.dividers[i]=t
            L.place(t,f,x+math.floor(i*band/10)-1,y)
            t:SetHeight(h) t:Show()
        end
    end
    if v.healthEdge then
        f.cursor=f.cursor or U.rect(f.lift or f,0,0,3,h,{1,1,1},"OVERLAY")   -- (17.0 in Fantasy Glass UI: smooth bars: over a StatusBar fill)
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
-- (17.0 in Fantasy Glass UI: card polish) The name gives way on its line: to the role emblem at its start and to
-- the party status cue at its end (Units.cue). The name is cut first; it never runs under either.
function V.fitName(f)
    -- (17.0 in Fantasy Glass UI: member status) the crown and status icon sit after the role emblem and take room too
    if f.statusSlot and F.group and F.group.statusPlace then F.group.statusPlace(f) end
    local inset,cue=(f.roleInset or 0)+(f.statusInset or 0),f.cueRoom or 0
    F.layout.place(f.name,f,f.nameX+(f.mirrorText and 0 or inset),f.labelTop)
    f.name:SetWidth(math.max(1,(f.labelWidth or f.name:GetWidth())-inset-cue))
end
function V.draw(f,m,unit)
    local ease,trail=V.motion(f.meaningValues or F.current)      -- (17.0 in Fantasy Glass UI: smooth bars)
    if (ease~=nil or trail) and not m.state then V.fills(f) end
    local role=f.roles and roles[m.role]
    if f.roleFile and f.roleShown~=m.role then
        local visible=role and f.roleIcon:SetTexture(f.roleFile..m.role:lower())~=false
        f.roleInset=visible and f.roleSize or 0
        V.fitName(f)
        if visible then f.roleIcon:Show() else f.roleIcon:Hide() end
        f.roleShown=m.role
    end
    if f.roleFile and f.roleMode=="Emblem" and f.roleIcon:IsShown() then role=nil end
    local low=f.cue and f.cue~="Off" and not m.state and m.hp and f.limit>0 and m.hp<=f.limit/100 or false
    local prefix=(low and "! " or "")..(role and "["..role.."]  " or "")
    -- (17.0 in Fantasy Glass UI: previews show you) a studio preview's level after the name; a secret name (a preview
    -- reads names as the game gives them) goes to the game's text writers unjoined
    if m.level or C.hidden(m.name) then
        if prefix=="" and not m.level then f.name:SetText(m.name)
        else f.name:SetFormattedText(m.level and "%s%s   %d" or "%s%s",prefix,m.name,m.level) end
    else f.name:SetText(prefix..m.name) end
    if f.lastLow~=low and f.ink then
        f.lastLow=low
        local warn=low and f.cue=="Mark and colour"
        local view=f.meaningValues                -- (17.0 in Fantasy Glass UI: colour vision)
        f.amount:SetTextColor(unpack(warn and meaning("health","low",view,{1,.81,.47}) or f.ink))
        if f.surface=="Faceted" then
            if warn then f.hp:SetVertexColor(unpack(meaning("health","low",view,{1,.60,.54}))) else f.hp:SetVertexColor(1,1,1) end
        elseif f.surface=="Family" then f.hp:SetVertexColor(unpack(warn and meaning("health","low",view,{1,.49,.24}) or f.tint))
        else F.ui.paint(f.hp,warn and meaning("health","low",view,{1,.49,.24}) or f.tint) end
        if f.hpFill then                                  -- (17.0 in Fantasy Glass UI: smooth bars) the fill wears it too
            local c=warn and meaning("health","low",view,f.surface=="Faceted" and {1,.60,.54} or {1,.49,.24}) or f.hpColour or f.tint or {1,1,1}
            f.hpFill:SetStatusBarColor(c[1],c[2],c[3],1)
        end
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
    V.hiddenDraw(f,m,unit)
    F.starcut.update(f,m)
end

-- (17.0 in Fantasy Glass UI: secret amounts) Hidden amounts are drawn by StatusBar fills, which the game lets
-- take secret values (SetMinMaxValues(0, max); SetValue(current)), the way 16.x's frames draw them. Each fill
-- wears the look of the texture it stands in for and sits where it sits; the card's amount, guides and dividers
-- move to a layer over the fills. Made the first time a card meets a hidden amount, so readable clients never
-- make them. Only what needs arithmetic on the amount stands aside: the heal estimate, the edge cursor, the
-- low cue and the threshold mark.
local WHITE="Interface\\Buttons\\WHITE8X8"
local function fill(f,level)
    local bar=CreateFrame("StatusBar",nil,f)
    bar:SetFrameLevel(f:GetFrameLevel()+level)
    bar:EnableMouse(false)
    bar:SetMinMaxValues(0,1)
    bar:SetValue(0)
    bar:Hide()
    return bar
end
-- (17.0 in Fantasy Glass UI: smooth bars) the damage trail (f.chipFill) sits behind the health fill: levels 1 trail,
-- 2 health and power, 3 shield, 4 the text and marks over them.
function V.fills(f)
    if f.hpFill then return true end
    if f.noFills or type(CreateFrame)~="function" then return false end
    local ok=pcall(function()
        f.chipFill,f.hpFill,f.powerFill,f.absorbFill=fill(f,1),fill(f,2),fill(f,2),fill(f,3)
        local lift=CreateFrame("Frame",nil,f)
        lift:SetAllPoints(f)
        lift:SetFrameLevel(f:GetFrameLevel()+4)
        lift:EnableMouse(false)
        f.lift=lift
        f.amount:SetParent(lift)
        for _,t in ipairs(f.healthGuides or {}) do t:SetParent(lift) end
        for _,t in ipairs(f.dividers or {}) do t:SetParent(lift) end
        if f.cursor then f.cursor:SetParent(lift) end
    end)
    if not ok then
        f.noFills=true
        for _,key in ipairs({"chipFill","hpFill","powerFill","absorbFill"}) do
            if f[key] then f[key]:Hide() end
            f[key]=nil
        end
        return false
    end
    f.lastLow=nil                                          -- (the low colour goes on the new fill at this draw)
    V.dress(f)
    return true
end
local function look(f,bar,file,colour,x,y,w,h)
    F.layout.place(bar,f,x,y)
    bar:SetSize(math.max(1,w),math.max(1,h))
    bar:SetStatusBarTexture(file or WHITE)
    bar:SetStatusBarColor(colour[1],colour[2],colour[3],1)
    bar:SetReverseFill(f.growLeft and true or false)
end
-- Called after every layout of a card that has fills (Units.format), and once when they are made.
function V.dress(f)
    if not f.hpFill or not f.band then return end
    local h=f.hp:GetHeight()
    look(f,f.hpFill,f.hpFile,f.hpColour or f.tint or {1,1,1},f.origin,f.bandY,f.band,h)
    look(f,f.absorbFill,nil,{.95,.96,1},f.origin,f.bandY,f.band,f.absorb:GetHeight())
    look(f,f.powerFill,f.powerFile,f.powerColour or {1,1,1},f.powerOrigin,f.powerY,f.powerBand,f.powerHeight)
    if f.chipFill then                                    -- (17.0 in Fantasy Glass UI: smooth bars) the trail, in a damage tint
        local tint=meaning("health","low",f.meaningValues,{1,.42,.30})
        look(f,f.chipFill,f.hpFile,tint,f.origin,f.bandY,f.band,h)
        f.chipFill:SetStatusBarColor(tint[1],tint[2],tint[3],.85)
    end
end
-- (17.0 in Fantasy Glass UI: smooth bars) Health and power ease to a new value with the game's own StatusBar
-- interpolation (SetValue(value, Enum.StatusBarInterpolation.ExponentialEaseOut), as the game's aura and timeline
-- bars do), never a glide worked out here: the amounts may be secret. The damage trail takes the same value a
-- moment later from one C_Timer per card, reused while it waits, so a big hit leaves a chunk that drains away.
-- Motion "Still" (the reduce-motion choice, plain view, quiet in groups) turns both off. A client without the
-- interpolation draws the bars exactly as before.
local CHIP_DELAY=.5
local function interpolation()
    local kinds=type(Enum)=="table" and Enum.StatusBarInterpolation
    return type(kinds)=="table" and kinds.ExponentialEaseOut or nil
end
-- ease: the interpolation for health and power (nil: they snap); trail: the damage trail is on. Both need the
-- client's interpolation; without it nil,false and nothing changes.
function V.motion(v)
    local e=interpolation()
    if e==nil or type(v)~="table" or v.motion=="Still" then return nil,false end
    return v.barMotion~="Instant" and e or nil,v.damageTrail~=false
end
local function put(bar,value,e)
    if e~=nil then bar:SetValue(value,e) else bar:SetValue(value) end
end
local function feed(bar,on,max,value,e)
    if on and pcall(function()
        local snap=e==nil or not bar:IsShown()
        bar:SetMinMaxValues(0,max)
        put(bar,value,not snap and e or nil)
    end) then bar:Show() else bar:Hide() end
end
-- The waiting trail update: the latest value the health fill was given, eased by the game.
local function chipFire(f)
    f.chipWaiting=false
    local chip=f.chipFill
    if not chip or not chip:IsShown() then return end
    local _,trail=V.motion(f.meaningValues or F.current)
    if not trail then chip:Hide() return end
    pcall(put,chip,f.chipValue,interpolation())
end
-- snap: a new unit, a card coming back, a new scale; the trail starts with the health. A readable rise (a heal)
-- goes up with the health at once; anything else, secret amounts always, waits for the timer.
local function chip(f,on,max,value,e,snap)
    local bar=f.chipFill
    if not bar then return end
    if not on then bar:Hide() f.chipValue=nil return end
    local last=f.chipValue
    f.chipValue=value
    local now=snap or not bar:IsShown()
    local rise=not now and not C.hidden(value) and not C.hidden(last) and F.finite(value) and F.finite(last) and value>=last
    local after=type(C_Timer)=="table" and C_Timer.After
    if not now and not rise and type(after)~="function" then now=true end
    if not pcall(function()
        bar:SetMinMaxValues(0,max)
        if now then put(bar,value) elseif rise then put(bar,value,e) end
    end) then bar:Hide() return end
    bar:Show()
    if now or rise or f.chipWaiting then return end
    f.chipWaiting=true
    f.chipTimer=f.chipTimer or function() chipFire(f) end
    if not pcall(after,CHIP_DELAY,f.chipTimer) then f.chipWaiting=false pcall(put,bar,value) end
end
-- The text for a hidden amount, as 16.x writes it: the game does the sum and the writing.
local function byGame(fs,prefix,value)
    if type(AbbreviateNumbers)=="function" and pcall(function()
        if prefix=="" then fs:SetText(AbbreviateNumbers(value)) else fs:SetFormattedText(prefix.."%s",AbbreviateNumbers(value)) end
    end) then return true end
    return pcall(function() fs:SetFormattedText(prefix.."%d",value) end)
end
local function percent(fs,unit,missing)
    local curve=CurveConstants and (missing and CurveConstants.ReverseTo100 or CurveConstants.ScaleTo100)
    if type(UnitHealthPercent)~="function" or curve==nil then return false end
    return pcall(function() fs:SetFormattedText(missing and "-%.0f%%" or "%.0f%%",UnitHealthPercent(unit,true,curve)) end)
end
function V.hiddenText(fs,m,mode,forecast)
    local unit=m.unit
    local predicted=forecast=="Projected" or forecast=="Remaining"
    if not predicted and mode=="Current" then
        if byGame(fs,"",m.secretHealth) or percent(fs,unit) then return end
    elseif not predicted and mode=="Deficit" then
        local hidden,missing=raw(UnitHealthMissing,unit)
        if (hidden or F.finite(missing)) and byGame(fs,"-",missing) or percent(fs,unit) then return end
    elseif not predicted and mode=="Missing %" then
        if percent(fs,unit,true) or percent(fs,unit) then return end
    elseif percent(fs,unit) then return end
    fs:SetText("")
end
-- (17.0 in Fantasy Glass UI: smooth bars) While the game moves the bars, readable shares (0 to 1) go to the same
-- fills, in place of the sized textures. A new unit, a card coming back or a new scale (a share or an amount) snaps.
function V.hiddenDraw(f,m,unit)
    local ease,trail=V.motion(f.meaningValues or F.current)
    local moving=(ease~=nil or trail) and not m.state
    local hp=not m.state and m.hiddenHealth
    local power=not m.state and m.hiddenPower
    local shareHp=moving and not hp and F.finite(m.hp)
    local sharePower=moving and not power and F.finite(m.power)
    if not hp and not power and not shareHp and not sharePower and not f.hpFill then return end
    if not V.fills(f) then return end
    local key=unit and C.get(UnitGUID,unit) or m.name
    local back=f.IsShown and not f:IsShown()
    local hpScale=hp and "amount" or shareHp and "share" or nil
    local powerScale=power and "amount" or sharePower and "share" or nil
    local snapHp=back or key~=f.motionKey or hpScale~=f.hpScale
    local snapPower=back or key~=f.motionKey or powerScale~=f.powerScale
    f.motionKey,f.hpScale,f.powerScale=key,hpScale,powerScale
    local hpEase=not snapHp and ease or nil
    if hp then
        feed(f.hpFill,true,m.secretHealthMax,m.secretHealth,hpEase)
        feed(f.absorbFill,m.hiddenShield,m.secretHealthMax,m.secretShield,hpEase)
        chip(f,trail,m.secretHealthMax,m.secretHealth,hpEase,snapHp)
    elseif shareHp then
        feed(f.hpFill,true,1,math.max(0,math.min(1,m.hp)),hpEase)
        feed(f.absorbFill,F.finite(m.shield) and m.shield>0,1,F.finite(m.shield) and math.min(1,m.shield) or 0,hpEase)
        chip(f,trail,1,math.max(0,math.min(1,m.hp)),hpEase,snapHp)
        f.hp:Hide() f.absorb:Hide()
    else
        f.hpFill:Hide() f.absorbFill:Hide()
        chip(f,false)
    end
    if power then feed(f.powerFill,true,m.secretPowerMax,m.secretPower,not snapPower and ease or nil)
    elseif sharePower then
        feed(f.powerFill,true,1,math.max(0,math.min(1,m.power)),not snapPower and ease or nil)
        f.power:Hide()
    else f.powerFill:Hide() end
    if hp then V.hiddenText(f.amount,m,f.hpMode,f.forecastText) end
end
