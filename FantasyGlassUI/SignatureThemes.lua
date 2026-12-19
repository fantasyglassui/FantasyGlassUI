local _, ns = ...
-- Signature collection: curated presets; the 190 original definitions remain registered unchanged.
-- DEV02: per-theme production decoration is resolved separately from masks and recipe settings. No saved theme is migrated.
local specs = {
    -- id, name, family, accent, backdrop hex, rim hex, plate hex, artwork, material, corner, font
    {"OBSIDIAN", "Obsidian", "GLASS", "PLATINUM", "11151B", "68737F", "28313B", "MINIMAL", nil, nil, "GLASS"},
    {"GLACIER", "Glacier", "GLASS", "ICE", "132532", "79B8DC", "284B60", "FROST", nil, nil, "CLEAN"},
    {"SAPPHIRE", "Sapphire", "GLASS", "AZURE", "121D3D", "557BC9", "293A6B", "ROYAL", nil, nil, "GLASS"},
    {"ROSE_QUARTZ", "Rose Quartz", "GLASS", "BLUSH", "291C26", "B77D94", "503140", "FROST", nil, nil, "ELEGANT"},
    {"PLATINUM", "Platinum", "GLASS", "PLATINUM", "1C2228", "A3B0BC", "36414B", "COMPETITIVE", nil, nil, "CLEAN"},
    {"ROYAL_SOVEREIGN", "Royal Sovereign", "FANTASY", "GOLD", "211C38", "C6A25C", "40355F", "ROYAL", "metal", "rune", "IMPERIAL"},
    {"DRAGONFIRE", "Dragonfire", "FANTASY", "EMBER", "26191A", "B65F3F", "4F2925", "OBSIDIAN", "metal", "rune", "WARBAND"},
    {"EMERALD_GROVE", "Emerald Grove", "FANTASY", "EMERALD", "162C22", "91A763", "2B4834", "ROYAL", "bark", "leaf", "CHRONICLE"},
    {"IRONFORGE", "Ironforge", "FANTASY", "BRONZE", "282827", "A09178", "494641", "COMPETITIVE", "metal", "rivet", "QUANTICO"},
    {"ANCIENT_RELIC", "Ancient Relic", "FANTASY", "BONE", "302A22", "B9A17C", "574B3A", "ROYAL", "stone", "rune", "ROMAN"},
    {"ASTRAL", "Astral", "CELESTIAL", "FROST", "101B31", "91A5D4", "253653", "CELESTIAL", nil, nil, "SCHOLAR"},
    {"ECLIPSE", "Eclipse", "CELESTIAL", "AMBER", "19171B", "B48C57", "362B28", "OBSIDIAN", nil, nil, "SCHOLAR"},
    {"NEBULA", "Nebula", "CELESTIAL", "ORCHID", "241634", "A58BD3", "46325E", "CELESTIAL", nil, nil, "ELEGANT"},
    {"AURORA", "Aurora", "CELESTIAL", "TEAL", "0C242A", "67B5BD", "24434C", "FROST", nil, nil, "SCHOLAR"},
    {"STARLIGHT", "Starlight", "CELESTIAL", "GOLD", "1A263A", "CBD0D4", "34445A", "ROYAL", nil, nil, "CHRONICLE"},
}
-- Signature-only finishing palettes: secondary accent, highlight, short visual description.
local finish = {
    OBSIDIAN={"ICE", "D6E1EF", "Charcoal glass and restrained silver highlights."},
    GLACIER={"FROST", "D4F2FF", "Icy blue glass with crystal reflections."},
    SAPPHIRE={"LAVENDER", "CCDFFF", "Deep blue glass with jewel-like edges."},
    ROSE_QUARTZ={"LAVENDER", "FFE0EB", "Rose glass with soft pale reflections."},
    PLATINUM={"FROST", "EDF4FC", "Cool metallic glass with crisp polished highlights."},
    ROYAL_SOVEREIGN={"LAVENDER", "FFF0D0", "Purple enamel, crowned brass and gold filigree."},
    DRAGONFIRE={"GOLD", "FFE3C6", "Ember metal with scale engravings."},
    EMERALD_GROVE={"GOLD", "ECF5D6", "Forest-green panels with leaf-carved ornament."},
    IRONFORGE={"BONE", "F4E5CF", "Brushed iron, bronze edges and rivets."},
    ANCIENT_RELIC={"BRONZE", "F9EACD", "Weathered stone and engraved geometric details."},
    ASTRAL={"LAVENDER", "DCE7FF", "A deep-blue astrolabe and star chart."},
    ECLIPSE={"LAVENDER", "FCE5CF", "A dark sky edged with a solar corona."},
    NEBULA={"LAVENDER", "F3E1FF", "Violet skies with a spiral nebula."},
    AURORA={"MINT", "D4FBF8", "Teal skies with flowing ribbons of light."},
    STARLIGHT={"PLATINUM", "F3F1FF", "Midnight blue with bright stellar points."},
}
local function rgb(hex)
    return {tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255}
