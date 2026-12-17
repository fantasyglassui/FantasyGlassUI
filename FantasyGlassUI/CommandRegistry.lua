-- (14.0) Every /fgui command by family (/fgui market trend, /fgui alerts list...), each checked before it runs
-- and only out of a fight, over the older commands, which still work. The directory (/fgui tools commands
-- and Tools › Commands): search, favorites, and recent commands only if you let it remember them.
local _, ns = ...
local R = assert(ns.nextRuntime)
local C = { revision = 0 }
ns.commandRegistry = C
local routes, roots, reserved = {}, {}, {}
local function words(s, cap)
    local a = {}
    for w in s:gmatch("%S+") do
        a[#a + 1] = w
        if cap and #a > cap then return nil end
    end
    return a
end
local function trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
local function text(v, n) return R.string(v) ~= nil and #v <= n and not v:find("%c") end
local function tr(s) return ns.Tr and ns:Tr(s) or s end
local function key(s) return text(s, 64) and s:match("^[a-z][a-z0-9_%-]*$") ~= nil end
local function path(s)
    if not text(s, 160) then return nil end
    local a = words(s:lower(), 5)
    if not a or #a == 0 or #a > 5 then return nil end
    for _, w in ipairs(a) do
        if not key(w) then return nil end
    end
    return table.concat(a, " ")
end
local function touch() C.revision = C.revision + 1 end
-- Core's non-table branches, including aliases and the lazy planner entry point.
for _, w in ipairs(words("reset setup role move test preview profile profiles layout colors look theme clickcast combat check language sell keep windows memory alts characters timer meter invword blocked undo safe demo report clean conflicts bind session new strings tree status help options config show plan")) do
    reserved[w] = true
end
local function integer(s, lo, hi)
    if not s or not s:match("^%d+$") or #s > 16 then return false end
    local n = tonumber(s)
    return n and n >= lo and n <= hi and n == math.floor(n)
end
local function ints(bounds, minimum)
    return function(a)
        if #a < (minimum or #bounds) or #a > #bounds then return false end
        for i, w in ipairs(a) do
            if not integer(w, bounds[i][1], bounds[i][2]) then return false end
        end
        return true
    end
end
local function enum(values)
    local set = {}
    for _, v in ipairs(words(values)) do set[v] = true end
    return function(a) return #a == 1 and set[a[1]] == true end
end
local id = { 1, 2147483647 }
local qty = { 1, 1000000000 }
local money = { 0, 1000000000000 }
local none = function(a) return #a == 0 end
local one = function(a) return #a == 1 and #a[1] <= 100 end
local free = function(a, s) return #s > 0 end
local optional = function() return true end
local function mode(a) return #a == 1 and (a[1] == "adaptive" or a[1] == "light" or a[1] == "normal") end
local function profile(_, s)
    local a, b, c, d = s:match("^([^|]+)|([^|]+)|([^|]+)|([^|]+)$")
    return a and trim(a) ~= "" and trim(b) ~= "" and trim(c) ~= "" and trim(d) ~= "" and #s <= 1024
end
local function plan(a)
    return #a <= 2 and (#a == 0 or integer(a[1], 1, 720)) and (#a < 2 or a[2] == "gold" or a[2] == "balanced" or a[2] == "progress")
end
local function route(p, target, label, usage, validate, opts)
    assert(path(p) == p and not routes[p], "duplicate or invalid command route: " .. p)
    local root = p:match("^%S+")
    roots[root] = true
    local r = {
        path = p,
        target = target,
        label = label,
        usage = usage or "",
        validate = validate or none,
        owner = "FantasyGlassUI",
        family = root,
        combat = opts and opts.combat == true,
        help = opts and opts.help,
        handler = opts and opts.handler,
    }
    routes[p] = r
    touch()
    return r
end
-- Each definition is both routing and help metadata. Targets are fixed existing handlers,
-- never executable strings. Defaults for existing families are deliberately NOT replaced.
local function add(p, target, label, usage, validate) return route(p, target, label, usage, validate) end
-- (14.0) An older path kept working beside its new name: every route under `new` is reached by `old` too
-- (rules -> alerts). Hidden from the directory, the Commands page and the help; recorded under the new name.
local function alias(old, new)
    local list = {}
    for p, r in pairs(routes) do
        if p == new or p:sub(1, #new + 1) == new .. " " then list[#list + 1] = r end
    end
    table.sort(list, function(x, y) return x.path < y.path end)
    for _, r in ipairs(list) do
        local a = route(old .. r.path:sub(#new + 1), r.target, r.label, r.usage, r.validate, { handler = r.handler, combat = r.combat })
        a.hidden = true
        a.canonical = r.path
    end
end
add("character", "alts", "Your characters")
add("character history", "characterhistory", "Character progression")
add("character summary", "fgcompact", "Character progression summary")
add("character gear", "gear", "Equipment")
add("character goals", "goal", "Goals", "[arguments]", optional)
add("profile compare", "profilecompare", "Compare profiles")
add("profile merge", "profilemerge", "Merge selected settings", "<new | base | source | keys>", profile)
add("profile merge groups", "profilemergegroups", "Merge selected settings", "<new | base | source | groups>", profile)
add("guide versions", "guideversions", "Guide revisions", "<name>", free)
add("combat coach", "coach", "Combat session coach")
add("combat history", "fg14 combat", "Combat history")
add("combat review", "fg15 coach", "Combat session coach", "<index>", ints({ id }))
add("combat loot chance", "fg14 chance", "Loot probability", "<probability 0–1> <attempts>", function(a)
    local p = #a == 2 and #a[1] <= 24 and tonumber(a[1])
    return p and p >= 0 and p <= 1 and integer(a[2], 0, 100000)
end)
add("gold ledger", "fg15 ledger", "Financial ledger")
add("gold record", "fg15 record", "Record income or expense", "<income|expense|buy|sell> <copper> [itemID quantity]", function(a)
    if not integer(a[2], money[1], money[2]) then return false end
    if a[1] == "income" or a[1] == "expense" then
        return #a == 2 or (#a == 4 and integer(a[3], 0, id[2]) and integer(a[4], 0, qty[2]))
    end
    return (a[1] == "buy" or a[1] == "sell") and #a == 4 and integer(a[3], 1, id[2]) and integer(a[4], 1, id[2])
end)
add("market", "nextanalytics", "Advanced analytics")
add("market history", "marketstats", "Price history", "<itemID>", ints({ id }))
add("market trend", "fg14 trend", "Price trend", "<itemID> [days]", ints({ id, { 1, 30 } }, 1))
add("market chart", "fg14 chart", "Price chart", "<itemID>", ints({ id }))
add("market supply", "fg14 supply", "Market supply", "<itemID>", ints({ id }))
add("market watch", "fg14 watch", "Market alerts", "<itemID> <below> <above>", function(a)
    return #a == 3 and integer(a[1], 1, id[2]) and integer(a[2], 0, money[2]) and integer(a[3], 0, money[2]) and tonumber(a[2]) < tonumber(a[3])
end)
add("market unwatch", "fg14 unwatch", "Remove market alert", "<itemID>", ints({ id }))
add("fishing", "fishstats", "Fishing statistics")
add("fishing start", "fishstats start", "Start fishing statistics")
add("fishing stop", "fishstats stop", "Stop fishing statistics")
add("fishing off", "fishstats off", "Disable fishing statistics")
add("fishing locations", "fg14 fish", "Fishing locations")
add("fishing guide", "fg14 fishguide", "Fishing guide", "<skill> [mapID]", ints({ { 0, 2000 }, id }, 1))
add("fishing catalog", "fg14 fishadd", "Fishing locations", "<mapID> <itemID> <skill> <season> <lure>", function(a)
    return #a >= 5 and integer(a[1], 1, id[2]) and integer(a[2], 1, id[2]) and integer(a[3], 0, 2000)
end)
add("gathering", "nextanalytics", "Gathering analytics")
add("gathering observations", "fg14 world", "World observations", "[mapID] [kind]", function(a) return #a <= 2 and (#a == 0 or integer(a[1], 1, id[2])) end)
add("world", "atlaslayers", "World map overlays")
add("world layers", "atlaslayers", "World map overlays")
add("world observations", "fg14 world", "World observations", "[mapID] [kind]", function(a) return #a <= 2 and (#a == 0 or integer(a[1], 1, id[2])) end)
add("world atlas", "fg15 atlas", "World observations", "[mapID] [kind]", function(a) return #a <= 2 and (#a == 0 or integer(a[1], 1, id[2])) end)
add("world observe", "fg14 observe", "Record observation", "<kind> <id> <label>", function(a) return #a >= 3 and integer(a[2], 1, id[2]) end)
add("world atlas observe", "fg15 observe", "Record observation", "<kind> <label>", function(a) return #a >= 2 end)
add("world enable", "fg15 enable atlas", "Enable overlays")
add("world disable", "fg15 disable atlas", "Disable overlays")
add("world route import", "fg14 routeimport", "Import route", "<code>", free)
add("world route export", "fg14 routeexport", "Export route", "<id>", one)
add("inventory", "fg15 inventory", "Estimated inventory value")
add("inventory summary", "fg15 inventory", "Estimated inventory value")
add("social", "groupoverview", "Group overview")
add("social group", "groupoverview", "Group overview")
add("studio designer", "studio", "Visual interface designer")
add("studio animation", "animation", "Studio animation preview")
add("studio windows", "studiotools", "Existing tool windows")
add("studio dashboard", "studiodash", "Studio dashboard")
add("studio layout", "fg14 layout", "Layout panels", "[code]", optional)
add("alerts", "fg15 rules", "Alerts")
add("alerts enable", "fg15 enable rules", "Enable rules")
add("alerts disable", "fg15 disable rules", "Disable rules")
add("alerts list", "fg15 list", "Your alerts")
add("alerts remove", "fg15 remove", "Remove rule", "<id>", one)
alias("rules", "alerts")
add("nexus library", "fg15 library", "Community marketplace", "[kind]", optional)
add("tools advisor", "fg15 advisor", "Activity recommendations", "[minutes] [goal]", plan)
add("tools plan", "fg14 plan", "Activity planner", "[minutes] [goal]", plan)
add("tools search", "fg14 search", "Universal search", "<query>", free)
add("data history", "historydata", "Gameplay history")
add("data history track", "historydata track", "Character progression", "<on|off>", enum("on off"))
add("data history recent", "historydata recent", "Recently used", "<on|off|clear>", enum("on off clear"))
add("data history retention", "historydata retention", "Data retention", "<section> <days>", function(a)
    return #a == 2 and ((a[1] == "characters" and integer(a[2], 1, 60)) or (a[1] == "guideVersions" and integer(a[2], 1, 10)))
end)
add("data history backup", "historydata backup", "Backups", "<section>", enum("characters guideVersions preferences weekly"))
add("data history restore", "historydata restore", "Restore backup", "<section> CONFIRM", function(a)
    return #a == 2 and (a[1] == "characters" or a[1] == "guideVersions" or a[1] == "preferences" or a[1] == "weekly") and a[2] == "CONFIRM"
end)
add("data history export", "historydata export", "Local data export", "<section>", enum("characters guideVersions preferences weekly"))
add("data compact", "fgcompact", "Character progression summary")
add("data compact preview", "fgcompact preview", "Preview history compaction", "<days>", ints({ { 1, 60 } }))
add("data compact apply", "fgcompact apply", "Apply compaction", "<days> <token>", function(a) return #a == 2 and integer(a[1], 1, 60) and #a[2] <= 128 end)
add("data compact undo", "fgcompact undo", "Undo last compaction", "CONFIRM", enum("CONFIRM"))
add("data extension backup", "fg15 backup", "Backups", "<section>", one)
add("data extension restore", "fg15 restore", "Restore backup", "<section> CONFIRM", function(a) return #a == 2 and a[2] == "CONFIRM" end)
add("data roadmap backup", "fg14 backup", "Backups")
add("data roadmap restore", "fg14 restore", "Restore backup", "CONFIRM", enum("CONFIRM"))
add("perf benchmark", "fgbench", "Performance test")
add("perf session", "fgrelease report", "Performance test")
add("perf session start", "fgrelease start", "Start test", "<seconds> <interval>", ints({ { 30, 14400 }, { 5, 60 } }))
add("perf session stop", "fgrelease stop", "Stop test")
add("perf session report", "fgrelease report", "Performance test")
add("perf session export", "fgrelease export", "Performance test")
add("perf mode", "fg14 mode", "Performance mode", "<normal|adaptive|light>", mode)
add("perf runtime", "fg14 perf", "Performance")
add("perf memory", "fg14 memory", "Add-on memory")
add("perf callbacks", "nextperf", "Advanced analytics")
add("perf callback reset", "nextperf reset", "Reset callback", "<key>", free)
add("support", "fgsupport", "Support report")
add("support report", "fgsupport", "Support report")
add("support safety", "fgsafety", "Safety diagnostics")
add("support conflicts", "fgrelease conflicts", "Add-on conflicts")
add("support storage", "fgrelease storage", "Saved data")
add("support status", "fg15 report", "Module health")
add("support taint", "taint", "Read-only safety diagnostics")          -- (14.5) TaintLedger.lua: our writes to the game's tables
add("support errors", "errors", "Errors this session")              -- (14.5) SafetyNet.lua: this session's errors, grouped
add("support compatibility", "fg14 compat", "Compatibility")
add("support access", "access check", "Accessibility")            -- (14.5) the accessibility check
add("dev", "fg14 dashboard", "Developer tools")
add("dev analytics", "nextanalytics", "Advanced analytics")
add("dev start", "fg14 start", "Start analytics")
add("dev stop", "fg14 stop", "Stop analytics")
add("dev modules", "fg14 status", "Module health")
add("dev module enable", "fg14 enable", "Enable module", "<id>", one)
add("dev module disable", "fg14 disable", "Disable module", "<id>", one)
add("dev module recover", "fg14 recover", "Recover module", "<id>", one)
add("dev recovery", "fg14 heal", "Automatic recovery", "<on|off>", enum("on off"))
add("dev api", "fg14 api", "Developer API")
-- Only these defaults belong to newly introduced families. A parent with children never
-- consumes unknown arguments: unknown new-family syntax opens help rather than executing.
local newRoots = {
    character = true,
    market = true,
    fishing = true,
    gathering = true,
    world = true,
    inventory = true,
    social = true,
    rules = true,
    alerts = true,
    support = true,
    dev = true,
    plugin = true,
}
local function legacyWord(p) return p:match("^%S+") end
-- (14.0) Older words that still work (macros, habit) but that players are not shown: the help, the
-- directory and the Commands page name the routes above in their place.
local hiddenWords = { fg14 = true, fg15 = true }
function C.hiddenWord(w) return hiddenWords[w] == true end
local function hiddenLine(l) return type(l[1]) == "string" and hiddenWords[l[1]:match("^/fgui%s+(%S+)") or ""] == true end
function C.reservedWord(w)
    -- The optional Workbench registers the original bare /fgui nexus after
    -- Core's registry loads. Its existing "nexus library" child remains routed.
    if w == "nexus" and not routes[w] and not reserved[w] and not newRoots[w] then return false end
    return reserved[w] or roots[w] or newRoots[w] or false
end
function C.changed() touch() end
local function legacyExists(p)
    local w = legacyWord(p)
    return reserved[w] or type((ns.toolCommands or {})[w]) == "function"
end
local optionalMarketRoutes = { ["market trend"] = true, ["market chart"] = true,
    ["market supply"] = true, ["market watch"] = true, ["market unwatch"] = true }
local optionalLedgerRoutes = { ["gold ledger"] = true, ["gold record"] = true }
local historicalWords = { goldcsv = true, fights = true, dummy = true, farm = true, stats = true, recap = true, briefing = true, ledger = true, wipe = true }
local function installedRoute(r)
    if historicalWords[legacyWord(r.target or r.path)] and ns.ReforgedFeatureAvailable and not ns:ReforgedFeatureAvailable("fightLog") then return false end
    if optionalMarketRoutes[r.path] then return type(ns.roadmap and ns.roadmap.market) == "table" end
    if optionalLedgerRoutes[r.path] then return type(ns.fantasy15 and ns.fantasy15.market) == "table" end
    return true
end
function C.available(r)
    if not r or not installedRoute(r) then return false end
    if not r.legacy and not r.combat and R.inCombat() then return false end
    if r.handler then return true end
    return r.target ~= nil and legacyExists(r.target)
end
local function lookup(raw)
    local p, best, tail = "", nil, nil
    local pos = 1
    for _ = 1, 5 do
        local a, b = raw:find("%S+", pos)
        if not a then break end
        p = p .. (p == "" and "" or " ") .. raw:sub(a, b):lower()
        pos = b + 1
        if routes[p] then
            best = routes[p]
            tail = trim(raw:sub(pos))
        end
    end
    return best, tail
end
function C.resolve(raw)
    if not text(raw, 2097152) then return nil, nil, "invalid input" end
    raw = trim(raw)
    local r, tail = lookup(raw)
    if not r then return nil, nil end
    -- Bare existing family routes do not shadow legacy grammar; only explicit new children do.
    if tail ~= "" and not r.path:find(" ", 1, true) and not newRoots[r.path] then return nil, nil end
    return r, tail
end
local function prefs(create)
    if R.inCombat() or not R.readable(ns.root) or type(ns.root) ~= "table" or getmetatable(ns.root) then return nil end
    local p = ns.root.commandPreferences
    if not R.readable(p) then return nil end
    if p == nil and create then
        p = { schema = 1, favorites = {}, recent = {}, track = false }
        ns.root.commandPreferences = p
    end
    if not R.readable(p) or type(p) ~= "table" or getmetatable(p) or not R.readable(p.schema) or p.schema ~= 1 or not R.readable(p.track) or type(p.track) ~= "boolean" then
        return nil
    end
    for _, k in ipairs({ "favorites", "recent" }) do
        if not R.readable(p[k]) or type(p[k]) ~= "table" or getmetatable(p[k]) then return nil end
    end
    local count = 0
    for k, v in pairs(p.favorites) do
        count = count + 1
        if count > 60 or not text(k, 160) or not R.readable(v) or v ~= true then return nil end
    end
    count = 0
    for k, v in pairs(p.recent) do
        count = count + 1
        if count > 20 or not R.number(k) or k ~= math.floor(k) or k < 1 or k > 20 or not text(v, 160) then
            return nil
        end
    end
    if count ~= #p.recent then return nil end
    return p
end
local record
function C.favorite(p)
    local r = text(p, 160) and record(p)
    if not r or r.owner ~= "FantasyGlassUI" then return nil end
    p = r.canonical or p                                         -- (14.0) an older path is starred under its new name
    local s = prefs(true)
    if not s then return nil end
    if s.favorites[p] then
        s.favorites[p] = nil
        return false
    end
    local n = 0
    for _ in pairs(s.favorites) do n = n + 1 end
    if n >= 60 then return nil end
    s.favorites[p] = true
    return true
end
function C.tracking(on)
    if not R.readable(on) or type(on) ~= "boolean" then return false end
    local p = prefs(true)
    if not p then return false end
    p.track = on
    if not on then p.recent = {} end
    return true
end
-- (14.0) Whether the commands you use are being remembered (off until you say so).
function C.isTracking()
    local p = prefs(false)
    return p ~= nil and p.track == true
end
local function note(r)
    local p = prefs(false)
    if not p or not p.track or r.owner ~= "FantasyGlassUI" then return end
    local path = r.canonical or r.path
    for i = #p.recent, 1, -1 do
        if p.recent[i] == path then table.remove(p.recent, i) end
    end
    table.insert(p.recent, 1, path)
    while #p.recent > 20 do table.remove(p.recent) end
end
function C.search(q, modeName)
    if not text(q, 160) then return {} end
    q = trim(q):lower():gsub("^/fgui%s+", "")
    local a = {}
    local p = prefs(false)
    local seen = {}
    if modeName == "recent" then
        for _, k in ipairs(p and p.recent or {}) do
            if routes[k] and installedRoute(routes[k]) and not seen[k] then
                a[#a + 1] = routes[k]
                seen[k] = true
            end
        end
        return a
    end
    for _, r in pairs(routes) do
        if not r.hidden and installedRoute(r) and (modeName ~= "favorites" or (p and p.favorites[r.path])) and (r.path .. " " .. r.label .. " " .. tr(r.label) .. " " .. r.usage .. " " .. (r.target or "")):lower():find(q, 1, true) then
            a[#a + 1] = r
        end
    end
    table.sort(a, function(x, y) return x.path < y.path end)
    return a
end
-- The original help already describes legacy syntax. Index it without introducing new dispatch routes.
local firstPartyHelp = {}
for _, l in ipairs(ns.helpLines or {}) do firstPartyHelp[l] = true end
local function legacyEntries()
    local a, seen = {}, {}
    for _, l in ipairs(ns.helpLines or {}) do
        if type(l[1]) == "string" and type(l[2]) == "string" then
            local cmd = l[1]:match("^/fgui%s+(.+)$")
            if cmd then
                local prefix = trim(cmd:gsub("%s*[%[<].*$", ""))
                local p = path(prefix)
                if p and not routes[p] and not seen[p] and not hiddenWords[legacyWord(p)] and legacyExists(p) then
                    seen[p] = true
                    a[#a + 1] = {
                        path = p,
                        target = p,
                        label = l[2],
                        usage = trim(cmd:sub(#prefix + 1)),
                        owner = firstPartyHelp[l] and "FantasyGlassUI" or "Legacy plugin",
                        family = legacyWord(p),
                        legacy = true,
                        combat = false,
                    }
                end
            end
        end
    end
    return a
end
record = function(p)
    if routes[p] then return routes[p] end
    for _, r in ipairs(legacyEntries()) do
        if r.path == p then return r end
    end
end
function C.directory(q, modeName)
    local a = C.search(q, modeName)
    if not text(q, 160) then return a end
    local query = trim(q):lower():gsub("^/fgui%s+", "")
    local p = prefs(false)
    if modeName == "recent" then return a end  -- only canonical invocations are recorded
    for _, r in ipairs(legacyEntries()) do
        if installedRoute(r) and (modeName ~= "favorites" or (p and p.favorites[r.path])) and (r.path .. " " .. r.label .. " " .. tr(r.label) .. " " .. r.usage):lower():find(query, 1, true) then
            a[#a + 1] = r
        end
    end
    table.sort(a, function(x, y) return x.path < y.path end)
    return a
end
function C.prepare(p)
    if R.inCombat() or not text(p, 160) then return false end
    local entry = record(p)
    if not entry or not installedRoute(entry) then return false end
    local fn = R.field(ChatFrameUtil, "OpenChat")
    if type(fn) ~= "function" then return false end
    return pcall(fn, "/fgui " .. p .. " ")
end
-- (14.0) The directory as the Commands page and the directory window show it: your favorites first, then
-- what you used lately (only while you let it remember), then every other command. Rows are
-- { head = "Favorites" } or { entry = route, favorite = true/false }; the headings only when there is
-- more than one part. The same search, the same records: nothing new is kept.
function C.sections(q)
    local all = C.directory(q or "")
    local p = prefs(false)
    local fav, rest, matched = {}, {}, {}
    for _, r in ipairs(all) do
        matched[r.path] = r
        if p and p.favorites[r.path] then fav[#fav + 1] = r else rest[#rest + 1] = r end
    end
    local recent = {}
    if p and p.track then
        for _, r in ipairs(C.search("", "recent")) do
            if matched[r.path] and not p.favorites[r.path] then recent[#recent + 1] = r; matched[r.path] = nil end
        end
    end
    local out = {}
    local parts = (#fav > 0 and 1 or 0) + (#recent > 0 and 1 or 0)
    local function part(title, list)
        if #list == 0 then return end
        if parts > 0 then out[#out + 1] = { head = title } end
        for _, r in ipairs(list) do out[#out + 1] = { entry = r, favorite = (p and p.favorites[r.path]) == true } end
    end
    part("Favorites", fav)
    part("Recently used", recent)
    local remaining = {}
    for _, r in ipairs(rest) do if matched[r.path] then remaining[#remaining + 1] = r end end
    part("All commands", remaining)
    return out
end
-- What a row says: "/fgui path <arguments>", a star in front of a favorite.
function C.rowText(r, favorite)
    return (favorite and "* " or "") .. "/fgui " .. r.path .. (r.usage ~= "" and " " .. r.usage or "")
end
function C.show(q, modeName)
    if R.inCombat() then return false end
    local rows = {}
    local list
    if modeName then
        list = {}
        local prefsNow = prefs(false)
        for _, r in ipairs(C.directory(q or "", modeName)) do
            list[#list + 1] = { entry = r, favorite = (prefsNow and prefsNow.favorites[r.path]) == true }
        end
    else
        list = C.sections(q)
    end
    for _, line in ipairs(list) do
        if line.head then
            rows[#rows + 1] = { left = (ns.AccentHex and ns:AccentHex() or "") .. tr(line.head) .. "|r" }
        else
            local r = line.entry
            local p = r.path
            rows[#rows + 1] = {
                left = C.rowText(r, line.favorite),
                right = tr(r.label),
                tip = {
                    tr(r.label),
                    tr("Click to prepare; right-click to toggle favorite"),
                    C.available(r) and tr("Available") or tr("Unavailable"),
                },
                click = function(button)
                    if button == "RightButton" then
                        C.favorite(p)
                        C.show(q, modeName)
                    else
                        C.prepare(p)
                    end
                end,
            }
        end
    end
    if #rows == 0 then rows[1] = { left = tr("No matching commands") } end
    return ns:ShowList("FGCommandDirectory", tr("Command directory"), rows, tr("Click to prepare; right-click to toggle favorite"), 680, 440)
end
function C.inspect(q)
    if R.inCombat() then return false end
    local rows = {}
    for _, r in ipairs(C.directory(q or "")) do
        rows[#rows + 1] = {
            left = "/fgui " .. r.path,
            right = r.owner,
            tip = {
                r.target or r.path,
                tr(r.label),
                C.available(r) and tr("Available") or tr("Unavailable"),
                r.legacy and tr("Legacy command") or tr("Outside combat only"),
            },
        }
    end
    return ns:ShowList("FGCommandInspector", tr("Command inspector"), rows, tr("Read-only diagnostics"), 650, 400)
end
route("dev commands", nil, "Command inspector", "[query]", optional, { handler = C.inspect })
route("tools commands", nil, "Command directory", "[query]", optional, { handler = C.show })
route("tools commands favorites", nil, "Favorites", nil, none, { handler = function() C.show("", "favorites") end })
route("tools commands recent", nil, "Recently used", nil, none, { handler = function() C.show("", "recent") end })
route("tools commands tracking", nil, "Command history", "<on|off>", enum("on off"), {
    handler = function(s)
        local ok = C.tracking(s == "on")
        ns:Print(ok and "Preference saved" or "Unavailable")
        return ok
    end,
})
function C.helpLines()
    local a = {}
    for _, l in ipairs(ns.helpLines or {}) do
        if not hiddenLine(l) then a[#a + 1] = l end
    end
    local known = {}
    for _, l in ipairs(a) do known[l[1]] = true end
    local family
    for _, r in ipairs(C.search("")) do
        local usage = "/fgui " .. r.path .. (r.usage ~= "" and " " .. r.usage or "")
        if not known[usage] then
            if family ~= r.family then
                family = r.family
                a[#a + 1] = { tr("Command directory") .. " · " .. family }
            end
            a[#a + 1] = { usage, r.label }
            known[usage] = true
        end
    end
    return a
end
function C.helpAbout(word, arg)
    if not text(word, 160) or (arg ~= nil and not text(arg, 160)) then return nil end
    local p = word .. (arg and arg ~= "" and " " .. arg or "")
    local r = C.resolve(p)
    return r and r.label or nil
end
local function validateTail(r, tail)
    local args = words(tail, 256)
    if not args then return false end
    local ok, valid = pcall(r.validate, args, tail)
    return ok and valid == true
end
local function legacyGuide(r, raw)
    if r.path ~= "guide versions" or type(ns.GuideGet) ~= "function" then return false end
    local name = trim(raw):match("^%S+%s+(.+)$")
    return type(R.ask(ns.GuideGet, ns, name)) == "table"
end
function C.validate(raw)
    local r, tail = C.resolve(raw)
    if not r then return nil, "unknown command" end
    if legacyGuide(r, raw) then return nil, "legacy guide command" end
    return { path = r.path, canonical = r.canonical or r.path, valid = validateTail(r, tail), available = C.available(r) }
end
function C.dispatch(raw, legacy)
    if not text(raw, 2097152) then
        ns:Print("Invalid input")
        return true
    end
    raw = trim(raw)
    local r, tail = C.resolve(raw)
    local root = raw:match("^%S+")
    root = root and root:lower()
    if not r then
        if root and newRoots[root] then
            ns:Print("Invalid input")
            if not R.inCombat() then C.show(root) end
            return true
        end
        return false
    end
    -- The old guide grammar accepts arbitrary guide names. Preserve exact saved/built-in names.
    if legacyGuide(r, raw) then return false end
    if not C.available(r) then
        ns:Print(R.inCombat() and "Outside combat only" or "Unavailable")
        return true
    end
    -- Validate before invoking anything. Argument text is preserved; only path words are normalized.
    if not validateTail(r, tail) then
        ns:Print("Invalid input")
        ns:PrintRaw("/fgui " .. r.path .. (r.usage ~= "" and " " .. r.usage or ""))
        return true
    end
    local ok, result
    if r.handler then
        ok, result = pcall(r.handler, tail)
    else
        ok, result = pcall(legacy, r.target .. (tail ~= "" and " " .. tail or ""))
    end
    if not ok or not R.readable(result) then
        ns:Print("Unavailable")
    elseif result ~= false then
        note(r)
    end
    return true
end
-- Plugin routes are owned by the existing disposable plugin handle; never hijack legacy words.
function C.registerPlugin(owner, name, fn, help)
    if not key(owner) or not key(name) or owner ~= owner:lower() or name ~= name:lower() or type(fn) ~= "function" or not text(help, 160) or help:find("|", 1, true) then
        return nil, "invalid command metadata"
    end
    local p = "plugin " .. owner .. " " .. name
    if path(p) ~= p or routes[p] then return nil, "duplicate command" end
    local n = 0
    for _, r in pairs(routes) do
        if r.owner ~= "FantasyGlassUI" then n = n + 1 end
    end
    if n >= 256 then return nil, "command limit" end
    local callbackKey = "plugin:" .. owner .. ":cmd-" .. name
    local r = route(p, nil, help, "[arguments]", optional, {
        handler = function(arg)
            local ok, result = R.invoke(callbackKey, fn, arg)
            if not ok then
                ns:Print("Unavailable")
                return false
            end
            return result
        end,
    })
    r.owner = owner
    return function()
        if routes[p] ~= r then return false end
        routes[p] = nil
        R.forget(callbackKey)
        touch()
        return true
    end
end
function C.audit()
    local errors = {}
    for p, r in pairs(routes) do
        if r.target and not legacyExists(r.target) then errors[#errors + 1] = p .. ": missing target" end
        if r.canonical then
            local canonical = routes[r.canonical]
            if not canonical or canonical.canonical or canonical.target ~= r.target or canonical.handler ~= r.handler or canonical.validate ~= r.validate or (canonical.combat == true) ~= (r.combat == true) then
                errors[#errors + 1] = p .. ": invalid alias"
            end
        end
        if newRoots[r.family] and type((ns.toolCommands or {})[r.family]) == "function" then
            errors[#errors + 1] = p .. ": root collision"
        end
    end
    table.sort(errors)
    return errors
end
-- Inventory only: legacy handlers retain their original grammar, even when not documented.
function C.legacyAudit()
    local documented, routed, report = {}, {}, { undocumented = {}, documented = {}, routed = {}, invalid = {}, reservedOverlaps = {}, invalidHandlers = {} }
    for _, entry in ipairs(legacyEntries()) do documented[entry.family] = true end
    for _, entry in pairs(routes) do if entry.target then routed[legacyWord(entry.target)] = true end end
    for word, fn in pairs(ns.toolCommands or {}) do
        if key(word) and type(fn) == "function" then
            if C.reservedWord(word) then report.reservedOverlaps[#report.reservedOverlaps + 1] = word end
            local list = routed[word] and report.routed or documented[word] and report.documented or report.undocumented
            list[#list + 1] = word
        elseif type(word) == "string" and type(fn) == "function" then
            report.invalid[#report.invalid + 1] = word
        elseif type(word) == "string" then
            report.invalidHandlers[#report.invalidHandlers + 1] = word
        end
    end
    for _, list in pairs(report) do table.sort(list) end
    return report
end
-- API metadata is copied; no mutable registry entries or handler functions are exposed.
ns.api.Commands = {
    version = 1,
    List = function(q)
        local out = {}
        for _, r in ipairs(C.directory(q or "")) do
            out[#out + 1] = {
                path = r.path,
                description = tr(r.label),
                usage = r.usage,
                owner = r.owner,
                available = C.available(r),
                outsideCombat = not r.legacy and not r.combat or nil,
                legacy = r.legacy == true,
            }
        end
        return out
    end,
    Audit = C.audit,
    Validate = C.validate,
    LegacyAudit = C.legacyAudit,
}
ns.api.RegisterToolWindow("Command directory", function() C.show("") end, { id = "fgui:commands", category = "The add-on itself" })
