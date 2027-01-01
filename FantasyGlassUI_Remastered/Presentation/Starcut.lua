local _,F=...
if F~=_G.FantasyGlassUI17 then return end
local U,L,A=F.ui,F.layout,F.art
local Cut={}
F.starcut=Cut
local root="Interface\\AddOns\\FantasyGlassUI\\Frames\\"
local function path(s)
    return root..s.design:lower():gsub(" ","_").."_"
end
-- One surround, one face. The ten percent overscan is registered to the
-- original portrait mask. It stays inside the reserved portrait gutter.
function Cut.mount(p,v,s,d)
    p.frameStyle="Standard"
    p.seal=v.portraitStyle=="Seal" and s.rims and p.canPicture and path(s).."seal" or nil
    if p.bezel then p.bezel:Hide() end
    if v.portraitTrim=="Bare" then
        p.rim:Hide()
        p.frameStyle="Bare"
    elseif v.portraitTrim=="Family" and s.rims and d>=40 then
        local inset=math.min(d/18,4)
        local t=A.layer(p,"bezel",path(s)..v.portraitShape:lower(),-inset,-inset,d+2*inset,d+2*inset,1,"OVERLAY")
        if t then
            local tone=v.portraitTone=="Soft" and .73 or v.portraitTone=="Bright" and 1 or .94
            t:SetVertexColor(tone,tone,tone,1)
            p.rim:Hide()
            p.frameStyle="Family"
        end
    end
    if p.frameStyle=="Standard" and v.portraitShape=="Diamond" and s.rims then
        if p.rim:SetTexture(s.path.."ring")~=false then p.rim:SetVertexColor(1,1,1,1)
        else p.rim:SetTexture(F.style.root.."ring") end
    end
end
-- Text is drawn over the world or inside health. Use the current locale's
-- font and give it a dark outline without requiring a private font file.
local white={1,1,1}
local shadow={.012,.02,.044}
local function outline(label,enabled)
    if not enabled or not label.GetFont then return end
    local file,size=label:GetFont()
    if file and size then label:SetFont(file,size,"OUTLINE") end
end
local function block(f,key,x,y,w,h,colour)
    local t=f[key] or U.rect(f,x,y,w,h,colour,"BACKGROUND")
    f[key]=t
    L.place(t,f,x,y)
    t:SetSize(w,h)
    U.paint(t,colour)
    t:Show()
end
local function hide(f,k)
    if f[k] then f[k]:Hide() end
end
-- Fixed taper outside each end of the measured interval. These regions
-- are reused on health events. Only the fill can enter the measured area.
local function cap(t,right,kind)
    local a=kind*.25+.019
    local b=a+.212
    t:SetTexCoord(right and b or a,right and a or b,0,1)
end
local function joint(f,key,file,x,y,w,h,right)
    local t=A.layer(f,key,file,x,y,w,h,1,"BORDER")
    if t then cap(t,right,0) end
    return t
end
local function ends(f,first,last,pct,column)
    if not first or not last then return end
    local near=pct and pct>0 and column or 0
    local far=pct and pct>=1 and column or 0
    cap(first,false,f.growLeft and far or near)
    cap(last,true,f.growLeft and near or far)
end
function Cut.update(f,m)
    if not f.sleek then return end
    -- (17.0 in Fantasy Glass UI: secret amounts) A hidden amount draws its end caps as a part-filled bar.
    local hp=not m.state and (m.hp or m.hiddenHealth and .5)
    local power=not m.state and (m.power or m.hiddenPower and .5)
    local state=(hp and hp>0 and (hp>=1 and 2 or 1) or 0)+
        (power and power>0 and (power>=1 and 6 or 3) or 0)+(f.lastLow and 9 or 0)
    if state==f.cutState then return end
    f.cutState=state
    ends(f,f.capLeft,f.capRight,hp,f.surface=="Family" and 1 or 0)
    ends(f,f.powerLeft,f.powerRight,power,2)
    if f.capLeft and f.capRight then
        local g=f.lastLow and f.cue=="Mark and colour" and .49 or 1
        f.capLeft:SetVertexColor(1,g,g==1 and 1 or .24)
        f.capRight:SetVertexColor(1,g,g==1 and 1 or .24)
    end
