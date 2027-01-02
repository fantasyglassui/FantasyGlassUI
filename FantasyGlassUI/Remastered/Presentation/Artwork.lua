local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local U,L=F.ui,F.layout
local A={media="Interface\\AddOns\\FantasyGlassUI\\Media\\"}
F.art=A
local function mix(a,b,t)
    return {a[1]*(1-t)+b[1]*t,a[2]*(1-t)+b[2]*t,a[3]*(1-t)+b[3]*t}
end
-- Text contrast is measured on the selected solid surface, before artwork.
local function light(c)
    local function linear(v)
        if v<=.04045 then return v/12.92 end
        return ((v+.055)/1.055)^2.4
    end
    return .2126*linear(c[1])+.7152*linear(c[2])+.0722*linear(c[3])
end
function A.ratio(a,b)
    local x,y=light(a),light(b)
    return (math.max(x,y)+.05)/(math.min(x,y)+.05)
end
local white={1,1,1}
function A.ink(fg,bg,target)
    if A.ratio(fg,bg)>=target then return fg end
    local black={0,0,0}
    local endpoint=A.ratio(white,bg)>=A.ratio(black,bg) and white or black
    local lo,hi=0,1
    for i=1,9 do
        local x=(lo+hi)*.5
        if A.ratio(mix(fg,endpoint,x),bg)>=target then hi=x else lo=x end
    end
    return mix(fg,endpoint,hi)
end
-- Only canonical palettes enter the cache. Never retain a preview, player
-- pattern or a mutable settings table. Return fresh colour arrays to callers.
local palettes={}
local function colour(a) return {a[1],a[2],a[3]} end
function A.describe(s,v,design)
    design=design or v.design
    s.design,s.typeface=design,v.typeface
    s.path=F.style.root.."signature\\"..design:lower():gsub(" ","_").."\\"
    s.clean=v.contrast or v.plain or v.material=="Clean" or v.quality=="Static" or v.quality=="Performance"
    s.rich=not s.clean and v.finish~="Minimal" and (v.quality=="Ultra" or v.quality=="High" or v.material=="Engraved" or v.finish=="Ornate")
    s.rims=not s.clean and v.finish~="Minimal"
    s.lineArt=v.lineArt
    if s.rims and v.headerArt and v.lineArt~="Off" then
        s.filigree="Interface\\AddOns\\FantasyGlassUI\\Ornaments\\"..design:lower():gsub(" ","_")
    end
    s.surface=s.family=="Glass" and "pane" or s.family=="Fantasy" and "panel" or "sky_feature"
    s.sky=s.family=="Celestial" and v.sky~="Off" and v.sky or nil
    if s.sky=="Design" then s.sky=design end
    if s.sky=="Personal" then s.pattern=v.starPattern s.sky=nil end
    s.headerArt,s.skin,s.selectionMark,s.controlSize=v.headerArt,v.controlSkin,v.selectionMark,v.controlSize
    s.solid=v.panelShade=="Solid"
    s.deep=v.panelShade=="Deep"
    if v.panelShade=="Deep" then s.bg=mix(s.bg,{0,0,0},.58) end
    s.button=s.skin=="Flat" and mix(s.bg,{.46,.49,.53},.19) or mix(s.bg,s.accent,v.contrast and .06 or .11)
    s.selection=mix(s.bg,s.accent,v.contrast and .19 or .24)
    s.largeCaption=v.font>=150 or (v.controlSize or 14)>=17
    s.minimum=v.contrast and 7 or 4.5
    local key=v.contrast and "contrast" or design..(v.panelShade=="Deep" and "/deep" or "/normal")
    local inks=palettes[key]
    if not inks then
        local light=A.ink(mix(s.accent,white,.4),s.bg,s.minimum)
        inks={A.ink(s.accent,s.bg,s.minimum),light,A.ink(mix(light,s.bg,.32),s.bg,s.minimum),
            A.ink(s.accent,s.selection,s.minimum),A.ink(s.secondary,s.bg,s.minimum),
            A.ink({1,.91,.42},s.selection,s.minimum)}
        if F.style.designs[design] then palettes[key]=inks end
    end
    s.title,s.light,s.muted=colour(inks[1]),colour(inks[2]),colour(inks[3])
    s.activeInk,s.quietInk,s.focus=colour(inks[4]),colour(inks[5]),colour(inks[6])
    s.starcut=s.rims and s.headerArt and s.lineArt~="Off" and
        "Interface\\AddOns\\FantasyGlassUI\\Starcut\\"..design:lower():gsub(" ","_").."_"
    return s
end
-- (17.0 in Fantasy Glass UI: one type system) size: a step of F.type or a pixel size. heading: the design's heading
-- face; otherwise the step's own face (words for a pixel size). F.type keeps the game's fonts for other alphabets.
function A.font(label,size,s,heading)
    return F.type.set(label,size,s,heading and {kind="heading"} or nil)
