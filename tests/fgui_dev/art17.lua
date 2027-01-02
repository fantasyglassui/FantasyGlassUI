-- (17.0) The add-on's art as BLP (tools/art_blp.py) and the rule for naming it.
-- The rule: a picture is named WITHOUT an extension in Lua ("...\\Media\\stars", never "...\\stars.tga"): the client
-- finds an extension-less path as .blp or as .tga, on WoW: Forever and on retail, so the same string works for art
-- converted to .blp and for art left as .tga. Checked here, from the repository root:
--   * no string in the add-on's Lua names a picture with ".tga" or ".blp" (or "|T...tga:" in a text escape);
--   * every path under Interface\AddOns\FantasyGlassUI... (and ns.MEDIA .. "x") is a file that is there: as .blp or
--     .tga for a picture, as itself for a font or a sound; a path the code goes on to build from is the start of one;
--   * no picture is there twice (a .blp and a .tga of one name: which one the game took would not be known);
--   * every .blp is a BLP2 the game reads: type 1, DXT, DXT1 or DXT5, a power-of-two size, every mip level down to
--     1x1 where its header says, of the size its blocks need.
-- Lua 5.1 CLI or tests/fgui_dev/run.py.
local unpack = unpack or table.unpack   -- luacheck: ignore unpack
local passed = 0
local function test(name, fn) fn(); passed = passed + 1; print('PASS art17: ' .. name) end

local FOLDERS = 'FantasyGlassUI FantasyGlassUI_Options FantasyGlassUI_Locales FantasyGlassUI_Remastered '
    .. 'FantasyGlassUI_Remastered_Options FantasyGlassUI_Remastered_Locales FantasyGlassUI_Planner FantasyGlassUI_Gold '
    .. 'FantasyGlassUI_Analytics FantasyGlassUI_Workbench FantasyGlassUI_Extras FantasyGlassUI_Remastered_Extras'

