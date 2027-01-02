-- (17.0: 16.x's inner spacing on 17.0's grid) While following 17.0, the bags and the bank, chat (its backing, the
-- typing bar, the tabs, the whisper window), the quest log and tracker, and the character and spellbook windows
-- 16.x dresses put their content on 17.0's 4 px grid with ns.PANEL17's padding. Every inset comes from one helper
-- (ns.Inset17); follow17 off gives 16.x's numbers back exactly; the bag grid keeps its columns; nothing changes in
-- a fight (the relayouts wait for its end).
unpack = unpack or table.unpack
local loadstr = loadstring or load
local n = 0
local function test(name, fn) fn(); n = n + 1; print('PASS spacing17: ' .. name) end
local function read(p) local f = assert(io.open(p)); local s = f:read('*a'); f:close(); return s end

local saved = {}
for _, k in ipairs({ 'InCombatLockdown', 'CreateFrame', 'Constants', 'Enum', 'C_Container', 'UIParent' }) do saved[k] = _G[k] end
local fighting = false
_G.InCombatLockdown = function() return fighting end
local noopFrame = function() return setmetatable({}, { __index = function() return function() end end }) end
_G.CreateFrame = noopFrame

-- 17.0, as the 16.x side reads it.
local F = { current = { design = 'Aurora' },
            style = { designs = { Aurora = { 'Celestial', { .39, .98, .85 }, { .035, .11, .16 }, { .80, .54, .98 } } } } }
local F17 = nil

local WINDOWS = { 'bags', 'chat', 'whispers', 'questLog', 'tracker', 'character', 'spellbook' }
local FILES = { 'BagWindow', 'Chat', 'ChatSkin', 'Chat16', 'ChatMore', 'QuestLog', 'Tracker', 'Character', 'Spellbook' }

local function Load()
    local noop = function() end
    local ns = setmetatable({ db = { theme = 'IRON' }, style = 'FANTASY', MEDIA = 'M\\', FLAT = 'flat',
        themes = { IRON = { style = 'FANTASY' } } },
        { __index = function(_, k) if type(k) == 'string' and k:match('^%u') then return noop end end })
    function ns.SafeWidth(f) return f.GetWidth and f:GetWidth() or 0 end
    function ns:IsSecret() return false end
    function ns:Guard(_, fn) return fn end
    function ns:Safe(_, fn) return fn end
    ns.Remastered17 = function() return F17 end
    for _, f in ipairs({ 'ThemeLooks', 'WindowChrome', 'Look17' }) do
        assert(loadfile('FantasyGlassUI/' .. f .. '.lua'))('FantasyGlassUI', ns)
    end
    ns.Retheme = function() end
    -- the 16.x windows' files: their top level only (their modules are not started here)
    for _, f in ipairs(FILES) do assert(loadfile('FantasyGlassUI/' .. f .. '.lua'))('FantasyGlassUI', ns) end
    return ns
end

-- Every inset of every window, as the helper gives it now.
local function Worn(ns)
    local out = {}
    for _, w in ipairs(WINDOWS) do
        out[w] = {}
        for name, e in pairs(ns.SPACING16[w]) do out[w][name] = ns.Inset17(e[1], e[2]) end
    end
    return out
end

