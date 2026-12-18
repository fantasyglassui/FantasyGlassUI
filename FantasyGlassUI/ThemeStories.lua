local _, ns = ...

------------------------------------------------------------------------------------------
-- (14.0) The theme picker's words and order (theme ideas 208, 209, 242, 249; 247's look-alikes were retired, see ns.RETIRED_THEMES):
--   a few words for the built-in themes whose name has none in brackets (ns.THEME_WORDS),
--   one short story line for every built-in theme (ns.THEME_STORY), shown in the picker's preview,
--   light or dark (ns.ThemeShade) and the usual order, A to Z or newest first (ns.SortThemes).
-- English for now: the words go through ns:Tr like every other line.
------------------------------------------------------------------------------------------

-- the words for themes whose name carries none ("Glass: Smoke" has none, "Fantasy: Dark (obsidian)" has)
ns.THEME_WORDS = {
    SMOKE = "dark gray and azure", FROSTED = "frosted blue", MIDNIGHT = "violet night", AURORA = "sea green",
    BLUSH = "dusky rose", EMERALD = "deep green", OCEAN = "blue-green water", SUNSET = "warm orange dusk",
    CRIMSON = "dark red", ORCHID = "purple bloom", GILDED = "black and gold", GRAPHITE = "pencil gray",
    CONTRAST = "black and white, the clearest", GLACIER = "pale ice blue",
    LAGOON = "bright teal", HONEY = "amber and brown", STORM = "slate and lightning", CORALREEF = "coral and sea",
    NEBULA = "violet and magenta", SAPPHIRE = "royal blue", RUBY = "red gem",
    TOPAZ = "golden amber", PEARL = "silver gray", OBSIDIAN = "volcanic black", MINTLEAF = "fresh mint",
    LAVENDER = "soft lilac", COPPER = "copper and rust", BLOSSOM = "pink petals",
    LIME = "lime green", INDIGO = "deep blue-violet", STEELBLUE = "cool steel", MOCHA = "coffee brown",
    FCONTRAST = "black and white, the clearest", GCLASS = "your class color", CCLASS = "your class color",
    -- (15.7) the Signature collection
    SIG_OBSIDIAN = "charcoal glass, silver light",
    SIG_GLACIER = "icy blue glass, crystal light",
    SIG_SAPPHIRE = "deep blue glass, jewel edges",
    SIG_ROSE_QUARTZ = "rose glass, pale light",
    SIG_PLATINUM = "cool metal glass, polished light",
    SIG_ROYAL_SOVEREIGN = "purple enamel and gold filigree",
    SIG_DRAGONFIRE = "ember metal, scale engravings",
    SIG_EMERALD_GROVE = "forest green, carved leaves",
    SIG_IRONFORGE = "brushed iron, bronze rivets",
    SIG_ANCIENT_RELIC = "weathered stone, engraved patterns",
    SIG_ASTRAL = "deep blue star chart",
    SIG_ECLIPSE = "dark sky, solar corona",
    SIG_NEBULA = "violet sky, spiral nebula",
    SIG_AURORA = "teal sky, ribbons of light",
    SIG_STARLIGHT = "midnight blue, bright stars",
}

