-- (16.0, batch A) /fgui doctor and the saved-data watch (FantasyGlassUI/Doctor16.lua).
local count = 0
local function test(name, fn) fn(); count = count + 1; print('PASS doctor16: ' .. name) end
format = string.format
local function fixture(opts)
  opts = opts or {}
  local printed, modules, jobs, data = {}, {}, {}, {}
  local fight = opts.fight
  ReloadUI = function() error('the add-on must never reload the game') end
  InCombatLockdown = function() return fight end
  SetItemRef = function() end
  local ns = {
    version = '16.0.0', db = { dataSizeWatch16 = true, dataSizeLimit16 = 1 }, root = {}, toolCommands = {}, errors = {},
    IsSecret = function(_, v) return type(v) == 'table' and v.secret end,
    Tr = function(_, s) return s end,
    Yes = function(v) return v == true end,
    Print = function(_, m, ...) printed[#printed + 1] = select('#', ...) > 0 and string.format(m, ...) or m end,
    PrintRaw = function(_, m) printed[#printed + 1] = m end,
    NewModule = function(_, key, fn) modules[key] = fn end,
    After = function(_, _, fn) fn() end,
    AfterFight = function(_, label, fn) jobs[#jobs + 1] = fn end,
    SecureHook = function() return true end,
    GoldJob = function(fn) fn() end,
    DataCommand = function(_, t) data[#data + 1] = t end,
    DataSizes = function() return { settings = 3 * 1048576, prices = 512, gold = 2 * 1048576 } end,
    DataSizeText = function(b) return string.format('about %.1f MB', b / 1048576) end,
    DATA_PARTS = { { id = 'settings', label = 'Settings and profiles' }, { id = 'gold', label = 'Ways to make gold' }, { id = 'prices', label = 'Auction prices' } },
    SettingRowName = function(k) return 'Name of ' .. k end,
  }
  for k, v in pairs(opts.ns or {}) do ns[k] = v end
  assert(loadfile('FantasyGlassUI/Doctor16.lua'))('FantasyGlassUI', ns)
  return ns, { printed = printed, modules = modules, jobs = jobs, data = data, setFight = function(v) fight = v end }
end

test('the fixes come in order, the most pressing first', function()
  local ns = fixture()
  local fixes = ns.DoctorFixes16({ safeMode = true, optionsMissing = true, failed = { 'chat' }, notRunning = 'bags',
    stepped = { { key = 'damageMeter', addon = 'Details' } }, clashes = { { text = 'A fights B.' } }, errors = 3, healthOff = { 'minimap' },
    packs = {} }, 2)
  assert(#fixes == 9, #fixes)
  assert(fixes[1]:find('Safe mode', 1, true) and fixes[2]:find('FantasyGlassUI_Options', 1, true))
  assert(fixes[3]:find('minimap', 1, true) and fixes[4]:find('chat', 1, true) and fixes[5]:find('bags', 1, true))
  assert(fixes[6]:find('Details', 1, true) and fixes[6]:find('Name of damageMeter', 1, true))
  assert(fixes[7]:find('A fights B.', 1, true) and fixes[8]:find('2 missing', 1, true) and fixes[9]:find('3 errors', 1, true))
  assert(#ns.DoctorFixes16({}) == 0 and #ns.DoctorFixes16(nil) == 0)
end)
test('a pack of another version is named with what to update', function()
  local ns = fixture({ ns = { PackVersionText16 = function(p) return 'update ' .. p.pack.label end } })
  local fixes = ns.DoctorFixes16({ packs = { { pack = { label = 'Gold' }, version = '15.7.1', older = 'pack' } } })
  assert(fixes[1] == 'update Gold')
end)
test('the self-check lines that say something is missing are counted', function()
  local ns = fixture()
  assert(ns.DoctorCountMissing16({ 'a ok', 'b MISSING', 'Starcut: NOT LOADING: x', 1 }) == 2)
  assert(ns.DoctorCountMissing16(nil) == 0)
end)
test('/fgui doctor prints the fixes numbered, and nothing in a fight', function()
  local ns, out = fixture({ ns = { initializationFailures = { chat = true }, LoadOptions = function() return true end,
    SelfCheck = function() return { 'x MISSING' } end } })
  local fixes = ns:Doctor16()
  assert(#fixes == 2 and out.printed[2]:find('^1%. ') and out.printed[3]:find('^2%. '))
  local ns2, out2 = fixture({ fight = true })
  assert(ns2:Doctor16() == nil and out2.printed[1] == 'Not during a fight.')
  local ns3, out3 = fixture()
  assert(#ns3:Doctor16() == 0 and out3.printed[1]:find('nothing to fix', 1, true))
  assert(ns.toolCommands.doctor and ns.toolCommands.changed)
end)
test('the saved-data watch: each part over the limit once a session, biggest first, with a tidy-up link', function()
  local ns, out = fixture()
  local over = ns.DataOverLimit16(ns.DataSizes(), 1)
  assert(#over == 2 and over[1].id == 'settings' and over[2].id == 'gold')
  assert(#ns.DataOverLimit16(ns.DataSizes(), 5) == 0 and #ns.DataOverLimit16(nil, 1) == 0)
  out.modules.dataSizeWatch16()
  assert(#out.printed == 2 and out.printed[1]:find('Settings and profiles', 1, true) and out.printed[1]:find(ns.DATA_WATCH_LINK16, 1, true))
  ns:DataWatchRun16()
  assert(#out.printed == 2, 'once a session')
end)
test('the watch waits for the end of a fight and does nothing when switched off', function()
  local ns, out = fixture({ fight = true })
  assert(ns:DataWatchRun16() == false and #out.jobs == 1 and #out.printed == 0)
  out.setFight(false); out.jobs[1]()
  assert(#out.printed == 2)
  local ns2, out2 = fixture()
  ns2.db.dataSizeWatch16 = false
  assert(ns2:DataWatchRun16() == false and #out2.printed == 0)
end)
test('Tidy up opens the tidy-up list, which removes nothing until you confirm', function()
  local ns, out = fixture()
  assert(ns.DataWatchLink16(ns.DATA_WATCH_LINK16) and out.data[1] == 'tidy')
  assert(not ns.DataWatchLink16('addon:other') and #out.data == 1)
  local ns2, out2 = fixture({ fight = true })
  assert(ns2.DataWatchLink16(ns2.DATA_WATCH_LINK16) and #out2.data == 0)
  local src = io.open('FantasyGlassUI/Data.lua'):read('*a')
  assert(src:find('Nothing is removed until you click the last line twice.', 1, true))
end)
print(('doctor16: %d passed'):format(count))