local ns
local base
test('not following: each window\'s insets are 16.x\'s own numbers', function()
    F17 = nil
    ns = Load()
    assert(type(ns.Inset17) == 'function' and type(ns.INSET17) == 'table' and type(ns.OnSpacing17) == 'function', 'the helper')
    assert(type(ns.SPACING16) == 'table', 'the windows hand their 16.x numbers to the helper')
    for _, w in ipairs(WINDOWS) do
        local spec = ns.SPACING16[w]
        assert(type(spec) == 'table' and next(spec), w .. ': its insets are listed')
        for name, e in pairs(spec) do
            assert(type(e[1]) == 'string' and ns.INSET17[e[1]], w .. '.' .. name .. ': a kind 17.0 knows')
            assert(type(e[2]) == 'number', w .. '.' .. name .. ': 16.x\'s number')
        end
    end
    base = Worn(ns)
    for _, w in ipairs(WINDOWS) do
        for name, e in pairs(ns.SPACING16[w]) do assert(base[w][name] == e[2], w .. '.' .. name .. ' is 16.x\'s') end
    end
    -- a few of 16.x's numbers, as they always were
    local b, c, q = ns.SPACING16.bags, ns.SPACING16.chat, ns.SPACING16.questLog
    assert(b.pad[2] == 12 and b.slotGap[2] == 4 and b.head[2] == 66 and b.footer[2] == 30 and b.section[2] == 6)
    assert(c.editX[2] == 5 and c.editUnder[2] == 6 and c.editAbove[2] == 4)
    assert(q.titleX[2] == 16 and q.titleY[2] == 14 and q.top[2] == 52)
    local up, under = ns.ChatEditPlace(true), select(4, ns.ChatEditPlace(false))
    assert(up == 'BOTTOM' and select(4, ns.ChatEditPlace(true)) == 4 and under == -6, 'the typing bar where 16.x had it')
end)

local PAD = 12
test('the item grid fits 10 columns at the default size, following or not', function()
    assert(ns.BagGridWidth() == 2 * PAD + 10 * 36 + 9 * 4, '16.x\'s bag width')
    assert(ns.BagGridColumns(ns.BagGridWidth()) == 10)
end)

