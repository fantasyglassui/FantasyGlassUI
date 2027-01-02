local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
-- (17.0 in Fantasy Glass UI: one type system) Every 17.0 text takes its size and font from here (tests/fgui_dev/type17.lua).
--   F.type.size(step, s, opts) -> px. step: a name below, or a number (a pixel size kept as it is). s: a style
--     (F.style.forView: its font is the Text size it was made for) or a view; F.current when nil. opts: max, min, add.
--   F.type.face(kind, s) -> file, stem ("Game" for the game's font). kind: text, heading, name, number.
--   F.type.set(fontString, step, s, opts) sets it (opts.kind for another face, opts.outline), returns the stem.
-- Steps: {px at Text size 100, smallest px, how much of the Text size they follow, face, extra px}. The card steps
-- (body, name, value) follow it whole, as 17.0's cards always have; the window steps follow half of it (200 % gives
-- 150 %), as their boxes are fixed: a label that no longer fits shrinks back toward its size at 100 (F.type.refit),
-- and a long button caption is cut with its full text shown on focus (U.hint).
--   F.type.base(step) -> its px at Text size 100. F.type.refit(fontString) fits a studio label (U.label) to its box.
local Type={}
F.type=Type
local function designs() return type(F.style)=="table" and F.style.designs or {} end
Type.media="Interface\\AddOns\\FantasyGlassUI\\Media\\"
-- (17.0 in Fantasy Glass UI: studio text grows with Text size) How much of the Text size the window steps follow.
-- Their boxes are fixed, so a label that no longer fits shrinks back toward its size at 100 (U.label, never below it)
-- and a button caption that still does not fit is cut, its full text in the hover hint (tests/fgui_dev/labels17.lua).
local win=.5
Type.window=win
Type.steps={
    body={13,12,1,"text"}, name={13,12,1,"name",1}, value={13,12,1,"number"},
    caption={12,11,win,"text"}, small={13,12,win,"text"}, label={14,12,win,"text"}, lead={15,13,win,"text"},
    heading={15,13,win,"heading"}, readout={15,13,win,"number"}, title={20,17,win,"heading"},
    figure={20,16,win,"number"}, display={29,24,win,"heading"},
    -- The studio's words, one step per size it uses (the size at 100 is the same as the pixel size it had):
    -- running text, list entries, subheads and section headings, then the headlines and page titles (which the
    -- window's finish draws in the design's heading font).
    copy={16,14,win,"text"}, entry={17,15,win,"text"}, subhead={18,16,win,"text"}, section={19,16,win,"text"},
    headline={20,17,win,"text"}, banner={21,18,win,"text"}, feature={22,18,win,"text"}, hero={23,19,win,"text"},
    poster={24,20,win,"text"}, masthead={25,21,win,"text"}, marquee={26,22,win,"text"}, crest={28,23,win,"text"},
    page={30,25,win,"text"}, showcase={32,26,win,"text"},
}
-- The steps of the studio's words by their size at 100 (tools and the source scan of labels17.lua use it).
Type.ladder={[12]="caption",[13]="small",[14]="label",[15]="lead",[16]="copy",[17]="entry",[18]="subhead",[19]="section",
    [20]="headline",[21]="banner",[22]="feature",[23]="hero",[24]="poster",[25]="masthead",[26]="marquee",[28]="crest",
    [29]="display",[30]="page",[32]="showcase"}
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
-- A step's size at Text size 100 (a number is its own size).
function Type.base(step)
    if type(step)=="number" then return step end
    local d=Type.steps[step]
    return d and d[1]+(d[5] or 0) or nil
end
function Type.kind(step)
    local d=type(step)=="string" and Type.steps[step]
    return d and d[4] or "text"
end
function Type.set(fs,step,s,opts)
    if not fs or not fs.SetFont then return end
    local kind=opts and opts.kind or Type.kind(step)
    local size=Type.size(step,s,opts)
    if fs.uiMax and size>fs.uiMax then size=fs.uiMax end   -- (studio text grows with Text size) a label's own cap
    local flags=opts and opts.outline and "OUTLINE" or ""
    local file,name=Type.face(kind,s)
    local ok,accepted
    if name~="Game" then
        ok,accepted=pcall(fs.SetFont,fs,file,size,flags)
        if not (ok and not F.client.hidden(accepted) and accepted) then file,name=game(kind),"Game" end
    end
    if name=="Game" then pcall(fs.SetFont,fs,file,size,flags) end
    if fs.uiFit then
        -- (studio text grows with Text size) the size this text has at Text size 100 is the least it shrinks to
        local base=context(s)
        fs.uiFull,fs.uiFloor=size,type(step)=="number" and size or
            Type.size(step,{family=base.family,typeface=base.typeface,font=100},opts)
        Type.refit(fs)
    end
    return name
end
-- (17.0 in Fantasy Glass UI: studio text grows with Text size) A studio label (U.label) whose text no longer fits its
-- fixed box at a larger Text size shrinks one pixel at a time, in its own face, back toward its size at 100 and never
-- below it. At Text size 100 (or for a pinned pixel size) there is nothing to do. A secret text is never measured
-- (F.ui.clipped reads through F.client), so it keeps its full size.
function Type.refit(fs)
    local full,floor=fs.uiFull,fs.uiFloor
    if not full or not floor or full<=floor then return end
    local ok,file,size,flags=pcall(fs.GetFont,fs)
    if not ok or type(file)~="string" or F.client.hidden(size) then return end
    local clipped=F.ui and F.ui.clipped
    if not clipped then return end
    local function try(px) pcall(fs.SetFont,fs,file,px,flags) return not clipped(fs) end
    -- The full size first (one measure when it fits), then the largest size that fits, halving the gap each time.
    if (type(size)=="number" and math.abs(size-full)<=.01 and not clipped(fs)) or try(full) then return full end
    local low,high=floor,full-1     -- low: known to be the least; high: the most that may still fit
    while low<high do
        local mid=math.floor((low+high+1)/2)
        if try(mid) then low=mid else high=mid-1 end
    end
    pcall(fs.SetFont,fs,file,low,flags)
    return low
end
-- (end one type system)
