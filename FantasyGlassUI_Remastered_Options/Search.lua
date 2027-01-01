local F=_G.FantasyGlassUI17
if not F then return end
local T,S=F.T,F.settings
local X={}
F.search=X
-- Match common Latin accents and Cyrillic case without changing saved
-- names, command arguments or the bytes of unrelated UTF-8 characters.
local folded={["À"]="a",["à"]="a",["Á"]="a",["á"]="a",["Â"]="a",["â"]="a",["Ã"]="a",["ã"]="a",["Ä"]="a",["ä"]="a",["Å"]="a",["å"]="a",["Ç"]="c",["ç"]="c",["È"]="e",["è"]="e",["É"]="e",["é"]="e",["Ê"]="e",["ê"]="e",["Ë"]="e",["ë"]="e",["Ì"]="i",["ì"]="i",["Í"]="i",["í"]="i",["Î"]="i",["î"]="i",["Ï"]="i",["ï"]="i",["Ñ"]="n",["ñ"]="n",["Ò"]="o",["ò"]="o",["Ó"]="o",["ó"]="o",["Ô"]="o",["ô"]="o",["Õ"]="o",["õ"]="o",["Ö"]="o",["ö"]="o",["Ù"]="u",["ù"]="u",["Ú"]="u",["ú"]="u",["Û"]="u",["û"]="u",["Ü"]="u",["ü"]="u",["Ý"]="y",["ý"]="y",["Ÿ"]="y",["ÿ"]="y",["Š"]="s",["š"]="s",["Ž"]="z",["ž"]="z",["Ğ"]="g",["ğ"]="g",["İ"]="i",["Ő"]="o",["ő"]="o",["Ű"]="u",["ű"]="u",["Ł"]="l",["ł"]="l",["Ø"]="o",["ø"]="o",["Æ"]="ae",["æ"]="ae",["Œ"]="oe",["œ"]="oe",["ẞ"]="ss",["ß"]="ss",["А"]="а",["Б"]="б",["В"]="в",["Г"]="г",["Д"]="д",["Е"]="е",["Ё"]="ё",["Ж"]="ж",["З"]="з",["И"]="и",["Й"]="й",["К"]="к",["Л"]="л",["М"]="м",["Н"]="н",["О"]="о",["П"]="п",["Р"]="р",["С"]="с",["Т"]="т",["У"]="у",["Ф"]="ф",["Х"]="х",["Ц"]="ц",["Ч"]="ч",["Ш"]="ш",["Щ"]="щ",["Ъ"]="ъ",["Ы"]="ы",["Ь"]="ь",["Э"]="э",["Ю"]="ю",["Я"]="я"}
local function lower(c) return string.char(c:byte()+32) end
function X.fold(text)
    local ascii=text:gsub("[A-Z]",lower)
    if not ascii:find("[\194-\223]") then return ascii end
    return (ascii:gsub("[\194-\223][\128-\191]",folded))
