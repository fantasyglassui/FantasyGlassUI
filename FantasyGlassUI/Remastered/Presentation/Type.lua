local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
-- (17.0 in Fantasy Glass UI: one type system) Every 17.0 text takes its size and font from here (tests/fgui_dev/type17.lua).
--   F.type.size(step, s, opts) -> px. step: a name below, or a number (a pixel size kept as it is). s: a style
--     (F.style.forView: its font is the Text size it was made for) or a view; F.current when nil. opts: max, min, add.
--   F.type.face(kind, s) -> file, stem ("Game" for the game's font). kind: text, heading, name, number.
--   F.type.set(fontString, step, s, opts) sets it (opts.kind for another face, opts.outline), returns the stem.
-- Steps: {px at Text size 100, smallest px, how much of the Text size they follow, face, extra px}. The card steps
-- (body, name, value) follow it whole, as 17.0's cards always have; the window steps follow a quarter of it, as their
-- boxes are fixed (200 % gives 125 %): a long caption is then cut and its full text shown on focus (U.hint).
local Type={}
F.type=Type
local function designs() return type(F.style)=="table" and F.style.designs or {} end
Type.media="Interface\\AddOns\\FantasyGlassUI\\Media\\"
Type.steps={
    body={13,12,1,"text"}, name={13,12,1,"name",1}, value={13,12,1,"number"},
    caption={12,11,.25,"text"}, small={13,12,.25,"text"}, label={14,12,.25,"text"}, lead={15,13,.25,"text"},
    heading={15,13,.25,"heading"}, readout={15,13,.25,"number"}, title={20,17,.25,"heading"},
    figure={20,16,.25,"number"}, display={29,24,.25,"heading"},
}
-- One heading and one number font per design family, all in FantasyGlassUI/Media under the SIL Open Font License
-- (the -OFL.txt beside each). Words stay in the game's font (every letter the client has), or Atkinson Hyperlegible.
-- Every number font has tabular digits (all ten as wide), so "780" and "410" take the same room and nothing beside
-- a value moves as it counts. Marcellus's digits are old style and uneven: Celestial numbers are Caudex.
Type.faces={
    Glass={heading="Exo2-SemiBold",number="Play-Bold"},
    Fantasy={heading="Spectral-SemiBold",number="Spectral-SemiBold"},
    Celestial={heading="Marcellus-Regular",number="Caudex-Regular"},
    Atkinson={text="AtkinsonHyperlegible-Regular",heading="AtkinsonHyperlegible-Regular"},
}
Type.tabular={["Play-Bold"]=true,["Spectral-SemiBold"]=true,["Caudex-Regular"]=true}
-- The alphabets each font draws whole (type17.lua reads them from the files). A client whose alphabet a font lacks
-- gets the game's own font for that client instead: koKR, zhCN and zhTW always, ruRU for the Latin-only ones.
Type.scripts={["Exo2-SemiBold"]={Latn=true,Cyrl=true},["Spectral-SemiBold"]={Latn=true,Cyrl=true},
    ["Play-Bold"]={Latn=true,Cyrl=true},["Marcellus-Regular"]={Latn=true},["Caudex-Regular"]={Latn=true},
    ["AtkinsonHyperlegible-Regular"]={Latn=true}}
Type.locales={enUS="Latn",enGB="Latn",deDE="Latn",frFR="Latn",esES="Latn",esMX="Latn",itIT="Latn",ptBR="Latn",ptPT="Latn",
    ruRU="Cyrl"}
local function context(s)
    if type(s)=="table" and s.family then return s end
    local v=type(s)=="table" and s or F.current or {}
    local d=designs()[v.design]
    return {family=d and d[1] or "Glass",typeface=v.typeface,font=v.font}
end
-- The game's font for this client's language: its words, unit name and number fonts.
local function game(kind)
    local object=rawget(_G,kind=="number" and "NumberFontNormal" or "GameFontNormal")
    local file=type(object)=="table" and F.client.get(object.GetFont,object) or nil
    if kind=="name" then
        local named=rawget(_G,"UNIT_NAME_FONT")
        if type(named)=="string" and named~="" then file=named end
    end
    if type(file)~="string" or file=="" then file=rawget(_G,"STANDARD_TEXT_FONT") end
    if type(file)~="string" or file=="" then file="Fonts\\FRIZQT__.TTF" end
    return file
end
Type.game=game
function Type.script()
    local locale=F.client.get(rawget(_G,"GetLocale"))
    return type(locale)=="string" and Type.locales[locale] or nil
end
function Type.size(step,s,opts)
    local px
    if type(step)=="number" then px=step
    else
        local d=Type.steps[step] or Type.steps.body
        local font=tonumber(context(s).font) or F.current and tonumber(F.current.font) or 100
        px=math.max(d[2],math.floor(d[1]*(1+(font/100-1)*d[3])+.5))+(d[5] or 0)
    end
    if opts then
        if opts.add then px=px+opts.add end
        if opts.max then px=math.min(px,opts.max) end
        if opts.min then px=math.max(px,opts.min) end
    end
    return px
end
function Type.face(kind,s)
    local c=context(s)
    local typeface=c.typeface or "Family"
    local set=typeface=="Family" and Type.faces[c.family] or typeface=="Atkinson" and Type.faces.Atkinson or nil
    local file=set and set[kind=="name" and "heading" or kind]
    local scripts=file and Type.scripts[file]
    -- Player names come from every realm of the region: only a font that also draws Cyrillic draws them.
    if kind=="name" and not (scripts and scripts.Latn and scripts.Cyrl) then scripts=nil end
    local script=scripts and Type.script()
    if script and scripts[script] then return Type.media..file..".ttf",file end
    return game(kind),"Game"
end
function Type.kind(step)
    local d=type(step)=="string" and Type.steps[step]
    return d and d[4] or "text"
end
function Type.set(fs,step,s,opts)
    if not fs or not fs.SetFont then return end
    local kind=opts and opts.kind or Type.kind(step)
    local size=Type.size(step,s,opts)
    local flags=opts and opts.outline and "OUTLINE" or ""
    local file,name=Type.face(kind,s)
    if name~="Game" then
        local ok,accepted=pcall(fs.SetFont,fs,file,size,flags)
        if ok and not F.client.hidden(accepted) and accepted then return name end
        file,name=game(kind),"Game"
    end
    pcall(fs.SetFont,fs,file,size,flags)
    return name
end
-- (end one type system)
