local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local S,C,D,L=F.settings,F.client,F.store,F.layout
local B={}
F.legacy=B
-- (rc.2.1 fix) each 16.2.1 theme's closest 17.0 design: same family, nearest accent colour
local nearest={SMOKE="Sapphire",FROSTED="Sapphire",MIDNIGHT="Sapphire",AURORA="Obsidian",BLUSH="Glacier",EMERALD="Obsidian",OCEAN="Obsidian",SUNSET="Glacier",CRIMSON="Sapphire",ORCHID="Glacier",GILDED="Glacier",GRAPHITE="Glacier",NOIR="Sapphire",CONTRAST="Glacier",GLACIER="Sapphire",LAGOON="Obsidian",HONEY="Glacier",STORM="Glacier",CORALREEF="Glacier",NEBULA="Glacier",SAPPHIRE="Sapphire",RUBY="Sapphire",TOPAZ="Glacier",PEARL="Glacier",OBSIDIAN="Glacier",MINTLEAF="Obsidian",LAVENDER="Sapphire",COPPER="Sapphire",BLOSSOM="Glacier",LIME="Glacier",INDIGO="Sapphire",STEELBLUE="Sapphire",MOCHA="Glacier",VOID="Glacier",GCLASS="Obsidian",WARM="Royal Sovereign",DARK="Royal Sovereign",COLD="Emerald Grove",FOREST="Emerald Grove",BLOOD="Dragonfire",ARCANE="Emerald Grove",SAND="Royal Sovereign",FORGE="Dragonfire",ROYAL="Royal Sovereign",ABYSS="Emerald Grove",FEL="Royal Sovereign",BONE="Royal Sovereign",ONYX="Dragonfire",DRAGON="Royal Sovereign",MOON="Emerald Grove",VERDIGRIS="Emerald Grove",AUTUMN="Royal Sovereign",TWILIGHT="Emerald Grove",PLAGUE="Royal Sovereign",STEEL="Emerald Grove",SUNWELL="Royal Sovereign",ROSEWOOD="Dragonfire",FROSTFIRE="Dragonfire",DREAM="Royal Sovereign",SHADOW="Emerald Grove",TITAN="Emerald Grove",LIGHTFORGED="Royal Sovereign",NETHER="Emerald Grove",TUNDRA="Emerald Grove",JUNGLE="Royal Sovereign",MOLTEN="Dragonfire",TIDAL="Dragonfire",WINE="Royal Sovereign",ASHEN="Dragonfire",OAK="Royal Sovereign",STORMCALLER="Emerald Grove",STARLIGHT="Emerald Grove",CLASS="Royal Sovereign",C_POLARIS="Aurora",C_ECLIPSE="Eclipse",C_BLUEHOUR="Aurora",C_ZENITH="Eclipse",C_DESERT="Eclipse",C_MOON="Astral",C_BLOODMOON="Eclipse",C_AURORA="Aurora",C_WINTER="Aurora",C_COMET="Eclipse",C_STARSTORM="Aurora",C_SOLSTICE="Eclipse",C_VOID="Astral",C_GROVE="Aurora",C_TIDES="Aurora",C_HARVEST="Eclipse",C_DAWN="Eclipse",C_DUSK="Astral",C_STARLIGHT="Astral",C_REDPLANET="Eclipse",C_OPALINE="Eclipse",C_DEEPSPACE="Astral",C_FELSKY="Eclipse",C_PEARLMOON="Astral",C_SPIRIT="Aurora",C_ARCANE="Astral",C_NEBULA="Eclipse",C_EMERALD="Aurora",C_CRYSTAL="Aurora",C_ASTROLABE="Eclipse",CCLASS="Astral"}
local function plain(t) return type(t)=="table" and not getmetatable(t) end
-- 16.2.1 Profiles.lua uses byte-counted strings and tagged scalars. Accept a
-- bounded subset. No evaluation, deserialised functions or arbitrary key writes.
function B.decode(text)
    if type(text)~="string" or #text>98304 then return nil,"Legacy input exceeds the 96 KiB limit." end
    local layout=text:sub(1,6)=="SUIL1!"
    if not layout and text:sub(1,5)~="SUI1!" then return nil,"Expected SUIL1! or SUI1!." end
    local pos,nodes=layout and 7 or 6,0
    local function parse(depth)
        nodes=nodes+1
        assert(depth<=16 and nodes<=6000 and pos<=#text)
        local tag=text:sub(pos,pos)
        pos=pos+1
        if tag=="T" then return true end
        if tag=="F" then return false end
        if tag=="N" or tag=="S" then
            local stop=text:find(tag=="N" and ";" or ":",pos,true)
            assert(stop and stop-pos<=32)
            local token=text:sub(pos,stop-1)
            pos=stop+1
            local n=tonumber(token)
            assert(F.finite(n))
            if tag=="N" then assert(token:match("^[%d%.%+%-eE]+$")) return n end
            assert(token:match("^%d+$") and n<=4096 and pos+n-1<=#text)
            local s=text:sub(pos,pos+n-1)
            pos=pos+n
            return s
        end
        assert(tag=="{")
        local t={}
        while text:sub(pos,pos)~="}" do
            local k=parse(depth+1)
            assert((type(k)=="string" or type(k)=="number") and t[k]==nil)
            t[k]=parse(depth+1)
        end
        pos=pos+1
        return t
    end
    local ok,t=pcall(parse,0)
    if not ok or not plain(t) or pos~=#text+1 then return nil,"Invalid, oversized or incomplete legacy data." end
    return t,layout and "Layout" or "Profile"
end
local function rounded(n) return math.floor(n+.5) end
local function aligned(p)
    return plain(p) and p[1]=="CENTER" and p[2]=="CENTER" and F.finite(p[3]) and F.finite(p[4])
        and math.abs(p[3])<=8192 and math.abs(p[4])<=8192
end
local function geometry(source,result,values,notes)
    if source.pos==nil then return end
    local pos=source.pos
    if not plain(pos) or not aligned(pos.ufPlayer) or not aligned(pos.ufTarget) then
        notes[#notes+1]="Need both CENTER to CENTER positions. No anchor conversion."
        return
    end
    local scales=source.scale
    if scales~=nil and (not plain(scales) or scales.ufPlayer~=nil and scales.ufPlayer~=1
        or scales.ufTarget~=nil and scales.ufTarget~=1) then
        notes[#notes+1]="Scaled pair omitted. No reliable shared reference."
        return
    end
    local a,b=pos.ufPlayer,pos.ufTarget
    local x,y=rounded((a[3]+b[3])/2),rounded(-(a[4]+b[4])/2)
    if not S.valid("offsetX",x) or not S.valid("offsetY",y) then
        notes[#notes+1]="Offsets exceed safe range."
        return
    end
    local probe={layout="Centred",frameWidth=values.frameWidth or F.saved.frameWidth,
        frameHeight=values.frameHeight or F.saved.frameHeight,font=F.saved.font}
    local distance=rounded(b[3]-a[3])
    local gap=distance-F.layout.dimensions(probe)
    local leftY,rightY=rounded(-a[4]-y),rounded(-b[4]-y)
    if gap>0 and S.valid("pairGap",gap) and S.valid("leadY",leftY) and S.valid("targetY",rightY) then
        values.layout,values.pairGap="Centred",gap
        values.leadY,values.targetY=leftY,rightY
        result.distance=distance
    elseif math.abs(b[3]-a[3])<.01 and a[4]>b[4] then
        values.layout,values.pairGap="Stacked",0
        values.leadY,values.targetY=0,0
        notes[#notes+1]="Stack uses the current vertical gap."
    else
        notes[#notes+1]="Unsupported pair alignment or gap. Offsets skipped."
        return
    end
    values.leadX,values.targetX=0,0
    values.offsetX,values.offsetY,values.anchor=x,y,"Centre"
    notes[#notes+1]="Midpoint in UI units. Source display unknown. Check fit."
end
function B.propose(source,kind)
    if not plain(source) then return nil,"Source unavailable." end
    local result={kind=kind,groups={{},{},{},{},{}},notes={}}
    local access,style,layout,group,optional=unpack(result.groups)
    local notes=result.notes
    if kind~="Layout" then
        if source.barEngine~=nil or source.bars~=nil or source.barScale~=nil then
            notes[#notes+1]="Game bar settings and bindings stay with their owner. Review the readout in Action bars."
        end
        -- These are approximate presentation equivalents. Offer separately
        -- and keep them deselected until the player asks for them.
        if type(source.cooldownText)=="boolean" then optional.cooldowns=source.cooldownText end
        if source.barCdStyle16==true and S.valid("cooldownMin",source.barCdMin16) then
            optional.cooldownMin=source.barCdMin16
        end
        if source.healthNumbers==true then optional.displayHP="Current" end
        if source.myDebuffsOnly==true then optional.targetMine=true end
        if source.starcutAuras==false then optional.auraTrim=false end
        if source.raidLowHealth==true then optional.raidCues=true end
        if source.durabilityLow16==true then optional.gearWear=30 end
        if source.ufPartyPets==true then optional.partyPets=true end
        if source.raidHealerMode==true then
            optional.groupSize,optional.groupDetail,optional.groupSignal="Roomy",true,"Healers"
        end
        if source.bagSortBy=="quality" then optional.inventorySort="Quality" end
        if source.starcutWindows==false or source.starcutFramesOnly==true then
            optional.panelShade,optional.headerArt="Solid",false
        end
        if source.starcutButtons==false or source.starcutFramesOnly==true then optional.controlSkin="Flat" end
        if source.starcutContrast==true then optional.contrast=true end
        if source.starcutMotion==false then optional.motion="Still" end
        if source.smoothBars==false then optional.barMotion="Instant" end   -- (17.0 in Fantasy Glass UI: smooth bars: 16.x's Smooth bars off)
        if source.starcutOrnaments==true then optional.finish="Ornate" end
        if next(optional) then notes[#notes+1]="Adaptations are approximate and start off. Review before applying." end
        if S.valid("font",source.fontScale) then access.font=math.max(F.saved.font,source.fontScale) end
        if source.largerText==true then
            access.font=math.max(F.saved.font,access.font or 100,125,S.valid("font",source.largerTextSize) and source.largerTextSize or 125)
        end
        if source.reduceMotion==true then access.motion="Still" end
        if source.sigHighContrast16==true then access.contrast=true end
        -- (17.0 in Fantasy Glass UI: colour vision) 16.x's colour-blind colours (red-green unless it says otherwise)
        if source.colorblind==true then
            access.colorVision=({redgreen="Deuteranopia",blueyellow="Tritanopia"})[source.colorVision or "redgreen"]
        end
        for _,name in ipairs(S.fields.design.choices) do
            local code=name:upper():gsub(" ","_")
            if source.theme=="SIG_"..code or source.theme==code then style.design=name end
        end
        if source.theme and not style.design and type(source.theme)=="string" and nearest[source.theme] then
            style.design=nearest[source.theme]
            -- (17.0 in Fantasy Glass UI: words) in the player's language, with the design's own name
            notes[#notes+1]=string.format(F.T("Your 16.2.1 theme became its closest design, %s."),F.T(nearest[source.theme]))
        end
        if source.theme and not style.design then notes[#notes+1]="Unmatched theme omitted." end
        if source.ufPortrait=="CLASS" then style.portraitStyle="Class"
        elseif source.ufPortrait=="OFF" then style.portraits=false
        elseif source.ufPortrait=="3D" or source.ufPortrait=="2D" then
            style.portraitStyle="Portrait"
            if source.ufPortrait=="3D" then notes[#notes+1]="3D becomes a still portrait." end
        end
        if source.ufStyle=="CLASSIC" then style.material="Clean" end
        if type(source.starcutQuality)=="string" then
            style.quality=({HIGH="High",MEDIUM="Balanced",LOW="Performance"})[source.starcutQuality]
        end
        if S.valid("snap",source.moveGrid16) then layout.snap=source.moveGrid16
        elseif source.moveGrid16 then notes[#notes+1]="Unmatched grid step skipped." end
        if source.raidSort=="role" then group.raidOrder="Role" elseif source.raidSort=="group" then group.raidOrder="Group" end
        if type(source.ufForecast)=="boolean" then group.forecast,group.shields=source.ufForecast,source.ufForecast end
        -- (17.0 in Fantasy Glass UI: range fade) 16.x's range fade, at the nearest opacity 17.0 offers
        if source.rangeFade16==true then
            group.rangeFade="Party and raid"
            local want=source.rangeFadeAlpha16
            if F.finite(want) then
                local best
                for _,c in ipairs(S.fields.rangeAlpha.choices) do
                    if not best or math.abs(c-want)<math.abs(best-want) then best=c end
                end
                group.rangeAlpha=best
            end
        end
    end
    local size=source
    if kind=="Layout" then size=source.size end
    if plain(size) then
        for _,pair in ipairs({{"ufW","frameWidth"},{"ufH","frameHeight"}}) do
            local value=size[pair[1]]
            if value~=nil then
                if S.valid(pair[2],value) and value>0 then layout[pair[2]]=value
                else notes[#notes+1]=pair[1].." outside current range." end
            end
        end
    end
    geometry(source,result,layout,notes)
    return result
end
-- Field review can offer bounded alternatives for unsupported numeric steps.
-- The regular importer and its exact choices keep their existing behaviour.
local function alternatives(source,report)
    local picks={}
    if report.kind=="Layout" then return picks end
    local function suggest(id,n,roundUp)
        if not F.finite(n) or S.valid(id,n) then return end
        local choices=S.fields[id].choices
        if n<choices[1] or n>choices[#choices] then return end
        local choice
        for _,v in ipairs(choices) do
            if (not roundUp or v>=n) and (v>0 or n==0) and (not choice or math.abs(v-n)<math.abs(choice-n)) then choice=v end
        end
        if choice then picks[id]={source=n,value=choice} end
    end
    suggest("snap",source.moveGrid16)
    if source.barCdStyle16==true then suggest("cooldownMin",source.barCdMin16,true) end
    if source.largerText~=true then suggest("font",source.fontScale,true) end
    return picks
end
-- Never guess a profile from a character name. Only an explicit selection
-- can open a named record outside the verified current-character link.
function B.profiles()
    local root=_G.FantasyGlassUIDB
    if not plain(root) or not plain(root.profiles) then return nil,"No accessible 16.2.1 profiles." end
    local linked=plain(root.chars) and C.legacyProfile(root)
    local entries,invalid,total={},0,0
    for key,profile in pairs(root.profiles) do
        total=total+1
        if total>256 then return nil,"Too many profiles to inspect. Use an individual exported profile." end
        if F.clean(key,128) and plain(profile) then
            entries[#entries+1]={name=key,linked=key==linked,source=profile,who=F.character}
        else invalid=invalid+1 end
    end
    table.sort(entries,function(a,b)
        if a.linked~=b.linked then return a.linked end
        return a.name<b.name
    end)
    return entries,nil,invalid
end
-- (17.0) The 16.2 profile linked to this character, or nil. Guided setup and the first greeting offer it as a
-- step ("Bring your 16.2 settings") that opens Profiles > Legacy: reading only, nothing is applied before review.
function B.offer()
    local root=_G.FantasyGlassUIDB
    if not plain(root) or not plain(root.chars) or not plain(root.profiles) then return nil end
    local key=C.legacyProfile(root)
    if not F.clean(key,128) or not plain(root.profiles[key]) then return nil end
    return key
end
function B.read(text,detailed,selection)
    local function inspect(t,kind)
        local report,why=B.propose(t,kind)
        if report and detailed then report.offers=alternatives(t,report) end
        return report,why
    end
    if selection then
        local root=_G.FantasyGlassUIDB
        if not plain(selection) or not F.clean(selection.name,128) or not plain(root) or not plain(root.profiles)
            or selection.who~=F.character or C.character()~=F.character or not plain(selection.source)
            or root.profiles[selection.name]~=selection.source then return nil,"Profile changed. Choose it again." end
        return inspect(selection.source,"Named profile")
    end
    if text and text~="" then
        local source,kind=B.decode(text)
        if not source then return nil,kind end
        return inspect(source,kind)
    end
    local root=_G.FantasyGlassUIDB
    if not plain(root) or not plain(root.chars) or not plain(root.profiles) then return nil,"No verified 16.2.1 database." end
    local key=C.legacyProfile(root)
    if not F.clean(key,128) then return nil,"No verified profile link." end
    return inspect(root.profiles[key],"Linked profile")
end
-- A reduced copy for the *replacement* reader in 16.2.1. Always use the
-- actual fitted pair on this display. Only an explicit preview can expose it.
local function position(x,y)
    return string.format("{N1;S6:CENTERN2;S6:CENTERN3;N%.10g;N4;N%.10g;}",x,y)
end
function B.replacement()
    if F.safe or C.locked() or C.character()~=F.character then return nil,"Review outside combat on this character." end
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local v=F.saved
    local plan=L.plan(v,w,h,v.party and 4 or 0)
    if not plan or plan.adjustment or plan.clamped or plan.stacked and not L.forms[v.layout].stack then
        return nil,"Pair is hidden, shifted or reflowed on this display. Review placement first."
    end
    local x=plan.x+(plan.span-w)/2
    local y=(h-plan.height)/2-plan.y
    local text="SUIL1!{S3:pos{S8:ufPlayer"..position(x+plan.px,y-plan.py).."S8:ufTarget"..position(x+plan.tx,y-plan.ty)
        .."}S5:scale{S8:ufPlayerN1;S8:ufTargetN1;}S4:size{S3:ufWN"..plan.span..";S3:ufHN"..plan.height..";}}"
    local parsed=B.decode(text)
    local function preserved(p,left,up)
        return aligned(p) and math.abs(p[3]-left)<.00001 and math.abs(p[4]-up)<.00001
    end
    if not parsed or not preserved(parsed.pos.ufPlayer,x+plan.px,y-plan.py) or not preserved(parsed.pos.ufTarget,x+plan.tx,y-plan.ty) then
        return nil,"Pair does not round-trip on this reference."
    end
    return text,string.format("Reference %.0f × %.0f    /    Pair %d × %d    /    Scale 1",w,h,plan.span,plan.height)
end
-- Translate a layout into a separate draft. Report the two fitted centres
-- against the source coordinates in UI units, before rounding for display.
function B.comparePair(text,draft)
    if F.safe or C.locked() or C.character()~=draft.character or draft.character~=F.character then
        return nil,"Review outside combat on this character."
    end
    local source,kind=B.decode(text)
    if not source then return nil,kind end
    if kind~="Layout" then return nil,"Paste a SUIL1! layout, not a full profile." end
    local report=B.propose(source,kind)
    local fields=report.groups[3]
    if not fields.anchor then return nil,report.notes[#report.notes] or "No supported player and target positions." end
    local d=F.copy(draft)
    for k,v in pairs(fields) do
        if not S.edit(d,k,v) then return nil,"Unsupported pair settings." end
    end
    local v=d.values
    if report.distance then
        local gap=report.distance-L.dimensions(v)
        if gap<=0 or not S.edit(d,"pairGap",gap) then return nil,"The current text or portrait size leaves too little room." end
    end
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local function fitted(values)
        return L.plan(values,w,h,values.party and 4 or 0)
    end
    local plan=fitted(v)
    if not plan or plan.clamped or plan.adjustment or plan.stacked and v.layout~="Stacked" then
        return nil,"This pair would be hidden, shifted or reflowed. Review the display and reserves first."
    end
    local out={draft=d,before=fitted(draft.values),after=plan,w=w,h=h,delta={},different=false}
    local size=source.size
    out.sizeKnown=plain(size) and size.ufW==plan.span and size.ufH==plan.height
    if not out.sizeKnown then out.different=true end
    for i,point in ipairs({source.pos.ufPlayer,source.pos.ufTarget}) do
        local x=plan.x+(i==1 and plan.px or plan.tx)+(plan.span-w)/2
        local y=(h-plan.height)/2-plan.y-(i==1 and plan.py or plan.ty)
        local dx,dy=x-point[3],y-point[4]
        if math.abs(dx)>.00001 or math.abs(dy)>.00001 then out.different=true end
        out.delta[i]={x=dx,y=dy}
    end
    return out
end