end
-- Fit a heading after its final width and face have been applied. Preserve
-- the reading floor and the user's high-contrast and larger text settings.
function A.title(label,size,s)
    local step=size
    size=F.type.size(step,s)
    A.font(label,size,s,true)
    -- (studio text grows with Text size) above Text size 100 a heading that does not fit may shrink back to its
    -- size at 100, even with high contrast or large captions (which keep it from going any smaller)
    local base=type(step)=="string" and F.type.size(step,{family=s.family,typeface=s.typeface,font=100}) or size
    local floor=(s.clean or s.largeCaption) and base or math.min(base,math.max(17,size-4))
    if floor>=size then return end
    while size>floor and U.clipped(label) do
        size=math.max(size-2,floor)
        A.font(label,size,s,true)
    end
end
-- Regions are created once per surface. Every draw also withdraws any art
-- left by a previous design, including during an accessibility override.
function A.layer(p,key,file,x,y,w,h,alpha,layer)
    local t=p[key]
    if not file then if t then t:Hide() end return end
    if not t then t=p:CreateTexture(nil,layer or "BORDER") p[key]=t end
    L.place(t,p,x,y)
    t:SetSize(w,h)
    local ok,accepted=pcall(t.SetTexture,t,file)
    if not ok or F.client.hidden(accepted) or accepted==false then t:Hide() return end
    t:SetAlpha(alpha or 1)
    t:Show()
    return t
end
function A.heading(p,width,text,size)
    p.crestWidth=width
    p.crestTitle=U.label(p,24,12,width,50,text,size)
end
function A.panel(p,s)
    U.paint(p.fill,s.bg)
    U.paint(p.line,s.accent)
    local w,h=p:GetWidth(),p:GetHeight()
    F.finishUI.frame(p,s)
    local section=not p.hubShell and w>=540 and h>=320 and (p.crestTitle or p.detailShell or p.menuBar)
    if section then F.finishUI.section(p,s,w) end
    p.panelStyle=s
    -- A narrow inlay stays inside the outer gutter, away from controls.
    local edge=not p.hubShell and w>=600 and h>=330 and s.starcut and s.starcut.."edge"
    local length=math.min(section and 220 or 320,h-40)
    local opacity=s.rich and .98 or .73
    A.layer(p,"leftInlay",edge,1,(h-length)/2,section and 10 or 14,length,section and .54 or opacity,"BORDER")
    A.layer(p,"rightInlay",edge,w-(section and 11 or 15),(h-length)/2,section and 10 or 14,length,section and .54 or opacity,"BORDER")
    if p.crestTitle then
        local visible=A.layer(p,"designCrest",s.starcut and s.starcut.."seal",22,10,54,54,1,"ARTWORK")
        if not visible and s.headerArt and s.rims then
            visible=A.layer(p,"designCrest",s.path.."crest",22,10,54,54,opacity,"ARTWORK")
        end
        p.crestTitle:SetTextColor(unpack(s.clean and s.title or F.finishUI.mix(s.title,{1,1,1},.48)))
        local gap=visible and 60 or 0
        L.place(p.crestTitle,p,24+gap,12)
        p.crestTitle:SetWidth(p.crestWidth-gap)
        local trim=s.family=="Glass" and "gem_hex" or s.family=="Fantasy" and "gem_flame" or "gem_star"
        A.layer(p,"endMark",s.headerArt and s.rich and s.rims and F.style.root..trim,w/2-9,h-19,18,18,.84)
    end
    A.layer(p,"wash",not s.solid and not s.clean and s.path..s.surface,0,0,w,h,p.hubShell and .045 or s.rich and .13 or .08,"BACKGROUND")
    A.layer(p,"sky",not s.solid and s.rims and s.sky and F.style.root.."signature\\"..s.sky:lower().."\\constellation",
        w-302,46,282,240,s.rich and .38 or .23,"BACKGROUND")
    F.stars.trace(p,not s.solid and s.rims and s.pattern or nil,s,w-302,46,282,230,false)
    A.layer(p,"ornament",s.rims and s.family=="Fantasy" and s.path.."corner",w-24,h-24,24,24,.72)
    local ornate=s.lineArt=="Ornate"
    local span=math.min(350,math.floor(w*.38))
    local visible=A.layer(p,"signatureTrim",not p.hubShell and p.crestTitle and s.filigree,math.floor((w-span)/2),ornate and 56 or 59,span,
        ornate and 21 or 15,ornate and .92 or .76)
    A.layer(p,"rule",not p.hubShell and not visible and s.rims and (not p.crestTitle or s.filigree) and s.path.."divider",w*.18,48,w*.64,22,s.rich and .85 or .5)
    for _,label in ipairs(p.headings or {}) do
        if label[1]==p.crestTitle then A.title(label[1],label[2],s) else A.font(label[1],label[2],s,true) end
    end
    if p.menuBar then F.menu.colourBar(p,s) end
    for _,b in ipairs(p.buttons) do
        b.normal,b.chosen=s.button,s.selection
        U.decorate(b,s)
        A.font(b.caption,math.max(b.captionFloor or (section and b.uiKind=="section" and 16 or section and b:GetWidth()>=115 and 15 or 0),s.controlSize or 14),s,false)
    end
end