end
local function scaled(c,f) return {c[1]*f,c[2]*f,c[3]*f} end
local function mix(a,b,t) return {a[1]*(1-t)+b[1]*t,a[2]*(1-t)+b[2]*t,a[3]*(1-t)+b[3]*t} end
-- Balance muted text against the darkest and lightest normal panel/plate surfaces.
local function luminance(c)
    local function linear(v) return v<=.04045 and v/12.92 or ((v+.055)/1.055)^2.4 end
    return .2126*linear(c[1])+.7152*linear(c[2])+.0722*linear(c[3])
end
local function readable(c,plate,bg)
    local ground=math.max(luminance(plate),luminance(bg))
    if (luminance(c)+.05)/(ground+.05)>=4.5 then return c end
    for i=1,10 do
        local v=mix(c,{1,1,1},i*.1)
        if (luminance(v)+.05)/(ground+.05)>=4.5 then return v end
    end
    return {1,1,1}
end
-- (16.0) The colour sums, for the further designs and their day and high-contrast versions (SignatureThemes16.lua).
ns.SignatureColor = { rgb = rgb, scaled = scaled, mix = mix, luminance = luminance, readable = readable }
ns.SIGNATURE_THEMES, ns.SIGNATURE_ORDER = {}, {}
for _, s in ipairs(specs) do
    local key = "SIG_" .. s[1]
    local bg, border, plate = rgb(s[5]), rgb(s[6]), rgb(s[7])
    local f=finish[s[1]]
    local highlight=rgb(f[2])
    local meta = {key=key,name=s[2],family=s[3],art=s[8],material=s[9],corner=s[10],accent=s[4],secondary=f[1],description=f[3]}
    ns.SIGNATURE_THEMES[key]=meta
    ns.SIGNATURE_ORDER[#ns.SIGNATURE_ORDER+1]=key
    ns.themes[key]={
        name = "Signature: " .. s[2],
        style=s[3],accent=s[4],font=s[11],signature=true,
        bg=bg,border=border,rim=scaled(bg,.42),
        grain={border[1],border[2],border[3],s[3]=="FANTASY" and .12 or 0},
        light=highlight,plate=plate,
        text=readable(mix({.98,.98,.98},highlight,.36),plate,bg),
        dim=readable(mix({.80,.81,.83},highlight,.18),plate,bg),
        faint=readable(mix({.68,.70,.72},highlight,.12),plate,bg),
        btn=readable(mix({.96,.96,.97},highlight,.25),plate,bg),
    }
end
-- Front-load the primary collection; retain every legacy key, registration and search path.
for i=#ns.SIGNATURE_ORDER,1,-1 do table.insert(ns.themeOrder,1,ns.SIGNATURE_ORDER[i]) end
function ns.SignatureTheme(key)
    return not (ns.IsSecret and ns:IsSecret(key)) and type(key)=="string" and ns.SIGNATURE_THEMES[key] or nil
end
function ns.SignaturePickerGroup(t)
    if t.custom or t.mix16 then return "MINE" end     -- (16.0: a design you mixed is one of your own)
    return t.signature and t.style or "LEGACY"
end
-- Main collections stay in front; secondary filters remain available in the same space.
local primary={GLASS=true,FANTASY=true,CELESTIAL=true,LEGACY=true,FAVORITE=true}
function ns.SignaturePrimaryGroup(key) return primary[key] == true end
function ns.SignaturePickerNav(families, available, more)
    local out={}
    for _,def in ipairs(families) do
        local key=def[1]
        if available[key] and ((primary[key]==true) ~= (more==true)) then out[#out+1]=key end
    end
    return out
end
function ns.SignatureVisiblePick(list,picked)
    for _,key in ipairs(list or {}) do if key==picked then return picked end end
    return (list and list[1]) or picked
end
local modes={MINIMAL=true,BALANCED=true,ORNATE=true,MANUAL=true}
function ns.SignatureMode()
    local m=ns.db and ns.db.signatureArtMode
    return not (ns.IsSecret and ns:IsSecret(m)) and type(m)=="string" and modes[m] and m or "BALANCED"
end
function ns.SignatureArtDesign(key, part, mode)
    local t=ns.SignatureTheme(key)
    if not t then return nil end
    mode=mode or ns.SignatureMode()
    if mode=="MANUAL" then return nil end
    -- Keep dense group frames understated, irrespective of the other ornamentation.
    if part=="groups" then return "COMPETITIVE" end
    if mode=="MINIMAL" then return "MINIMAL" end
    if mode=="ORNATE" and t.art=="MINIMAL" then return "ROYAL" end
    if mode=="ORNATE" and t.art=="COMPETITIVE" then return "OBSIDIAN" end
    return t.art
end
-- Decorative strength only; never alter the stored Starcut slider, semantic bar colors or quality.
function ns.SignatureStrengthFactor()
    if not ns.SignatureTheme(ns.db and ns.db.theme) then return 1 end
    local mode=ns.SignatureMode()
    return mode=="MINIMAL" and .72 or mode=="ORNATE" and 1.12 or 1
end
-- Resolve only known authored texture roles. Paths are extension-free for Starcut; callers
-- for the explicit panel/corner artwork append .tga. No file lookups or per-frame asset allocation.
local productionRoles = {ring=true,ring_shine=true,facet_ring=true,aura_ring=true,
    map_cut_ring=true,round_ring=true,gem_ring=true,star=true,bar_edge=true,bar_glow=true,
    corner=true,panel=true,pane=true,sky_feature=true,constellation=true,
    action_ring=true,slot_ring=true,control_ring=true,divider=true}
-- (16.0) Which design's artwork a role takes: the design itself, the one its folder borrows (a recolour), or,
-- for a mixed design, the one chosen for that role's part (rims, bars or corners).
local ROLE_PART16 = { bar_edge="bars", bar_glow="bars", corner="corners", panel="corners", pane="corners",
    divider="corners", sky_feature="corners", constellation="corners" }
function ns.SignatureRolePart(role) return ROLE_PART16[role] or "rims" end
local function ArtSource(t, role)
    if type(t.parts) == "table" then
        local src = ns.SIGNATURE_THEMES[t.parts[ns.SignatureRolePart(role)] or ""]
        if not src or src.parts then return nil end
        return src
    end
    return t
end
function ns.SignatureFolder(t)
    return t and (t.folder or (type(t.key)=="string" and t.key:sub(5):lower())) or nil
end
function ns.SignatureTexturePath(key, role, part, mode)
    local t=ns.SignatureTheme(key)
    if not t or not productionRoles[role] or part=="groups" then return nil end
    t=ArtSource(t, role)
    if not t then return nil end
    mode=mode or ns.SignatureMode()
    if mode~="BALANCED" and mode~="ORNATE" then return nil end
    if ns.StarcutComponentOverride and part and ns.StarcutComponentOverride(part) then return nil end
    if ns.ColorVision and ns:ColorVision() then return nil end
    if ns.IsHighContrast and ns:IsHighContrast() then return nil end
    if ns.StarcutStrong and ns.StarcutStrong() then return nil end
    if (role=="corner" or role=="panel") and t.family~="FANTASY" then return nil end
    if role=="pane" and t.family~="GLASS" then return nil end
    if (role=="sky_feature" or role=="constellation") and t.family~="CELESTIAL" then return nil end
    if (role=="pane" or role=="sky_feature" or role=="constellation" or role=="divider") and ns.ThemeDetailsOn and not ns.ThemeDetailsOn() then return nil end
    return "signature\\" .. ns.SignatureFolder(t) .. "\\" .. role
end
-- DEV07: restrict extra ornament in compact contexts, not semantic indicators.
-- Manual/legacy, explicit component overrides and accessibility retain their previous rendering.
function ns.SignatureQuiet(part)
    if not ns.SignatureTheme(ns.db and ns.db.theme) then return false end
    local mode=ns.SignatureMode()
    if mode~="BALANCED" and mode~="MINIMAL" then return false end
    if ns.StarcutComponentOverride and ns.StarcutComponentOverride(part) then return false end
    if ns.ColorVision and ns:ColorVision() then return false end
    if ns.IsHighContrast and ns:IsHighContrast() then return false end
    if ns.StarcutStrong and ns.StarcutStrong() then return false end
    return true
end
-- Dedicated compact artwork never changes icon masks, item quality or control state.
-- Explicit components avoid inheriting the minimap's status-gem override on settings controls.
function ns.SignatureCompactArt(role, part, fallback, key)
    return ns.SignatureTexturePath(key or (ns.db and ns.db.theme), role, part) or fallback
end
function ns.SignatureFacetArt(kind)
    local fallback = ns.StarcutArt("facet_ring")
    local role = kind == "action" and "action_ring" or kind == "slot" and "slot_ring"
    return role and ns.SignatureCompactArt(role, "buttons", fallback) or fallback
end
function ns.SignatureControlArt()
    return ns.SignatureCompactArt("control_ring", "windows", "gem_ring")
end
function ns.SignatureArtIdentity()
    local key=ns.db and ns.db.theme
    local t=ns.SignatureTheme(key)
    if not t then return "legacy" end
    local id=t.key .. ":" .. ns.SignatureMode()
    -- An explicit override equal to the default design still disables authored Signature art.
    -- Distinguish it from inheritance so the paint and art refresh caches invalidate.
    if ns.StarcutComponentOverride then
        for _,part in ipairs(ns.STARCUT_COMPONENTS or {}) do
            id=id .. ":" .. (ns.StarcutComponentOverride(part) or "-")
        end
    end
    return id
end
function ns:CycleSignatureMode()
    if not self.db or not ns.SignatureTheme(self.db.theme) or not self:CanColdLoadAddon() then return false end
    local nextMode={BALANCED="MINIMAL",MINIMAL="ORNATE",ORNATE="MANUAL",MANUAL="BALANCED"}
    self.db.signatureArtMode=nextMode[ns.SignatureMode()]
    if self.ApplyStarcut then self:ApplyStarcut() end
    return true
end
