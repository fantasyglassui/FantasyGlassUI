-- (16.0, batch A) The packs from the core (FantasyGlassUI/Packs16.lua): the pack manager, the version line, the
-- pack search, the setup's picks, Report a problem's lines and the login time by pack.
local count = 0
local function test(name, fn) fn(); count = count + 1; print('PASS packs16: ' .. name) end
format = string.format; date = os.date
local function fixture(addons, opts)
  opts = opts or {}
  local printed, lists, copies, sections, modules = {}, {}, {}, {}, {}
  local disabled, enabled, saved = {}, {}, 0
  ReloadUI = function() error('the add-on must never reload the game') end
  UnitName = function() return 'Tester' end
  debugprofilestop = function() return 0 end
  InCombatLockdown = function() return false end
  C_AddOns = {
    DoesAddOnExist = function(n) local a = addons[n]; return a ~= nil and a ~= false end,
    GetAddOnInfo = function(n)
      local a = addons[n]
      if not a then return n, n, '', false, 'MISSING' end
      if a.disabled then return n, n, '', false, 'DISABLED' end
      return n, n, '', true, nil
    end,
    IsAddOnLoaded = function(n) local a = addons[n]; return a and a.loaded or false end,
    GetAddOnMetadata = function(n, k) local a = addons[n]; return a and k == 'Version' and a.version or nil end,
    DisableAddOn = function(n) disabled[#disabled + 1] = n end,
    EnableAddOn = function(n) enabled[#enabled + 1] = n end,
    SaveAddOns = function() saved = saved + 1 end,
  }
  local ns = {
    version = '16.0.0', db = { theme = 'SMOKE', accent = 'AZURE', fontStyle = 'BARLOW' }, style = 'GLASS', profile = 'Default',
    root = opts.root or {}, toolCommands = {}, featureLabels = { fightLog = 'Fight history', questGuide = 'Quest guides', minimapGold = 'Minimap button: gold' },
    IsSecret = function(_, v) return type(v) == 'table' and v.secret end,
    Tr = function(_, s) return s end,
    Print = function(_, m, ...) printed[#printed + 1] = select('#', ...) > 0 and string.format(m, ...) or m end,
    PrintRaw = function(_, m) printed[#printed + 1] = m end,
    NewModule = function(_, key, fn) modules[key] = fn end,
    After = function(_, _, fn) fn() end,
    AddReportSection = function(key, fn) sections[key] = fn end,
    TryLoadAddon = function(_, name) return true end,
    ShowList = function(_, key, title, lines) lists[key] = lines; return { SetLines = function(_, l) lists[key] = l end } end,
    ShowCopyBox = function(_, text, caption) copies[#copies + 1] = { text = text, caption = caption } end,
    AccentHex = function() return '' end,
    CanColdLoadAddon = function() return true end,
    Trim = function(s) return (s:gsub('^%s+', ''):gsub('%s+$', '')) end,
    reforgedAnalyticsKeys = { fightLog = true },
    ConfirmLine = function(label, again, fn) return { left = label, action = true, click = function() fn() end } end,
  }
  ns.ConfirmLine = ns.ConfirmLine
  assert(loadfile('FantasyGlassUI/Packs16.lua'))('FantasyGlassUI', ns)
  return ns, { printed = printed, lists = lists, copies = copies, sections = sections, modules = modules, disabled = disabled, enabled = enabled, saved = function() return saved end }
end
local ALL = { FantasyGlassUI_Planner = { version = '16.0.0' }, FantasyGlassUI_Gold = { version = '16.0.0' },
              FantasyGlassUI_Analytics = { version = '16.0.0', loaded = true }, FantasyGlassUI_Workbench = { version = '16.0.0', loaded = true } }

test('every pack is listed with its CurseForge page, and the switch starts off', function()
  local ns = fixture(ALL)
  assert(#ns.PACKS16 == 4)
  for _, p in ipairs(ns.PACKS16) do assert(p.link:find('^https://www%.curseforge%.com/wow/addons/fantasy%-glass%-ui%-')) end
  local core = io.open('FantasyGlassUI/Core.lua'):read('*a')
  assert(core:find('packVersionLine16 = false', 1, true) and core:find('dataSizeWatch16  = false', 1, true) and core:find('settingsShortTree16 = false', 1, true))
  assert(ns.toolCommands.packs, '/fgui packs')
end)
test('what the game says about each pack', function()
  local ns = fixture({ FantasyGlassUI_Gold = { disabled = true, version = '15.7.1' }, FantasyGlassUI_Analytics = { loaded = true, version = '16.0.0' } })
  local s = ns.PackStatuses16()
  assert(s.planner.installed == false and s.gold.installed == true and s.gold.enabled == false and s.gold.version == '15.7.1')
  assert(s.analytics.loaded and s.analytics.enabled and s.analytics.version == '16.0.0')
  local text = ns.PackStateText16(s.planner); assert(text == 'not installed')
  assert(ns.PackStateText16(s.gold) == 'switched off' and ns.PackStateText16(s.analytics) == 'running')
end)
test('hidden or failing answers are never taken as a state', function()
  local ns = fixture({})
  C_AddOns = { DoesAddOnExist = function() return { secret = true } end, GetAddOnInfo = function() error('no') end }
  local s = ns.PackStatus16(ns.PACKS16[1])
  assert(s.installed == nil and s.version == nil)
  assert(ns.PackStatus16(ns.PACKS16[1], 'nothing').installed == nil)
end)
test('versions compare by number', function()
  local ns = fixture({})
  assert(ns.PackVersionCompare16('15.7.1', '16.0.0') == -1 and ns.PackVersionCompare16('15.10.0', '15.9.9') == 1)
  assert(ns.PackVersionCompare16('16.0', '16.0.0') == 0 and ns.PackVersionCompare16('x', '1') == nil)
end)
test('the version line: once for each pair, saying which to update', function()
  local root = {}
  local ns, out = fixture({ FantasyGlassUI_Gold = { version = '15.7.1' }, FantasyGlassUI_Planner = { version = '16.0.0' } }, { root = root })
  assert(ns:PackVersionLine16(root) == 1)
  assert(out.printed[1]:find('Gold', 1, true) and out.printed[1]:find('update the Gold pack', 1, true))
  assert(ns:PackVersionLine16(root) == 0 and #out.printed == 1)
  ns.version = '16.0.1'                                  -- (a new pair: said again)
  assert(ns:PackVersionLine16(root) == 2)
  local ns2, out2 = fixture({ FantasyGlassUI_Gold = { version = '16.1.0' } }, { root = {} })
  assert(ns2:PackVersionLine16() == 1 and out2.printed[1]:find('update Fantasy Glass UI (the core)', 1, true))
  assert(out.modules.packVersionLine16, 'it is a module, started only when switched on')
end)
test('switching a pack off or on writes the AddOns list for the next login only', function()
  local ns, out = fixture(ALL)
  assert(ns:SetPackEnabled16('gold', false))
  assert(out.disabled[1] == 'FantasyGlassUI_Gold' and out.saved() == 1)
  assert(out.printed[#out.printed]:find('/reload', 1, true))
  assert(ns.PackStatus16(ns.PackByID16('gold')).pending == 'off')
  assert(ns:SetPackEnabled16('planner', true) and out.enabled[1] == 'FantasyGlassUI_Planner')
  assert(not ns:SetPackEnabled16('core', false) and not ns:SetPackEnabled16('nothing', true))
  C_AddOns.DisableAddOn = nil
  assert(not ns:SetPackEnabled16('gold', false))
end)
test('the pack manager: a missing pack gives its link to copy, an installed one a click-twice switch', function()
  local ns, out = fixture({ FantasyGlassUI_Analytics = { loaded = true, version = '16.0.0' } })
  local lines = ns:ShowPacks16()
  local link, switch
  for _, l in ipairs(lines) do
    if type(l.left) == 'string' and l.left:find('CurseForge', 1, true) and not link then link = l end
    if type(l.left) == 'string' and l.left:find('Switch off', 1, true) then switch = l end
  end
  assert(link and switch, 'a link line and a switch line')
  link.click()
  assert(out.copies[1].text:find('fantasy%-glass%-ui%-planner'), 'the first missing pack is the planner')
  switch.click()
  assert(out.disabled[1] == 'FantasyGlassUI_Analytics')
end)
test('the search names switches of packs that are not there', function()
  local ns = fixture({ FantasyGlassUI_Planner = { version = '16.0.0' } })
  local hits = ns.PackSearchHits16('fight hist')
  assert(#hits == 1 and hits[1].packID == 'analytics' and hits[1].packWhere:find('not installed', 1, true))
  hits = ns.PackSearchHits16('auction')
  assert(#hits == 1 and hits[1].packID == 'gold' and hits[1].label:find('Gold', 1, true))
  assert(#ns.PackSearchHits16('quest guides') == 0, 'the planner is there')
  assert(#ns.PackSearchHits16('a') == 0 and #ns.PackSearchHits16({ secret = true }) == 0)
end)
test('the setup suggests the packs that fit, only those not there or off', function()
  local ns = fixture({ FantasyGlassUI_Gold = { disabled = true } })
  local picks = ns.PackPicks16({ QUESTING = true, COLLECT = true, GROUPS = true, PVP = true })
  assert(#picks == 3 and picks[1].pack.id == 'planner' and picks[2].pack.id == 'gold' and picks[3].pack.id == 'analytics')
  assert(#ns.PackPicks16({}) == 0)
  local ns2 = fixture(ALL)
  assert(#ns2.PackPicks16({ QUESTING = true, COLLECT = true, GROUPS = true }) == 0)
end)
test('Report a problem: the theme, each pack and version, the last five settings changed', function()
  local root = { history = { Default = { changes = {} } } }
  for i = 1, 7 do root.history.Default.changes[i] = { path = 'key' .. i, old = 'true', new = 'false', t = 1700000000 + i } end
  local ns, out = fixture({ FantasyGlassUI_Gold = { version = '15.7.1' } }, { root = root })
  local lines = out.sections.packs16()
  local text = table.concat(lines, '\n')
  assert(text:find('theme SMOKE', 1, true) and text:find('FantasyGlassUI_Gold', 1, true) and text:find('15.7.1', 1, true))
  assert(text:find('not installed', 1, true) and text:find('key5', 1, true) and not text:find('key6', 1, true))
end)
test('the login time by folder: the core, then each pack', function()
  local ns = fixture({})
  assert(ns.FolderOfStack16('Interface/AddOns/FantasyGlassUI/Core.lua:3570: in function\nInterface/AddOns/FantasyGlassUI_Analytics/Lifetime.lua:272: in main chunk') == 'FantasyGlassUI_Analytics')
  assert(ns.FolderOfStack16('Interface\\AddOns\\FantasyGlassUI\\Core.lua:1\nInterface\\AddOns\\FantasyGlassUI\\Chat.lua:9') == 'FantasyGlassUI')
  assert(ns.FolderOfStack16({ secret = true }) == nil)
  local rows = ns.PackStartupRows16({ chat = { ms = 10 }, fightLog = { ms = 4 }, nexus = { ms = 2 } }, { nexus = 'FantasyGlassUI_Workbench' }, { FantasyGlassUI_Gold = 7 }, { FantasyGlassUI = 2048 })
  assert(rows[1].addon == 'FantasyGlassUI' and rows[1].ms == 10 and rows[1].kb == 2048)
  local by = {}
  for _, r in ipairs(rows) do by[r.addon] = r end
  assert(by.FantasyGlassUI_Analytics.ms == 4 and by.FantasyGlassUI_Workbench.ms == 2 and by.FantasyGlassUI_Gold.loadMs == 7)
  local core = io.open('FantasyGlassUI/Core.lua'):read('*a')
  assert(core:find('ns.NoteModuleFolder16', 1, true), 'NewModule notes the folder')
  assert(io.open('FantasyGlassUI/Insight.lua'):read('*a'):find('word == "packs"', 1, true), '/fgui perf packs')
end)
test('nothing here reloads, installs or sends', function()
  local src = io.open('FantasyGlassUI/Packs16.lua'):read('*a')
  for _, bad in ipairs({ 'ReloadUI%(', 'SendChatMessage', 'SendAddonMessage', 'LoadAddOn%(' }) do assert(not src:find(bad), bad) end
end)
print(('packs16: %d passed'):format(count))