end
local destinations={
    {"Guided setup","setup","","onboarding experience comfort layout"},
    {"Personal constellation","stars","","sky pattern celestial stargazer"},
    {"Raid formation","formation","","raid roster healers subgroup bands ready markers"},
    {"Combat timeline","timeline","","target party health recap history casts interval"},
    {"Equipment comparison","compare","","gear level equipped bag rings trinkets durability"},
    {"Recovery points","recovery","","restore settings profiles backup undo checkpoint"},
    {"Action review","actions","","inspect slots charges cooldown keys range power"},
    {"Market review","market","","merchant project vendor cost stock shopping bundle"},
    {"Components","components","","studio buttons selection mark surface preset"},
    {"Route sections","sections","","planner order map stops reorder"},
    {"Interval trends","trends","","ledger analytics comparison rate delta chart"},
    {"Aura studio","auras","","buffs debuffs duration stacks timers spell pin"},
    {"Roster health","roster","","raid party group incoming thresholds deficit"},
    {"Gear review","gear","","durability equipment matrix inventory bank comparison"},
    {"Signature trim","signatures","","artwork crest ornaments family decoration"},
    {"Client checks","checks","","trial validation test client report manual"},
    {"Cooldown studio","cooldowns","","action monitor timing countdown charge duration"},
    {"Compass","compass","","map pin direction quest bookmark minimap nearby planner"},
    {"Group notices","notices","","signals chat warnings activity privacy analytics"},
    {"Stock finder","stock","","bags personal bank slots inventory search item stacks merchant"},
    {"Project budget","budgetbook","","workbench shopping list price comparison change quote gold merchant"},
    {"Cast studio","casts","","spell channel timing latency interrupt status cast bars"},
    {"Field review","transfer","","legacy compare profile 16.2.1 migration import individual settings"},
    {"Performance profiler","profiler","","queue timings p95 fps activity owner capture compare diagnostics analytics"},
    {"Route progress","itinerary","","travel stops journey planner progress arrival pin route"},
    {"Material allocation","allocation","","workbench projects order inventory budget priorities bags"},
    {"Client compatibility","compatibility","","interface client health api readiness events diagnostics build"},
    {"Supplies","supplies","","item study bags bank materials shopping prices coverage"},
    {"Travel journal","journal","","guide import step editor"},
    {"Saved places","places","","pin locations destinations coordinates"},
    {"Share","shareview","","copy communication private review"},
    {"Overview","overview","","summary journal packs activity bags route"},
    {"Action bars","bars","","monitor buttons size spacing dock"},
    {"Binding review","bindings","","key assignments editor"},
    {"Cast warnings","warnings","","nameplates enemy hostile casts"},
    {"Frame positioning","position","","position align drag snap paired move"},
    {"Layout rules","rules","","adaptive group combat healer tank"},
    {"Unit Frame Designer","units","","health portraits frames healer cast"},
    {"Roster Rehearsal","groups","","party raid ready pets boss arena"},
    {"Client trial","trial","","interaction review bindings action status"},
    {"Migration","migrate","","import 16.2.1 profile SUIL1"},
    {"Design Gallery","gallery","","themes materials glass fantasy celestial"},
    {"Interface Studio","design","","frames artwork portraits"},
    {"Layout Library","layouts","","position docking anchors"},
    {"Move","move","","drag nudge grid"},
    {"Accessibility Setup","wizard","","comfort readability"},
    {"Accessibility Inspector","inspector","","labels clipping focus"},
    {"Fieldbook","book","","bags inventory"},
    {"Bank","bank","","personal storage containers"},
    {"Equipment","equipment","","durability item level"},
    {"Quests","quests","","objectives"},
    {"Navigation","atlas","","planner route map pin"},
    {"Project board","projects","","workbench recipes materials"},
    {"Ledger","ledger","","analytics intervals"},
    {"Prices","ledger","gold","gold quotes history"},
    {"Activity","performance","","performance calibration"},
    {"Rehearse","rehearse","","encounter preview"},
    {"Tools","tools","","experiences journal"},
    {"Resource studio","resources","","resource energy combo points holy power chi essence shards class hud"},
    {"Quest objectives","objectives","","quest tracker favorites log progress travel route bookmark"},
    {"Recipe steps","recipes","","workbench components craft chain batches held from scratch"},
    {"Merchant basket","basket","","shopping bundles compare gold quotes all workbench recipes"},
    {"Restore fields","restoreview","","compare checkpoint undo point rollback backup individual fields"},
    {"Vitality studio","vitality","","unit frames health bars incoming heals absorb shields low health cues"},
    {"Quest watch","watch","","field favorites objective tracking HUD"},
    {"Route guide","course","","map travel planner heading arrival itinerary next stop HUD"},
    {"Recipe comparison","alternatives","","workbench alternatives materials project outputs estimate production variants comparison costs"},
    {"Legacy profiles","profiles16","","named profile 16.2.1 import transfer linked previous migration"},
    {"Module health","stability","","stability failure retry startup reliability subscriptions queue diagnostics"},
    {"Group alerts","alerts","","raid party status priority health ready threat range badges"},
    {"Cast watch","castwatch","","spell IDs interrupt warnings filter channels focus target priority"},
    {"Layout fit","fit","","margin reserve safe display ultrawide raid adaptive dock simulation"},
    {"Stack review","stacks","","inventory repeated same link variants bag bank slots item copies"},
    {"Quote history","quotes","","gold trends prices manual chart movers stale project copper"},
    {"Pair review","pairreview","","legacy pair player target layout preview migration coordinates 16.2.1 suil1"},
    {"Raid health","triage","","raid grid triage subgroup lowest health marker edge"},
    {"Subgroup health","bands","","raid bands members lowest mean low count group triage"},
    {"Cast artwork","castart","","casting channel latency preview family thickness art progress bar"},
    {"Quest maps","questmap","","quest bookmarks journal maps levels travel objectives place pin coordinates"},
    {"Gear snapshots","kits","","equipment set compare durability item level kit saved slots"},
    {"Bundle comparison","offers","","merchant vendor costs quantity mixed offers copper shopping"},
    {"Session review","preflight","","preflight readiness client release beta manual test checks configuration packs"},
    {"Portrait gallery","bezels","","portrait rim bezel frame cut diamond family brightness class seal"},
    {"Aura priorities","aurawatch","","buff debuff aura watch priority spells filter reorder ranks"},
    {"Batch costs","batches","","workbench project recipe margin yield break even market gold materials"},
    {"Session goals","goals","","hourly goal copper net rate balance analytics interval history"},
    {"Collection layers","layers","","appearance collection link follow exceptions personal character shared preview"},
    {"Reading comparison","reading","","accessibility readability fonts contrast typeface text clipping sample"},
    {"Role overview","duty","","party raid group tank healer damage distribution roles emblem"},
    {"Resource thresholds","thresholds","","class point target combo chi shards essence holy arcane marker cue"},
    {"Frame presets","styles","","library compare import share units groups selective snapshot"},
    {"Shopping route","errands","","planner workbench project gold prices bags shortages guide shopping assign"},
    {"Session groups","runs","","analytics compare time gaps ledger rate intervals balance pauses"},
    {"Upgrade review","handoff","","appearance migration earlier previous alpha data sources settings history versions"},
    {"Resource history","pulse","","combat history resources thresholds points gaps"},
    {"Account bank","vault","","warband vault shared bank tabs stock stack variants"},
    {"Limited bundles","bundles","","merchant stock finite bundles stock cap vendor costs"},
    {"Map floors","floors","","maps floors groups levels atlas route stops pin destinations"},
    {"Design comparison","swatches","","design swatches text quality contrast nine palettes clipping"},
    {"Route order","reorder","","planner route edit visited progress move stop order map"},
    {"Material sources","pantry","","inventory bank account materials budget quote project shortage workbench"},
    {"Queue pressure","pressure","","profiler callback owner work delay wait performance peak jobs"},
    {"Trial comparison","retest","","client report session checks compare marks test copy"},
    {"Profiles","profiles","","settings saved data personal storage account restore"},
    {"Copy settings","copyfrom","","profiles other character transfer draft"},
    {"Revision history","versions","","profiles earlier rollback backup recover undo"},
    {"Legacy review","legacyreview","","profiles 16.2.1 migrate individual fields"},
    {"Gameplay transitions","transitions","","combat vehicle controls form remap native actions slot buttons"},
    {"Route visits","legs","","planner progress stops section remaining current destination map"},
    {"Project funding","funding","","workbench projects balance quotes gold budget reserve analytics estimate"},
    {"Contrast review","ink","","accessibility palette contrast language font comparison text readability focus"},
    {"Design preview","showcase","","preview starcut glass fantasy celestial facets family showcase render sample"},
    {"Client report","report","","errors issues restrictions blocked diagnostics compatibility session"},
    {"Runtime report","runtime","","startup performance session jobs idle event deliveries baseline subscriptions memory work queue"},
    {"Installation review","install","","versions missing enabled disabled install packs readiness distribution"},
    {"Design exchange","exchange","","import export sharing paste copy portable preview"},
    {"Share your setup","share","","whole profile code export import copy paste preview"},   -- (17.0 in Fantasy Glass UI: share your setup)
    {"Role profiles","roles","","profiles tank healer damage spec specialization switch"},   -- (17.0 in Fantasy Glass UI: role profiles)
    {"Content profiles","roles","","profiles dungeon raid arena battleground open world instance content switch save current as delete"},   -- (17.0 in Fantasy Glass UI: profiles by content)
    {"Benchmarks","benchmarks","","frame distribution histogram comparison owners performance capture"},
}
local function matches(query,source)
    local text=X.fold(source)
    for term in query:gmatch("%S+") do if not text:find(term,1,true) then return false end end
    return true