end
function Cut.geometry(f,s,v,h,small,band,left)
    local sleek=s.rims and not s.solid
    local bh=({Thin=16,Regular=26,Bold=31})[v.barHeight]
    local ph=math.floor(bh*.43+.5)
    local y
    if small then
        bh,ph=math.max(8,math.floor(h*.21)),math.max(3,math.floor(h*.081))
        y=h-bh-ph-6
    else
        bh=math.min(bh,h-s.size-ph-15)
        -- Centre the complete two-bar stack on the diamond, including
        -- the gap. Reserve the title line when larger fonts need it.
        y=math.max(s.size+6,math.floor((h-bh-ph-5)/2+.5))
        y=math.min(y,h-bh-ph-9)
    end
    f.sleek=sleek
    f.insetAmount=sleek and not small and bh>=s.size+5 and (not v.forecast or v.forecastText=="Off")
    local inset=small and 5 or math.min(14,math.floor(band*.08))
    f.origin,f.bandY=left,y
    f.powerOrigin,f.powerBand=left+inset,band-2*inset
    f.powerY,f.powerHeight=y+bh+(small and 3 or 5),ph
    return y,bh
end
function A.card(f,s,w,h,small)
    local x,y,bw,bh=f.origin,f.bandY,f.band,f.track:GetHeight()
    local px,py,pw,ph=f.powerOrigin,f.powerY,f.powerBand,f.powerHeight
    local outlineSize=small and 1 or 2
    local tw=small and 5 or math.min(11,math.floor((bh+4)*.41))
    local pt=small and 3 or math.min(9,ph)
    f.cutState=nil
    local key=path(s)
    local file=f.sleek and key.."join"
    local left=joint(f,"capLeft",file,x-tw,y-outlineSize,tw,bh+2*outlineSize,false)
    local right=joint(f,"capRight",file,x+bw,y-outlineSize,tw,bh+2*outlineSize,true)
    local pleft=joint(f,"powerLeft",file,px-pt,py-1,pt,ph+2,false)
    local pright=joint(f,"powerRight",file,px+pw,py-1,pt,ph+2,true)
    f.sleek=left and right and pleft and pright and true or false
    f.insetAmount=f.sleek and f.insetAmount
    if f.sleek then
        f.base:Hide()
        f.top:Hide()
        f.baseEdge:Hide()
        block(f,"socket",x,y-outlineSize,bw,bh+2*outlineSize,shadow)
        block(f,"powerWell",px,py-1,pw,ph+2,shadow)
        block(f,"powerTrack",px,py,pw,ph,{.115,.15,.24})
        if f.powerTrack:SetTexture(key.."plate")~=false then f.powerTrack:SetVertexColor(1,1,1) end
        if f.track:SetTexture(key.."plate")==false then U.paint(f.track,shadow) end
        f.track:SetVertexColor(1,1,1)
        if f.power:SetTexture(key.."compact")~=false then
            f.power:SetVertexColor(1,1,1)
            f.powerFile,f.powerColour=key.."compact",white   -- (17.0 in Fantasy Glass UI: secret amounts, the power fill's look)
        else U.paint(f.power,s.secondary) end
        if not small then
            block(f,"lip",x,y+bh+1,bw,1,shadow)
        else hide(f,"lip") end
        f.ink=white
    else
        hide(f,"capLeft") hide(f,"capRight") hide(f,"powerLeft") hide(f,"powerRight")
        hide(f,"socket") hide(f,"powerWell") hide(f,"powerTrack") hide(f,"lip")
        f.base:Show() f.top:Show()
        U.paint(f.track,{.12,.18,.24})
    end
    local glint=f.sleek and f.tail>0
    local t=A.layer(f,"endInlay",glint and key.."tip",f.reverse and 0 or w-f.tail,
        y+math.floor(bh*.5+.5)-5,f.tail,10,1,"ARTWORK")
    if t then t:SetTexCoord(f.reverse and 1 or 0,f.reverse and 0 or 1,0,1) end
    A.font(f.name,s.size+(small and 0 or 1),s,not small)
    A.font(f.amount,s.size,s,false)
    outline(f.name,f.sleek)
    outline(f.amount,f.sleek)
    if f.party then outline(f.low,f.sleek) outline(f.effect,f.sleek) end
end
