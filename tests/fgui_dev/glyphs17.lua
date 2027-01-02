-- (17.0 in Fantasy Glass UI) 17.0 writes with the game's own font (GameFontNormal), which has no arrows, stars, check
-- marks, bullets or math signs: they show as empty boxes. Every file each 17.0 TOC loads, and the core and pack files
-- that feed 17.0, must use plain characters (> » · - ~) or a game texture (|T...|t) instead. The same blocks as
-- tests/smoke.py GLYPH_BLOCKS.
local BLOCKS={{0x2022,0x2022,'bullet'},{0x2190,0x21FF,'arrows'},{0x2200,0x23FF,'math and technical symbols'},
    {0x2500,0x25FF,'box drawing and shapes'},{0x2600,0x27BF,'symbols and dingbats'},{0x2900,0x2BFF,'more arrows'},
    {0xFFFD,0xFFFD,'replacement character'},{0x1F000,0x10FFFF,'emoji'}}
local function read(p) local f=io.open(p,'rb') if not f then return nil end local s=f:read('*a') f:close() return s end
-- Code points of a UTF-8 line, one by one (a broken sequence counts as U+FFFD).
local function points(s)
    local i,n=1,#s
    return function()
        if i>n then return nil end
        local c=s:byte(i)
        local len=c<0x80 and 1 or c>=0xF0 and 4 or c>=0xE0 and 3 or c>=0xC0 and 2 or 1
        local cp=len==1 and (c<0x80 and c or 0xFFFD) or (c%(2^(7-len)))
        for k=1,len-1 do
            local b=s:byte(i+k)
            if not b then cp=0xFFFD break end
            cp=cp*64+b%64
        end
        i=i+len
        return cp
    end
end
local files={}
for _,toc in ipairs({'FantasyGlassUI_Remastered/FantasyGlassUI_Remastered.toc','FantasyGlassUI_Remastered_Options/FantasyGlassUI_Remastered_Options.toc',
    'FantasyGlassUI_Remastered_Locales/FantasyGlassUI_Remastered_Locales.toc','FantasyGlassUI_Remastered_Extras/FantasyGlassUI_Remastered_Extras.toc'}) do
    local folder=toc:match('^[^/]+')
    local text=assert(read(toc),toc)
    for line in text:gmatch('[^\r\n]+') do
        if line:match('%.lua%s*$') and not line:match('^#') then files[#files+1]=folder..'/'..line:gsub('\\','/'):gsub('%s+$','') end
    end
end
for _,f in ipairs({'FantasyGlassUI/Remaster17.lua','FantasyGlassUI/Look17.lua','FantasyGlassUI/Look17Art.lua','FantasyGlassUI/Plates17.lua','FantasyGlassUI_Planner/Provider17.lua',
    'FantasyGlassUI_Gold/Provider17.lua','FantasyGlassUI_Analytics/Provider17.lua','FantasyGlassUI_Workbench/Provider17.lua',
    'FantasyGlassUI_Extras/PlatesPlus.lua'}) do files[#files+1]=f end
assert(#files>=100,'the 17.0 TOCs list its files: '..#files)
local bad={}
for _,f in ipairs(files) do
    local text=assert(read(f),'a file its TOC names: '..f)
    local n=0
    for line in (text..'\n'):gmatch('([^\n]*)\n') do
        n=n+1
        for cp in points(line) do
            for _,b in ipairs(BLOCKS) do
                if cp>=b[1] and cp<=b[2] then bad[#bad+1]=string.format('%s:%d: U+%04X (%s)',f,n,cp,b[3]) end
            end
        end
    end
end
assert(#bad==0,"characters the game font can't draw:\n"..table.concat(bad,'\n'))
print('PASS glyphs17: '..#files.." 17.0 files use only characters the game font draws")
