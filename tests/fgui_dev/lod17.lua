-- (17.0 in Fantasy Glass UI: extras on demand) The optional extras that are OFF as they come cost no memory and no login
-- time until one is switched on: their files live in two load-on-demand folders, FantasyGlassUI_Extras (16.x:
-- nameplate extras, price scan, raid tools, combat cues, rotation helper, combat section F, run log 15.5) and
-- FantasyGlassUI_Remastered_Extras (17.0: Mythic+ timer, Follow Edit Mode, quiet when idle, boss debuffs, the
-- "What changed" tour). A folder loads at login when a switch that needs it is already on, or the moment one is
-- switched on; never in a fight (it waits for the fight to end). Switching the extra off again leaves the folder
-- loaded and its work stops as before.
-- This checks the folders and everything that lists them, and runs the two loaders (FantasyGlassUI/Folders.lua,
-- FantasyGlassUI_Remastered/Foundation/Extras.lua) in a small stand-in for the game.
unpack = unpack or table.unpack
local loadstring = loadstring or load   -- luacheck: ignore loadstring
local n = 0
local function test(name, fn) fn(); n = n + 1; print('PASS lod17: ' .. name) end
local function read(p) local f = io.open(p, 'rb') if not f then return nil end local s = f:read('*a') f:close() return s end
local function tocFiles(toc)
    local out = {}
    for line in assert(read(toc), toc):gmatch('[^\r\n]+') do
        if line:match('%.lua%s*$') and not line:match('^#') then out[#out + 1] = (line:gsub('\\', '/'):gsub('%s+$', '')) end
    end
    return out
end
local function has(list, x) for _, v in ipairs(list) do if v == x then return true end end return false end

local MOVED16 = { 'PlatesPlus.lua', 'PriceScan.lua', 'RaidTools.lua', 'CombatCues15.lua', 'RotationHelper15.lua', 'CombatSecF155.lua', 'Endgame155Runs.lua' }
local MOVED17 = { 'Gameplay/Keystone.lua', 'Integration/EditMode.lua', 'Gameplay/Resting.lua', 'Gameplay/BossAuras.lua', 'Presentation/Tour.lua' }
local EX16, EX17 = 'FantasyGlassUI_Extras', 'FantasyGlassUI_Remastered_Extras'

------------------------------------------------------------------------------------------------------------------------
-- The folders and what lists them
------------------------------------------------------------------------------------------------------------------------
test('the 16.x extras folder: load on demand, needs the core, no saved data of its own, its files out of the core', function()
    local toc = assert(read(EX16 .. '/' .. EX16 .. '.toc'), 'FantasyGlassUI_Extras.toc')
    assert(toc:find('## Interface: 16001, 120107', 1, true), 'interface line')
    assert(toc:find('## LoadOnDemand: 1', 1, true), 'load on demand')
    assert(toc:find('## RequiredDeps: FantasyGlassUI\n', 1, true) or toc:find('## RequiredDeps: FantasyGlassUI\r', 1, true), 'needs the core')
    assert(not toc:find('SavedVariables', 1, true), 'uses the core\'s saved data')
    local files, core = tocFiles(EX16 .. '/' .. EX16 .. '.toc'), tocFiles('FantasyGlassUI/FantasyGlassUI.toc')
    for _, f in ipairs(MOVED16) do
        assert(has(files, f), 'in the extras TOC: ' .. f)
        assert(not has(core, f), 'out of the core TOC: ' .. f)
        assert(read(EX16 .. '/' .. f), 'moved: ' .. f)   -- (the test runner finds an old path in its new folder: the TOC says where)
        local text = read(EX16 .. '/' .. f)
        assert(text:sub(1, 96):find('^local ns = _G%.FantasyGlassUI\nif type%(ns%) ~= "table" then return end\n'), 'header: ' .. f)
        assert(text:find('ns%.FolderFileDone%("extras", "' .. f:gsub('%.', '%%.') .. '"%)%s*$'), 'last line: ' .. f)
    end
    -- ns.FOLDERS.extras.files is the TOC's list
    local fl = read('FantasyGlassUI/Folders.lua')
    local body = assert(fl:match('extras%s*=%s*{%s*addon%s*=%s*"FantasyGlassUI_Extras",%s*files%s*=%s*(%b{})'), 'ns.FOLDERS.extras')
    local listed = {}
    for f in body:gmatch('"([%w_]+%.lua)"') do listed[#listed + 1] = f end
    assert(table.concat(listed, ',') == table.concat(files, ','), 'ns.FOLDERS.extras.files and the TOC agree')
end)

test('the 17.0 extras folder: load on demand, needs 17.0, the five extras and its last file', function()
    local toc = assert(read(EX17 .. '/' .. EX17 .. '.toc'), 'FantasyGlassUI_Remastered_Extras.toc')
    assert(toc:find('## Interface: 16001, 120107', 1, true), 'interface line')
    assert(toc:find('## LoadOnDemand: 1', 1, true), 'load on demand')
    assert(toc:find('## RequiredDeps: FantasyGlassUI_Remastered', 1, true), 'needs 17.0')
    assert(not toc:find('SavedVariables', 1, true), 'uses 17.0\'s saved data')
    local files, core = tocFiles(EX17 .. '/' .. EX17 .. '.toc'), tocFiles('FantasyGlassUI_Remastered/FantasyGlassUI_Remastered.toc')
    for _, f in ipairs(MOVED17) do
        assert(has(files, f), 'in the extras TOC: ' .. f)
        assert(not has(core, f), 'out of the 17.0 TOC: ' .. f)
        assert(read(EX17 .. '/' .. f), 'moved: ' .. f)
        assert(read(EX17 .. '/' .. f):find('^local F=_G%.FantasyGlassUI17\nif type%(F%)~="table" then return end\n'), 'header: ' .. f)
    end
    assert(files[#files] == 'Ready.lua', 'Ready.lua comes last')
    assert(has(core, 'Foundation/Extras.lua'), '17.0 loads its loader')
    local i, j = 0, 0
    for k, f in ipairs(core) do if f == 'Foundation/Runtime.lua' then i = k elseif f == 'Foundation/Extras.lua' then j = k end end
    assert(j > i, 'the loader comes after the runtime')
end)

test('packaging, versions, audits, lint, smoke and the docs list the new folders', function()
    local pkg = read('.pkgmeta')
    for _, d in ipairs({ EX16, EX17 }) do
        assert(pkg:find('FantasyGlassUI/' .. d .. ': ' .. d, 1, true), '.pkgmeta move-folders: ' .. d)
        for _, p in ipairs({ 'planner', 'gold', 'analytics', 'workbench' }) do
            assert(read('.pkgmeta-' .. p):find('  - ' .. d .. '\n', 1, true), '.pkgmeta-' .. p .. ' ignores ' .. d)
        end
        assert(read('.github/release-version.sh'):find(d .. '/' .. d .. '.toc', 1, true), 'release-version.sh: ' .. d)
        assert(read('tools/set_version.py'):find("'" .. d .. "'", 1, true), 'set_version.py FOLDERS: ' .. d)
        assert(read('tests/forever_audit.py'):find('"' .. d .. '"', 1, true), 'forever_audit.py FOLDERS: ' .. d)
        assert(read('tests/test_addon.py'):find('"' .. d .. '"', 1, true), 'test_addon.py core list: ' .. d)
        assert(read('tests/smoke.py'):find(d, 1, true), 'smoke.py loads ' .. d)
        assert(read('tests/fgui_dev/art17.lua'):find(d, 1, true), 'art17 reads ' .. d)
        assert(read('tests/fgui_dev/moved_files.py'):find(d, 1, true), 'moved_files.py finds ' .. d)
        assert(read('README.md'):find(d, 1, true), 'README names ' .. d)
        assert(read('FantasyGlassUI/README.md'):find(d, 1, true), 'the add-on README names ' .. d)
    end
    assert(read('.luacheckrc'):find('files["' .. EX17 .. '"] = remastered', 1, true), '.luacheckrc: the 17.0 extras')
    assert(read('tests/fgui_dev/glyphs17.lua'):find(EX17 .. '/' .. EX17 .. '.toc', 1, true), 'glyphs17 reads the 17.0 extras TOC')
    assert(read('FantasyGlassUI/Packs16.lua'):find('"' .. EX16 .. '"', 1, true), '/fgui perf packs reads the 16.x extras memory')
    assert(read('FantasyGlassUI/ReleaseDiagnostics.lua'):find('"' .. EX16 .. '"', 1, true), 'support: the 16.x extras folder\'s build')
    assert(read('FantasyGlassUI_Options/Check.lua'):find('Extras folder (FantasyGlassUI_Extras): ', 1, true), '/fgui check says whether it is loaded')
    assert(read('FantasyGlassUI/README.md'):find('eight Core folders', 1, true), 'the add-on README: eight Core folders')
    assert(not read('FantasyGlassUI/README.md'):find('six Core folders', 1, true), 'no six any more')
end)

------------------------------------------------------------------------------------------------------------------------
-- 16.x: FantasyGlassUI/Folders.lua's extras
------------------------------------------------------------------------------------------------------------------------
local function fixture16(opts)
    opts = opts or {}
    local combat, loads, started, after = false, {}, {}, {}
    local real = {}
    local ns = { db = {}, errors = {}, healthOff = {}, healthChecked = true, modules = {}, loaded = {},
        IsSecret = function() return false end, Yes = function(v) return v == true end, Tr = function(_, s) return s end,
        Print = function() end, GuideRegisterAction = function() end, GuideRegisterCommand = function() end,
        GuideOn = function() return false end }
    function ns:NewModule(key, fn) self.modules[#self.modules + 1] = { key = key, fn = fn } end
    function ns:AfterFight(label, fn) if not combat then return false end after[#after + 1] = { label = label, fn = fn } return true end
    ns.StartModuleLate = function(m) started[#started + 1] = m.key end
    _G.CreateFrame = function() return { RegisterEvent = function() end, SetScript = function() end } end
    _G.GetTime = function() return 1 end
    _G.IsLoggedIn = function() return opts.loggedIn ~= false end
    _G.InCombatLockdown = function() return combat end
    _G.FantasyGlassUI = ns
    _G.FantasyGlassUI17 = opts.F17
    assert(loadfile('FantasyGlassUI/AddonLoader.lua'))('FantasyGlassUI', ns)
    assert(loadfile('FantasyGlassUI/Folders.lua'))('FantasyGlassUI', ns)
    -- The game's loader: the folder's files register their modules, then each says it is done.
    _G.C_AddOns = { LoadAddOn = function(name)
        loads[#loads + 1] = name
        assert(name == EX16, 'only the extras folder: ' .. tostring(name))
        for _, f in ipairs(ns.FOLDERS.extras.files) do
            if f == 'RotationHelper15.lua' then
                ns:NewModule('rotationHelper', function() end)
                function ns:RotationCommand(t) real.rotation = t return 'real' end
            elseif f == 'PlatesPlus.lua' then
                function ns.PlateThreat16() return 'threat' end
            elseif f == 'CombatCues15.lua' then
                ns:NewModule('procAlerts', function() end)
                function ns:AssignCommand(t) real.assign = t end
            end
            ns.FolderFileDone('extras', f)
        end
        return true
    end }
    local function fight(v) combat = v end
    local function regen() combat = false local list = after after = {} for _, j in ipairs(list) do j.fn() end end
    local function keys() local out = {} for _, m in ipairs(ns.modules) do out[#out + 1] = m.key end return table.concat(out, ',') end
    return ns, { loads = loads, started = started, real = real, fight = fight, regen = regen, keys = keys }
end

test('16.x: with every extra off, nothing of the extras folder is loaded at login', function()
    local ns, t = fixture16()
    for k in pairs(ns.EXTRAS16_KEYS) do ns.db[k] = false end
    assert(ns.FolderExtrasWanted(ns.db) == false)
    ns:FolderExtrasLogin()
    assert(#t.loads == 0, 'LoadAddOn is not called')
    assert(not ns.folderReady.extras and t.keys() == '', 'no module of the folder is there')
    assert(ns.RotationCommand ~= nil and ns.PlateThreat16 == nil, 'only the stand-ins')
end)

test('16.x: every moved switch and the ways in name the folder', function()
    local ns = fixture16()
    for _, k in ipairs({ 'plateThreat16', 'plateCastTarget16', 'plateImportant16', 'plateInterrupt16', 'auctionScan', 'raidTools',
        'procAlerts', 'powerTicks', 'comboPlanner', 'rangeDot', 'healAssign', 'rotationHelper', 'castWatch', 'myAggroRim',
        'groupLowSound', 'leaveTownCheck', 'runLog', 'bossNotes' }) do
        assert(ns.EXTRAS16_KEYS[k] == true, 'needs the folder: ' .. k)
        assert(ns.FolderExtrasWanted({ [k] = true }), 'wanted with ' .. k)
    end
    for _, name in ipairs({ 'AssignCommand', 'FinisherCommand', 'RangeSpellCommand', 'RotationCommand', 'CastWatchCommand', 'ShowClassGuide',
        'ShowDeathExport', 'TalentPlanCommand', 'PlayGroupLowSound', 'DungeonReadyCommand155', 'LootHistoryCommand155', 'RunCardCommand155' }) do
        assert(ns.folderStubs[name] and ns[name] == ns.folderStubs[name], 'a stand-in loads the folder: ' .. name)
    end
end)

test('16.x: a switch already on loads the folder at login, before the features start', function()
    local ns, t = fixture16()
    ns.db.rotationHelper = true
    ns:FolderExtrasLogin()
    assert(#t.loads == 1 and t.loads[1] == EX16, 'LoadAddOn once')
    assert(ns.folderReady.extras, 'ready')
    assert(t.keys() == 'procAlerts,rotationHelper', 'its modules are registered for the start loop')
    assert(#t.started == 0, 'the login loop starts them (not the loader)')
    ns:FolderExtrasLogin()
    assert(#t.loads == 1, 'once')
end)

test('16.x: a /reload in a fight waits for it to end, then loads and starts the extras that are on', function()
    local ns, t = fixture16()
    ns.db.rotationHelper = true
    t.fight(true)
    ns:FolderExtrasLogin()
    assert(#t.loads == 0, 'not in a fight')
    t.regen()
    assert(#t.loads == 1 and ns.folderReady.extras, 'loaded once the fight is over')
    assert(table.concat(t.started, ',') == 'rotationHelper', 'the extra that is on starts then; the one that is off does not')
end)

test('16.x: switching one on mid-session loads the folder (in a fight: after it); it starts at the next /reload as before', function()
    local ns, t = fixture16()
    ns:FolderExtrasLogin()
    assert(#t.loads == 0)
    ns.db.plateThreat16 = true
    t.fight(true)
    ns.FolderExtrasCheck()
    assert(#t.loads == 0, 'not in a fight')
    t.regen()
    assert(#t.loads == 1 and ns.folderReady.extras, 'after it')
    assert(ns.PlateThreat16() == 'threat', 'the nameplate extras read the switch live')
    assert(#t.started == 0, 'a reload-only extra waits for the /reload, as every 16.x switch')
    ns.db.plateThreat16 = false
    ns.FolderExtrasCheck()
    assert(#t.loads == 1 and ns.folderReady.extras, 'switched off again: still loaded (its work stops with the switch)')
end)

test('16.x: a command of the folder loads it and hands the call on', function()
    local ns, t = fixture16()
    ns:FolderExtrasLogin()
    assert(ns:RotationCommand('reset') == 'real', 'the real command answers')
    assert(t.real.rotation == 'reset' and #t.loads == 1)
    ns:AssignCommand('Brann')
    assert(t.real.assign == 'Brann' and #t.loads == 1, 'the folder loads once')
end)

test('16.x: the fight details of the analytics pack and 17.0\'s interrupt mark need the folder too', function()
    local ns = fixture16()
    assert(not ns.FolderExtrasWanted({ fightDetails = true }), 'no analytics pack: no')
    ns.reforgedAnalyticsReady = true
    assert(ns.FolderExtrasWanted({ fightDetails = true }), 'what you forgot to press reads the rotation lists')
    local ns2 = fixture16({ F17 = { current = { interruptMark = true } } })
    assert(ns2.FolderExtrasWanted({}), '17.0\'s interrupt mark shows on 16.x nameplates')
end)

test('16.x: the core starts the login load before its features, and the moved switches still say they need a /reload', function()
    local core = read('FantasyGlassUI/Core.lua')
    local a = core:find('ns.FolderExtrasLogin', 1, true)
    local b = core:find('for _, m in ipairs(ns.modules) do', 1, true)
    assert(a and b and a < b, 'Core.lua loads the extras before the start loop')
    assert(read('FantasyGlassUI/StartupBudget15.lua'):find('ns.StartModuleLate = StartOne', 1, true), 'a late start')
    assert(read('FantasyGlassUI/FinishPolish155.lua'):find('EXTRAS16_MODULES', 1, true), 'a moved module still needs a /reload')
    assert(read('FantasyGlassUI_Options/Config.lua'):find('FolderExtrasCheck', 1, true), 'a change in the options window loads it')
    assert(read('FantasyGlassUI_Options/FeatureList.lua'):find('FolderExtrasCheck', 1, true), 'an instant switch loads it')
end)

------------------------------------------------------------------------------------------------------------------------
-- 17.0: FantasyGlassUI_Remastered/Foundation/Extras.lua
------------------------------------------------------------------------------------------------------------------------
local combat, loads17 = false, {}
local function widget()
    local t = { events = {}, shown = true }
    return setmetatable(t, { __index = function(_, k)
        if k == 'RegisterEvent' then return function(self, e) self.events[e] = true return true end end
        if k == 'UnregisterEvent' then return function(self, e) self.events[e] = nil end end
        if k == 'IsEventRegistered' then return function(self, e) return self.events[e] == true end end
        if k == 'SetScript' then return function(self, s, fn) rawset(self, s, fn) end end
        if k == 'IsShown' or k == 'IsVisible' then return function(self) return self.shown end end
        if k == 'Show' then return function(self) self.shown = true end end
        if k == 'Hide' then return function(self) self.shown = false end end
        if type(k) == 'string' and k:match('^%u') and not k:match('^On%u') then return function() end end
    end })
end
_G.CreateFrame = function() return widget() end
_G.UIParent = widget()
_G.SlashCmdList = {}
_G.DEFAULT_CHAT_FRAME = { AddMessage = function() end }
_G.InCombatLockdown = function() return combat end
_G.UnitAffectingCombat = function() return combat end
_G.GetTime = function() return 100 end
_G.debugprofilestop = function() return 1 end
_G.GetBuildInfo = function() return '12.0.7', '1', 'Jan 1 2027', 120007 end
_G.FantasyGlassUI17 = nil
_G.FantasyGlassUI = nil
-- The game's loader runs each file of the folder's TOC with the folder's own private table, as the game does.
_G.C_AddOns = { LoadAddOn = function(name)
    loads17[#loads17 + 1] = name
    assert(name == EX17, 'only the 17.0 extras folder: ' .. tostring(name))
    for _, f in ipairs(tocFiles(EX17 .. '/' .. EX17 .. '.toc')) do assert(loadfile(EX17 .. '/' .. f))(EX17, {}) end
    return true
end }
for _, file in ipairs({ 'Bootstrap/Start.lua', 'Client/Capabilities.lua', 'Foundation/Runtime.lua', 'Foundation/Extras.lua', 'Configuration/Settings.lua' }) do
    assert(loadfile('FantasyGlassUI_Remastered/' .. file))('FantasyGlassUI_Remastered', _G.FantasyGlassUI17 or {})
end
local F = _G.FantasyGlassUI17
local R, C, X = F.runtime, F.client, assert(F.extras, 'F.extras')
F.safe, F.writable = false, true
C.transitions = true
R.combatReady = function() return true end
F.ui, F.layout, F.style = {}, {}, {}
F.store = { root = {} }
local offer
F.legacy = { offer = function() return offer end }
local synced = 0
F.opponents = { tokens = {}, sync = function() synced = synced + 1 end,
    auraMode = function(v, kind)
        local m = type(v) == 'table' and v[kind == 'arena' and 'arenaAuras' or 'bossAuras']
        if (m == 'Mine' or m == 'Group') and v[kind == 'arena' and 'arenaFrames' or 'bossFrames'] == true then return m end
        return 'Off'
    end }
-- 17.0's boss frames, running before the folder is there.
local opp = R.register('Opponents', { wanted = function() return F.current.hud == true and F.current.bossFrames == true end, start = function() end })
local function set(t) local v = F.settings.resolve(t) v.hud = true F.current = v R.reconcile() end

test('17.0: with every extra off, the folder is not loaded and its owners are not there', function()
    set({})
    assert(#loads17 == 0, 'LoadAddOn is not called')
    assert(not X.loaded and F.keystone == nil and F.rest == nil and F.bossAuras == nil and F.editFollow == nil and F.tour == nil)
    assert(R.owners.Keystone == nil and R.owners.RestFade == nil, 'no owner of the folder')
    X.login()
    assert(#loads17 == 0, 'no tour due: nothing at login either')
end)

test('17.0: switching one on in a fight waits for the fight to end, then loads and starts it', function()
    combat = true
    set({ restFade = 'Frames' })
    assert(#loads17 == 0 and X.queued, 'queued in a fight')
    combat = false
    X.resume()
    assert(#loads17 == 1 and X.loaded, 'loaded after the fight')
    assert(F.rest and R.owners.RestFade and R.owners.RestFade.state == 'Active', 'its owner runs')
    assert(F.keystone and F.bossAuras and F.editFollow and F.tour, 'the whole folder is there')
end)

test('17.0: switched off again it stays loaded and its work stops', function()
    set({ restFade = 'Off' })
    assert(#loads17 == 1 and X.loaded)
    assert(R.owners.RestFade.state ~= 'Active', 'quiet when idle stops')
    set({ restFade = 'Frames' })
    assert(#loads17 == 1 and R.owners.RestFade.state == 'Active', 'and starts again without a second load')
end)

test('17.0: the cost report names both folders and whether each is loaded', function()
    local text = table.concat(X.costLines(), '\n')
    assert(text:find(EX17, 1, true) and text:find(EX16, 1, true), text)
    assert(read('FantasyGlassUI_Remastered/Foundation/Profiler.lua'):find('F.extras.costLines', 1, true), 'in /fgui status cost')
    assert(read('FantasyGlassUI_Options/Check.lua'):find('CostExtras', 1, true), 'in /fgui selftest cost without 17.0')
end)

-- A fresh 17.0 for the login cases.
local function fresh()
    loads17 = {}
    _G.FantasyGlassUI17 = nil
    for _, file in ipairs({ 'Bootstrap/Start.lua', 'Client/Capabilities.lua', 'Foundation/Runtime.lua', 'Foundation/Extras.lua', 'Configuration/Settings.lua' }) do
        assert(loadfile('FantasyGlassUI_Remastered/' .. file))('FantasyGlassUI_Remastered', _G.FantasyGlassUI17 or {})
    end
    F = _G.FantasyGlassUI17
    R, C, X = F.runtime, F.client, F.extras
    F.safe, F.writable = false, true
    C.transitions = true
    R.combatReady = function() return true end
    F.ui, F.layout, F.style = {}, {}, {}
    F.store = { root = {} }
    F.legacy = { offer = function() return offer end }
    F.opponents = { tokens = {}, sync = function() synced = synced + 1 end, auraMode = function() return 'Off' end }
end

test('17.0: a switch on at login loads the folder at login; on WoW: Forever the retail-only ones do not', function()
    fresh()
    _G.GetBuildInfo = function() return '1.60.1', '1', 'Jan 1 2027', 16001 end
    F.current = F.settings.resolve({ keystoneTimer = true })
    R.reconcile()
    assert(#loads17 == 0, 'the Mythic+ timer never starts on WoW: Forever: nothing to load')
    _G.GetBuildInfo = function() return '12.0.7', '1', 'Jan 1 2027', 120007 end
    fresh()
    F.current = F.settings.resolve({ keystoneTimer = true })
    R.reconcile()
    assert(#loads17 == 1 and X.loaded and R.owners.Keystone, 'loaded at login on retail')
end)

test('17.0: boss debuffs join 17.0\'s boss frames that already run', function()
    fresh()
    local o = R.register('Opponents', { wanted = function() return true end, start = function() end })
    F.opponents.auraMode = function(v, kind) return kind == 'boss' and v.bossAuras or 'Off' end
    F.current = F.settings.resolve({})
    R.reconcile()
    assert(o.state == 'Active' and not o.listeners.UNIT_AURA)
    local before = synced
    F.current = F.settings.resolve({ bossAuras = 'Mine' })
    R.reconcile()
    assert(#loads17 == 1 and F.bossAuras, 'loaded')
    assert(o.listeners.UNIT_AURA, 'the boss frames hear the auras now')
    assert(synced > before, 'and are laid out again with room for the row')
end)

test('17.0: the "What changed" tour loads the folder for a 16.2 player who has not taken it, and /fgui tour', function()
    fresh()
    F.current = F.settings.resolve({})
    offer = nil
    X.login()
    assert(#loads17 == 0, 'a new player: no tour, nothing loaded')
    offer = 'Default'
    F.store.root.tour = 'done'
    X.login()
    assert(#loads17 == 0, 'taken already: nothing loaded')
    F.store.root.tour = nil
    X.login()
    assert(#loads17 == 1 and F.tour, 'due: loaded at login')
    fresh()
    F.current = F.settings.resolve({})
    offer = nil
    combat = true
    assert(X.tour() == F.T('The tour waits until the fight is over.'), 'not in a fight')
    assert(#loads17 == 0)
    combat = false
    local ok, msg = pcall(X.tour)   -- (the stand-in has no real windows: opening may stop there)
    assert(#loads17 == 1 and F.tour, '/fgui tour loads it: ' .. tostring(ok) .. ' ' .. tostring(msg))
    local launch = read('FantasyGlassUI_Remastered/Bootstrap/Launch.lua')
    assert(launch:find('F.extras.tour(args)', 1, true), '/fgui tour goes through the loader')
    assert(launch:find('F.extras.login()', 1, true), 'the login asks the loader first')
    assert(launch:find('F.extras.resume()', 1, true), 'the end of a fight resumes a queued load')
end)

test('17.0: a missing or switched-off folder is said once, and not tried again on every change', function()
    fresh()
    local calls = 0
    local said = {}
    F.say = function(s) said[#said + 1] = s end
    local was = _G.C_AddOns.LoadAddOn
    _G.C_AddOns.LoadAddOn = function() calls = calls + 1 return false, 'DISABLED' end
    F.current = F.settings.resolve({ restFade = 'Frames' })
    F.current.hud = true
    R.reconcile() R.reconcile() R.reconcile()
    assert(calls == 1 and #said == 1, 'one try, one line: ' .. calls .. ' ' .. #said)
    assert(said[1]:find(EX17, 1, true), said[1])
    _G.C_AddOns.LoadAddOn = was
end)

print(n .. ' lod17 tests passed')
