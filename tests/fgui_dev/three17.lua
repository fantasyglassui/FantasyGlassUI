-- (17.0: three core folders) The core ships as three folders, not six: FantasyGlassUI holds the 16.x core and the
-- 17.0 build (FantasyGlassUI/Remastered/...), FantasyGlassUI_Options the 16.x options and the 17.0 studio
-- (FantasyGlassUI_Options/Remastered/...), FantasyGlassUI_Locales both sets of words. This checks the TOCs (every file,
-- 16.x before 17.0, every saved variable kept), that the game is asked to load folders that exist, that 17.0 starts
-- under FantasyGlassUI with its own table, and that an old 17.0 folder left behind stops and is named once in chat.
-- Run from the repository root: lua5.1 tests/fgui_dev/three17.lua (or python3 tests/fgui_dev/run.py).
unpack=unpack or table.unpack
local load=loadstring or load
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS three17: '..name) end
local function read(path) local f=io.open(path,'rb') if not f then return nil end local s=f:read('*a') f:close() return s end
local function toc(folder)
    local text=assert(read(folder..'/'..folder..'.toc'),folder..'.toc')
    local meta,files={}, {}
    for raw in (text..'\n'):gmatch('([^\n]*)\n') do
        local line=raw:gsub('\r$','')
        local k,v=line:match('^## ([%w%-]+):%s*(.-)%s*$')
        if k then meta[k]=v elseif line:match('%.lua$') or line:match('%.xml$') then files[#files+1]=line end
    end
    return meta,files,text
end
local OLD={'FantasyGlassUI_Remastered','FantasyGlassUI_Remastered_Options','FantasyGlassUI_Remastered_Locales'}

test('exactly three core folders, each with its TOC; the old 17.0 folders are gone',function()
    for _,folder in ipairs({'FantasyGlassUI','FantasyGlassUI_Options','FantasyGlassUI_Locales'}) do
        assert(read(folder..'/'..folder..'.toc'),folder..' has its TOC')
    end
    for _,folder in ipairs(OLD) do
        assert(not read(folder..'/'..folder..'.toc'),folder..' is no longer a folder of its own')
    end
    assert(read('FantasyGlassUI/Remastered/Bootstrap/Start.lua'),'17.0 lives in FantasyGlassUI/Remastered')
    assert(read('FantasyGlassUI_Options/Remastered/Hub.lua'),'the studio lives in FantasyGlassUI_Options/Remastered')
    assert(read('FantasyGlassUI_Locales/Remastered/Languages.lua'),'17.0 words live in FantasyGlassUI_Locales/Remastered')
end)

-- Every saved variable the six folders declared before, by name, so no one's settings reset.
local SAVED={'FantasyGlassUIDB','FantasyGlassUIRemasteredDB'}
for v=2,27 do SAVED[#SAVED+1]='FantasyGlassUIRemastered'..v..'DB' end
for _,k in ipairs({'Planner','Gold','Analytics','Workbench'}) do SAVED[#SAVED+1]='FantasyGlassUI17'..k..'27DB' end

test('FantasyGlassUI.toc: every saved variable kept, 16.x files first, then 17.0 in its own order',function()
    local meta,files=toc('FantasyGlassUI')
    assert(meta.Interface=='16001, 120107','both games')
    assert(meta.Version and not meta.Version:find(','),'one Version line')
    assert(not meta.RequiredDeps and not meta.LoadOnDemand,'the core loads at login')
    local have={}
    for name in meta.SavedVariables:gmatch('[^,%s]+') do assert(not have[name],name..' twice') have[name]=true end
    for _,name in ipairs(SAVED) do assert(have[name],name..' is still saved') end
    assert(not meta.SavedVariablesPerCharacter,'nothing per character, as before')
    local first17,last16
    for i,f in ipairs(files) do
        if f:match('^Remastered\\') then first17=first17 or i else last16=i end
        assert(not f:find('/',1,true),f..': the game wants backslashes')
        if f:match('%.lua$') then assert(read('FantasyGlassUI/'..f:gsub('\\','/')),f..' is there') end
    end
    assert(first17 and last16 and last16<first17,'every 16.x file loads before 17.0')
    assert(files[first17]=='Remastered\\Bootstrap\\Start.lua','17.0 starts with Start.lua')
    assert(files[#files]=='Remastered\\Bootstrap\\Launch.lua','and ends with Launch.lua')
    local count=0 for i=first17,#files do count=count+1 end
    for _,f in ipairs(files) do if f=='Remastered\\Gameplay\\GroupCooldowns.lua' then count=count-1 end end   -- (17.0 in Fantasy Glass UI: group cooldowns) one new file, counted apart
    assert(count==56,'all 56 of 17.0\'s core files (Gameplay/Clicks.lua: clickable frames): '..count)
    -- 16.x's own glue comes before 17.0, as when 17.0 was a folder that loaded after the core
    local at={} for i,f in ipairs(files) do at[f]=i end
    assert(at['Remaster17.lua'] and at['Look17.lua'] and at['Remaster17.lua']<first17)
end)

test('FantasyGlassUI_Options.toc: the 16.x options, then the whole studio, still on demand',function()
    local meta,files=toc('FantasyGlassUI_Options')
    assert(meta.LoadOnDemand=='1' and meta.RequiredDeps=='FantasyGlassUI')
    assert(meta.Interface=='16001, 120107')
    local first17,last16
    for i,f in ipairs(files) do
        if f:match('^Remastered\\') then first17=first17 or i else last16=i end
        assert(read('FantasyGlassUI_Options/'..f:gsub('\\','/')),f..' is there')
    end
    assert(last16<first17 and files[first17]=='Remastered\\Menu.lua' and files[#files]=='Remastered\\Hub.lua')
    assert(#files-first17+1==107,'all 107 studio files')   -- (17.0 in Fantasy Glass UI) TestMode.lua and ClickCasting.lua
end)

test('FantasyGlassUI_Locales.toc: the 16.x words, then 17.0\'s, still on demand',function()
    local meta,files=toc('FantasyGlassUI_Locales')
    assert(meta.LoadOnDemand=='1' and meta.RequiredDeps=='FantasyGlassUI')
    assert(files[#files]=='Remastered\\Languages.lua')
    for i=1,#files-1 do assert(not files[i]:match('^Remastered'),files[i]) end
end)

test('Bindings.xml: 17.0\'s bindings join the core\'s, names unchanged',function()
    local x=assert(read('FantasyGlassUI/Bindings.xml'))
    for _,k in ipairs({'OPTIONS','MOVE','NAVNEXT','NAVPRESS','COMFORT','NAVPREV','INPUT','WIZARD'}) do
        assert(x:find('name="FANTASYGLASSUI17_'..k..'"',1,true),k)
        assert(x:find('name="FANTASYGLASSUI_OPTIONS"',1,true))
    end
    assert(select(2,x:gsub('<Bindings>',''))==1,'one Bindings block')
    assert(not read('FantasyGlassUI/Remastered/Bindings.xml'),'no second file')
end)

-- The game as far as the add-on folders go: which exist, which are loaded, what LoadAddOn was asked.
local installed,loaded,asked
local function addons(list,on)
    installed,loaded,asked={},{},{}
    for _,a in ipairs(list) do installed[a]=true end
    for _,a in ipairs(on or {}) do loaded[a]=true end
    _G.C_AddOns={
        DoesAddOnExist=function(a) return installed[a]==true end,
        IsAddOnLoaded=function(a) return loaded[a]==true end,
        GetAddOnInfo=function(a) return a,a,'',installed[a],installed[a] and nil or 'MISSING' end,
        GetAddOnMetadata=function(a,k) if installed[a] and k=='Version' then return '16.2.1' end end,
        LoadAddOn=function(a) asked[#asked+1]=a if not installed[a] then return false,'MISSING' end loaded[a]=true return true end,
    }
end

test('17.0 asks the game for folders that exist: its studio and words are in the core\'s two',function()
    addons({'FantasyGlassUI','FantasyGlassUI_Options','FantasyGlassUI_Locales','FantasyGlassUI_Planner'},{'FantasyGlassUI'})
    local F={version='16.2.1',client={method=function(t,k) return t[k] end,get=function(fn,...) return fn(...) end}}
    _G.FantasyGlassUI17=F
    assert(loadfile('FantasyGlassUI/Remastered/Integration/Providers.lua'))('FantasyGlassUI',{})
    local P=F.providers
    assert(P.addonName('Core')=='FantasyGlassUI' and P.addonName('Options')=='FantasyGlassUI_Options'
        and P.addonName('Locales')=='FantasyGlassUI_Locales' and P.addonName('Planner')=='FantasyGlassUI_Planner')
    for _,key in ipairs({'Options','Locales','Planner','Gold','Analytics','Workbench'}) do
        local name=P.addonName(key)
        if key=='Options' or key=='Locales' or key=='Planner' then
            assert(read(name..'/'..name..'.toc'),key..' names a folder with a TOC: '..name)
        end
        assert(not name:find('Remastered'),name)
    end
    assert(P.status('Options')=='On demand' and P.status('Locales')=='On demand')
    _G.FantasyGlassUI17=nil
end)

-- A small stand-in for the chat and the core's namespace, for Start.lua and AddonLoader.lua.
local chat
local function freshChat() chat={} _G.DEFAULT_CHAT_FRAME={AddMessage=function(_,s) chat[#chat+1]=s end} end
_G.SlashCmdList={}
_G.hash_SlashCmdList={}

test('17.0 starts under FantasyGlassUI with its own table, never the 16.x namespace',function()
    freshChat()
    _G.FantasyGlassUI17=nil
    local ns={}
    assert(loadfile('FantasyGlassUI/Remastered/Bootstrap/Start.lua'))('FantasyGlassUI',ns)
    local F=_G.FantasyGlassUI17
    assert(type(F)=='table' and F~=ns,'its own global, not the core\'s private table')
    assert(F.addon=='FantasyGlassUI' and type(F.dispatch)=='function')
    assert(next(ns)==nil,'the 16.x namespace is left alone')
    assert(#chat==0,'no conflict line')
    -- every other 17.0 file reads the global, so the 16.x namespace handed to it is ignored
    for _,dir in ipairs({'FantasyGlassUI/Remastered','FantasyGlassUI_Options/Remastered','FantasyGlassUI_Locales/Remastered'}) do
        local folder=dir:match('^[^/]+')
        local _,files=toc(folder)
        for _,f in ipairs(files) do
            if f:match('^Remastered\\') and f:match('%.lua$') and f~='Remastered\\Bootstrap\\Start.lua' then
                local src=read(folder..'/'..f:gsub('\\','/'))
                local head=src:sub(1,200)
                assert(head:find('^local F=_G%.FantasyGlassUI17'),f..' reads 17.0\'s table from its global')
                assert(not src:find('local _, ?F ?= ?%.%.%.'),f..' does not take the add-on\'s private table')
            end
        end
    end
end)

test('the same files under another folder name stop, and say so',function()
    freshChat()
    _G.FantasyGlassUI17=nil
    assert(loadfile('FantasyGlassUI/Remastered/Bootstrap/Start.lua'))('FantasyGlassUI-main',{})
    assert(_G.FantasyGlassUI17==nil and #chat==1)
    -- and every other file then does nothing
    local ok=pcall(assert(loadfile('FantasyGlassUI/Remastered/Integration/Providers.lua')),'FantasyGlassUI-main',{})
    assert(ok and _G.FantasyGlassUI17==nil)
end)

-- The copy players of the 17.0 previews have: its Start.lua and the first two lines of every other core file.
local OLD_START=[[
local addon, F = ...
if addon ~= "FantasyGlassUI_Remastered" or _G.FantasyGlassUI17 ~= nil then
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("Fantasy Glass UI · conflicting copy, startup stopped.") end
    return
end
_G.FantasyGlassUI17 = F
F.addon = addon
]]
local OLD_FILE=[[
local _,F=...
if F~=_G.FantasyGlassUI17 then return end
F.oldRan=true
]]

test('an old FantasyGlassUI_Remastered folder loads after the new core (it needs FantasyGlassUI) and stops cleanly',function()
    freshChat()
    _G.FantasyGlassUI17=nil
    assert(loadfile('FantasyGlassUI/Remastered/Bootstrap/Start.lua'))('FantasyGlassUI',{})
    local F=_G.FantasyGlassUI17
    local private={}
    assert(load(OLD_START))('FantasyGlassUI_Remastered',private)
    assert(load(OLD_FILE))('FantasyGlassUI_Remastered',private)
    assert(_G.FantasyGlassUI17==F and F.addon=='FantasyGlassUI','the new copy keeps running')
    assert(not F.oldRan and not private.oldRan and private.addon==nil,'the old copy did nothing')
    assert(#chat==1 and chat[1]:find('conflicting copy',1,true),'the old copy\'s own line')
end)

-- 16.x's side: AddonLoader.lua's note about old folders.
local function core16()
    local ns={}
    ns.IsSecret=function() return false end
    ns.Tr=function(_,s) return ns.words and ns.words[s] or s end
    ns.printed={}
    ns.Print=function(self,msg,...) msg=self:Tr(msg) if select('#',...)>0 then msg=string.format(msg,...) end self.printed[#self.printed+1]=msg end
    ns.PrintRaw=function(self,msg) self.printed[#self.printed+1]=msg end
    assert(loadfile('FantasyGlassUI/AddonLoader.lua'))('FantasyGlassUI',ns)
    return ns
end

test('an old folder still installed is named once in chat, with what to do',function()
    addons({'FantasyGlassUI','FantasyGlassUI_Options','FantasyGlassUI_Locales','FantasyGlassUI_Remastered','FantasyGlassUI_Remastered_Options'},
        {'FantasyGlassUI','FantasyGlassUI_Remastered'})
    local ns=core16()
    local old=ns:OldFolders17()
    assert(#old==2 and old[1]=='FantasyGlassUI_Remastered' and old[2]=='FantasyGlassUI_Remastered_Options')
    assert(ns:OldFoldersNote()==true and #ns.printed==1)
    local line=ns.printed[1]
    assert(line:find('FantasyGlassUI_Remastered, FantasyGlassUI_Remastered_Options',1,true),line)
    assert(line:find('/reload',1,true),line)
    assert(ns:OldFoldersNote()==false and #ns.printed==1,'once')
    for _,a in ipairs(asked) do error('nothing is loaded for the check: '..a) end
end)

test('no old folder: no line; an unreadable answer is not an old folder',function()
    addons({'FantasyGlassUI','FantasyGlassUI_Options','FantasyGlassUI_Locales'},{'FantasyGlassUI'})
    local ns=core16()
    assert(#ns:OldFolders17()==0 and ns:OldFoldersNote()==false and #ns.printed==0)
    _G.C_AddOns={DoesAddOnExist=function() error('no') end,IsAddOnLoaded=function() error('no') end,GetAddOnInfo=function() error('no') end}
    ns=core16()
    assert(#ns:OldFolders17()==0 and ns:OldFoldersNote()==false)
    _G.C_AddOns=nil
    ns=core16()
    assert(#ns:OldFolders17()==0)
end)

test('the note is in all eight languages, and says to /reload in each',function()
    local src=assert(read('FantasyGlassUI_Locales/Locales17.lua'))
    local block=assert(src:match('%-%- %(three folders%)(.-)%-%- %(end three folders%)'),'its own block in Locales17.lua')
    local core=assert(read('FantasyGlassUI/AddonLoader.lua'))
    local key=assert(core:match('ns%.OLD_FOLDERS17_NOTE = "([^"]+)"'),'the English line')
    assert(block:find(key,1,true),'the block translates the line')
    for _,code in ipairs({'deDE','frFR','esES','itIT','ptBR','ruRU','koKR','zhCN'}) do
        local row=assert(block:match(code..' = "([^"]+)"'),code)
        assert(row:find('%s',1,true) and row:find('/reload',1,true),code)
    end
    local core_lua=assert(read('FantasyGlassUI/Core.lua'))
    assert(core_lua:find('ns.OldFoldersNote',1,true),'the login calls it')
    local check=assert(read('FantasyGlassUI_Options/Check.lua'))
    assert(check:find('OldFolders17',1,true),'/fgui selftest shows it')
end)

print(n..' three17 tests passed')
