local _, ns = ...

------------------------------------------------------------------------------------------
-- (15.0, idea 79) The rotation helper's default priority lists, one per class, for Forever's levels.
-- Spells by their ID: the names come from the game, so they are in your language, and a spell you have
-- not learned is simply passed over. Each entry, top first, is shown when everything it asks for is true:
--   buff = true       you are missing this buff (or a list of IDs: none of those is on you)
--   debuff = true     your own debuff is missing from the target (or a list of IDs: none of those)
--   below / above = n the target's health is under / over n%
--   combo = n         at least n combo points
--   power = n         at least n of your main resource (rage, energy, mana, runic power)
--   form = "cat", "bear" or "caster"   (druids)
-- On top of that, every entry must be off cooldown and usable by the game (resources, procs like
-- Overpower or Revenge, a seal to judge). Players reorder the list with /fgui rotation.
------------------------------------------------------------------------------------------
local SEALS = { 21084, 20154, 20375, 20165, 20166, 20164, 31801 }       -- Righteousness (both), Command, Light, Wisdom, Justice, Vengeance
local MAGE_ARMOR = { 168, 7302, 6117, 30482 }                            -- Frost Armor, Ice Armor, Mage Armor, Molten Armor
local LOCK_ARMOR = { 687, 706, 28176 }                                   -- Demon Skin, Demon Armor, Fel Armor

ns.ROTATION_DEFAULTS = {
    WARRIOR = {
        { id = 6673, buff = true },                  -- Battle Shout
        { id = 34428 },                              -- Victory Rush
        { id = 5308, below = 20 },                   -- Execute
        { id = 7384 },                               -- Overpower (when it lights up)
        { id = 6572 },                               -- Revenge
        { id = 23922 },                              -- Shield Slam
        { id = 12294 },                              -- Mortal Strike
        { id = 23881 },                              -- Bloodthirst
        { id = 772, debuff = true, above = 30 },     -- Rend
        { id = 78, power = 40 },                     -- Heroic Strike (spare rage)
    },
    PALADIN = {
        { id = 20375, buff = SEALS },                -- Seal of Command
        { id = 21084, buff = SEALS },                -- Seal of Righteousness
        { id = 20925, buff = true },                 -- Holy Shield
        { id = 24275, below = 20 },                  -- Hammer of Wrath
        { id = 20271 },                              -- Judgement
        { id = 35395 },                              -- Crusader Strike
        { id = 26573 },                              -- Consecration
    },
    HUNTER = {
        { id = 13165, buff = true },                 -- Aspect of the Hawk
        { id = 1130, debuff = true },                -- Hunter's Mark
        { id = 53351, below = 20 },                  -- Kill Shot
        { id = 1978, debuff = true, above = 30 },    -- Serpent Sting
        { id = 19434 },                              -- Aimed Shot
        { id = 3044 },                               -- Arcane Shot
        { id = 56641 },                              -- Steady Shot
    },
    ROGUE = {
        { id = 14251 },                              -- Riposte (when it lights up)
        { id = 5171, buff = true, combo = 2 },       -- Slice and Dice
        { id = 2098, combo = 5 },                    -- Eviscerate
        { id = 2098, combo = 2, below = 15 },        -- Eviscerate (to finish the target)
        { id = 1752 },                               -- Sinister Strike
    },
    PRIEST = {
        { id = 588, buff = true },                   -- Inner Fire
        { id = 15473, buff = true },                 -- Shadowform
        { id = 589, debuff = true, above = 25 },     -- Shadow Word: Pain
        { id = 15286, debuff = true, above = 30 },   -- Vampiric Embrace
        { id = 8092 },                               -- Mind Blast
        { id = 14914 },                              -- Holy Fire
        { id = 15407 },                              -- Mind Flay
        { id = 585 },                                -- Smite
    },
    SHAMAN = {
        { id = 324, buff = true },                   -- Lightning Shield
        { id = 17364 },                              -- Stormstrike
        { id = 8050, debuff = true, above = 25 },    -- Flame Shock
        { id = 8042 },                               -- Earth Shock
        { id = 403 },                                -- Lightning Bolt
    },
    MAGE = {
        { id = 168, buff = MAGE_ARMOR },             -- Frost Armor
        { id = 7302, buff = MAGE_ARMOR },            -- Ice Armor
        { id = 2136, below = 25 },                   -- Fire Blast (to finish the target)
        { id = 116 },                                -- Frostbolt
        { id = 133 },                                -- Fireball
        { id = 5143 },                               -- Arcane Missiles
    },
    WARLOCK = {
        { id = 706, buff = LOCK_ARMOR },             -- Demon Armor
        { id = 687, buff = LOCK_ARMOR },             -- Demon Skin
        { id = 172, debuff = true, above = 20 },     -- Corruption
        { id = 980, debuff = true, above = 30 },     -- Curse of Agony
        { id = 348, debuff = true, above = 30 },     -- Immolate
        { id = 686 },                                -- Shadow Bolt
    },
    DRUID = {
        { id = 1079, form = "cat", combo = 5, debuff = true, above = 40 },   -- Rip
        { id = 22568, form = "cat", combo = 5 },     -- Ferocious Bite
        { id = 1822, form = "cat", debuff = true },  -- Rake
        { id = 1082, form = "cat" },                 -- Claw
        { id = 99, form = "bear", debuff = true },   -- Demoralizing Roar
        { id = 6807, form = "bear" },                -- Maul
        { id = 8921, form = "caster", debuff = true, above = 25 },   -- Moonfire
        { id = 5570, form = "caster", debuff = true, above = 30 },   -- Insect Swarm
        { id = 5176, form = "caster" },              -- Wrath
    },
    DEATHKNIGHT = {
        { id = 45477, debuff = { 55095 } },          -- Icy Touch (Frost Fever)
        { id = 45462, debuff = { 55078 } },          -- Plague Strike (Blood Plague)
        { id = 49020 },                              -- Obliterate
        { id = 55050 },                              -- Heart Strike
        { id = 45902 },                              -- Blood Strike
        { id = 49998 },                              -- Death Strike
        { id = 47541, power = 60 },                  -- Death Coil (spare runic power)
    },
    MONK = {
        { id = 107428 },                             -- Rising Sun Kick
        { id = 100784 },                             -- Blackout Kick
        { id = 100780 },                             -- Tiger Palm
    },
}

-- An entry's own key in a saved order: its spell, and a number when the same spell is listed twice.
function ns.RotationEntryKey(list, i)
    local e = list and list[i]
    if type(e) ~= "table" then return nil end
    local n = 0
    for k = 1, i do if list[k] and list[k].id == e.id then n = n + 1 end end
    return n > 1 and (e.id .. "#" .. n) or tostring(e.id)
end