local relaid = {}
local protectedWrites = 0
local secureFrame = { protected = true }
function secureFrame:SetPoint() if fighting then protectedWrites = protectedWrites + 1 end end
test('following: every inset comes from the helper and matches ns.PANEL17, on the 4 px grid', function()
    F17 = F
    ns.OnSpacing17('test window', function() relaid[#relaid + 1] = ns.Inset17('pad', 18); secureFrame:SetPoint() end)
    assert(ns:ApplyFollow17() == true)
    assert(#relaid == 1 and relaid[1] == 12, 'the windows were laid out again, with 17.0\'s padding')
    local P = ns.PANEL17
    assert(ns.Inset17Value('pad') == P.pad and ns.Inset17Value('gap') == P.grid and ns.Inset17Value('title') == -P.titleY)
    assert(ns.Inset17Value('top') == P.top and ns.Inset17Value('foot') == P.note and ns.Inset17Value('line') == P.edge)
    for kind in pairs(ns.INSET17) do
        local v = ns.Inset17Value(kind)
        assert(type(v) == 'number' and v > 0 and v % 4 == 0, kind .. ' on the grid: ' .. tostring(v))
    end
    local now = Worn(ns)
    for _, w in ipairs(WINDOWS) do
        for name, e in pairs(ns.SPACING16[w]) do
            assert(now[w][name] == ns.Inset17Value(e[1]), w .. '.' .. name .. ' is 17.0\'s')
        end
    end
    assert(now.bags.pad == P.pad and now.bags.slotGap == P.grid and now.questLog.titleX == P.pad)
    assert(now.chat.editX == P.edge, 'the typing bar lines up with chat\'s backing')
    assert(select(4, ns.ChatEditPlace(false)) == -8 and select(4, ns.ChatEditPlace(true)) == 8, 'the typing bar on the grid')
    assert(ns.BagGridWidth() == 2 * P.pad + 10 * 36 + 9 * P.grid and ns.BagGridColumns(ns.BagGridWidth()) == 10,
        'the same 10 columns at the same width')
    assert(ns.BagGridColumns(2 * PAD + 10 * 36 + 9 * 4) == 10, '16.x\'s width still holds 10')
end)

test('follow17 off gives back 16.x\'s numbers exactly', function()
    ns.db.follow17 = false
    assert(ns:ApplyFollow17() == true)
    assert(#relaid == 2 and relaid[2] == 18, 'laid out again with 16.x\'s')
    local now = Worn(ns)
    for _, w in ipairs(WINDOWS) do
        for name, v in pairs(base[w]) do assert(now[w][name] == v, w .. '.' .. name .. ' back to 16.x\'s') end
    end
    assert(select(4, ns.ChatEditPlace(false)) == -6)
end)

test('nothing changes in a fight: the spacing waits for its end', function()
    fighting = true
    ns.db.follow17 = nil
    assert(ns:ApplyFollow17() == false and ns.ApplySpacing17() == false)
    assert(#relaid == 2 and protectedWrites == 0, 'no relayout, nothing protected touched')
    assert(ns.Inset17('pad', 18) == 18, 'every window keeps what it had during the fight')
    fighting = false
    assert(ns:ApplyFollow17() == true)                                   -- (PLAYER_REGEN_ENABLED)
    assert(#relaid == 3 and relaid[3] == 12 and protectedWrites == 0, 'after the fight: 17.0\'s')
end)

test('each window places its content through the helper and lays it out again when the spacing changes', function()
    local src = {}
    for _, f in ipairs(FILES) do src[f] = read('FantasyGlassUI/' .. f .. '.lua') end
    for f, s in pairs(src) do
        assert(s:find('ns.Inset17(e[1], e[2])', 1, true) or s:find('ns.ChatSpace16(', 1, true), f .. ' asks the helper')
    end
    for _, f in ipairs({ 'BagWindow', 'Chat', 'ChatSkin', 'Chat16', 'ChatMore', 'QuestLog', 'Tracker', 'Character', 'Spellbook' }) do
        assert(src[f]:find('ns.OnSpacing17', 1, true), f .. ' is laid out again when the spacing changes')
    end
    -- 16.x's hard-coded insets are gone from the places that now ask
    local b = src.BagWindow
    for _, old in ipairs({ 'SetPoint("TOPLEFT", PAD, -12)', 'SetPoint("TOPLEFT", PAD, -36)', '-TOP + 2', 'SetPoint("BOTTOMLEFT", PAD, 10)',
                           'SetPoint("TOPRIGHT", -8, -8)', 'SetPoint("RIGHT", close, "LEFT", -6, 0)', '(SIZE + GAP), y - row',
                           'win:SetHeight(-y + FOOT)', '"BOTTOMRIGHT", -114, 6' }) do
        assert(not b:find(old, 1, true), 'BagWindow: ' .. old)
    end
    assert(not src.Chat:find('-5, gap', 1, true) and not src.Chat:find('"TOP", "BOTTOM", "under the chat box", -6', 1, true))
    assert(not src.ChatSkin:find('fill:SetPoint("TOPLEFT", -4, 4)', 1, true))
    assert(not src.QuestLog:find('title:SetPoint("TOPLEFT", 16, -14)', 1, true) and not src.QuestLog:find('SetPoint("TOPLEFT", 12, -52)', 1, true))
    assert(not src.Tracker:find('"TOPLEFT", 10, -20', 1, true))
    assert(not src.ChatMore:find('w.log:SetPoint("TOPLEFT", 132, -40)', 1, true))
    assert(not src.Spellbook:find('(i == 1) and 14 or -14, -28', 1, true))
    assert(not src.Character:find('fill:SetPoint("TOPLEFT", 4, -3)', 1, true))
    -- the bag window moves its pieces only where its layout is allowed to: after the fight check
    local layout = b:match('local function Layout%(%)(.-)\n    end\n')
    assert(layout, 'the bag layout')
    local frozen, placed = layout:find('pendingLayout = true', 1, true), layout:find('PlaceChrome()', 1, true)
    assert(frozen and placed and placed > frozen, 'the bag chrome is placed only when the layout is not frozen by a fight')
    -- the tracker's secure item buttons still move only out of a fight
    assert(src.Tracker:find('if itemsOK and not combat and logIndex', 1, true))
end)

for k, v in pairs(saved) do _G[k] = v end
print('spacing17: ' .. n .. ' checks passed')