end
X.matches=matches
function X.more(items,q)
    if not q:match("%S") then return end
    local function append(label,desc,kind,value,related)
        if matches(q,label.." "..T(label).." "..desc.." "..(related or "")) then
            items[#items+1]={label=label,kind=kind,description=desc,value=value}
        end
    end
    -- Preserve established keyword order. An explicit slash command is
    -- an unambiguous request for that destination, without executing input.
    local term=X.fold(q):match("^%s*(.-)%s*$")
    local path=term:match("^/fgui%s+(.+)$") or term:match("^/(.+)$")
    local command,arg
    if path then command,arg=path:match("^([a-z0-9]+)%s*(.*)$") end
    if command then
        for _,route in ipairs(destinations) do
            if route[2]==command and (arg=="" or X.fold(route[3])==arg) then
                items[#items+1]={label=route[1],description=T("Open"),kind="view",value=route}
            end
        end
        return
    end
    for _,route in ipairs(destinations) do
        append(route[1],T("Open"),"view",route,route[2].." "..route[4])
    end
    for _,def in ipairs(S.ordered) do
        if def.choices and type(def.default)=="string" then
            for _,v in ipairs(def.choices) do
                if matches(q,v) or matches(q,T(v)) then append(v,T(def.label),"choice",{def.id,v}) end
            end
        end
    end
    local frames=F.store.root.unitPresets
    if type(frames)=="table" and not getmetatable(frames) then
        local found={}
        for key,code in pairs(frames) do
            if #found>=80 then break end
            local _,scope=F.framePresets.decode(code)
            if scope and F.clean(key,48) and key:sub(1,#scope+1)==scope.."/" then found[#found+1]=key end
        end
        table.sort(found)
        for _,key in ipairs(found) do
            local scope,name=key:match("^(%a+)/(.+)$")
            if F.clean(name,40) then append(name,T(scope=="groups" and "Group" or "Frames"),"framePreset",frames[key],"saved "..scope) end
        end
    end
    for _,spec in ipairs({{"barSets","Bars"},{"ruleSets","Rules"},{"componentSets","Components"},{"auraSets","Auras"}}) do
        local library,titles=F.rules.entries(spec[1])
        for _,name in ipairs(titles or {}) do
            append(name,T(spec[2]),"controlPreset",{key=spec[1],name=name,entry=library[name]},"saved "..spec[2])
        end
    end
    local layouts,names=F.layout.entries()
    for _,name in ipairs(names or {}) do append(name,T("Layout"),"geometry",layouts[name],"saved") end
    local designs=F.store.root.designs
    if type(designs)=="table" and not getmetatable(designs) then
        local keys={}
        for name,code in pairs(designs) do
            if #keys>=40 or not F.clean(name,40) or not S.import(code) then return end
            keys[#keys+1]=name
        end
        table.sort(keys)
        for _,name in ipairs(keys) do append(name,T("Visual design"),"design",designs[name],"saved") end
    end
    local experiences,titles=F.library.readAll()
    for _,name in ipairs(titles or {}) do append(name,T("Experience"),"experience",experiences[name],"saved") end
end
function X.activate(def,draft)
    local v=def.value
    if def.kind=="view" then return F.command(v[2],v[3]) end
    if def.kind=="choice" then S.edit(draft,v[1],v[2])
    elseif def.kind=="framePreset" then
        local settings=F.framePresets.decode(v)
        for key,value in pairs(settings or {}) do S.edit(draft,key,value) end
    elseif def.kind=="controlPreset" then
        local library=F.rules.entries(v.key)
        if not library or library[v.name]~=v.entry then return "Preset changed. Search again." end
        for k,value in pairs(v.entry) do S.edit(draft,k,value) end
    elseif def.kind=="geometry" then F.layout.load(draft,v)
    elseif def.kind=="design" then
        local d=S.import(v,draft)
        if d then draft.values=d.values end
    elseif def.kind=="experience" then
        for k,value in pairs(v) do S.edit(draft,k,value) end
        draft.values.experience="Custom"
    end
end
