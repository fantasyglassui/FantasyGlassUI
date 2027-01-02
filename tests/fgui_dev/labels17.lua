-- (17.0 in Fantasy Glass UI: studio text grows with Text size) The studio's labels (FantasyGlassUI_Options/Remastered)
-- take named steps of F.type (Presentation/Type.lua), not pixel sizes, so they follow the Text size setting; at 100
-- every size is what it was. A label whose text no longer fits its fixed box shrinks back toward its size at 100
-- (never below it), and a button caption that still does not fit is cut, with its full text in the hover hint.
-- This checks: a source scan (no bare pixel size in U.label / U.font / F.art.heading / A.title / A.font in the studio,
-- except Frames.lua and the allow list below); a snapshot of the sizes at Text size 100 on a sample of pages; and,
-- with every studio page opened in a stand-in for the game at Text size 100, 150 and 200 (geometry from
-- SetPoint / SetSize, text width from a per-character model), that no label's text overflows its box, overlaps a
-- sibling's text or draws outside its window unless it already did at 100, and that every button caption fits or is
-- cut with a hint.
-- Run from the repository root: lua5.1 tests/fgui_dev/labels17.lua (or python3 tests/fgui_dev/run.py).
unpack=unpack or table.unpack
local loadstring=loadstring or load
local n,failed=0,0
local function test(name,fn)
    local ok,e=pcall(fn)
    if ok then n=n+1 print('PASS labels17: '..name) else failed=failed+1 print('FAIL labels17: '..name..'\n  '..tostring(e)) end
