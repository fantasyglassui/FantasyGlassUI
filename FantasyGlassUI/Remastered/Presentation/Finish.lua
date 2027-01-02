local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local U=F.ui
local Z={root="Interface\\AddOns\\FantasyGlassUI\\Menu\\"}
F.finishUI=Z
local record={Obsidian=0,Glacier=1,Sapphire=2,["Royal Sovereign"]=0,Dragonfire=1,
    ["Emerald Grove"]=2,Astral=0,Eclipse=1,Aurora=2}
function Z.scenery(s)
    if s.starcut and not s.solid and not s.clean and record[s.design] then
        return Z.root..s.design:gsub(" ","")
    end
end
function Z.thumbnail(t,key,family)
    local u=({Glass=0,Fantasy=.25,Celestial=.5})[family]
    local v=(record[key] or 0)*.25
    t:SetTexCoord(u+.003,u+.247,v+.003,v+.247)
end
local white,dark={1,1,1},{.018,.034,.07}
local function mix(a,b,t)
    return {a[1]*(1-t)+b[1]*t,a[2]*(1-t)+b[2]*t,a[3]*(1-t)+b[3]*t}
end
Z.mix=mix
function Z.skin(t,key,c,a)
    local ok=t:SetTexture(Z.root..key)
    if ok==false then U.paint(t,c,a) return end
    t:SetVertexColor(c[1],c[2],c[3],a or 1)
end
function Z.icon(b,id,x,y,w)
    local t=U.rect(b,x,y,w,w,white,"ARTWORK")
    Z.skin(t,"Symbols",white)
    local u,v=(id-1)%4/4,math.floor((id-1)/4)/8
    t:SetTexCoord(u,u+.25,v,v+.125)
    b.symbol=t
    return t
end
function Z.edge(p,x,y,w,h)
    local a={}
    a[1]=U.rect(p,x,y,w,1,white,"ARTWORK")
    a[2]=U.rect(p,x,y+h-1,w,1,white,"ARTWORK")
    a[3]=U.rect(p,x,y,1,h,white,"ARTWORK")
    a[4]=U.rect(p,x+w-1,y,1,h,white,"ARTWORK")
    return a
end
function Z.tint(lines,c,a)
    for _,line in ipairs(lines) do U.paint(line,c,a) end
end
function Z.frame(p,s)
    local w,h=p:GetWidth(),p:GetHeight()
    if w<530 or h<300 then return end
    if not p.trimCorners then
        p.trimCorners={}
        for i=1,4 do
            local t=U.rect(p,0,0,62,62,white,"OVERLAY")
            local u,v=(i-1)%2,math.floor((i-1)/2)
            t:SetTexCoord(u,1-u,v,1-v)
            p.trimCorners[i]=t
        end
        p.trimEdge=Z.edge(p,5,5,w-10,h-10)
    end
    local trim=mix(s.title,white,.32)
    local full=s.rims and s.headerArt and s.lineArt~="Off" and not s.clean
    if not s.clean and not s.solid then
        Z.skin(p.fill,"Enamel",mix(s.bg,{.08,.12,.20},.30))
    end
    local edge=p.trimEdge
    for i=1,2 do
        edge[i]:SetWidth(w-10) edge[i+2]:SetHeight(h-10)
    end
    F.layout.place(edge[2],p,5,h-6)
    F.layout.place(edge[4],p,w-6,5)
    Z.tint(edge,trim,full and .33 or 0)
    if p.hubShell then p.line:Hide() end
    for i,t in ipairs(p.trimCorners) do
        if full then
            local x,y=(i-1)%2,math.floor((i-1)/2)
            F.layout.place(t,p,x*(w-65)+1,y*(h-65)+1)
            Z.skin(t,"Corner",trim,.94)
            t:Show()
        else t:Hide() end
    end
end
-- A quiet, continuous title band leaves more contrast for actual controls.
function Z.section(p,s,w)
    if not p.sectionBand then
        p.sectionBand=U.rect(p,7,6,w-14,58,s.bg,"BACKGROUND")
        p.sectionRule=U.rect(p,22,66,w-44,1,s.accent,"BORDER")
    end
    p.sectionBand:SetWidth(w-14)
    p.sectionRule:SetWidth(w-44)
    U.paint(p.sectionBand,s.clean and s.bg or mix(s.bg,s.button,.5),.83)
    U.paint(p.sectionRule,s.accent,s.clean and .78 or .24)
    p.line:SetHeight(1)
    U.paint(p.line,s.accent,s.clean and 1 or .4)
end
function Z.control(b,s)
    local k=b.uiKind
    b.menuStyle=s
    if b.symbol then b.symbol:SetVertexColor(unpack(s.light)) end
    if k=="section" then b.caption:SetTextColor(unpack(b.selected and s.activeInk or s.light))
    elseif k=="primary" then
        b.caption:SetTextColor(unpack(s.clean and white or dark))
    elseif k=="link" or k=="step" then b.caption:SetTextColor(unpack(s.light)) end
end
-- Use the existing button texture, so hover/press effects and focus markers
-- stay above the face. Clean and solid modes omit texture decoration.
function Z.face(b,normal)
    local s=b.menuStyle
    if not s then return U.paint(b.surface,normal) end
    local k=b.uiKind
    local t=b.surface
    local flat=s.clean or s.solid or s.skin=="Flat"
    if k=="section" then
        b.caption:SetTextColor(unpack(b.selected and s.activeInk or s.light))
        if b.selected then
            if flat then U.paint(t,s.selection) else Z.skin(t,"Row",s.selection,.95) end
        else U.paint(t,s.button,s.clean and .84 or .36) end
    elseif k=="link" or k=="step" then
        U.paint(t,s.button,b.selected and 1 or 0)
    elseif k=="rail" or k=="setting" then
        if not b.selected then U.paint(t,s.bg,0)
        elseif flat then U.paint(t,s.selection)
        else Z.skin(t,"Nav",s.accent,k=="rail" and 1 or .50) end
    elseif k=="primary" and not s.clean then
        if s.solid then U.paint(t,s.title)
        else Z.skin(t,"Active",s.light) end
    elseif flat then U.paint(t,normal)
    elseif k=="picker" then Z.skin(t,"Inset",mix(s.bg,s.light,.21))
    elseif k=="choice" or b:GetWidth()>=350 then
        Z.skin(t,"Row",b.selected and s.selection or normal,b.selected and 1 or .92)
    else
        Z.skin(t,"Button",mix(normal,s.light,b.selected and .19 or .09))
    end
end
