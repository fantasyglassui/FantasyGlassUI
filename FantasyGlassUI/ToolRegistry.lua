-- One definition per built-in tool; legacy views are derived from these records.
local _, ns = ...
local T = { revision = 0 }; ns.toolsRegistry = T
local records, order = {}, {}
local categories = {"Groups and raids", "Your characters", "Bags, gear and trade", "People and notes", "The world", "The add-on itself", "Extensions"}
T.categories = categories
local builtins = {
    {"Am I ready?", "ready", "me", 1, 1, nil},
    {"Ready check", "ready", nil, 1, 2, 19},
    {"Who is missing", "missing", nil, 1, 3, 14},
    {"Raid composition", "comp", nil, 1, 4, 30},
    {"Boss notes", "bossnote", "list", 1, 5, nil},
    {"Death recap", "death", nil, 1, 6, nil},
    {"Rolls", "rolls", nil, 1, 7, 3},
    {"Group practice", "testgroup", nil, 1, 8, nil},
    {"Battleground score", "bgscore", nil, 1, 9, 31},
    {"Lockouts", "lockouts", nil, 1, 10, 6},
    {"Your characters", "alts", nil, 2, 11, 7},
    {"Checklist", "checklist", nil, 2, 12, 27},
    {"Professions", "crafts", nil, 2, 13, 36},
    {"Profession cooldowns", "profcd", nil, 2, 14, 21},
    {"Reputations and currencies", "reps", nil, 2, 15, 35},
    {"Goals", "goal", nil, 2, 16, 18},
    {"Talent builds", "talents", nil, 2, 17, 28},
    {"Session", "session", nil, 2, 18, 15},
    {"Gold history", "gold", nil, 2, 19, 1},
    {"Login briefing", "briefing", nil, 2, 20, 38},
    {"Weekly recap", "recap", nil, 2, 21, 39},
    {"Skill-ups", "skillups", nil, 2, 22, 40},
    {"Sort bags", "sort", nil, 3, 23, nil},
    {"Put on upgrades", "equipbest", nil, 3, 24, nil},
    {"Bag rules", "bagrules", nil, 3, 25, 32},
    {"Mail rules", "mailrules", nil, 3, 26, 33},
    {"Worth selling", "ah", nil, 3, 27, nil},
    {"Shopping list", "shop", nil, 3, 28, 13},
    {"Crafting queue", "queue", "list", 3, 29, 17},
    {"Loot log", "loot", nil, 3, 30, 2},
    {"Trades", "trades", nil, 3, 31, 8},
    {"Notes on players", "note", "list", 4, 32, 4},
    {"Recent group mates", "recent", nil, 4, 33, 5},
    {"Whisper window", "whispers", nil, 4, 34, 12},
    {"To do", "todo", nil, 4, 35, 9},
    {"Notepad", "notepad", nil, 4, 36, 10},
    {"Where to level", "level", nil, 5, 37, 20},
    {"Rares you have seen", "rares", nil, 5, 38, 16},
    {"Events and holidays", "events", nil, 5, 39, 29},
    {"Key bindings", "keys", nil, 6, 40, 37},
    {"Quiet mode", "quiet", nil, 6, 41, nil},
    {"Layout gallery", "gallery", nil, 6, 42, 25},
    {"Preview a shared string", "sharepreview", nil, 6, 43, 34},
    {"Backups", "backup", nil, 6, 44, nil},
    {"Changes to this profile", "history", nil, 6, 45, nil},
    {"What's this?", "whatsthis", nil, 6, 46, 24},
    {"Check new features", "checknew", nil, 6, 47, nil},
    {"Performance", "perf", nil, 6, 48, 22},
    {"Self-test", "selftest", nil, 6, 49, 26},
    {"Add-on memory", "addons", nil, 6, nil, 11},
    {"Tour", "tour", nil, 6, nil, 23},
}
local function readable(v)
    if ns.nextRuntime then return ns.nextRuntime.readable(v) end
    if ns.IsSecret then local ok,s = pcall(ns.IsSecret,ns,v); return ok and s==false end
    return true
