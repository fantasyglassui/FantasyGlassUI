-- (16.0, batch A, idea 16) Each optional pack calls only core functions that exist: every ns:Name( or ns.Name( in
-- a pack's files is defined by the core (FantasyGlassUI/, FantasyGlassUI_Options/), by the pack itself, or is one of
-- the core's stand-ins that load a folder. A function another pack defines may be called only behind a check that
-- it is there (ns.Name and ..., if ns.Name then, type(ns.Name) == "function").
local count = 0
local function read(path)
  local f = assert(io.open(path, 'r'), path)
  local s = f:read('*a'); f:close()
  return (s:gsub('^\239\187\191', ''))
end
local function tocFiles(folder)
  local out = {}
  for line in read(folder .. '/' .. folder .. '.toc'):gmatch('[^\r\n]+') do
    local file = line:match('^%s*([%w_/\\]+%.lua)%s*$')
    if file then out[#out + 1] = folder .. '/' .. file:gsub('\\', '/') end
  end
  return out
end
-- Comments out (a name in a comment is no call).
local function code(text)
  text = text:gsub('%-%-%[(=*)%[.-%]%1%]', '')
  return (text:gsub('%-%-[^\r\n]*', ''))
end
local function defines(text, into)
  for name in text:gmatch('function%s+ns[.:]([%w_]+)') do into[name] = true end
  for name in text:gmatch('ns%.([%w_]+)%s*=[^=]') do into[name] = true end
  for name in text:gmatch('ns%[%s*"([%w_]+)"%s*%]%s*=') do into[name] = true end
  return into
end
local core = {}
for _, folder in ipairs({ 'FantasyGlassUI', 'FantasyGlassUI_Options', 'FantasyGlassUI_Extras' }) do   -- (17.0: the extras folder, loaded when one is on)
  for _, path in ipairs(tocFiles(folder)) do defines(code(read(path)), core) end
end
-- the stand-ins (Core.lua's options stubs, Folders.lua's folder stubs): made in a loop over quoted names
do
  local c = read('FantasyGlassUI/Core.lua')
  local list = c:match('for _, name in ipairs%(%{([^}]*)%}%) do%s+local stub')
  assert(list, 'the options stand-ins')
  for name in list:gmatch('"([%w_]+)"') do core[name] = true end
  local f = read('FantasyGlassUI/Folders.lua')
  local stubs = f:match('local FOLDER_STUBS = (%b{})')
  assert(stubs, 'the folder stand-ins')
  for name in stubs:gmatch('"([%w_]+)"') do core[name] = true end
end
local PACKS = { 'FantasyGlassUI_Planner', 'FantasyGlassUI_Gold', 'FantasyGlassUI_Analytics', 'FantasyGlassUI_Workbench' }
local own, texts = {}, {}
for _, pack in ipairs(PACKS) do
  own[pack], texts[pack] = {}, {}
  for _, path in ipairs(tocFiles(pack)) do
    local t = code(read(path))
    texts[pack][path] = t
    defines(t, own[pack])
  end
end
local function guarded(text, name)
  local plain = '%f[%w_]ns%.' .. name .. '%f[^%w_]%s*([^%s(])'
  for after in text:gmatch(plain) do
    if after ~= '(' and after ~= '=' then return true end
  end
  return text:find('type%(%s*ns%.' .. name .. '%s*%)') ~= nil
end
for _, pack in ipairs(PACKS) do
  local bad = {}
  for path, text in pairs(texts[pack]) do
    for name in text:gmatch('%f[%w_]ns[.:]([%w_]+)%s*%(') do
      if not core[name] and not own[pack][name] then
        local elsewhere = false
        for _, other in ipairs(PACKS) do if other ~= pack and own[other][name] then elsewhere = true end end
        if not (elsewhere and guarded(text, name)) then bad[#bad + 1] = path .. ': ns.' .. name end
      end
    end
  end
  table.sort(bad)
  if #bad > 0 then error(pack .. ' calls core functions that do not exist:\n  ' .. table.concat(bad, '\n  ')) end
  count = count + 1
  print('PASS pack contract: ' .. pack .. ' calls only what exists')
end
-- the check itself catches a call to nothing
do
  local fake = code('ns:NoSuchCoreFunction16(1)\nif ns.GoldOpen then ns:GoldOpen() end')
  local missing = 0
  for name in fake:gmatch('%f[%w_]ns[.:]([%w_]+)%s*%(') do if not core[name] then missing = missing + 1 end end
  assert(missing == 1, 'a made-up name is caught, a stand-in is not')
  count = count + 1
  print('PASS pack contract: a made-up call is caught')
end
print(('pack contract: %d passed'):format(count))