-- Every file of the add-on folders: `find` (Lua CLI), or Python's os.walk where io.popen is missing (run.py's Lupa).
local function allFiles()
    local out = {}
    local ok, p = pcall(io.popen, 'find ' .. FOLDERS .. ' -type f 2>/dev/null')
    if ok and p then
        for l in p:lines() do out[#out + 1] = l end
        p:close()
        if #out > 0 then return out end
    end
    local py = rawget(_G, 'python')
    assert(py and py.eval, 'art17: needs io.popen or Lupa')
    local list = py.eval("[__import__('os').path.join(r, f).replace(__import__('os').sep, '/') for d in '" .. FOLDERS
        .. "'.split() for r, _, fs in __import__('os').walk(d) for f in fs]")
    for f in py.iter(list) do out[#out + 1] = f end
    return out
end

local files, lower = {}, {}          -- every file of the add-on folders (lower case -> true), and the .lua files
local luas = {}
for _, f in ipairs(allFiles()) do
    files[f] = true
    lower[f:lower()] = f
    if f:sub(-4) == '.lua' then luas[#luas + 1] = f end
end
assert(#luas > 100, 'run from the repository root')

local function read(p) local f = assert(io.open(p, 'rb')); local s = f:read('*a'); f:close(); return s end

-- The string literals of a Lua file, each with the code right before and right after it (comments skipped).
local function literals(src)
    local out, i, n, line, counted = {}, 1, #src, 1, 1
    local function lineAt(k)
        local _, c = src:sub(counted, k):gsub('\n', ''); line, counted = line + c, k + 1
        return line
    end
    while true do
        i = src:find('[%-%["\']', i)
        if not i then break end
        local c = src:sub(i, i)
        if c == '-' then
            if src:sub(i + 1, i + 1) == '-' then
                local eq = src:match('^%[(=*)%[', i + 2)
                local e
                if eq then _, e = src:find(']' .. eq .. ']', i, true) else e = src:find('\n', i, true) end
                i = (e or n) + 1
            else
                i = i + 1
            end
        elseif c == '[' then
            local eq = src:match('^%[(=*)%[', i)
            if eq then local _, e = src:find(']' .. eq .. ']', i, true); i = (e or n) + 1 else i = i + 1 end
        else
            local j, buf = i + 1, {}
            while j <= n do
                local k = src:find('[\\\n' .. c .. ']', j)
                if not k then j = n + 1; break end
                buf[#buf + 1] = src:sub(j, k - 1)
                local d = src:sub(k, k)
                if d == '\\' then buf[#buf + 1] = src:sub(k + 1, k + 1); j = k + 2
                else j = k; break end
            end
            out[#out + 1] = { s = table.concat(buf), before = src:sub(math.max(1, i - 40), i - 1), after = src:sub(j + 1, j + 12),
                line = lineAt(i) }
            i = j + 1
        end
    end
    return out
end

local PICTURE = { tga = true, blp = true }
local function resolve(path, isPrefix)
    local p = path:gsub('\\', '/'):lower()
    if isPrefix or p:sub(-1) == '/' then
        for f in pairs(lower) do if f:sub(1, #p) == p then return true end end
        return false
    end
    local ext = p:match('%.(%w+)$')
    if ext and not PICTURE[ext] and lower[p] then return true end     -- a font, a sound
    return (lower[p .. '.blp'] or lower[p .. '.tga']) and true or false
end

-- The names the code keeps a folder in (local SC = ns.MEDIA .. "starcut\\", local MENU = ROOT .. "Menu\\", Z={root=...}):
-- a literal after `NAME ..` is read as that folder's file.
local GLOBAL_BASES = { ['ns.MEDIA'] = 'FantasyGlassUI\\Media\\', ['Z.root'] = 'FantasyGlassUI\\Menu\\',
    ['F.finishUI.root'] = 'FantasyGlassUI\\Menu\\', ['finishUI.root'] = 'FantasyGlassUI\\Menu\\' }
local function bases(src)
    local b = {}
    for k, v in pairs(GLOBAL_BASES) do b[k] = v end
    for name, lit in src:gmatch('local%s+([%w_]+)%s*=%s*"[Ii]nterface\\\\[Aa]dd[Oo]ns\\\\(FantasyGlassUI[^"]*)"') do b[name] = (lit:gsub('\\\\', '\\')) end
    for name, lit in src:gmatch('[{,]%s*([%w_]+)%s*=%s*"[Ii]nterface\\\\[Aa]dd[Oo]ns\\\\(FantasyGlassUI[^"]*)"') do b['Z.' .. name] = b['Z.' .. name] or (lit:gsub('\\\\', '\\')) end
    for name, from, lit in src:gmatch('local%s+([%w_]+)%s*=%s*([%w_%.]+)%s*%.%.%s*"([%w_\\]*)"') do
        if b[from] then b[name] = b[from] .. lit:gsub('\\\\', '\\') end
    end
    return b
end

local refs, bad, dangling = 0, {}, {}
for _, f in ipairs(luas) do
    local src = read(f)
    local base = bases(src)
    for _, l in ipairs(literals(src)) do
        local s = l.s
        local where = f .. ':' .. l.line .. ': "' .. s .. '"'
        if s:lower():match('%.tga$') or s:lower():match('%.blp$') or s:lower():find('%.tga:') or s:lower():find('%.blp:') then
            bad[#bad + 1] = where
        end
        local more = l.after:match('^%s*%.%.') ~= nil
        local rest = s:match('^[Ii]nterface\\[Aa]dd[Oo]ns\\(FantasyGlassUI[%w_]*\\.*)$')
        local path
        if rest then path = rest
        else
            local name = l.before:match('([%w_%.]+)%s*%.%.%s*$')
            if name and base[name] and s:match('^[%w_\\]+$') then path = base[name] .. s end
        end
        if path and not path:find('[%%|]') then
            refs = refs + 1
            if not resolve(path, more) then dangling[#dangling + 1] = where end
        end
    end
end

test('no picture is named with .tga or .blp in the Lua (the client finds it either way without)', function()
    assert(#bad == 0, #bad .. ' named with an extension:\n  ' .. table.concat(bad, '\n  ', 1, math.min(#bad, 40)))
end)

test('every picture path the Lua names is a file that is there (as .blp or .tga)', function()
    assert(refs > 100, refs); print("  (" .. refs .. " paths checked)")
    assert(#dangling == 0, #dangling .. ' not found:\n  ' .. table.concat(dangling, '\n  ', 1, math.min(#dangling, 40)))
end)

test('no picture is there as both .blp and .tga', function()
    local both = {}
    for f in pairs(files) do
        if f:sub(-4) == '.blp' and lower[f:sub(1, -5):lower() .. '.tga'] then both[#both + 1] = f end
    end
    table.sort(both)
    assert(#both == 0, 'twins (run tools/art_blp.py convert on the .tga, or remove the old one): ' .. table.concat(both, ', '))
end)

local function u32(s, at) local a, b, c, d = s:byte(at, at + 3); return a + b * 256 + c * 65536 + d * 16777216 end
local function pot(x) return x >= 1 and math.floor(2 ^ math.floor(math.log(x) / math.log(2) + 0.5) + 0.5) == x end

test('every .blp is a DXT BLP2 with its whole mip chain', function()
    local n = 0
    for f in pairs(files) do
        if f:sub(-4) == '.blp' then
            n = n + 1
            local s = read(f)
            assert(s:sub(1, 4) == 'BLP2' and u32(s, 5) == 1, f .. ': not BLP2 type 1')
            local comp, depth, atype, mips = s:byte(9, 12)
            assert(comp == 2, f .. ': not DXT')
            assert((atype == 0 and (depth == 0 or depth == 1)) or (atype == 7 and depth == 8), f .. ': alpha ' .. depth .. '/' .. atype)
            assert(mips == 1, f .. ': no mips')
            local w, h = u32(s, 13), u32(s, 17)
            assert(w >= 4 and h >= 4 and pot(w) and pot(h), f .. ': ' .. w .. 'x' .. h)
            local bsize = atype == 7 and 16 or 8
            local level, lw, lh = 0, w, h
            while true do
                local off, size = u32(s, 21 + 4 * level), u32(s, 85 + 4 * level)
                local want = math.max(1, math.ceil(lw / 4)) * math.max(1, math.ceil(lh / 4)) * bsize
                assert(size == want and off >= 1172 and off + size <= #s, f .. ': level ' .. level)
                if lw == 1 and lh == 1 then break end
                lw, lh, level = math.max(1, lw / 2), math.max(1, lh / 2), level + 1
            end
            assert(level + 1 == 16 or u32(s, 85 + 4 * (level + 1)) == 0, f .. ': levels past 1x1')
        end
    end
    assert(n > 0, 'no .blp files')
end)

print(passed .. ' art17 tests passed')