-- one line each: the place, the moment or the thing the theme comes from
ns.THEME_STORY = {
    -- Glass
    SMOKE = "Hearth smoke curling past a tavern window at dusk.",
    FROSTED = "Breath on a cold pane, early on a winter morning.",
    MIDNIGHT = "The last candle out, and the sky still violet.",
    AURORA = "Sea foam on the rocks below a quiet lighthouse.",
    BLUSH = "Rose petals pressed between the pages of a letter.",
    EMERALD = "Light through leaves, deep in an old wood.",
    OCEAN = "Looking down from a ship's rail into clear water.",
    SUNSET = "The sun going down over the harbour roofs.",
    CRIMSON = "A banner of dark red cloth in a stone hall.",
    ORCHID = "A rare flower in a mage's glasshouse.",
    GILDED = "Gold leaf on black lacquer, in a noble's study.",
    GRAPHITE = "A sketch in pencil on a scholar's desk.",
    NOIR = "A rogue's mask: black cloth and one red thread.",
    CONTRAST = "Every word as clear as it can be.",
    GLACIER = "Blue light inside a wall of ancient ice.",
    LAGOON = "A warm, bright lagoon behind a coral reef.",
    HONEY = "Amber honey in a jar on a farmhouse sill.",
    STORM = "Slate clouds, and the first flash over the hills.",
    CORALREEF = "Coral and bright fish under a calm sea.",
    NEBULA = "A cloud of far-off stars, violet and rose.",
    SAPPHIRE = "A royal blue stone set in a silver ring.",
    RUBY = "A ruby catching the firelight.",
    TOPAZ = "Golden topaz, warm as late afternoon.",
    PEARL = "A pearl in an oyster on a gray shore.",
    OBSIDIAN = "Black glass from the heart of a volcano.",
    MINTLEAF = "Fresh mint in a herb garden after rain.",
    LAVENDER = "Rows of lavender on a summer hillside.",
    COPPER = "Old copper pots hanging in a warm kitchen.",
    BLOSSOM = "Cherry blossom falling on a temple path.",
    LIME = "Bright new leaves in a jungle clearing.",
    INDIGO = "Indigo dye, drying in the sun.",
    STEELBLUE = "A polished blade, cool and blue.",
    MOCHA = "A cup of dark coffee on a cold morning.",
    VOID = "The empty dark between the stars, and something in it.",
    HOLYLIGHT = "Light falling through the windows of a cathedral.",
    NATURE = "Moss and bark in a druid's grove.",
    E_FIRE = "A fire crackling in the hearth, soot on the stones.",
    E_WATER = "A clear spring bubbling up between the rocks.",
    E_EARTH = "Red clay and gray stone, warm from the sun.",
    E_AIR = "An open sky with nothing in the way.",
    CALM = "A quiet room, gray-blue, with nothing to do.",
    BOLD = "Black and magenta: loud, and proud of it.",
    GNOME = "A tinker's workbench: steel, springs and pink paint.",
    FERALAS = "Rain dripping from giant trees on the Feralas coast.",
    AZSHARA = "Red leaves and ruins along the Azshara shore.",
    DUNMOROGH = "Snow on the pines, and Ironforge's gate ahead.",
    DUSTWALLOW = "Mist over the reeds of Dustwallow Marsh.",
    BLACKFATHOM = "A sunken temple under the waves of Ashenvale.",
    WAILING = "Glowing plants deep in the Wailing Caverns.",
    MARAUDON = "Crystal caves under the desert of Desolace.",
    PORCELAIN = "A cobalt-painted bowl on a white tablecloth in Stormwind.",
    LINEN = "Sunlit sheets drying in a Goldshire yard.",
    MORNINGMIST = "Sea mist lifting off the Westfall coast at first light.",
    FROSTLIGHT = "Frost in the light of morning: hoarfrost on the pines of Dun Morogh.",
    MIDNIGHTLIGHT = "Midnight at first light: the violet sky turning lavender over Teldrassil.",
    MOONWELL = "Silver water in a night elf moonwell.",
    ELWYNN = "Spring meadows on the road to Goldshire.",
    WINTERSPRING = "Snow and lilac shadows in Winterspring.",
    RIVERGLADES = "Reeds and slow water in the river glades.",
    ZEPHRAS = "A sea breeze across a small green isle.",
    S_LOVE = "Love is in the Air: roses and perfume in the cities.",
    S_DARKMOON = "The Darkmoon Faire: purple tents and lanterns.",
    GCLASS = "Your own class color, worn as glass.",
    -- Fantasy
    WARM = "A tavern booth: worn leather and a fire nearby.",
    DARK = "Polished obsidian, as in the oldest keeps.",
    FCONTRAST = "Every word as clear as it can be.",
    COLD = "Frost on slate, high in the northern mountains.",
    FOREST = "A ranger's kit: moss-green cloth and brass buckles.",
    BLOOD = "Crimson iron, from a battlefield long ago.",
    ARCANE = "A mage's tower as the day ends.",
    SAND = "Desert stone, smooth from the wind.",
    FORGE = "Embers and iron in a smith's forge.",
    ROYAL = "Purple and gold, from a throne room.",
    ABYSS = "The deep sea, where the old things sleep.",
    FEL = "A sickly green glow from a demon's portal.",
    BONE = "Ivory and old bone in a quiet crypt.",
    ONYX = "Black stone veined with red.",
    DRAGON = "A red dragon's lair, heaped with gold.",
    MOON = "Silver moonlight on a night watch.",
    VERDIGRIS = "Copper gone green on an old temple roof.",
    AUTUMN = "Rust and amber leaves on a forest road.",
    TWILIGHT = "Violet sky over steel armour.",
    PLAGUE = "A sallow haze over the Plaguelands.",
    STEEL = "Cold iron, ready for battle.",
    SUNWELL = "White gold, from the light of the Sunwell.",
    ROSEWOOD = "Dark red wood in an elven hall.",
    FROSTFIRE = "Ice and ember, held together by a mage.",
    DREAM = "The Emerald Dream, green and gold.",
    SHADOW = "Violet black, where the shadows gather.",
    TITAN = "Bronze and blue, from a titan's vault.",
    LIGHTFORGED = "Gold and white, blessed by the Light.",
    NETHER = "A magenta storm in the Twisting Nether.",
    TUNDRA = "Pale ice under an endless sky.",
    JUNGLE = "Green leaves and amber light in the jungle.",
    MOLTEN = "Black rock with fire running through it.",
    TIDAL = "Teal water and coral on a southern coast.",
    WINE = "Burgundy and gold at a noble's feast.",
    ASHEN = "Ash gray and scarlet, after the battle.",
    OAK = "Pale oak, from a carpenter's bench.",
    STORMCALLER = "Storm blue and lightning, called down by a shaman.",
    STARLIGHT = "Night purple and silver, from an elven sentinel's armour.",
    DRAGONSCALE = "Black scales edged in crimson.",
    IRONFORGE = "Forge stone and amber light under the mountain.",
    TANARIS = "Sun-baked sand around the walls of Gadgetzan.",
    UNGORO = "A lush crater full of giant plants and old beasts.",
    STRANGLETHORN = "Deep jungle on the way to Booty Bay.",
    BLACKROCK = "Black rock and lava in the Burning Steppes.",
    ZULGURUB = "Jungle stone and teal, in the trolls' old city.",
    AHNQIRAJ = "Gold sand and indigo at the scarab gates.",
    MOLTENCORE = "Magma under Blackrock Mountain.",
    ONYXIA = "A black dragon's lair, lit in violet.",
    S_HALLOW = "Hallow's End: pumpkins and a dark night.",
    S_WINTERVEIL = "Winter Veil: pine green and red ribbons.",
    S_BREWFEST = "Brewfest: barrel wood and foaming ale.",
    Y_WINTER = "Winter: the first snow on the pines, quiet and bright.",          -- (15.0, idea 120) the four seasons
    Y_SPRING = "Spring: new moss in an old grove, and the first blossom.",
    Y_SUMMER = "Summer: the shortest night, the sky never quite dark.",
    Y_AUTUMN = "Autumn: russet leaves falling, the last gold of the year.",
    LIBRARY = "Old books and violet ink in an arcane library.",
    COSY = "A hearth, a wool blanket, and nowhere to be.",
    ALLIANCE = "The blue and gold of the Alliance.",
    HORDE = "The red and iron of the Horde.",
    HUMAN = "Stormwind's white stone and blue banners.",
    DWARF = "Cold stone and bronze in a dwarven hall.",
    ORC = "Red rock and war paint in Durotar.",
    TROLL = "Island blue and voodoo on the Echo Isles.",
    TAUREN = "Hide and turquoise on the plains of Mulgore.",
    WESTFALL = "Golden wheat on the Westfall farms.",
    HINTERLANDS = "Highland pines in the Hinterlands.",
    DEADMINES = "Ship timber and a red sash in the Deadmines.",
    SCARLETMON = "White stone and scarlet in the Monastery.",
    SCHOLOMANCE = "A dark school, lit by ghost light.",
    STRATHOLME = "A burning city, and a prince's choice.",
    ULDAMAN = "A titan vault under the Badlands.",
    GNOMEREGAN = "Brass and toxic green in Gnomeregan.",
    PARCHMENT = "A quest scroll, the ink still drying, sealed in red wax.",
    BIRCHWOOD = "Pale birch trunks and new leaves in the Hillsbrad Foothills.",
    MARBLEHALL = "White stone and royal banners in the Cathedral of Light.",
    WARMLIGHT = "Warm by day: the tavern's shutters open and the sun on the floorboards.",
    CLASS = "Your own class color, in metal and wood.",
    -- Celestial
    C_POLARIS = "The north star, silver over the frost.",
    C_ECLIPSE = "The moon over the sun, and a ring of fire.",
    C_BLUEHOUR = "The hour after sunset, slate and azure.",
    C_ZENITH = "A pale night with gold stars overhead.",
    C_DESERT = "A warm desert dusk and the first amber stars.",
    C_MOON = "A cool, clear night under a full moon.",
    C_BLOODMOON = "A dark red sky under a blood moon.",
    C_AURORA = "Green lights dancing over the northern sky.",
    C_WINTER = "An ice-blue winter sky full of stars.",
    C_COMET = "A comet's fiery tail across a scorched sky.",
    C_STARSTORM = "Thunder gray, with teal stars between the clouds.",
    C_SOLSTICE = "The longest day ending in gold.",
    C_VOID = "Deep violet, where the void stars burn.",
    C_GROVE = "A moonlit grove with green stars above.",
    C_TIDES = "The night sea, the tide pulled by the moon.",
    C_HARVEST = "A big brown dusk under the harvest moon.",
    C_DAWN = "A rose sky as the night gives way.",
    C_DUSK = "A plum sky with orchid stars coming out.",
    C_STARLIGHT = "Night blue and silver starlight.",
    C_REDPLANET = "A red planet low in a dark sky.",
    C_OPALINE = "A milky night with rose stars.",
    C_DEEPSPACE = "Black space and arcane stars, far from home.",
    C_FELSKY = "A tainted night lit by fel stars.",
    C_PEARLMOON = "A pale night under a pearl moon.",
    C_SPIRIT = "Ghostly lights drifting through the night.",
    C_ARCANE = "A violet night, thick with arcane stars.",
    C_NEBULA = "A crimson nebula in a wine-dark night.",
    C_EMERALD = "A deep green night with green stars.",
    C_CRYSTAL = "A night so clear the stars look like crystal.",
    C_ASTROLABE = "Old brass rings that map the stars.",
    C_CONTRAST = "A black sky, white stars, every word clear.",
    C_NAXX = "A frozen necropolis floating in the sky.",
    C_HYJAL = "Night over the world tree on Mount Hyjal.",
    C_SHENDRALAS = "The highborne's violet halls in Dire Maul.",
    C_FELWOOD = "The tainted woods of Felwood at night.",
    C_ASHENVALE = "A violet forest night in Ashenvale.",
    C_LUNAR = "The Lunar Festival: a red sky and lantern gold.",
    C_MIDSUMMER = "Midsummer: a warm night and a bonfire.",
    C_CAMPFIRE = "Sparks from a campfire drifting up.",
    C_NIGHTELF = "Moonlight over Teldrassil.",
    C_UNDEAD = "Gloom over the fields of Tirisfal.",
    C_SKYBORNE = "High winds and sun gold, far above the ground.",
    C_DUSKWOOD = "The haunted woods of Duskwood at night.",
    C_DARKSHORE = "Mist on the Darkshore coast.",
    C_MOONGLADE = "The druids' quiet rest in Moonglade.",
    C_BLASTED = "The red waste of the Blasted Lands and its portal.",
    C_SHADOWFANG = "Shadowfang Keep under the moon.",
    C_DAYBREAK = "Sunrise in rose and gold over the hills of Mulgore.",
    C_DAYMOON = "The moon still up in a pale blue morning sky.",
    CCLASS = "Your own class color, in the night sky.",
    -- (15.7) the Signature collection (its own description in SignatureThemes.lua)
    SIG_OBSIDIAN = "Charcoal glass and restrained silver highlights.",
    SIG_GLACIER = "Icy blue glass with crystal reflections.",
    SIG_SAPPHIRE = "Deep blue glass with jewel-like edges.",
    SIG_ROSE_QUARTZ = "Rose glass with soft pale reflections.",
    SIG_PLATINUM = "Cool metallic glass with crisp polished highlights.",
    SIG_ROYAL_SOVEREIGN = "Purple enamel, crowned brass and gold filigree.",
    SIG_DRAGONFIRE = "Ember metal with scale engravings.",
    SIG_EMERALD_GROVE = "Forest-green panels with leaf-carved ornament.",
    SIG_IRONFORGE = "Brushed iron, bronze edges and rivets.",
    SIG_ANCIENT_RELIC = "Weathered stone and engraved geometric details.",
    SIG_ASTRAL = "A deep-blue astrolabe and star chart.",
    SIG_ECLIPSE = "A dark sky edged with a solar corona.",
    SIG_NEBULA = "Violet skies with a spiral nebula.",
    SIG_AURORA = "Teal skies with flowing ribbons of light.",
    SIG_STARLIGHT = "Midnight blue with bright stellar points.",
}

