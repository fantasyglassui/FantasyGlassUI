-- (16.0, batch A) The settings (FantasyGlassUI_Options/Settings16.lua): compare with defaults and reset one, the setup
-- that keeps the look, the setup's pack picks, the shorter settings list and the search's pack hits.
local count = 0
local function test(name, fn) fn(); count = count + 1; print('PASS settings16: ' .. name) end
format = string.format
local function fixture()
  local printed, lists, calls = {}, {}, { setup = {}, reload = {}, applied = {} }
  ReloadUI = function() error('the add-on must never reload the game') end
  local fight = false
  InCombatLockdown = function() return fight end
  local O = {}
  O.ChangedSettings = function()
    local out = {}
    for _, k in ipairs({ 'chatBg', 'damageMeter' }) do
      if FantasyGlassUI.db[k] ~= FantasyGlassUI.defaults[k] then out[#out + 1] = { key = k, label = k, now = tostring(FantasyGlassUI.db[k]), was = tostring(FantasyGlassUI.defaults[k]) } end
    end
    return out
  end
  O.NeedReload = function(k) calls.reload[#calls.reload + 1] = k end
  O.RefreshAll = function() end
  local ns = {
    optUI = O, db = { chatBg = 40, damageMeter = false, theme = 'SMOKE', accent = 'AZURE', fontScale = 100 },
    defaults = { chatBg = 25, damageMeter = true, settingsShortTree16 = false },
    settingRows = { chatBg = { kind = 'slider', apply = function(v) calls.applied[#calls.applied + 1] = v end } },
    featureLabels = { damageMeter = 'Damage meter', fightLog = 'Fight history' }, featureInstant = {},
    playStyles = { QUESTING = {}, COLLECT = {} },
    Tr = function(_, s) return s end,
    Yes = function(v) return v == true end,
    IsSecret = function() return false end,
    Print = function(_, m, ...) printed[#printed + 1] = select('#', ...) > 0 and string.format(m, ...) or m end,
    ShowList = function(_, key, _, lines) lists[key] = lines; return { SetLines = function(_, l) lists[key] = l end } end,
    ConfirmLine = function(label, again, fn) return { left = label, again = again, click = function() fn() end } end,
    SettingsSimple = function() return false end,
    SettingRowName = function(k) return k end,
    ShowSetup = function(_, at, keep) calls.setup[#calls.setup + 1] = { at = at, keep = keep } end,
    SetPlayStyle = function() return true end,
    settingsCategories = {
      { id = 'home', title = 'Home', home = true },
      { id = 'look', title = 'Look and themes', sections = { { id = 'look:Themes' }, { id = 'look:Class colors' } } },
      { id = 'auto', title = 'Done for you', sections = { { id = 'auto:Around the game' }, { id = 'auto:Game settings' } } },
    },
  }
  FantasyGlassUI = ns
  assert(loadfile('FantasyGlassUI_Options/Settings16.lua'))()
  return ns, { printed = printed, lists = lists, calls = calls, setFight = function(v) fight = v end }
end

test('only the settings not as they came are listed, and one is reset on its own', function()
  local ns, out = fixture()
  local lines = ns:ShowCompareDefaults16()
  assert(#lines == 2 and lines[1].left:find('chatBg', 1, true) and lines[1].again:find('reset', 1, true))
  lines[1].click()
  assert(ns.db.chatBg == 25 and out.calls.applied[1] == 25 and ns.db.damageMeter == false, 'only that one')
  assert(#out.lists.CompareDefaults16 == 1, 'the list is drawn again')
  out.lists.CompareDefaults16[1].click()
  assert(ns.db.damageMeter == true and out.calls.reload[1] == 'damageMeter' and out.printed[#out.printed]:find('/reload', 1, true))
  assert(ns:ShowCompareDefaults16()[1].left:find('as Fantasy Glass UI comes', 1, true))
end)
test('a reset waits out a fight, and leaves unknown settings', function()
  local ns, out = fixture()
  out.setFight(true)
  assert(ns:ResetOneSetting16('chatBg') == false and ns.db.chatBg == 40)
  out.setFight(false)
  assert(ns:ResetOneSetting16('nothing') == false and ns:ResetOneSetting16('chatBg') == true and ns:ResetOneSetting16('chatBg') == false)
end)
test('setup again keeps the look: it opens at How you play and puts the look back', function()
  local ns, out = fixture()
  local snap = ns:SetupKeepLook16()
  assert(out.calls.setup[1].at == 2 and out.calls.setup[1].keep == snap)
  ns.db.theme, ns.db.accent = 'EMBER', 'GOLD'
  assert(ns.SetupLookRestore16(ns.db, snap) == 2 and ns.db.theme == 'SMOKE' and ns.db.accent == 'AZURE')
  assert(ns.SetupLookRestore16(ns.db, nil) == 0)
  local setup = io.open('FantasyGlassUI_Options/Setup.lua'):read('*a')
  assert(setup:find('ns.setupKeepLook16 and n == 3', 1, true), 'Your look is skipped')
  assert(io.open('FantasyGlassUI/Core.lua'):read('*a'):find('msg == "setup layout"', 1, true), '/fgui setup layout')
end)
test('the setup names the packs that fit, as text only', function()
  local ns = fixture()
  assert(ns.SetupPackText16({}) == '')
  local text = ns.SetupPackText16({ { pack = { label = 'Planner' }, status = { installed = false } }, { pack = { label = 'Gold' }, status = { installed = true } } })
  assert(text:find('Planner, Gold (switched off)', 1, true) and text:find('separate downloads', 1, true))
end)
test('the shorter list: rare sections under More, the rest where they were', function()
  local ns = fixture()
  local nav = ns.ShortNavigation16()
  assert(nav[1].home and nav[2].id == 'look' and #nav[2].sections == 1 and nav[2].sections[1].id == 'look:Themes')
  local more = nav[#nav]
  assert(more.id == 'short:more' and #more.sections == 3, 'Class colors and both Done for you sections')
  assert(#nav == 3, 'Done for you, now empty, is not listed')
  assert(ns.ShortNavGroup16({ id = 'auto:Game settings' }) == more and ns.ShortNavByID16('short:more') == more)
  assert(not ns.ShortNavOn16())
  ns.db.settingsShortTree16 = true
  assert(ns.ShortNavOn16())
  local config = io.open('FantasyGlassUI_Options/Config.lua'):read('*a')
  assert(config:find('ns.ShortNavigation16()', 1, true) and config:find('ns.ShortNavByID16(id)', 1, true))
end)
test('the search hands on the pack hits, and opens the pack manager for one', function()
  local ns = fixture()
  ns.PackSearchHits16 = function(q, limit, labels) return { { label = labels.fightLog, packID = 'analytics', packWhere = 'In the Analytics pack' } } end
  local hits = ns.SettingsPackHits16('fight')
  assert(#hits == 1 and hits[1].label == 'Fight history')
  ns.PackSearchHits16 = function() error('no') end
  assert(#ns.SettingsPackHits16('fight') == 0)
  local config = io.open('FantasyGlassUI_Options/Config.lua'):read('*a')
  assert(config:find('if hit.packID then return ns.ShowPacks16', 1, true) and config:find('hit.packWhere or', 1, true))
end)
test('the new switches are wired: default, a row, a label and a description', function()
  local core = io.open('FantasyGlassUI/Core.lua'):read('*a')
  local cats = io.open('FantasyGlassUI_Options/Categories.lua'):read('*a')
  local list = io.open('FantasyGlassUI_Options/FeatureList.lua'):read('*a')
  for _, k in ipairs({ 'packVersionLine16', 'dataSizeWatch16' }) do
    assert(core:find(k .. '%s*= false'), k .. ' starts off')
    assert(cats:find('"' .. k .. '"', 1, true) and list:find('{ "' .. k .. '"', 1, true) and list:find('    ' .. k .. ' = "', 1, true), k)
  end
  for _, k in ipairs({ 'settingsShortTree16', 'dataSizeLimit16', 'packsShow', 'doctorRun', 'compareDefaults', 'setupKeepLook', 'packStartupShow' }) do
    assert(cats:find('    ' .. k .. ' *= { kind', 1) and select(2, cats:gsub('"' .. k .. '"', '')) >= 1, k)
  end
  assert(io.open('FantasyGlassUI_Options/FantasyGlassUI_Options.toc'):read('*a'):find('Config.lua\nSettings16.lua', 1, true))
  local toc = io.open('FantasyGlassUI/FantasyGlassUI.toc'):read('*a')
  assert(toc:find('Packs16.lua\nDoctor16.lua', 1, true))
end)
print(('settings16: %d passed'):format(count))