end
local function text(v, cap)
    return readable(v) and type(v)=='string' and #v>0 and #v<=cap and not v:find('[%c|]')
end
local function safeCombat()
    if ns.nextRuntime then return ns.nextRuntime.inCombat() end
    if type(InCombatLockdown)~='function' then return true end
    local ok,v=pcall(InCombatLockdown); return not ok or not readable(v) or v~=false
end
T.inCombat=safeCombat
local function tr(s) return ns.Tr and ns:Tr(s) or s end
local function touch() T.revision=T.revision+1 end
local function add(r)
    if not records[r.id] then order[#order+1]=r.id end
    records[r.id]=r; touch(); return r.id
end
local function cmdID(word,arg) return 'cmd:'..word..(arg and ':'..arg or '') end
ns.TOOL_MENU,ns.TOOL_MENU_GROUPS={},{}
local prior
for _,d in ipairs(builtins) do
    local id=cmdID(d[2],d[3]); add({id=id,label=d[1],word=d[2],arg=d[3],category=categories[d[4]],window=d[6],menu=d[5]})
    if d[5] then
        ns.TOOL_MENU[d[5]]={d[1],d[2],d[3]}
        if prior~=d[4] then ns.TOOL_MENU_GROUPS[d[5]]=categories[d[4]]; prior=d[4] end
    end
end
function T.registerWindow(label,word,meta)
    if not text(label,160) or not text(word,80) then return nil,'invalid tool' end
    if not readable(meta) then return nil,"restricted tool metadata" end
    if meta~=nil and (not readable(meta) or type(meta)~="table" or getmetatable(meta)) then return nil,"invalid tool metadata" end
    local stable=type(meta)=='table' and meta.id
    if not readable(stable) then return nil,"restricted tool ID" end
    if stable~=nil and stable~=false and (not text(stable,100) or not stable:match('^[%w_:%-]+$')) then return nil,'invalid tool ID' end
    local id=stable and 'plugin:'..stable or 'session:'..word
    if records[id] then return nil,'duplicate tool ID' end
    local category=type(meta)=='table' and meta.category or 'Extensions'
    if not readable(category) or type(category)~="string" then category="Extensions" end
    local allowed=false; for _,c in ipairs(categories) do if c==category then allowed=true end end
    if not allowed then category='Extensions' end
    if #order>=350 then return nil,'tool registry full' end
    return add({id=id,label=label,word=word,category=category,window=1000+#order,transient=not stable})
end
function T.extra(key,label,typed,fn,shown)
    if not text(key,100) then return false end
    local id='extra:'..key
    if type(fn)~='function' then
        if records[id] then records[id]=nil; for i,k in ipairs(order) do if k==id then table.remove(order,i); break end end; touch() end
        return true
    end
    if not text(label,160) or (not records[id] and #order>=350) then return false end
    return add({id=id,key=key,label=label,typed=text(typed,200) and typed or '',fn=fn,shown=shown,category='The world',window=1000+#order,extra=true})
end
local optionalToolKeys = { briefing="loginBriefing", recap="weeklyRecap", farm="farming", stats="lifetimeStats", ledger="goldLedger", wipe="wipeReview" }
local function available(r)
    if not r then return false end
    local key = optionalToolKeys[r.word]
    if key and ns.ReforgedFeatureAvailable and not ns:ReforgedFeatureAvailable(key) then return false end
    if type(r.shown)=='function' then local ok,v=pcall(r.shown); if not ok or not readable(v) or v~=true then return false end end
    return true
end
local function store(create)
    local root=ns.root; if not readable(root) or type(root)~='table' then return end
    local s=root.toolPreferences
    if not readable(s) then return end
    if s==nil and create then s={version=1,favorites={},recent={}}; root.toolPreferences=s end
    if not readable(s) or type(s)~='table' or getmetatable(s) or s.version~=1 or not readable(s.favorites) or not readable(s.recent) or type(s.favorites)~='table' or type(s.recent)~='table' or getmetatable(s.favorites) or getmetatable(s.recent) then return end
    local count=0; for k,v in pairs(s.favorites) do count=count+1; if count>60 or not text(k,120) or not readable(v) or v~=true then return end end
    if #s.recent>20 then return end
    for _,v in ipairs(s.recent) do if not text(v,120) then return end end
    return s
end
local function copy(r) return {id=r.id,label=r.label,word=r.word,arg=r.arg,category=r.category,typed=r.typed,extra=r.extra,transient=r.transient} end
function T.list(category,mode)
    local out,s={},store(false)
    local function append(r) if r and r.window and available(r) and (not category or r.category==category) then out[#out+1]=copy(r) end end
    if mode=='recent' then
        for _,id in ipairs(s and s.recent or {}) do if type(id)=='string' then append(records[id]) end end
    else
        local list={}; for _,id in ipairs(order) do local r=records[id]; if r and r.window and (mode~='favorites' or (s and s.favorites[id]==true)) then list[#list+1]=r end end
        table.sort(list,function(a,b) if a.window==b.window then return a.id<b.id end return a.window<b.window end)
        for _,r in ipairs(list) do append(r) end
    end
    return out
end
function T.windows()
    local a={}; for _,r in ipairs(T.list()) do if r.word then a[#a+1]={r.label,r.word,r.arg,id=r.id} end end; return a
end
function T.extras()
    local a={}; for _,id in ipairs(order) do local r=records[id]; if r and r.extra then a[#a+1]={key=r.key,label=r.label,typed=r.typed,fn=function() return T.open(r.id) end,shown=r.shown} end end; return a
end
function T.search(q)
    local out={}; if not text(q,120) or #q<2 then return out end; q=q:lower()
    for _,r in ipairs(T.list()) do
        local label=tr(r.label); local hay=(r.label..' '..label..' '..r.category..' '..(r.word or r.typed or '')):lower()
        if hay:find(q,1,true) then out[#out+1]=r end
    end
    return out
end
function T.favorite(id)
    local r=records[id]; if not r or not r.window or r.transient or safeCombat() then return nil end
    local s=store(true); if not s then return nil end
    if s.favorites[id] then s.favorites[id]=nil; return false end
    local n=0; for _ in pairs(s.favorites) do n=n+1 end; if n>=60 then return nil end
    s.favorites[id]=true; return true
end
function T.isFavorite(id) local s=store(false); return s and s.favorites[id]==true or false end
function T.clearRecent(disable)
    if safeCombat() then return false end
    local s=store(true); if not s then return false end
    s.recent={}; if disable~=nil then s.noRecent=disable==true end; return true
end
function T.noteCommand(word,arg)
    if safeCombat() then return end
    local id=cmdID(word,arg~='' and arg or nil)
    if records[id] and records[id].window then T.note(id) end
end
function T.note(id)
    local r=records[id]; if not r or not r.window or r.transient then return end
    local s=store(true); if not s or not readable(s.noRecent) or s.noRecent==true then return end
    for i=#s.recent,1,-1 do if s.recent[i]==id then table.remove(s.recent,i) end end
    table.insert(s.recent,1,id); while #s.recent>20 do table.remove(s.recent) end
end
function T.open(id)
    if not text(id,120) or safeCombat() then return false end
    local r=records[id]; if not available(r) then return false end
    local fn=r.fn or (ns.toolCommands and ns.toolCommands[r.word]); if type(fn)~='function' then return false end
    if r.word=='alts' and ns.ShowCharacters then fn=function() ns:ShowCharacters() end end
    if ns.HideConfig then ns.HideConfig() end
    local ok,result=pcall(fn,r.arg or '')
    if not ok then
        local msg=text(result,500) and result or 'Tool callback failed'
        if type(ns.errors)=='table' and #ns.errors<60 then ns.errors[#ns.errors+1]='Tool '..id..': '..msg end
        if ns.Print then ns:Print('Tool failed; see diagnostics.') end; return false
    end
    if result~=false then T.note(id) end; return result~=false
end
function T.openCommand(word,arg) return T.open(cmdID(word,arg)) end