-- A built-in theme's words and its story line, in your language: words (or nil), story (or nil). The words
-- are the ones in its name's brackets, otherwise the ones above. A theme of your own: its description.
function ns.ThemeAbout(key)
    local t = type(key) == "string" and ns.themes and ns.themes[key]
    if not t then return nil, nil end
    if t.custom then return t.custom.desc, nil end
    local name = ns:ThemeName(key)
    local words = name:match("%((.-)%)%s*$") or name:match("（(.-)）%s*$")
    if not words and ns.THEME_WORDS[key] then words = ns:Tr(ns.THEME_WORDS[key]) end
    local story = ns.THEME_STORY[key]
    return words, story and ns:Tr(story) or nil
end

-- (208) Light or dark: by the panel's own lightness, as the search's words say it (ThemeCharacter.lua).
function ns.ThemeShade(key)
    local c = ns:ThemeColors(key)
    if not (c and c.bg) then return nil end
    return ns.ThemeLuminance(c.bg) > 0.18 and "light" or "dark"
end
-- the list with only the "light" or the "dark" themes in it (any other `shade`: the list as it is)
function ns.FilterThemeShade(list, shade)
    if shade ~= "light" and shade ~= "dark" then return list end
    local out = {}
    for _, key in ipairs(list) do if ns.ThemeShade(key) == shade then out[#out + 1] = key end end
    return out
end

-- (209) The order: "usual" (as the themes come), "name" (A to Z by the name you see) or "new" (newest first:
-- the version a theme came in, from its release notes; themes of your own first, those older than the notes last).
local function Version(v)
    local n, mult = 0, 1000000
    for part in tostring(v or ""):gmatch("%d+") do n = n + tonumber(part) * mult; mult = mult / 1000 end
    return n
end
function ns.ThemeAddedIn(key)
    local t = ns.themes and ns.themes[key]
    if t and t.custom then return math.huge end
    for _, n in ipairs(ns.ThemeNotes and ns.ThemeNotes(key) or {}) do
        if n.kind == "added" then return Version(n.version) end
    end
    return 0
end
function ns.SortThemes(list, how)
    if how ~= "name" and how ~= "new" then return list end
    local out, at = {}, {}
    for i, key in ipairs(list) do out[i] = key; at[key] = i end
    if how == "name" then
        local names = {}
        for _, key in ipairs(out) do names[key] = ns:ThemeName(key, "short"):lower() end
        table.sort(out, function(a, b)
            if names[a] ~= names[b] then return names[a] < names[b] end
            return at[a] < at[b]
        end)
    else
        local when = {}
        for _, key in ipairs(out) do when[key] = ns.ThemeAddedIn(key) end
        table.sort(out, function(a, b)
            if when[a] ~= when[b] then return when[a] > when[b] end
            return at[a] > at[b]                             -- (the same version: the one listed later is the newer)
        end)
    end
    return out
end

