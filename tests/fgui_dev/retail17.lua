-- (17.0) Retail World of Warcraft as well as WoW: Forever: which client this is (FantasyGlassUI/ClientValues.lua and
-- 17.0's Client/Capabilities.lua), and a sample of the paths that stand down on retail: the planner pack is never
-- wanted (AddonLoader.lua) nor loaded (Folders.lua, 17.0's Integration/Providers.lua), and the parts made for
-- WoW: Forever alone say why. On WoW: Forever nothing changes.
unpack = unpack or table.unpack
local n = 0
local function test(name, fn) fn() n = n + 1 print('PASS retail17: ' .. name) end

local BUILD
local function client(version, build, toc)
    if version == nil then BUILD = nil; GetBuildInfo = nil; return end
    BUILD = { version, build, 'Dec  2 2026', toc }
    GetBuildInfo = function() return unpack(BUILD) end
end
SECRET = {}
local frame = {}
function frame.RegisterEvent() end
function frame.SetScript() end
function CreateFrame() return frame end
issecretvalue = function(v) return v == SECRET end

-- The core's namespace, as far as these files reach into it.
local function core()
    local ns = { errors = {}, printed = {}, healthOff = {}, loaded = {} }
    function ns:Print(msg, ...) self.printed[#self.printed + 1] = select('#', ...) > 0 and msg:format(...) or msg end
    function ns:Tr(s) return s end
    assert(loadfile('FantasyGlassUI/ClientValues.lua'))('FantasyGlassUI', ns)
    return ns
end

test('WoW: Forever is Forever, not retail, and nothing is off there', function()
    client('1.60.1', '71037', 16001)
    local ns = core()
    assert(ns.IsForever == true and ns.IsRetail == false, 'Forever')
    assert(ns.interface == 16001 and ns.clientName == 'WoW: Forever')
    for key in pairs(ns.RETAIL_OFF) do assert(ns:ClientOff(key) == nil, key .. ' is off on Forever') end
    client('1.60.2', '72000', 16002)
    assert(core().IsForever == true, 'a later Forever patch is still Forever')
end)

test('retail 12.x is retail: the swing timer and the planner are off, with a reason', function()
    client('12.1.7', '71586', 120107)
    local ns = core()
    assert(ns.IsRetail == true and ns.IsForever == false and ns.clientName == 'Retail')
    for _, key in ipairs({ 'swingTimer', 'planner', 'questGuide', 'minimapPlanner', 'shareRoute' }) do
        local why = ns:ClientOff(key)
        assert(type(why) == 'string' and #why > 10, key .. ' has a reason')
    end
    for _, key in ipairs({ 'unitFrames', 'actionBars', 'minimap', 'bagWindow', 'chat', 'gold', 'damageMeter' }) do
        assert(ns:ClientOff(key) == nil, key .. ' runs on retail')
    end
    assert(ns:ClientOff(nil) == nil and ns:ClientOff(5) == nil)
end)

test('an unreadable or hidden build is neither client (as before)', function()
    client(nil)
    local ns = core()
    assert(ns.IsRetail == false and ns.IsForever == false and ns.clientName == 'unknown')
    assert(ns:ClientOff('swingTimer') == nil)
    client('12.1.7', '71586', SECRET)
    ns = core()
    assert(ns.IsRetail == false and ns.interface == nil, 'a hidden interface number is not read')
    GetBuildInfo = function() error('refused') end
    assert(core().IsRetail == false)
    client('5.5.0', '1', 50500)
    ns = core()
    assert(ns.IsRetail == false and ns.IsForever == false, 'a classic client is neither')
    -- an 11.x build (the test harness's readable mode) is not retail: retail is 12.x
    client('11.2.0', '1', 110200)
    ns = core()
    assert(ns.IsRetail == false, 'an 11.x build is not retail')
end)

test('the messaging rule names the right game', function()
    C_ChatInfo = { InChatMessagingLockdown = function() return true end }
    client('12.1.7', '71586', 120107)
    local ns = core()
    assert(ns:SayMessagingLocked() == true)
    assert(ns.printed[1]:find('^The game does not let'), ns.printed[1])
    client('1.60.1', '71037', 16001)
    ns = core()
    ns:SayMessagingLocked()
    assert(ns.printed[1]:find('^WoW Forever does not let'), ns.printed[1])
    C_ChatInfo = nil
end)

-- The planner pack's recorders and guide (AddonLoader.lua: ns:ReforgedRecorderWanted)
local INSTALLED = { FantasyGlassUI_Planner = true, FantasyGlassUI_Gold = true }
C_AddOns = {
    IsAddOnLoaded = function() return false end,
    DoesAddOnExist = function(name) return INSTALLED[name] == true end,
    GetAddOnInfo = function(name) return name, name, '', true, INSTALLED[name] and 'DEMAND_LOADED' or 'MISSING' end,
}
local function loader(ns)
    local chunk = assert(loadfile('FantasyGlassUI/AddonLoader.lua'))
    pcall(chunk, 'FantasyGlassUI', ns)            -- (the rest of the file may want more of the game: only the function is tested)
    assert(type(ns.ReforgedRecorderWanted) == 'function')
    return ns
end

test('the planner pack is never wanted on retail, and is on Forever', function()
    client('1.60.1', '71037', 16001)
    local ns = loader(core())
    assert(ns:ReforgedRecorderWanted('FantasyGlassUI_Planner') == true, 'Forever: installed planner is wanted')
    client('12.1.7', '71586', 120107)
    ns = loader(core())
    assert(ns:ReforgedRecorderWanted('FantasyGlassUI_Planner') == false, 'retail: the planner is not wanted')
    assert(ns:ReforgedRecorderWanted('FantasyGlassUI_Gold') == true, 'retail: gold still is')
    assert(ns:ReforgedRecorderWanted('FantasyGlassUI_Planner', 'FantasyGlassUI_Gold') == true, 'either: gold')
    INSTALLED.FantasyGlassUI_Gold = nil
    assert(ns:ReforgedRecorderWanted('FantasyGlassUI_Planner', 'FantasyGlassUI_Gold') == false)
    INSTALLED.FantasyGlassUI_Gold = true
end)

-- The planner folder (Folders.lua: ns:LoadFolder)
local function folders(ns)
    ns.healthChecked = true
    ns.tried = {}
    function ns:CanColdLoadAddon() return true end
    function ns:TryLoadAddon(addon) self.tried[#self.tried + 1] = addon; return false, 'MISSING' end
    function ns:RegisterCommand() end
    IsLoggedIn = function() return true end
    GetTime = function() return 100 end
    pcall(assert(loadfile('FantasyGlassUI/Folders.lua')), 'FantasyGlassUI', ns)
    assert(type(ns.LoadFolder) == 'function')
    return ns
end

test('retail refuses the planner folder and says why; Forever still tries it', function()
    client('12.1.7', '71586', 120107)
    local ns = folders(core())
    assert(ns:LoadFolder('planner') == false)
    assert(#ns.tried == 0, 'the planner add-on was not asked for on retail')
    assert(ns.printed[1] and ns.printed[1]:find('made for WoW: Forever', 1, true), tostring(ns.printed[1]))
    assert(ns:LoadFolder('planner', true) == false and #ns.printed == 1, 'a quiet load says nothing')
    ns:LoadFolder('gold', true)
    assert(ns.tried[1] == 'FantasyGlassUI_Gold', 'the gold folder still loads on retail')
    client('1.60.1', '71037', 16001)
    ns = folders(core())
    ns:LoadFolder('planner', true)
    assert(ns.tried[1] == 'FantasyGlassUI_Planner', 'Forever: the planner folder is asked for')
end)

-- Starting a part (Core.lua: ns:ReforgedFeatureAvailable, asked by the login's module loop and the options)
local function features(ns)
    pcall(assert(loadfile('FantasyGlassUI/Core.lua')), 'FantasyGlassUI', ns)   -- (only its early functions are used)
    assert(type(ns.ReforgedFeatureAvailable) == 'function')
    return ns
end

test('the parts made for Forever do not start on retail; the rest do', function()
    client('12.1.7', '71586', 120107)
    local ns = features(core())
    assert(ns:ReforgedFeatureAvailable('swingTimer') == false)
    assert(ns:ReforgedFeatureAvailable('unitFrames') == true and ns:ReforgedFeatureAvailable('actionBars') == true)
    client('1.60.1', '71037', 16001)
    ns = features(core())
    assert(ns:ReforgedFeatureAvailable('swingTimer') == true, 'Forever: the swing timer starts')
end)

test('the self-check does not count the swing timer\'s range check as a fault on retail', function()
    local function check()
        local ns = core()
        FantasyGlassUI = ns                                      -- (the options folder reads the core's namespace from here)
        pcall(assert(loadfile('FantasyGlassUI_Options/Check.lua')))
        assert(type(ns.CheckFunctionLine) == 'function')
        return ns
    end
    local function absent() return false end
    client('12.1.7', '71586', 120107)
    local text, fault = check().CheckFunctionLine('C_SwingTimer.IsTargetWithinSwingRange', absent)
    assert(fault == false and text:find('not on retail', 1, true), text)
    client('1.60.1', '71037', 16001)
    text, fault = check().CheckFunctionLine('C_SwingTimer.IsTargetWithinSwingRange', absent)
    assert(fault == true and text == 'MISSING', 'Forever: as before')
end)

-- 17.0: the client, and the planner as a provider
local function seventeen()
    local F = { version = '16.2.1', text = {}, runtime = { loading = false, combatReady = function() return true end } }
    function F.T(k) return k end
    function F.finite(v) return type(v) == 'number' and v == v and v > -math.huge and v < math.huge end
    function F.clean(s, max) return type(s) == 'string' and #s > 0 and #s <= (max or 64) end
    FantasyGlassUI17 = F
    assert(loadfile('FantasyGlassUI/Remastered/Client/Capabilities.lua'))('FantasyGlassUI', F)
    assert(loadfile('FantasyGlassUI/Remastered/Integration/Providers.lua'))('FantasyGlassUI', F)
    return F
end

test('17.0 knows which client it runs on', function()
    client('1.60.1', '71037', 16001)
    local F = seventeen()
    assert(F.client.forever() == true and F.client.retail() == false)
    client('12.1.7', '71586', 120107)
    F = seventeen()
    assert(F.client.forever() == false and F.client.retail() == true)
    client(nil)
    F = seventeen()
    assert(F.client.forever() == false and F.client.retail() == false)
end)

test('17.0 never loads the planner on retail, and says why', function()
    C_AddOns.GetAddOnMetadata = function() return '16.2.1' end
    client('1.60.1', '71037', 16001)
    local F = seventeen()
    assert(F.providers.status('Planner') == 'On demand', F.providers.status('Planner'))
    client('12.1.7', '71586', 120107)
    F = seventeen()
    assert(F.providers.status('Planner') == 'Made for WoW: Forever')
    assert(F.providers.status('Gold') == 'On demand', 'gold still loads on retail')
    InCombatLockdown = function() return false end
    UnitAffectingCombat = function() return false end
    local pack, why = F.providers.require('Planner')
    assert(pack == nil and why == 'Planner · Made for WoW: Forever', tostring(why))
end)

print('retail17: ' .. n .. ' tests passed')