end
local function read(p) local f=io.open(p,'rb') if not f then return nil end local s=f:read('*a') f:close() return s end
local function toc(path,prefix)
    local list={}
    for line in io.lines(path) do
        local f=line:match('^(Remastered\\[^#%s]+%.lua)')
        if f then list[#list+1]=prefix..f:gsub('\\','/') end
    end
    return list
end
local studio=toc('FantasyGlassUI_Options/FantasyGlassUI_Options.toc','FantasyGlassUI_Options/')

-- 1. The source: the argument that names a size is a step (or worked out from one), never a bare number.
-- Split the arguments of the call that starts at i (just after its "(").
local function arguments(src,i)
    local depth,start,j,args=0,i,i,{}
    while j<=#src do
        local c=src:sub(j,j)
        if c=='"' or c=="'" then
            j=j+1
            while src:sub(j,j)~=c do if src:sub(j,j)=='\\' then j=j+1 end j=j+1 end
        elseif src:sub(j,j+1)=='--' then j=(src:find('\n',j,true) or #src)-1
        elseif c=='(' or c=='{' or c=='[' then depth=depth+1
        elseif c==')' or c=='}' or c==']' then
            if depth==0 then args[#args+1]=src:sub(start,j-1):match('^%s*(.-)%s*$') return args end
            depth=depth-1
        elseif c==',' and depth==0 then args[#args+1]=src:sub(start,j-1):match('^%s*(.-)%s*$') start=j+1 end
        j=j+1
    end
    return args
end
-- The call, and which argument is its size.
local calls={{'U%.label%(',7},{'U%.font%(',2},{'F%.art%.heading%(',4},{'A%.heading%(',4},{'A%.title%(',2},{'A%.font%(',2},
    {'F%.art%.title%(',2},{'F%.art%.font%(',2}}
-- Kept as pixels on purpose: none today.
local allowed={}
local function bare(file)
    local src=assert(read(file),file)
    local found={}
    for _,c in ipairs(calls) do
        local at=1
        while true do
            local a,b=src:find(c[1],at)
            if not a then break end
            at=b+1
            local before=src:sub(a-1,a-1)
            if not before:match('[%w_%.]') then
                local args=arguments(src,b+1)
                local v=args[c[2]]
                if v and v:match('^%d+$') then
                    local line=select(2,src:sub(1,a):gsub('\n',''))+1
                    local key=file:match('[^/]+$')..':'..line
                    if not allowed[key] then found[#found+1]=key..' '..src:sub(a,b)..'... '..v end
                end
            end
        end
    end
    return found
end
test('no studio label, font or heading passes a bare pixel size (Frames.lua aside)',function()
    local all={}
    for _,file in ipairs(studio) do
        if not file:match('/Frames%.lua$') then
            for _,k in ipairs(bare(file)) do all[#all+1]=k end
        end
    end
    for _,file in ipairs({'FantasyGlassUI/Remastered/Presentation/Controls.lua','FantasyGlassUI/Remastered/Presentation/Artwork.lua'}) do
        for _,k in ipairs(bare(file)) do all[#all+1]=k end
    end
    assert(#all==0,#all..' bare sizes, e.g.\n  '..table.concat(all,'\n  ',1,math.min(#all,12)))
    -- The ladder of the studio's steps: each keeps the size it replaces at Text size 100.
    local F={}
    _G.FantasyGlassUI17=F
    assert(loadfile('FantasyGlassUI/Remastered/Presentation/Type.lua'))('FantasyGlassUI',F)
    for px,step in pairs(F.type.ladder) do
        assert(F.type.base(step)==px and F.type.steps[step],step..' is '..px..' at 100')
    end
    _G.FantasyGlassUI17=nil
end)

-- 2. The stand-in for the game: frames, textures and font strings that keep their geometry and text.
local methods={}
local created={}
local function widget(kind,parent)
    local t={kind=kind,parent=parent,shown=true,w=0,h=0,kids={},scripts={},points={},justifyH='CENTER',justifyV='MIDDLE',wrap=true}
    if parent then parent.kids[#parent.kids+1]=t end
    created[#created+1]=t
    return setmetatable(t,{__index=function(_,k)
        return methods[k] or (type(k)=='string' and k:match('^%u') and function() end) or nil
    end})
end
function methods.Show(t) t.shown=true end
function methods.Hide(t) t.shown=false end
function methods.IsShown(t) return t.shown end
function methods.IsVisible(t) while t do if not t.shown then return false end t=t.parent end return true end
function methods.SetShown(t,v) t.shown=v and true or false end
function methods.SetSize(t,w,h) t.w,t.h=w,h end
function methods.SetWidth(t,w) t.w=w end
function methods.SetHeight(t,h) t.h=h end
function methods.GetWidth(t) return t.w end
function methods.GetHeight(t) return t.h end
function methods.GetSize(t) return t.w,t.h end
function methods.SetPoint(t,pt,rel,rp,x,y)
    if type(rel)=='number' then rel,rp,x,y=nil,nil,rel,rp end
    if type(rp)=='number' then rp,x,y=nil,rp,x end
    t.points[pt]={rel or t.parent,rp or pt,x or 0,y or 0}
end
function methods.ClearAllPoints(t) t.points={} t.all=nil end
function methods.SetAllPoints(t,rel) t.all=rel or t.parent end
function methods.GetNumPoints(t) local c=0 for _ in pairs(t.points) do c=c+1 end return c end
function methods.SetTexture(t,file) t.file=file return true end
function methods.SetFont(t,file,size,flags) t.font,t.size,t.flags=file,size,flags return true end
function methods.GetFont(t) return t.font or 'Fonts\\FRIZQT__.TTF',t.size or 12,t.flags or '' end
function methods.SetText(t,s) t.text=s end
function methods.SetFormattedText(t,fmt,...) t.text=string.format(fmt,...) end
function methods.GetText(t) return t.text end
function methods.SetJustifyH(t,v) t.justifyH=v end
function methods.SetJustifyV(t,v) t.justifyV=v end
function methods.SetWordWrap(t,v) t.wrap=v and true or false end
function methods.SetMaxLines(t,v) t.maxLines=v end
function methods.SetScript(t,k,f) t.scripts[k]=f end
function methods.GetScript(t,k) return t.scripts[k] end
function methods.GetParent(t) return t.parent end
function methods.GetFrameLevel() return 1 end
function methods.SetScale(t,v) t.scale=v end
function methods.GetScale(t) return t.scale or 1 end
local function scaleOf(t) local s=1 while t do s=s*(t.scale or 1) t=t.parent end return s end
function methods.GetEffectiveScale(t) return scaleOf(t) end
function methods.GetObjectType(t) return t.kind end
function methods.IsEventRegistered() return true end
function methods.RegisterEvent() return true end
function methods.CreateTexture(t) return widget('Texture',t) end
function methods.CreateFontString(t) return widget('FontString',t) end
function methods.CreateMaskTexture(t) return widget('MaskTexture',t) end
function methods.CreateAnimationGroup(t) return widget('AnimationGroup',t) end
function methods.CreateAnimation(t) return widget('Animation',t) end
-- The text model: an average advance per character (capitals wider, spaces narrower), colour codes take no room,
-- an inline picture takes one em. Lines are 1.15 em apart.
local function plain(s) return (s:gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r',''):gsub('|T.-|t','MM'):gsub('|A.-|a','MM')) end
local function advance(s,size)
    local w=0
    for ch in s:gmatch('[%z\1-\127\194-\244][\128-\191]*') do
        w=w+(ch==' ' and .28 or ch:match('^%u$') and .64 or ch:match('^[%l%d]$') and .52 or #ch>1 and .62 or .4)
    end
    return w*size
end
local function layout(t)
    local size=t.size or 12
    if type(t.text)~='string' or t.text=='' then return 0,0,0,false end
    local s=plain(t.text)
    local widest,lines,cut=0,0,false
    local boxw=t.w>1 and t.w or math.huge
    for para in (s..'\n'):gmatch('(.-)\n') do
        local full=advance(para,size)
        if not t.wrap or full<=boxw then
            lines=lines+1
            widest=math.max(widest,full)
            if full>boxw+1 then cut=true end
        else
            local line=''
            for word in para:gmatch('%S+') do
                local try=line=='' and word or line..' '..word
                if advance(try,size)<=boxw or line=='' then
                    if advance(try,size)>boxw+1 then cut=true end
                    line=try
                else
                    lines=lines+1 widest=math.max(widest,advance(line,size)) line=word
                end
            end
            lines=lines+1 widest=math.max(widest,advance(line,size))
        end
    end
    -- A line is one em high, and the next starts 1.1 em below it.
    local room=t.h>1 and math.max(0,math.floor((t.h+1-size)/(size*1.1))+1) or lines
    if t.maxLines and t.maxLines>0 then room=math.min(room,t.maxLines) end
    if lines>room then cut=true end
    local shown=math.min(lines,room)
    return math.min(widest,boxw),shown>0 and size+(shown-1)*size*1.1 or 0,lines,cut
end
function methods.GetStringWidth(t) local s=type(t.text)=='string' and plain(t.text) or '' return advance(s:gsub('\n.*',''),t.size or 12) end
function methods.GetUnboundedStringWidth(t) return methods.GetStringWidth(t) end
function methods.GetStringHeight(t) local _,_,lines=layout(t) return lines>0 and (t.size or 12)*(1+(lines-1)*1.1) or 0 end
function methods.IsTruncated(t) return select(4,layout(t)) end
function methods.GetNumLines(t) return select(3,layout(t)) end
function CreateFrame(kind,name,parent) local f=widget(kind or 'Frame',parent) if name then _G[name]=f end return f end

-- Where a region sits, from its anchors (TOPLEFT based, y down).
local offsets={TOPLEFT={0,0},TOP={.5,0},TOPRIGHT={1,0},LEFT={0,.5},CENTER={.5,.5},RIGHT={1,.5},BOTTOMLEFT={0,1},BOTTOM={.5,1},BOTTOMRIGHT={1,1}}
-- In screen units: a region's offsets and size count in its own effective scale (SetScale down its parents).
local function box(t,depth)
    depth=depth or 0
    if depth>40 or not t then return 0,0,0,0 end
    if t.all then return box(t.all,depth+1) end
    local k=scaleOf(t)
    local known={}
    for pt,a in pairs(t.points) do
        local rx,ry,rw,rh=box(a[1],depth+1)
        local o=offsets[a[2]] or offsets.TOPLEFT
        known[pt]={rx+rw*o[1]+a[3]*k,ry+rh*o[2]-a[4]*k}
    end
    local w,h=(t.w or 0)*k,(t.h or 0)*k
    local tl,br=known.TOPLEFT,known.BOTTOMRIGHT
    if tl and br then return tl[1],tl[2],br[1]-tl[1],br[2]-tl[2] end
    for pt,xy in pairs(known) do
        local o=offsets[pt] or offsets.TOPLEFT
        return xy[1]-w*o[1],xy[2]-h*o[2],w,h
    end
    if t.parent then local px,py=box(t.parent,depth+1) return px,py,w,h end
    return 0,0,w,h
end

-- 3. 17.0 and the studio, loaded in the stand-in at a Text size, every studio page opened in turn.
local core=toc('FantasyGlassUI/FantasyGlassUI.toc','FantasyGlassUI/')
local function boot(font,over)
    created={}
    _G.FantasyGlassUI17=nil
    UIParent=widget('Frame') UIParent.w,UIParent.h=1920,1080
    WorldFrame=widget('Frame')
    GetTime=function() return 100 end
    time=function() return 1700000000 end
    GetLocale=function() return 'enUS' end
    InCombatLockdown=function() return false end
    hooksecurefunc=function() end
    UnitName=function() return 'Tess' end
    UnitClass=function() return 'Mage','MAGE',8 end
    UnitExists=function() return true end
    UnitLevel=function() return 60 end
    GetRealmName=function() return 'Realm' end
    GetNormalizedRealmName=function() return 'Realm' end
    UnitGUID=function() return 'Player-1-0001' end
    GetScreenWidth=function() return 1920 end
    GetScreenHeight=function() return 1080 end
    C_Timer={After=function() end,NewTicker=function() return {Cancel=function() end} end,NewTimer=function() return {Cancel=function() end} end}
    STANDARD_TEXT_FONT='Fonts\\FRIZQT__.TTF'
    GameFontNormal={GetFont=function() return STANDARD_TEXT_FONT,12,'' end}
    NumberFontNormal=GameFontNormal
    SlashCmdList={}
    DEFAULT_CHAT_FRAME={AddMessage=function() end}
    FantasyGlassUIRemastered27DB=nil
    for _,file in ipairs(core) do assert(loadfile(file),file)('FantasyGlassUI',{}) end
    for _,file in ipairs(studio) do assert(loadfile(file),file)('FantasyGlassUI_Options',{}) end
    local F=assert(_G.FantasyGlassUI17,'17.0 started')
    local panels={}
    local panel=F.ui.panel
    F.ui.panel=function(...) local p=panel(...) panels[#panels+1]=p return p end
    F.runtime.emit('ADDON_LOADED','FantasyGlassUI')
    F.runtime.emit('PLAYER_LOGIN')
    F.runtime.emit('PLAYER_ENTERING_WORLD',true,false)
    assert(F.current and not F.safe,'17.0 is running in the stand-in')
    F.saved.font=font
    F.current.font=font
    for k,v in pairs(over or {}) do F.saved[k]=v F.current[k]=v end
    F.current.hoverTips=true
    return F,panels
end
local hubSource=assert(read('FantasyGlassUI_Options/Remastered/Hub.lua'))
local pages={'Home','Studio','Layout','Comfort','Field','Search','Review'}
for name in hubSource:gmatch('if page=="(%w+)" then F%.workspace%.open') do pages[#pages+1]=name end
-- Every font string that shows text in the panels on screen after a page opens, with its window.
local function windowOf(t,panels)
    while t do
        for _,p in ipairs(panels) do if p==t then return p end end
        t=t.parent
    end
end
local function open(font,over)
    local F,panels=boot(font,over)
    local Hub=F.providers.providers.Options
    local seen={}
    for _,page in ipairs(pages) do
        local ok=pcall(Hub.open,page)
        local list={}
        if ok then
            for _,t in ipairs(created) do
                if t.kind=='FontString' and methods.IsVisible(t) and type(t.text)=='string' and t.text:match('%S') then
                    local win=windowOf(t,panels)
                    if win and win.shown then list[#list+1]=t end
                end
            end
        end
        seen[page]={labels=list,panels=panels}
    end
    return F,seen,panels
end

-- The sizes at Text size 100 before the studio took named steps (the text sizes of every label on screen, in the
-- order they were made, for a sample of pages; for the rest, how many and their total).
local snapshot={
    Home="29 12 18 14 16 14 17 17 17 17 17 17 17 15 29 15 18 15 14 18 15 14 18 15 18 18 15 18 18 15 14 14 14 29 14 13 14 14 14 16 16 16 16 16 16 16 14 16 16 18",
    Studio="29 12 18 14 16 14 17 17 17 17 17 17 17 15 29 16 15 18 15 14 18 15 14 18 15 14 18 15 18 18 15 18 14 14 16 14 14 29 14 13 14 14 14 16 16 16 16 16 16 16 14 16 16 18",
    Layout="54:894",
    Comfort="54:894",
    Field="54:897",
    Search="53:870",
    Review="29 12 18 14 16 14 17 17 17 17 17 17 17 15 29 15 18 14 14 14 29 14 13 14 14 14 16 16 16 16 16 16 16 14 16 16 18",
    Journey="25 16 16 16 17 15 16 15 15 17 15 15 15 15 15 15 15 15 15 15 15 15 15 15 14 14 14 15 14 14",
    Atlas="22 16 16 16 16 16 16 15 16 16 16 16 15 16 15 15 15 15 15 15 15 14 14 14 15 14 14",
    Access="23 16 14 13 13 13 13 21 16 16 15 15 15 15 15 15 13 14 14 14 15 14 14",
    Arrange="34:509",
    Migration="16:247",
    Frames="49:757",
    Formation="76:1122",
    Timeline="21:336",
    Comparison="41:657",
    Recovery="32:487",
    ActionReview="55:875",
    Market="26:414",
    Components="34:546",
    Sections="15:240",
    Trends="18:288",
    Auras="55:884",
    Health="54:840",
    Gear="61:965",
    Signatures="33:559",
    Checks="25 16 16 16 16 15 15 16 15 16 15 16 15 16 15 16 15 16 15 22 17 17 15 15 15 15 15 15 15 15 15 15 15 15 14 14 14 15 14 14",
    Cooldowns="49:812",
    Compass="26 16 16 16 16 16 19 17 17 17 17 15 16 16 15 15 15 14 14 14 15 14 14",
    Notices="19:303",
    Stock="21:334",
    BudgetBook="22:340",
    Casts="43:697",
    Transfer="18:283",
    Profiler="34:543",
    Itinerary="16:254",
    Allocation="18:286",
    Compatibility="52:811",
    Resources="35:554",
    Objectives="15:236",
    Recipes="14:226",
    Basket="19:303",
    RestoreView="17:271",
    Benchmarks="37:581",
    VitalityStudio="45:704",
    Watch="19:299",
    Course="22:369",
    Alternatives="18:286",
    LegacyProfiles="19:305",
    Stability="81:1288",
    Alerts="55:882",
    CastWatch="21:333",
    Fit="37:598",
    Stacks="18:290",
    Quotes="25 16 16 16 17 16 16 15 14 14 14 15 14 14",
    PairReview="23:361",
    Bands="49:820",
    CastArt="52:828",
    QuestMap="11:172",
    Kits="51:807",
    Offers="14:217",
    Preflight="76:1234",
    Bezels="51:753",
    AuraWatch="17:272",
    Batches="33:519",
    Goals="25:405",
    Layers="44:700",
    Reading="39:606",
    Duty="25 16 16 16 16 19 18 18 18 14 18 18 14 18 18 14 18 18 14 14 13 14 13 14 13 14 13 14 13 14 13 16 15 15 15 14 14 14 15 14 14",
    Thresholds="58:873",
    Styles="22:350",
    Errands="12:190",
    Runs="27:433",
    Handoff="23:362",
    Triage="52:857",
    Pulse="25:404",
    Vault="13:204",
    Bundles="14:217",
    Floors="12:190",
    Swatches="55:869",
    Reorder="11:176",
    Pantry="13:205",
    Pressure="39:668",
    Retest="14:223",
    ProfileDesk="49:809",
    Transitions="87:1407",
    Legs="12:190",
    Funding="28:448",
    Ink="75:1198",
    Showcase="25 19 17 18 17 17 17 17 17 17 17 17 32 16 15 14 13 16 14 16 14 16 14 16 14 16 14 16 14 16 14 16 15 15 15 15 14 14 14 15 14 14",
    ClientReport="25 16 16 16 22 16 23 16 23 16 23 16 23 16 23 16 23 16 16 15 15 15 16 16 16 16 16 15 16 14 14 14 15 14 14",
    RuntimeReport="56:922",   -- (fewer live rows: party and raid now start through secure group headers, which this stand-in lacks; clickcast17 covers them)
    ClickCasting="50:741",
    Installation="25 16 16 16 15 15 15 18 16 16 18 16 16 18 16 16 18 16 16 18 16 16 18 16 16 18 16 16 16 24 16 17 16 15 15 15 14 14 14 15 14 14",
    Exchange="20:314",
    Setup="24 16 16 16 16 21 16 16 16 16 16 16 16 16 16 16 15 16 21 14 13 16 15 14 15 15 15 15 17 14 14 14 15 14 14",
    Overview="36:565",
    Controls="25 15 15 15 15 15 15 17 14 17 14 17 14 17 14 17 14 17 14 17 14 17 14 17 14 17 14 17 14 17 14 17 14 13 14 13 15 15 15 15 15 15 15 12 12 12 12 12 12 16 12 12 12 12 12 12 14 14 14 15 14 14",
    Trial="73:1063",
    Stars="42:627",
    Gallery="24 16 16 16 16 23 14 23 14 23 14 19 14 13 14 18 14 18 14 18 14 18 15 15 15 15 15 16 14 14 14 15 14 14",
    Design="36:531",
    Supplies="31:471",
    Book="23:348",
    Ledger="21:325",
    Board="36:601",
}
local at={}
local function seen(font,over)
    local key=font..(over and '+' or '')
    if not at[key] then local F,pagesSeen=open(font,over) at[key]={F=F,seen=pagesSeen} end
    return at[key].seen,at[key].F
end
test('at Text size 100 every studio text keeps its size (a snapshot of the pages)',function()
    local s=seen(100)
    local bad={}
    for _,page in ipairs(pages) do
        local sizes,sum={},0
        for _,t in ipairs(s[page].labels) do sizes[#sizes+1]=tostring(t.size) sum=sum+(t.size or 0) end
        local got=snapshot[page] and snapshot[page]:find(':',1,true) and #sizes..':'..sum or table.concat(sizes,' ')
        if snapshot[page]~=got then bad[#bad+1]=page..': '..tostring(snapshot[page])..' now '..got end
    end
    assert(#bad==0,table.concat(bad,'\n  '))
end)

-- What goes wrong with a text on a page: cut (it does not fit its box), outside (its window), or over a sibling.
local function ink(t)
    local x,y,w,h=box(t)
    local k=scaleOf(t)
    local iw,ih,_,cut=layout(t)
    iw,ih=iw*k,ih*k
    if t.w<=1 then w=iw end
    if t.h<=1 then h=ih end
    local ox=t.justifyH=='LEFT' and 0 or t.justifyH=='RIGHT' and (w-iw) or (w-iw)/2
    local oy=t.justifyV=='TOP' and 0 or t.justifyV=='BOTTOM' and (h-ih) or (h-ih)/2
    return x+ox,y+oy,iw,ih,cut
end
local function problems(font)
    local s=seen(font)
    local found,count={},0
    for _,page in ipairs(pages) do
        local list={}
        for _,t in ipairs(s[page].labels) do if t.uiFit then list[#list+1]=t end end
        for i,t in ipairs(list) do
            count=count+1
            local x,y,w,h,cut=ink(t)
            local caption=t.parent and t.parent.caption==t
            local key=page..' | '..t.text:sub(1,40)
            if cut and not caption then found[key..' | cut']=t end
            local win=windowOf(t,s[page].panels)
            local wx,wy,ww,wh=box(win)
            wh=wh+(win.dockHeight or 0)*scaleOf(win)
            if w>0 and (x<wx-1 or y<wy-1 or x+w>wx+ww+1 or y+h>wy+wh+1) then found[key..' | outside']=t end
            for j=i+1,#list do
                local u=list[j]
                if u.parent==t.parent then
                    local a,b,c,d=ink(u)
                    if math.min(x+w,a+c)-math.max(x,a)>2 and math.min(y+h,b+d)-math.max(y,b)>2 then
                        found[key..' | over '..u.text:sub(1,40)]=t
                    end
                end
            end
        end
    end
    return found,count
end
-- On purpose: the contrast review's sample is drawn at the Text size itself and reports whether it fits.
local expected={['Ink | Current objective complete | cut']=true}
test('at Text size 150 and 200 the studio text is larger, and no text is cut, outside its window or over another',function()
    local base=problems(100)
    local s100,s200=seen(100),seen(200)
    for _,font in ipairs({150,200}) do
        local found,count=problems(font)
        assert(count>2500,'the pages were measured ('..count..' texts at '..font..')')
        local new={}
        for key in pairs(found) do if not base[key] and not expected[key] then new[#new+1]=key end end
        table.sort(new)
        assert(#new==0,#new..' at Text size '..font..':\n  '..table.concat(new,'\n  '))
    end
    -- The same page's texts, larger: a sample page.
    local function sizes(s,page) local t={} for _,l in ipairs(s[page].labels) do if l.uiFit and l.parent.caption~=l then t[#t+1]=l.size end end return t end
    local a,b=sizes(s100,'Quotes'),sizes(s200,'Quotes')
    local larger=0
    for i=1,math.min(#a,#b) do if b[i]>a[i] then larger=larger+1 end end
    assert(#a>=5 and larger>=#a*.8,'most of the Quotes page is larger at 200 ('..larger..' of '..#a..')')
    local _,F=seen(200)
    assert(F.type.window==.5,'window text follows half of the Text size')
    assert(F.type.size('copy',{font=200})==24 and F.type.size('copy',{font=100})==16,'copy: 16 at 100, 24 at 200')
end)

test('a label that no longer fits shrinks back toward its size at 100, never below it',function()
    local _,F=seen(200)
    local p=F.ui.panel(400,200)
    local a=F.ui.label(p,0,0,200,30,'Short','copy')
    assert(a.size==24,'full size when it fits ('..a.size..')')
    a:SetText('A much longer line of words that cannot fit')
    assert(a.size<24 and a.size>=16,'smaller, not below 16 ('..a.size..')')
    assert(a.size==16 or not methods.IsTruncated(a),'fits at the size it took, or is at its floor')
    a:SetText('Short')
    assert(a.size==24,'back to full size for a short text')
    a:SetFormattedText('%s %s %s','formatted','text','that is too long to fit in the box here')
    assert(a.size<24,'formatted text too')
    -- A heading in its heading face keeps its face when it shrinks.
    F.art.font(a,'headline',nil,true)
    local face=a.font
    a:SetText('A heading that is far too long for this box')
    assert(a.font==face,'the same face')
end)

test('at Text size 200 (and Button text 17) every studio button caption fits or is cut with its full text in the hover hint',function()
    local s=seen(200,{controlSize=17})
    local checked,hinted=0,0
    local done={}
    for _,page in ipairs(pages) do
        for _,t in ipairs(s[page].labels) do
            local b=t.parent
            if b and b.caption==t and not done[b] then
                done[b]=true
                checked=checked+1
                if methods.IsTruncated(t) then
                    local enter=b.scripts.OnEnter
                    assert(enter,page..': '..t.text..' has a hover hint')
                    local win=windowOf(b,s[page].panels)
                    local was=win.shown
                    win.shown=true
                    enter(b)
                    local tip=(b.panel or win).helpTip or win.helpTip
                    assert(tip and tip.shown and type(tip.text.text)=='string' and tip.text.text:find(t.text,1,true),
                        page..': the hint shows "'..t.text..'"')
                    win.shown=was
                    hinted=hinted+1
                end
            end
        end
    end
    assert(checked>500,'the buttons were measured ('..checked..')')
    -- And a caption made too long for its button (a long translation, say): cut, and the hint carries it.
    local page='Quotes'
    local b
    for _,t in ipairs(s[page].labels) do if t.parent and t.parent.caption==t and t.parent.scripts.OnEnter then b=t.parent break end end
    assert(b,'a button on the Quotes page')
    local long='Recalculate every quote from the newest manual entries'
    b.caption:SetText(long)
    assert(methods.IsTruncated(b.caption),'the long caption is cut')
    local win=windowOf(b,s[page].panels)
    win.shown=true
    b.scripts.OnEnter(b)
    local tip=win.helpTip
    assert(tip and tip.shown and tip.text.text:find(long,1,true),'the hint shows the whole caption')
    local tx,ty,tw,th=box(tip)
    local wx,wy,ww,wh=box(win)
    assert(tx>=wx and ty>=wy and tx+tw<=wx+ww and ty+th<=wy+wh,'the hint is inside its window')
    print('  '..checked..' button captions at 200, '..hinted..' cut with a hint')
end)

test('at Text size 200 nothing in a studio window draws outside it that did not at 100',function()
    local function outside(font)
        local s=seen(font)
        local out={}
        for _,page in ipairs(pages) do
            for _,win in ipairs(s[page].panels) do
                if win.shown then
                    local wx,wy,ww,wh=box(win)
                    wh=wh+(win.dockHeight or 0)*scaleOf(win)
                    local function walk(t,path)
                        for i,k in ipairs(t.kids) do
                            if k.shown and k.kind~='AnimationGroup' and k.kind~='Animation' and k.kind~='MaskTexture' then
                                local x,y,w,h=box(k)
                                if k.kind=='FontString' then
                                    if type(k.text)=='string' and k.text~='' then x,y,w,h=ink(k) else w=0 end
                                end
                                if w>0 and h>0 and (x<wx-1 or y<wy-1 or x+w>wx+ww+1 or y+h>wy+wh+1) then out[page..' '..path..'.'..i]=true end
                                walk(k,path..'.'..i)
                            end
                        end
                    end
                    walk(win,'')
                end
            end
        end
        return out
    end
    local base,now=outside(100),outside(200)
    local new={}
    for k in pairs(now) do if not base[k] then new[#new+1]=k end end
    table.sort(new)
    assert(#new==0,#new..' regions:\n  '..table.concat(new,'\n  ',1,math.min(#new,20)))
end)

if failed>0 then error('labels17: '..failed..' failed') end
print('labels17: '..n..' passed')
