local _, ns = ...

------------------------------------------------------------------------------------------
-- The Horde levelling guides (13.5.14): a 1-14 guide for each Horde start (Orc and Troll, Tauren, Undead,
-- Skyborne), then one 14-60 guide for every race. Built as the Alliance ones are (GuidesAlliance.lua), from
-- QuestieDB's WoW: Forever data (github.com/Questie/QuestieDB, GPL-3.0), with only quest givers friendly to the
-- Horde. Race and class quests are marked ([UNDEAD], [SHAMAN]) so only those characters see them; each dungeon
-- with quests for everyone is a block marked [DUNGEON<area id>] that Skip this dungeon passes. Listed for Horde
-- characters only (faction = "Horde"). Parsed the first time they are looked at.
-- (13.5.16) Each class's quest chains are in, as in the Alliance guides: one block a chain, marked with its class.
------------------------------------------------------------------------------------------

local GUIDES = {
    { name = "Orc and Troll 1-14 (Valley of Trials)", text = [==[
accept 788 Cutting Teeth | Gornek @ 1411:42.1,68.3
accept 97279 Wayward Weapons | Gornek @ 1411:42.1,68.3
[WARLOCK] accept 1485 Vile Familiars | Ruzan @ 1411:42.6,69.0
accept 4641 Your Place In The World | Kaltunk @ 1411:43.3,68.5
turnin 4641 Your Place In The World | Gornek @ 1411:42.1,68.3
accept 790 Sarkoth | Hana'zua @ 1411:40.6,62.6
do 97279 Wayward Weapons | Collect 6 Abandoned Training Weapons, then return to Kzan Thornslash… @ 1411:44.4,64.6
do 788 Cutting Teeth | Kill 10 Mottled Boars then return to Gornek at the Den. @ 1411:44.5,65.1
turnin 788 Cutting Teeth | Gornek @ 1411:42.1,68.3
accept 789 Sting of the Scorpid | Gornek @ 1411:42.1,68.3
[ORC,WARRIOR] accept 2383 Simple Parchment | Gornek @ 1411:42.1,68.3
[TROLL,WARRIOR] accept 3065 Simple Tablet | Gornek @ 1411:42.1,68.3
[TROLL,HUNTER] accept 3082 Etched Tablet | Gornek @ 1411:42.1,68.3
[TROLL,ROGUE] accept 3083 Encrypted Tablet | Gornek @ 1411:42.1,68.3
[TROLL,SHAMAN] accept 3084 Rune-Inscribed Tablet | Gornek @ 1411:42.1,68.3
[TROLL,PRIEST] accept 3085 Hallowed Tablet | Gornek @ 1411:42.1,68.3
[TROLL,MAGE] accept 3086 Glyphic Tablet | Gornek @ 1411:42.1,68.3
[ORC,HUNTER] accept 3087 Etched Parchment | Gornek @ 1411:42.1,68.3
[ORC,ROGUE] accept 3088 Encrypted Parchment | Gornek @ 1411:42.1,68.3
[ORC,SHAMAN] accept 3089 Rune-Inscribed Parchment | Gornek @ 1411:42.1,68.3
[WARLOCK] accept 3090 Tainted Parchment | Gornek @ 1411:42.1,68.3
[TROLL,WARLOCK] accept 98575 Tainted Tablet | Gornek @ 1411:42.1,68.3
[ORC,MAGE] accept 98576 Glyphic Parchment | Gornek @ 1411:42.1,68.3
[TROLL,PRIEST] turnin 3085 Hallowed Tablet | Ken'jai @ 1411:42.4,68.8
[TROLL,SHAMAN] turnin 3084 Rune-Inscribed Tablet | Shikrik @ 1411:42.4,69.0
[ORC,SHAMAN] turnin 3089 Rune-Inscribed Parchment | Shikrik @ 1411:42.4,69.0
[TROLL,MAGE] turnin 3086 Glyphic Tablet | Mai'ah @ 1411:42.5,69.0
[ORC,MAGE] turnin 98576 Glyphic Parchment | Mai'ah @ 1411:42.5,69.0
[TROLL,HUNTER] turnin 3082 Etched Tablet | Jen'shan @ 1411:42.8,69.3
[ORC,HUNTER] turnin 3087 Etched Parchment | Jen'shan @ 1411:42.8,69.3
[ORC,WARRIOR] turnin 2383 Simple Parchment | Frang @ 1411:42.9,69.4
[TROLL,WARRIOR] turnin 3065 Simple Tablet | Frang @ 1411:42.9,69.4
[DRUID,HUNTER,MAGE,PALADIN,PRIEST,ROGUE,SHAMAN,WARRIOR] accept 792 Vile Familiars | Zureetha Fargaze @ 1411:42.9,69.2
[TROLL,ROGUE] turnin 3083 Encrypted Tablet | Rwag @ 1411:41.3,68.0
[ORC,ROGUE] turnin 3088 Encrypted Parchment | Rwag @ 1411:41.3,68.0
turnin 97279 Wayward Weapons | Kzan Thornslash @ 1411:40.5,68.0
[WARLOCK] turnin 3090 Tainted Parchment | Nartok @ 1411:40.6,68.5
[TROLL,WARLOCK] turnin 98575 Tainted Tablet | Nartok @ 1411:40.6,68.5
accept 4402 Galgar's Cactus Apple Surprise | Galgar @ 1411:42.7,67.2
accept 5441 Lazy Peons | Foreman Thazz'ril @ 1411:44.6,68.7
do 5441 Lazy Peons | Use the Foreman's Blackjack on Lazy Peons when they're sleeping. Wake… @ 1411:45.6,65.7
turnin 5441 Lazy Peons | Foreman Thazz'ril @ 1411:44.6,68.7
accept 6394 Thazz'ril's Pick | Foreman Thazz'ril @ 1411:44.6,68.7
accept 2161 A Peon's Burden | Ukor @ 1411:52.1,68.3
accept 96821 Legging It | Vel'rin Fang @ 1411:56.0,73.9
accept 784 Vanquish the Betrayers | Gar'Thok @ 1411:52.0,43.5
accept 96825 This Fruit Could Bite Back | Cook Torka @ 1411:51.1,42.5
turnin 2161 A Peon's Burden | Innkeeper Grosk @ 1411:51.5,41.6
accept 96822 For Honor | Turroc @ 1411:54.0,42.6
do 96825 This Fruit Could Bite Back | Cook Torka in Razor Hill wants you to collect 8 Prickly Pear Fruit… @ 1411:46.8,49.0
accept 96604 The Great Outdoors | Brakk @ 1411:52.0,47.6
do 96604 The Great Outdoors | Sit near Brakk's Basic Campfire and wait until you receive the… @ 1411:52.1,47.4
turnin 96604 The Great Outdoors | Brakk @ 1411:52.0,47.4
accept 96655 Camping 101: Cooking | Brakk @ 1411:52.0,47.4
turnin 96825 This Fruit Could Bite Back | Cook Torka @ 1411:51.1,42.5
do 96655 Camping 101: Cooking | Speak with Cook Torka in Razor Hill to learn to become a cook. @ 1411:51.1,42.5
turnin 96655 Camping 101: Cooking | Cook Torka @ 1411:51.1,42.5
accept 791 Carry Your Weight | Furl Scornbrow @ 1411:49.9,40.4
accept 8828 Winter's Presents | Wonderform Operator @ 1411:50.0,13.6
[TROLL,PRIEST] accept 5649 In Favor of Spirituality | Ken'jai @ 1411:42.4,68.8
[SHAMAN] accept 1516 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
do 790 Sarkoth | Kill Sarkoth and bring his claw back to Hana'zua. @ 1411:40.5,66.8
turnin 790 Sarkoth | Hana'zua @ 1411:40.6,62.6
accept 804 Sarkoth | Hana'zua @ 1411:40.6,62.6
do 789 Sting of the Scorpid | Get 10 Scorpid Worker Tails for Gornek in the Den. @ 1411:41.4,63.4
turnin 789 Sting of the Scorpid | Gornek @ 1411:42.1,68.3
turnin 804 Sarkoth | Gornek @ 1411:42.1,68.3
accept 99123 Lost in the Shadows | Pal'juh @ 1411:46.3,78.6
accept 786 Thwarting Kolkar Aggression | Lar Prowltusk @ 1411:54.2,73.3
accept 817 Practical Prey | Vel'rin Fang @ 1411:56.0,73.9
accept 818 A Solvent Spirit | Master Vornal @ 1411:55.9,74.4
accept 97225 Forgotten Loa Idols | Master Vornal @ 1411:55.9,74.4
accept 808 Minshina's Skull | Master Gadrin @ 1411:56.0,74.7
accept 823 Report to Orgnil | Master Gadrin @ 1411:56.0,74.7
accept 97223 Bloodtalon Matriarch | Xar'Ti @ 1411:55.3,75.5
do 99123 Lost in the Shadows | Help Pal'juh escape Kolkar Crag and bring news of your success to… @ 1411:51.4,79.3
accept 826 Zalazane | Master Gadrin @ 1411:56.0,74.7
turnin 99123 Lost in the Shadows | Master Vornal @ 1411:55.9,74.4
do 818 A Solvent Spirit | Bring 4 Intact Makrura Eyes and 8 vials of Crawler Mucus to Master… @ 1411:62.1,68.9
turnin 818 A Solvent Spirit | Master Vornal @ 1411:55.9,74.4
do 786 Thwarting Kolkar Aggression | Lar Prowltusk outside of Sen'jin Village wants you to destroy the 3… @ 1411:46.2,78.9
turnin 786 Thwarting Kolkar Aggression | Lar Prowltusk @ 1411:54.2,73.3
do 97223 Bloodtalon Matriarch | Bring Eggs of the Bloodtalon Matriarch to Xar'Ti in Sen'jin Village. @ 1411:68.8,71.8
turnin 97223 Bloodtalon Matriarch | Xar'Ti @ 1411:55.3,75.5
do 817 Practical Prey | Bring 4 Durotar Tiger Furs to Vel'rin Fang in Sen'jin Village. @ 1411:64.6,85.0
do 97225 Forgotten Loa Idols | Collect 8 Forgotten Loa Idols from the Echo Isles. Bring them to… @ 1411:65.5,84.7
do 826 Zalazane | Defeat Zalazane. @ 1411:67.1,85.0
do 808 Minshina's Skull | Retrieve Minshina's skull from the circle of power on the Echo Isles. @ 1411:67.4,87.8
turnin 97225 Forgotten Loa Idols | Master Gadrin @ 1411:56.0,74.7
turnin 808 Minshina's Skull | Master Gadrin @ 1411:56.0,74.7
turnin 826 Zalazane | Master Gadrin @ 1411:56.0,74.7
turnin 817 Practical Prey | Vel'rin Fang @ 1411:56.0,73.9
accept 837 Encroachment | Gar'Thok @ 1411:52.0,43.5
turnin 823 Report to Orgnil | Orgnil Soulscar @ 1411:52.2,43.1
accept 806 Dark Storms | Orgnil Soulscar @ 1411:52.2,43.1
accept 99048 A Missing Hand | Orgnil Soulscar @ 1411:52.2,43.1
accept 815 Break a Few Eggs | Cook Torka @ 1411:51.1,42.5
[TROLL,PRIEST] turnin 5649 In Favor of Spirituality | Tai'jin @ 1411:54.3,42.9
[TROLL,PRIEST] accept 5648 Garments of Spirituality | Tai'jin @ 1411:54.3,42.9
turnin 99048 A Missing Hand | Heglan Shadeeye @ 1411:58.6,45.6
accept 99049 Threat from Below | Heglan Shadeeye @ 1411:58.6,45.6
do 99049 Threat from Below | Find signs of what attacked Heglan Shadeeye. @ 1411:58.9,44.4
turnin 99049 Threat from Below | Orgnil Soulscar @ 1411:52.2,43.1
accept 99051 Threat from Below | Orgnil Soulscar @ 1411:52.2,43.1
[TROLL,PRIEST] do 5648 Garments of Spirituality | Find Grunt Kor'ja and heal her wounds using Lesser Heal (Rank 2)… @ 1411:53.1,46.5
[TROLL,PRIEST] turnin 5648 Garments of Spirituality | Tai'jin @ 1411:54.3,42.9
accept 816 Lost But Not Forgotten | Misha Tor'kren @ 1411:43.1,30.2
do 806 Dark Storms | Bring Fizzle's Claw to Orgnil Soulscar in Razor Hill. @ 1411:42.1,26.7
accept 834 Winds in the Desert | Rezlak @ 1411:46.4,22.9
do 834 Winds in the Desert | Retrieve 5 Sacks of Supplies and return them to Rezlak near Orgrimmar. @ 1411:49.9,26.9
turnin 834 Winds in the Desert | Rezlak @ 1411:46.4,22.9
accept 835 Securing the Lines | Rezlak @ 1411:46.4,22.9
do 835 Securing the Lines | Kill 12 Dustwind Savages and 8 Dustwind Storm Witches for Rezlak near… @ 1411:51.9,23.5
turnin 835 Securing the Lines | Rezlak @ 1411:46.4,22.9
turnin 806 Dark Storms | Orgnil Soulscar @ 1411:52.2,43.1
accept 828 Margoz | Orgnil Soulscar @ 1411:52.2,43.1
do 837 Encroachment | Kill 4 Razormane Quilboars, 4 Razormane Scouts, 4 Razormane… @ 1411:47.0,48.1
turnin 837 Encroachment | Gar'Thok @ 1411:52.0,43.5
[ORC,ROGUE] accept 1859 Therzok | Kaplak @ 1411:52.0,43.7
accept 840 Conscript of the Horde | Takrin Pathseeker @ 1411:50.8,43.6
[TROLL,PRIEST] accept 5655 Hex of Weakness | Tai'jin @ 1411:54.3,42.9
[WARRIOR] accept 1505 Veteran Uzzek | Krang Stonehoof @ 1411:54.2,42.5
[SHAMAN] accept 2983 Call of Fire | Swart @ 1411:54.4,42.6
[WARLOCK] accept 1506 Gan'rul's Summons | Ophek @ 1411:54.4,41.3
turnin 828 Margoz | Margoz @ 1411:56.4,20.0
accept 827 Skull Rock | Margoz @ 1411:56.4,20.0
do 99051 Threat from Below | Collect 9 Naga Spinefins. @ 1411:58.4,26.0
turnin 99051 Threat from Below | Orgnil Soulscar @ 1411:52.2,43.1
do 96821 Legging It | Kill 6 Ridgeshade Creepers and 6 Ridgeshade Lurkers in southern… @ 1411:51.2,56.6
do 96822 For Honor | Collect the Raider's Battleaxe, Raider's Bow, and Raider's Shield… @ 1411:57.4,56.4
do 784 Vanquish the Betrayers | Kill 10 Kul Tiras Sailors, 8 Kul Tiras Marines and Lieutenant… @ 1411:58.2,56.8
do 791 Carry Your Weight | Furl Scornbrow in the Razor Hill watchtower wants 8 Canvas Scraps. @ 1411:57.8,58.7
turnin 96821 Legging It | Gar'Thok @ 1411:52.0,43.5
turnin 784 Vanquish the Betrayers | Gar'Thok @ 1411:52.0,43.5
accept 825 From The Wreckage.... | Gar'Thok @ 1411:52.0,43.5
turnin 96822 For Honor | Turroc @ 1411:54.0,42.6
turnin 791 Carry Your Weight | Furl Scornbrow @ 1411:49.9,40.4
[TROLL,PRIEST] accept 5657 Hex of Weakness | Ken'jai @ 1411:42.4,68.8
[HUNTER] accept 6068 The Hunter's Path | Jen'shan @ 1411:42.8,69.3
do 4402 Galgar's Cactus Apple Surprise | Bring Galgar 10 Cactus Apples. You remember him saying that they… @ 1411:43.8,62.8
turnin 4402 Galgar's Cactus Apple Surprise | Galgar @ 1411:42.7,67.2
[WARLOCK] do 1485 Vile Familiars | Bring 6 Vile Familiar Heads to Ruzan. @ 1411:44.2,55.3
[DRUID,HUNTER,MAGE,PALADIN,PRIEST,ROGUE,SHAMAN,WARRIOR] do 792 Vile Familiars | Kill 12 Vile Familiars. @ 1411:44.2,55.3
[SHAMAN] do 1516 Call of Earth | Bring 2 Felstalker Hooves to Canaga Earthcaller in the Valley of… @ 1411:44.3,54.2
do 6394 Thazz'ril's Pick | Bring Thazz'ril's Pick to Foreman Thazz'ril. @ 1411:43.7,53.8
[HUNTER] turnin 6068 The Hunter's Path | Thotar @ 1411:51.9,43.5
turnin 6394 Thazz'ril's Pick | Foreman Thazz'ril @ 1411:44.6,68.7
[DRUID,HUNTER,MAGE,PALADIN,PRIEST,ROGUE,SHAMAN,WARRIOR] turnin 792 Vile Familiars | Zureetha Fargaze @ 1411:42.9,69.2
accept 794 Burning Blade Medallion | Zureetha Fargaze @ 1411:42.9,69.2
[WARLOCK] turnin 1485 Vile Familiars | Ruzan @ 1411:42.6,69.0
[WARLOCK] accept 1499 Vile Familiars | Ruzan @ 1411:42.6,69.0
[SHAMAN] turnin 1516 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[WARLOCK] turnin 1499 Vile Familiars | Zureetha Fargaze @ 1411:42.9,69.2
do 794 Burning Blade Medallion | Bring the Burning Blade Medallion to Zureetha Fargaze, outside The… @ 1411:42.7,53.0
turnin 794 Burning Blade Medallion | Zureetha Fargaze @ 1411:42.9,69.2
accept 805 Report to Sen'jin Village | Zureetha Fargaze @ 1411:42.9,69.2
accept 96652 The Adventurer | Lost Journal @ 1411:42.8,69.1
turnin 805 Report to Sen'jin Village | Master Gadrin @ 1411:56.0,74.7
do 815 Break a Few Eggs | Bring 3 Taillasher Eggs to Cook Torka in Razor Hill. @ 1411:64.9,82.4
turnin 96652 The Adventurer | Brakk @ 1411:52.0,47.6
turnin 815 Break a Few Eggs | Cook Torka @ 1411:51.1,42.5
do 825 From The Wreckage.... | Gar'Thok of Razor Hill wants you to retrieve 3 Gnomish Tools from the… @ 1411:63.8,53.0
turnin 825 From The Wreckage.... | Gar'Thok @ 1411:52.0,43.5
do 816 Lost But Not Forgotten | Bring a sign of Kron's fate to Misha Tor'kren at the farmstead… @ 1411:34.3,48.1
turnin 816 Lost But Not Forgotten | Misha Tor'kren @ 1411:43.1,30.2
do 827 Skull Rock | Gather Searing Collars from the cultists in Skull Rock. @ 1411:52.7,11.0
turnin 827 Skull Rock | Margoz @ 1411:56.4,20.0
accept 829 Neeru Fireblade | Margoz @ 1411:56.4,20.0
[ROGUE] note Class quests: The Horn of Xelthos (level 1)
[ROGUE] accept 78261 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78261 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78307 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78307 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78676 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78676 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78699 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78699 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[HUNTER,ROGUE,WARRIOR] note Class quests: A Gently Shaken Gift (level 1)
[HUNTER,ROGUE,WARRIOR] accept 8767 A Gently Shaken Gift | Gently Shaken Gift @ 1455:33.5,65.6
[HUNTER,ROGUE,WARRIOR] turnin 8767 A Gently Shaken Gift | Gently Shaken Gift @ 1455:33.5,65.6
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 2984 Call of Fire | Narm Skychaser @ 1412:47.4,62.5
[SHAMAN] turnin 2984 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] note Class quests: Earth Sapta (level 4)
[SHAMAN] accept 1462 Earth Sapta | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] turnin 1462 Earth Sapta | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] note Class quests: Earth Sapta (level 4)
[SHAMAN] accept 1463 Earth Sapta | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] turnin 1463 Earth Sapta | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] note Class quests: Fire Sapta (level 10)
[SHAMAN] accept 1464 Fire Sapta | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] turnin 1464 Fire Sapta | Telf Joolam @ 1411:38.5,59.0
[WARLOCK] note Class quests: Piercing the Veil (level 1)
[WARLOCK] accept 1470 Piercing the Veil | Venya Marthand @ 1420:31.0,66.4
[WARLOCK] do 1470 Piercing the Veil | Bring Venya Marthand 3 Rattlecage Skulls. @ 1420:32.9,61.6
[WARLOCK] turnin 1470 Piercing the Veil | Venya Marthand @ 1420:31.0,66.4
[WARLOCK] note Class quests: Halgar's Summons (level 10)
[WARLOCK] accept 1478 Halgar's Summons | Ageron Kargal @ 1420:61.6,52.7
[WARLOCK] turnin 1478 Halgar's Summons | Carendin Halgar @ 1458:85.1,26.0
[WARRIOR] note Class quests: Path of Defense (level 10)
[WARRIOR] accept 1498 Path of Defense | Uzzek @ 1413:61.4,21.1
[WARRIOR] do 1498 Path of Defense | Bring 5 Singed Scales to Uzzek at Far Watch Post in the Barrens. @ 1411:40.2,28.1
[WARRIOR] turnin 1498 Path of Defense | Uzzek @ 1413:61.4,21.1
[WARRIOR] accept 1502 Thun'grim Firegaze | Uzzek @ 1413:61.4,21.1
[WARRIOR] turnin 1502 Thun'grim Firegaze | Thun'grim Firegaze @ 1413:57.2,30.3
[WARRIOR] accept 1503 Forged Steel | Thun'grim Firegaze @ 1413:57.2,30.3
[WARRIOR] do 1503 Forged Steel | Bring the Forged Steel Bars to Thun'grim Firegaze in the Barrens. @ 1413:55.0,26.6
[WARRIOR] turnin 1503 Forged Steel | Thun'grim Firegaze @ 1413:57.2,30.3
[WARLOCK] note Class quests: Creature of the Void (level 10)
[WARLOCK] accept 1501 Creature of the Void | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] do 1501 Creature of the Void | Retrieve the Tablet of Verga for Gan'rul Bloodeye in Orgrimmar. @ 1411:51.6,9.8
[WARLOCK] turnin 1501 Creature of the Void | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] accept 1504 The Binding | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] turnin 1504 The Binding | Gan'rul Bloodeye @ 1454:48.2,45.3
[SHAMAN] note Class quests: Call of Earth (level 3)
[SHAMAN] accept 92467 Call of Earth | Windshaper Boro @ 2521:42.8,23.4
[SHAMAN] turnin 92467 Call of Earth | Minor Manifestation of Earth @ 2521:49.7,23.8
[SHAMAN] accept 92468 Call of Earth | Minor Manifestation of Earth @ 2521:49.7,23.8
[SHAMAN] turnin 92468 Call of Earth | Windshaper Boro @ 2521:42.8,23.6
[SHAMAN] accept 1517 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] turnin 1517 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] accept 1520 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] turnin 1520 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] accept 1518 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] turnin 1518 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] accept 1521 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] turnin 1521 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 1522 Call of Fire | Searn Firewarder @ 1454:38.0,37.7
[SHAMAN] turnin 1522 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 1523 Call of Fire | Beram Skychaser @ 1456:22.0,18.8
[SHAMAN] turnin 1523 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[TROLL,PRIEST] note Class quests: Hex of Weakness (level 10)
[TROLL,PRIEST] accept 5652 Hex of Weakness | Ur'kyo @ 1454:35.6,87.8
[TROLL,PRIEST] turnin 5652 Hex of Weakness | Ur'kyo @ 1454:35.6,87.8
[TROLL,PRIEST] note Class quests: Hex of Weakness (level 10)
[TROLL,PRIEST] accept 5654 Hex of Weakness | Var'jun @ 1412:46.2,62.3
[TROLL,PRIEST] turnin 5654 Hex of Weakness | Ur'kyo @ 1454:35.6,87.8
[TROLL,PRIEST] note Class quests: Hex of Weakness (level 10)
[TROLL,PRIEST] accept 5656 Hex of Weakness | Father Lankester @ 1458:49.1,14.6
[TROLL,PRIEST] turnin 5656 Hex of Weakness | Ur'kyo @ 1454:35.6,87.8
[WARRIOR] note Class quests: Speak with Dillinger (level 10)
[WARRIOR] accept 1818 Speak with Dillinger | Austil de Mon @ 1420:61.9,52.5
[WARRIOR] turnin 1818 Speak with Dillinger | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] accept 1819 Ulag the Cleaver | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] turnin 1819 Ulag the Cleaver | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] accept 1820 Speak with Coleman | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] turnin 1820 Speak with Coleman | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] accept 1821 Agamand Heirlooms | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] do 1821 Agamand Heirlooms | Bring Coleman Farthing the Agamand Family Axe, the Agamand Family… @ 1420:52.7,27.0
[WARRIOR] turnin 1821 Agamand Heirlooms | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] accept 1822 Heirloom Weapon | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] turnin 1822 Heirloom Weapon | Coleman Farthing @ 1420:61.7,52.3
[ROGUE] note Class quests: The Shattered Hand (level 10)
[ROGUE] accept 1963 The Shattered Hand | Therzok @ 1454:42.7,53.5
[ROGUE] do 1963 The Shattered Hand | Kill Tazan and bring his Satchel to Therzok in the Cleft of Shadow in… @ 1413:63.1,44.3
[ROGUE] turnin 1963 The Shattered Hand | Therzok @ 1454:42.7,53.5
[ROGUE] accept 1858 The Shattered Hand | Therzok @ 1454:42.7,53.5
[ROGUE] turnin 1858 The Shattered Hand | Therzok @ 1454:42.7,53.5
[TROLL,MAGE] note Class quests: Speak with Anastasia (level 10)
[TROLL,MAGE] accept 1881 Speak with Anastasia | Cain Firesong @ 1420:62.0,52.5
[TROLL,MAGE] turnin 1881 Speak with Anastasia | Anastasia Hartwell @ 1458:85.1,10.0
[TROLL,MAGE] accept 1882 The Balnir Farmstead | Anastasia Hartwell @ 1458:85.1,10.0
[TROLL,MAGE] do 1882 The Balnir Farmstead | Bring Balnir Snapdragons to Anastasia Hartwell in the Mage Quarter of… @ 1420:77.6,62.0
[TROLL,MAGE] turnin 1882 The Balnir Farmstead | Anastasia Hartwell @ 1458:85.1,10.0
[MAGE] note Class quests: Speak with Un'thuwa (level 10)
[MAGE] accept 1883 Speak with Un'thuwa | Uthel'nay @ 1454:39.2,86.3
[MAGE] turnin 1883 Speak with Un'thuwa | Un'Thuwa @ 1411:56.3,75.1
[MAGE] accept 1884 Ju-Ju Heaps | Un'Thuwa @ 1411:56.3,75.1
[MAGE] do 1884 Ju-Ju Heaps | Destroy 4 Ju-Ju Heaps, then return to Un'thuwa in Sen'jin Village. @ 1411:67.8,83.4
[MAGE] turnin 1884 Ju-Ju Heaps | Un'Thuwa @ 1411:56.3,75.1
[HUNTER] note Class quests: Taming the Beast (level 10)
[HUNTER] accept 6062 Taming the Beast | Thotar @ 1411:51.9,43.5
[HUNTER] turnin 6062 Taming the Beast | Thotar @ 1411:51.9,43.5
[HUNTER] accept 6083 Taming the Beast | Thotar @ 1411:51.9,43.5
[HUNTER] turnin 6083 Taming the Beast | Thotar @ 1411:51.9,43.5
[HUNTER] accept 6082 Taming the Beast | Thotar @ 1411:51.9,43.5
[HUNTER] turnin 6082 Taming the Beast | Thotar @ 1411:51.9,43.5
[HUNTER] accept 6081 Training the Beast | Thotar @ 1411:51.9,43.5
[HUNTER] turnin 6081 Training the Beast | Ormak Grimshot @ 1454:66.0,18.5
note Travel to Orgrimmar
learnflight 23 Learn the flight point: Orgrimmar, Durotar @ 1454:45.3,63.7
turnin 8828 Winter's Presents | Great-father Winter @ 1454:52.5,69.2
accept 8803 A Festive Gift | Festive Gift @ 1454:52.4,69.3
turnin 8803 A Festive Gift | Festive Gift @ 1454:52.4,69.3
accept 97246 Meal Appeal | Thatog @ 1454:55.4,72.0
turnin 97246 Meal Appeal | Borstan @ 1454:57.2,53.3
accept 97249 Favorite Food | Borstan @ 1454:57.2,53.3
turnin 829 Neeru Fireblade | Neeru Fireblade @ 1454:49.5,50.6
accept 809 Ak'Zeloth | Neeru Fireblade @ 1454:49.5,50.6
[WARLOCK] turnin 1506 Gan'rul's Summons | Gan'rul Bloodeye @ 1454:48.2,45.3
[ORC,ROGUE] turnin 1859 Therzok | Therzok @ 1454:42.7,53.5
[SHAMAN] accept 1522 Call of Fire | Searn Firewarder @ 1454:38.0,37.7
turnin 97249 Favorite Food | Migi @ 1454:36.5,29.1
accept 97326 Rocks to Rests | Thra @ 1454:36.5,28.5
do 97326 Rocks to Rests | Return 8 Smooth Boulders to Thra behind Grommash Hold. @ 1454:43.5,34.4
turnin 97326 Rocks to Rests | Thra @ 1454:36.5,28.5
accept 97242 Yelmak's Medley | Kor'geld @ 1454:56.0,34.1
do 97242 Yelmak's Medley | Take some cuttings from the Cattails and Speargrass growing around… @ 1454:69.4,30.9
turnin 97242 Yelmak's Medley | Kor'geld @ 1454:56.0,34.1
accept 97275 Whuut's the Rush | Yelmak @ 1454:56.8,33.0
turnin 97275 Whuut's the Rush | Whuut @ 1454:55.8,32.9
[MAGE] accept 1883 Speak with Un'thuwa | Uthel'nay @ 1454:39.2,86.3
[TROLL,PRIEST] turnin 5655 Hex of Weakness | Ur'kyo @ 1454:35.6,87.8
[TROLL,PRIEST] turnin 5657 Hex of Weakness | Ur'kyo @ 1454:35.6,87.8
note Travel to The Barrens
learnflight 25 Learn the flight point: Crossroads, The Barrens @ 1413:51.5,30.4
learnflight 77 Learn the flight point: Camp Taurajo, The Barrens @ 1413:44.5,59.1
learnflight 80 Learn the flight point: Ratchet, The Barrens @ 1413:63.1,37.1
turnin 840 Conscript of the Horde | Kargal Battlescar @ 1413:62.3,19.4
accept 842 Crossroads Conscription | Kargal Battlescar @ 1413:62.3,19.4
turnin 809 Ak'Zeloth | Ak'Zeloth @ 1413:62.3,20.1
[WARRIOR] turnin 1505 Veteran Uzzek | Uzzek @ 1413:61.4,21.1
[SHAMAN] turnin 2983 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1522 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
accept 6365 Meats to Orgrimmar | Zargh @ 1413:52.6,29.8
turnin 842 Crossroads Conscription | Sergra Darkthorn @ 1413:52.2,31.0
accept 844 Plainstrider Menace | Sergra Darkthorn @ 1413:52.2,31.0
accept 867 Harpy Raiders | Darsok Swiftdagger @ 1413:51.6,30.9
accept 871 Disrupt the Attacks | Thork @ 1413:51.5,30.9
turnin 6365 Meats to Orgrimmar | Devrak @ 1413:51.5,30.3
accept 848 Fungal Spores | Apothecary Helbrim @ 1413:51.4,30.1
accept 1492 Wharfmaster Dizzywig | Apothecary Helbrim @ 1413:51.4,30.1
accept 850 Kolkar Leaders | Regthar Deathgate @ 1413:45.3,28.4
do 850 Kolkar Leaders | Bring Barak's Head to Regthar Deathgate, west of the Crossroads. @ 1413:42.8,23.5
turnin 850 Kolkar Leaders | Regthar Deathgate @ 1413:45.3,28.4
do 844 Plainstrider Menace | Collect 7 Plainstrider Beaks and return them to Sergra Darkthorn in… @ 1413:52.6,27.0
turnin 844 Plainstrider Menace | Sergra Darkthorn @ 1413:52.2,31.0
accept 887 Southsea Freebooters | Gazlowe @ 1413:62.7,36.2
accept 97253 Parts and Pieces | Wrenix the Wretched @ 1413:63.1,36.3
accept 894 Samophlange | Sputtervalve @ 1413:63.0,37.2
accept 895 WANTED: Baron Longshore | WANTED @ 1413:62.6,37.5
turnin 1492 Wharfmaster Dizzywig | Wharfmaster Dizzywig @ 1413:63.4,38.5
do 97253 Parts and Pieces | Collect 5 Handfuls of Complicated Parts from the upper pirate camp… @ 1413:62.0,45.9
do 887 Southsea Freebooters | Kill 12 Southsea Brigands and 6 Southsea Cannoneers for Gazlowe in… @ 1413:63.8,46.9
do 895 WANTED: Baron Longshore | Bring the head of Baron Longshore to Gazlowe in Ratchet. @ 1413:63.6,49.1
turnin 97253 Parts and Pieces | Wrenix the Wretched @ 1413:63.1,36.3
turnin 887 Southsea Freebooters | Gazlowe @ 1413:62.7,36.2
turnin 895 WANTED: Baron Longshore | Gazlowe @ 1413:62.7,36.2
accept 890 The Missing Shipment | Gazlowe @ 1413:62.7,36.2
turnin 890 The Missing Shipment | Wharfmaster Dizzywig @ 1413:63.4,38.5
accept 892 The Missing Shipment | Wharfmaster Dizzywig @ 1413:63.4,38.5
accept 896 Miner's Fortune | Wharfmaster Dizzywig @ 1413:63.4,38.5
turnin 892 The Missing Shipment | Gazlowe @ 1413:62.7,36.2
accept 888 Stolen Booty | Gazlowe @ 1413:62.7,36.2
do 871 Disrupt the Attacks | Of the Razormane tribe, kill 8 Water Seekers, 8 Thornweavers and 3… @ 1413:55.1,25.6
turnin 871 Disrupt the Attacks | Thork @ 1413:51.5,30.9
accept 872 The Disruption Ends | Thork @ 1413:51.5,30.9
accept 5041 Supplies for the Crossroads | Thork @ 1413:51.5,30.9
do 848 Fungal Spores | Bring 4 Fungal Spores to Apothecary Helbrim at the Crossroads. @ 1413:47.4,37.5
turnin 848 Fungal Spores | Apothecary Helbrim @ 1413:51.4,30.1
do 872 The Disruption Ends | Kill 8 Razormane Geomancers, 8 Razormane Defenders, and Kreenig… @ 1413:58.9,25.0
do 5041 Supplies for the Crossroads | Find and return Crossroads' Supply Crates to Thork in the Barrens. @ 1413:59.4,24.9
turnin 872 The Disruption Ends | Thork @ 1413:51.5,30.9
turnin 5041 Supplies for the Crossroads | Thork @ 1413:51.5,30.9
turnin 894 Samophlange | Control Console @ 1413:52.4,11.7
accept 900 Samophlange | Control Console @ 1413:52.4,11.7
do 900 Samophlange | Close off the Fuel Control Valve, the Regulator Valve and the Main… @ 1413:52.3,11.4
turnin 900 Samophlange | Control Console @ 1413:52.4,11.7
accept 901 Samophlange | Control Console @ 1413:52.4,11.7
do 901 Samophlange | Get the Console Key from Tinkerer Sniggles to use on the control… @ 1413:52.8,10.4
turnin 901 Samophlange | Control Console @ 1413:52.4,11.7
accept 902 Samophlange | Control Console @ 1413:52.4,11.7
accept 858 Ignition | Wizzlecrank's Shredder @ 1413:56.5,7.5
do 858 Ignition | Get the Ignition Key and bring it to Wizzlecrank. @ 1413:56.3,8.6
turnin 858 Ignition | Wizzlecrank's Shredder @ 1413:56.5,7.5
do 896 Miner's Fortune | Retrieve the Cats Eye Emerald from one of the Venture Co. Overseers… @ 1413:60.5,3.8
accept 95494 Bruised Pride and Lion Hides | Vrang Wildgore @ 1413:43.8,12.2
accept 95507 Vrang's Game | Vrang Wildgore @ 1413:43.8,12.2
do 95507 Vrang's Game | Collect 8 Trapped Game from traps found in Sprung Traps in the… @ 1413:45.3,14.0
turnin 95507 Vrang's Game | Vrang Wildgore @ 1413:43.8,12.2
do 867 Harpy Raiders | Collect 8 Witchwing talons. @ 1413:39.8,15.6
turnin 867 Harpy Raiders | Darsok Swiftdagger @ 1413:51.6,30.9
accept 875 Harpy Lieutenants | Darsok Swiftdagger @ 1413:51.6,30.9
turnin 902 Samophlange | Sputtervalve @ 1413:63.0,37.2
accept 3921 Wenikee Boltbucket | Sputtervalve @ 1413:63.0,37.2
turnin 896 Miner's Fortune | Wharfmaster Dizzywig @ 1413:63.4,38.5
do 95494 Bruised Pride and Lion Hides | Collect 6 Savannah Lion Hides from the Savannah Matriarchs and… @ 1413:61.7,32.4
turnin 3921 Wenikee Boltbucket | Wenikee Boltbucket @ 1413:49.0,11.2
accept 3922 Nugget Slugs | Wenikee Boltbucket @ 1413:49.0,11.2
turnin 95494 Bruised Pride and Lion Hides | Vrang Wildgore @ 1413:43.8,12.2
accept 95495 The Hermit Tanner | Vrang Wildgore @ 1413:43.8,12.2
turnin 95495 The Hermit Tanner | Walton @ 1413:42.0,11.4
accept 95621 Trouble in the Valley | Walton @ 1413:42.0,11.4
do 875 Harpy Lieutenants | Collect 6 Harpy Lieutenant Rings from Witchwing Slayers and return… @ 1413:38.9,14.3
do 95621 Trouble in the Valley | Travel to the wrecked caravan and learn more about why the Kul Tirans… @ 1413:41.8,15.8
turnin 95621 Trouble in the Valley | Walton @ 1413:42.0,11.4
accept 95508 Unwelcome Guests | Walton @ 1413:42.0,11.4
do 95508 Unwelcome Guests | Help Walton survive the encounter with Terry Longdrink and the Kul… @ 1413:41.9,11.4
turnin 95508 Unwelcome Guests | Walton @ 1413:42.0,11.4
turnin 875 Harpy Lieutenants | Darsok Swiftdagger @ 1413:51.6,30.9
accept 876 Serena Bloodfeather | Darsok Swiftdagger @ 1413:51.6,30.9
accept 899 Consumed by Hatred | Mankrik @ 1413:52.0,31.6
accept 4921 Lost in Battle | Mankrik @ 1413:52.0,31.6
accept 891 The Guns of Northwatch | Captain Thalo'thas Brightsun @ 1413:62.3,39.0
do 888 Stolen Booty | Retrieve the Shipment of Boots and Telescopic Lens for Gazlowe in… @ 1413:62.6,49.6
do 891 The Guns of Northwatch | Captain Thalo'thas Brightsun of Ratchet wants you to collect 10… @ 1413:61.7,54.8
turnin 891 The Guns of Northwatch | Captain Thalo'thas Brightsun @ 1413:62.3,39.0
turnin 888 Stolen Booty | Gazlowe @ 1413:62.7,36.2
do 4921 Lost in Battle | Find Mankrik's wife and then return to him in the Crossroads. @ 1413:49.3,50.3
do 899 Consumed by Hatred | Bring 60 Bristleback Quilboar Tusks to Mankrik at the Crossroads. @ 1413:47.4,52.6
turnin 899 Consumed by Hatred | Mankrik @ 1413:52.0,31.6
turnin 4921 Lost in Battle | Mankrik @ 1413:52.0,31.6
accept 95774 Her Name Is Olgra | Mankrik @ 1413:52.0,31.6
accept 6541 Report to Kadrak | Thork @ 1413:51.5,30.9
accept 878 Tribes at War | Mangletooth @ 1413:44.5,59.3
do 878 Tribes at War | Kill 6 Bristleback Water Seekers, 12 Bristleback Thornweavers and 12… @ 1413:47.3,53.2
turnin 878 Tribes at War | Mangletooth @ 1413:44.5,59.3
accept 5052 Blood Shards of Agamaggan | Mangletooth @ 1413:44.5,59.3
do 5052 Blood Shards of Agamaggan | Bring a Blood Shard to Mangletooth in Camp Taurajo in the Barrens. @ 1413:47.4,52.6
do 95774 Her Name Is Olgra | Slay quilboars and collect 4 of Olgra's Adornments for Mankrik's… @ 1413:49.6,50.6
turnin 5052 Blood Shards of Agamaggan | Mangletooth @ 1413:44.5,59.3
turnin 95774 Her Name Is Olgra | Mankrik @ 1413:52.0,31.6
turnin 6541 Report to Kadrak | Kadrak @ 1413:48.1,5.4
do 3922 Nugget Slugs | Bring 15 Nugget Slugs to Wenikee Boltbucket in the Barrens. @ 1413:56.3,8.6
turnin 3922 Nugget Slugs | Wenikee Boltbucket @ 1413:49.0,11.2
do 876 Serena Bloodfeather | Slay Serena Bloodfeather and return her head to Darsok Swiftdagger at… @ 1413:39.2,12.2
turnin 876 Serena Bloodfeather | Darsok Swiftdagger @ 1413:51.6,30.9
[ROGUE] note Class quests: Find the Shattered Hand (level 16)
[ROGUE] accept 2378 Find the Shattered Hand | Mennet Carkad @ 1458:83.5,69.1
[ROGUE] turnin 2378 Find the Shattered Hand | Shenthul @ 1454:43.0,53.7
[ROGUE] accept 2379 Zando'zan | Shenthul @ 1454:43.0,53.7
[ROGUE] turnin 2379 Zando'zan | Zando'zan @ 1454:42.7,53.0
[ROGUE] accept 2382 Wrenix of Ratchet | Zando'zan @ 1454:42.7,53.0
[ROGUE] turnin 2382 Wrenix of Ratchet | Wrenix the Wretched @ 1413:63.1,36.3
[ROGUE] accept 2381 Plundering the Plunderers | Wrenix the Wretched @ 1413:63.1,36.3
[ROGUE] turnin 2381 Plundering the Plunderers | Wrenix the Wretched @ 1413:63.1,36.3
[ROGUE] note Class quests: To Orgrimmar! (level 16)
[ROGUE] accept 2380 To Orgrimmar! | Kaplak @ 1411:52.0,43.7
[ROGUE] turnin 2380 To Orgrimmar! | Shenthul @ 1454:43.0,53.7
[ROGUE] accept 2379 Zando'zan | Shenthul @ 1454:43.0,53.7
[ROGUE] turnin 2379 Zando'zan | Zando'zan @ 1454:42.7,53.0
[ROGUE] accept 2382 Wrenix of Ratchet | Zando'zan @ 1454:42.7,53.0
[ROGUE] turnin 2382 Wrenix of Ratchet | Wrenix the Wretched @ 1413:63.1,36.3
[ROGUE] accept 2381 Plundering the Plunderers | Wrenix the Wretched @ 1413:63.1,36.3
[ROGUE] turnin 2381 Plundering the Plunderers | Wrenix the Wretched @ 1413:63.1,36.3
[TROLL,MAGE] note Class quests: Report to Anastasia (level 15)
[TROLL,MAGE] accept 1959 Report to Anastasia | Uthel'nay @ 1454:39.2,86.3
[TROLL,MAGE] turnin 1959 Report to Anastasia | Anastasia Hartwell @ 1458:85.1,10.0
[TROLL,MAGE] accept 1960 Investigate the Alchemist Shop | Anastasia Hartwell @ 1458:85.1,10.0
[TROLL,MAGE] do 1960 Investigate the Alchemist Shop | Obtain a Cantation of Manifestation and a Chest of Containment… @ 1458:85.7,10.1
[TROLL,MAGE] turnin 1960 Investigate the Alchemist Shop | Anastasia Hartwell @ 1458:85.1,10.0
[TROLL,MAGE] accept 1961 Gathering Materials | Anastasia Hartwell @ 1458:85.1,10.0
[TROLL,MAGE] do 1961 Gathering Materials | Bring 10 Linen Cloth and 6 Dalaran Mana Gems to Josef Gregorian. @ 1458:64.9,9.0
[TROLL,MAGE] turnin 1961 Gathering Materials | Josef Gregorian @ 1458:70.8,30.7
[TROLL,MAGE] accept 1962 Spellfire Robes | Josef Gregorian @ 1458:70.8,30.7
[TROLL,MAGE] turnin 1962 Spellfire Robes | Josef Gregorian @ 1458:70.8,30.7
note Next: the Horde 14-60 guide
]==] },
    { name = "Tauren 1-14 (Camp Narache)", text = [==[
accept 747 The Hunt Begins | Grull Hawkwind @ 1412:44.5,77.5
accept 752 A Humble Task | Chief Hawkwind @ 1412:43.9,76.7
turnin 752 A Humble Task | Greatmother Hawkwind @ 1412:48.8,80.9
accept 753 A Humble Task | Greatmother Hawkwind @ 1412:48.8,80.9
do 753 A Humble Task | Take a Water Pitcher from the water well. @ 1412:48.9,81.1
do 747 The Hunt Begins | Grull Hawkwind in Camp Narache wants you to bring him 7 Plainstrider… @ 1412:47.2,81.5
turnin 747 The Hunt Begins | Grull Hawkwind @ 1412:44.5,77.5
accept 750 The Hunt Continues | Grull Hawkwind @ 1412:44.5,77.5
[WARRIOR] accept 3091 Simple Note | Grull Hawkwind @ 1412:44.5,77.5
[HUNTER] accept 3092 Etched Note | Grull Hawkwind @ 1412:44.5,77.5
[SHAMAN] accept 3093 Rune-Inscribed Note | Grull Hawkwind @ 1412:44.5,77.5
[DRUID] accept 3094 Verdant Note | Grull Hawkwind @ 1412:44.5,77.5
accept 3376 Break Sharptusk! | Brave Windfeather @ 1412:44.2,77.0
turnin 753 A Humble Task | Chief Hawkwind @ 1412:43.9,76.7
accept 755 Rites of the Earthmother | Chief Hawkwind @ 1412:43.9,76.7
[WARRIOR] turnin 3091 Simple Note | Harutt Thunderhorn @ 1412:43.8,76.7
[HUNTER] turnin 3092 Etched Note | Lanka Farshot @ 1412:44.0,76.3
[SHAMAN] turnin 3093 Rune-Inscribed Note | Meela Dawnstrider @ 1412:44.6,76.6
[DRUID] turnin 3094 Verdant Note | Gart Mistrunner @ 1412:44.6,76.5
accept 1656 A Task Unfinished | Antur Fallow @ 1412:39.2,81.2
turnin 755 Rites of the Earthmother | Seer Graytongue @ 1412:42.5,90.1
accept 757 Rite of Strength | Seer Graytongue @ 1412:42.5,90.1
accept 95805 Grace of An'she and Mu'sha | Seer Graytongue @ 1412:42.5,90.1
do 750 The Hunt Continues | Grull Hawkwind in Camp Narache wants you to bring him 10 Mountain… @ 1412:48.0,88.4
turnin 95805 Grace of An'she and Mu'sha | Ritual Fire @ 1412:56.6,88.7
turnin 750 The Hunt Continues | Grull Hawkwind @ 1412:44.5,77.5
accept 780 The Battleboars | Grull Hawkwind @ 1412:44.5,77.5
[SHAMAN] accept 1519 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
turnin 1656 A Task Unfinished | Innkeeper Kauth @ 1412:45.9,64.2
accept 745 Sharing the Land | Baine Bloodhoof @ 1412:46.7,63.4
accept 748 Poison Water | Mull Thunderhorn @ 1412:47.5,63.6
accept 99108 Sparring Match | Krang Stonehoof @ 1412:48.4,63.7
do 99108 Sparring Match | Defeat 3 other players in duels or Novice Warriors for Tang Stonehoof. @ 1412:48.9,63.6
turnin 99108 Sparring Match | Krang Stonehoof @ 1412:48.4,63.7
accept 761 Swoop Hunting | Harken Windtotem @ 1412:47.7,62.7
do 748 Poison Water | Bring 6 Prairie Wolf Paws and 4 Plainstrider Talons to Mull… @ 1412:52.0,61.3
turnin 748 Poison Water | Mull Thunderhorn @ 1412:47.5,63.6
accept 99079 Longwalker Malah | Brave Wildrunner @ 1412:46.7,63.8
accept 743 Dangers of the Windfury | Ruul Eagletalon @ 1412:46.5,64.9
accept 766 Mazzranache | Maur Raincaller @ 1412:46.2,60.8
accept 99411 Kyle's Gone Missing! | Ahab Wheathoof @ 1412:47.3,57.6
do 766 Mazzranache | Bring a Prairie Wolf Heart, Flatland Cougar Femur, Plainstrider Scale… @ 1412:45.9,54.0
turnin 766 Mazzranache | Maur Raincaller @ 1412:46.2,60.8
do 99411 Kyle's Gone Missing! | Ahab Wheathoof at Bloodhoof Village in Mulgore wants you to feed his… @ 1412:46.3,62.3
turnin 99411 Kyle's Gone Missing! | Ahab Wheathoof @ 1412:47.3,57.6
accept 749 The Ravaged Caravan | Morin Cloudstalker @ 1412:54.8,64.3
turnin 99079 Longwalker Malah | Malah Longwind @ 1412:57.6,63.2
accept 99081 Grim Tidings | Malah Longwind @ 1412:57.6,63.2
turnin 99081 Grim Tidings | Brave Wildrunner @ 1412:46.7,63.8
accept 99101 Our Ancient Enemy | Brave Wildrunner @ 1412:46.7,63.8
turnin 99101 Our Ancient Enemy | Baine Bloodhoof @ 1412:46.7,63.4
accept 99080 Drive Them Out | Baine Bloodhoof @ 1412:46.7,63.4
turnin 99080 Drive Them Out | Baine Bloodhoof @ 1412:46.7,63.4
accept 99082 The High Chieftain | Baine Bloodhoof @ 1412:46.7,63.4
turnin 749 The Ravaged Caravan | Sealed Supply Crate @ 1412:51.9,53.4
accept 751 The Ravaged Caravan | Sealed Supply Crate @ 1412:51.9,53.4
do 761 Swoop Hunting | Bring 8 Trophy Swoop Quills to Harken Windtotem in Bloodhoof Village. @ 1412:47.6,50.0
turnin 761 Swoop Hunting | Harken Windtotem @ 1412:47.7,62.7
turnin 751 The Ravaged Caravan | Morin Cloudstalker @ 1412:54.8,64.3
accept 764 The Venture Co. | Morin Cloudstalker @ 1412:54.8,64.3
do 743 Dangers of the Windfury | Bring 8 Windfury Talons to Ruul Eagletalon in Bloodhoof Village. @ 1412:61.1,71.0
[SHAMAN] do 1519 Call of Earth | Bring 2 applications of Ritual Salve to Seer Ravenfeather in Camp… @ 1412:58.4,76.7
do 757 Rite of Strength | Kill Bristlebacks in Brambleblade Ravine and bring 12 Bristleback… @ 1412:58.4,78.9
do 3376 Break Sharptusk! | Bring the head of Chief Sharptusk Thornmantle to Brave Windfeather in… @ 1412:61.0,78.0
do 780 The Battleboars | Grull Hawkwind in Camp Narache wants you to kill Battleboars and… @ 1412:54.2,81.6
turnin 780 The Battleboars | Grull Hawkwind @ 1412:44.5,77.5
turnin 3376 Break Sharptusk! | Brave Windfeather @ 1412:44.2,77.0
turnin 757 Rite of Strength | Chief Hawkwind @ 1412:43.9,76.7
accept 763 Rites of the Earthmother | Chief Hawkwind @ 1412:43.9,76.7
[SHAMAN] turnin 1519 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
turnin 743 Dangers of the Windfury | Ruul Eagletalon @ 1412:46.5,64.9
turnin 763 Rites of the Earthmother | Baine Bloodhoof @ 1412:46.7,63.4
accept 767 Rite of Vision | Baine Bloodhoof @ 1412:46.7,63.4
turnin 767 Rite of Vision | Zarlman Two-Moons @ 1412:46.9,61.2
accept 96130 Chakuyak | Yaw Sharpmane @ 1412:46.9,59.6
accept 765 Supervisor Fizsprocket | Morin Cloudstalker @ 1412:54.8,64.3
accept 833 A Sacred Burial | Lorekeeper Raintotem @ 1412:57.0,34.5
do 833 A Sacred Burial | Lorekeeper Raintotem wants you to kill 8 Bristleback Interlopers at… @ 1412:58.0,30.9
turnin 833 A Sacred Burial | Lorekeeper Raintotem @ 1412:57.0,34.5
do 764 The Venture Co. | Kill 14 Venture Co. Workers and 6 Venture Co. Supervisors for Morin… @ 1412:59.3,47.1
do 765 Supervisor Fizsprocket | Kill Supervisor Fizsprocket and return his clipboard to Morin… @ 1412:61.2,49.3
turnin 764 The Venture Co. | Morin Cloudstalker @ 1412:54.8,64.3
turnin 765 Supervisor Fizsprocket | Morin Cloudstalker @ 1412:54.8,64.3
do 96130 Chakuyak | Defeat Chakuyak and bring back her pelt. @ 1412:39.5,66.2
do 745 Sharing the Land | Kill 10 Palemane Tanners, 8 Palemane Skinners, and 5 Palemane… @ 1412:36.2,65.5
turnin 745 Sharing the Land | Baine Bloodhoof @ 1412:46.7,63.4
turnin 96130 Chakuyak | Yaw Sharpmane @ 1412:46.9,59.6
[ROGUE] note Class quests: The Horn of Xelthos (level 1)
[ROGUE] accept 78261 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78261 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78307 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78307 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78676 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78676 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78699 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78699 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[HUNTER,ROGUE,WARRIOR] note Class quests: A Gently Shaken Gift (level 1)
[HUNTER,ROGUE,WARRIOR] accept 8767 A Gently Shaken Gift | Gently Shaken Gift @ 1455:33.5,65.6
[HUNTER,ROGUE,WARRIOR] turnin 8767 A Gently Shaken Gift | Gently Shaken Gift @ 1455:33.5,65.6
[SHAMAN] note Class quests: Earth Sapta (level 4)
[SHAMAN] accept 1462 Earth Sapta | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] turnin 1462 Earth Sapta | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] note Class quests: Earth Sapta (level 4)
[SHAMAN] accept 1463 Earth Sapta | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] turnin 1463 Earth Sapta | Canaga Earthcaller @ 1411:42.4,69.2
[WARLOCK] note Class quests: Piercing the Veil (level 1)
[WARLOCK] accept 1470 Piercing the Veil | Venya Marthand @ 1420:31.0,66.4
[WARLOCK] do 1470 Piercing the Veil | Bring Venya Marthand 3 Rattlecage Skulls. @ 1420:32.9,61.6
[WARLOCK] turnin 1470 Piercing the Veil | Venya Marthand @ 1420:31.0,66.4
[WARLOCK] note Class quests: Vile Familiars (level 1)
[WARLOCK] accept 1485 Vile Familiars | Ruzan @ 1411:42.6,69.0
[WARLOCK] do 1485 Vile Familiars | Bring 6 Vile Familiar Heads to Ruzan. @ 1411:44.2,55.3
[WARLOCK] turnin 1485 Vile Familiars | Ruzan @ 1411:42.6,69.0
[WARLOCK] accept 1499 Vile Familiars | Ruzan @ 1411:42.6,69.0
[WARLOCK] turnin 1499 Vile Familiars | Zureetha Fargaze @ 1411:42.9,69.2
[SHAMAN] note Class quests: Call of Earth (level 3)
[SHAMAN] accept 92467 Call of Earth | Windshaper Boro @ 2521:42.8,23.4
[SHAMAN] turnin 92467 Call of Earth | Minor Manifestation of Earth @ 2521:49.7,23.8
[SHAMAN] accept 92468 Call of Earth | Minor Manifestation of Earth @ 2521:49.7,23.8
[SHAMAN] turnin 92468 Call of Earth | Windshaper Boro @ 2521:42.8,23.6
[SHAMAN] accept 1517 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] turnin 1517 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] accept 1520 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] turnin 1520 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] accept 1518 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] turnin 1518 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] accept 1521 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] turnin 1521 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
note Travel to Thunder Bluff
learnflight 22 Learn the flight point: Thunder Bluff, Mulgore @ 1456:46.7,49.9
turnin 99082 The High Chieftain | Cairne Bloodhoof @ 1456:60.3,51.7
accept 97485 Traditions of the Bluff | Eylah Sunhorn @ 1456:38.0,55.9
accept 744 Preparation for Ceremony | Eyahn Eagletalon @ 1456:37.8,59.6
do 97485 Traditions of the Bluff | Purchase a Bundle of Herbs from Nida the herbalist, a Bundle of Cedar… @ 1456:53.0,87.8
turnin 97485 Traditions of the Bluff | Eylah Sunhorn @ 1456:38.0,55.9
do 744 Preparation for Ceremony | Collect 6 Azure Feathers and 6 Bronze Feathers, and bring them to… @ 1456:13.2,23.2
[SHAMAN] accept 1523 Call of Fire | Beram Skychaser @ 1456:22.0,18.8
turnin 744 Preparation for Ceremony | Eyahn Eagletalon @ 1456:37.8,59.6
[DRUID] accept 5928 Heeding the Call | Innkeeper Pala @ 1456:45.8,64.7
accept 886 The Barrens Oases | Arch Druid Hamuul Runetotem @ 1456:78.6,28.6
[DRUID] turnin 5928 Heeding the Call | Turak Runetotem @ 1456:76.5,27.2
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 2983 Call of Fire | Swart @ 1411:54.4,42.6
[SHAMAN] turnin 2983 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 2984 Call of Fire | Narm Skychaser @ 1412:47.4,62.5
[SHAMAN] turnin 2984 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] note Class quests: Fire Sapta (level 10)
[SHAMAN] accept 1464 Fire Sapta | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] turnin 1464 Fire Sapta | Telf Joolam @ 1411:38.5,59.0
[WARLOCK] note Class quests: Halgar's Summons (level 10)
[WARLOCK] accept 1478 Halgar's Summons | Ageron Kargal @ 1420:61.6,52.7
[WARLOCK] turnin 1478 Halgar's Summons | Carendin Halgar @ 1458:85.1,26.0
[WARRIOR] note Class quests: Veteran Uzzek (level 10)
[WARRIOR] accept 1505 Veteran Uzzek | Krang Stonehoof @ 1412:48.4,63.7
[WARRIOR] turnin 1505 Veteran Uzzek | Uzzek @ 1413:61.4,21.1
[WARRIOR] accept 1498 Path of Defense | Uzzek @ 1413:61.4,21.1
[WARRIOR] do 1498 Path of Defense | Bring 5 Singed Scales to Uzzek at Far Watch Post in the Barrens. @ 1411:40.2,28.1
[WARRIOR] turnin 1498 Path of Defense | Uzzek @ 1413:61.4,21.1
[WARRIOR] accept 1502 Thun'grim Firegaze | Uzzek @ 1413:61.4,21.1
[WARRIOR] turnin 1502 Thun'grim Firegaze | Thun'grim Firegaze @ 1413:57.2,30.3
[WARRIOR] accept 1503 Forged Steel | Thun'grim Firegaze @ 1413:57.2,30.3
[WARRIOR] do 1503 Forged Steel | Bring the Forged Steel Bars to Thun'grim Firegaze in the Barrens. @ 1413:55.0,26.6
[WARRIOR] turnin 1503 Forged Steel | Thun'grim Firegaze @ 1413:57.2,30.3
[WARLOCK] note Class quests: Gan'rul's Summons (level 10)
[WARLOCK] accept 1506 Gan'rul's Summons | Ophek @ 1411:54.4,41.3
[WARLOCK] turnin 1506 Gan'rul's Summons | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] accept 1501 Creature of the Void | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] do 1501 Creature of the Void | Retrieve the Tablet of Verga for Gan'rul Bloodeye in Orgrimmar. @ 1411:51.6,9.8
[WARLOCK] turnin 1501 Creature of the Void | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] accept 1504 The Binding | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] turnin 1504 The Binding | Gan'rul Bloodeye @ 1454:48.2,45.3
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 1522 Call of Fire | Searn Firewarder @ 1454:38.0,37.7
[SHAMAN] turnin 1522 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[WARRIOR] note Class quests: Speak with Dillinger (level 10)
[WARRIOR] accept 1818 Speak with Dillinger | Austil de Mon @ 1420:61.9,52.5
[WARRIOR] turnin 1818 Speak with Dillinger | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] accept 1819 Ulag the Cleaver | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] turnin 1819 Ulag the Cleaver | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] accept 1820 Speak with Coleman | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] turnin 1820 Speak with Coleman | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] accept 1821 Agamand Heirlooms | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] do 1821 Agamand Heirlooms | Bring Coleman Farthing the Agamand Family Axe, the Agamand Family… @ 1420:52.7,27.0
[WARRIOR] turnin 1821 Agamand Heirlooms | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] accept 1822 Heirloom Weapon | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] turnin 1822 Heirloom Weapon | Coleman Farthing @ 1420:61.7,52.3
[DRUID] note Class quests: Great Bear Spirit (level 10)
[DRUID] accept 5930 Great Bear Spirit | Dendrite Starblaze @ 1450:56.2,30.6
[DRUID] turnin 5930 Great Bear Spirit | Dendrite Starblaze @ 1450:56.2,30.6
[DRUID] accept 5932 Back to Thunder Bluff | Dendrite Starblaze @ 1450:56.2,30.6
[DRUID] turnin 5932 Back to Thunder Bluff | Turak Runetotem @ 1456:76.5,27.2
[DRUID] accept 6002 Body and Heart | Turak Runetotem @ 1456:76.5,27.2
[DRUID] turnin 6002 Body and Heart | Turak Runetotem @ 1456:76.5,27.2
[MAGE] note Class quests: Speak with Un'thuwa (level 10)
[MAGE] accept 1883 Speak with Un'thuwa | Uthel'nay @ 1454:39.2,86.3
[MAGE] turnin 1883 Speak with Un'thuwa | Un'Thuwa @ 1411:56.3,75.1
[HUNTER] note Class quests: Taming the Beast (level 10)
[HUNTER] accept 6061 Taming the Beast | Yaw Sharpmane @ 1412:46.9,59.6
[HUNTER] turnin 6061 Taming the Beast | Yaw Sharpmane @ 1412:46.9,59.6
[HUNTER] accept 6087 Taming the Beast | Yaw Sharpmane @ 1412:46.9,59.6
[HUNTER] turnin 6087 Taming the Beast | Yaw Sharpmane @ 1412:46.9,59.6
[HUNTER] accept 6088 Taming the Beast | Yaw Sharpmane @ 1412:46.9,59.6
[HUNTER] turnin 6088 Taming the Beast | Yaw Sharpmane @ 1412:46.9,59.6
[HUNTER] accept 6089 Training the Beast | Yaw Sharpmane @ 1412:46.9,59.6
[HUNTER] turnin 6089 Training the Beast | Holt Thunderhorn @ 1456:57.3,89.8
[HUNTER] note Class quests: The Hunter's Path (level 10)
[HUNTER] accept 6066 The Hunter's Path | Lanka Farshot @ 1412:44.0,76.3
[HUNTER] turnin 6066 The Hunter's Path | Yaw Sharpmane @ 1412:46.9,59.6
[HUNTER] note Class quests: The Hunter's Path (level 10)
[HUNTER] accept 6067 The Hunter's Path | Thotar @ 1411:51.9,43.5
[HUNTER] turnin 6067 The Hunter's Path | Yaw Sharpmane @ 1412:46.9,59.6
note Travel to The Barrens
learnflight 25 Learn the flight point: Crossroads, The Barrens @ 1413:51.5,30.4
learnflight 77 Learn the flight point: Camp Taurajo, The Barrens @ 1413:44.5,59.1
learnflight 80 Learn the flight point: Ratchet, The Barrens @ 1413:63.1,37.1
[SHAMAN] turnin 1523 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
accept 6361 A Bundle of Hides | Jahan Hawkwing @ 1413:51.2,29.1
accept 1492 Wharfmaster Dizzywig | Apothecary Helbrim @ 1413:51.4,30.1
turnin 6361 A Bundle of Hides | Devrak @ 1413:51.5,30.3
accept 6362 Ride to Thunder Bluff | Devrak @ 1413:51.5,30.3
accept 871 Disrupt the Attacks | Thork @ 1413:51.5,30.9
accept 844 Plainstrider Menace | Sergra Darkthorn @ 1413:52.2,31.0
turnin 886 The Barrens Oases | Tonga Runetotem @ 1413:52.3,31.9
do 844 Plainstrider Menace | Collect 7 Plainstrider Beaks and return them to Sergra Darkthorn in… @ 1413:52.6,27.0
turnin 844 Plainstrider Menace | Sergra Darkthorn @ 1413:52.2,31.0
accept 887 Southsea Freebooters | Gazlowe @ 1413:62.7,36.2
accept 894 Samophlange | Sputtervalve @ 1413:63.0,37.2
turnin 1492 Wharfmaster Dizzywig | Wharfmaster Dizzywig @ 1413:63.4,38.5
do 887 Southsea Freebooters | Kill 12 Southsea Brigands and 6 Southsea Cannoneers for Gazlowe in… @ 1413:63.8,46.9
turnin 887 Southsea Freebooters | Gazlowe @ 1413:62.7,36.2
accept 890 The Missing Shipment | Gazlowe @ 1413:62.7,36.2
turnin 890 The Missing Shipment | Wharfmaster Dizzywig @ 1413:63.4,38.5
accept 892 The Missing Shipment | Wharfmaster Dizzywig @ 1413:63.4,38.5
turnin 892 The Missing Shipment | Gazlowe @ 1413:62.7,36.2
do 871 Disrupt the Attacks | Of the Razormane tribe, kill 8 Water Seekers, 8 Thornweavers and 3… @ 1413:55.1,25.6
turnin 871 Disrupt the Attacks | Thork @ 1413:51.5,30.9
accept 5041 Supplies for the Crossroads | Thork @ 1413:51.5,30.9
turnin 894 Samophlange | Control Console @ 1413:52.4,11.7
accept 900 Samophlange | Control Console @ 1413:52.4,11.7
do 900 Samophlange | Close off the Fuel Control Valve, the Regulator Valve and the Main… @ 1413:52.3,11.4
turnin 900 Samophlange | Control Console @ 1413:52.4,11.7
accept 901 Samophlange | Control Console @ 1413:52.4,11.7
do 901 Samophlange | Get the Console Key from Tinkerer Sniggles to use on the control… @ 1413:52.8,10.4
turnin 901 Samophlange | Control Console @ 1413:52.4,11.7
accept 848 Fungal Spores | Apothecary Helbrim @ 1413:51.4,30.1
accept 872 The Disruption Ends | Thork @ 1413:51.5,30.9
accept 97253 Parts and Pieces | Wrenix the Wretched @ 1413:63.1,36.3
do 97253 Parts and Pieces | Collect 5 Handfuls of Complicated Parts from the upper pirate camp… @ 1413:62.0,45.9
turnin 97253 Parts and Pieces | Wrenix the Wretched @ 1413:63.1,36.3
do 5041 Supplies for the Crossroads | Find and return Crossroads' Supply Crates to Thork in the Barrens. @ 1413:59.4,24.9
do 872 The Disruption Ends | Kill 8 Razormane Geomancers, 8 Razormane Defenders, and Kreenig… @ 1413:58.9,25.0
turnin 5041 Supplies for the Crossroads | Thork @ 1413:51.5,30.9
turnin 872 The Disruption Ends | Thork @ 1413:51.5,30.9
accept 867 Harpy Raiders | Darsok Swiftdagger @ 1413:51.6,30.9
accept 850 Kolkar Leaders | Regthar Deathgate @ 1413:45.3,28.4
do 850 Kolkar Leaders | Bring Barak's Head to Regthar Deathgate, west of the Crossroads. @ 1413:42.8,23.5
turnin 850 Kolkar Leaders | Regthar Deathgate @ 1413:45.3,28.4
accept 902 Samophlange | Control Console @ 1413:52.4,11.7
accept 888 Stolen Booty | Gazlowe @ 1413:62.7,36.2
turnin 902 Samophlange | Sputtervalve @ 1413:63.0,37.2
accept 3921 Wenikee Boltbucket | Sputtervalve @ 1413:63.0,37.2
accept 895 WANTED: Baron Longshore | WANTED @ 1413:62.6,37.5
do 895 WANTED: Baron Longshore | Bring the head of Baron Longshore to Gazlowe in Ratchet. @ 1413:63.6,49.1
do 888 Stolen Booty | Retrieve the Shipment of Boots and Telescopic Lens for Gazlowe in… @ 1413:62.6,49.6
turnin 888 Stolen Booty | Gazlowe @ 1413:62.7,36.2
turnin 895 WANTED: Baron Longshore | Gazlowe @ 1413:62.7,36.2
turnin 3921 Wenikee Boltbucket | Wenikee Boltbucket @ 1413:49.0,11.2
accept 3922 Nugget Slugs | Wenikee Boltbucket @ 1413:49.0,11.2
do 3922 Nugget Slugs | Bring 15 Nugget Slugs to Wenikee Boltbucket in the Barrens. @ 1413:56.3,8.6
turnin 3922 Nugget Slugs | Wenikee Boltbucket @ 1413:49.0,11.2
do 867 Harpy Raiders | Collect 8 Witchwing talons. @ 1413:39.8,15.6
turnin 867 Harpy Raiders | Darsok Swiftdagger @ 1413:51.6,30.9
accept 875 Harpy Lieutenants | Darsok Swiftdagger @ 1413:51.6,30.9
do 848 Fungal Spores | Bring 4 Fungal Spores to Apothecary Helbrim at the Crossroads. @ 1413:47.4,37.5
turnin 848 Fungal Spores | Apothecary Helbrim @ 1413:51.4,30.1
accept 853 Apothecary Zamah | Apothecary Helbrim @ 1413:51.4,30.1
accept 854 Journey to the Crossroads | Kirge Sternhorn @ 1413:44.9,58.6
turnin 854 Journey to the Crossroads | Thork @ 1413:51.5,30.9
do 875 Harpy Lieutenants | Collect 6 Harpy Lieutenant Rings from Witchwing Slayers and return… @ 1413:38.9,14.3
turnin 875 Harpy Lieutenants | Darsok Swiftdagger @ 1413:51.6,30.9
note Travel to Thunder Bluff
turnin 6362 Ride to Thunder Bluff | Ahanu @ 1456:45.8,55.8
accept 6363 Tal the Wind Rider Master | Ahanu @ 1456:45.8,55.8
turnin 6363 Tal the Wind Rider Master | Tal @ 1456:47.0,49.8
turnin 853 Apothecary Zamah | Apothecary Zamah @ 1456:22.8,20.9
level 14 | Run Ragefire Chasm (Orgrimmar) with a group, or kill monsters in this zone, until level 14
note Next: the Horde 14-60 guide
]==] },
    { name = "Undead 1-14 (Deathknell)", text = [==[
accept 8 A Rogue's Deal | Calvin Montague @ 1420:38.2,56.8
[WARLOCK] accept 1470 Piercing the Veil | Venya Marthand @ 1420:31.0,66.4
accept 363 Rude Awakening | Undertaker Mordo @ 1420:30.2,71.7
turnin 363 Rude Awakening | Shadow Priest Sarvis @ 1420:30.8,66.2
accept 364 The Mindless Ones | Shadow Priest Sarvis @ 1420:30.8,66.2
do 364 The Mindless Ones | Shadow Priest Sarvis wants you to kill 8 Mindless Zombies and 8… @ 1420:32.9,63.5
accept 376 The Damned | Novice Elreth @ 1420:30.9,66.0
turnin 364 The Mindless Ones | Shadow Priest Sarvis @ 1420:30.8,66.2
[WARRIOR] accept 3095 Simple Scroll | Shadow Priest Sarvis @ 1420:30.8,66.2
[ROGUE] accept 3096 Encrypted Scroll | Shadow Priest Sarvis @ 1420:30.8,66.2
[PRIEST] accept 3097 Hallowed Scroll | Shadow Priest Sarvis @ 1420:30.8,66.2
[MAGE] accept 3098 Glyphic Scroll | Shadow Priest Sarvis @ 1420:30.8,66.2
[WARLOCK] accept 3099 Tainted Scroll | Shadow Priest Sarvis @ 1420:30.8,66.2
accept 3901 Rattling the Rattlecages | Shadow Priest Sarvis @ 1420:30.8,66.2
[PALADIN] accept 98601 A Difficult Path | Shadow Priest Sarvis @ 1420:30.8,66.2
[MAGE] turnin 3098 Glyphic Scroll | Isabella @ 1420:30.9,66.1
[PRIEST] turnin 3097 Hallowed Scroll | Dark Cleric Duesten @ 1420:31.1,66.0
[PALADIN] turnin 98601 A Difficult Path | Aramis Hammerhand @ 1420:31.0,66.2
[PALADIN] accept 90902 Rediscovering the Light | Aramis Hammerhand @ 1420:31.0,66.2
[WARLOCK] turnin 3099 Tainted Scroll | Maximillion @ 1420:30.9,66.3
[ROGUE] turnin 3096 Encrypted Scroll | David Trias @ 1420:32.5,65.7
[WARRIOR] turnin 3095 Simple Scroll | Dannal Stern @ 1420:32.7,65.6
[PALADIN] do 90902 Rediscovering the Light | Heal 5 Injured Deathguard with your Holy Light ability. @ 1420:31.6,64.4
[PALADIN] turnin 90902 Rediscovering the Light | Aramis Hammerhand @ 1420:31.0,66.2
[WARLOCK] do 1470 Piercing the Veil | Bring Venya Marthand 3 Rattlecage Skulls. @ 1420:32.9,61.6
do 3901 Rattling the Rattlecages | Kill 12 Rattlecage Skeletons, and then return to Shadow Priest Sarvis… @ 1420:32.9,61.6
do 376 The Damned | Novice Elreth requires 6 Scavenger Paws and 6 Duskbat Wings. @ 1420:33.9,61.7
turnin 376 The Damned | Novice Elreth @ 1420:30.9,66.0
accept 6395 Marla's Last Wish | Novice Elreth @ 1420:30.9,66.0
turnin 3901 Rattling the Rattlecages | Shadow Priest Sarvis @ 1420:30.8,66.2
[WARLOCK] turnin 1470 Piercing the Veil | Venya Marthand @ 1420:31.0,66.4
accept 98389 A Light in the Darkness | Aramis Hammerhand @ 1420:31.0,66.2
accept 3902 Scavenging Deathknell | Deathguard Saltain @ 1420:31.6,65.6
accept 380 Night Web's Hollow | Executor Arren @ 1420:32.1,66.0
do 6395 Marla's Last Wish | Bring Samuel Fipps' Remains to Marla's Grave, then return to Novice… @ 1420:31.2,65.1
turnin 6395 Marla's Last Wish | Novice Elreth @ 1420:30.9,66.0
[PALADIN] accept 91208 Coming to Terms | Aramis Hammerhand @ 1420:31.0,66.2
[PALADIN] accept 91209 Continue Your Training | Aramis Hammerhand @ 1420:31.0,66.2
do 3902 Scavenging Deathknell | Search Deathknell and the vicinity for 6 pieces of Scavenged Goods… @ 1420:32.9,64.6
turnin 3902 Scavenging Deathknell | Deathguard Saltain @ 1420:31.6,65.6
[PALADIN] do 91208 Coming to Terms | Find the Frightened Paladin in Deathknell. @ 1420:27.7,63.8
[PALADIN] turnin 91208 Coming to Terms | Aramis Hammerhand @ 1420:31.0,66.2
accept 365 Fields of Grief | Deathguard Simmer @ 1420:40.9,54.2
do 365 Fields of Grief | Steal 10 pumpkins from the farm to the west, just north of Deathknell… @ 1420:35.9,50.5
accept 99144 Seeking Refuge | Bareth Dawnstone @ 1420:35.9,47.9
do 99144 Seeking Refuge | Help Bareth Dawnstone escape Crusader's Outpost, and report his… @ 1420:39.0,48.8
accept 5481 Gordo's Task | Gordo @ 1420:43.1,54.7
do 5481 Gordo's Task | Collect 3 Gloom Weed and deliver them to Junior Apothecary Holland in… @ 1420:48.7,54.9
accept 96607 The Great Outdoors | Eleanor Shackleton @ 1420:57.2,55.4
do 96607 The Great Outdoors | Sit near Eleanor's Basic Campfire and wait until you receive the… @ 1420:57.2,55.5
turnin 96607 The Great Outdoors | Eleanor Shackleton @ 1420:57.2,55.6
accept 96658 Camping 101: Cooking | Eleanor Shackleton @ 1420:57.2,55.6
turnin 365 Fields of Grief | Apothecary Johaan @ 1420:59.5,52.4
accept 407 Fields of Grief | Apothecary Johaan @ 1420:59.5,52.4
turnin 99144 Seeking Refuge | Shari Stilwell @ 1420:60.2,52.4
[PALADIN] do 91209 Continue Your Training | Follow the road east out of Deathknell to find the town of Brill… @ 1420:60.2,52.4
[PALADIN] turnin 91209 Continue Your Training | Shari Stilwell @ 1420:60.2,52.4
accept 99134 Discipline | Executor Zygand @ 1420:60.6,51.8
accept 398 WANTED: Maggot Eye | Wanted! @ 1420:60.7,51.5
accept 358 Graverobbers | Magistrate Sevren @ 1420:61.3,50.8
turnin 407 Fields of Grief | Captured Scarlet Zealot @ 1420:62.0,51.3
do 96658 Camping 101: Cooking | Speak with William Pickman in Brill to learn to become a cook. @ 1420:61.8,51.4
turnin 96658 Camping 101: Cooking | William Pickman @ 1420:61.8,51.4
turnin 8 A Rogue's Deal | Innkeeper Renee @ 1420:61.7,52.0
accept 86784 Sticks and Bones | Deathguard Bartholomew @ 1420:58.5,51.4
accept 404 A Putrid Task | Deathguard Dillinger @ 1420:58.2,51.5
turnin 5481 Gordo's Task | Junior Apothecary Holland @ 1420:57.4,48.9
accept 5482 Doom Weed | Junior Apothecary Holland @ 1420:57.4,48.9
do 86784 Sticks and Bones | Collect 6 Dry Branches and bring them to Eleanor Shackleton. @ 1420:56.1,53.4
turnin 86784 Sticks and Bones | Eleanor Shackleton @ 1420:57.2,55.4
do 404 A Putrid Task | Bring 7 Putrid Claws to Deathguard Dillinger in Brill. @ 1420:53.0,53.5
do 99134 Discipline | Punish 5 Deathguards for Executor Zygand. @ 1420:52.6,54.4
turnin 404 A Putrid Task | Deathguard Dillinger @ 1420:58.2,51.5
accept 426 The Mills Overrun | Deathguard Dillinger @ 1420:58.2,51.5
accept 95314 That Shadowvale Green Elixir | Carolai Anise @ 1420:59.4,52.2
turnin 99134 Discipline | Executor Zygand @ 1420:60.6,51.8
accept 354 Deaths in the Family | Coleman Farthing @ 1420:61.7,52.3
accept 362 The Haunted Mills | Coleman Farthing @ 1420:61.7,52.3
accept 375 The Chill of Death | Gretchen Dedmar @ 1420:61.9,52.7
do 375 The Chill of Death | Bring five Duskbat Pelts and some Coarse Thread to Gretchen Dedmar in… @ 1420:63.7,49.2
turnin 375 The Chill of Death | Gretchen Dedmar @ 1420:61.9,52.7
accept 97558 Hides for the Forsaken | Shelene Rhobart @ 1420:65.4,60.1
accept 356 Rear Guard Patrol | Deathguard Linnea @ 1420:65.5,60.2
do 356 Rear Guard Patrol | Kill 8 Bleeding Horrors and 8 Wandering Spirits, then report back to… @ 1420:76.5,60.7
turnin 356 Rear Guard Patrol | Deathguard Linnea @ 1420:65.5,60.2
[PALADIN] accept 91282 A Second Home | Shari Stilwell @ 1420:60.2,52.6
do 97558 Hides for the Forsaken | Bring Shelene Rhobart 8 Duskbat Wing Membranes, 6 Darkhound Hides and… @ 1420:62.4,47.0
turnin 97558 Hides for the Forsaken | Shelene Rhobart @ 1420:65.4,60.1
[PRIEST] accept 5651 In Favor of Darkness | Dark Cleric Duesten @ 1420:31.1,66.0
do 380 Night Web's Hollow | Executor Arren wants you to kill 10 Young Night Web Spiders and 8… @ 1420:27.1,59.2
do 98389 A Light in the Darkness | Free 6 Webbed Victims in Night's Web Hollow for Aramis Hammerhand in… @ 1420:24.6,59.4
turnin 98389 A Light in the Darkness | Aramis Hammerhand @ 1420:31.0,66.2
turnin 380 Night Web's Hollow | Executor Arren @ 1420:32.1,66.0
accept 381 The Scarlet Crusade | Executor Arren @ 1420:32.1,66.0
do 381 The Scarlet Crusade | Bring Executor Arren 12 Scarlet Armbands from Scarlet Converts and… @ 1420:37.4,67.8
turnin 381 The Scarlet Crusade | Executor Arren @ 1420:32.1,66.0
accept 382 The Red Messenger | Executor Arren @ 1420:32.1,66.0
do 382 The Red Messenger | Kill Meven Korgal, the messenger, at the Crusader camp, then return… @ 1420:36.6,68.5
turnin 382 The Red Messenger | Executor Arren @ 1420:32.1,66.0
accept 383 Vital Intelligence | Executor Arren @ 1420:32.1,66.0
accept 96656 The Adventurer | Executor Arren @ 1420:32.1,66.0
[PALADIN] turnin 91282 A Second Home | Breton Samuels @ 1420:21.8,45.2
[PALADIN] accept 91285 Murlocs at the Gates | Breton Samuels @ 1420:21.8,45.2
[PALADIN] do 91285 Murlocs at the Gates | Slay 8 Vile Fin Attackers and 8 Vile Fin Seers and report back to… @ 1420:16.0,55.0
[PALADIN] turnin 91285 Murlocs at the Gates | Breton Samuels @ 1420:21.8,45.2
[PALADIN] accept 91294 Touring the Grounds | Breton Samuels @ 1420:21.8,45.2
[PALADIN] do 91294 Touring the Grounds | Speak to the residents of Bandarion Keep. @ 1420:22.7,44.7
[PALADIN] turnin 91294 Touring the Grounds | Danitha Morr @ 1420:22.1,44.7
[PALADIN] accept 91317 The Tarnished | Danitha Morr @ 1420:22.1,44.7
[PALADIN] accept 91316 Making Repairs | Jorin Croge @ 1420:22.7,44.7
turnin 96656 The Adventurer | Eleanor Shackleton @ 1420:57.2,55.4
accept 445 Delivery to Silverpine Forest | Apothecary Johaan @ 1420:59.5,52.4
turnin 383 Vital Intelligence | Executor Zygand @ 1420:60.6,51.8
accept 427 At War With The Scarlet Crusade | Executor Zygand @ 1420:60.6,51.8
[PRIEST] turnin 5651 In Favor of Darkness | Dark Cleric Beryl @ 1420:61.6,52.2
[PRIEST] accept 5650 Garments of Darkness | Dark Cleric Beryl @ 1420:61.6,52.2
[PRIEST] do 5650 Garments of Darkness | Find Deathguard Kel and heal his wounds using Lesser Heal (Rank 2)… @ 1420:59.2,46.5
[PRIEST] turnin 5650 Garments of Darkness | Dark Cleric Beryl @ 1420:61.6,52.2
do 5482 Doom Weed | Collect 10 Doom Weed and deliver them back to Junior Apothecary… @ 1420:57.1,39.8
do 358 Graverobbers | Kill Rot Hide Graverobbers and Rot Hide Mongrels. @ 1420:57.6,39.4
turnin 5482 Doom Weed | Junior Apothecary Holland @ 1420:57.4,48.9
turnin 358 Graverobbers | Magistrate Sevren @ 1420:61.3,50.8
accept 359 Forsaken Duties | Magistrate Sevren @ 1420:61.3,50.8
accept 405 The Prodigal Lich | Magistrate Sevren @ 1420:61.3,50.8
turnin 359 Forsaken Duties | Deathguard Linnea @ 1420:65.5,60.2
accept 360 Return to the Magistrate | Deathguard Linnea @ 1420:65.5,60.2
turnin 360 Return to the Magistrate | Magistrate Sevren @ 1420:61.3,50.8
do 362 The Haunted Mills | Slay Devlin Agamand, and bring Devlin's Remains to Coleman Farthing… @ 1420:47.2,40.0
do 426 The Mills Overrun | Gather 5 Notched Ribs and 3 Blackened Skulls, then return to… @ 1420:46.1,36.1
do 354 Deaths in the Family | Bring Gregor's Remains, Nissa's Remains and Thurman's Remains to… @ 1420:42.8,32.5
turnin 426 The Mills Overrun | Deathguard Dillinger @ 1420:58.2,51.5
[PRIEST] accept 5663 Touch of Weakness | Dark Cleric Beryl @ 1420:61.6,52.2
turnin 354 Deaths in the Family | Coleman Farthing @ 1420:61.7,52.3
turnin 362 The Haunted Mills | Coleman Farthing @ 1420:61.7,52.3
accept 355 Speak with Sevren | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] accept 1818 Speak with Dillinger | Austil de Mon @ 1420:61.9,52.5
[WARLOCK] accept 1478 Halgar's Summons | Ageron Kargal @ 1420:61.6,52.7
[MAGE] accept 1881 Speak with Anastasia | Cain Firesong @ 1420:62.0,52.5
[ROGUE] accept 1885 Mennet Carkad | Marion Call @ 1420:61.8,52.0
turnin 355 Speak with Sevren | Magistrate Sevren @ 1420:61.3,50.8
accept 408 The Family Crypt | Magistrate Sevren @ 1420:61.3,50.8
accept 96895 The Argent Emissary | Deathguard Terrence @ 1420:61.5,53.5
[WARRIOR] turnin 1818 Speak with Dillinger | Deathguard Dillinger @ 1420:58.2,51.5
turnin 96895 The Argent Emissary | Hadric Harlson @ 1420:65.9,61.1
accept 96897 The Cult of the Damned | Hadric Harlson @ 1420:65.9,61.1
accept 96898 Remnants of War | Hadric Harlson @ 1420:65.9,61.1
do 96897 The Cult of the Damned | Kill 8 Dark Neophytes and 8 Dark Enforcers in Tirisfal Glades. @ 1420:68.2,64.8
do 96898 Remnants of War | Gather 12 Necrotic Crystal Fragments in Tirisfal Glades. @ 1420:68.2,64.8
turnin 96897 The Cult of the Damned | Hadric Harlson @ 1420:65.9,61.1
turnin 96898 Remnants of War | Hadric Harlson @ 1420:65.9,61.1
accept 96899 Bandarion Keep | Hadric Harlson @ 1420:65.9,61.1
turnin 96899 Bandarion Keep | Leonid Barthalomew the Revered @ 1420:22.0,44.8
accept 96896 A Righteous Cause | Leonid Barthalomew the Revered @ 1420:22.0,44.8
turnin 96896 A Righteous Cause | Leonid Barthalomew the Revered @ 1420:22.0,44.8
accept 98545 Leonid's Letter | Leonid Barthalomew the Revered @ 1420:22.0,44.8
accept 99152 As Above, So Below | Hilda the Breaker @ 1420:22.0,47.2
do 427 At War With The Scarlet Crusade | Executor Zygand of Brill wants you to kill 10 Scarlet Warriors. @ 1420:32.1,47.4
turnin 427 At War With The Scarlet Crusade | Executor Zygand @ 1420:60.6,51.8
accept 370 At War With The Scarlet Crusade | Executor Zygand @ 1420:60.6,51.8
accept 374 Proof of Demise | Deathguard Burgess @ 1420:60.9,52.0
do 370 At War With The Scarlet Crusade | Executor Zygand in Brill wants you to kill Captain Perrine, 3 Scarlet… @ 1420:53.7,66.0
do 374 Proof of Demise | Bring 10 Scarlet Insignia Rings to Deathguard Burgess in Brill. @ 1420:50.5,64.7
turnin 370 At War With The Scarlet Crusade | Executor Zygand @ 1420:60.6,51.8
accept 371 At War With The Scarlet Crusade | Executor Zygand @ 1420:60.6,51.8
turnin 374 Proof of Demise | Deathguard Burgess @ 1420:60.9,52.0
do 371 At War With The Scarlet Crusade | Executor Zygand in Brill has commissioned you to slay Captain Vachon… @ 1420:81.6,53.1
turnin 371 At War With The Scarlet Crusade | Executor Zygand @ 1420:60.6,51.8
accept 372 At War With The Scarlet Crusade | Executor Zygand @ 1420:60.6,51.8
do 398 WANTED: Maggot Eye | Kill Maggot Eye and return to Executor Zygand in Brill with his paw… @ 1420:58.7,30.8
do 408 The Family Crypt | Kill 8 Wailing Ancestors and 8 Rotting Ancestors. @ 1420:52.2,27.4
turnin 408 The Family Crypt | Magistrate Sevren @ 1420:61.3,50.8
turnin 398 WANTED: Maggot Eye | Executor Zygand @ 1420:60.6,51.8
[PALADIN] accept 94427 A Lesson in Divinity | Danitha Morr @ 1420:22.1,44.7
[PALADIN] do 91317 The Tarnished | Slay 8 Tarnished Drudges, 6 Tarnished Zealots, and collect the head… @ 1420:13.0,64.0
do 95314 That Shadowvale Green Elixir | Collect 8 Bottles of Whispering Elixir from Shadowvale, then return… @ 1420:10.3,65.2
[PALADIN] do 91316 Making Repairs | Collect 12 pieces of Sturdy Lumber from Shadowvale in Tirisfal Glades. @ 1420:10.0,66.4
do 99152 As Above, So Below | Collect 6 Faintly Glowing Bones for Hilda the Breaker. @ 1420:10.2,66.4
turnin 99152 As Above, So Below | Hilda the Breaker @ 1420:22.0,47.2
[PALADIN] turnin 91317 The Tarnished | Danitha Morr @ 1420:22.1,44.7
[PALADIN] accept 95803 A Token of Good Faith | Danitha Morr @ 1420:22.1,44.7
[PALADIN] turnin 91316 Making Repairs | Jorin Croge @ 1420:22.7,44.7
turnin 95314 That Shadowvale Green Elixir | Carolai Anise @ 1420:59.4,52.2
do 372 At War With The Scarlet Crusade | Executor Zygand in the town of Brill wants you to assassinate Captain… @ 1420:79.5,25.1
turnin 372 At War With The Scarlet Crusade | Executor Zygand @ 1420:60.6,51.8
[PALADIN] note Class quests: A Lesson in Divinity (level 12)
[PALADIN] accept 94434 A Lesson in Divinity | Tanis Alderwood @ 1458:65.5,37.5
[PALADIN] do 94434 A Lesson in Divinity | Bring 10 Linen Cloth to Tanis Alderwood in the Undercity. @ 1458:64.9,9.0
[PALADIN] turnin 94434 A Lesson in Divinity | Tanis Alderwood @ 1458:65.5,37.5
[PALADIN] accept 94435 A Lesson in Divinity | Tanis Alderwood @ 1458:65.5,37.5
[PALADIN] turnin 94435 A Lesson in Divinity | Danitha Morr @ 1420:22.1,44.7
[PALADIN] accept 94436 A Lesson in Divinity | Danitha Morr @ 1420:22.1,44.7
[PALADIN] turnin 94436 A Lesson in Divinity | Deathguard Billmuth @ 1420:21.9,44.5
[PALADIN] accept 94438 A Lesson in Divinity | Deathguard Billmuth @ 1420:21.9,44.5
[PALADIN] turnin 94438 A Lesson in Divinity | Deathguard Falgan @ 1420:86.4,47.8
[PALADIN] accept 94440 A Lesson in Divinity | Deathguard Falgan @ 1420:86.4,47.8
[PALADIN] do 94440 A Lesson in Divinity | Retrieve the Scarlet Crusade Attack Plans from the Scarlet Crusaders… @ 1420:76.2,55.2
[PALADIN] turnin 94440 A Lesson in Divinity | Deathguard Billmuth @ 1420:21.9,44.5
[PALADIN] accept 94441 A Lesson in Divinity | Deathguard Billmuth @ 1420:21.9,44.5
[PALADIN] turnin 94441 A Lesson in Divinity | Danitha Morr @ 1420:22.1,44.7
[SHAMAN] note Class quests: Call of Earth (level 3)
[SHAMAN] accept 92466 Call of Earth | Windshaper Boro @ 2521:42.8,23.4
[SHAMAN] do 92466 Call of Earth | Bring a Signet of Akir to Windshaper Boro. @ 2521:36.8,33.0
[SHAMAN] turnin 92466 Call of Earth | Windshaper Boro @ 2521:42.8,23.6
[SHAMAN] accept 92467 Call of Earth | Windshaper Boro @ 2521:42.8,23.4
[SHAMAN] turnin 92467 Call of Earth | Minor Manifestation of Earth @ 2521:49.7,23.8
[SHAMAN] accept 92468 Call of Earth | Minor Manifestation of Earth @ 2521:49.7,23.8
[SHAMAN] turnin 92468 Call of Earth | Windshaper Boro @ 2521:42.8,23.6
[SHAMAN] accept 1517 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] turnin 1517 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] accept 1520 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] turnin 1520 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] accept 1518 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] turnin 1518 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] accept 1521 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] turnin 1521 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
[ROGUE] note Class quests: The Horn of Xelthos (level 1)
[ROGUE] accept 78261 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78261 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78307 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78307 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78676 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78676 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78699 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78699 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[HUNTER,ROGUE,WARRIOR] note Class quests: A Gently Shaken Gift (level 1)
[HUNTER,ROGUE,WARRIOR] accept 8767 A Gently Shaken Gift | Gently Shaken Gift @ 1455:33.5,65.6
[HUNTER,ROGUE,WARRIOR] turnin 8767 A Gently Shaken Gift | Gently Shaken Gift @ 1455:33.5,65.6
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 2983 Call of Fire | Swart @ 1411:54.4,42.6
[SHAMAN] turnin 2983 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 2984 Call of Fire | Narm Skychaser @ 1412:47.4,62.5
[SHAMAN] turnin 2984 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] note Class quests: Earth Sapta (level 4)
[SHAMAN] accept 1462 Earth Sapta | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] turnin 1462 Earth Sapta | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] note Class quests: Earth Sapta (level 4)
[SHAMAN] accept 1463 Earth Sapta | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] turnin 1463 Earth Sapta | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] note Class quests: Fire Sapta (level 10)
[SHAMAN] accept 1464 Fire Sapta | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] turnin 1464 Fire Sapta | Telf Joolam @ 1411:38.5,59.0
[WARLOCK] note Class quests: Creature of the Void (level 10)
[WARLOCK] accept 1473 Creature of the Void | Carendin Halgar @ 1458:85.1,26.0
[WARLOCK] do 1473 Creature of the Void | Recover Egalin's Grimoire and bring it to Carendin Halgar in the… @ 1420:51.1,67.6
[WARLOCK] turnin 1473 Creature of the Void | Carendin Halgar @ 1458:85.1,26.0
[WARLOCK] accept 1471 The Binding | Carendin Halgar @ 1458:85.1,26.0
[WARLOCK] turnin 1471 The Binding | Carendin Halgar @ 1458:85.1,26.0
[WARLOCK] note Class quests: Vile Familiars (level 1)
[WARLOCK] accept 1485 Vile Familiars | Ruzan @ 1411:42.6,69.0
[WARLOCK] do 1485 Vile Familiars | Bring 6 Vile Familiar Heads to Ruzan. @ 1411:44.2,55.3
[WARLOCK] turnin 1485 Vile Familiars | Ruzan @ 1411:42.6,69.0
[WARLOCK] accept 1499 Vile Familiars | Ruzan @ 1411:42.6,69.0
[WARLOCK] turnin 1499 Vile Familiars | Zureetha Fargaze @ 1411:42.9,69.2
[WARLOCK] note Class quests: Gan'rul's Summons (level 10)
[WARLOCK] accept 1506 Gan'rul's Summons | Ophek @ 1411:54.4,41.3
[WARLOCK] turnin 1506 Gan'rul's Summons | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] accept 1501 Creature of the Void | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] do 1501 Creature of the Void | Retrieve the Tablet of Verga for Gan'rul Bloodeye in Orgrimmar. @ 1411:51.6,9.8
[WARLOCK] turnin 1501 Creature of the Void | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] accept 1504 The Binding | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] turnin 1504 The Binding | Gan'rul Bloodeye @ 1454:48.2,45.3
[SHAMAN] note Class quests: Call of Earth (level 4)
[SHAMAN] accept 1516 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] do 1516 Call of Earth | Bring 2 Felstalker Hooves to Canaga Earthcaller in the Valley of… @ 1411:44.3,54.2
[SHAMAN] turnin 1516 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] accept 92467 Call of Earth | Windshaper Boro @ 2521:42.8,23.4
[SHAMAN] turnin 92467 Call of Earth | Minor Manifestation of Earth @ 2521:49.7,23.8
[SHAMAN] accept 92468 Call of Earth | Minor Manifestation of Earth @ 2521:49.7,23.8
[SHAMAN] turnin 92468 Call of Earth | Windshaper Boro @ 2521:42.8,23.6
[SHAMAN] accept 1517 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] turnin 1517 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] accept 1520 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] turnin 1520 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] accept 1518 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] turnin 1518 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] accept 1521 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] turnin 1521 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 1522 Call of Fire | Searn Firewarder @ 1454:38.0,37.7
[SHAMAN] turnin 1522 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 1523 Call of Fire | Beram Skychaser @ 1456:22.0,18.8
[SHAMAN] turnin 1523 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[PRIEST] note Class quests: Touch of Weakness (level 10)
[PRIEST] accept 5658 Touch of Weakness | Father Lankester @ 1458:49.1,14.6
[PRIEST] turnin 5658 Touch of Weakness | Aelthalyste @ 1458:49.3,17.1
[PRIEST] note Class quests: Touch of Weakness (level 10)
[PRIEST] accept 5660 Touch of Weakness | Tai'jin @ 1411:54.3,42.9
[PRIEST] turnin 5660 Touch of Weakness | Aelthalyste @ 1458:49.3,17.1
[PRIEST] note Class quests: Touch of Weakness (level 10)
[PRIEST] accept 5661 Touch of Weakness | Miles Welsh @ 1456:25.3,15.3
[PRIEST] turnin 5661 Touch of Weakness | Aelthalyste @ 1458:49.3,17.1
[PRIEST] note Class quests: Touch of Weakness (level 10)
[PRIEST] accept 5662 Touch of Weakness | Ur'kyo @ 1454:35.6,87.8
[PRIEST] turnin 5662 Touch of Weakness | Aelthalyste @ 1458:49.3,17.1
[WARRIOR] note Class quests: Ulag the Cleaver (level 10)
[WARRIOR] accept 1819 Ulag the Cleaver | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] turnin 1819 Ulag the Cleaver | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] accept 1820 Speak with Coleman | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] turnin 1820 Speak with Coleman | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] accept 1821 Agamand Heirlooms | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] do 1821 Agamand Heirlooms | Bring Coleman Farthing the Agamand Family Axe, the Agamand Family… @ 1420:52.7,27.0
[WARRIOR] turnin 1821 Agamand Heirlooms | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] accept 1822 Heirloom Weapon | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] turnin 1822 Heirloom Weapon | Coleman Farthing @ 1420:61.7,52.3
[MAGE] note Class quests: The Balnir Farmstead (level 10)
[MAGE] accept 1882 The Balnir Farmstead | Anastasia Hartwell @ 1458:85.1,10.0
[MAGE] do 1882 The Balnir Farmstead | Bring Balnir Snapdragons to Anastasia Hartwell in the Mage Quarter of… @ 1420:77.6,62.0
[MAGE] turnin 1882 The Balnir Farmstead | Anastasia Hartwell @ 1458:85.1,10.0
[MAGE] note Class quests: Speak with Un'thuwa (level 10)
[MAGE] accept 1883 Speak with Un'thuwa | Uthel'nay @ 1454:39.2,86.3
[MAGE] turnin 1883 Speak with Un'thuwa | Un'Thuwa @ 1411:56.3,75.1
[MAGE] accept 1884 Ju-Ju Heaps | Un'Thuwa @ 1411:56.3,75.1
[MAGE] do 1884 Ju-Ju Heaps | Destroy 4 Ju-Ju Heaps, then return to Un'thuwa in Sen'jin Village. @ 1411:67.8,83.4
[MAGE] turnin 1884 Ju-Ju Heaps | Un'Thuwa @ 1411:56.3,75.1
[ROGUE] note Class quests: The Deathstalkers (level 10)
[ROGUE] accept 1886 The Deathstalkers | Mennet Carkad @ 1458:83.5,69.1
[ROGUE] do 1886 The Deathstalkers | Get Astor's Letter of Introduction and return it to Mennet Carkad in… @ 1421:49.7,32.2
[ROGUE] turnin 1886 The Deathstalkers | Mennet Carkad @ 1458:83.5,69.1
[ROGUE] accept 1898 The Deathstalkers | Mennet Carkad @ 1458:83.5,69.1
[ROGUE] turnin 1898 The Deathstalkers | Andron Gant @ 1458:54.8,76.3
[ROGUE] accept 1899 The Deathstalkers | Andron Gant @ 1458:54.8,76.3
[ROGUE] do 1899 The Deathstalkers | Bring Andron's Ledger to Mennet Carkad in the Rogues' Quarter of… @ 1458:55.4,77.0
[ROGUE] turnin 1899 The Deathstalkers | Mennet Carkad @ 1458:83.5,69.1
[ROGUE] accept 1978 The Deathstalkers | Mennet Carkad @ 1458:83.5,69.1
[ROGUE] turnin 1978 The Deathstalkers | Varimathras @ 1458:56.2,92.2
note Travel to Undercity
learnflight 11 Learn the flight point: Undercity, Tirisfal @ 1458:63.1,48.3
turnin 405 The Prodigal Lich | Bethor Iceshard @ 1458:84.1,17.4
[MAGE] turnin 1881 Speak with Anastasia | Anastasia Hartwell @ 1458:85.1,10.0
[WARLOCK] turnin 1478 Halgar's Summons | Carendin Halgar @ 1458:85.1,26.0
[PALADIN] turnin 94427 A Lesson in Divinity | Tanis Alderwood @ 1458:65.5,37.5
turnin 98545 Leonid's Letter | Glix Xizzix @ 1458:70.0,47.3
accept 97891 Prompt Potion Runner | Alessandro Luca @ 1458:58.6,54.7
turnin 97891 Prompt Potion Runner | Doctor Martin Felben @ 1458:46.6,74.1
[PALADIN] turnin 95803 A Token of Good Faith | Lady Sylvanas Windrunner @ 1458:58.0,91.8
[ROGUE] turnin 1885 Mennet Carkad | Mennet Carkad @ 1458:83.5,69.1
[PRIEST] turnin 5663 Touch of Weakness | Aelthalyste @ 1458:49.3,17.1
note Travel to Silverpine Forest
learnflight 10 Learn the flight point: The Sepulcher, Silverpine Forest @ 1421:45.6,42.4
turnin 445 Delivery to Silverpine Forest | Apothecary Renferrel @ 1421:42.8,40.9
accept 428 Lost Deathstalkers | High Executor Hadrec @ 1421:43.4,40.9
accept 477 Border Crossings | Shadow Priest Allister @ 1421:44.0,40.9
accept 6321 Supplying the Sepulcher | Deathguard Podrig @ 1421:43.4,41.7
accept 421 Prove Your Worth | Dalar Dawnweaver @ 1421:44.2,39.8
turnin 6321 Supplying the Sepulcher | Karos Razok @ 1421:45.6,42.6
turnin 477 Border Crossings | Dalaran Crate @ 1421:49.9,60.3
accept 478 Maps and Runes | Dalaran Crate @ 1421:49.9,60.3
turnin 478 Maps and Runes | Shadow Priest Allister @ 1421:44.0,40.9
accept 481 Dalar's Analysis | Shadow Priest Allister @ 1421:44.0,40.9
turnin 481 Dalar's Analysis | Dalar Dawnweaver @ 1421:44.2,39.8
accept 482 Dalaran's Intentions | Dalar Dawnweaver @ 1421:44.2,39.8
turnin 482 Dalaran's Intentions | Shadow Priest Allister @ 1421:44.0,40.9
accept 479 Ambermill Investigations | Shadow Priest Allister @ 1421:44.0,40.9
turnin 428 Lost Deathstalkers | Rane Yorick @ 1421:53.5,13.4
accept 429 Wild Hearts | Rane Yorick @ 1421:53.5,13.4
do 429 Wild Hearts | Gather 6 discolored worg hearts and bring them to Apothecary… @ 1421:57.4,15.8
do 421 Prove Your Worth | Dalar Dawnweaver at the Sepulcher wants you to kill 5 Moonrage… @ 1421:53.0,26.7
turnin 421 Prove Your Worth | Dalar Dawnweaver @ 1421:44.2,39.8
accept 422 Arugal's Folly | Dalar Dawnweaver @ 1421:44.2,39.8
turnin 429 Wild Hearts | Apothecary Renferrel @ 1421:42.8,40.9
accept 430 Return to Quinn | Apothecary Renferrel @ 1421:42.8,40.9
turnin 430 Return to Quinn | Quinn Yorick @ 1421:53.4,12.6
do 422 Arugal's Folly | Retrieve the Remedy of Arugal for Dalar Dawnweaver at the Sepulcher. @ 1421:52.8,28.6
turnin 422 Arugal's Folly | Dalar Dawnweaver @ 1421:44.2,39.8
accept 423 Arugal's Folly | Dalar Dawnweaver @ 1421:44.2,39.8
do 423 Arugal's Folly | Bring 6 Glutton Shackles and 3 Darksoul Shackles to Dalar Dawnweaver… @ 1421:43.7,30.8
turnin 423 Arugal's Folly | Dalar Dawnweaver @ 1421:44.2,39.8
accept 424 Arugal's Folly | Dalar Dawnweaver @ 1421:44.2,39.8
do 424 Arugal's Folly | Kill Grimson the Pale and bring his head to Dalar Dawnweaver at the… @ 1421:58.6,44.9
turnin 424 Arugal's Folly | Dalar Dawnweaver @ 1421:44.2,39.8
do 479 Ambermill Investigations | Obtain 8 Dalaran Pendants for Shadow Priest Allister at the Sepulcher. @ 1421:60.2,65.2
turnin 479 Ambermill Investigations | Shadow Priest Allister @ 1421:44.0,40.9
note Next: the Horde 14-60 guide
]==] },
    { name = "Skyborne Horde 1-14 (Zephras Isle)", text = [==[
accept 92460 Coming of Age | Ailee Farheart @ 2521:42.8,23.4
turnin 92460 Coming of Age | Rorian the Dayseeker @ 2521:42.0,23.5
accept 92461 Harmony in Balance | Rorian the Dayseeker @ 2521:42.0,23.5
accept 92462 Infestation Investigation | Elatrell Featherlight @ 2521:43.4,24.8
do 92461 Harmony in Balance | Slay 8 Vuldren Juveniles in Thendal Grove. @ 2521:44.6,25.6
accept 94414 The Anchors of Zephras | Halaan Hawk-Eye @ 2521:43.8,24.0
do 94414 The Anchors of Zephras | Speak with Halaan Hawk-Eye and borrow his gift to view the anchor… @ 2521:43.8,24.0
turnin 94414 The Anchors of Zephras | Halaan Hawk-Eye @ 2521:43.8,24.0
accept 92598 The Gift of Skysight | Ventaari Brightwish @ 2521:42.6,24.4
turnin 92461 Harmony in Balance | Rorian the Dayseeker @ 2521:42.0,23.5
accept 92464 Elemental Unrest | Rorian the Dayseeker @ 2521:42.0,23.5
[HUNTER] accept 92482 The Way of the Hunter | Rorian the Dayseeker @ 2521:42.0,23.5
[ROGUE] accept 92483 At Home in the Shadows | Rorian the Dayseeker @ 2521:42.0,23.5
[SHAMAN] accept 92484 Embracing the Elements | Rorian the Dayseeker @ 2521:42.0,23.5
[DRUID] accept 92485 A Student of Nature | Rorian the Dayseeker @ 2521:42.0,23.5
[WARRIOR] accept 92532 The Warrior's Path | Rorian the Dayseeker @ 2521:42.0,23.5
[HUNTER] turnin 92482 The Way of the Hunter | Tai'ree Farsight @ 2521:42.4,23.4
[SHAMAN] turnin 92484 Embracing the Elements | Windshaper Boro @ 2521:42.8,23.4
[SHAMAN] accept 92466 Call of Earth | Windshaper Boro @ 2521:42.8,23.4
accept 93552 Harvesting Windstones | Dalia the Collector @ 2521:43.2,24.0
[WARRIOR] turnin 92532 The Warrior's Path | Blademaster Ren @ 2521:43.4,24.2
[ROGUE] turnin 92483 At Home in the Shadows | Akeri Duskblade @ 2521:43.6,24.2
do 93552 Harvesting Windstones | Collect 15 Windstone Clusters from Raw Windstones in Thendal Grove. @ 2521:44.2,24.9
turnin 93552 Harvesting Windstones | Dalia the Collector @ 2521:43.2,24.0
[DRUID] turnin 92485 A Student of Nature | Xyton Silverwind @ 2521:41.6,23.4
turnin 92464 Elemental Unrest | Yala Windwatcher @ 2521:47.2,21.8
accept 92465 Agitators | Yala Windwatcher @ 2521:47.2,21.8
do 92598 The Gift of Skysight | Use your Skysight racial ability at the Elemental Convergence in… @ 2521:48.3,20.6
do 92465 Agitators | Slay 6 Roiling Winds and 7 Al'Aketh Converts in Thendal Grove. @ 2521:47.6,20.0
turnin 92465 Agitators | Yala Windwatcher @ 2521:47.2,21.8
accept 92469 Return to Rorian | Yala Windwatcher @ 2521:47.2,21.8
turnin 92598 The Gift of Skysight | Ventaari Brightwish @ 2521:42.6,24.4
turnin 92469 Return to Rorian | Rorian the Dayseeker @ 2521:42.0,23.5
accept 92471 Aetheen of the Gales | Rorian the Dayseeker @ 2521:42.0,23.5
turnin 92471 Aetheen of the Gales | Aetheen of the Gales @ 2521:42.6,23.6
accept 92470 Foul Matriarch | Aetheen of the Gales @ 2521:42.6,23.6
turnin 92470 Foul Matriarch | Aetheen of the Gales @ 2521:42.6,23.6
accept 92472 The Next Step | Aetheen of the Gales @ 2521:42.6,23.6
accept 96638 The Adventurer | Aetheen of the Gales @ 2521:42.6,23.6
accept 92473 Aggressive Encroachment | Valreaa Valewind @ 2521:42.4,25.0
accept 92544 Al'Aketh Thugs | Hanaa Nightwind @ 2521:38.2,30.2
[SHAMAN] do 92466 Call of Earth | Bring a Signet of Akir to Windshaper Boro. @ 2521:36.8,33.0
do 92544 Al'Aketh Thugs | Slay 6 Al'Aketh Brutes, 4 Al'Aketh Neophytes, and Malduko Cloudcrush… @ 2521:36.8,33.0
turnin 92544 Al'Aketh Thugs | Hanaa Nightwind @ 2521:38.2,30.2
do 92473 Aggressive Encroachment | Collect 6 Scrawny Ursera Claws from Scrawny Ursera in Thendal Grove. @ 2521:40.0,27.2
turnin 92473 Aggressive Encroachment | Valreaa Valewind @ 2521:42.4,25.0
[SHAMAN] turnin 92466 Call of Earth | Windshaper Boro @ 2521:42.8,23.6
[SHAMAN] accept 92467 Call of Earth | Windshaper Boro @ 2521:42.8,23.6
[SHAMAN] turnin 92467 Call of Earth | Minor Manifestation of Earth @ 2521:49.7,23.8
[SHAMAN] accept 92468 Call of Earth | Minor Manifestation of Earth @ 2521:49.7,23.8
[SHAMAN] turnin 92468 Call of Earth | Windshaper Boro @ 2521:42.8,23.6
do 92462 Infestation Investigation | Slay 8 Pesky Cirrusflies in Thendal Grove. @ 2521:44.6,27.4
turnin 92462 Infestation Investigation | Elatrell Featherlight @ 2521:43.4,24.8
accept 92463 The Cirrusfly Queen | Elatrell Featherlight @ 2521:43.4,24.8
do 92463 The Cirrusfly Queen | Destroy the Cirrusfly Queen in Thendal Grove. @ 2521:48.4,28.5
turnin 92463 The Cirrusfly Queen | Elatrell Featherlight @ 2521:43.4,24.8
turnin 96638 The Adventurer | Raan Wildwind @ 2521:41.6,44.8
accept 96101 The Great Outdoors | Raan Wildwind @ 2521:41.6,44.8
do 96101 The Great Outdoors | Sit near Raan's Basic Campfire and wait until you receive the Boosted… @ 2521:41.7,44.8
turnin 96101 The Great Outdoors | Raan Wildwind @ 2521:41.6,44.8
accept 96646 Camping 101: Cooking | Raan Wildwind @ 2521:41.6,44.8
accept 92595 The Windshapers | Illaya Amberwind @ 2521:43.4,44.8
do 92595 The Windshapers | Listen to what Illaya Amberwind has to say. @ 2521:43.4,44.8
turnin 92595 The Windshapers | Illaya Amberwind @ 2521:43.4,44.8
accept 94411 Meddlesome Mages | Illaya Amberwind @ 2521:43.4,44.8
turnin 92472 The Next Step | Constable Aonda @ 2521:45.4,45.4
accept 92514 Welcome to Shen'dar Village | Constable Aonda @ 2521:45.4,45.4
do 92514 Welcome to Shen'dar Village | Speak with Illaya Amberwind and Coriella Calmbreeze in Shen'dar… @ 2521:43.4,44.8
turnin 92514 Welcome to Shen'dar Village | Constable Aonda @ 2521:45.4,45.4
accept 92517 The Criminal Element | Constable Aonda @ 2521:45.4,45.4
accept 92516 Hippogryph Harassment | Teeri Wellwind @ 2521:44.4,45.0
accept 93319 Pilfered Windstones | Teeri Wellwind @ 2521:44.4,45.0
accept 92515 The Problem With Prideclaws | Indari Sunseam @ 2521:44.7,44.5
accept 93951 A Little Beauty | Taleen Shimmerthread @ 2521:44.8,44.2
accept 92553 Restocking the Larders | Zerril Softbreeze @ 2521:43.9,43.8
do 96646 Camping 101: Cooking | Speak with Zerril Softbreeze in Shen'dar Village to learn to become a… @ 2521:43.9,43.8
turnin 96646 Camping 101: Cooking | Zerril Softbreeze @ 2521:43.9,43.8
do 92515 The Problem With Prideclaws | Collect 10 Prideclaw Pelts from the Prideclaws in Shen'dar Highlands. @ 2521:43.4,46.7
turnin 92515 The Problem With Prideclaws | Indari Sunseam @ 2521:44.7,44.5
do 94411 Meddlesome Mages | Slay 6 High Order Apprentices in Shen'dar Highlands. @ 2521:45.8,39.4
turnin 94411 Meddlesome Mages | Illaya Amberwind @ 2521:43.6,44.8
do 92553 Restocking the Larders | Collect 3 Small Eggs and 8 Strider Meat from creatures found… @ 2521:42.2,49.4
turnin 92553 Restocking the Larders | Zerril Softbreeze @ 2521:43.9,43.8
do 92517 The Criminal Element | Kill 10 Highlands Bandits and their leader, "Badwind" Bennic in the… @ 2521:48.8,37.2
do 93319 Pilfered Windstones | Collect 10 Pilfered Windstones from the Highlands Bandits in the… @ 2521:48.8,37.2
turnin 92517 The Criminal Element | Constable Aonda @ 2521:45.6,45.4
accept 93036 Infiltrating the Cult | Constable Aonda @ 2521:45.6,45.4
turnin 93036 Infiltrating the Cult | Sania Silverstream @ 2521:44.8,45.4
accept 92529 Falaath Village | Sania Silverstream @ 2521:44.8,45.4
turnin 93319 Pilfered Windstones | Teeri Wellwind @ 2521:44.4,45.0
turnin 92529 Falaath Village | Missionary Jasaan @ 2521:46.8,56.2
accept 92528 Among the Faithful | Missionary Jasaan @ 2521:46.8,56.2
do 92528 Among the Faithful | Look around Falaath Village to learn about the cult's intentions in… @ 2521:48.8,53.9
turnin 92528 Among the Faithful | Constable Aonda @ 2521:45.6,45.4
accept 92550 Havoc in the Highlands | Constable Aonda @ 2521:45.6,45.4
turnin 92550 Havoc in the Highlands | Constable Aonda @ 2521:45.6,45.4
accept 93926 The Western Watch | Constable Aonda @ 2521:45.6,45.4
accept 93159 The Strange Hermit | Strange Hermit @ 2521:54.0,38.9
do 93159 The Strange Hermit | Speak with the Strange Hermit in the Shadowgale Forest and learn more… @ 2521:54.0,38.9
turnin 93159 The Strange Hermit | Strange Hermit @ 2521:54.0,38.9
accept 93160 The Forest's Bounty | Strange Hermit @ 2521:54.0,38.9
accept 93172 Free the Hollows | Strange Hermit @ 2521:54.0,38.9
accept 94493 A Sacrifice in Vain | Elegael Thornpaw @ 2521:61.6,39.2
turnin 94493 A Sacrifice in Vain | Elegael Thornpaw @ 2521:61.6,39.2
accept 94485 Tears of the Lady | Elegael Thornpaw @ 2521:61.6,39.2
accept 94486 Feathers for Binding | Elegael Thornpaw @ 2521:61.6,39.2
accept 94487 Unwanted and Unworthy | Elegael Thornpaw @ 2521:61.6,39.2
do 94485 Tears of the Lady | Collect 8 Lady's Tear Moss. @ 2521:60.8,38.7
turnin 94485 Tears of the Lady | Elegael Thornpaw @ 2521:61.6,39.2
accept 93165 Mercy Falls on Deaf Ears | Vayn Moongaze @ 2521:63.3,38.1
do 94487 Unwanted and Unworthy | Collect 10 Bloodied Heirlooms from Al'Aketh Footsoldiers and Al'Aketh… @ 2521:63.6,37.6
turnin 94487 Unwanted and Unworthy | Elegael Thornpaw @ 2521:61.6,39.2
do 93160 The Forest's Bounty | Gather 8 Shadowgale Acorns in Shadowgale Forest. @ 2521:58.8,38.7
do 94486 Feathers for Binding | Collect 20 feathers from the Shadowgale Shrieklings in Shadowgale… @ 2521:58.8,39.0
turnin 94486 Feathers for Binding | Elegael Thornpaw @ 2521:61.6,39.2
accept 94488 The Ties That Bind | Elegael Thornpaw @ 2521:61.6,39.2
accept 94489 The Wounds of Betrayal | Elegael Thornpaw @ 2521:61.6,39.2
turnin 93160 The Forest's Bounty | Strange Hermit @ 2521:54.0,38.9
[HUNTER] accept 94007 Taming the Beast | Elayaa Easewind @ 2521:45.3,44.2
[SHAMAN] accept 97243 Call of Fire | Sessaria Skystride @ 2521:43.5,44.9
accept 98512 Al'Aketh Assassins | Fendaal Windstone @ 2521:56.8,61.0
do 98512 Al'Aketh Assassins | Kill 10 Al'Aketh Assassins in the Shen'dar Highlands. @ 2521:55.6,59.8
turnin 98512 Al'Aketh Assassins | Fendaal Windstone @ 2521:56.8,61.0
[HUNTER] turnin 94007 Taming the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[HUNTER] accept 94978 Taming the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[WARRIOR] accept 94003 The Skybreaker Bulwark | Seena Skybreaker @ 2521:59.8,72.8
accept 93317 Crab Season | Nyalah Brightfire @ 2521:60.6,72.7
accept 92679 Blood Tithe | Alvarion Windfield @ 2521:62.1,73.3
[DRUID] accept 94006 The Great Ursera Spirit | Lotheluum Starbreeze @ 2521:64.0,75.0
accept 94896 Aid For The Refugees | Ealaane Nimbuswalker @ 2521:66.0,74.3
accept 94897 The Fate of a Loved One | Ealaane Nimbuswalker @ 2521:66.0,74.3
[DRUID] turnin 94006 The Great Ursera Spirit | Urs'endris @ 2521:69.8,61.6
[DRUID] accept 94638 Strength and Mercy | Urs'endris @ 2521:69.8,61.6
do 93165 Mercy Falls on Deaf Ears | Collect 5 Al'Aketh Cultist's Ears from the Al'Aketh cultists in… @ 2521:63.6,52.0
turnin 93165 Mercy Falls on Deaf Ears | Vayn Moongaze @ 2521:63.3,38.1
do 94488 The Ties That Bind | Kill Commander Haalien and bring his head to Elegael Thornpaw in the… @ 2521:65.5,36.3
do 94489 The Wounds of Betrayal | Enter the Nightfang Den and heal 7 druids and find Jorel Windsinger… @ 2521:64.5,34.7
turnin 94488 The Ties That Bind | Elegael Thornpaw @ 2521:61.6,39.2
turnin 94489 The Wounds of Betrayal | Elegael Thornpaw @ 2521:61.6,39.2
do 94896 Aid For The Refugees | Collect 8 Abandoned Belongings from the ruins of Ban'aethal. @ 2521:58.4,32.7
do 93172 Free the Hollows | Destroy 10 Wind Hollows in Shadowgale Forest. @ 2521:57.6,32.2
do 94897 The Fate of a Loved One | Find Resaan in the Ruins of Ban'aethal. @ 2521:57.0,29.4
turnin 93172 Free the Hollows | Strange Hermit @ 2521:54.0,38.9
[WARRIOR] do 94003 The Skybreaker Bulwark | Reclaim the Skybreaker Bulwark from Zaal Stormshield at the Shrine of… @ 2521:56.6,50.4
[HUNTER] do 94978 Taming the Beast | Use the Taming Rod to tame a Windsong Crawler found near bodies of… @ 2521:52.8,60.3
do 93317 Crab Season | Collect 6 pieces of Windsong Crawler Meat. @ 2521:52.8,60.3
[DRUID] do 94638 Strength and Mercy | Find and kill Ur'endra in the Shen'dar Highlands. @ 2521:54.0,65.4
[HUNTER] turnin 94978 Taming the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[HUNTER] accept 94979 Taming the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[WARRIOR] turnin 94003 The Skybreaker Bulwark | Seena Skybreaker @ 2521:59.8,72.8
turnin 93317 Crab Season | Nyalah Brightfire @ 2521:60.6,72.7
turnin 94896 Aid For The Refugees | Ealaane Nimbuswalker @ 2521:66.0,74.3
turnin 94897 The Fate of a Loved One | Ealaane Nimbuswalker @ 2521:66.0,74.3
[DRUID] turnin 94638 Strength and Mercy | Urs'endris @ 2521:69.8,61.6
[SHAMAN] turnin 97243 Call of Fire | Olariaan Swiftburn @ 2521:51.2,86.0
[SHAMAN] accept 97244 Call of Fire | Olariaan Swiftburn @ 2521:51.2,86.0
do 92679 Blood Tithe | Listen to what Alvarion Windfield has to say and find Aamelia… @ 2521:46.7,82.0
turnin 92679 Blood Tithe | Aamelia Windfield @ 2521:46.7,82.0
accept 92682 Make Yourself Useful | Aamelia Windfield @ 2521:46.7,82.0
turnin 92682 Make Yourself Useful | Aamelia Windfield @ 2521:46.7,82.0
accept 92683 Flutterfly Dust | Aamelia Windfield @ 2521:46.7,82.0
accept 92684 Ornery Ornery Galestriders | Aamelia Windfield @ 2521:46.7,82.0
accept 92698 What Is My Purpose? | Malfunctioning Cyclone Construct @ 2521:48.9,78.2
turnin 92698 What Is My Purpose? | Aamelia Windfield @ 2521:46.7,82.0
do 92683 Flutterfly Dust | Gather 5 Flutterfly Dust from the Flutterflies around the Gustberry… @ 2521:50.5,79.6
turnin 92683 Flutterfly Dust | Aamelia Windfield @ 2521:46.7,82.0
[HUNTER] do 94979 Taming the Beast | Use the Taming Rod to tame an Ornery Galestrider in the Gustberry… @ 2521:54.8,72.8
do 92684 Ornery Ornery Galestriders | Gather 7 Lowlands Galestrider Tenderloins from the Ornery… @ 2521:54.8,72.8
[HUNTER] turnin 94979 Taming the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[HUNTER] accept 94013 Taming the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[HUNTER] do 94013 Taming the Beast | Use the Taming Rod to tame a Vuldren Alpha in the Gustberry Lowlands… @ 2521:57.2,70.5
[HUNTER] turnin 94013 Taming the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[HUNTER] accept 94050 Training the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[HUNTER] turnin 94050 Training the Beast | Quel'dora Quickgale @ 2521:59.6,72.6
turnin 92684 Ornery Ornery Galestriders | Aamelia Windfield @ 2521:46.7,82.0
accept 92685 The Hills Have Eyes | Aamelia Windfield @ 2521:46.7,82.0
do 92685 The Hills Have Eyes | Loot 7 Blood-Stained Bandit Masks from Highwayman Bandits in the… @ 2521:47.4,75.0
turnin 92685 The Hills Have Eyes | Aamelia Windfield @ 2521:46.7,82.0
accept 92693 Standing Our Ground | Aamelia Windfield @ 2521:46.7,82.0
do 92693 Standing Our Ground | Speak with Aamelia Windfield when you are ready to confront the… @ 2521:46.7,82.0
turnin 92693 Standing Our Ground | Aamelia Windfield @ 2521:46.7,82.0
accept 92703 Deliver the News | Aamelia Windfield @ 2521:46.7,82.0
turnin 92703 Deliver the News | Alvarion Windfield @ 2521:62.1,73.3
[SHAMAN] do 97244 Call of Fire | Slay Skypriest Faladiel in the Gustberry Lowlands and collect… @ 2521:64.4,63.7
[SHAMAN] turnin 97244 Call of Fire | Olariaan Swiftburn @ 2521:51.2,86.0
[SHAMAN] accept 97245 Call of Fire | Olariaan Swiftburn @ 2521:51.2,86.0
[SHAMAN] do 97245 Call of Fire | Find the home of Kuramaa in the Shen'dar Highlands, and defeat the… @ 2521:42.4,68.8
do 93926 The Western Watch | Find Peacekeeper Vaaniel at the western watchtower. @ 2521:42.4,62.0
turnin 93926 The Western Watch | Peacekeeper Vaaniel @ 2521:42.4,62.0
accept 93927 A Last Request | Peacekeeper Vaaniel @ 2521:42.4,62.0
do 93927 A Last Request | Collect the note you found near the dead peacekeeper and read it to… @ 2521:41.0,64.0
turnin 93927 A Last Request | Constable Aonda @ 2521:45.4,45.4
accept 92579 To Valanaar | Constable Aonda @ 2521:45.4,45.4
accept 93948 Deliver the Signet | Constable Aonda @ 2521:45.4,45.4
do 92516 Hippogryph Harassment | Slay 8 Hippogryph Youths, 6 Hippogryph Protectors and a Hippogryph… @ 2521:37.0,53.6
do 93951 A Little Beauty | Collect 8 Hippogryph Down feathers in the Shen'dar Highlands. @ 2521:36.0,54.3
turnin 92516 Hippogryph Harassment | Teeri Wellwind @ 2521:44.4,45.0
turnin 93951 A Little Beauty | Taleen Shimmerthread @ 2521:44.8,44.2
turnin 92579 To Valanaar | Valennia Stormfist @ 2521:66.2,76.6
turnin 93948 Deliver the Signet | Talaanis Shadowsong @ 2521:66.2,76.5
accept 93949 Bugged | Valennia Stormfist @ 2521:66.2,76.6
do 93949 Bugged | Kill Skyhoppers in Valanaar until you've eliminated 8 Enchanted… @ 2521:62.4,75.4
turnin 93949 Bugged | Valennia Stormfist @ 2521:66.2,76.6
[SHAMAN] turnin 97245 Call of Fire | Olariaan Swiftburn @ 2521:51.2,86.0
[SHAMAN] accept 97257 Call of Fire | Olariaan Swiftburn @ 2521:51.2,86.0
[SHAMAN] do 97257 Call of Fire | Wait for Olariaan to begin the ritual at the Brazier of Offering and… @ 2521:51.2,85.9
[SHAMAN] turnin 97257 Call of Fire | Sessaria Skystride @ 2521:58.2,78.6
[SHAMAN] note Class quests: Call of Earth (level 4)
[SHAMAN] accept 1517 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] turnin 1517 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] accept 1520 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] turnin 1520 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] accept 1518 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] turnin 1518 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] accept 1521 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] turnin 1521 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
[ROGUE] note Class quests: The Horn of Xelthos (level 1)
[ROGUE] accept 78261 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78261 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78307 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78307 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78676 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78676 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78699 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78699 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[HUNTER,ROGUE,WARRIOR] note Class quests: A Gently Shaken Gift (level 1)
[HUNTER,ROGUE,WARRIOR] accept 8767 A Gently Shaken Gift | Gently Shaken Gift @ 1455:33.5,65.6
[HUNTER,ROGUE,WARRIOR] turnin 8767 A Gently Shaken Gift | Gently Shaken Gift @ 1455:33.5,65.6
[DRUID] note Class quests: Moonglade (level 10)
[DRUID] accept 94913 Moonglade | Turak Runetotem @ 1456:76.5,27.2
[DRUID] turnin 94913 Moonglade | Dendrite Starblaze @ 1450:56.2,30.6
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 2983 Call of Fire | Swart @ 1411:54.4,42.6
[SHAMAN] turnin 2983 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 2984 Call of Fire | Narm Skychaser @ 1412:47.4,62.5
[SHAMAN] turnin 2984 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] note Class quests: Earth Sapta (level 4)
[SHAMAN] accept 1462 Earth Sapta | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] turnin 1462 Earth Sapta | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] note Class quests: Earth Sapta (level 4)
[SHAMAN] accept 1463 Earth Sapta | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] turnin 1463 Earth Sapta | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] note Class quests: Fire Sapta (level 10)
[SHAMAN] accept 1464 Fire Sapta | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] turnin 1464 Fire Sapta | Telf Joolam @ 1411:38.5,59.0
[WARLOCK] note Class quests: Piercing the Veil (level 1)
[WARLOCK] accept 1470 Piercing the Veil | Venya Marthand @ 1420:31.0,66.4
[WARLOCK] do 1470 Piercing the Veil | Bring Venya Marthand 3 Rattlecage Skulls. @ 1420:32.9,61.6
[WARLOCK] turnin 1470 Piercing the Veil | Venya Marthand @ 1420:31.0,66.4
[WARLOCK] note Class quests: Halgar's Summons (level 10)
[WARLOCK] accept 1478 Halgar's Summons | Ageron Kargal @ 1420:61.6,52.7
[WARLOCK] turnin 1478 Halgar's Summons | Carendin Halgar @ 1458:85.1,26.0
[WARLOCK] note Class quests: Vile Familiars (level 1)
[WARLOCK] accept 1485 Vile Familiars | Ruzan @ 1411:42.6,69.0
[WARLOCK] do 1485 Vile Familiars | Bring 6 Vile Familiar Heads to Ruzan. @ 1411:44.2,55.3
[WARLOCK] turnin 1485 Vile Familiars | Ruzan @ 1411:42.6,69.0
[WARLOCK] accept 1499 Vile Familiars | Ruzan @ 1411:42.6,69.0
[WARLOCK] turnin 1499 Vile Familiars | Zureetha Fargaze @ 1411:42.9,69.2
[WARRIOR] note Class quests: Veteran Uzzek (level 10)
[WARRIOR] accept 1505 Veteran Uzzek | Krang Stonehoof @ 1412:48.4,63.7
[WARRIOR] turnin 1505 Veteran Uzzek | Uzzek @ 1413:61.4,21.1
[WARRIOR] accept 1498 Path of Defense | Uzzek @ 1413:61.4,21.1
[WARRIOR] do 1498 Path of Defense | Bring 5 Singed Scales to Uzzek at Far Watch Post in the Barrens. @ 1411:40.2,28.1
[WARRIOR] turnin 1498 Path of Defense | Uzzek @ 1413:61.4,21.1
[WARRIOR] accept 1502 Thun'grim Firegaze | Uzzek @ 1413:61.4,21.1
[WARRIOR] turnin 1502 Thun'grim Firegaze | Thun'grim Firegaze @ 1413:57.2,30.3
[WARRIOR] accept 1503 Forged Steel | Thun'grim Firegaze @ 1413:57.2,30.3
[WARRIOR] do 1503 Forged Steel | Bring the Forged Steel Bars to Thun'grim Firegaze in the Barrens. @ 1413:55.0,26.6
[WARRIOR] turnin 1503 Forged Steel | Thun'grim Firegaze @ 1413:57.2,30.3
[WARLOCK] note Class quests: Gan'rul's Summons (level 10)
[WARLOCK] accept 1506 Gan'rul's Summons | Ophek @ 1411:54.4,41.3
[WARLOCK] turnin 1506 Gan'rul's Summons | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] accept 1501 Creature of the Void | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] do 1501 Creature of the Void | Retrieve the Tablet of Verga for Gan'rul Bloodeye in Orgrimmar. @ 1411:51.6,9.8
[WARLOCK] turnin 1501 Creature of the Void | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] accept 1504 The Binding | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] turnin 1504 The Binding | Gan'rul Bloodeye @ 1454:48.2,45.3
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 1522 Call of Fire | Searn Firewarder @ 1454:38.0,37.7
[SHAMAN] turnin 1522 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 1523 Call of Fire | Beram Skychaser @ 1456:22.0,18.8
[SHAMAN] turnin 1523 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[WARRIOR] note Class quests: Speak with Dillinger (level 10)
[WARRIOR] accept 1818 Speak with Dillinger | Austil de Mon @ 1420:61.9,52.5
[WARRIOR] turnin 1818 Speak with Dillinger | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] accept 1819 Ulag the Cleaver | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] turnin 1819 Ulag the Cleaver | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] accept 1820 Speak with Coleman | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] turnin 1820 Speak with Coleman | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] accept 1821 Agamand Heirlooms | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] do 1821 Agamand Heirlooms | Bring Coleman Farthing the Agamand Family Axe, the Agamand Family… @ 1420:52.7,27.0
[WARRIOR] turnin 1821 Agamand Heirlooms | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] accept 1822 Heirloom Weapon | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] turnin 1822 Heirloom Weapon | Coleman Farthing @ 1420:61.7,52.3
[MAGE] note Class quests: Speak with Un'thuwa (level 10)
[MAGE] accept 1883 Speak with Un'thuwa | Uthel'nay @ 1454:39.2,86.3
[MAGE] turnin 1883 Speak with Un'thuwa | Un'Thuwa @ 1411:56.3,75.1
note Take the airship from Zephras Isle to Mulgore, then travel to Thunder Bluff
learnflight 22 Learn the flight point: Thunder Bluff, Mulgore @ 1456:46.7,49.9
accept 744 Preparation for Ceremony | Eyahn Eagletalon @ 1456:37.8,59.6
accept 97485 Traditions of the Bluff | Eylah Sunhorn @ 1456:38.0,55.9
[SHAMAN] accept 1523 Call of Fire | Beram Skychaser @ 1456:22.0,18.8
do 744 Preparation for Ceremony | Collect 6 Azure Feathers and 6 Bronze Feathers, and bring them to… @ 1456:13.2,23.2
turnin 744 Preparation for Ceremony | Eyahn Eagletalon @ 1456:37.8,59.6
[DRUID] accept 94913 Moonglade | Turak Runetotem @ 1456:76.5,27.2
do 97485 Traditions of the Bluff | Purchase a Bundle of Herbs from Nida the herbalist, a Bundle of Cedar… @ 1456:53.0,87.8
turnin 97485 Traditions of the Bluff | Eylah Sunhorn @ 1456:38.0,55.9
note Travel to Mulgore
accept 743 Dangers of the Windfury | Ruul Eagletalon @ 1412:46.5,64.9
accept 99079 Longwalker Malah | Brave Wildrunner @ 1412:46.7,63.8
accept 745 Sharing the Land | Baine Bloodhoof @ 1412:46.7,63.4
[SHAMAN] accept 2984 Call of Fire | Narm Skychaser @ 1412:47.4,62.5
accept 761 Swoop Hunting | Harken Windtotem @ 1412:47.7,62.7
[WARRIOR] accept 1505 Veteran Uzzek | Krang Stonehoof @ 1412:48.4,63.7
accept 99108 Sparring Match | Krang Stonehoof @ 1412:48.4,63.7
do 99108 Sparring Match | Defeat 3 other players in duels or Novice Warriors for Tang Stonehoof. @ 1412:48.9,63.6
turnin 99108 Sparring Match | Krang Stonehoof @ 1412:48.4,63.7
accept 766 Mazzranache | Maur Raincaller @ 1412:46.2,60.8
accept 99411 Kyle's Gone Missing! | Ahab Wheathoof @ 1412:47.3,57.6
do 766 Mazzranache | Bring a Prairie Wolf Heart, Flatland Cougar Femur, Plainstrider Scale… @ 1412:45.9,54.0
turnin 766 Mazzranache | Maur Raincaller @ 1412:46.2,60.8
do 99411 Kyle's Gone Missing! | Ahab Wheathoof at Bloodhoof Village in Mulgore wants you to feed his… @ 1412:46.3,62.3
turnin 99411 Kyle's Gone Missing! | Ahab Wheathoof @ 1412:47.3,57.6
accept 749 The Ravaged Caravan | Morin Cloudstalker @ 1412:54.8,64.3
turnin 99079 Longwalker Malah | Malah Longwind @ 1412:57.6,63.2
accept 99081 Grim Tidings | Malah Longwind @ 1412:57.6,63.2
turnin 99081 Grim Tidings | Brave Wildrunner @ 1412:46.7,63.8
turnin 749 The Ravaged Caravan | Sealed Supply Crate @ 1412:51.9,53.4
accept 751 The Ravaged Caravan | Sealed Supply Crate @ 1412:51.9,53.4
do 761 Swoop Hunting | Bring 8 Trophy Swoop Quills to Harken Windtotem in Bloodhoof Village. @ 1412:47.6,50.0
turnin 761 Swoop Hunting | Harken Windtotem @ 1412:47.7,62.7
turnin 751 The Ravaged Caravan | Morin Cloudstalker @ 1412:54.8,64.3
accept 764 The Venture Co. | Morin Cloudstalker @ 1412:54.8,64.3
accept 765 Supervisor Fizsprocket | Morin Cloudstalker @ 1412:54.8,64.3
do 743 Dangers of the Windfury | Bring 8 Windfury Talons to Ruul Eagletalon in Bloodhoof Village. @ 1412:61.1,71.0
turnin 743 Dangers of the Windfury | Ruul Eagletalon @ 1412:46.5,64.9
do 745 Sharing the Land | Kill 10 Palemane Tanners, 8 Palemane Skinners, and 5 Palemane… @ 1412:36.2,65.5
turnin 745 Sharing the Land | Baine Bloodhoof @ 1412:46.7,63.4
accept 833 A Sacred Burial | Lorekeeper Raintotem @ 1412:57.0,34.5
do 833 A Sacred Burial | Lorekeeper Raintotem wants you to kill 8 Bristleback Interlopers at… @ 1412:58.0,30.9
turnin 833 A Sacred Burial | Lorekeeper Raintotem @ 1412:57.0,34.5
do 764 The Venture Co. | Kill 14 Venture Co. Workers and 6 Venture Co. Supervisors for Morin… @ 1412:59.3,47.1
do 765 Supervisor Fizsprocket | Kill Supervisor Fizsprocket and return his clipboard to Morin… @ 1412:61.2,49.3
turnin 764 The Venture Co. | Morin Cloudstalker @ 1412:54.8,64.3
turnin 765 Supervisor Fizsprocket | Morin Cloudstalker @ 1412:54.8,64.3
note Next: the Horde 14-60 guide
]==] },
    { name = "Horde 14-60", text = [==[
[UNDEAD] note Take the zeppelin from Tirisfal Glades to Orgrimmar, then head south into The Barrens
learnflight 25 Learn the flight point: Crossroads, The Barrens @ 1413:51.5,30.4
learnflight 77 Learn the flight point: Camp Taurajo, The Barrens @ 1413:44.5,59.1
learnflight 80 Learn the flight point: Ratchet, The Barrens @ 1413:63.1,37.1
accept 844 Plainstrider Menace | Sergra Darkthorn @ 1413:52.2,31.0
accept 867 Harpy Raiders | Darsok Swiftdagger @ 1413:51.6,30.9
accept 871 Disrupt the Attacks | Thork @ 1413:51.5,30.9
accept 848 Fungal Spores | Apothecary Helbrim @ 1413:51.4,30.1
accept 1492 Wharfmaster Dizzywig | Apothecary Helbrim @ 1413:51.4,30.1
[TAUREN] accept 6361 A Bundle of Hides | Jahan Hawkwing @ 1413:51.2,29.1
[TAUREN] turnin 6361 A Bundle of Hides | Devrak @ 1413:51.5,30.3
[TAUREN] accept 6362 Ride to Thunder Bluff | Devrak @ 1413:51.5,30.3
[ORC,TROLL] accept 6365 Meats to Orgrimmar | Zargh @ 1413:52.6,29.8
[ORC,TROLL] turnin 6365 Meats to Orgrimmar | Devrak @ 1413:51.5,30.3
[ORC,TROLL] accept 6384 Ride to Orgrimmar | Devrak @ 1413:51.5,30.3
accept 850 Kolkar Leaders | Regthar Deathgate @ 1413:45.3,28.4
do 850 Kolkar Leaders | Bring Barak's Head to Regthar Deathgate, west of the Crossroads. @ 1413:42.8,23.5
turnin 850 Kolkar Leaders | Regthar Deathgate @ 1413:45.3,28.4
do 844 Plainstrider Menace | Collect 7 Plainstrider Beaks and return them to Sergra Darkthorn in… @ 1413:52.6,27.0
turnin 844 Plainstrider Menace | Sergra Darkthorn @ 1413:52.2,31.0
accept 887 Southsea Freebooters | Gazlowe @ 1413:62.7,36.2
accept 97253 Parts and Pieces | Wrenix the Wretched @ 1413:63.1,36.3
accept 894 Samophlange | Sputtervalve @ 1413:63.0,37.2
accept 895 WANTED: Baron Longshore | WANTED @ 1413:62.6,37.5
turnin 1492 Wharfmaster Dizzywig | Wharfmaster Dizzywig @ 1413:63.4,38.5
accept 896 Miner's Fortune | Wharfmaster Dizzywig @ 1413:63.4,38.5
do 97253 Parts and Pieces | Collect 5 Handfuls of Complicated Parts from the upper pirate camp… @ 1413:62.0,45.9
do 887 Southsea Freebooters | Kill 12 Southsea Brigands and 6 Southsea Cannoneers for Gazlowe in… @ 1413:63.8,46.9
do 895 WANTED: Baron Longshore | Bring the head of Baron Longshore to Gazlowe in Ratchet. @ 1413:63.6,49.1
turnin 97253 Parts and Pieces | Wrenix the Wretched @ 1413:63.1,36.3
turnin 887 Southsea Freebooters | Gazlowe @ 1413:62.7,36.2
turnin 895 WANTED: Baron Longshore | Gazlowe @ 1413:62.7,36.2
accept 890 The Missing Shipment | Gazlowe @ 1413:62.7,36.2
turnin 890 The Missing Shipment | Wharfmaster Dizzywig @ 1413:63.4,38.5
accept 892 The Missing Shipment | Wharfmaster Dizzywig @ 1413:63.4,38.5
turnin 892 The Missing Shipment | Gazlowe @ 1413:62.7,36.2
accept 888 Stolen Booty | Gazlowe @ 1413:62.7,36.2
do 871 Disrupt the Attacks | Of the Razormane tribe, kill 8 Water Seekers, 8 Thornweavers and 3… @ 1413:55.1,25.6
turnin 871 Disrupt the Attacks | Thork @ 1413:51.5,30.9
accept 872 The Disruption Ends | Thork @ 1413:51.5,30.9
accept 5041 Supplies for the Crossroads | Thork @ 1413:51.5,30.9
do 848 Fungal Spores | Bring 4 Fungal Spores to Apothecary Helbrim at the Crossroads. @ 1413:47.4,37.5
turnin 848 Fungal Spores | Apothecary Helbrim @ 1413:51.4,30.1
accept 853 Apothecary Zamah | Apothecary Helbrim @ 1413:51.4,30.1
do 872 The Disruption Ends | Kill 8 Razormane Geomancers, 8 Razormane Defenders, and Kreenig… @ 1413:58.9,25.0
do 5041 Supplies for the Crossroads | Find and return Crossroads' Supply Crates to Thork in the Barrens. @ 1413:59.4,24.9
turnin 872 The Disruption Ends | Thork @ 1413:51.5,30.9
turnin 5041 Supplies for the Crossroads | Thork @ 1413:51.5,30.9
turnin 894 Samophlange | Control Console @ 1413:52.4,11.7
accept 900 Samophlange | Control Console @ 1413:52.4,11.7
do 900 Samophlange | Close off the Fuel Control Valve, the Regulator Valve and the Main… @ 1413:52.3,11.4
turnin 900 Samophlange | Control Console @ 1413:52.4,11.7
accept 901 Samophlange | Control Console @ 1413:52.4,11.7
do 901 Samophlange | Get the Console Key from Tinkerer Sniggles to use on the control… @ 1413:52.8,10.4
turnin 901 Samophlange | Control Console @ 1413:52.4,11.7
accept 902 Samophlange | Control Console @ 1413:52.4,11.7
accept 858 Ignition | Wizzlecrank's Shredder @ 1413:56.5,7.5
do 858 Ignition | Get the Ignition Key and bring it to Wizzlecrank. @ 1413:56.3,8.6
turnin 858 Ignition | Wizzlecrank's Shredder @ 1413:56.5,7.5
do 896 Miner's Fortune | Retrieve the Cats Eye Emerald from one of the Venture Co. Overseers… @ 1413:60.5,3.8
accept 95494 Bruised Pride and Lion Hides | Vrang Wildgore @ 1413:43.8,12.2
accept 95507 Vrang's Game | Vrang Wildgore @ 1413:43.8,12.2
do 95507 Vrang's Game | Collect 8 Trapped Game from traps found in Sprung Traps in the… @ 1413:45.3,14.0
turnin 95507 Vrang's Game | Vrang Wildgore @ 1413:43.8,12.2
do 867 Harpy Raiders | Collect 8 Witchwing talons. @ 1413:39.8,15.6
turnin 867 Harpy Raiders | Darsok Swiftdagger @ 1413:51.6,30.9
accept 875 Harpy Lieutenants | Darsok Swiftdagger @ 1413:51.6,30.9
accept 899 Consumed by Hatred | Mankrik @ 1413:52.0,31.6
accept 4921 Lost in Battle | Mankrik @ 1413:52.0,31.6
turnin 902 Samophlange | Sputtervalve @ 1413:63.0,37.2
accept 3921 Wenikee Boltbucket | Sputtervalve @ 1413:63.0,37.2
turnin 896 Miner's Fortune | Wharfmaster Dizzywig @ 1413:63.4,38.5
accept 891 The Guns of Northwatch | Captain Thalo'thas Brightsun @ 1413:62.3,39.0
do 95494 Bruised Pride and Lion Hides | Collect 6 Savannah Lion Hides from the Savannah Matriarchs and… @ 1413:61.7,32.4
turnin 3921 Wenikee Boltbucket | Wenikee Boltbucket @ 1413:49.0,11.2
accept 3922 Nugget Slugs | Wenikee Boltbucket @ 1413:49.0,11.2
turnin 95494 Bruised Pride and Lion Hides | Vrang Wildgore @ 1413:43.8,12.2
accept 95495 The Hermit Tanner | Vrang Wildgore @ 1413:43.8,12.2
turnin 95495 The Hermit Tanner | Walton @ 1413:42.0,11.4
accept 95621 Trouble in the Valley | Walton @ 1413:42.0,11.4
do 875 Harpy Lieutenants | Collect 6 Harpy Lieutenant Rings from Witchwing Slayers and return… @ 1413:38.9,14.3
do 95621 Trouble in the Valley | Travel to the wrecked caravan and learn more about why the Kul Tirans… @ 1413:41.8,15.8
turnin 95621 Trouble in the Valley | Walton @ 1413:42.0,11.4
accept 95508 Unwelcome Guests | Walton @ 1413:42.0,11.4
do 95508 Unwelcome Guests | Help Walton survive the encounter with Terry Longdrink and the Kul… @ 1413:41.9,11.4
turnin 95508 Unwelcome Guests | Walton @ 1413:42.0,11.4
turnin 875 Harpy Lieutenants | Darsok Swiftdagger @ 1413:51.6,30.9
accept 876 Serena Bloodfeather | Darsok Swiftdagger @ 1413:51.6,30.9
accept 6541 Report to Kadrak | Thork @ 1413:51.5,30.9
accept 1483 Ziz Fizziks | Sputtervalve @ 1413:63.0,37.2
do 888 Stolen Booty | Retrieve the Shipment of Boots and Telescopic Lens for Gazlowe in… @ 1413:62.6,49.6
do 891 The Guns of Northwatch | Captain Thalo'thas Brightsun of Ratchet wants you to collect 10… @ 1413:61.7,54.8
turnin 891 The Guns of Northwatch | Captain Thalo'thas Brightsun @ 1413:62.3,39.0
turnin 888 Stolen Booty | Gazlowe @ 1413:62.7,36.2
[TAUREN] accept 854 Journey to the Crossroads | Kirge Sternhorn @ 1413:44.9,58.6
accept 878 Tribes at War | Mangletooth @ 1413:44.5,59.3
do 878 Tribes at War | Kill 6 Bristleback Water Seekers, 12 Bristleback Thornweavers and 12… @ 1413:47.3,53.2
do 899 Consumed by Hatred | Bring 60 Bristleback Quilboar Tusks to Mankrik at the Crossroads. @ 1413:47.4,52.6
do 4921 Lost in Battle | Find Mankrik's wife and then return to him in the Crossroads. @ 1413:49.3,50.3
turnin 878 Tribes at War | Mangletooth @ 1413:44.5,59.3
accept 5052 Blood Shards of Agamaggan | Mangletooth @ 1413:44.5,59.3
do 5052 Blood Shards of Agamaggan | Bring a Blood Shard to Mangletooth in Camp Taurajo in the Barrens. @ 1413:47.4,52.6
turnin 5052 Blood Shards of Agamaggan | Mangletooth @ 1413:44.5,59.3
turnin 899 Consumed by Hatred | Mankrik @ 1413:52.0,31.6
turnin 4921 Lost in Battle | Mankrik @ 1413:52.0,31.6
accept 95774 Her Name Is Olgra | Mankrik @ 1413:52.0,31.6
[TAUREN] turnin 854 Journey to the Crossroads | Thork @ 1413:51.5,30.9
accept 868 Egg Hunt | Korran @ 1413:51.1,29.6
turnin 6541 Report to Kadrak | Kadrak @ 1413:48.1,5.4
do 3922 Nugget Slugs | Bring 15 Nugget Slugs to Wenikee Boltbucket in the Barrens. @ 1413:56.3,8.6
turnin 3922 Nugget Slugs | Wenikee Boltbucket @ 1413:49.0,11.2
accept 3923 Rilli Greasygob | Wenikee Boltbucket @ 1413:49.0,11.2
do 876 Serena Bloodfeather | Slay Serena Bloodfeather and return her head to Darsok Swiftdagger at… @ 1413:39.2,12.2
turnin 876 Serena Bloodfeather | Darsok Swiftdagger @ 1413:51.6,30.9
accept 1060 Letter to Jin'Zil | Darsok Swiftdagger @ 1413:51.6,30.9
do 95774 Her Name Is Olgra | Slay quilboars and collect 4 of Olgra's Adornments for Mankrik's… @ 1413:49.6,50.6
turnin 95774 Her Name Is Olgra | Mankrik @ 1413:52.0,31.6
do 868 Egg Hunt | Bring 12 Silithid Eggs and the Digging Claw to Korran at the… @ 1413:44.2,71.3
turnin 868 Egg Hunt | Korran @ 1413:51.1,29.6
[TAUREN,DRUID] note Class quests: A Lesson to Learn (level 16)
[TAUREN,DRUID] accept 26 A Lesson to Learn | Turak Runetotem @ 1456:76.5,27.2
[TAUREN,DRUID] turnin 26 A Lesson to Learn | Dendrite Starblaze @ 1450:56.2,30.6
[TAUREN,DRUID] accept 28 Trial of the Lake | Dendrite Starblaze @ 1450:56.2,30.6
[TAUREN,DRUID] turnin 28 Trial of the Lake | Tajarri @ 1450:36.5,40.1
[TAUREN,DRUID] accept 30 Trial of the Sea Lion | Tajarri @ 1450:36.5,40.1
[TAUREN,DRUID] turnin 30 Trial of the Sea Lion | Dendrite Starblaze @ 1450:56.2,30.6
[TAUREN,DRUID] accept 31 Aquatic Form | Dendrite Starblaze @ 1450:56.2,30.6
[TAUREN,DRUID] turnin 31 Aquatic Form | Turak Runetotem @ 1456:76.5,27.2
[UNDEAD,PALADIN] note Class quests: A Lesson in Divinity (level 12)
[UNDEAD,PALADIN] accept 94427 A Lesson in Divinity | Danitha Morr @ 1420:22.1,44.7
[UNDEAD,PALADIN] turnin 94427 A Lesson in Divinity | Tanis Alderwood @ 1458:65.5,37.5
[UNDEAD,PALADIN] accept 94434 A Lesson in Divinity | Tanis Alderwood @ 1458:65.5,37.5
[UNDEAD,PALADIN] do 94434 A Lesson in Divinity | Bring 10 Linen Cloth to Tanis Alderwood in the Undercity. @ 1458:64.9,9.0
[UNDEAD,PALADIN] turnin 94434 A Lesson in Divinity | Tanis Alderwood @ 1458:65.5,37.5
[UNDEAD,PALADIN] accept 94435 A Lesson in Divinity | Tanis Alderwood @ 1458:65.5,37.5
[UNDEAD,PALADIN] turnin 94435 A Lesson in Divinity | Danitha Morr @ 1420:22.1,44.7
[UNDEAD,PALADIN] accept 94436 A Lesson in Divinity | Danitha Morr @ 1420:22.1,44.7
[UNDEAD,PALADIN] turnin 94436 A Lesson in Divinity | Deathguard Billmuth @ 1420:21.9,44.5
[UNDEAD,PALADIN] accept 94438 A Lesson in Divinity | Deathguard Billmuth @ 1420:21.9,44.5
[UNDEAD,PALADIN] turnin 94438 A Lesson in Divinity | Deathguard Falgan @ 1420:86.4,47.8
[UNDEAD,PALADIN] accept 94440 A Lesson in Divinity | Deathguard Falgan @ 1420:86.4,47.8
[UNDEAD,PALADIN] do 94440 A Lesson in Divinity | Retrieve the Scarlet Crusade Attack Plans from the Scarlet Crusaders… @ 1420:76.2,55.2
[UNDEAD,PALADIN] turnin 94440 A Lesson in Divinity | Deathguard Billmuth @ 1420:21.9,44.5
[UNDEAD,PALADIN] accept 94441 A Lesson in Divinity | Deathguard Billmuth @ 1420:21.9,44.5
[UNDEAD,PALADIN] turnin 94441 A Lesson in Divinity | Danitha Morr @ 1420:22.1,44.7
[SHAMAN] note Class quests: Call of Earth (level 3)
[SHAMAN] accept 92466 Call of Earth | Windshaper Boro @ 2521:42.8,23.4
[SHAMAN] do 92466 Call of Earth | Bring a Signet of Akir to Windshaper Boro. @ 2521:36.8,33.0
[SHAMAN] turnin 92466 Call of Earth | Windshaper Boro @ 2521:42.8,23.6
[SHAMAN] accept 92467 Call of Earth | Windshaper Boro @ 2521:42.8,23.4
[SHAMAN] turnin 92467 Call of Earth | Minor Manifestation of Earth @ 2521:49.7,23.8
[SHAMAN] accept 92468 Call of Earth | Minor Manifestation of Earth @ 2521:49.7,23.8
[SHAMAN] turnin 92468 Call of Earth | Windshaper Boro @ 2521:42.8,23.6
[SHAMAN] accept 1517 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] turnin 1517 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] accept 1520 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] turnin 1520 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] accept 1518 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] turnin 1518 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] accept 1521 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] turnin 1521 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
[ROGUE] note Class quests: Find the Shattered Hand (level 16)
[ROGUE] accept 2378 Find the Shattered Hand | Mennet Carkad @ 1458:83.5,69.1
[ROGUE] turnin 2378 Find the Shattered Hand | Shenthul @ 1454:43.0,53.7
[ROGUE] accept 2379 Zando'zan | Shenthul @ 1454:43.0,53.7
[ROGUE] turnin 2379 Zando'zan | Zando'zan @ 1454:42.7,53.0
[ROGUE] accept 2382 Wrenix of Ratchet | Zando'zan @ 1454:42.7,53.0
[ROGUE] turnin 2382 Wrenix of Ratchet | Wrenix the Wretched @ 1413:63.1,36.3
[ROGUE] accept 2381 Plundering the Plunderers | Wrenix the Wretched @ 1413:63.1,36.3
[ROGUE] turnin 2381 Plundering the Plunderers | Wrenix the Wretched @ 1413:63.1,36.3
[ROGUE] note Class quests: To Orgrimmar! (level 16)
[ROGUE] accept 2380 To Orgrimmar! | Kaplak @ 1411:52.0,43.7
[ROGUE] turnin 2380 To Orgrimmar! | Shenthul @ 1454:43.0,53.7
[ROGUE] accept 2379 Zando'zan | Shenthul @ 1454:43.0,53.7
[ROGUE] turnin 2379 Zando'zan | Zando'zan @ 1454:42.7,53.0
[ROGUE] accept 2382 Wrenix of Ratchet | Zando'zan @ 1454:42.7,53.0
[ROGUE] turnin 2382 Wrenix of Ratchet | Wrenix the Wretched @ 1413:63.1,36.3
[ROGUE] accept 2381 Plundering the Plunderers | Wrenix the Wretched @ 1413:63.1,36.3
[ROGUE] turnin 2381 Plundering the Plunderers | Wrenix the Wretched @ 1413:63.1,36.3
[ROGUE] note Class quests: The Horn of Xelthos (level 1)
[ROGUE] accept 78261 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78261 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78307 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78307 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78676 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78676 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78699 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78699 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[HUNTER,ROGUE,WARRIOR] note Class quests: A Gently Shaken Gift (level 1)
[HUNTER,ROGUE,WARRIOR] accept 8767 A Gently Shaken Gift | Gently Shaken Gift @ 1455:33.5,65.6
[HUNTER,ROGUE,WARRIOR] turnin 8767 A Gently Shaken Gift | Gently Shaken Gift @ 1455:33.5,65.6
[SKYBORNE,DRUID] note Class quests: Moonglade (level 10)
[SKYBORNE,DRUID] accept 94913 Moonglade | Turak Runetotem @ 1456:76.5,27.2
[SKYBORNE,DRUID] turnin 94913 Moonglade | Dendrite Starblaze @ 1450:56.2,30.6
[SKYBORNE,HUNTER] note Class quests: Taming the Beast (level 10)
[SKYBORNE,HUNTER] accept 94978 Taming the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[SKYBORNE,HUNTER] do 94978 Taming the Beast | Use the Taming Rod to tame a Windsong Crawler found near bodies of… @ 2521:52.8,60.3
[SKYBORNE,HUNTER] turnin 94978 Taming the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[SKYBORNE,HUNTER] accept 94979 Taming the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[SKYBORNE,HUNTER] do 94979 Taming the Beast | Use the Taming Rod to tame an Ornery Galestrider in the Gustberry… @ 2521:54.8,72.8
[SKYBORNE,HUNTER] turnin 94979 Taming the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[SKYBORNE,HUNTER] accept 94013 Taming the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[SKYBORNE,HUNTER] do 94013 Taming the Beast | Use the Taming Rod to tame a Vuldren Alpha in the Gustberry Lowlands… @ 2521:57.2,70.5
[SKYBORNE,HUNTER] turnin 94013 Taming the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[SKYBORNE,HUNTER] accept 94050 Training the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[SKYBORNE,HUNTER] turnin 94050 Training the Beast | Quel'dora Quickgale @ 2521:59.6,72.6
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 2983 Call of Fire | Swart @ 1411:54.4,42.6
[SHAMAN] turnin 2983 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 2984 Call of Fire | Narm Skychaser @ 1412:47.4,62.5
[SHAMAN] turnin 2984 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SKYBORNE,SHAMAN] note Class quests: Call of Fire (level 10)
[SKYBORNE,SHAMAN] accept 97243 Call of Fire | Sessaria Skystride @ 2521:58.2,78.4
[SKYBORNE,SHAMAN] turnin 97243 Call of Fire | Olariaan Swiftburn @ 2521:51.2,86.0
[SKYBORNE,SHAMAN] accept 97244 Call of Fire | Olariaan Swiftburn @ 2521:51.2,86.0
[SKYBORNE,SHAMAN] do 97244 Call of Fire | Slay Skypriest Faladiel in the Gustberry Lowlands and collect… @ 2521:64.4,63.7
[SKYBORNE,SHAMAN] turnin 97244 Call of Fire | Olariaan Swiftburn @ 2521:51.2,86.0
[SKYBORNE,SHAMAN] accept 97245 Call of Fire | Olariaan Swiftburn @ 2521:51.2,86.0
[SKYBORNE,SHAMAN] do 97245 Call of Fire | Find the home of Kuramaa in the Shen'dar Highlands, and defeat the… @ 2521:42.4,68.8
[SKYBORNE,SHAMAN] turnin 97245 Call of Fire | Olariaan Swiftburn @ 2521:51.2,86.0
[SKYBORNE,SHAMAN] accept 97257 Call of Fire | Olariaan Swiftburn @ 2521:51.2,86.0
[SKYBORNE,SHAMAN] do 97257 Call of Fire | Wait for Olariaan to begin the ritual at the Brazier of Offering and… @ 2521:51.2,85.9
[SKYBORNE,SHAMAN] turnin 97257 Call of Fire | Sessaria Skystride @ 2521:58.2,78.6
[UNDEAD,PALADIN] note Class quests: Continue Your Training (level 4)
[UNDEAD,PALADIN] accept 91209 Continue Your Training | Aramis Hammerhand @ 1420:31.0,66.2
[UNDEAD,PALADIN] do 91209 Continue Your Training | Follow the road east out of Deathknell to find the town of Brill… @ 1420:60.2,52.4
[UNDEAD,PALADIN] turnin 91209 Continue Your Training | Shari Stilwell @ 1420:60.2,52.4
[UNDEAD,PALADIN] note Class quests: A Second Home (level 8)
[UNDEAD,PALADIN] accept 91282 A Second Home | Shari Stilwell @ 1420:60.2,52.4
[UNDEAD,PALADIN] turnin 91282 A Second Home | Breton Samuels @ 1420:21.8,45.2
[UNDEAD,PALADIN] note Class quests: Murlocs at the Gates (level 7)
[UNDEAD,PALADIN] accept 91285 Murlocs at the Gates | Breton Samuels @ 1420:21.8,45.2
[UNDEAD,PALADIN] do 91285 Murlocs at the Gates | Slay 8 Vile Fin Attackers and 8 Vile Fin Seers and report back to… @ 1420:16.0,55.0
[UNDEAD,PALADIN] turnin 91285 Murlocs at the Gates | Breton Samuels @ 1420:21.8,45.2
[UNDEAD,PALADIN] accept 91294 Touring the Grounds | Breton Samuels @ 1420:21.8,45.2
[UNDEAD,PALADIN] do 91294 Touring the Grounds | Speak to the residents of Bandarion Keep. @ 1420:22.7,44.7
[UNDEAD,PALADIN] turnin 91294 Touring the Grounds | Danitha Morr @ 1420:22.1,44.7
[UNDEAD,PALADIN] accept 91316 Making Repairs | Jorin Croge @ 1420:22.7,44.7
[UNDEAD,PALADIN] do 91316 Making Repairs | Collect 12 pieces of Sturdy Lumber from Shadowvale in Tirisfal Glades. @ 1420:10.0,66.4
[UNDEAD,PALADIN] turnin 91316 Making Repairs | Jorin Croge @ 1420:22.7,44.7
[UNDEAD,PALADIN] accept 91317 The Tarnished | Danitha Morr @ 1420:22.1,44.7
[UNDEAD,PALADIN] do 91317 The Tarnished | Slay 8 Tarnished Drudges, 6 Tarnished Zealots, and collect the head… @ 1420:13.0,64.0
[UNDEAD,PALADIN] turnin 91317 The Tarnished | Danitha Morr @ 1420:22.1,44.7
[UNDEAD,PALADIN] accept 95803 A Token of Good Faith | Danitha Morr @ 1420:22.1,44.7
[UNDEAD,PALADIN] turnin 95803 A Token of Good Faith | Lady Sylvanas Windrunner @ 1458:58.0,91.8
[SHAMAN] note Class quests: Earth Sapta (level 4)
[SHAMAN] accept 1462 Earth Sapta | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] turnin 1462 Earth Sapta | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] note Class quests: Earth Sapta (level 4)
[SHAMAN] accept 1463 Earth Sapta | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] turnin 1463 Earth Sapta | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] note Class quests: Fire Sapta (level 10)
[SHAMAN] accept 1464 Fire Sapta | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] turnin 1464 Fire Sapta | Telf Joolam @ 1411:38.5,59.0
[WARLOCK] note Class quests: Piercing the Veil (level 1)
[WARLOCK] accept 1470 Piercing the Veil | Venya Marthand @ 1420:31.0,66.4
[WARLOCK] do 1470 Piercing the Veil | Bring Venya Marthand 3 Rattlecage Skulls. @ 1420:32.9,61.6
[WARLOCK] turnin 1470 Piercing the Veil | Venya Marthand @ 1420:31.0,66.4
[WARLOCK] note Class quests: Halgar's Summons (level 10)
[WARLOCK] accept 1478 Halgar's Summons | Ageron Kargal @ 1420:61.6,52.7
[WARLOCK] turnin 1478 Halgar's Summons | Carendin Halgar @ 1458:85.1,26.0
[UNDEAD,WARLOCK] accept 1473 Creature of the Void | Carendin Halgar @ 1458:85.1,26.0
[UNDEAD,WARLOCK] do 1473 Creature of the Void | Recover Egalin's Grimoire and bring it to Carendin Halgar in the… @ 1420:51.1,67.6
[UNDEAD,WARLOCK] turnin 1473 Creature of the Void | Carendin Halgar @ 1458:85.1,26.0
[UNDEAD,WARLOCK] accept 1471 The Binding | Carendin Halgar @ 1458:85.1,26.0
[UNDEAD,WARLOCK] turnin 1471 The Binding | Carendin Halgar @ 1458:85.1,26.0
[WARLOCK] note Class quests: Vile Familiars (level 1)
[WARLOCK] accept 1485 Vile Familiars | Ruzan @ 1411:42.6,69.0
[WARLOCK] do 1485 Vile Familiars | Bring 6 Vile Familiar Heads to Ruzan. @ 1411:44.2,55.3
[WARLOCK] turnin 1485 Vile Familiars | Ruzan @ 1411:42.6,69.0
[WARLOCK] accept 1499 Vile Familiars | Ruzan @ 1411:42.6,69.0
[WARLOCK] turnin 1499 Vile Familiars | Zureetha Fargaze @ 1411:42.9,69.2
[WARRIOR] note Class quests: Veteran Uzzek (level 10)
[WARRIOR] accept 1505 Veteran Uzzek | Krang Stonehoof @ 1412:48.4,63.7
[WARRIOR] turnin 1505 Veteran Uzzek | Uzzek @ 1413:61.4,21.1
[WARRIOR] accept 1498 Path of Defense | Uzzek @ 1413:61.4,21.1
[WARRIOR] do 1498 Path of Defense | Bring 5 Singed Scales to Uzzek at Far Watch Post in the Barrens. @ 1411:40.2,28.1
[WARRIOR] turnin 1498 Path of Defense | Uzzek @ 1413:61.4,21.1
[WARRIOR] accept 1502 Thun'grim Firegaze | Uzzek @ 1413:61.4,21.1
[WARRIOR] turnin 1502 Thun'grim Firegaze | Thun'grim Firegaze @ 1413:57.2,30.3
[WARRIOR] accept 1503 Forged Steel | Thun'grim Firegaze @ 1413:57.2,30.3
[WARRIOR] do 1503 Forged Steel | Bring the Forged Steel Bars to Thun'grim Firegaze in the Barrens. @ 1413:55.0,26.6
[WARRIOR] turnin 1503 Forged Steel | Thun'grim Firegaze @ 1413:57.2,30.3
[WARLOCK] note Class quests: Gan'rul's Summons (level 10)
[WARLOCK] accept 1506 Gan'rul's Summons | Ophek @ 1411:54.4,41.3
[WARLOCK] turnin 1506 Gan'rul's Summons | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] accept 1501 Creature of the Void | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] do 1501 Creature of the Void | Retrieve the Tablet of Verga for Gan'rul Bloodeye in Orgrimmar. @ 1411:51.6,9.8
[WARLOCK] turnin 1501 Creature of the Void | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] accept 1504 The Binding | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] turnin 1504 The Binding | Gan'rul Bloodeye @ 1454:48.2,45.3
[SHAMAN] note Class quests: Call of Earth (level 4)
[SHAMAN] accept 1516 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] do 1516 Call of Earth | Bring 2 Felstalker Hooves to Canaga Earthcaller in the Valley of… @ 1411:44.3,54.2
[SHAMAN] turnin 1516 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] accept 92467 Call of Earth | Windshaper Boro @ 2521:42.8,23.4
[SHAMAN] turnin 92467 Call of Earth | Minor Manifestation of Earth @ 2521:49.7,23.8
[SHAMAN] accept 92468 Call of Earth | Minor Manifestation of Earth @ 2521:49.7,23.8
[SHAMAN] turnin 92468 Call of Earth | Windshaper Boro @ 2521:42.8,23.6
[SHAMAN] accept 1517 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] turnin 1517 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] accept 1520 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] turnin 1520 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] accept 1518 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] turnin 1518 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[SHAMAN] accept 1521 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] turnin 1521 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
[TAUREN,SHAMAN] note Class quests: Call of Earth (level 4)
[TAUREN,SHAMAN] accept 1519 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
[TAUREN,SHAMAN] do 1519 Call of Earth | Bring 2 applications of Ritual Salve to Seer Ravenfeather in Camp… @ 1412:58.4,76.7
[TAUREN,SHAMAN] turnin 1519 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
[TAUREN,SHAMAN] accept 92467 Call of Earth | Windshaper Boro @ 2521:42.8,23.4
[TAUREN,SHAMAN] turnin 92467 Call of Earth | Minor Manifestation of Earth @ 2521:49.7,23.8
[TAUREN,SHAMAN] accept 92468 Call of Earth | Minor Manifestation of Earth @ 2521:49.7,23.8
[TAUREN,SHAMAN] turnin 92468 Call of Earth | Windshaper Boro @ 2521:42.8,23.6
[TAUREN,SHAMAN] accept 1517 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[TAUREN,SHAMAN] turnin 1517 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[TAUREN,SHAMAN] accept 1520 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
[TAUREN,SHAMAN] turnin 1520 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[TAUREN,SHAMAN] accept 1518 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[TAUREN,SHAMAN] turnin 1518 Call of Earth | Canaga Earthcaller @ 1411:42.4,69.2
[TAUREN,SHAMAN] accept 1521 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[TAUREN,SHAMAN] turnin 1521 Call of Earth | Seer Ravenfeather @ 1412:44.4,76.8
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 1522 Call of Fire | Searn Firewarder @ 1454:38.0,37.7
[SHAMAN] turnin 1522 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 1523 Call of Fire | Beram Skychaser @ 1456:22.0,18.8
[SHAMAN] turnin 1523 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] accept 1524 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[SHAMAN] turnin 1524 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1525 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Telf Joolam in Durotar. @ 1411:52.7,25.4
[SHAMAN] turnin 1525 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] accept 1526 Call of Fire | Telf Joolam @ 1411:38.5,59.0
[SHAMAN] do 1526 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[SHAMAN] turnin 1526 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] accept 1527 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[SHAMAN] turnin 1527 Call of Fire | Kranal Fiss @ 1413:56.0,19.9
[ORC,TAUREN,TROLL,SHAMAN] note Class quests: Grant's Shield (level 18)
[ORC,TAUREN,TROLL,SHAMAN] accept 79362 Grant's Shield | Bath'rah the Windwatcher @ 1416:80.5,66.9
[ORC,TAUREN,TROLL,SHAMAN] do 79362 Grant's Shield | Find Grant's Mace on one of the skeletons in Raven Hill Cemetery then… @ 1431:21.3,42.9
[ORC,TAUREN,TROLL,SHAMAN] turnin 79362 Grant's Shield | Bath'rah the Windwatcher @ 1416:80.5,66.9
[ORC,TAUREN,TROLL,SHAMAN] note Class quests: Silvia's Sword (level 18)
[ORC,TAUREN,TROLL,SHAMAN] accept 79363 Silvia's Sword | Bath'rah the Windwatcher @ 1416:80.5,66.9
[ORC,TAUREN,TROLL,SHAMAN] do 79363 Silvia's Sword | Defeat 7 Defias Night Blades and 7 Defias Enchanters in Addle's Stead… @ 1431:24.0,72.1
[ORC,TAUREN,TROLL,SHAMAN] turnin 79363 Silvia's Sword | Bath'rah the Windwatcher @ 1416:80.5,66.9
[TROLL,PRIEST] note Class quests: In Favor of Spirituality (level 5)
[TROLL,PRIEST] accept 5649 In Favor of Spirituality | Ken'jai @ 1411:42.4,68.8
[TROLL,PRIEST] turnin 5649 In Favor of Spirituality | Tai'jin @ 1411:54.3,42.9
[TROLL,PRIEST] accept 5648 Garments of Spirituality | Tai'jin @ 1411:54.3,42.9
[TROLL,PRIEST] do 5648 Garments of Spirituality | Find Grunt Kor'ja and heal her wounds using Lesser Heal (Rank 2)… @ 1411:53.1,46.5
[TROLL,PRIEST] turnin 5648 Garments of Spirituality | Tai'jin @ 1411:54.3,42.9
[UNDEAD,PRIEST] note Class quests: In Favor of Darkness (level 5)
[UNDEAD,PRIEST] accept 5651 In Favor of Darkness | Dark Cleric Duesten @ 1420:31.1,66.0
[UNDEAD,PRIEST] turnin 5651 In Favor of Darkness | Dark Cleric Beryl @ 1420:61.6,52.2
[UNDEAD,PRIEST] accept 5650 Garments of Darkness | Dark Cleric Beryl @ 1420:61.6,52.2
[UNDEAD,PRIEST] do 5650 Garments of Darkness | Find Deathguard Kel and heal his wounds using Lesser Heal (Rank 2)… @ 1420:59.2,46.5
[UNDEAD,PRIEST] turnin 5650 Garments of Darkness | Dark Cleric Beryl @ 1420:61.6,52.2
[TROLL,PRIEST] note Class quests: Hex of Weakness (level 10)
[TROLL,PRIEST] accept 5652 Hex of Weakness | Ur'kyo @ 1454:35.6,87.8
[TROLL,PRIEST] turnin 5652 Hex of Weakness | Ur'kyo @ 1454:35.6,87.8
[TROLL,PRIEST] note Class quests: Hex of Weakness (level 10)
[TROLL,PRIEST] accept 5654 Hex of Weakness | Var'jun @ 1412:46.2,62.3
[TROLL,PRIEST] turnin 5654 Hex of Weakness | Ur'kyo @ 1454:35.6,87.8
[TROLL,PRIEST] note Class quests: Hex of Weakness (level 10)
[TROLL,PRIEST] accept 5655 Hex of Weakness | Tai'jin @ 1411:54.3,42.9
[TROLL,PRIEST] turnin 5655 Hex of Weakness | Ur'kyo @ 1454:35.6,87.8
[TROLL,PRIEST] note Class quests: Hex of Weakness (level 10)
[TROLL,PRIEST] accept 5656 Hex of Weakness | Father Lankester @ 1458:49.1,14.6
[TROLL,PRIEST] turnin 5656 Hex of Weakness | Ur'kyo @ 1454:35.6,87.8
[TROLL,PRIEST] note Class quests: Hex of Weakness (level 10)
[TROLL,PRIEST] accept 5657 Hex of Weakness | Ken'jai @ 1411:42.4,68.8
[TROLL,PRIEST] turnin 5657 Hex of Weakness | Ur'kyo @ 1454:35.6,87.8
[UNDEAD,PRIEST] note Class quests: Touch of Weakness (level 10)
[UNDEAD,PRIEST] accept 5658 Touch of Weakness | Father Lankester @ 1458:49.1,14.6
[UNDEAD,PRIEST] turnin 5658 Touch of Weakness | Aelthalyste @ 1458:49.3,17.1
[UNDEAD,PRIEST] note Class quests: Touch of Weakness (level 10)
[UNDEAD,PRIEST] accept 5660 Touch of Weakness | Tai'jin @ 1411:54.3,42.9
[UNDEAD,PRIEST] turnin 5660 Touch of Weakness | Aelthalyste @ 1458:49.3,17.1
[UNDEAD,PRIEST] note Class quests: Touch of Weakness (level 10)
[UNDEAD,PRIEST] accept 5661 Touch of Weakness | Miles Welsh @ 1456:25.3,15.3
[UNDEAD,PRIEST] turnin 5661 Touch of Weakness | Aelthalyste @ 1458:49.3,17.1
[UNDEAD,PRIEST] note Class quests: Touch of Weakness (level 10)
[UNDEAD,PRIEST] accept 5662 Touch of Weakness | Ur'kyo @ 1454:35.6,87.8
[UNDEAD,PRIEST] turnin 5662 Touch of Weakness | Aelthalyste @ 1458:49.3,17.1
[UNDEAD,PRIEST] note Class quests: Touch of Weakness (level 10)
[UNDEAD,PRIEST] accept 5663 Touch of Weakness | Dark Cleric Beryl @ 1420:61.6,52.2
[UNDEAD,PRIEST] turnin 5663 Touch of Weakness | Aelthalyste @ 1458:49.3,17.1
[UNDEAD,PALADIN] note Class quests: Diplomatic Incident (level 18)
[UNDEAD,PALADIN] accept 91858 Diplomatic Incident | Danitha Morr @ 1420:22.1,44.7
[UNDEAD,PALADIN] turnin 91858 Diplomatic Incident | Trevan Rol @ 1421:43.4,41.0
[UNDEAD,PALADIN] accept 91859 A Curious Pair | Trevan Rol @ 1421:43.4,41.0
[UNDEAD,PALADIN] turnin 91859 A Curious Pair | Deathguard Baldren @ 1421:45.8,41.8
[UNDEAD,PALADIN] accept 91860 A Grim Fate | Deathguard Baldren @ 1421:45.8,41.8
[UNDEAD,PALADIN] do 91860 A Grim Fate | Investigate Fenris Isle to the east and learn the fate of the Earthen… @ 1421:65.0,34.2
[UNDEAD,PALADIN] turnin 91860 A Grim Fate | Charred Remains @ 1421:65.0,34.2
[UNDEAD,PALADIN] accept 91861 Into Fenris Keep | Charred Remains @ 1421:65.0,34.2
[UNDEAD,PALADIN] turnin 91861 Into Fenris Keep | Lumina Windsinger @ 1421:65.7,29.7
[UNDEAD,PALADIN] accept 91862 Lumina Windsinger | Lumina Windsinger @ 1421:65.6,23.2
[UNDEAD,PALADIN] do 91862 Lumina Windsinger | Retrieve the Fenris Isle Key from the Rot Hide Gnolls and use it to… @ 1421:65.7,24.0
[UNDEAD,PALADIN] turnin 91862 Lumina Windsinger | Lumina Windsinger @ 1421:66.2,24.1
[UNDEAD,PALADIN] accept 96204 The Windshaper's Wrath | Lumina Windsinger @ 1421:65.6,23.2
[UNDEAD,PALADIN] do 96204 The Windshaper's Wrath | Accompany Lumina Windsinger and help her escape Fenris Keep. @ 1421:65.7,27.3
[UNDEAD,PALADIN] turnin 96204 The Windshaper's Wrath | Lumina Windsinger @ 1421:43.2,41.0
[UNDEAD,PALADIN] accept 95034 The Debt | Lumina Windsinger @ 1421:43.2,41.0
[UNDEAD,PALADIN] do 95034 The Debt | Speak with Lumina Windsinger in the Sepulcher. @ 1421:43.2,41.0
[UNDEAD,PALADIN] turnin 95034 The Debt | Lumina Windsinger @ 1421:43.2,41.0
[UNDEAD,PALADIN] accept 95036 A Moon-Kissed Blade | Lumina Windsinger @ 1421:43.2,41.0
[UNDEAD,PALADIN] turnin 95036 A Moon-Kissed Blade | Trevan Rol @ 1421:43.4,41.0
[UNDEAD,PALADIN] accept 95111 An Underrated Talent | Trevan Rol @ 1421:43.4,41.0
[UNDEAD,PALADIN] turnin 95111 An Underrated Talent | Ott @ 1424:60.4,26.2
[UNDEAD,PALADIN] accept 95125 Ott's Masterwork | Ott @ 1424:60.4,26.2
[UNDEAD,PALADIN] do 95125 Ott's Masterwork | Watch as Ott forges your blade. @ 1424:60.4,26.2
[UNDEAD,PALADIN] turnin 95125 Ott's Masterwork | Ott @ 1424:60.4,26.2
[UNDEAD,PALADIN] accept 95126 The Moonsilver Blade | Ott @ 1424:60.4,26.2
[UNDEAD,PALADIN] turnin 95126 The Moonsilver Blade | Trevan Rol @ 1421:43.4,41.0
[UNDEAD,PALADIN] accept 95140 Old Fire-Eye | Lumina Windsinger @ 1421:43.2,41.0
[UNDEAD,PALADIN] do 95140 Old Fire-Eye | Use the Moonsilver Blade to destroy Old Fire-Eye in Silverpine Forest. @ 1421:49.2,85.8
[UNDEAD,PALADIN] turnin 95140 Old Fire-Eye | Lumina Windsinger @ 1421:43.2,41.0
[WARRIOR] note Class quests: Speak with Dillinger (level 10)
[WARRIOR] accept 1818 Speak with Dillinger | Austil de Mon @ 1420:61.9,52.5
[WARRIOR] turnin 1818 Speak with Dillinger | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] accept 1819 Ulag the Cleaver | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] turnin 1819 Ulag the Cleaver | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] accept 1820 Speak with Coleman | Deathguard Dillinger @ 1420:58.2,51.5
[WARRIOR] turnin 1820 Speak with Coleman | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] accept 1821 Agamand Heirlooms | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] do 1821 Agamand Heirlooms | Bring Coleman Farthing the Agamand Family Axe, the Agamand Family… @ 1420:52.7,27.0
[WARRIOR] turnin 1821 Agamand Heirlooms | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] accept 1822 Heirloom Weapon | Coleman Farthing @ 1420:61.7,52.3
[WARRIOR] turnin 1822 Heirloom Weapon | Coleman Farthing @ 1420:61.7,52.3
[TAUREN,DRUID] note Class quests: Moonglade (level 10)
[TAUREN,DRUID] accept 5922 Moonglade | Turak Runetotem @ 1456:76.5,27.2
[TAUREN,DRUID] turnin 5922 Moonglade | Dendrite Starblaze @ 1450:56.2,30.6
[TAUREN,DRUID] accept 5930 Great Bear Spirit | Dendrite Starblaze @ 1450:56.2,30.6
[TAUREN,DRUID] turnin 5930 Great Bear Spirit | Dendrite Starblaze @ 1450:56.2,30.6
[TAUREN,DRUID] accept 5932 Back to Thunder Bluff | Dendrite Starblaze @ 1450:56.2,30.6
[TAUREN,DRUID] turnin 5932 Back to Thunder Bluff | Turak Runetotem @ 1456:76.5,27.2
[TAUREN,DRUID] accept 6002 Body and Heart | Turak Runetotem @ 1456:76.5,27.2
[TAUREN,DRUID] turnin 6002 Body and Heart | Turak Runetotem @ 1456:76.5,27.2
[TAUREN,DRUID] note Class quests: Heeding the Call (level 10)
[TAUREN,DRUID] accept 5926 Heeding the Call | Gennia Runetotem @ 1412:47.5,63.0
[TAUREN,DRUID] turnin 5926 Heeding the Call | Turak Runetotem @ 1456:76.5,27.2
[TAUREN,DRUID] note Class quests: Heeding the Call (level 10)
[TAUREN,DRUID] accept 5927 Heeding the Call | Gart Mistrunner @ 1412:44.6,76.5
[TAUREN,DRUID] turnin 5927 Heeding the Call | Turak Runetotem @ 1456:76.5,27.2
[TAUREN,DRUID] note Class quests: Heeding the Call (level 10)
[TAUREN,DRUID] accept 5928 Heeding the Call | Innkeeper Pala @ 1456:45.8,64.7
[TAUREN,DRUID] turnin 5928 Heeding the Call | Turak Runetotem @ 1456:76.5,27.2
[SKYBORNE,WARRIOR] note Class quests: The Skybreaker Bulwark (level 10)
[SKYBORNE,WARRIOR] accept 94003 The Skybreaker Bulwark | Seena Skybreaker @ 2521:59.8,72.8
[SKYBORNE,WARRIOR] do 94003 The Skybreaker Bulwark | Reclaim the Skybreaker Bulwark from Zaal Stormshield at the Shrine of… @ 2521:56.6,50.4
[SKYBORNE,WARRIOR] turnin 94003 The Skybreaker Bulwark | Seena Skybreaker @ 2521:59.8,72.8
[SKYBORNE,DRUID] note Class quests: The Great Ursera Spirit (level 10)
[SKYBORNE,DRUID] accept 94006 The Great Ursera Spirit | Lotheluum Starbreeze @ 2521:64.0,75.0
[SKYBORNE,DRUID] turnin 94006 The Great Ursera Spirit | Urs'endris @ 2521:69.8,61.6
[SKYBORNE,DRUID] accept 94638 Strength and Mercy | Urs'endris @ 2521:69.8,61.4
[SKYBORNE,DRUID] do 94638 Strength and Mercy | Find and kill Ur'endra in the Shen'dar Highlands. @ 2521:54.0,65.4
[SKYBORNE,DRUID] turnin 94638 Strength and Mercy | Urs'endris @ 2521:69.8,61.6
[SKYBORNE,HUNTER] note Class quests: Taming the Beast (level 10)
[SKYBORNE,HUNTER] accept 94007 Taming the Beast | Elayaa Easewind @ 2521:45.3,44.2
[SKYBORNE,HUNTER] turnin 94007 Taming the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[ORC,ROGUE] note Class quests: Therzok (level 10)
[ORC,ROGUE] accept 1859 Therzok | Kaplak @ 1411:52.0,43.7
[ORC,ROGUE] turnin 1859 Therzok | Therzok @ 1454:42.7,53.5
[ORC,ROGUE] accept 1963 The Shattered Hand | Therzok @ 1454:42.7,53.5
[ORC,ROGUE] do 1963 The Shattered Hand | Kill Tazan and bring his Satchel to Therzok in the Cleft of Shadow in… @ 1413:63.1,44.3
[ORC,ROGUE] turnin 1963 The Shattered Hand | Therzok @ 1454:42.7,53.5
[ORC,ROGUE] accept 1858 The Shattered Hand | Therzok @ 1454:42.7,53.5
[ORC,ROGUE] turnin 1858 The Shattered Hand | Therzok @ 1454:42.7,53.5
[TROLL,UNDEAD,MAGE] note Class quests: Speak with Anastasia (level 10)
[TROLL,UNDEAD,MAGE] accept 1881 Speak with Anastasia | Cain Firesong @ 1420:62.0,52.5
[TROLL,UNDEAD,MAGE] turnin 1881 Speak with Anastasia | Anastasia Hartwell @ 1458:85.1,10.0
[TROLL,UNDEAD,MAGE] accept 1882 The Balnir Farmstead | Anastasia Hartwell @ 1458:85.1,10.0
[TROLL,UNDEAD,MAGE] do 1882 The Balnir Farmstead | Bring Balnir Snapdragons to Anastasia Hartwell in the Mage Quarter of… @ 1420:77.6,62.0
[TROLL,UNDEAD,MAGE] turnin 1882 The Balnir Farmstead | Anastasia Hartwell @ 1458:85.1,10.0
[MAGE] note Class quests: Speak with Un'thuwa (level 10)
[MAGE] accept 1883 Speak with Un'thuwa | Uthel'nay @ 1454:39.2,86.3
[MAGE] turnin 1883 Speak with Un'thuwa | Un'Thuwa @ 1411:56.3,75.1
[ORC,TROLL,UNDEAD,MAGE] accept 1884 Ju-Ju Heaps | Un'Thuwa @ 1411:56.3,75.1
[ORC,TROLL,UNDEAD,MAGE] do 1884 Ju-Ju Heaps | Destroy 4 Ju-Ju Heaps, then return to Un'thuwa in Sen'jin Village. @ 1411:67.8,83.4
[ORC,TROLL,UNDEAD,MAGE] turnin 1884 Ju-Ju Heaps | Un'Thuwa @ 1411:56.3,75.1
[UNDEAD,ROGUE] note Class quests: Mennet Carkad (level 10)
[UNDEAD,ROGUE] accept 1885 Mennet Carkad | Marion Call @ 1420:61.8,52.0
[UNDEAD,ROGUE] turnin 1885 Mennet Carkad | Mennet Carkad @ 1458:83.5,69.1
[UNDEAD,ROGUE] accept 1886 The Deathstalkers | Mennet Carkad @ 1458:83.5,69.1
[UNDEAD,ROGUE] do 1886 The Deathstalkers | Get Astor's Letter of Introduction and return it to Mennet Carkad in… @ 1421:49.7,32.2
[UNDEAD,ROGUE] turnin 1886 The Deathstalkers | Mennet Carkad @ 1458:83.5,69.1
[UNDEAD,ROGUE] accept 1898 The Deathstalkers | Mennet Carkad @ 1458:83.5,69.1
[UNDEAD,ROGUE] turnin 1898 The Deathstalkers | Andron Gant @ 1458:54.8,76.3
[UNDEAD,ROGUE] accept 1899 The Deathstalkers | Andron Gant @ 1458:54.8,76.3
[UNDEAD,ROGUE] do 1899 The Deathstalkers | Bring Andron's Ledger to Mennet Carkad in the Rogues' Quarter of… @ 1458:55.4,77.0
[UNDEAD,ROGUE] turnin 1899 The Deathstalkers | Mennet Carkad @ 1458:83.5,69.1
[UNDEAD,ROGUE] accept 1978 The Deathstalkers | Mennet Carkad @ 1458:83.5,69.1
[UNDEAD,ROGUE] turnin 1978 The Deathstalkers | Varimathras @ 1458:56.2,92.2
[TROLL,UNDEAD,MAGE] note Class quests: Report to Anastasia (level 15)
[TROLL,UNDEAD,MAGE] accept 1959 Report to Anastasia | Uthel'nay @ 1454:39.2,86.3
[TROLL,UNDEAD,MAGE] turnin 1959 Report to Anastasia | Anastasia Hartwell @ 1458:85.1,10.0
[TROLL,UNDEAD,MAGE] accept 1960 Investigate the Alchemist Shop | Anastasia Hartwell @ 1458:85.1,10.0
[TROLL,UNDEAD,MAGE] do 1960 Investigate the Alchemist Shop | Obtain a Cantation of Manifestation and a Chest of Containment… @ 1458:85.7,10.1
[TROLL,UNDEAD,MAGE] turnin 1960 Investigate the Alchemist Shop | Anastasia Hartwell @ 1458:85.1,10.0
[TROLL,UNDEAD,MAGE] accept 1961 Gathering Materials | Anastasia Hartwell @ 1458:85.1,10.0
[TROLL,UNDEAD,MAGE] do 1961 Gathering Materials | Bring 10 Linen Cloth and 6 Dalaran Mana Gems to Josef Gregorian. @ 1458:64.9,9.0
[TROLL,UNDEAD,MAGE] turnin 1961 Gathering Materials | Josef Gregorian @ 1458:70.8,30.7
[TROLL,UNDEAD,MAGE] accept 1962 Spellfire Robes | Josef Gregorian @ 1458:70.8,30.7
[TROLL,UNDEAD,MAGE] turnin 1962 Spellfire Robes | Josef Gregorian @ 1458:70.8,30.7
[TAUREN,HUNTER] note Class quests: Taming the Beast (level 10)
[TAUREN,HUNTER] accept 6061 Taming the Beast | Yaw Sharpmane @ 1412:46.9,59.6
[TAUREN,HUNTER] turnin 6061 Taming the Beast | Yaw Sharpmane @ 1412:46.9,59.6
[TAUREN,HUNTER] accept 6087 Taming the Beast | Yaw Sharpmane @ 1412:46.9,59.6
[TAUREN,HUNTER] turnin 6087 Taming the Beast | Yaw Sharpmane @ 1412:46.9,59.6
[TAUREN,HUNTER] accept 6088 Taming the Beast | Yaw Sharpmane @ 1412:46.9,59.6
[TAUREN,HUNTER] turnin 6088 Taming the Beast | Yaw Sharpmane @ 1412:46.9,59.6
[TAUREN,HUNTER] accept 6089 Training the Beast | Yaw Sharpmane @ 1412:46.9,59.6
[TAUREN,HUNTER] turnin 6089 Training the Beast | Holt Thunderhorn @ 1456:57.3,89.8
[ORC,TROLL,HUNTER] note Class quests: Taming the Beast (level 10)
[ORC,TROLL,HUNTER] accept 6062 Taming the Beast | Thotar @ 1411:51.9,43.5
[ORC,TROLL,HUNTER] turnin 6062 Taming the Beast | Thotar @ 1411:51.9,43.5
[ORC,TROLL,HUNTER] accept 6083 Taming the Beast | Thotar @ 1411:51.9,43.5
[ORC,TROLL,HUNTER] turnin 6083 Taming the Beast | Thotar @ 1411:51.9,43.5
[ORC,TROLL,HUNTER] accept 6082 Taming the Beast | Thotar @ 1411:51.9,43.5
[ORC,TROLL,HUNTER] turnin 6082 Taming the Beast | Thotar @ 1411:51.9,43.5
[ORC,TROLL,HUNTER] accept 6081 Training the Beast | Thotar @ 1411:51.9,43.5
[ORC,TROLL,HUNTER] turnin 6081 Training the Beast | Ormak Grimshot @ 1454:66.0,18.5
[TAUREN,HUNTER] note Class quests: The Hunter's Path (level 10)
[TAUREN,HUNTER] accept 6065 The Hunter's Path | Kary Thunderhorn @ 1456:58.5,88.3
[TAUREN,HUNTER] turnin 6065 The Hunter's Path | Yaw Sharpmane @ 1412:46.9,59.6
[TAUREN,HUNTER] note Class quests: The Hunter's Path (level 10)
[TAUREN,HUNTER] accept 6066 The Hunter's Path | Lanka Farshot @ 1412:44.0,76.3
[TAUREN,HUNTER] turnin 6066 The Hunter's Path | Yaw Sharpmane @ 1412:46.9,59.6
[TAUREN,HUNTER] note Class quests: The Hunter's Path (level 10)
[TAUREN,HUNTER] accept 6067 The Hunter's Path | Thotar @ 1411:51.9,43.5
[TAUREN,HUNTER] turnin 6067 The Hunter's Path | Yaw Sharpmane @ 1412:46.9,59.6
[ORC,TROLL,HUNTER] note Class quests: The Hunter's Path (level 10)
[ORC,TROLL,HUNTER] accept 6068 The Hunter's Path | Jen'shan @ 1411:42.8,69.3
[ORC,TROLL,HUNTER] turnin 6068 The Hunter's Path | Thotar @ 1411:51.9,43.5
[ORC,TROLL,HUNTER] note Class quests: The Hunter's Path (level 10)
[ORC,TROLL,HUNTER] accept 6069 The Hunter's Path | Sian'dur @ 1454:68.0,17.8
[ORC,TROLL,HUNTER] turnin 6069 The Hunter's Path | Thotar @ 1411:51.9,43.5
[ORC,TROLL,HUNTER] note Class quests: The Hunter's Path (level 10)
[ORC,TROLL,HUNTER] accept 6070 The Hunter's Path | Sian'dur @ 1454:68.0,17.8
[ORC,TROLL,HUNTER] turnin 6070 The Hunter's Path | Thotar @ 1411:51.9,43.5
[UNDEAD,ROGUE] note Class quests: Fenwick Thatros (level 16)
[UNDEAD,ROGUE] accept 1998 Fenwick Thatros | Mennet Carkad @ 1458:83.5,69.1
[UNDEAD,ROGUE] do 1998 Fenwick Thatros | Kill Fenwick Thatros and bring his head back to Mennet Carkad in the… @ 1421:59.6,33.9
[UNDEAD,ROGUE] turnin 1998 Fenwick Thatros | Mennet Carkad @ 1458:83.5,69.1
[UNDEAD,ROGUE] accept 1999 Tools of the Trade | Mennet Carkad @ 1458:83.5,69.1
[UNDEAD,ROGUE] do 1999 Tools of the Trade | Find the Dalaran Status Report and return it to Mennet Carkad in the… @ 1421:63.7,65.2
[UNDEAD,ROGUE] turnin 1999 Tools of the Trade | Mennet Carkad @ 1458:83.5,69.1
[TAUREN,DRUID] note Class quests: Lessons Anew (level 14)
[TAUREN,DRUID] accept 6126 Lessons Anew | Turak Runetotem @ 1456:76.5,27.2
[TAUREN,DRUID] turnin 6126 Lessons Anew | Dendrite Starblaze @ 1450:56.2,30.6
[TAUREN,DRUID] accept 6127 The Principal Source | Dendrite Starblaze @ 1450:56.2,30.6
[TAUREN,DRUID] turnin 6127 The Principal Source | Tonga Runetotem @ 1413:52.3,31.9
[TAUREN,DRUID] accept 6128 Gathering the Cure | Tonga Runetotem @ 1413:52.3,31.9
[TAUREN,DRUID] do 6128 Gathering the Cure | Bring 5 Earthroot and 5 Kodo Horns to Tonga Runetotem at the… @ 1413:56.2,40.1
[TAUREN,DRUID] turnin 6128 Gathering the Cure | Tonga Runetotem @ 1413:52.3,31.9
[TAUREN,DRUID] accept 6129 Curing the Sick | Tonga Runetotem @ 1413:52.3,31.9
[TAUREN,DRUID] turnin 6129 Curing the Sick | Dendrite Starblaze @ 1450:56.2,30.6
[TAUREN,DRUID] accept 6130 Power over Poison | Dendrite Starblaze @ 1450:56.2,30.6
[TAUREN,DRUID] turnin 6130 Power over Poison | Turak Runetotem @ 1456:76.5,27.2
note Travel to Stonetalon Mountains
learnflight 29 Learn the flight point: Sun Rock Retreat, Stonetalon Mountains @ 1442:45.2,59.9
turnin 1483 Ziz Fizziks | Ziz Fizziks @ 1442:59.0,62.6
accept 1093 Super Reaper 6000 | Ziz Fizziks @ 1442:59.0,62.6
accept 6562 Trouble in the Deeps | Tsunaman @ 1442:47.4,64.2
accept 6461 Blood Feeders | Xen'Zilla @ 1442:71.2,95.0
turnin 1060 Letter to Jin'Zil | Witch Doctor Jin'Zil @ 1442:74.5,97.9
do 6461 Blood Feeders | Xen'zilla at Malaka'Jin needs you to kill 10 Deepmoss Creepers and 7… @ 1442:54.7,72.8
turnin 6461 Blood Feeders | Xen'Zilla @ 1442:71.2,95.0
do 1093 Super Reaper 6000 | Get the Super Reaper 6000 Blueprints for Ziz Fizziks in the… @ 1442:67.1,52.4
turnin 1093 Super Reaper 6000 | Ziz Fizziks @ 1442:59.0,62.6
accept 1094 Further Instructions | Ziz Fizziks @ 1442:59.0,62.6
note Travel to Orgrimmar
learnflight 23 Learn the flight point: Orgrimmar, Durotar @ 1454:45.3,63.7
[ORC,TROLL] turnin 6384 Ride to Orgrimmar | Innkeeper Gryshka @ 1454:54.1,68.4
[ORC,TROLL] accept 6385 Doras the Wind Rider Master | Innkeeper Gryshka @ 1454:54.1,68.4
accept 8803 A Festive Gift | Festive Gift @ 1454:52.4,69.3
turnin 8803 A Festive Gift | Festive Gift @ 1454:52.4,69.3
accept 97246 Meal Appeal | Thatog @ 1454:55.4,72.0
[ORC,TROLL] turnin 6385 Doras the Wind Rider Master | Doras @ 1454:45.1,63.9
turnin 97246 Meal Appeal | Borstan @ 1454:57.2,53.3
accept 97249 Favorite Food | Borstan @ 1454:57.2,53.3
accept 97242 Yelmak's Medley | Kor'geld @ 1454:56.0,34.1
accept 1061 The Spirits of Stonetalon | Zor Lonetree @ 1454:38.9,38.4
turnin 97249 Favorite Food | Migi @ 1454:36.5,29.1
accept 97326 Rocks to Rests | Thra @ 1454:36.5,28.5
do 97326 Rocks to Rests | Return 8 Smooth Boulders to Thra behind Grommash Hold. @ 1454:43.5,34.4
turnin 97326 Rocks to Rests | Thra @ 1454:36.5,28.5
turnin 3923 Rilli Greasygob | Rilli Greasygob @ 1454:76.5,24.4
do 97242 Yelmak's Medley | Take some cuttings from the Cattails and Speargrass growing around… @ 1454:69.4,30.9
turnin 97242 Yelmak's Medley | Kor'geld @ 1454:56.0,34.1
accept 97275 Whuut's the Rush | Yelmak @ 1454:56.8,33.0
turnin 97275 Whuut's the Rush | Whuut @ 1454:55.8,32.9
[DUNGEON718] note Dungeon: Wailing Caverns, levels 17 to 24. Not for you? Skip this dungeon in the ... menu.
[DUNGEON718] accept 959 Trouble at the Docks | Crane Operator Bigglefuzz @ 1413:63.1,37.6
[DUNGEON718] accept 1487 Deviate Eradication | Ebru @ 1413:46.0,35.7
[DUNGEON718] accept 1486 Deviate Hides | Nalpak @ 1413:46.0,35.7
[DUNGEON718] accept 962 Serpentbloom | Apothecary Zamah @ 1456:22.8,20.9
[DUNGEON718] group 43 718 Find a group for Wailing Caverns @ 1413:46.0,36.0
[DUNGEON718] dungeon 43 718 Run Wailing Caverns: its quests are done inside @ 1413:46.0,36.0
[DUNGEON718] turnin 1487 Deviate Eradication | Ebru @ 1413:46.0,35.7
[DUNGEON718] turnin 1486 Deviate Hides | Nalpak @ 1413:46.0,35.7
[DUNGEON718] turnin 959 Trouble at the Docks | Crane Operator Bigglefuzz @ 1413:63.1,37.6
[DUNGEON718] turnin 962 Serpentbloom | Apothecary Zamah @ 1456:22.8,20.9
note Travel to The Barrens
turnin 1094 Further Instructions | Sputtervalve @ 1413:63.0,37.2
turnin 1061 The Spirits of Stonetalon | Seereth Stonebreak @ 1413:35.3,27.9
accept 843 Gann's Reclamation | Gann Stonespire @ 1413:45.9,77.0
do 843 Gann's Reclamation | Gann Stonespire wants you to kill 15 Bael'dun Excavators and 5… @ 1413:47.6,85.3
turnin 843 Gann's Reclamation | Gann Stonespire @ 1413:45.9,77.0
note Travel to Ashenvale
learnflight 58 Learn the flight point: Zoram'gar Outpost, Ashenvale @ 1440:12.2,33.8
learnflight 61 Learn the flight point: Splintertree Post, Ashenvale @ 1440:73.3,61.7
turnin 6562 Trouble in the Deeps | Je'neu Sancrea @ 1440:11.6,34.3
accept 6563 The Essence of Aku'Mai | Je'neu Sancrea @ 1440:11.6,34.3
accept 6442 Naga at the Zoram Strand | Marukai @ 1440:11.7,34.9
do 6442 Naga at the Zoram Strand | Bring 20 Wrathtail Heads to Marukai along the Zoram Strand. @ 1440:10.7,24.2
turnin 6442 Naga at the Zoram Strand | Marukai @ 1440:11.7,34.9
accept 98251 Never Coming Back | Va'xug Firefure @ 1440:40.4,61.4
do 98251 Never Coming Back | Kill 6 Shadowhorn Stag and 6 Ashenvale Bear and return to Va'xug… @ 1440:45.4,60.4
turnin 98251 Never Coming Back | Va'xug Firefure @ 1440:40.4,61.4
accept 98252 A Void Path | Va'xug Firefure @ 1440:40.4,61.4
do 98252 A Void Path | Show Va'xug's Eye of Kilrogg the way back to the main Ashenvale road. @ 1440:44.4,56.5
turnin 98252 A Void Path | Eye of Kilrogg @ 1440:44.4,56.5
do 6563 The Essence of Aku'Mai | Bring 20 Sapphires of Aku'Mai to Je'neu Sancrea in Ashenvale. @ 1440:13.4,12.6
turnin 6563 The Essence of Aku'Mai | Je'neu Sancrea @ 1440:11.6,34.3
accept 6462 Troll Charm | Mitsuwa @ 1440:11.7,34.9
do 6462 Troll Charm | Bring 8 Troll Charms to Mitsuwa at the Zoram'gar Outpost. @ 1440:40.9,33.6
turnin 6462 Troll Charm | Mitsuwa @ 1440:11.7,34.9
accept 6503 Ashenvale Outrunners | Kuray'bin @ 1440:71.1,68.1
do 6503 Ashenvale Outrunners | Kill 9 Ashenvale Outrunners, then return to Kuray'bin at Splintertree… @ 1440:73.6,70.8
turnin 6503 Ashenvale Outrunners | Kuray'bin @ 1440:71.1,68.1
[SKYBORNE,TAUREN,DRUID] note Class quests: The Great Cat Spirit (level 20)
[SKYBORNE,TAUREN,DRUID] accept 98340 The Great Cat Spirit | Turak Runetotem @ 1456:76.5,27.2
[SKYBORNE,TAUREN,DRUID] turnin 98340 The Great Cat Spirit | Dendrite Starblaze @ 1450:56.2,30.6
[TAUREN,DRUID] accept 98405 The Great Cat Spirit | Dendrite Starblaze @ 1450:56.2,30.6
[TAUREN,DRUID] turnin 98405 The Great Cat Spirit | Great Cat Spirit @ 1450:58.4,73.5
[TAUREN,DRUID] accept 98342 The Great Cat Spirit | Great Cat Spirit @ 1450:58.4,73.5
[TAUREN,DRUID] do 98342 The Great Cat Spirit | Recover the Relic of the Fang, Relic of the Claw, and Relic of the… @ 1450:74.4,65.5
[TAUREN,DRUID] turnin 98342 The Great Cat Spirit | Great Cat Spirit @ 1450:58.4,73.5
[TAUREN,DRUID] accept 98739 Blessings of the Great Cat Spirit | Great Cat Spirit @ 1450:58.4,73.5
[TAUREN,DRUID] turnin 98739 Blessings of the Great Cat Spirit | Dendrite Starblaze @ 1450:56.2,30.6
[SKYBORNE,TAUREN,DRUID] accept 98362 To Thunder Bluff | Dendrite Starblaze @ 1450:56.2,30.6
[SKYBORNE,TAUREN,DRUID] turnin 98362 To Thunder Bluff | Turak Runetotem @ 1456:76.5,27.2
[ROGUE] note Class quests: The Shattered Salute (level 20)
[ROGUE] accept 2460 The Shattered Salute | Shenthul @ 1454:43.0,53.7
[ROGUE] turnin 2460 The Shattered Salute | Shenthul @ 1454:43.0,53.7
[ROGUE] accept 2458 Deep Cover | Shenthul @ 1454:43.0,53.7
[ROGUE] turnin 2458 Deep Cover | Taskmaster Fizzule @ 1413:55.4,5.6
[ROGUE] accept 2478 Mission: Possible But Not Probable | Taskmaster Fizzule @ 1413:55.4,5.6
[ROGUE] do 2478 Mission: Possible But Not Probable | Steal Silixiz's Tower Key from Foreman Silixiz, then kill two Mutated… @ 1413:54.7,5.7
[ROGUE] turnin 2478 Mission: Possible But Not Probable | Shenthul @ 1454:43.0,53.7
[ROGUE] accept 2479 Hinott's Assistance | Shenthul @ 1454:43.0,53.7
[ROGUE] turnin 2479 Hinott's Assistance | Serge Hinott @ 1424:61.6,19.2
[ROGUE] accept 2480 Hinott's Assistance | Serge Hinott @ 1424:61.6,19.2
[ROGUE] turnin 2480 Hinott's Assistance | Serge Hinott @ 1424:61.6,19.2
[PALADIN] note Class quests: Seeking the Kor Gem (level 20)
[PALADIN] accept 95042 Seeking the Kor Gem | Ulric Frostveil @ 1440:11.8,34.4
[PALADIN] do 95042 Seeking the Kor Gem | Bring a Kor Gem to Ulric Frostveil in Ashenvale. @ 1440:13.4,12.1
[PALADIN] turnin 95042 Seeking the Kor Gem | Ulric Frostveil @ 1440:11.8,34.4
[SHAMAN] note Class quests: Call of Water (level 20)
[SHAMAN] accept 2985 Call of Water | Swart @ 1411:54.4,42.6
[SHAMAN] turnin 2985 Call of Water | Islen Waterseer @ 1413:65.8,43.8
[SHAMAN] accept 1530 Call of Water | Islen Waterseer @ 1413:65.8,43.8
[SHAMAN] turnin 1530 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] accept 1535 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] turnin 1535 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] accept 1536 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] turnin 1536 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] accept 1534 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] turnin 1534 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] accept 220 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] turnin 220 Call of Water | Islen Waterseer @ 1413:65.8,43.8
[SHAMAN] accept 63 Call of Water | Islen Waterseer @ 1413:65.8,43.8
[SHAMAN] do 63 Call of Water | Defeat the Corrupt Manifestation of Water and place the Corrupted… @ 1421:38.8,44.3
[SHAMAN] turnin 63 Call of Water | Brazier of Everfount @ 1421:38.3,44.6
[SHAMAN] note Class quests: Call of Water (level 20)
[SHAMAN] accept 2986 Call of Water | Narm Skychaser @ 1412:47.4,62.5
[SHAMAN] turnin 2986 Call of Water | Islen Waterseer @ 1413:65.8,43.8
[SHAMAN] accept 1530 Call of Water | Islen Waterseer @ 1413:65.8,43.8
[SHAMAN] turnin 1530 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] accept 1535 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] turnin 1535 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] accept 1536 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] turnin 1536 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] accept 1534 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] turnin 1534 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] accept 220 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] turnin 220 Call of Water | Islen Waterseer @ 1413:65.8,43.8
[SHAMAN] accept 63 Call of Water | Islen Waterseer @ 1413:65.8,43.8
[SHAMAN] do 63 Call of Water | Defeat the Corrupt Manifestation of Water and place the Corrupted… @ 1421:38.8,44.3
[SHAMAN] turnin 63 Call of Water | Brazier of Everfount @ 1421:38.3,44.6
[SHAMAN] note Class quests: Water Sapta (level 20)
[SHAMAN] accept 972 Water Sapta | Islen Waterseer @ 1413:65.8,43.8
[SHAMAN] turnin 972 Water Sapta | Islen Waterseer @ 1413:65.8,43.8
[WARLOCK] note Class quests: Devourer of Souls (level 20)
[WARLOCK] accept 1472 Devourer of Souls | Carendin Halgar @ 1458:85.1,26.0
[WARLOCK] turnin 1472 Devourer of Souls | Godrick Farsan @ 1458:84.8,14.8
[WARLOCK] accept 1476 Hearts of the Pure | Godrick Farsan @ 1458:84.8,14.8
[WARLOCK] do 1476 Hearts of the Pure | Bring the hearts of Dalin Forgewright and Comar Villard to Carendin… @ 1421:47.6,85.7
[WARLOCK] turnin 1476 Hearts of the Pure | Carendin Halgar @ 1458:85.1,26.0
[WARLOCK] accept 1474 The Binding | Carendin Halgar @ 1458:85.1,26.0
[WARLOCK] turnin 1474 The Binding | Carendin Halgar @ 1458:85.1,26.0
[WARLOCK] note Class quests: Devourer of Souls (level 20)
[WARLOCK] accept 1507 Devourer of Souls | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] turnin 1507 Devourer of Souls | Cazul @ 1454:47.1,46.4
[WARLOCK] accept 1508 Blind Cazul | Cazul @ 1454:47.1,46.4
[WARLOCK] turnin 1508 Blind Cazul | Zankaja @ 1454:37.0,59.5
[WARLOCK] accept 1509 News of Dogran | Zankaja @ 1454:37.0,59.5
[WARLOCK] turnin 1509 News of Dogran | Gazrog @ 1413:51.9,30.3
[WARLOCK] accept 1510 News of Dogran | Gazrog @ 1413:51.9,30.3
[WARLOCK] turnin 1510 News of Dogran | Ken'zigla @ 1442:73.2,95.1
[WARLOCK] accept 1511 Ken'zigla's Draught | Ken'zigla @ 1442:73.2,95.1
[WARLOCK] turnin 1511 Ken'zigla's Draught | Grunt Logmar @ 1413:44.6,59.3
[WARLOCK] accept 1515 Dogran's Captivity | Grunt Logmar @ 1413:44.6,59.3
[WARLOCK] turnin 1515 Dogran's Captivity | Grunt Dogran @ 1413:43.3,47.9
[WARLOCK] accept 1512 Love's Gift | Grunt Dogran @ 1413:43.3,47.9
[WARLOCK] turnin 1512 Love's Gift | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] accept 1513 The Binding | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] turnin 1513 The Binding | Gan'rul Bloodeye @ 1454:48.2,45.3
[SHAMAN] note Class quests: Call of Water (level 20)
[SHAMAN] accept 1528 Call of Water | Searn Firewarder @ 1454:38.0,37.7
[SHAMAN] turnin 1528 Call of Water | Islen Waterseer @ 1413:65.8,43.8
[SHAMAN] accept 1530 Call of Water | Islen Waterseer @ 1413:65.8,43.8
[SHAMAN] turnin 1530 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] accept 1535 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] turnin 1535 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] accept 1536 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] turnin 1536 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] accept 1534 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] turnin 1534 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] accept 220 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] turnin 220 Call of Water | Islen Waterseer @ 1413:65.8,43.8
[SHAMAN] accept 63 Call of Water | Islen Waterseer @ 1413:65.8,43.8
[SHAMAN] do 63 Call of Water | Defeat the Corrupt Manifestation of Water and place the Corrupted… @ 1421:38.8,44.3
[SHAMAN] turnin 63 Call of Water | Brazier of Everfount @ 1421:38.3,44.6
[SHAMAN] note Class quests: Call of Water (level 20)
[SHAMAN] accept 1529 Call of Water | Xanis Flameweaver @ 1456:25.2,20.5
[SHAMAN] turnin 1529 Call of Water | Islen Waterseer @ 1413:65.8,43.8
[SHAMAN] accept 1530 Call of Water | Islen Waterseer @ 1413:65.8,43.8
[SHAMAN] turnin 1530 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] accept 1535 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] turnin 1535 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] accept 1536 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] turnin 1536 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] accept 1534 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] turnin 1534 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] accept 220 Call of Water | Brine @ 1413:43.4,77.4
[SHAMAN] turnin 220 Call of Water | Islen Waterseer @ 1413:65.8,43.8
[SHAMAN] accept 63 Call of Water | Islen Waterseer @ 1413:65.8,43.8
[SHAMAN] do 63 Call of Water | Defeat the Corrupt Manifestation of Water and place the Corrupted… @ 1421:38.8,44.3
[SHAMAN] turnin 63 Call of Water | Brazier of Everfount @ 1421:38.3,44.6
[TROLL,PRIEST] note Class quests: Shadowguard (level 20)
[TROLL,PRIEST] accept 5642 Shadowguard | Miles Welsh @ 1456:25.3,15.3
[TROLL,PRIEST] turnin 5642 Shadowguard | Ur'kyo @ 1454:35.6,87.8
[TROLL,PRIEST] note Class quests: Shadowguard (level 20)
[TROLL,PRIEST] accept 5643 Shadowguard | Father Lankester @ 1458:49.1,14.6
[TROLL,PRIEST] turnin 5643 Shadowguard | Ur'kyo @ 1454:35.6,87.8
[UNDEAD,PRIEST] note Class quests: Dark Sacrifice (level 20)
[UNDEAD,PRIEST] accept 5644 Dark Sacrifice | Zayus @ 1454:35.7,86.9
[UNDEAD,PRIEST] turnin 5644 Dark Sacrifice | Aelthalyste @ 1458:49.3,17.1
[UNDEAD,PRIEST] note Class quests: Dark Sacrifice (level 20)
[UNDEAD,PRIEST] accept 5646 Dark Sacrifice | Father Cobb @ 1456:25.6,20.7
[UNDEAD,PRIEST] turnin 5646 Dark Sacrifice | Aelthalyste @ 1458:49.3,17.1
[UNDEAD,PRIEST] note Class quests: Dark Sacrifice (level 20)
[UNDEAD,PRIEST] accept 5679 Dark Sacrifice | Father Lankester @ 1458:49.1,14.6
[UNDEAD,PRIEST] turnin 5679 Dark Sacrifice | Aelthalyste @ 1458:49.3,17.1
[TROLL,PRIEST] note Class quests: Shadowguard (level 20)
[TROLL,PRIEST] accept 5680 Shadowguard | Zayus @ 1454:35.7,86.9
[TROLL,PRIEST] turnin 5680 Shadowguard | Ur'kyo @ 1454:35.6,87.8
[WARLOCK] note Class quests: The Orb of Soran'ruk (level 20)
[WARLOCK] accept 1740 The Orb of Soran'ruk | Doan Karhan @ 1413:49.3,57.2
[WARLOCK] turnin 1740 The Orb of Soran'ruk | Doan Karhan @ 1413:49.3,57.2
[WARRIOR] note Class quests: Speak with Ruga (level 20)
[WARRIOR] accept 1823 Speak with Ruga | Sorek @ 1454:80.4,32.4
[WARRIOR] turnin 1823 Speak with Ruga | Ruga Ragetotem @ 1413:44.7,59.4
[WARRIOR] accept 1824 Trial at the Field of Giants | Ruga Ragetotem @ 1413:44.7,59.4
[WARRIOR] do 1824 Trial at the Field of Giants | Bring 5 twitching antennae to Ruga Ragetotem at Camp Taurajo @ 1413:44.2,71.3
[WARRIOR] turnin 1824 Trial at the Field of Giants | Ruga Ragetotem @ 1413:44.7,59.4
[WARRIOR] accept 1825 Speak with Thun'grim | Ruga Ragetotem @ 1413:44.7,59.4
[WARRIOR] turnin 1825 Speak with Thun'grim | Thun'grim Firegaze @ 1413:57.2,30.3
[WARRIOR] accept 1838 Brutal Armor | Thun'grim Firegaze @ 1413:57.2,30.3
[WARRIOR] do 1838 Brutal Armor | Bring to Thun'grim Firegaze 15 Smoky Iron Ingots, 10 Powdered… @ 1442:72.9,60.6
[WARRIOR] turnin 1838 Brutal Armor | Thun'grim Firegaze @ 1413:57.2,30.3
[WARRIOR] accept 1839 Ula'elek and the Brutal Gauntlets | Thun'grim Firegaze @ 1413:57.2,30.3
[WARRIOR] turnin 1839 Ula'elek and the Brutal Gauntlets | Ula'elek @ 1411:56.3,74.3
[WARRIOR] accept 1840 Orm Stonehoof and the Brutal Helm | Thun'grim Firegaze @ 1413:57.2,30.3
[WARRIOR] turnin 1840 Orm Stonehoof and the Brutal Helm | Orm Stonehoof @ 1456:39.0,56.0
[WARRIOR] accept 1841 Velora Nitely and the Brutal Legguards | Thun'grim Firegaze @ 1413:57.2,30.3
[WARRIOR] turnin 1841 Velora Nitely and the Brutal Legguards | Velora Nitely @ 1458:62.1,39.1
[WARRIOR] accept 1844 Chimaeric Horn | Orm Stonehoof @ 1456:39.0,56.0
[WARRIOR] do 1844 Chimaeric Horn | Bring a Galvanized Horn to Orm Stonehoof in Thunder Bluff. @ 1442:33.6,74.7
[WARRIOR] turnin 1844 Chimaeric Horn | Orm Stonehoof @ 1456:39.0,56.0
[WARRIOR] accept 1845 Brutal Helm | Orm Stonehoof @ 1456:39.0,56.0
[WARRIOR] turnin 1845 Brutal Helm | Orm Stonehoof @ 1456:39.0,56.0
[WARRIOR] accept 1846 Dragonmaw Shinbones | Velora Nitely @ 1458:62.1,39.1
[WARRIOR] turnin 1846 Dragonmaw Shinbones | Velora Nitely @ 1458:62.1,39.1
[WARRIOR] accept 1847 Brutal Legguards | Velora Nitely @ 1458:62.1,39.1
[WARRIOR] turnin 1847 Brutal Legguards | Velora Nitely @ 1458:62.1,39.1
[WARRIOR] accept 1848 Brutal Hauberk | Thun'grim Firegaze @ 1413:57.2,30.3
[WARRIOR] turnin 1848 Brutal Hauberk | Thun'grim Firegaze @ 1413:57.2,30.3
[WARRIOR] accept 1842 Satyr Hooves | Ula'elek @ 1411:56.3,74.3
[WARRIOR] do 1842 Satyr Hooves | Bring 7 Uncloven Satyr Hooves to Ula'elek at Sen'jin Village in… @ 1440:79.6,49.3
[WARRIOR] turnin 1842 Satyr Hooves | Ula'elek @ 1411:56.3,74.3
[WARRIOR] accept 1843 Brutal Gauntlets | Ula'elek @ 1411:56.3,74.3
[WARRIOR] turnin 1843 Brutal Gauntlets | Ula'elek @ 1411:56.3,74.3
note Take the zeppelin from Orgrimmar to Tirisfal Glades or Grom'gol (Stranglethorn Vale), then head for Silverpine Forest
learnflight 10 Learn the flight point: The Sepulcher, Silverpine Forest @ 1421:45.6,42.4
accept 428 Lost Deathstalkers | High Executor Hadrec @ 1421:43.4,40.9
accept 79096 Ataeric: On Arcane Curiosities | Owen Thadd @ 1421:43.4,41.2
do 79096 Ataeric: On Arcane Curiosities | Finish the objectives @ 1421:43.4,41.2
accept 477 Border Crossings | Shadow Priest Allister @ 1421:44.0,40.9
accept 516 Beren's Peril | Shadow Priest Allister @ 1421:44.0,40.9
accept 493 Journey to Hillsbrad Foothills | Apothecary Renferrel @ 1421:42.8,40.9
turnin 477 Border Crossings | Dalaran Crate @ 1421:49.9,60.3
accept 478 Maps and Runes | Dalaran Crate @ 1421:49.9,60.3
[ROGUE] accept 78261 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78261 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78307 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78307 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
accept 78127 The Dalaran Digest | Owen Thadd @ 1421:63.5,63.2
do 78127 The Dalaran Digest | Finish the objectives @ 1421:63.5,63.2
do 516 Beren's Peril | Locate Beren's Peril, then kill 6 Ravenclaw Drudgers and 6 Ravenclaw… @ 1421:58.7,71.3
turnin 516 Beren's Peril | Shadow Priest Allister @ 1421:44.0,40.9
turnin 478 Maps and Runes | Shadow Priest Allister @ 1421:44.0,40.9
accept 481 Dalar's Analysis | Shadow Priest Allister @ 1421:44.0,40.9
turnin 481 Dalar's Analysis | Dalar Dawnweaver @ 1421:44.2,39.8
accept 482 Dalaran's Intentions | Dalar Dawnweaver @ 1421:44.2,39.8
turnin 482 Dalaran's Intentions | Shadow Priest Allister @ 1421:44.0,40.9
accept 479 Ambermill Investigations | Shadow Priest Allister @ 1421:44.0,40.9
accept 95981 Watching the Roads | Shadow Priest Allister @ 1421:44.0,40.9
turnin 428 Lost Deathstalkers | Rane Yorick @ 1421:53.5,13.4
do 479 Ambermill Investigations | Obtain 8 Dalaran Pendants for Shadow Priest Allister at the Sepulcher. @ 1421:60.2,65.2
do 95981 Watching the Roads | Slay 8 Dalaran Wizards and 8 Dalaran Watchers for Shadow Priest… @ 1421:63.4,65.6
turnin 479 Ambermill Investigations | Shadow Priest Allister @ 1421:44.0,40.9
turnin 95981 Watching the Roads | Shadow Priest Allister @ 1421:44.0,40.9
accept 480 The Weaver | Shadow Priest Allister @ 1421:44.0,40.9
do 480 The Weaver | Kill the Dalaran archmage, then retrieve his staff for Shadow Priest… @ 1421:63.4,64.3
turnin 480 The Weaver | Shadow Priest Allister @ 1421:44.0,40.9
note Travel to Hillsbrad Foothills
learnflight 13 Learn the flight point: Tarren Mill, Hillsbrad @ 1424:60.2,18.8
turnin 493 Journey to Hillsbrad Foothills | Apothecary Lydon @ 1424:61.4,19.1
accept 496 Elixir of Suffering | Apothecary Lydon @ 1424:61.4,19.1
accept 501 Elixir of Pain | Apothecary Lydon @ 1424:61.4,19.1
accept 527 Battle of Hillsbrad | High Executor Darthalia @ 1424:62.3,20.4
accept 549 WANTED: Syndicate Personnel | WANTED @ 1424:62.6,20.7
accept 498 The Rescue | Krusk @ 1424:63.2,20.7
do 496 Elixir of Suffering | Apothecary Lydon of Tarren Mill wants 10 Gray Bear Tongues and some… @ 1424:56.9,40.3
do 501 Elixir of Pain | Bring 10 vials of Mountain Lion Blood to Apothecary Lydon in Tarren… @ 1424:51.6,41.7
turnin 496 Elixir of Suffering | Apothecary Lydon @ 1424:61.4,19.1
turnin 501 Elixir of Pain | Apothecary Lydon @ 1424:61.4,19.1
accept 499 Elixir of Suffering | Apothecary Lydon @ 1424:61.4,19.1
accept 502 Elixir of Pain | Apothecary Lydon @ 1424:61.4,19.1
turnin 499 Elixir of Suffering | Umpi @ 1424:61.5,19.1
turnin 502 Elixir of Pain | Stanley @ 1424:32.7,35.3
do 527 Battle of Hillsbrad | Kill 6 Hillsbrad Farmhands, 6 Hillsbrad Farmers, Farmer Ray and… @ 1424:33.8,40.1
accept 494 Time To Strike | Deathstalker Lesh @ 1424:20.8,47.4
turnin 527 Battle of Hillsbrad | High Executor Darthalia @ 1424:62.3,20.4
turnin 494 Time To Strike | High Executor Darthalia @ 1424:62.3,20.4
accept 528 Battle of Hillsbrad | High Executor Darthalia @ 1424:62.3,20.4
do 498 The Rescue | Krusk in Tarren Mill needs you to free Drull and Tog'thar from… @ 1424:75.3,41.5
do 549 WANTED: Syndicate Personnel | Kill 10 Syndicate Rogues and 10 Syndicate Watchmen. Return to High… @ 1424:78.2,43.2
turnin 498 The Rescue | Krusk @ 1424:63.2,20.7
turnin 549 WANTED: Syndicate Personnel | High Executor Darthalia @ 1424:62.3,20.4
do 528 Battle of Hillsbrad | Kill 15 Hillsbrad Peasants and report back to Darthalia in Tarren… @ 1424:34.1,45.7
turnin 528 Battle of Hillsbrad | High Executor Darthalia @ 1424:62.3,20.4
accept 98094 Scout Support | High Executor Darthalia @ 1424:62.3,20.4
turnin 98094 Scout Support | Deathstalker Masoj @ 1424:64.0,53.8
accept 98095 Valuable Vantages | Deathstalker Masoj @ 1424:64.0,53.8
accept 529 Battle of Hillsbrad | High Executor Darthalia @ 1424:62.3,20.4
do 98095 Valuable Vantages | Deathstalker Masoj needs you to place the three Apothecary Vials on… @ 1424:71.5,30.4
turnin 98095 Valuable Vantages | Deathstalker Masoj @ 1424:64.0,53.8
do 529 Battle of Hillsbrad | Kill Blacksmith Verringtan and 4 Hillsbrad Apprentice Blacksmiths. @ 1424:32.0,45.5
turnin 529 Battle of Hillsbrad | High Executor Darthalia @ 1424:62.3,20.4
accept 532 Battle of Hillsbrad | High Executor Darthalia @ 1424:62.3,20.4
do 532 Battle of Hillsbrad | Kill Magistrate Burnside and 4 Hillsbrad Councilmen. Destroy the… @ 1424:29.7,41.8
turnin 532 Battle of Hillsbrad | High Executor Darthalia @ 1424:62.3,20.4
note Travel to Undercity
learnflight 11 Learn the flight point: Undercity, Tirisfal @ 1458:63.1,48.3
turnin 79096 Ataeric: On Arcane Curiosities | Owen Thadd @ 1458:73.4,33.0
turnin 78127 The Dalaran Digest | Owen Thadd @ 1458:73.4,33.0
accept 78150 Friend of the Library | Owen Thadd @ 1458:73.4,33.0
turnin 78150 Friend of the Library | Owen Thadd @ 1458:73.4,33.0
[MAGE] accept 97286 Research Access | Owen Thadd @ 1458:73.4,33.0
[MAGE] turnin 97286 Research Access | Owen Thadd @ 1458:73.4,33.0
[WARLOCK] accept 1472 Devourer of Souls | Carendin Halgar @ 1458:85.1,26.0
[WARLOCK] turnin 1472 Devourer of Souls | Godrick Farsan @ 1458:84.8,14.8
[UNDEAD,PRIEST] accept 5679 Dark Sacrifice | Father Lankester @ 1458:49.1,14.6
[UNDEAD,PRIEST] turnin 5679 Dark Sacrifice | Aelthalyste @ 1458:49.3,17.1
accept 97891 Prompt Potion Runner | Alessandro Luca @ 1458:58.6,54.7
turnin 97891 Prompt Potion Runner | Doctor Martin Felben @ 1458:46.6,74.1
note Travel to Westfall
accept 104 The Coastal Menace | Captain Grayson @ 1436:30.0,86.0
accept 152 The Coast Isn't Clear | Captain Grayson @ 1436:30.0,86.0
do 104 The Coastal Menace | Bring a scale of Old Murk-Eye to Captain Grayson at the Westfall… @ 1436:29.3,76.0
turnin 104 The Coastal Menace | Captain Grayson @ 1436:30.0,86.0
accept 78142 Bewitchments and Glamours | Owen Thadd @ 1436:45.4,70.4
do 78142 Bewitchments and Glamours | Finish the objectives @ 1436:45.4,70.4
do 152 The Coast Isn't Clear | Kill 7 Tidehunters, 7 Warriors, 7 Oracles and 7 Coastrunners and… @ 1436:27.4,52.5
turnin 152 The Coast Isn't Clear | Captain Grayson @ 1436:30.0,86.0
note Take the zeppelin from Tirisfal Glades or Grom'gol (Stranglethorn Vale) to Orgrimmar, then head for The Barrens
accept 846 Revenge of Gann | Gann Stonespire @ 1413:45.9,77.0
do 846 Revenge of Gann | Gann Stonespire wants you to bring him 6 vials of Nitroglycerin, 6… @ 1413:49.2,84.1
turnin 846 Revenge of Gann | Gann Stonespire @ 1413:45.9,77.0
accept 849 Revenge of Gann | Gann Stonespire @ 1413:45.9,77.0
do 849 Revenge of Gann | Destroy the flying machine at Bael Modan and return to Gann… @ 1413:47.0,85.6
turnin 849 Revenge of Gann | Gann Stonespire @ 1413:45.9,77.0
accept 879 Betrayal from Within | Mangletooth @ 1413:44.5,59.3
accept 6382 The Ashenvale Hunt | Jorn Skyseer @ 1413:44.9,59.1
accept 893 Weapons of Choice | Tatternack Steelforge @ 1413:45.1,57.7
accept 1221 Blueleaf Tubers | Mebok Mizzyrix @ 1413:62.4,37.6
do 1221 Blueleaf Tubers | Grab a Crate with Holes. @ 1413:62.3,37.6
turnin 1221 Blueleaf Tubers | Mebok Mizzyrix @ 1413:62.4,37.6
accept 1095 Further Instructions | Sputtervalve @ 1413:63.0,37.2
do 893 Weapons of Choice | Bring a Razormane Backstabber, a Charred Razormane Wand and a… @ 1413:42.5,81.3
do 879 Betrayal from Within | Kill Nak, Kuz, and Lok Orcbane and bring their skulls to Mangletooth… @ 1413:43.8,83.3
turnin 879 Betrayal from Within | Mangletooth @ 1413:44.5,59.3
accept 906 Betrayal from Within | Mangletooth @ 1413:44.5,59.3
turnin 893 Weapons of Choice | Tatternack Steelforge @ 1413:45.1,57.7
turnin 906 Betrayal from Within | Thork @ 1413:51.5,30.9
note Travel to Stonetalon Mountains
turnin 1095 Further Instructions | Ziz Fizziks @ 1442:59.0,62.6
accept 1096 Gerenzo Wrenchwhistle | Ziz Fizziks @ 1442:59.0,62.6
accept 6282 Harpies Threaten | Maggran Earthbinder @ 1442:47.2,61.2
accept 1087 Cenarius' Legacy | Braelyn Firehand @ 1442:45.9,60.4
accept 6301 Cycle of Rebirth | Tammra Windfield @ 1442:47.5,58.4
accept 6393 Elemental War | Tsunaman @ 1442:47.4,64.2
do 6393 Elemental War | Bring 10 Incendrites to Tsunaman at Sun Rock Retreat. @ 1442:34.1,63.7
do 6282 Harpies Threaten | Maggran Earthbinder in Sun Rock Retreat wants you to slay 7 Bloodfury… @ 1442:31.9,66.5
turnin 6393 Elemental War | Tsunaman @ 1442:47.4,64.2
turnin 6282 Harpies Threaten | Maggran Earthbinder @ 1442:47.2,61.2
do 6301 Cycle of Rebirth | Tammra Windfield at Sun Rock Retreat wants you to gather 10 Gaea… @ 1442:48.0,39.8
turnin 6301 Cycle of Rebirth | Tammra Windfield @ 1442:47.5,58.4
accept 6381 New Life | Tammra Windfield @ 1442:47.5,58.4
do 6381 New Life | Plant 10 Gaea Seeds in Gaea Dirt Mounds, and then return the… @ 1442:32.2,68.2
turnin 6381 New Life | Tammra Windfield @ 1442:47.5,58.4
accept 5881 Calling in the Reserves | Maggran Earthbinder @ 1442:47.2,61.2
do 1096 Gerenzo Wrenchwhistle | Bring Gerenzo Wrenchwhistle's Mechanical Arm to Ziz Fizziks in the… @ 1442:62.7,40.2
turnin 1096 Gerenzo Wrenchwhistle | Ziz Fizziks @ 1442:59.0,62.6
do 1087 Cenarius' Legacy | Kill 4 Sons of Cenarius, 4 Daughters of Cenarius and 4 Cenarion… @ 1442:36.5,13.1
turnin 1087 Cenarius' Legacy | Braelyn Firehand @ 1442:45.9,60.4
[DUNGEON209] note Dungeon: Shadowfang Keep, levels 22 to 30. Not for you? Skip this dungeon in the ... menu.
[DUNGEON209] accept 1013 The Book of Ur | Keeper Bel'dugur @ 1458:53.7,54.5
[DUNGEON209] accept 1014 Arugal Must Die | Dalar Dawnweaver @ 1421:44.2,39.8
[DUNGEON209] group 33 209 Find a group for Shadowfang Keep @ 1421:44.0,67.0
[DUNGEON209] dungeon 33 209 Run Shadowfang Keep: its quests are done inside @ 1421:44.0,67.0
[DUNGEON209] turnin 1014 Arugal Must Die | Dalar Dawnweaver @ 1421:44.2,39.8
[DUNGEON209] turnin 1013 The Book of Ur | Keeper Bel'dugur @ 1458:53.7,54.5
note Travel to Ashenvale
turnin 6382 The Ashenvale Hunt | Senani Thunderheart @ 1440:73.8,61.5
accept 6383 The Ashenvale Hunt | Senani Thunderheart @ 1440:73.8,61.5
turnin 6383 The Ashenvale Hunt | Senani Thunderheart @ 1440:73.8,61.5
accept 6571 Warsong Supplies | Locke Okarr @ 1440:71.4,67.6
accept 216 Between a Rock and a Thistlefur | Karang Amakkar @ 1440:11.9,34.5
do 216 Between a Rock and a Thistlefur | Take down 8 Thistlefur Avengers and 8 Thistlefur Shaman; most are… @ 1440:35.7,36.9
do 6571 Warsong Supplies | Collect the Warsong Supplies: Warsong Saw Blades, Logging Rope… @ 1440:39.6,37.7
turnin 216 Between a Rock and a Thistlefur | Karang Amakkar @ 1440:11.9,34.5
turnin 6571 Warsong Supplies | Locke Okarr @ 1440:71.4,67.6
note Travel to Thousand Needles
learnflight 30 Learn the flight point: Freewind Post, Thousand Needles @ 1441:45.0,49.1
turnin 5881 Calling in the Reserves | Grish Longrunner @ 1441:31.9,21.7
accept 4542 Message to Freewind Post | Brave Moonhorn @ 1441:32.2,22.2
accept 4821 Alien Egg | Hagar Lightninghoof @ 1441:44.6,50.3
turnin 4542 Message to Freewind Post | Cliffwatcher Longhorn @ 1441:45.7,50.7
accept 4841 Pacify the Centaur | Cliffwatcher Longhorn @ 1441:45.7,50.7
do 4821 Alien Egg | Return the Alien Egg to Hagar Lightninghoof in Freewind Post. @ 1441:52.3,55.2
turnin 4821 Alien Egg | Hagar Lightninghoof @ 1441:44.6,50.3
accept 4865 Serpent Wild | Hagar Lightninghoof @ 1441:44.6,50.3
do 4841 Pacify the Centaur | Kill 12 Galak Scouts, 10 Galak Wranglers, and 6 Galak Windchasers… @ 1441:43.6,39.3
turnin 4841 Pacify the Centaur | Cliffwatcher Longhorn @ 1441:45.7,50.7
accept 5064 Grimtotem Spying | Cliffwatcher Longhorn @ 1441:45.7,50.7
turnin 4865 Serpent Wild | Motega Firemane @ 1441:21.5,32.4
accept 5062 Sacred Fire | Motega Firemane @ 1441:21.5,32.4
do 5064 Grimtotem Spying | Locate and retrieve the three Secret Notes in Darkcloud Pinnacle. @ 1441:33.8,40.0
do 5062 Sacred Fire | Gather 10 bushels of Incendia Agave, and then consult Magatha… @ 1441:35.6,36.2
turnin 5064 Grimtotem Spying | Cliffwatcher Longhorn @ 1441:45.7,50.7
accept 5147 WANTED: Arnak Grimtotem | Wanted Poster - Arnak Grimtotem @ 1441:46.0,50.9
accept 4767 Wind Rider | Elu @ 1441:44.9,48.9
do 5147 WANTED: Arnak Grimtotem | Slay Arnak Grimtotem and bring proof of your deed to Cliffwatcher… @ 1441:38.1,26.9
turnin 5147 WANTED: Arnak Grimtotem | Cliffwatcher Longhorn @ 1441:45.7,50.7
do 4767 Wind Rider | Bring 10 Highperch Wyvern Eggs to Elu in Freewind Post. @ 1441:12.2,36.1
turnin 4767 Wind Rider | Elu @ 1441:44.9,48.9
note Travel to Thunder Bluff
learnflight 22 Learn the flight point: Thunder Bluff, Mulgore @ 1456:46.7,49.9
[TAUREN] turnin 6362 Ride to Thunder Bluff | Ahanu @ 1456:45.8,55.8
turnin 5062 Sacred Fire | Magatha Grimtotem @ 1456:69.8,30.9
[SKYBORNE,TAUREN,DRUID] accept 98340 The Great Cat Spirit | Turak Runetotem @ 1456:76.5,27.2
[SHAMAN] accept 1529 Call of Water | Xanis Flameweaver @ 1456:25.2,20.5
turnin 853 Apothecary Zamah | Apothecary Zamah @ 1456:22.8,20.9
[TROLL,PRIEST] accept 5642 Shadowguard | Miles Welsh @ 1456:25.3,15.3
note Take the zeppelin from Orgrimmar to Tirisfal Glades or Grom'gol (Stranglethorn Vale), then head for Duskwood
accept 78147 Crimes Against Anatomy | Owen Thadd @ 1431:16.7,28.4
do 78147 Crimes Against Anatomy | Finish the objectives @ 1431:16.7,28.4
accept 81730 Duskwood Mission I: Defeat Worgen | Field Captain Palandar @ 1431:46.4,47.6
accept 81731 Duskwood Mission II: Defeat Ogres | Field Captain Palandar @ 1431:46.4,47.6
accept 81732 Duskwood Mission III: Defeat Dragonkin | Field Captain Palandar @ 1431:46.4,47.6
accept 81736 Duskwood Mission VII: Recover Shadowscythe | Field Captain Palandar @ 1431:46.4,47.6
accept 81737 Duskwood Mission VIII: Recover Ogre Magi text | Field Captain Palandar @ 1431:46.4,47.6
accept 81738 Duskwood Mission IX: Recover Dragon Egg | Field Captain Palandar @ 1431:46.4,47.6
accept 81745 Duskwood Mission XVI: Rescue Kroll Mountainshade | Field Captain Palandar @ 1431:46.4,47.6
turnin 81745 Duskwood Mission XVI: Rescue Kroll Mountainshade | Field Captain Palandar @ 1431:46.4,47.6
accept 81746 Duskwood Mission XVII: Rescue Alara Grovemender | Field Captain Palandar @ 1431:46.4,47.6
turnin 81746 Duskwood Mission XVII: Rescue Alara Grovemender | Field Captain Palandar @ 1431:46.4,47.6
accept 81747 Duskwood Mission XVIII: Rescue Elenora Marshwalker | Field Captain Palandar @ 1431:46.4,47.6
turnin 81747 Duskwood Mission XVIII: Rescue Elenora Marshwalker | Field Captain Palandar @ 1431:46.4,47.6
do 81738 Duskwood Mission IX: Recover Dragon Egg | Recover an Unhatched Green Dragon Egg in the Duskwood Nightmare… @ 1431:49.5,72.5
do 81732 Duskwood Mission III: Defeat Dragonkin | Defeat 3 Wyrmkin Terrorwalkers and 10 Nightterror Whelps in the… @ 1431:49.6,74.4
turnin 81732 Duskwood Mission III: Defeat Dragonkin | Field Captain Palandar @ 1431:45.6,51.2
turnin 81738 Duskwood Mission IX: Recover Dragon Egg | Field Captain Palandar @ 1431:45.6,51.2
do 81736 Duskwood Mission VII: Recover Shadowscythe | Recover the Shadowscythe in the Duskwood Nightmare Incursion upstairs… @ 1431:65.7,67.4
do 81730 Duskwood Mission I: Defeat Worgen | Defeat 10 Nightmare Runners and 10 Nightmare Weavers in the Duskwood… @ 1431:64.2,71.2
turnin 81730 Duskwood Mission I: Defeat Worgen | Field Captain Palandar @ 1431:45.6,51.2
turnin 81736 Duskwood Mission VII: Recover Shadowscythe | Field Captain Palandar @ 1431:45.6,51.2
do 81731 Duskwood Mission II: Defeat Ogres | Defeat 3 Deranged Ogres and 3 Demented Fire Weavers in the Duskwood… @ 1431:34.6,75.6
do 81737 Duskwood Mission VIII: Recover Ogre Magi text | Recover an Ogre Magi Text in the Duskwood Nightmare Incursion within… @ 1431:35.7,80.1
turnin 81731 Duskwood Mission II: Defeat Ogres | Field Captain Palandar @ 1431:45.4,51.2
turnin 81737 Duskwood Mission VIII: Recover Ogre Magi text | Field Captain Palandar @ 1431:45.4,51.2
[TROLL,UNDEAD,MAGE] note Class quests: Speak with Deino (level 26)
[TROLL,UNDEAD,MAGE] accept 1943 Speak with Deino | Anastasia Hartwell @ 1458:85.1,10.0
[TROLL,UNDEAD,MAGE] turnin 1943 Speak with Deino | Deino @ 1454:38.5,86.1
[TROLL,UNDEAD,MAGE] accept 1944 Waters of Xavian | Deino @ 1454:38.5,86.1
[TROLL,UNDEAD,MAGE] turnin 1944 Waters of Xavian | Deino @ 1454:38.5,86.1
[TROLL,UNDEAD,MAGE] accept 1945 Laughing Sisters | Deino @ 1454:38.5,86.1
[TROLL,UNDEAD,MAGE] do 1945 Laughing Sisters | Bring 12 Laughing Sister's Hairs to Kil'hala at the Crossroads. @ 1440:59.8,54.7
[TROLL,UNDEAD,MAGE] turnin 1945 Laughing Sisters | Kil'hala @ 1413:52.2,31.7
[TROLL,UNDEAD,MAGE] accept 1946 Nether-lace Garment | Kil'hala @ 1413:52.2,31.7
[TROLL,UNDEAD,MAGE] turnin 1946 Nether-lace Garment | Kil'hala @ 1413:52.2,31.7
note Travel to Hillsbrad Foothills
accept 509 Elixir of Agony | Apothecary Lydon @ 1424:61.4,19.1
accept 567 Dangerous! | Dangerous! @ 1424:62.6,19.7
accept 539 Battle of Hillsbrad | High Executor Darthalia @ 1424:62.3,20.4
do 567 Dangerous! | High Executor Darthalia of Tarren Mill is offering a bounty on Clerk… @ 1424:29.5,42.4
do 539 Battle of Hillsbrad | Kill Foreman Bonds and 10 Hillsbrad Miners and report back to… @ 1424:30.4,55.6
turnin 567 Dangerous! | High Executor Darthalia @ 1424:62.3,20.4
turnin 539 Battle of Hillsbrad | High Executor Darthalia @ 1424:62.3,20.4
do 509 Elixir of Agony | Bring 6 Mudsnout Blossoms to Apothecary Lydon in Tarren Mill. @ 1424:64.6,61.2
turnin 509 Elixir of Agony | Apothecary Lydon @ 1424:61.4,19.1
accept 513 Elixir of Agony | Apothecary Lydon @ 1424:61.4,19.1
note Travel to Undercity
turnin 78142 Bewitchments and Glamours | Owen Thadd @ 1458:73.4,33.0
turnin 78147 Crimes Against Anatomy | Owen Thadd @ 1458:73.4,33.0
turnin 513 Elixir of Agony | Master Apothecary Faranell @ 1458:48.8,69.3
level 27 | Run Blackfathom Deeps (Ashenvale) with a group, or kill monsters in this zone, until level 27
level 28 | Run Blackfathom Deeps (Ashenvale) with a group, or kill monsters in this zone, until level 28
level 29 | Run Blackfathom Deeps (Ashenvale) with a group, or kill monsters in this zone, until level 29
note Take the zeppelin from Tirisfal Glades or Grom'gol (Stranglethorn Vale) to Orgrimmar, then head for Thousand Needles
accept 1105 Hardened Shells | Wizzle Brassbolts @ 1441:78.1,77.1
accept 1110 Rocket Car Parts | Kravel Koalbeard @ 1441:77.8,77.3
accept 1176 Load Lightening | Pozzik @ 1441:80.2,75.9
accept 1175 A Bump in the Road | Trackmaster Zherin @ 1441:81.6,78.0
do 1176 Load Lightening | Get 10 Hollow Vulture Bones for Pozzik in the Shimmering Flats. @ 1441:83.0,70.7
turnin 1176 Load Lightening | Pozzik @ 1441:80.2,75.9
do 1175 A Bump in the Road | Kill 10 Saltstone Basilisks, 10 Saltstone Crystalhides and 6… @ 1441:79.1,70.1
do 1105 Hardened Shells | Bring 9 Hardened Tortoise Shells to Wizzle Brassbolts in the… @ 1441:79.9,66.3
turnin 1105 Hardened Shells | Wizzle Brassbolts @ 1441:78.1,77.1
turnin 1175 A Bump in the Road | Trackmaster Zherin @ 1441:81.6,78.0
do 1110 Rocket Car Parts | Bring 30 Rocket Car Parts to Kravel Koalbeard in the Shimmering Flats. @ 1441:73.2,68.7
turnin 1110 Rocket Car Parts | Kravel Koalbeard @ 1441:77.8,77.3
accept 98070 Stop the Screeching | Jandia @ 1441:46.2,51.5
do 98070 Stop the Screeching | Slay 5 Screeching Harpies, 5 Screeching Roguefeather Harpies and 5… @ 1441:26.7,52.1
turnin 98070 Stop the Screeching | Jandia @ 1441:46.2,51.5
note Travel to The Barrens
[SHAMAN] turnin 1529 Call of Water | Islen Waterseer @ 1413:65.8,43.8
[SHAMAN] accept 1530 Call of Water | Islen Waterseer @ 1413:65.8,43.8
accept 1145 The Swarm Grows | Korran @ 1413:51.1,29.6
accept 1130 Melor Sends Word | Jorn Skyseer @ 1413:44.9,59.1
[SHAMAN] turnin 1530 Call of Water | Brine @ 1413:43.4,77.4
accept 857 The Tear of the Moons | Feegly the Exiled @ 1413:49.0,86.3
do 857 The Tear of the Moons | Feegly the Exiled wants you to retrieve for him the Tear of the Moons. @ 1413:49.1,84.2
turnin 857 The Tear of the Moons | Feegly the Exiled @ 1413:49.0,86.3
level 30 | Run Razorfen Kraul (The Barrens) with a group, or kill monsters in this zone, until level 30
accept 1362 The Kolkar of Desolace | Regthar Deathgate @ 1413:45.3,28.4
[WARLOCK] note Class quests: Seeking Strahad (level 30)
[WARLOCK] accept 2996 Seeking Strahad | Gan'rul Bloodeye @ 1454:48.2,45.3
[WARLOCK] turnin 2996 Seeking Strahad | Strahad Farsan @ 1413:62.6,35.5
[WARLOCK] note Class quests: Seeking Strahad (level 30)
[WARLOCK] accept 3001 Seeking Strahad | Carendin Halgar @ 1458:85.1,26.0
[WARLOCK] turnin 3001 Seeking Strahad | Strahad Farsan @ 1413:62.6,35.5
[SHAMAN] note Class quests: Call of Air (level 30)
[SHAMAN] accept 1531 Call of Air | Searn Firewarder @ 1454:38.0,37.7
[SHAMAN] turnin 1531 Call of Air | Prate Cloudseer @ 1441:53.5,42.6
[SHAMAN] accept 79360 Elemental Aid | Rau Cliffrunner @ 1441:46.1,51.7
[SHAMAN] turnin 79360 Elemental Aid | Rau Cliffrunner @ 1441:46.1,51.7
[SHAMAN] accept 79364 Eyes on the Sky | Rau Cliffrunner @ 1441:46.1,51.7
[SHAMAN] turnin 79364 Eyes on the Sky | Prate Cloudseer @ 1441:53.5,42.6
[ORC,TAUREN,TROLL,SHAMAN] accept 79361 Storm, Earth, and Fire | Prate Cloudseer @ 1441:53.5,42.6
[ORC,TAUREN,TROLL,SHAMAN] do 79361 Storm, Earth, and Fire | Collect 5 Twisted Fire Totems, 5 Twisted Earth Totems, 5 Twisted Air… @ 1445:57.5,14.7
[ORC,TAUREN,TROLL,SHAMAN] turnin 79361 Storm, Earth, and Fire | Prate Cloudseer @ 1441:53.5,42.6
[SHAMAN] accept 79366 Heed My Call | Rau Cliffrunner @ 1441:46.1,51.7
[SHAMAN] do 79366 Heed My Call | Use the Twisted Totems to put an end to the quilboar ritual. @ 1441:54.6,41.4
[SHAMAN] turnin 79366 Heed My Call | Rau Cliffrunner @ 1441:46.1,51.7
[SHAMAN] accept 79442 The Tempest's Weapons | Rau Cliffrunner @ 1441:46.1,51.7
[SHAMAN] turnin 79442 The Tempest's Weapons | Bath'rah the Windwatcher @ 1416:80.5,66.9
[SHAMAN] note Class quests: Call of Air (level 30)
[SHAMAN] accept 1532 Call of Air | Xanis Flameweaver @ 1456:25.2,20.5
[SHAMAN] turnin 1532 Call of Air | Prate Cloudseer @ 1441:53.5,42.6
[SHAMAN] accept 79360 Elemental Aid | Rau Cliffrunner @ 1441:46.1,51.7
[SHAMAN] turnin 79360 Elemental Aid | Rau Cliffrunner @ 1441:46.1,51.7
[SHAMAN] accept 79364 Eyes on the Sky | Rau Cliffrunner @ 1441:46.1,51.7
[SHAMAN] turnin 79364 Eyes on the Sky | Prate Cloudseer @ 1441:53.5,42.6
[ORC,TAUREN,TROLL,SHAMAN] accept 79361 Storm, Earth, and Fire | Prate Cloudseer @ 1441:53.5,42.6
[ORC,TAUREN,TROLL,SHAMAN] do 79361 Storm, Earth, and Fire | Collect 5 Twisted Fire Totems, 5 Twisted Earth Totems, 5 Twisted Air… @ 1445:57.5,14.7
[ORC,TAUREN,TROLL,SHAMAN] turnin 79361 Storm, Earth, and Fire | Prate Cloudseer @ 1441:53.5,42.6
[SHAMAN] accept 79366 Heed My Call | Rau Cliffrunner @ 1441:46.1,51.7
[SHAMAN] do 79366 Heed My Call | Use the Twisted Totems to put an end to the quilboar ritual. @ 1441:54.6,41.4
[SHAMAN] turnin 79366 Heed My Call | Rau Cliffrunner @ 1441:46.1,51.7
[SHAMAN] accept 79442 The Tempest's Weapons | Rau Cliffrunner @ 1441:46.1,51.7
[SHAMAN] turnin 79442 The Tempest's Weapons | Bath'rah the Windwatcher @ 1416:80.5,66.9
[ORC,TAUREN,SHAMAN] note Class quests: With Wind Beneath Your Wings (level 30)
[ORC,TAUREN,SHAMAN] accept 79365 With Wind Beneath Your Wings | Bath'rah the Windwatcher @ 1416:80.5,66.9
[ORC,TAUREN,SHAMAN] turnin 79365 With Wind Beneath Your Wings | Rau Cliffrunner @ 1441:46.1,51.7
[WARRIOR] note Class quests: Essence of the Exile (level 30)
[WARRIOR] accept 1714 Essence of the Exile | Bath'rah's Cauldron @ 1416:79.3,66.8
[WARRIOR] do 1714 Essence of the Exile | Finish the objectives @ 1417:79.2,34.9
[WARRIOR] turnin 1714 Essence of the Exile | Bath'rah's Cauldron @ 1416:79.3,66.8
[WARRIOR] note Class quests: The Islander (level 30)
[WARRIOR] accept 1718 The Islander | Torm Ragetotem @ 1456:57.2,87.4
[WARRIOR] turnin 1718 The Islander | Klannoc Macleod @ 1413:68.6,49.2
[WARRIOR] accept 1719 The Affray | Klannoc Macleod @ 1413:68.6,49.2
[WARRIOR] do 1719 The Affray | Kill Big Will, then speak to Klannoc Macleod on Fray Island. @ 1413:68.6,48.7
[WARRIOR] turnin 1719 The Affray | Klannoc Macleod @ 1413:68.6,49.2
[WARRIOR] accept 1791 The Windwatcher | Klannoc Macleod @ 1413:68.6,49.2
[WARRIOR] turnin 1791 The Windwatcher | Bath'rah the Windwatcher @ 1416:80.5,66.9
[WARRIOR] accept 1712 Cyclonian | Bath'rah the Windwatcher @ 1416:80.5,66.9
[WARRIOR] do 1712 Cyclonian | Bring the items on Bath'rah's Parchment to Bath'rah the Windwatcher… @ 1416:35.7,51.0
[WARRIOR] turnin 1712 Cyclonian | Bath'rah the Windwatcher @ 1416:80.5,66.9
[WARRIOR] accept 1713 The Summoning | Bath'rah the Windwatcher @ 1416:80.5,66.9
[WARRIOR] turnin 1713 The Summoning | Bath'rah the Windwatcher @ 1416:80.5,66.9
[WARRIOR] accept 1792 Whirlwind Weapon | Bath'rah the Windwatcher @ 1416:80.5,66.9
[WARRIOR] turnin 1792 Whirlwind Weapon | Bath'rah the Windwatcher @ 1416:80.5,66.9
[WARLOCK] note Class quests: Tome of the Cabal (level 30)
[WARLOCK] accept 1801 Tome of the Cabal | Strahad Farsan @ 1413:62.6,35.5
[WARLOCK] turnin 1801 Tome of the Cabal | Jorah Annison @ 1458:75.9,37.9
[WARLOCK] accept 1803 Tome of the Cabal | Jorah Annison @ 1458:75.9,37.9
[WARLOCK] do 1803 Tome of the Cabal | Retrieve the Moldy Tome and Tattered Manuscript for Jorah Annison in… @ 1424:27.8,72.8
[WARLOCK] turnin 1803 Tome of the Cabal | Jorah Annison @ 1458:75.9,37.9
[WARLOCK] accept 1805 Tome of the Cabal | Jorah Annison @ 1458:75.9,37.9
[WARLOCK] do 1805 Tome of the Cabal | Bring the Reconstructed Tome and 3 Rods of Channeling to Strahad… @ 1437:49.3,47.5
[WARLOCK] turnin 1805 Tome of the Cabal | Strahad Farsan @ 1413:62.6,35.5
[WARLOCK] accept 1795 The Binding | Strahad Farsan @ 1413:62.6,35.5
[WARLOCK] turnin 1795 The Binding | Strahad Farsan @ 1413:62.6,35.5
[MAGE] note Class quests: Journey to the Marsh (level 30)
[MAGE] accept 1947 Journey to the Marsh | Deino @ 1454:38.5,86.1
[MAGE] turnin 1947 Journey to the Marsh | Tabetha @ 1445:46.1,57.1
[MAGE] accept 1949 Hidden Secrets | Tabetha @ 1445:46.1,57.1
[MAGE] turnin 1949 Hidden Secrets | Magus Tirth @ 1441:78.3,75.7
[MAGE] accept 1950 Get the Scoop | Magus Tirth @ 1441:78.3,75.7
[MAGE] turnin 1950 Get the Scoop | Magus Tirth @ 1441:78.3,75.7
[MAGE] accept 1951 Rituals of Power | Magus Tirth @ 1441:78.3,75.7
[MAGE] turnin 1951 Rituals of Power | Tabetha @ 1445:46.1,57.1
[MAGE] accept 1952 Mage's Wand | Tabetha @ 1445:46.1,57.1
[MAGE] turnin 1952 Mage's Wand | Tabetha @ 1445:46.1,57.1
[MAGE] note Class quests: Items of Power (level 30)
[MAGE] accept 1948 Items of Power | Tabetha @ 1445:46.1,57.1
[MAGE] do 1948 Items of Power | Bring 1 Jade and the Bolt Charged Bramble to Tabetha in Dustwallow… @ 1445:43.9,34.5
[MAGE] turnin 1948 Items of Power | Tabetha @ 1445:46.1,57.1
note Travel to Desolace
learnflight 38 Learn the flight point: Shadowprey Village, Desolace @ 1443:21.6,74.0
turnin 1362 The Kolkar of Desolace | Felgur Twocuts @ 1443:56.2,59.6
accept 1434 Befouled by Satyr | Takata Steelblade @ 1443:52.6,54.4
accept 5741 Sceptre of Light | Azore Aldamort @ 1443:38.9,27.2
do 5741 Sceptre of Light | Get the Sceptre of Light and then return it to Azore Aldamort at the… @ 1443:55.2,30.1
turnin 5741 Sceptre of Light | Azore Aldamort @ 1443:38.9,27.2
do 1434 Befouled by Satyr | Slay 7 Hatefury Rogues, 7 Hatefury Felsworn, 7 Hatefury Betrayers… @ 1443:75.3,19.3
turnin 1434 Befouled by Satyr | Takata Steelblade @ 1443:52.6,54.4
level 31 | Run Razorfen Kraul (The Barrens) with a group, or kill monsters in this zone, until level 31
[DUNGEON491] note Dungeon: Razorfen Kraul, levels 29 to 38. Not for you? Skip this dungeon in the ... menu.
[DUNGEON491] accept 1102 A Vengeful Fate | Auld Stonespire @ 1456:36.0,59.9
[DUNGEON491] accept 1109 Going, Going, Guano! | Master Apothecary Faranell @ 1458:48.8,69.3
[DUNGEON491] group 47 491 Find a group for Razorfen Kraul @ 1413:42.0,90.0
[DUNGEON491] dungeon 47 491 Run Razorfen Kraul: its quests are done inside @ 1413:42.0,90.0
[DUNGEON491] turnin 1102 A Vengeful Fate | Auld Stonespire @ 1456:36.0,59.9
[DUNGEON491] turnin 1109 Going, Going, Guano! | Master Apothecary Faranell @ 1458:48.8,69.3
note Travel to Dustwallow Marsh
learnflight 55 Learn the flight point: Brackenwall Village, Dustwallow Marsh @ 1445:35.6,31.8
accept 1201 Theramore Spies | Nazeer Bloodpike @ 1445:35.2,30.7
do 1201 Theramore Spies | Kill 9 Theramore Infiltrators, then return to Nazeer Bloodpike in… @ 1445:40.9,25.5
turnin 1201 Theramore Spies | Nazeer Bloodpike @ 1445:35.2,30.7
accept 1202 The Theramore Docks | Nazeer Bloodpike @ 1445:35.2,30.7
accept 1268 Suspicious Hoofprints | Suspicious Hoofprint @ 1445:29.7,47.6
accept 1251 The Black Shield | Black Shield @ 1445:29.6,48.6
turnin 1268 Suspicious Hoofprints | Krog @ 1445:36.4,31.9
turnin 1251 The Black Shield | Krog @ 1445:36.4,31.9
accept 1321 The Black Shield | Krog @ 1445:36.4,31.9
turnin 1321 The Black Shield | Do'gol @ 1445:36.5,30.8
accept 81570 Jarl Needs a Blade | "Swamp Eye" Jarl @ 1445:55.4,26.3
turnin 81570 Jarl Needs a Blade | "Swamp Eye" Jarl @ 1445:55.4,26.3
accept 1238 The Lost Report | Loose Dirt @ 1445:55.4,25.9
turnin 1238 The Lost Report | Nazeer Bloodpike @ 1445:35.2,30.7
accept 1239 The Severed Head | Loose Dirt @ 1445:55.4,25.9
turnin 1239 The Severed Head | Nazeer Bloodpike @ 1445:35.2,30.7
do 1202 The Theramore Docks | Bring the Captain's Documents to Nazeer Bloodpike in Brackenwall… @ 1445:71.5,51.2
turnin 1202 The Theramore Docks | Nazeer Bloodpike @ 1445:35.2,30.7
[WARLOCK] note Class quests: In Search of Menara Voidrender (level 31)
[WARLOCK] accept 4739 In Search of Menara Voidrender | Kaal Soulreaper @ 1458:86.2,15.9
[WARLOCK] turnin 4739 In Search of Menara Voidrender | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] note Class quests: Components for the Enchanted Gold Bloodrobe (level 31)
[WARLOCK] accept 1796 Components for the Enchanted Gold Bloodrobe | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] turnin 1796 Components for the Enchanted Gold Bloodrobe | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] accept 4781 Components for the Enchanted Gold Bloodrobe | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] do 4781 Components for the Enchanted Gold Bloodrobe | Bring a Gold Bar to Xizk Goodstitch in Stranglethorn Vale. @ 1413:51.3,54.9
[WARLOCK] turnin 4781 Components for the Enchanted Gold Bloodrobe | Xizk Goodstitch @ 1434:28.7,76.9
[WARLOCK] accept 4782 Components for the Enchanted Gold Bloodrobe | Xizk Goodstitch @ 1434:28.7,76.9
[WARLOCK] turnin 4782 Components for the Enchanted Gold Bloodrobe | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] accept 4783 Components for the Enchanted Gold Bloodrobe | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] do 4783 Components for the Enchanted Gold Bloodrobe | Bring 10 Vials of Hatefury Blood and 1 Lesser Infernal Stone to… @ 1443:75.3,21.3
[WARLOCK] turnin 4783 Components for the Enchanted Gold Bloodrobe | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] accept 4784 Components for the Enchanted Gold Bloodrobe | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] do 4784 Components for the Enchanted Gold Bloodrobe | Bring some Fine Gold Thread, 2 Smoldering Coals, and a Soul Shard to… @ 1417:25.8,30.6
[WARLOCK] turnin 4784 Components for the Enchanted Gold Bloodrobe | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] accept 4785 Fine Gold Thread | Xizk Goodstitch @ 1434:28.7,76.9
[WARLOCK] turnin 4785 Fine Gold Thread | Xizk Goodstitch @ 1434:28.7,76.9
[WARLOCK] accept 4786 The Completed Robe | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] turnin 4786 The Completed Robe | Menara Voidrender @ 1413:62.5,35.5
note Take the zeppelin from Orgrimmar to Tirisfal Glades or Grom'gol (Stranglethorn Vale), then head for Stranglethorn Vale
learnflight 18 Learn the flight point: Booty Bay, Stranglethorn @ 1434:26.8,77.0
learnflight 20 Learn the flight point: Grom'gol, Stranglethorn @ 1434:32.5,29.3
accept 189 Bloodscalp Ears | Kebok @ 1434:27.0,77.1
accept 605 Singing Blue Shards | Crank Fizzlebub @ 1434:27.1,77.2
accept 575 Supply and Demand | Drizzlik @ 1434:28.3,77.6
accept 79535 Basilisks: Should Petrification be Feared? | Owen Thadd @ 1434:41.4,50.9
do 79535 Basilisks: Should Petrification be Feared? | Finish the objectives @ 1434:41.4,50.9
do 605 Singing Blue Shards | Bring 10 Singing Crystal Shards to Crank Fizzlebub. @ 1434:37.0,41.7
accept 581 Hunt for Yenniku | Nimboya @ 1434:32.2,27.7
accept 97329 Where's the Key? | Zimmix Sputterspark @ 1434:25.0,13.0
do 189 Bloodscalp Ears | Acquire 15 Bloodscalp Ears and return them to Kebok in Booty Bay. @ 1434:24.7,11.5
do 581 Hunt for Yenniku | Bring 9 Bloodscalp Tusks to Nimboya at the Grom'gol Base Camp. @ 1434:24.7,11.5
do 97329 Where's the Key? | Bring the Primitive Key obtained from the trolls at the Ruins of… @ 1434:24.1,10.7
turnin 97329 Where's the Key? | Zimmix Sputterspark @ 1434:25.2,11.3
accept 97331 Zimmix's Great Escape | Zimmix Sputterspark @ 1434:25.2,11.3
do 97331 Zimmix's Great Escape | Escort Zimmix Sputterspark away from the Ruins of Zul'Kunda then tell… @ 1434:26.9,11.4
accept 583 Welcome to the Jungle | Barnil Stonepot @ 1434:35.7,10.5
turnin 583 Welcome to the Jungle | Hemet Nesingwary @ 1434:35.7,10.8
accept 194 Raptor Mastery | Hemet Nesingwary @ 1434:35.7,10.8
accept 185 Tiger Mastery | Ajeck Rouack @ 1434:35.6,10.6
accept 190 Panther Mastery | Sir S. J. Erlgadin @ 1434:35.5,10.6
do 575 Supply and Demand | Bring 2 Large River Crocolisk Skins to Drizzlik in Booty Bay. @ 1434:36.9,10.5
do 185 Tiger Mastery | Ajeck Rouack of Nesingwary's Expedition wants you to kill 10 Young… @ 1434:35.1,12.1
turnin 185 Tiger Mastery | Ajeck Rouack @ 1434:35.6,10.6
accept 186 Tiger Mastery | Ajeck Rouack @ 1434:35.6,10.6
do 190 Panther Mastery | Sir S. J. Erlgadin of Nesingwary's Expedition wants you to kill 10… @ 1434:40.5,11.4
turnin 190 Panther Mastery | Sir S. J. Erlgadin @ 1434:35.5,10.6
accept 191 Panther Mastery | Sir S. J. Erlgadin @ 1434:35.5,10.6
do 191 Panther Mastery | Sir S. J. Erlgadin of Nesingwary's Expedition wants you to kill 10… @ 1434:29.4,13.6
turnin 191 Panther Mastery | Sir S. J. Erlgadin @ 1434:35.5,10.6
turnin 581 Hunt for Yenniku | Nimboya @ 1434:32.2,27.7
do 194 Raptor Mastery | Hemet Nesingwary wants you to kill 10 Stranglethorn Raptors. @ 1434:25.7,15.8
turnin 194 Raptor Mastery | Hemet Nesingwary @ 1434:35.7,10.8
do 186 Tiger Mastery | Ajeck Rouack of Nesingwary's Expedition wants you to kill 10… @ 1434:45.5,14.5
turnin 186 Tiger Mastery | Ajeck Rouack @ 1434:35.6,10.6
accept 187 Tiger Mastery | Ajeck Rouack @ 1434:35.6,10.6
accept 195 Raptor Mastery | Hemet Nesingwary @ 1434:35.7,10.8
do 187 Tiger Mastery | Ajeck Rouack of Nesingwary's Expedition wants you to kill 10 Elder… @ 1434:33.5,18.3
turnin 187 Tiger Mastery | Ajeck Rouack @ 1434:35.6,10.6
do 195 Raptor Mastery | Hemet Nesingwary wants you to kill 10 Lashtail Raptors. @ 1434:33.0,23.9
turnin 195 Raptor Mastery | Hemet Nesingwary @ 1434:35.7,10.8
turnin 97331 Zimmix's Great Escape | Wharfmaster Lozgil @ 1434:26.4,73.6
turnin 189 Bloodscalp Ears | Kebok @ 1434:27.0,77.1
accept 213 Hostile Takeover | Kebok @ 1434:27.0,77.1
turnin 605 Singing Blue Shards | Crank Fizzlebub @ 1434:27.1,77.2
turnin 575 Supply and Demand | Drizzlik @ 1434:28.3,77.6
accept 577 Some Assembly Required | Drizzlik @ 1434:28.3,77.6
do 577 Some Assembly Required | Bring 5 Snapjaw Crocolisks Skins to Drizzlik in Booty Bay. @ 1434:40.7,22.2
do 213 Hostile Takeover | Retrieve 8 Tumbled Crystals and return them to Kebok in Booty Bay. @ 1434:44.2,20.1
turnin 213 Hostile Takeover | Kebok @ 1434:27.0,77.1
turnin 577 Some Assembly Required | Drizzlik @ 1434:28.3,77.6
note Travel to Arathi Highlands
learnflight 17 Learn the flight point: Hammerfall, Arathi @ 1417:73.1,32.6
accept 655 Hammerfall | Gor'mul @ 1417:72.6,33.9
turnin 655 Hammerfall | Tor'gan @ 1417:74.7,36.3
accept 671 Foul Magics | Tor'gan @ 1417:74.7,36.3
accept 672 Raising Spirits | Tor'gan @ 1417:74.7,36.3
accept 97539 Silky Sutures | Doctor Gregory Victor @ 1417:73.4,36.9
accept 79949 A Web of Lies: Debunking Myths and Legends | Owen Thadd @ 1417:73.6,65.2
do 79949 A Web of Lies: Debunking Myths and Legends | Finish the objectives @ 1417:73.6,65.2
do 97539 Silky Sutures | Return 12 Surgical Spidersilk to Doctor Gregory Victor in Hammerfall… @ 1417:48.7,50.8
do 672 Raising Spirits | Acquire 10 Highland Raptor Eyes from Highland Striders and Highland… @ 1417:42.2,46.9
turnin 97539 Silky Sutures | Doctor Gregory Victor @ 1417:73.4,36.9
turnin 672 Raising Spirits | Tor'gan @ 1417:74.7,36.3
accept 674 Raising Spirits | Tor'gan @ 1417:74.7,36.3
turnin 674 Raising Spirits | Gor'mul @ 1417:72.6,33.9
accept 675 Raising Spirits | Gor'mul @ 1417:72.6,33.9
turnin 675 Raising Spirits | Tor'gan @ 1417:74.7,36.3
do 671 Foul Magics | Get 10 Bloodstone Amulets for Tor'gan in Hammerfall. @ 1417:32.3,28.3
turnin 671 Foul Magics | Tor'gan @ 1417:74.7,36.3
note Travel to Undercity
turnin 79535 Basilisks: Should Petrification be Feared? | Owen Thadd @ 1458:73.4,33.0
turnin 79949 A Web of Lies: Debunking Myths and Legends | Owen Thadd @ 1458:73.4,33.0
accept 79536 Greater Friend of the Library | Owen Thadd @ 1458:73.4,33.0
turnin 79536 Greater Friend of the Library | Owen Thadd @ 1458:73.4,33.0
level 33 | Run Razorfen Kraul (The Barrens) with a group, or kill monsters in this zone, until level 33
note Travel to Stranglethorn Vale
accept 188 Tiger Mastery | Ajeck Rouack @ 1434:35.6,10.6
do 188 Tiger Mastery | Ajeck Rouack of Nesingwary's Expedition wants you to kill Sin'Dall… @ 1434:32.2,17.4
turnin 188 Tiger Mastery | Ajeck Rouack @ 1434:35.6,10.6
accept 582 Headhunting | Nimboya @ 1434:32.2,27.7
accept 638 Trollbane | Nimboya @ 1434:32.2,27.7
accept 596 Bloody Bone Necklaces | Kin'weelay @ 1434:32.3,27.7
accept 629 The Vile Reef | Kin'weelay @ 1434:32.3,27.7
accept 568 The Defense of Grom'gol | Commander Aggro'gosh @ 1434:32.2,28.9
do 568 The Defense of Grom'gol | Commander Aggro'gosh of the Grom'gol base camp wants you to kill 15… @ 1434:33.0,23.9
turnin 568 The Defense of Grom'gol | Commander Aggro'gosh @ 1434:32.2,28.9
accept 569 The Defense of Grom'gol | Commander Aggro'gosh @ 1434:32.2,28.9
do 569 The Defense of Grom'gol | Commander Aggro'gosh of the Grom'gol base camp wants you to kill 10… @ 1434:37.2,30.8
turnin 569 The Defense of Grom'gol | Commander Aggro'gosh @ 1434:32.2,28.9
do 629 The Vile Reef | Bring a Tablet Shard to Kin'weelay at the Grom'gol Base Camp. @ 1434:24.8,23.0
turnin 629 The Vile Reef | Kin'weelay @ 1434:32.3,27.7
do 596 Bloody Bone Necklaces | Bring 25 Bloody Bone Necklaces to Kin'weelay at the Grom'gol Base… @ 1434:24.7,11.5
do 582 Headhunting | Bring 20 Shrunken Heads to Nimboya at the Grom'gol Base Camp. @ 1434:22.9,10.2
turnin 582 Headhunting | Nimboya @ 1434:32.2,27.7
turnin 596 Bloody Bone Necklaces | Kin'weelay @ 1434:32.3,27.7
note Travel to Arathi Highlands
turnin 638 Trollbane | Zengu @ 1417:73.8,34.0
accept 701 Guile of the Raptor | Tor'gan @ 1417:74.7,36.3
accept 642 The Princess Trapped | Shards of Myzrael @ 1417:62.5,33.7
do 642 The Princess Trapped | Gather 12 Motes of Myzrael, then bring them to the Iridescent Shards… @ 1417:81.8,35.9
turnin 642 The Princess Trapped | Iridescent Shards @ 1417:84.3,30.9
do 701 Guile of the Raptor | Acquire 12 Raptor Hearts from Highland Fleshstalkers for Tor'gan. @ 1417:51.1,68.8
turnin 701 Guile of the Raptor | Tor'gan @ 1417:74.7,36.3
accept 702 Guile of the Raptor | Tor'gan @ 1417:74.7,36.3
turnin 702 Guile of the Raptor | Gor'mul @ 1417:72.6,33.9
accept 847 Guile of the Raptor | Gor'mul @ 1417:72.6,33.9
turnin 847 Guile of the Raptor | Tor'gan @ 1417:74.7,36.3
level 34 | Run Razorfen Kraul (The Barrens) with a group, or kill monsters in this zone, until level 34
accept 651 Stones of Binding | Iridescent Shards @ 1417:84.3,30.9
do 651 Stones of Binding | Gather the Burning Key, the Cresting Key and the Thundering Key from… @ 1417:25.8,30.6
turnin 651 Stones of Binding | Stone of Inner Binding @ 1417:36.2,57.4
level 35 | Run Scarlet Monastery (Tirisfal Glades) with a group, or kill monsters in this zone, until level 35
accept 663 Land Ho! | Lolo the Lookout @ 1417:31.8,82.7
turnin 663 Land Ho! | Shakes O'Breen @ 1417:32.3,81.4
[WARLOCK] note Class quests: Shard of a Felhound (level 35)
[WARLOCK] accept 4962 Shard of a Felhound | Acolyte Wytula @ 1413:62.6,35.3
[WARLOCK] turnin 4962 Shard of a Felhound | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] note Class quests: Shard of an Infernal (level 35)
[WARLOCK] accept 4963 Shard of an Infernal | Acolyte Magaz @ 1413:62.6,35.2
[WARLOCK] turnin 4963 Shard of an Infernal | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] note Class quests: Knowledge of the Orb of Orahil (level 35)
[WARLOCK] accept 4969 Knowledge of the Orb of Orahil | Kaal Soulreaper @ 1458:86.2,15.9
[WARLOCK] turnin 4969 Knowledge of the Orb of Orahil | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] note Class quests: Fragments of the Orb of Orahil (level 35)
[WARLOCK] accept 1799 Fragments of the Orb of Orahil | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] do 1799 Fragments of the Orb of Orahil | Speak to Menara's acolytes inside the tower above Ratchet and choose… @ 1443:80.3,77.0
[WARLOCK] turnin 1799 Fragments of the Orb of Orahil | Tabetha @ 1445:46.1,57.1
[WARLOCK] accept 4961 Cleansing of the Orb of Orahil | Tabetha @ 1445:46.1,57.1
[WARLOCK] turnin 4961 Cleansing of the Orb of Orahil | Tabetha @ 1445:46.1,57.1
[WARLOCK] accept 4976 Returning the Cleansed Orb | Tabetha @ 1445:46.1,57.1
[WARLOCK] turnin 4976 Returning the Cleansed Orb | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] accept 4964 The Completed Orb of Dar'Orahil | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] turnin 4964 The Completed Orb of Dar'Orahil | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] accept 4975 The Completed Orb of Noh'Orahil | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] turnin 4975 The Completed Orb of Noh'Orahil | Menara Voidrender @ 1413:62.5,35.5
[MAGE] note Class quests: Return to the Marsh (level 35)
[MAGE] accept 1953 Return to the Marsh | Anastasia Hartwell @ 1458:85.1,10.0
[MAGE] turnin 1953 Return to the Marsh | Tabetha @ 1445:46.1,57.1
[MAGE] accept 1954 The Infernal Orb | Tabetha @ 1445:46.1,57.1
[MAGE] do 1954 The Infernal Orb | Bring an Infernal Orb to Tabetha in Dustwallow Marsh. @ 1443:80.3,77.0
[MAGE] turnin 1954 The Infernal Orb | Tabetha @ 1445:46.1,57.1
[MAGE] accept 1955 The Exorcism | Tabetha @ 1445:46.1,57.1
[MAGE] turnin 1955 The Exorcism | Tabetha @ 1445:46.1,57.1
[MAGE] accept 1956 Power in Uldaman | Tabetha @ 1445:46.1,57.1
[MAGE] turnin 1956 Power in Uldaman | Tabetha @ 1445:46.1,57.1
[MAGE] accept 1957 Mana Surges | Tabetha @ 1445:46.1,57.1
[MAGE] turnin 1957 Mana Surges | Tabetha @ 1445:46.1,57.1
[MAGE] accept 1958 Celestial Power | Tabetha @ 1445:46.1,57.1
[MAGE] turnin 1958 Celestial Power | Tabetha @ 1445:46.1,57.1
note Take the zeppelin from Tirisfal Glades or Grom'gol (Stranglethorn Vale) to Orgrimmar, then head for Desolace
accept 1365 Khan Dez'hepah | Felgur Twocuts @ 1443:56.2,59.6
accept 5501 Bone Collector | Bibbly F'utzbuckle @ 1443:62.3,39.0
do 1365 Khan Dez'hepah | Bring Khan Dez'hepah's Head to Felgur Twocuts in Desolace. @ 1443:73.4,41.6
turnin 1365 Khan Dez'hepah | Felgur Twocuts @ 1443:56.2,59.6
do 5501 Bone Collector | Bring 10 Kodo Bones from the Kodo Graveyard to Bibbly F'utzbuckle at… @ 1443:51.1,60.0
turnin 5501 Bone Collector | Bibbly F'utzbuckle @ 1443:62.3,39.0
accept 6161 Claim Rackmore's Treasure! | Rackmore's Log @ 1443:36.1,30.4
do 6161 Claim Rackmore's Treasure! | Find Rackmore's Silver Key. Find Rackmore's Golden Key. Find and open… @ 1443:33.0,22.1
turnin 6161 Claim Rackmore's Treasure! | Rackmore's Chest @ 1443:30.0,8.7
accept 6143 Other Fish to Fry | Drulzegar Skraghook @ 1443:23.3,72.9
do 6143 Other Fish to Fry | Slay 7 Slitherblade Myrmidon, 7 Slitherblade Naga, and 5 Slitherblade… @ 1443:35.4,22.0
turnin 6143 Other Fish to Fry | Drulzegar Skraghook @ 1443:23.3,72.9
note Travel to Thousand Needles
accept 1111 Wharfmaster Dizzywig | Kravel Koalbeard @ 1441:77.8,77.3
accept 1178 Goblin Sponsorship | Pozzik @ 1441:80.2,75.9
accept 5361 Family Tree | Cliffwatcher Longhorn @ 1441:45.7,50.7
note Travel to The Barrens
turnin 1111 Wharfmaster Dizzywig | Wharfmaster Dizzywig @ 1413:63.4,38.5
accept 1112 Parts for Kravel | Wharfmaster Dizzywig @ 1413:63.4,38.5
turnin 1178 Goblin Sponsorship | Gazlowe @ 1413:62.7,36.2
note Travel to Dustwallow Marsh
accept 1177 Hungry! | Mudcrush Durtfeet @ 1445:35.1,38.3
accept 1322 The Black Shield | Do'gol @ 1445:36.5,30.8
accept 1269 Lieutenant Paval Reethe | Theramore Guard Badge @ 1445:29.8,48.2
turnin 1269 Lieutenant Paval Reethe | Krog @ 1445:36.4,31.9
do 1322 The Black Shield | Acquire 5 Acidic Venom Sacs for Do'gol in Brackenwall Village. @ 1445:43.3,41.5
turnin 1322 The Black Shield | Do'gol @ 1445:36.5,30.8
accept 1323 The Black Shield | Do'gol @ 1445:36.5,30.8
turnin 1323 The Black Shield | Krog @ 1445:36.4,31.9
do 1177 Hungry! | Mudcrush Durtfeet in northern Dustwallow wants 8 Mirefin Heads. @ 1445:57.5,14.7
turnin 1177 Hungry! | Mudcrush Durtfeet @ 1445:35.1,38.3
level 36 | Run Scarlet Monastery (Tirisfal Glades) with a group, or kill monsters in this zone, until level 36
note Travel to Desolace
turnin 5361 Family Tree | Nataka Longhorn @ 1443:55.4,55.8
accept 93225 Carved Centaur Totems | Gurda Wildmane @ 1443:56.3,59.7
accept 79229 Highway Robbery | Extinguished Campfire @ 1443:47.5,54.6
turnin 79229 Highway Robbery | Bibbly F'utzbuckle @ 1443:62.3,39.0
do 93225 Carved Centaur Totems | Acquire 5 Carved Centaur Totems by slaying centaur of any clan… @ 1443:65.8,72.3
turnin 93225 Carved Centaur Totems | Gurda Wildmane @ 1443:56.3,59.7
note Travel to Riverglades
learnflight 3203 Learn the flight point: Rog'mar, Riverglades @ 2548:59.6,45.1
accept 93786 A Message in Blood | Krom'rosh @ 2548:59.4,45.6
accept 93788 Borrowed Blades | Kreza Darkthorn @ 2548:59.8,46.0
accept 96107 Feathers for Fletching | Neza Bloodsnout @ 2548:60.4,47.8
accept 94961 Biting the Hand | Fuzzle @ 2548:47.8,49.0
do 94961 Biting the Hand | Bring 20 Twilight Finger Bones to Fuzzle. @ 2548:46.6,49.0
turnin 94961 Biting the Hand | Fuzzle @ 2548:47.5,48.4
do 93788 Borrowed Blades | Retrieve 10 Woodworker's Axe from the lumberjacks at Turner's Logging… @ 2548:42.2,58.2
turnin 93788 Borrowed Blades | Kreza Darkthorn @ 2548:59.8,46.0
accept 93976 The Goblin Trader | Kreza Darkthorn @ 2548:59.8,46.0
turnin 93976 The Goblin Trader | Friz Frazzlespark @ 2548:77.0,52.8
accept 95121 A Taste of the Sea | Fimbo Greasemitz @ 2548:79.0,54.0
do 96107 Feathers for Fletching | Bring 6 Plains Buzzard Feathers to Neza Bloodsnout at Rog'mar. @ 2548:64.8,55.6
turnin 96107 Feathers for Fletching | Neza Bloodsnout @ 2548:60.6,47.8
do 95121 A Taste of the Sea | Gather 12 Murloc Eyes and 6 pieces of Sand Crawler Meat for Fimbo… @ 2548:71.0,69.5
turnin 95121 A Taste of the Sea | Fimbo Greasemitz @ 2548:79.0,54.0
do 93786 A Message in Blood | Slay 12 Meadowsbrook Farmhands, then return to Krom'rosh with news of… @ 2548:45.2,80.7
turnin 93786 A Message in Blood | Krom'rosh @ 2548:59.4,45.6
note Travel to Badlands
learnflight 21 Learn the flight point: Kargath, Badlands @ 1418:4.1,44.9
accept 710 Study of the Elements: Rock | Lotwil Veriatus @ 1418:25.9,44.9
do 710 Study of the Elements: Rock | Find 10 Small Stone Shards and bring them to Lotwil Veriatus in the… @ 1418:18.8,43.0
turnin 710 Study of the Elements: Rock | Lotwil Veriatus @ 1418:25.9,44.9
accept 711 Study of the Elements: Rock | Lotwil Veriatus @ 1418:25.9,44.9
accept 1419 Coyote Thieves | Neeka Bloodscar @ 1418:6.5,47.2
accept 1420 Report to Helgrum | Neeka Bloodscar @ 1418:6.5,47.2
accept 79951 Mummies: A Guide to the Unsavory Undead | Owen Thadd @ 1418:56.7,39.9
do 79951 Mummies: A Guide to the Unsavory Undead | Finish the objectives @ 1418:56.7,39.9
do 1419 Coyote Thieves | Bring 30 Coyote Jawbones to Neeka Bloodscar in Kargath. @ 1418:53.0,56.6
turnin 1419 Coyote Thieves | Neeka Bloodscar @ 1418:6.5,47.2
do 711 Study of the Elements: Rock | Bring 3 Large Stone Slabs to Lotwil Veriatus in the Badlands. @ 1418:40.5,78.3
turnin 711 Study of the Elements: Rock | Lotwil Veriatus @ 1418:25.9,44.9
note Travel to Swamp of Sorrows
learnflight 56 Learn the flight point: Stonard, Swamp of Sorrows @ 1435:46.1,54.7
turnin 1420 Report to Helgrum | Helgrum the Swift @ 1435:47.7,55.2
accept 1418 Neeka Bloodscar | Helgrum the Swift @ 1435:47.7,55.2
accept 698 Lack of Surplus | Dar @ 1435:44.7,57.2
accept 1389 Draenethyst Crystals | Magtoor @ 1435:26.0,31.4
do 1389 Draenethyst Crystals | Bring 6 Draenethyst crystals to Magtoor at The Harborage in the Swamp… @ 1435:62.3,23.6
do 698 Lack of Surplus | Bring 8 Unprepared Sawtooth Flanks to Tok'Kar in Swamp of Sorrows. @ 1435:78.0,28.4
turnin 1389 Draenethyst Crystals | Magtoor @ 1435:26.0,31.4
turnin 698 Lack of Surplus | Tok'Kar @ 1435:81.3,81.0
note Travel to Stranglethorn Vale
accept 192 Panther Mastery | Sir S. J. Erlgadin @ 1434:35.5,10.6
accept 95748 The Gurubashi Legends of Old | Kin'weelay @ 1434:32.3,27.7
accept 570 Mok'thardin's Enchantment | Far Seer Mok'thardin @ 1434:32.1,29.2
do 570 Mok'thardin's Enchantment | Far Seer Mok'thardin at the Grom'gol base camp wants 8 Shadowmaw… @ 1434:39.6,35.5
do 192 Panther Mastery | Sir S. J. Erlgadin of Nesingwary's Expedition wants you to kill 10… @ 1434:41.3,34.8
turnin 570 Mok'thardin's Enchantment | Far Seer Mok'thardin @ 1434:32.1,29.2
turnin 192 Panther Mastery | Sir S. J. Erlgadin @ 1434:35.5,10.6
do 95748 The Gurubashi Legends of Old | Use the hide and charcoal to create a rubbing of the Third Troll… @ 1434:22.9,12.0
accept 196 Raptor Mastery | Hemet Nesingwary @ 1434:35.7,10.8
turnin 95748 The Gurubashi Legends of Old | Kin'weelay @ 1434:32.3,27.7
accept 95770 Locating the Lost City | Kin'weelay @ 1434:32.3,27.7
turnin 95770 Locating the Lost City | Kin'weelay @ 1434:32.3,27.7
accept 584 Bloodscalp Clan Heads | Nimboya @ 1434:32.2,27.7
accept 95773 Enemies in the Water | Commander Aggro'gosh @ 1434:32.2,28.9
accept 572 Mok'thardin's Enchantment | Far Seer Mok'thardin @ 1434:32.1,29.2
do 95773 Enemies in the Water | Gather 10 Brinescale Tridents from Brinescale Skirmishers. @ 1434:23.1,26.8
turnin 95773 Enemies in the Water | Commander Aggro'gosh @ 1434:32.2,28.9
do 196 Raptor Mastery | Hemet Nesingwary wants you to kill 10 Jungle Stalkers. @ 1434:28.9,44.2
do 572 Mok'thardin's Enchantment | Bring 10 Jungle Stalker Feathers to Far Seer Mok'thardin at the… @ 1434:28.9,44.2
turnin 572 Mok'thardin's Enchantment | Far Seer Mok'thardin @ 1434:32.1,29.2
accept 571 Mok'thardin's Enchantment | Far Seer Mok'thardin @ 1434:32.1,29.2
turnin 196 Raptor Mastery | Hemet Nesingwary @ 1434:35.7,10.8
do 584 Bloodscalp Clan Heads | Bring Gan'zulah's Head and Nezzliok's Head to the bubbling cauldron… @ 1434:23.4,8.1
turnin 584 Bloodscalp Clan Heads | Bubbling Cauldron @ 1434:32.2,27.6
accept 585 Speaking with Nezzliok | Bubbling Cauldron @ 1434:32.2,27.6
do 585 Speaking with Nezzliok | Bring a Balia'mah Trophy, a Ziata'jai Trophy and a Zul'Mamwe Trophy… @ 1434:42.2,36.1
turnin 585 Speaking with Nezzliok | Bubbling Cauldron @ 1434:32.2,27.6
accept 595 The Bloodsail Buccaneers | First Mate Crazz @ 1434:28.1,76.2
accept 606 Scaring Shaky | "Sea Wolf" MacKinley @ 1434:27.8,77.1
accept 600 Venture Company Mining | Crank Fizzlebub @ 1434:27.1,77.2
turnin 595 The Bloodsail Buccaneers | Bloodsail Correspondence @ 1434:27.3,69.5
accept 597 The Bloodsail Buccaneers | Bloodsail Correspondence @ 1434:27.3,69.5
turnin 597 The Bloodsail Buccaneers | First Mate Crazz @ 1434:28.1,76.2
accept 599 The Bloodsail Buccaneers | First Mate Crazz @ 1434:28.1,76.2
turnin 599 The Bloodsail Buccaneers | Fleet Master Seahorn @ 1434:27.2,77.0
accept 587 Up to Snuff | Deeg @ 1434:26.9,77.3
do 587 Up to Snuff | Deeg in Booty Bay wants you to bring him 15 shares of Snuff. @ 1434:29.9,81.2
turnin 587 Up to Snuff | Deeg @ 1434:26.9,77.3
do 571 Mok'thardin's Enchantment | Bring an Aged Gorilla Sinew to Far Seer Mok'thardin in Grom'gol. @ 1434:33.0,64.8
do 606 Scaring Shaky | Bring 5 Mistvale Giblets to "Shaky" Phillipe in Booty Bay. @ 1434:33.0,64.8
turnin 606 Scaring Shaky | "Shaky" Phillipe @ 1434:26.9,73.6
accept 607 Return to MacKinley | "Shaky" Phillipe @ 1434:26.9,73.6
turnin 607 Return to MacKinley | "Sea Wolf" MacKinley @ 1434:27.8,77.1
turnin 571 Mok'thardin's Enchantment | Far Seer Mok'thardin @ 1434:32.1,29.2
do 600 Venture Company Mining | Bring 10 Singing Blue Crystals to Crank Fizzlebub in Booty Bay. @ 1434:41.4,43.8
turnin 600 Venture Company Mining | Crank Fizzlebub @ 1434:27.1,77.2
[SHAMAN] note Class quests: Challenge of the Desert Wolf (level 37)
[SHAMAN] accept 95753 Challenge of the Desert Wolf | Odd Totem @ 1446:43.0,41.2
[SHAMAN] turnin 95753 Challenge of the Desert Wolf | Odd Totem @ 1446:45.6,37.8
level 38 | Run Razorfen Downs (The Barrens) with a group, or kill monsters in this zone, until level 38
accept 209 Skullsplitter Tusks | Kebok @ 1434:27.0,77.1
accept 576 Keep An Eye Out | Dizzy One-Eye @ 1434:28.6,75.9
do 576 Keep An Eye Out | Dizzy One-Eye in Booty Bay wants you to retrieve his eye from the… @ 1434:29.9,81.2
turnin 576 Keep An Eye Out | Dizzy One-Eye @ 1434:28.6,75.9
accept 598 Split Bone Necklace | Kin'weelay @ 1434:32.3,27.7
do 209 Skullsplitter Tusks | Acquire 18 Skullsplitter Tusks and return them to Kebok. @ 1434:46.5,38.8
do 598 Split Bone Necklace | Bring 25 Split Bone Necklaces to Kin'weelay at the Grom'gol Base camp. @ 1434:46.5,38.8
turnin 598 Split Bone Necklace | Kin'weelay @ 1434:32.3,27.7
turnin 209 Skullsplitter Tusks | Kebok @ 1434:27.0,77.1
level 39 | Run Razorfen Downs (The Barrens) with a group, or kill monsters in this zone, until level 39
[DUNGEON722] note Dungeon: Razorfen Downs, levels 37 to 46. Not for you? Skip this dungeon in the ... menu.
[DUNGEON722] accept 3341 Bring the End | Andrew Brownell @ 1458:74.0,33.3
[DUNGEON722] accept 6626 A Host of Evil | Myriam Moonsinger @ 1413:49.0,94.9
[DUNGEON722] group 129 722 Find a group for Razorfen Downs @ 1413:50.0,93.0
[DUNGEON722] dungeon 129 722 Run Razorfen Downs: its quests are done inside @ 1413:50.0,93.0
[DUNGEON722] turnin 6626 A Host of Evil | Myriam Moonsinger @ 1413:49.0,94.9
[DUNGEON722] turnin 3341 Bring the End | Andrew Brownell @ 1458:74.0,33.3
accept 604 The Bloodsail Buccaneers | Fleet Master Seahorn @ 1434:27.2,77.0
accept 617 Akiris by the Bundle | Privateer Bloads @ 1434:26.8,76.4
do 604 The Bloodsail Buccaneers | Fleet Master Seahorn in Booty Bay wants you to kill 10 Bloodsail… @ 1434:27.2,82.7
turnin 604 The Bloodsail Buccaneers | Fleet Master Seahorn @ 1434:27.2,77.0
do 617 Akiris by the Bundle | Bring 10 Bundles of Akiris Reed to Privateer Bloads in Booty Bay. @ 1434:26.2,62.4
turnin 617 Akiris by the Bundle | Privateer Bloads @ 1434:26.8,76.4
note Take the zeppelin from Tirisfal Glades or Grom'gol (Stranglethorn Vale) to Orgrimmar, then head for Dustwallow Marsh
accept 1166 Overlord Mok'Morokk's Concern | Overlord Mok'Morokk @ 1445:36.3,31.4
accept 98192 Skin Careful, Skin Sharp | Krak @ 1445:36.4,30.9
accept 1168 Army of the Black Dragon | Tharg @ 1445:37.4,31.4
accept 1169 Identifying the Brood | Draz'Zilb @ 1445:37.1,33.1
do 1166 Overlord Mok'Morokk's Concern | Overlord Mok'Morokk in Brackenwall Village wants you to retrieve his… @ 1445:38.7,65.6
do 1168 Army of the Black Dragon | Tharg in Brackenwall Village wants you to kill 10 Firemane Scouts, 10… @ 1445:42.5,67.7
do 1169 Identifying the Brood | Draz'Zilb in Brackenwall Village would like you to bring him 15… @ 1445:45.5,73.1
do 98192 Skin Careful, Skin Sharp | Bring 8 Intact Raptor Hides to Krak in Brackenwall Village. @ 1445:33.1,65.7
turnin 1169 Identifying the Brood | Draz'Zilb @ 1445:37.1,33.1
accept 1170 The Brood of Onyxia | Draz'Zilb @ 1445:37.1,33.1
turnin 1166 Overlord Mok'Morokk's Concern | Overlord Mok'Morokk @ 1445:36.3,31.4
turnin 1170 The Brood of Onyxia | Overlord Mok'Morokk @ 1445:36.3,31.4
accept 1171 The Brood of Onyxia | Overlord Mok'Morokk @ 1445:36.3,31.4
turnin 98192 Skin Careful, Skin Sharp | Krak @ 1445:36.4,30.9
turnin 1168 Army of the Black Dragon | Tharg @ 1445:37.4,31.4
turnin 1171 The Brood of Onyxia | Draz'Zilb @ 1445:37.1,33.1
level 40 | Run Razorfen Downs (The Barrens) with a group, or kill monsters in this zone, until level 40
accept 98205 Whelps are the Worst! | Drazzit Dripvalve @ 1445:41.0,75.8
accept 98215 Dragon Scales, Post Burnt Tails | Drazzit Dripvalve @ 1445:41.0,75.8
do 98205 Whelps are the Worst! | Slay 8 Searing Hatchlings and 8 Searing Whelps. @ 1445:45.5,73.1
turnin 98205 Whelps are the Worst! | Drazzit Dripvalve @ 1445:41.0,75.8
do 98215 Dragon Scales, Post Burnt Tails | Bring 20 Shed Dark Dragonscales to Drazzit Dripvalve. @ 1445:45.1,69.7
turnin 98215 Dragon Scales, Post Burnt Tails | Drazzit Dripvalve @ 1445:41.0,75.8
[TAUREN,DRUID] note Class quests: Wisdom of the Guardians (level 40)
[TAUREN,DRUID] accept 81924 Wisdom of the Guardians | Tyrisius @ 1444:57.2,69.0
[TAUREN,DRUID] turnin 81924 Wisdom of the Guardians | Tyrisius @ 1444:57.2,69.0
[WARLOCK] note Class quests: Summon Felsteed (level 40)
[WARLOCK] accept 4489 Summon Felsteed | Kaal Soulreaper @ 1458:86.2,15.9
[WARLOCK] turnin 4489 Summon Felsteed | Strahad Farsan @ 1413:62.6,35.5
[WARLOCK] note Class quests: Summon Felsteed (level 40)
[WARLOCK] accept 4490 Summon Felsteed | Strahad Farsan @ 1413:62.6,35.5
[WARLOCK] turnin 4490 Summon Felsteed | Strahad Farsan @ 1413:62.6,35.5
[TAUREN,UNDEAD,PALADIN] note Class quests: A Paladin's Steed (level 40)
[TAUREN,UNDEAD,PALADIN] accept 94971 A Paladin's Steed | Danitha Morr @ 1420:22.1,44.7
[TAUREN,UNDEAD,PALADIN] turnin 94971 A Paladin's Steed | Danitha Morr @ 1420:22.1,44.7
[UNDEAD,PALADIN] note Class quests: Report to Danitha (level 40)
[UNDEAD,PALADIN] accept 97022 Report to Danitha | Garen Largo @ 1458:47.2,14.4
[UNDEAD,PALADIN] turnin 97022 Report to Danitha | Danitha Morr @ 1420:22.1,44.7
[WARLOCK] note Class quests: Summon Felsteed (level 40)
[WARLOCK] accept 3631 Summon Felsteed | Zevrost @ 1454:48.5,45.4
[WARLOCK] turnin 3631 Summon Felsteed | Strahad Farsan @ 1413:62.6,35.5
note Travel to Orgrimmar
[TROLL,PRIEST] turnin 5642 Shadowguard | Ur'kyo @ 1454:35.6,87.8
[MAGE] accept 1947 Journey to the Marsh | Deino @ 1454:38.5,86.1
[MAGE] accept 1953 Return to the Marsh | Anastasia Hartwell @ 1454:39.2,86.3
accept 8769 A Ticking Present | Ticking Present @ 1454:52.3,69.3
turnin 8769 A Ticking Present | Ticking Present @ 1454:52.3,69.3
[WARLOCK] accept 3631 Summon Felsteed | Zevrost @ 1454:48.5,45.4
turnin 1145 The Swarm Grows | Belgrom Rockmaul @ 1454:75.2,34.2
accept 1146 The Swarm Grows | Belgrom Rockmaul @ 1454:75.2,34.2
accept 2981 A Threat in Feralas | Belgrom Rockmaul @ 1454:75.2,34.2
note Travel to Feralas
learnflight 42 Learn the flight point: Camp Mojache, Feralas @ 1444:75.4,44.3
turnin 2981 A Threat in Feralas | Rok Orhan @ 1444:75.8,43.6
accept 2975 The Ogres of Feralas | Rok Orhan @ 1444:75.8,43.6
accept 2862 War on the Woodpaw | Hadoken Swiftstrider @ 1444:74.9,42.5
do 2975 The Ogres of Feralas | Rok Orhan in Camp Mojache wants you to kill 10 Gordunni Ogres, 10… @ 1444:75.6,33.5
turnin 2975 The Ogres of Feralas | Rok Orhan @ 1444:75.8,43.6
accept 2980 The Ogres of Feralas | Rok Orhan @ 1444:75.8,43.6
do 2862 War on the Woodpaw | Bring 10 Woodpaw Gnoll Manes to Hadoken Swiftstrider in Camp Mojache. @ 1444:71.2,53.8
turnin 2862 War on the Woodpaw | Hadoken Swiftstrider @ 1444:74.9,42.5
accept 2863 Alpha Strike | Hadoken Swiftstrider @ 1444:74.9,42.5
do 2863 Alpha Strike | Kill 5 Woodpaw Alphas and return to Hadoken Swiftstrider within one… @ 1444:71.4,55.9
turnin 2863 Alpha Strike | Hadoken Swiftstrider @ 1444:74.9,42.5
accept 2902 Woodpaw Investigation | Hadoken Swiftstrider @ 1444:74.9,42.5
turnin 2902 Woodpaw Investigation | Woodpaw Battle Map @ 1444:71.6,55.9
accept 2903 The Battle Plans | Woodpaw Battle Map @ 1444:71.6,55.9
turnin 2903 The Battle Plans | Hadoken Swiftstrider @ 1444:74.9,42.5
do 2980 The Ogres of Feralas | Rok Orhan in Camp Mojache wants you to kill 10 Gordunni Shaman, 10… @ 1444:59.5,64.5
turnin 2980 The Ogres of Feralas | Rok Orhan @ 1444:75.8,43.6
note Travel to Thousand Needles
turnin 1112 Parts for Kravel | Kravel Koalbeard @ 1441:77.8,77.3
accept 1114 Delivery to the Gnomes | Kravel Koalbeard @ 1441:77.8,77.3
turnin 1114 Delivery to the Gnomes | Fizzle Brassbolts @ 1441:78.1,77.1
turnin 1146 The Swarm Grows | Moktar Krin @ 1441:67.6,63.9
accept 1147 The Swarm Grows | Moktar Krin @ 1441:67.6,63.9
do 1147 The Swarm Grows | Kill 5 Silithid Searchers, 5 Silithid Hive Drones, and 5 Silithid… @ 1441:68.1,86.0
turnin 1147 The Swarm Grows | Moktar Krin @ 1441:67.6,63.9
level 41 | Run Razorfen Downs (The Barrens) with a group, or kill monsters in this zone, until level 41
note Travel to Tanaris
learnflight 40 Learn the flight point: Gadgetzan, Tanaris @ 1446:51.6,25.5
accept 1690 Wastewander Justice | Chief Engineer Bilgewhizzle @ 1446:52.5,28.5
accept 1707 Water Pouch Bounty | Spigot Operator Luglunket @ 1446:52.5,28.4
accept 2875 WANTED: Andre Firebeard | Wanted Poster @ 1446:51.8,27.0
accept 8365 Pirate Hats Ahoy! | Haughty Modiste @ 1446:66.6,22.3
accept 8366 Southsea Shakedown | Security Chief Bilgewhizzle @ 1446:67.1,23.9
do 1690 Wastewander Justice | Take down 10 Wastewander Bandits and Thieves east of Gadgetzan, then… @ 1446:63.6,31.0
do 1707 Water Pouch Bounty | Bring 5 Wastewander Water Pouches to Spigot Operator Luglunket in… @ 1446:62.2,35.0
turnin 1690 Wastewander Justice | Chief Engineer Bilgewhizzle @ 1446:52.5,28.5
turnin 1707 Water Pouch Bounty | Spigot Operator Luglunket @ 1446:52.5,28.4
accept 1691 More Wastewander Justice | Chief Engineer Bilgewhizzle @ 1446:52.5,28.5
[SHAMAN] accept 95753 Challenge of the Desert Wolf | Odd Totem @ 1446:43.0,41.2
[SHAMAN] turnin 95753 Challenge of the Desert Wolf | Odd Totem @ 1446:45.6,37.8
do 1691 More Wastewander Justice | Take down 10 Wastewander Shadow Mages, 8 Wastewander Rogues, and 6… @ 1446:61.7,38.2
turnin 1691 More Wastewander Justice | Chief Engineer Bilgewhizzle @ 1446:52.5,28.5
do 2875 WANTED: Andre Firebeard | Bring Andre's Head to Security Chief Bilgewhizzle in Steamwheedle… @ 1446:73.4,47.1
do 8365 Pirate Hats Ahoy! | Haughty Modiste wants you to collect 20 Southsea Pirate Hats and… @ 1446:74.0,46.6
do 8366 Southsea Shakedown | Security Chief Bilgewhizzle of Steamwheedle Port in Tanaris wants you… @ 1446:74.0,46.6
turnin 2875 WANTED: Andre Firebeard | Security Chief Bilgewhizzle @ 1446:67.1,23.9
turnin 8366 Southsea Shakedown | Security Chief Bilgewhizzle @ 1446:67.1,23.9
turnin 8365 Pirate Hats Ahoy! | Haughty Modiste @ 1446:66.6,22.3
note Travel to Feralas
accept 2973 A New Cloak's Sheen | Krueg Skullsplitter @ 1444:75.9,42.7
accept 7730 Zukk'ash Infestation | Hadoken Swiftstrider @ 1444:74.9,42.5
accept 82656 Wild Leather Vest | Jangdor Swiftstrider @ 1444:74.4,42.9
turnin 82656 Wild Leather Vest | Jangdor Swiftstrider @ 1444:74.4,42.9
accept 3121 A Strange Request | Witch Doctor Uzer'i @ 1444:74.4,43.4
do 2973 A New Cloak's Sheen | Bring 10 Iridescent Sprite Darter Wings to Krueg Skullsplitter in… @ 1444:66.6,46.9
turnin 2973 A New Cloak's Sheen | Krueg Skullsplitter @ 1444:75.9,42.7
accept 2974 A Grim Discovery | Krueg Skullsplitter @ 1444:75.9,42.7
do 2974 A Grim Discovery | Bring 20 Grimtotem Horns to Krueg Skullsplitter in Camp Mojache. @ 1444:69.0,40.8
turnin 2974 A Grim Discovery | Krueg Skullsplitter @ 1444:75.9,42.7
accept 2976 A Grim Discovery | Krueg Skullsplitter @ 1444:75.9,42.7
do 7730 Zukk'ash Infestation | Bring 20 Zukk'ash Carapaces to Hadoken Swiftstrider at Camp Mojache… @ 1444:74.8,63.1
turnin 7730 Zukk'ash Infestation | Hadoken Swiftstrider @ 1444:74.9,42.5
note Travel to Orgrimmar
turnin 3121 A Strange Request | Neeru Fireblade @ 1454:49.5,50.6
accept 3122 Return to Witch Doctor Uzer'i | Neeru Fireblade @ 1454:49.5,50.6
turnin 2976 A Grim Discovery | Belgrom Rockmaul @ 1454:75.2,34.2
note Take the zeppelin from Orgrimmar to Tirisfal Glades or Grom'gol (Stranglethorn Vale), then head for Undercity
turnin 79951 Mummies: A Guide to the Unsavory Undead | Owen Thadd @ 1458:73.4,33.0
accept 82208 Greater Friend of the Library | Owen Thadd @ 1458:73.4,33.0
turnin 82208 Greater Friend of the Library | Owen Thadd @ 1458:73.4,33.0
[UNDEAD,PALADIN] accept 97022 Report to Danitha | Garen Largo @ 1458:47.6,15.6
accept 232 Errand for Apothecary Zinge | Apothecary Zinge @ 1458:50.1,68.0
turnin 232 Errand for Apothecary Zinge | Alessandro Luca @ 1458:58.6,54.7
accept 238 Errand for Apothecary Zinge | Alessandro Luca @ 1458:58.6,54.7
turnin 238 Errand for Apothecary Zinge | Apothecary Zinge @ 1458:50.1,68.0
accept 495 The Crown of Will | Sharlindra @ 1458:57.6,93.8
note Travel to Stranglethorn Vale
accept 573 Mok'thardin's Enchantment | Far Seer Mok'thardin @ 1434:32.1,29.2
accept 608 The Bloodsail Buccaneers | Fleet Master Seahorn @ 1434:27.2,77.0
accept 621 Zanzil's Secret | Crank Fizzlebub @ 1434:27.1,77.2
accept 609 Voodoo Dues | "Sea Wolf" MacKinley @ 1434:27.8,77.1
do 608 The Bloodsail Buccaneers | Fleet-Master Seahorn in Booty Bay wants you to kill Captain… @ 1434:30.6,90.6
turnin 608 The Bloodsail Buccaneers | Fleet Master Seahorn @ 1434:27.2,77.0
do 573 Mok'thardin's Enchantment | Far Seer Mok'thardin of Grom'gol needs Holy Spring Water. He also… @ 1434:26.2,62.4
do 609 Voodoo Dues | Bring Maury's Clubbed Foot, Jon-Jon's Golden Spyglass, and Chucky's… @ 1434:34.9,51.8
do 621 Zanzil's Secret | Bring 12 samples of Zanzil's Mixture to Crank Fizzlebub in Booty Bay. @ 1434:39.6,57.9
turnin 609 Voodoo Dues | "Sea Wolf" MacKinley @ 1434:27.8,77.1
turnin 621 Zanzil's Secret | Crank Fizzlebub @ 1434:27.1,77.2
turnin 573 Mok'thardin's Enchantment | Far Seer Mok'thardin @ 1434:32.1,29.2
accept 586 Speaking with Gan'zulah | Bubbling Cauldron @ 1434:32.2,27.6
do 586 Speaking with Gan'zulah | Kill 8 Skullsplitter Hunters, 6 Skullsplitter Headhunters, and 4… @ 1434:46.2,43.0
turnin 586 Speaking with Gan'zulah | Bubbling Cauldron @ 1434:32.2,27.6
accept 588 The Fate of Yenniku | Bubbling Cauldron @ 1434:32.2,27.6
turnin 588 The Fate of Yenniku | Kin'weelay @ 1434:32.3,27.7
accept 589 The Singing Crystals | Kin'weelay @ 1434:32.3,27.7
do 589 The Singing Crystals | Bring 3 Pulsing Blue Shards to Kin'weelay at the Grom'gol Base Camp. @ 1434:43.4,47.9
turnin 589 The Singing Crystals | Kin'weelay @ 1434:32.3,27.7
[MAGE] note Class quests: A Lesson in Literacy (level 42)
[MAGE] accept 82084 A Lesson in Literacy | Owen Thadd @ 1458:73.4,33.0
[MAGE] do 82084 A Lesson in Literacy | Track down and collect the spellbook materials requested by the… @ 1425:39.1,52.6
[MAGE] turnin 82084 A Lesson in Literacy | Owen Thadd @ 1458:73.4,33.0
note Travel to Swamp of Sorrows
accept 699 Lack of Surplus | Tok'Kar @ 1435:81.3,81.0
accept 81947 Sanguine Sorcery | Owen Thadd @ 1435:70.0,51.0
do 81947 Sanguine Sorcery | Finish the objectives @ 1435:70.0,51.0
accept 1424 Pool of Tears | Fel'zerul @ 1435:47.9,54.8
accept 1430 Fresh Meat | Dar @ 1435:44.7,57.2
do 1424 Pool of Tears | Fel'zerul in Stonard wants you to gather 10 Atal'ai Artifacts. @ 1435:72.5,53.1
turnin 1424 Pool of Tears | Fel'zerul @ 1435:47.9,54.8
accept 1429 The Atal'ai Exile | Fel'zerul @ 1435:47.9,54.8
do 699 Lack of Surplus | Bring 6 Sawtooth Snapper Claws to Tok'Kar in the Swamp of Sorrows. @ 1435:79.4,26.7
do 1430 Fresh Meat | Bring 10 Monstrous Crawler Legs to Dar in the Swamp of Sorrows. @ 1435:96.0,46.3
turnin 699 Lack of Surplus | Tok'Kar @ 1435:81.3,81.0
accept 1422 Threat From the Sea | Tok'Kar @ 1435:81.3,81.0
turnin 1422 Threat From the Sea | Katar @ 1435:83.8,80.4
accept 1426 Threat From the Sea | Katar @ 1435:83.8,80.4
do 1426 Threat From the Sea | Kill 10 Marsh Murlocs, 10 Marsh Inkspewer, and 10 Marsh Flesheater… @ 1435:85.3,82.9
turnin 1426 Threat From the Sea | Katar @ 1435:83.8,80.4
accept 1427 Threat From the Sea | Katar @ 1435:83.8,80.4
turnin 1427 Threat From the Sea | Tok'Kar @ 1435:81.3,81.0
accept 1428 Continued Threat | Katar @ 1435:83.8,80.4
do 1428 Continued Threat | Kill 10 Marsh Inkspewers, 10 Marsh Flesheaters, and 10 Marsh Oracles… @ 1435:85.3,82.9
turnin 1428 Continued Threat | Katar @ 1435:83.8,80.4
turnin 1430 Fresh Meat | Dar @ 1435:44.7,57.2
note Travel to Badlands
turnin 1418 Neeka Bloodscar | Neeka Bloodscar @ 1418:6.5,47.2
accept 782 Broken Alliances | Gorn @ 1418:2.9,45.6
accept 712 Study of the Elements: Rock | Lotwil Veriatus @ 1418:25.9,44.9
do 782 Broken Alliances | Kill Boss Tho'grun and bring the Sign of the Earth to Gorn in Kargath. @ 1418:12.6,75.5
do 712 Study of the Elements: Rock | Bring 5 Bracers of Rock Binding to Lotwil Veriatus in the Badlands. @ 1418:5.5,82.3
turnin 782 Broken Alliances | Gorn @ 1418:2.9,45.6
turnin 712 Study of the Elements: Rock | Lotwil Veriatus @ 1418:25.9,44.9
note Travel to The Hinterlands
learnflight 76 Learn the flight point: Revantusk Village, The Hinterlands @ 1425:81.7,81.9
turnin 1429 The Atal'ai Exile | Atal'ai Exile @ 1425:33.8,75.2
accept 81954 Venomous Journeys | Owen Thadd @ 1425:36.0,72.8
do 81954 Venomous Journeys | Finish the objectives @ 1425:36.0,72.8
accept 2933 Venom Bottles | Venom Bottle @ 1425:23.5,58.8
note Travel to Hillsbrad Foothills
turnin 495 The Crown of Will | Melisara @ 1424:62.6,20.6
turnin 2933 Venom Bottles | Apothecary Lydon @ 1424:61.4,19.1
note Travel to Undercity
turnin 81947 Sanguine Sorcery | Owen Thadd @ 1458:73.4,33.0
turnin 81954 Venomous Journeys | Owen Thadd @ 1458:73.4,33.0
level 43 | Run Uldaman (Badlands) with a group, or kill monsters in this zone, until level 43
level 44 | Run Uldaman (Badlands) with a group, or kill monsters in this zone, until level 44
note Travel to The Hinterlands
accept 7828 Stalking the Stalkers | Huntsman Markhor @ 1425:79.2,79.5
accept 7829 Hunt the Savages | Huntsman Markhor @ 1425:79.2,79.5
accept 7830 Avenging the Fallen | Huntsman Markhor @ 1425:79.2,79.5
accept 7841 Message to the Wildhammer | Otho Moji'ko @ 1425:79.4,79.1
accept 7844 Cannibalistic Cousins | Mystic Yayo'jin @ 1425:78.8,78.2
accept 7839 Vilebranch Hooligans | Smith Slagtree @ 1425:77.2,80.1
do 7828 Stalking the Stalkers | Huntsman Markhor at Revantusk Village in the Hinterlands wants you to… @ 1425:63.1,52.4
do 7830 Avenging the Fallen | Huntsman Markhor at Revantusk Village in the Hinterlands wants you to… @ 1425:63.8,52.0
do 7839 Vilebranch Hooligans | Smith Slagtree at Revantusk Village in the Hinterlands wants you to… @ 1425:66.4,44.8
do 7829 Hunt the Savages | Huntsman Markhor at Revantusk Village in the Hinterlands wants you to… @ 1425:56.1,46.1
do 7844 Cannibalistic Cousins | Mystic Yayo'jin at Revantusk Village in the Hinterlands wants you to… @ 1425:50.3,63.2
turnin 7839 Vilebranch Hooligans | Smith Slagtree @ 1425:77.2,80.1
turnin 7828 Stalking the Stalkers | Huntsman Markhor @ 1425:79.2,79.5
turnin 7829 Hunt the Savages | Huntsman Markhor @ 1425:79.2,79.5
turnin 7830 Avenging the Fallen | Huntsman Markhor @ 1425:79.2,79.5
turnin 7844 Cannibalistic Cousins | Mystic Yayo'jin @ 1425:78.8,78.2
do 7841 Message to the Wildhammer | Otho Moji'ko at Revantusk Village in the Hinterlands wants you to… @ 1425:31.1,47.9
turnin 7841 Message to the Wildhammer | Otho Moji'ko @ 1425:79.4,79.1
accept 7842 Another Message to the Wildhammer | Otho Moji'ko @ 1425:79.4,79.1
do 7842 Another Message to the Wildhammer | Otho Moji'ko at Revantusk Village in the Hinterlands wants you to… @ 1425:30.6,57.7
turnin 7842 Another Message to the Wildhammer | Otho Moji'ko @ 1425:79.4,79.1
level 45 | Run Zul'Farrak (Tanaris) with a group, or kill monsters in this zone, until level 45
note Travel to Searing Gorge
learnflight 75 Learn the flight point: Thorium Point, Searing Gorge @ 1427:34.8,30.6
accept 7723 Curse These Fat Fingers | Hansel Heavyhands @ 1427:38.6,27.8
accept 7724 Fiery Menace! | Hansel Heavyhands @ 1427:38.6,27.8
accept 7727 Incendosaurs? Whateverosaur is More Like It | Hansel Heavyhands @ 1427:38.6,27.8
accept 7728 STOLEN: Smithing Tuyere and Lookout's Spyglass | Wanted/Missing/Lost & Found @ 1427:37.6,26.5
accept 7729 JOB OPPORTUNITY: Culling the Competition | Wanted/Missing/Lost & Found @ 1427:37.6,26.5
do 7727 Incendosaurs? Whateverosaur is More Like It | Hansel Heavyhands wants you to kill 20 Incendosaurs. @ 1427:48.5,26.5
turnin 7727 Incendosaurs? Whateverosaur is More Like It | Hansel Heavyhands @ 1427:38.6,27.8
accept 81955 A Mind of Metal | Owen Thadd @ 1427:37.8,49.3
do 81955 A Mind of Metal | Finish the objectives @ 1427:37.8,49.3
do 7723 Curse These Fat Fingers | Hansel Heavyhands wants you to kill 20 Heavy War Golems. @ 1427:38.3,48.0
do 7728 STOLEN: Smithing Tuyere and Lookout's Spyglass | Find and return the Smithing Tuyere and Lookout's Spyglass to… @ 1427:38.1,51.4
turnin 7723 Curse These Fat Fingers | Hansel Heavyhands @ 1427:38.6,27.8
turnin 7728 STOLEN: Smithing Tuyere and Lookout's Spyglass | Taskmaster Scrange @ 1427:39.0,27.5
do 7729 JOB OPPORTUNITY: Culling the Competition | Slay 15 Dark Iron Taskmasters and 15 Dark Iron Slavers. Return to… @ 1427:42.8,40.5
turnin 7729 JOB OPPORTUNITY: Culling the Competition | Taskmaster Scrange @ 1427:39.0,27.5
do 7724 Fiery Menace! | Hansel Heavyhands wants you to kill 20 Greater Lava Spiders in the… @ 1427:29.3,62.4
turnin 7724 Fiery Menace! | Hansel Heavyhands @ 1427:38.6,27.8
[ROGUE] note Class quests: Best Laid Plans (level 45)
[ROGUE] accept 80453 Best Laid Plans | Fahrad @ 1416:84.5,80.3
[ROGUE] turnin 80453 Best Laid Plans | Zan Shivsproket @ 1416:86.0,80.0
[ROGUE] note Class quests: One Last Drop (level 45)
[ROGUE] accept 80454 One Last Drop | Zan Shivsproket @ 1416:86.0,80.0
[ROGUE] turnin 80454 One Last Drop | Dead Drop @ 1421:47.1,71.1
[ROGUE] note Class quests: Biding Our Time (level 45)
[ROGUE] accept 80455 Biding Our Time | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 80455 Biding Our Time | Fahrad @ 1416:84.5,80.3
[ROGUE] note Class quests: Fool Me Twice (level 45)
[ROGUE] accept 80526 Fool Me Twice | Fahrad @ 1416:84.5,80.3
[ROGUE] turnin 80526 Fool Me Twice | Fahrad @ 1416:84.5,80.3
[ROGUE] accept 80411 The Talisman of Kazdor | Fahrad @ 1416:84.5,80.3
[ROGUE] turnin 80411 The Talisman of Kazdor | Fahrad @ 1416:84.5,80.3
[DRUID,HUNTER] note Class quests: Brought to Heel (level 45)
[DRUID,HUNTER] accept 81919 Brought to Heel | Bloodmage Lynnore @ 1419:50.6,14.3
[DRUID,HUNTER] do 81919 Brought to Heel | Bring the fel lifeblood of Calefactus the Unleashed to Bloodmage… @ 1419:47.8,38.0
[DRUID,HUNTER] turnin 81919 Brought to Heel | Bloodmage Lynnore @ 1419:50.6,14.3
note Take the zeppelin from Tirisfal Glades or Grom'gol (Stranglethorn Vale) to Orgrimmar, then head for Tanaris
accept 2605 The Thirsty Goblin | Marin Noggenfogger @ 1446:51.8,28.7
accept 2781 WANTED: Caliph Scorpidsting | Wanted Poster @ 1446:51.8,27.0
accept 5863 The Dunemaul Compound | Andi Lynn @ 1446:52.8,27.4
accept 97530 Dunemaul Dues | Security Chief Bilgewhizzle @ 1446:67.1,23.9
accept 3161 Gahz'ridian | Marvon Rivetseeker @ 1446:52.7,45.9
do 2781 WANTED: Caliph Scorpidsting | Bring the head of Caliph Scorpidsting to Chief Engineer Bilgewhizzle… @ 1446:61.8,38.2
turnin 2781 WANTED: Caliph Scorpidsting | Chief Engineer Bilgewhizzle @ 1446:52.5,28.5
do 5863 The Dunemaul Compound | Andi Lynn in Gadgetzan wants you to destroy the Dunemaul Compound by… @ 1446:40.7,56.9
do 97530 Dunemaul Dues | Security Chief Bilgewhizzle of Steamwheedle Port in Tanaris wants you… @ 1446:40.7,56.9
do 3161 Gahz'ridian | Marvon Rivetseeker in Tanaris wants you to collect 30 Gahz'ridian… @ 1446:46.2,63.3
turnin 3161 Gahz'ridian | Marvon Rivetseeker @ 1446:52.7,45.9
turnin 5863 The Dunemaul Compound | Andi Lynn @ 1446:52.8,27.4
turnin 97530 Dunemaul Dues | Security Chief Bilgewhizzle @ 1446:67.1,23.9
do 2605 The Thirsty Goblin | Collect a Laden Dew Gland and bring it to Marin Noggenfogger in… @ 1446:29.4,66.3
turnin 2605 The Thirsty Goblin | Marin Noggenfogger @ 1446:51.8,28.7
accept 2606 In Good Taste | Marin Noggenfogger @ 1446:51.8,28.7
turnin 2606 In Good Taste | Sprinkle @ 1446:51.1,26.9
note Travel to Feralas
turnin 3122 Return to Witch Doctor Uzer'i | Witch Doctor Uzer'i @ 1444:74.4,43.4
accept 2822 The Mark of Quality | Jangdor Swiftstrider @ 1444:74.4,42.9
accept 7731 Stinglasher | Hadoken Swiftstrider @ 1444:74.9,42.5
accept 7721 Fuel for the Zapping | Zorbin Fandazzle @ 1444:44.8,43.4
do 7721 Fuel for the Zapping | Collect 10 Water Elemental Cores from the Sea Elementals and Sea… @ 1444:45.9,51.7
turnin 7721 Fuel for the Zapping | Zorbin Fandazzle @ 1444:44.8,43.4
do 2822 The Mark of Quality | Bring 10 Thick Yeti Hides to Jangdor Swiftstrider in Camp Mojache. @ 1444:52.3,58.5
turnin 2822 The Mark of Quality | Jangdor Swiftstrider @ 1444:74.4,42.9
accept 7734 Improved Quality | Jangdor Swiftstrider @ 1444:74.4,42.9
do 7731 Stinglasher | Defeat Stinglasher in the Writhing Deep, bringing its glands back to… @ 1444:77.0,61.6
turnin 7731 Stinglasher | Hadoken Swiftstrider @ 1444:74.9,42.5
accept 7732 Zukk'ash Report | Hadoken Swiftstrider @ 1444:74.9,42.5
do 7734 Improved Quality | Bring 10 Rage Scar Yeti Hides to Jangdor Swiftstrider at Camp… @ 1444:53.8,32.0
turnin 7734 Improved Quality | Jangdor Swiftstrider @ 1444:74.4,42.9
note Travel to Orgrimmar
turnin 7732 Zukk'ash Report | Zilzibin Drumlore @ 1454:56.3,46.7
accept 649 Ripple Recovery | Dran Droffers @ 1454:59.5,36.6
turnin 649 Ripple Recovery | Malton Droffers @ 1454:59.6,36.9
accept 2861 Tabetha's Task | Ursyn Ghull @ 1454:38.5,86.1
level 46 | Run Zul'Farrak (Tanaris) with a group, or kill monsters in this zone, until level 46
[DUNGEON1176] note Dungeon: Zul'Farrak, levels 44 to 54. Not for you? Skip this dungeon in the ... menu.
[DUNGEON1176] accept 2768 Divino-matic Rod | Chief Engineer Bilgewhizzle @ 1446:52.5,28.5
[DUNGEON1176] accept 3042 Troll Temper | Trenton Lighthammer @ 1446:51.4,28.8
[DUNGEON1176] accept 2846 Tiara of the Deep | Tabetha @ 1445:46.1,57.1
[DUNGEON1176] group 209 1176 Find a group for Zul'Farrak @ 1446:39.0,21.0
[DUNGEON1176] dungeon 209 1176 Run Zul'Farrak: its quests are done inside @ 1446:39.0,21.0
[DUNGEON1176] turnin 3042 Troll Temper | Trenton Lighthammer @ 1446:51.4,28.8
[DUNGEON1176] turnin 2768 Divino-matic Rod | Chief Engineer Bilgewhizzle @ 1446:52.5,28.5
[DUNGEON1176] turnin 2846 Tiara of the Deep | Tabetha @ 1445:46.1,57.1
note Take the zeppelin from Orgrimmar to Tirisfal Glades or Grom'gol (Stranglethorn Vale), then head for Blasted Lands
accept 2581 Snickerfang Jowls | Bloodmage Drazial @ 1419:50.5,14.2
accept 2583 A Boar's Vitality | Bloodmage Drazial @ 1419:50.5,14.2
accept 2585 The Decisive Striker | Bloodmage Drazial @ 1419:50.5,14.2
accept 2601 The Basilisk's Bite | Bloodmage Lynnore @ 1419:50.6,14.3
accept 2603 Vulture's Vigor | Bloodmage Lynnore @ 1419:50.6,14.3
accept 81956 Conjurer's Codex | Owen Thadd @ 1419:55.4,32.2
do 81956 Conjurer's Codex | Finish the objectives @ 1419:55.4,32.2
do 2583 A Boar's Vitality | Bring three Blasted Boar Lungs, two Scorpok Pincers, and one Basilisk… @ 1419:54.9,30.5
do 2581 Snickerfang Jowls | Bring three Snickerfang Jowls, two Blasted Boar Lungs, and one… @ 1419:54.1,30.9
do 2585 The Decisive Striker | Bring three Scorpok Pincers, two Vulture Gizzards, and one Blasted… @ 1419:57.1,33.2
do 2601 The Basilisk's Bite | Bring ten Basilisk Brains and two Vulture Gizzards to Bloodmage… @ 1419:58.4,36.0
do 2603 Vulture's Vigor | Bring ten Vulture Gizzards and two Snickerfang Jowls to Bloodmage… @ 1419:54.5,36.3
turnin 2581 Snickerfang Jowls | Bloodmage Drazial @ 1419:50.5,14.2
turnin 2583 A Boar's Vitality | Bloodmage Drazial @ 1419:50.5,14.2
turnin 2585 The Decisive Striker | Bloodmage Drazial @ 1419:50.5,14.2
turnin 2601 The Basilisk's Bite | Bloodmage Lynnore @ 1419:50.6,14.3
turnin 2603 Vulture's Vigor | Bloodmage Lynnore @ 1419:50.6,14.3
note Travel to The Hinterlands
accept 7815 Snapjaws, Mon! | Katoom the Angler @ 1425:80.3,81.5
accept 7850 Dark Vessels | Primal Torntusk @ 1425:78.2,81.2
accept 7849 Separation Anxiety | Huntsman Markhor @ 1425:79.2,79.5
do 7850 Dark Vessels | Primal Torntusk at Revantusk Village in the Hinterlands wants you to… @ 1425:64.2,72.2
turnin 7850 Dark Vessels | Primal Torntusk @ 1425:78.2,81.2
do 7815 Snapjaws, Mon! | Katoom the Angler at Revantusk Village in the Hinterlands wants you… @ 1425:81.5,60.5
turnin 7815 Snapjaws, Mon! | Katoom the Angler @ 1425:80.3,81.5
do 7849 Separation Anxiety | Huntsman Markhor at Revantusk Village in the Hinterlands wants you to… @ 1425:58.6,64.8
turnin 7849 Separation Anxiety | Huntsman Markhor @ 1425:79.2,79.5
note Travel to Undercity
turnin 81955 A Mind of Metal | Owen Thadd @ 1458:73.4,33.0
turnin 81956 Conjurer's Codex | Owen Thadd @ 1458:73.4,33.0
level 47 | Run Maraudon (Desolace) with a group, or kill monsters in this zone, until level 47
level 48 | Run Maraudon (Desolace) with a group, or kill monsters in this zone, until level 48
[DUNGEON2100] note Dungeon: Maraudon, levels 46 to 55. Not for you? Skip this dungeon in the ... menu.
[DUNGEON2100] accept 7028 Twisted Evils | Willow @ 1443:62.2,39.6
[DUNGEON2100] accept 7067 The Pariah's Instructions | Centaur Pariah @ 1443:50.4,86.7
[DUNGEON2100] accept 7064 Corruption of Earth and Seed | Selendra @ 1443:26.9,77.7
[DUNGEON2100] accept 7029 Vyletongue Corruption | Vark Battlescar @ 1443:23.2,70.3
[DUNGEON2100] accept 7068 Shadowshard Fragments | Uthel'nay @ 1454:39.2,86.3
[DUNGEON2100] group 349 2100 Find a group for Maraudon @ 1443:29.0,62.0
[DUNGEON2100] dungeon 349 2100 Run Maraudon: its quests are done inside @ 1443:29.0,62.0
[DUNGEON2100] turnin 7029 Vyletongue Corruption | Vark Battlescar @ 1443:23.2,70.3
[DUNGEON2100] turnin 7064 Corruption of Earth and Seed | Selendra @ 1443:26.9,77.7
[DUNGEON2100] turnin 7067 The Pariah's Instructions | Centaur Pariah @ 1443:50.4,86.7
[DUNGEON2100] turnin 7028 Twisted Evils | Willow @ 1443:62.2,39.6
[DUNGEON2100] turnin 7068 Shadowshard Fragments | Uthel'nay @ 1454:39.2,86.3
note Travel to The Hinterlands
accept 7845 Kidnapped Elder Torntusk! | Primal Torntusk @ 1425:78.2,81.2
turnin 7845 Kidnapped Elder Torntusk! | Elder Torntusk @ 1425:59.7,77.8
accept 81786 Hinterlands Mission I: Defeat Moonkin | Field Captain Korlian @ 1425:61.4,34.6
accept 81787 Hinterlands Mission II: Defeat Giant Turtles | Field Captain Korlian @ 1425:61.4,34.6
accept 81826 Hinterlands Mission VII: Recover Star-Touched Dragonegg | Field Captain Korlian @ 1425:61.4,34.6
accept 81830 Hinterlands Mission VIII: Recover Elunar Relic | Field Captain Korlian @ 1425:61.4,34.6
accept 81832 Hinterlands Mission IX: Recover Dreampearl | Field Captain Korlian @ 1425:61.4,34.6
accept 81835 Hinterlands Mission XII: Starshells | Field Captain Korlian @ 1425:61.4,34.6
accept 81838 Hinterlands Mission XIV: Defeat Doomkin | Field Captain Korlian @ 1425:61.4,34.6
accept 81850 Hinterlands Mission XVI: Rescue Elianar Shadowdrinker | Field Captain Korlian @ 1425:61.4,34.6
turnin 81850 Hinterlands Mission XVI: Rescue Elianar Shadowdrinker | Field Captain Korlian @ 1425:61.4,34.6
accept 81851 Hinterlands Mission XVII: Rescue Serlina Starbright | Field Captain Korlian @ 1425:61.4,34.6
turnin 81851 Hinterlands Mission XVII: Rescue Serlina Starbright | Field Captain Korlian @ 1425:61.4,34.6
accept 81852 Hinterlands Mission XVIII: Rescue Veanna Cloudsleeper | Field Captain Korlian @ 1425:61.4,34.6
turnin 81852 Hinterlands Mission XVIII: Rescue Veanna Cloudsleeper | Field Captain Korlian @ 1425:61.4,34.6
accept 82068 Fight the Nightmare Incursions | Field Captain Korlian @ 1425:61.4,34.6
turnin 82068 Fight the Nightmare Incursions | Field Captain Korlian @ 1425:61.4,34.6
do 81786 Hinterlands Mission I: Defeat Moonkin | This quest is no longer available within the game. @ 1425:57.8,42.6
do 81830 Hinterlands Mission VIII: Recover Elunar Relic | This quest is no longer available within the game. @ 1425:56.7,43.5
do 81838 Hinterlands Mission XIV: Defeat Doomkin | This quest is no longer available within the game. @ 1425:56.6,43.4
turnin 81786 Hinterlands Mission I: Defeat Moonkin | Field Captain Korlian @ 1425:61.4,34.6
turnin 81830 Hinterlands Mission VIII: Recover Elunar Relic | Field Captain Korlian @ 1425:61.4,34.6
turnin 81838 Hinterlands Mission XIV: Defeat Doomkin | Field Captain Korlian @ 1425:61.4,34.6
do 81787 Hinterlands Mission II: Defeat Giant Turtles | This quest is no longer available within the game. @ 1425:66.6,43.4
do 81835 Hinterlands Mission XII: Starshells | This quest is no longer available within the game. @ 1425:66.6,43.4
turnin 81787 Hinterlands Mission II: Defeat Giant Turtles | Field Captain Korlian @ 1425:61.4,34.6
turnin 81835 Hinterlands Mission XII: Starshells | Field Captain Korlian @ 1425:61.4,34.6
do 81826 Hinterlands Mission VII: Recover Star-Touched Dragonegg | This quest is no longer available within the game. @ 1425:45.4,38.8
turnin 81826 Hinterlands Mission VII: Recover Star-Touched Dragonegg | Field Captain Korlian @ 1425:61.4,34.6
do 81832 Hinterlands Mission IX: Recover Dreampearl | This quest is no longer available within the game. @ 1425:72.3,54.1
turnin 81832 Hinterlands Mission IX: Recover Dreampearl | Field Captain Korlian @ 1425:61.4,34.6
note Take the zeppelin from Tirisfal Glades or Grom'gol (Stranglethorn Vale) to Orgrimmar, then head for Feralas
accept 3063 Vengeance on the Northspring | Talo Thornhoof @ 1444:76.2,43.8
accept 3380 The Sunken Temple | Witch Doctor Uzer'i @ 1444:74.4,43.4
[TAUREN,DRUID] accept 81924 Wisdom of the Guardians | Tyrisius @ 1444:57.2,69.0
[TAUREN,DRUID] turnin 81924 Wisdom of the Guardians | Tyrisius @ 1444:57.2,69.0
accept 81855 Feralas Mission I: Defeat Children of Cenarius | Field Captain Arunnel @ 1444:48.6,12.4
accept 81856 Feralas Mission II: Defeat Harpies | Field Captain Arunnel @ 1444:48.6,12.4
accept 81861 Feralas Mission VII: Recover Moonglow Dragonegg | Field Captain Arunnel @ 1444:48.6,12.4
accept 81863 Feralas Mission VIII: Recover Keeper's Notes | Field Captain Arunnel @ 1444:48.6,12.4
accept 81864 Feralas Mission IX: Recover Harpy Screed | Field Captain Arunnel @ 1444:48.6,12.4
accept 81872 Feralas Mission XVI: Rescue Mellias Earthtender | Field Captain Arunnel @ 1444:48.6,12.4
turnin 81872 Feralas Mission XVI: Rescue Mellias Earthtender | Field Captain Arunnel @ 1444:48.6,12.4
accept 81873 Feralas Mission XVII: Rescue Nerene Brooksinger | Field Captain Arunnel @ 1444:48.6,12.4
turnin 81873 Feralas Mission XVII: Rescue Nerene Brooksinger | Field Captain Arunnel @ 1444:48.6,12.4
accept 81874 Feralas Mission XVIII: Rescue Jamniss Treemender | Field Captain Arunnel @ 1444:48.6,12.4
turnin 81874 Feralas Mission XVIII: Rescue Jamniss Treemender | Field Captain Arunnel @ 1444:48.6,12.4
do 81861 Feralas Mission VII: Recover Moonglow Dragonegg | This quest is no longer available within the game. @ 1444:50.7,17.2
turnin 81861 Feralas Mission VII: Recover Moonglow Dragonegg | Field Captain Arunnel @ 1444:48.6,12.4
do 81855 Feralas Mission I: Defeat Children of Cenarius | This quest is no longer available within the game. @ 1444:45.4,19.2
do 81863 Feralas Mission VIII: Recover Keeper's Notes | This quest is no longer available within the game. @ 1444:45.0,20.0
turnin 81855 Feralas Mission I: Defeat Children of Cenarius | Field Captain Arunnel @ 1444:48.4,12.4
turnin 81863 Feralas Mission VIII: Recover Keeper's Notes | Field Captain Arunnel @ 1444:48.4,12.4
do 81856 Feralas Mission II: Defeat Harpies | This quest is no longer available within the game. @ 1444:39.8,12.2
do 3063 Vengeance on the Northspring | Talo Thornhoof wants you to kill 4 Northspring Harpies, 4 Northspring… @ 1444:39.1,13.1
do 81864 Feralas Mission IX: Recover Harpy Screed | This quest is no longer available within the game. @ 1444:38.6,15.7
turnin 81856 Feralas Mission II: Defeat Harpies | Field Captain Arunnel @ 1444:48.4,12.4
turnin 81864 Feralas Mission IX: Recover Harpy Screed | Field Captain Arunnel @ 1444:48.4,12.4
turnin 3063 Vengeance on the Northspring | Talo Thornhoof @ 1444:76.2,43.8
note Travel to Tanaris
turnin 3380 The Sunken Temple | Marvon Rivetseeker @ 1446:52.7,45.9
accept 3362 Thistleshrub Valley | Tran'rek @ 1446:51.6,26.8
accept 97540 Oasis | Tooga @ 1446:31.8,74.2
turnin 97540 Oasis | Tooga @ 1446:31.8,74.2
do 3362 Thistleshrub Valley | Tran'rek in Gadgetzan wants you to kill 8 Gnarled Thistleshrubs and 8… @ 1446:29.7,66.3
turnin 3362 Thistleshrub Valley | Tran'rek @ 1446:51.6,26.8
note Travel to Azshara
learnflight 44 Learn the flight point: Valormok, Azshara @ 1447:22.0,49.7
accept 3517 Stealing Knowledge | Jediga @ 1447:22.6,51.4
accept 5535 Spiritual Unrest | Loh'atu @ 1447:11.4,78.2
accept 5536 A Land Filled with Hatred | Loh'atu @ 1447:11.4,78.2
do 5535 Spiritual Unrest | Destroy 6 Highborne Apparitions and 6 Highborne Lichlings before… @ 1447:16.6,69.4
turnin 5535 Spiritual Unrest | Loh'atu @ 1447:11.4,78.2
do 5536 A Land Filled with Hatred | Kill 6 Haldarr Satyr, 2 Haldarr Tricksters, 2 Haldarr Felsworn and… @ 1447:19.8,62.2
turnin 5536 A Land Filled with Hatred | Loh'atu @ 1447:11.4,78.2
do 3517 Stealing Knowledge | Find the Tablet of Beth'Amara, the Tablet of Jin'yael, the Tablet of… @ 1447:38.1,53.8
turnin 3517 Stealing Knowledge | Jediga @ 1447:22.6,51.4
accept 3518 Delivery to Magatha | Jediga @ 1447:22.6,51.4
accept 3541 Delivery to Jes'rimon | Jediga @ 1447:22.6,51.4
accept 3561 Delivery to Archmage Xylem | Jediga @ 1447:22.6,51.4
turnin 3561 Delivery to Archmage Xylem | Archmage Xylem @ 1447:29.2,40.2
accept 3565 Xylem's Payment to Jediga | Archmage Xylem @ 1447:29.2,40.2
turnin 3565 Xylem's Payment to Jediga | Jediga @ 1447:22.6,51.4
note Travel to Thunder Bluff
turnin 1130 Melor Sends Word | Melor Stonehoof @ 1456:61.5,80.9
accept 3762 Assisting Arch Druid Runetotem | Innkeeper Pala @ 1456:45.8,64.7
turnin 3518 Delivery to Magatha | Magatha Grimtotem @ 1456:69.8,30.9
accept 3562 Magatha's Payment to Jediga | Magatha Grimtotem @ 1456:69.8,30.9
turnin 3762 Assisting Arch Druid Runetotem | Arch Druid Hamuul Runetotem @ 1456:78.6,28.6
note Travel to Un'Goro Crater
learnflight 79 Learn the flight point: Marshal's Refuge, Un'Goro Crater @ 1449:45.3,6.0
accept 3844 It's a Secret to Everybody | A Wrecked Raft @ 1449:63.0,68.6
turnin 3844 It's a Secret to Everybody | A Small Pack @ 1449:63.1,69.1
accept 4290 The Fare of Lar'korwi | Torwa Pathfinder @ 1449:71.6,76.0
do 4290 The Fare of Lar'korwi | Find the carcass of Lar'korwi's freshest kill and steal a Piece of… @ 1449:68.7,56.7
turnin 4290 The Fare of Lar'korwi | Torwa Pathfinder @ 1449:71.6,76.0
accept 4243 Chasing A-Me 01 | Karna Remtravel @ 1449:46.4,13.4
accept 4503 Shizzle's Flyer | Shizzle @ 1449:44.2,11.6
accept 4145 Larion and Muigin | Larion @ 1449:45.5,8.7
accept 3881 Expedition Salvation | Williden Marshal @ 1449:44.0,7.1
turnin 4243 Chasing A-Me 01 | A-Me 01 @ 1449:67.7,16.8
do 3881 Expedition Salvation | Bring a Crate of Foodstuffs and Research Equipment to Williden… @ 1449:68.5,36.5
do 4145 Larion and Muigin | Hunt 5 Bloodpetal Lashers, 5 Bloodpetal Threshers, 5 Bloodpetal… @ 1449:56.4,37.3
turnin 4145 Larion and Muigin | Larion @ 1449:45.5,8.7
accept 4147 Marvon's Workshop | Larion @ 1449:45.5,8.7
turnin 3881 Expedition Salvation | Williden Marshal @ 1449:44.0,7.1
do 4503 Shizzle's Flyer | Collect 8 Webbed Diemetradon Scales and 8 Webbed Pterrordax Scales… @ 1449:42.5,57.3
turnin 4503 Shizzle's Flyer | Shizzle @ 1449:44.2,11.6
note Travel to Azshara
turnin 3562 Magatha's Payment to Jediga | Jediga @ 1447:22.6,51.4
accept 91569 Blue Gold | Izvi Gildfizz @ 1447:22.4,51.8
accept 3601 Kim'jael Indeed! | Kim'jael @ 1447:53.5,21.8
do 3601 Kim'jael Indeed! | Search the Thalassian Base Camp for Kim'jael's Compass, Scope… @ 1447:58.5,29.1
turnin 3601 Kim'jael Indeed! | Kim'jael @ 1447:53.5,21.8
accept 5534 Kim'jael's "Missing" Equipment | Kim'jael @ 1447:53.5,21.8
do 91569 Blue Gold | Bring a Mana-Siphoning Wand to Izvi Gildfizz at Valormok. @ 1447:67.5,27.9
turnin 91569 Blue Gold | Izvi Gildfizz @ 1447:22.4,51.8
do 5534 Kim'jael's "Missing" Equipment | Find Some Rune that the naga have in their possession in the Ruins of… @ 1447:45.5,56.1
turnin 5534 Kim'jael's "Missing" Equipment | Kim'jael @ 1447:53.5,21.8
note Travel to Orgrimmar
turnin 3541 Delivery to Jes'rimon | Jes'rimon @ 1454:55.5,34.1
accept 3563 Jes'rimon's Payment to Jediga | Jes'rimon @ 1454:55.5,34.1
accept 3504 Betrayed | Belgrom Rockmaul @ 1454:75.2,34.2
accept 95283 The Missing Kor'kron | Eitrigg @ 1454:34.3,39.4
note Travel to Dustwallow Marsh
[MAGE] turnin 1947 Journey to the Marsh | Tabetha @ 1445:46.1,57.1
[MAGE] turnin 1953 Return to the Marsh | Tabetha @ 1445:46.1,57.1
turnin 2861 Tabetha's Task | Tabetha @ 1445:46.1,57.1
accept 1172 The Brood of Onyxia | Draz'Zilb @ 1445:37.1,33.1
turnin 95283 The Missing Kor'kron | Nazeer Bloodpike @ 1445:35.2,30.7
do 1172 The Brood of Onyxia | Draz'Zilb in Brackenwall Village wants you to destroy 5 Eggs of… @ 1445:48.4,76.0
turnin 1172 The Brood of Onyxia | Draz'Zilb @ 1445:37.1,33.1
note Travel to Azshara
turnin 3563 Jes'rimon's Payment to Jediga | Jediga @ 1447:22.6,51.4
turnin 3504 Betrayed | Ag'tor Bloodfist @ 1447:22.3,51.5
note Travel to Felwood
learnflight 48 Learn the flight point: Bloodvenom Post, Felwood @ 1448:34.4,53.9
accept 5155 Forces of Jaedenar | Greta Mosshoof @ 1448:51.2,82.1
accept 8460 Timbermaw Ally | Grazle @ 1448:50.9,85.0
do 8460 Timbermaw Ally | Grazle wants you to prove yourself by killing 6 Deadwood Warriors, 6… @ 1448:48.3,90.9
turnin 8460 Timbermaw Ally | Grazle @ 1448:50.9,85.0
accept 6162 A Husband's Last Battle | Dreka'Sur @ 1448:34.8,52.7
do 5155 Forces of Jaedenar | Enter Jaedenar and slay 4 Jaedenar Hounds, 4 Jaedenar Guardsmen, 6… @ 1448:37.7,61.2
turnin 5155 Forces of Jaedenar | Greta Mosshoof @ 1448:51.2,82.1
do 6162 A Husband's Last Battle | Kill Overlord Ror and return his claw to Dreka'Sur at Bloodvenom Post… @ 1448:48.2,94.3
turnin 6162 A Husband's Last Battle | Dreka'Sur @ 1448:34.8,52.7
level 50 | Run Maraudon (Desolace) with a group, or kill monsters in this zone, until level 50
[WARLOCK] accept 7601 What Niby Commands | Niby the Almighty @ 1448:41.4,44.9
[WARLOCK] turnin 7601 What Niby Commands | Impsy @ 1448:41.4,45.0
accept 5156 Verifying the Corruption | Taronn Redfeather @ 1448:50.9,81.6
do 5156 Verifying the Corruption | Seek out and destroy 2 Entropic Beasts and 2 Entropic Horrors while… @ 1448:43.5,40.4
turnin 5156 Verifying the Corruption | Taronn Redfeather @ 1448:50.9,81.6
[ROGUE] note Class quests: A Simple Request (level 50)
[ROGUE] accept 8233 A Simple Request | Ormok @ 1454:43.9,54.6
[ROGUE] turnin 8233 A Simple Request | Lord Jorach Ravenholdt @ 1416:86.0,78.9
[ROGUE] note Class quests: Sealed Azure Bag (level 50)
[ROGUE] accept 8234 Sealed Azure Bag | Lord Jorach Ravenholdt @ 1416:86.0,78.9
[ROGUE] do 8234 Sealed Azure Bag | Retrieve the Sealed Azure Bag from the Timbermaw Shaman in Azshara… @ 1447:44.8,22.5
[ROGUE] turnin 8234 Sealed Azure Bag | Archmage Xylem @ 1447:29.2,40.2
[ROGUE] accept 8235 Encoded Fragments | Archmage Xylem @ 1447:29.2,40.2
[ROGUE] do 8235 Encoded Fragments | Bring 10 Encoded Fragments to Archmage Xylem in Azshara. @ 1447:53.2,32.7
[ROGUE] turnin 8235 Encoded Fragments | Archmage Xylem @ 1447:29.2,40.2
[ROGUE] accept 8236 The Azure Key | Archmage Xylem @ 1447:29.2,40.2
[ROGUE] turnin 8236 The Azure Key | Lord Jorach Ravenholdt @ 1416:86.0,78.9
[ROGUE] note Class quests: Junkboxes Needed (level 50)
[ROGUE] accept 8249 Junkboxes Needed | Fahrad @ 1416:84.5,80.3
[ROGUE] do 8249 Junkboxes Needed | Finish the objectives @ 1459:51.3,7.0
[ROGUE] turnin 8249 Junkboxes Needed | Fahrad @ 1416:84.5,80.3
[MAGE] note Class quests: Magecraft (level 50)
[MAGE] accept 8250 Magecraft | Thurston Xane @ 1456:25.2,21.0
[MAGE] turnin 8250 Magecraft | Sanath Lim-yo @ 1447:28.1,50.1
[MAGE] accept 8251 Magic Dust | Archmage Xylem @ 1447:29.2,40.2
[MAGE] do 8251 Magic Dust | Bring 10 Glittering Dust to Archmage Xylem. @ 1447:58.6,28.5
[MAGE] turnin 8251 Magic Dust | Archmage Xylem @ 1447:29.2,40.2
[MAGE] accept 8252 The Siren's Coral | Archmage Xylem @ 1447:29.2,40.2
[MAGE] do 8252 The Siren's Coral | Collect 6 Enchanted Coral and return them to Archmage Xylem. @ 1447:44.4,53.9
[MAGE] turnin 8252 The Siren's Coral | Archmage Xylem @ 1447:29.2,40.2
[MAGE] accept 8253 Destroy Morphaz | Archmage Xylem @ 1447:29.2,40.2
[MAGE] turnin 8253 Destroy Morphaz | Archmage Xylem @ 1447:29.2,40.2
[PRIEST] note Class quests: Cenarion Aid (level 50)
[PRIEST] accept 8254 Cenarion Aid | Malakai Cross @ 1456:24.6,22.6
[PRIEST] turnin 8254 Cenarion Aid | Ogtinc @ 1447:42.4,42.6
[PRIEST] accept 8255 Of Coursers We Know | Ogtinc @ 1447:42.4,42.6
[PRIEST] do 8255 Of Coursers We Know | Acquire 4 Healthy Courser Glands and bring them to Ogtinc in Azshara… @ 1447:48.0,74.7
[PRIEST] turnin 8255 Of Coursers We Know | Ogtinc @ 1447:42.4,42.6
[PRIEST] accept 8256 The Ichor of Undeath | Ogtinc @ 1447:42.4,42.6
[PRIEST] do 8256 The Ichor of Undeath | Acquire an Ichor of Undeath for Ogtinc in Azshara. Ogtinc resides… @ 1447:17.3,68.5
[PRIEST] turnin 8256 The Ichor of Undeath | Ogtinc @ 1447:42.4,42.6
[PRIEST] accept 8257 Blood of Morphaz | Ogtinc @ 1447:42.4,42.6
[PRIEST] turnin 8257 Blood of Morphaz | Greta Mosshoof @ 1448:51.2,82.1
[SHAMAN] note Class quests: Elemental Mastery (level 50)
[SHAMAN] accept 8410 Elemental Mastery | Haromm @ 1435:48.2,57.9
[SHAMAN] do 8410 Elemental Mastery | Collect a sample of air, fire, earth and water for Bath'rah the… @ 1451:44.6,42.6
[SHAMAN] turnin 8410 Elemental Mastery | Bath'rah the Windwatcher @ 1416:80.5,66.9
[SHAMAN] accept 8412 Spirit Totem | Bath'rah the Windwatcher @ 1416:80.5,66.9
[SHAMAN] do 8412 Spirit Totem | Bring the pieces for the spirit totem to Bath'rah the Windwatcher. @ 1422:55.4,53.0
[SHAMAN] turnin 8412 Spirit Totem | Bath'rah the Windwatcher @ 1416:80.5,66.9
[SHAMAN] accept 8413 Da Voodoo | Bath'rah the Windwatcher @ 1416:80.5,66.9
[SHAMAN] turnin 8413 Da Voodoo | Bath'rah the Windwatcher @ 1416:80.5,66.9
[SHAMAN] note Class quests: Mastering the Elements (level 50)
[SHAMAN] accept 8411 Mastering the Elements | Bath'rah the Windwatcher @ 1416:80.5,66.9
[SHAMAN] do 8411 Mastering the Elements | Bring the elements earth, air, fire and water to Bath'rah the… @ 1416:24.6,54.9
[SHAMAN] turnin 8411 Mastering the Elements | Bath'rah the Windwatcher @ 1416:80.5,66.9
[WARRIOR] note Class quests: A Troubled Spirit (level 50)
[WARRIOR] accept 8417 A Troubled Spirit | Torm Ragetotem @ 1456:57.2,87.4
[WARRIOR] turnin 8417 A Troubled Spirit | Fallen Hero of the Horde @ 1435:34.3,66.1
[WARLOCK] note Class quests: An Imp's Request (level 50)
[WARLOCK] accept 8419 An Imp's Request | Kartosh @ 1435:48.6,55.6
[WARLOCK] do 8419 An Imp's Request | Bring a piece of felcloth to Impsy in Felwood. @ 1448:36.8,56.7
[WARLOCK] turnin 8419 An Imp's Request | Impsy @ 1448:41.4,45.0
[WARLOCK] accept 8421 The Wrong Stuff | Impsy @ 1448:41.4,45.0
[WARLOCK] do 8421 The Wrong Stuff | Bring 10 Rotting Wood and 4 Bloodvenom Essence to Impsy in Felwood. @ 1448:42.2,46.5
[WARLOCK] turnin 8421 The Wrong Stuff | Impsy @ 1448:41.4,45.0
[WARLOCK] accept 8422 Trolls of a Feather | Impsy @ 1448:41.4,45.0
[WARLOCK] turnin 8422 Trolls of a Feather | Impsy @ 1448:41.4,45.0
[WARLOCK] note Class quests: Hot and Itchy (level 50)
[WARLOCK] accept 8420 Hot and Itchy | Impsy @ 1448:41.4,45.0
[WARLOCK] do 8420 Hot and Itchy | Bring a piece of felcloth to Impsy in Felwood. @ 1448:36.8,56.7
[WARLOCK] turnin 8420 Hot and Itchy | Impsy @ 1448:41.4,45.0
[WARLOCK] accept 8421 The Wrong Stuff | Impsy @ 1448:41.4,45.0
[WARLOCK] do 8421 The Wrong Stuff | Bring 10 Rotting Wood and 4 Bloodvenom Essence to Impsy in Felwood. @ 1448:42.2,46.5
[WARLOCK] turnin 8421 The Wrong Stuff | Impsy @ 1448:41.4,45.0
[WARLOCK] accept 8422 Trolls of a Feather | Impsy @ 1448:41.4,45.0
[WARLOCK] turnin 8422 Trolls of a Feather | Impsy @ 1448:41.4,45.0
[WARRIOR] note Class quests: Warrior Kinship (level 50)
[WARRIOR] accept 8423 Warrior Kinship | Fallen Hero of the Horde @ 1435:34.3,66.1
[WARRIOR] do 8423 Warrior Kinship | Kill 7 Helboar in the Blasted Lands and return to the Fallen Hero of… @ 1419:52.0,53.2
[WARRIOR] turnin 8423 Warrior Kinship | Fallen Hero of the Horde @ 1435:34.3,66.1
[WARRIOR] accept 8424 War on the Shadowsworn | Fallen Hero of the Horde @ 1435:34.3,66.1
[WARRIOR] do 8424 War on the Shadowsworn | Slaughter the Shadowsworn in the Blasted Lands and return to the… @ 1419:65.2,34.0
[WARRIOR] turnin 8424 War on the Shadowsworn | Fallen Hero of the Horde @ 1435:34.3,66.1
[WARRIOR] accept 8425 Voodoo Feathers | Fallen Hero of the Horde @ 1435:34.3,66.1
[WARRIOR] turnin 8425 Voodoo Feathers | Fallen Hero of the Horde @ 1435:34.3,66.1
[DRUID] note Class quests: Torwa Pathfinder (level 50)
[DRUID] accept 9063 Torwa Pathfinder | Turak Runetotem @ 1456:76.5,27.2
[DRUID] turnin 9063 Torwa Pathfinder | Torwa Pathfinder @ 1449:71.6,76.0
[DRUID] accept 9052 Bloodpetal Poison | Torwa Pathfinder @ 1449:71.6,76.0
[DRUID] do 9052 Bloodpetal Poison | Collect 8 Bloodcap and 8 Gorishi Stings, and return to Torwa… @ 1449:48.1,75.1
[DRUID] turnin 9052 Bloodpetal Poison | Torwa Pathfinder @ 1449:71.6,76.0
[DRUID] accept 9051 Toxic Test | Torwa Pathfinder @ 1449:71.6,76.0
[DRUID] turnin 9051 Toxic Test | Torwa Pathfinder @ 1449:71.6,76.0
[DRUID] accept 9053 A Better Ingredient | Torwa Pathfinder @ 1449:71.6,76.0
[DRUID] turnin 9053 A Better Ingredient | Torwa Pathfinder @ 1449:71.6,76.0
[PALADIN] note Class quests: The Reliquary of Tyr (level 50)
[PALADIN] accept 99187 The Reliquary of Tyr | Knight of Mourning @ 1420:17.4,67.4
[PALADIN] turnin 99187 The Reliquary of Tyr | Knight of Mourning @ 1420:17.4,67.4
[WARLOCK] note Class quests: Flawless Fel Essence (level 50)
[WARLOCK] accept 7602 Flawless Fel Essence | Impsy @ 1448:41.4,45.0
[WARLOCK] do 7602 Flawless Fel Essence | Impsy in Felwood has asked that you bring him three Flawless Fel… @ 1448:38.6,50.9
[WARLOCK] turnin 7602 Flawless Fel Essence | Impsy @ 1448:41.4,45.0
[WARLOCK] accept 7603 Kroshius' Infernal Core | Impsy @ 1448:41.4,45.0
[WARLOCK] do 7603 Kroshius' Infernal Core | Search Shatter Scar Vale in Felwood for the remains of Kroshius. When… @ 1448:45.7,34.8
[WARLOCK] turnin 7603 Kroshius' Infernal Core | Niby the Almighty @ 1448:41.4,44.9
[HUNTER] note Class quests: The Hunter's Charm (level 50)
[HUNTER] accept 8151 The Hunter's Charm | Kary Thunderhorn @ 1456:58.5,88.3
[HUNTER] turnin 8151 The Hunter's Charm | Ogtinc @ 1447:42.4,42.6
[HUNTER] accept 8153 Courser Antlers | Ogtinc @ 1447:42.4,42.6
[HUNTER] do 8153 Courser Antlers | Bring a pair of Perfect Courser Antlers to Ogtinc in Azshara. Ogtinc… @ 1447:48.0,74.7
[HUNTER] turnin 8153 Courser Antlers | Ogtinc @ 1447:42.4,42.6
[HUNTER] accept 8231 Wavethrashing | Ogtinc @ 1447:42.4,42.6
[HUNTER] do 8231 Wavethrashing | Bring 6 Wavethrasher Scales to Ogtinc in Azshara. Ogtinc resides atop… @ 1447:69.2,73.0
[HUNTER] turnin 8231 Wavethrashing | Ogtinc @ 1447:42.4,42.6
[HUNTER] accept 8232 The Green Drake | Ogtinc @ 1447:42.4,42.6
[HUNTER] turnin 8232 The Green Drake | Ogtinc @ 1447:42.4,42.6
level 51 | Run The Temple of Atal'Hakkar (Swamp of Sorrows) with a group, or kill monsters in this zone, until level 51
accept 86577 A Sampling of Putrescence | Kelek Skykeeper @ 1448:51.1,81.8
accept 8462 Speak to Nafien | Grazle @ 1448:50.9,85.0
accept 86612 Stag Lord's Bauble | Statue of Malorne @ 1448:42.0,47.5
[WARLOCK] accept 7602 Flawless Fel Essence | Impsy @ 1448:41.4,45.0
turnin 86612 Stag Lord's Bauble | Winna Hazzard @ 1448:34.2,52.3
[WARLOCK] do 7602 Flawless Fel Essence | Impsy in Felwood has asked that you bring him three Flawless Fel… @ 1448:38.6,50.9
[WARLOCK] turnin 7602 Flawless Fel Essence | Impsy @ 1448:41.4,45.0
do 86577 A Sampling of Putrescence | Bring 8 Putrescent Bear Organs and 10 Putrescent Wolf Organs to Kelek… @ 1448:44.7,63.3
turnin 86577 A Sampling of Putrescence | Kelek Skykeeper @ 1448:51.1,81.8
turnin 8462 Speak to Nafien | Nafien @ 1448:64.8,8.1
accept 8461 Deadwood of the North | Nafien @ 1448:64.8,8.1
do 8461 Deadwood of the North | Nafien would like you to kill 6 Deadwood Den Watchers, 6 Deadwood… @ 1448:62.3,9.2
turnin 8461 Deadwood of the North | Nafien @ 1448:64.8,8.1
accept 8465 Speak to Salfa | Nafien @ 1448:64.8,8.1
note Travel to Un'Goro Crater
accept 974 Finding the Source | Krakle @ 1449:30.9,50.4
do 974 Finding the Source | Krakle in Un'Goro Crater wants you to find the hottest area of Fire… @ 1449:48.1,53.3
turnin 974 Finding the Source | Krakle @ 1449:30.9,50.4
accept 980 The New Springs | Krakle @ 1449:30.9,50.4
accept 4492 Lost! | Spraggle Frock @ 1449:43.6,8.5
accept 4501 Beware of Pterrordax | Beware of Pterrordax @ 1449:43.5,8.4
turnin 4492 Lost! | Ringo @ 1449:51.9,49.9
accept 4289 The Apes of Un'Goro | Torwa Pathfinder @ 1449:71.6,76.0
do 4501 Beware of Pterrordax | Kill 10 Pterrordax and 15 Frenzied Pterrordax, then speak to Spraggle… @ 1449:35.2,45.5
turnin 4501 Beware of Pterrordax | Spraggle Frock @ 1449:43.6,8.5
do 4289 The Apes of Un'Goro | Bring 2 Un'Goro Gorilla Pelts, 2 Un'Goro Stomper Pelts, and 2 Un'Goro… @ 1449:67.0,15.3
turnin 4289 The Apes of Un'Goro | Torwa Pathfinder @ 1449:71.6,76.0
accept 4301 The Mighty U'cha | Torwa Pathfinder @ 1449:71.6,76.0
do 4301 The Mighty U'cha | Bring U'cha's Pelt to Torwa Pathfinder at the entrance of Un'Goro… @ 1449:68.1,12.6
turnin 4301 The Mighty U'cha | Torwa Pathfinder @ 1449:71.6,76.0
note Travel to Winterspring
learnflight 53 Learn the flight point: Everlook, Winterspring @ 1452:60.5,36.3
turnin 8465 Speak to Salfa | Salfa @ 1452:27.7,34.5
turnin 980 The New Springs | Donova Snowden @ 1452:31.3,45.2
level 52 | Run The Temple of Atal'Hakkar (Swamp of Sorrows) with a group, or kill monsters in this zone, until level 52
accept 6603 Trouble in Winterspring! | Meggi Peppinrocker @ 1452:60.7,38.2
accept 3783 Are We There, Yeti? | Umi Rumplesnicker @ 1452:60.9,37.6
do 3783 Are We There, Yeti? | Collect 10 Thick Yeti Furs for Umi Rumplesnicker in Everlook. @ 1452:54.4,36.3
turnin 3783 Are We There, Yeti? | Umi Rumplesnicker @ 1452:60.9,37.6
turnin 6603 Trouble in Winterspring! | Donova Snowden @ 1452:31.3,45.2
accept 5082 Threat of the Winterfall | Donova Snowden @ 1452:31.3,45.2
do 5082 Threat of the Winterfall | Donova Snowden in Winterspring wants you to kill 8 Winterfall… @ 1452:39.8,42.7
turnin 5082 Threat of the Winterfall | Donova Snowden @ 1452:31.3,45.2
note Take the zeppelin from Orgrimmar to Tirisfal Glades or Grom'gol (Stranglethorn Vale), then head for Eastern Plaguelands
learnflight 68 Learn the flight point: Light's Hope Chapel, Eastern Plaguelands @ 1423:70.4,47.6
accept 5503 Argent Dawn Commission | Duke Nicholas Zverenhoff @ 1423:71.6,50.1
turnin 5503 Argent Dawn Commission | Duke Nicholas Zverenhoff @ 1423:71.6,50.1
accept 6021 Zaeldarr the Outcast | Caretaker Alen @ 1423:69.9,53.7
accept 6164 Augustus' Receipt Book | Augustus the Touched @ 1423:11.4,26.4
do 6164 Augustus' Receipt Book | Bring Augustus' Receipt Book to Augustus the Touched in Terrordale. @ 1423:14.0,24.2
turnin 6164 Augustus' Receipt Book | Augustus the Touched @ 1423:11.4,26.4
accept 5542 Demon Dogs | Tirion Fordring @ 1423:5.2,35.6
accept 5543 Blood Tinged Skies | Tirion Fordring @ 1423:5.2,35.6
accept 5544 Carrion Grubbage | Tirion Fordring @ 1423:5.2,35.6
do 5543 Blood Tinged Skies | Slay 30 Plaguebats and return to Tirion Fordring. @ 1423:30.0,64.2
do 6021 Zaeldarr the Outcast | Bring Zaeldarr's Head to Caretaker Alen at Light's Hope Chapel. @ 1423:23.1,72.6
turnin 5543 Blood Tinged Skies | Tirion Fordring @ 1423:5.2,35.6
turnin 6021 Zaeldarr the Outcast | Caretaker Alen @ 1423:69.9,53.7
do 5542 Demon Dogs | Slay 20 Plaguehound Runts, 5 Plaguehounds and 5 Frenzied… @ 1423:47.6,44.7
do 5544 Carrion Grubbage | Seek out the Carrion Grubs and Devourers of the region. Slay them and… @ 1423:44.1,49.2
turnin 5542 Demon Dogs | Tirion Fordring @ 1423:5.2,35.6
turnin 5544 Carrion Grubbage | Tirion Fordring @ 1423:5.2,35.6
note Travel to Western Plaguelands
accept 4984 The Wildlife Suffers Too | Mulgris Deepriver @ 1422:53.7,64.7
accept 5142 Little Pamela | Marlene Redpath @ 1422:49.2,78.6
accept 5021 Better Late Than Never | Janice Felstone @ 1422:38.4,54.0
turnin 5021 Better Late Than Never | Janice's Parcel @ 1422:38.7,55.2
accept 5023 Better Late Than Never | Janice's Parcel @ 1422:38.7,55.2
accept 5058 Mrs. Dalson's Diary | Mrs. Dalson's Diary @ 1422:47.8,50.7
turnin 5058 Mrs. Dalson's Diary | Mrs. Dalson's Diary @ 1422:47.8,50.7
do 4984 The Wildlife Suffers Too | Destroy 8 Diseased Wolves, and then return to Mulgris Deepriver at… @ 1422:46.5,44.9
accept 6004 Unfinished Business | Kirsta Deepshadow @ 1422:51.9,28.1
do 6004 Unfinished Business | Kill 2 Scarlet Medics, 2 Scarlet Hunters, 2 Scarlet Magi and 2… @ 1422:50.2,42.2
turnin 6004 Unfinished Business | Kirsta Deepshadow @ 1422:51.9,28.1
turnin 4984 The Wildlife Suffers Too | Mulgris Deepriver @ 1422:53.7,64.7
accept 4985 The Wildlife Suffers Too | Mulgris Deepriver @ 1422:53.7,64.7
do 4985 The Wildlife Suffers Too | Destroy 8 Diseased Grizzlies, and then return to Mulgris Deepriver at… @ 1422:60.5,52.0
turnin 4985 The Wildlife Suffers Too | Mulgris Deepriver @ 1422:53.7,64.7
note Travel to Undercity
turnin 5023 Better Late Than Never | Royal Overseer Bauhaus @ 1458:69.8,43.2
accept 5049 The Jeremiah Blues | Royal Overseer Bauhaus @ 1458:69.8,43.2
turnin 5049 The Jeremiah Blues | Jeremiah Payson @ 1458:67.6,44.2
accept 5050 Good Luck Charm | Jeremiah Payson @ 1458:67.6,44.2
accept 4133 Vivian Lagrave | Apothecary Zinge @ 1458:50.1,68.0
[ROGUE] accept 8233 A Simple Request | Ormok @ 1458:85.2,71.6
[WARRIOR] accept 8417 A Troubled Spirit | Torm Ragetotem @ 1458:46.9,15.2
level 53 | Run Blackrock Depths (Searing Gorge) with a group, or kill monsters in this zone, until level 53
level 54 | Run Blackrock Depths (Searing Gorge) with a group, or kill monsters in this zone, until level 54
accept 5961 The Champion of the Banshee Queen | Lady Sylvanas Windrunner @ 1458:58.0,91.8
note Travel to Eastern Plaguelands
turnin 5142 Little Pamela | Pamela Redpath @ 1423:31.1,78.0
turnin 5961 The Champion of the Banshee Queen | Nathanos Blightcaller @ 1423:22.2,63.5
accept 6042 Un-Life's Little Annoyances | Nathanos Blightcaller @ 1423:22.2,63.5
do 6042 Un-Life's Little Annoyances | Slay 20 Noxious Plaguebats and 10 Monstrous Plaguebats. Return to… @ 1423:48.2,42.1
turnin 6042 Un-Life's Little Annoyances | Nathanos Blightcaller @ 1423:22.2,63.5
note Take the zeppelin from Tirisfal Glades or Grom'gol (Stranglethorn Vale) to Orgrimmar, then head for Mount Hyjal
learnflight 559 Learn the flight point: Summit of Eternity, Mount Hyjal @ 2482:68.6,44.1
learnflight 3242 Learn the flight point: Tainted Foothills, Mount Hyjal @ 2482:55.1,82.5
accept 90865 Eyes of the Watchers | Eluneth @ 2482:18.4,61.8
accept 92609 Feathers in Flight | Zet'gan @ 2482:14.0,54.8
accept 95026 Blight No More | Zet'gan @ 2482:14.0,54.8
do 95026 Blight No More | Eliminate 3 Forgotten Soldiers and 12 Fleshflay Raveners. @ 2482:22.7,53.8
do 90865 Eyes of the Watchers | Retrieve 8 Watcher's Eyes for Eluneth. @ 2482:23.9,52.5
accept 93615 Kits and Cats | Shalla'kal @ 2482:31.4,50.0
turnin 93615 Kits and Cats | Shalla'kal @ 2482:31.4,50.0
turnin 90865 Eyes of the Watchers | Eluneth @ 2482:18.8,61.8
turnin 95026 Blight No More | Zet'gan @ 2482:14.0,54.8
accept 93952 Balance Through Strength | Brerufa @ 2482:20.8,71.4
do 93952 Balance Through Strength | Defeat 9 Deadwood Den Guardians and return to Brerufa. @ 2482:24.0,66.8
turnin 93952 Balance Through Strength | Brerufa @ 2482:20.8,71.4
do 92609 Feathers in Flight | Gather 9 Hyjal Owl Feathers for Zet'gan. @ 2482:27.2,76.8
turnin 92609 Feathers in Flight | Zet'gan @ 2482:14.0,54.8
note Travel to Orgrimmar
accept 1018 The New Frontier | Warcaller Gorlach @ 1454:37.6,75.4
[MAGE] accept 8250 Magecraft | Thurston Xane @ 1454:38.8,85.7
[PRIEST] accept 8254 Cenarion Aid | Malakai Cross @ 1454:36.0,87.7
accept 8276 Taking Back Silithus | Cenarion Emissary Blackhoof @ 1454:47.6,65.8
accept 4494 March of the Silithid | Zilzibin Drumlore @ 1454:56.3,46.7
[HUNTER] accept 8151 The Hunter's Charm | Kary Thunderhorn @ 1454:67.2,20.2
note Travel to Silithus
learnflight 72 Learn the flight point: Cenarion Hold, Silithus @ 1451:48.8,36.7
turnin 8276 Taking Back Silithus | Windcaller Proudhorn @ 1451:51.1,38.3
accept 8277 Deadly Desert Venom | Beetix Ficklespragg @ 1451:51.6,38.6
accept 8284 The Twilight Mystery | Geologist Larksbane @ 1451:49.7,37.5
do 8277 Deadly Desert Venom | Beetix Ficklespragg at Cenarion Hold in Silithus wants you to gather… @ 1451:58.5,27.7
turnin 8277 Deadly Desert Venom | Beetix Ficklespragg @ 1451:51.6,38.6
accept 8278 Noggle's Last Hope | Beetix Ficklespragg @ 1451:51.6,38.6
do 8278 Noggle's Last Hope | Beetix Ficklespragg at Cenarion Hold in Silithus wants you to gather… @ 1451:39.5,68.6
turnin 8278 Noggle's Last Hope | Beetix Ficklespragg @ 1451:51.6,38.6
accept 8282 Noggle's Lost Satchel | Noggle Ficklespragg @ 1451:51.6,38.5
do 8284 The Twilight Mystery | Geologist Larksbane at Cenarion Hold in Silithus wants you to collect… @ 1451:24.0,13.7
turnin 8284 The Twilight Mystery | Geologist Larksbane @ 1451:49.7,37.5
do 8282 Noggle's Lost Satchel | Retrieve Noggle's Satchel from the mountains in the south of Silithus… @ 1451:44.6,91.4
turnin 8282 Noggle's Lost Satchel | Noggle Ficklespragg @ 1451:51.6,38.5
note Travel to Thunder Bluff
turnin 1018 The New Frontier | Arch Druid Hamuul Runetotem @ 1456:78.6,28.6
accept 1123 Rabine Saturna | Arch Druid Hamuul Runetotem @ 1456:78.6,28.6
[DRUID] accept 9063 Torwa Pathfinder | Turak Runetotem @ 1456:77.1,27.0
level 55 | Run Blackrock Depths (Searing Gorge) with a group, or kill monsters in this zone, until level 55
level 56 | Run Lower Blackrock Spire or Dire Maul with a group, or kill monsters in this zone, until level 56
note Travel to Orgrimmar
accept 6961 Great-father Winter is Here! | Kaymard Copperpinch @ 1454:53.3,66.5
accept 79495 Metzen the Reindeer | Kaymard Copperpinch @ 1454:53.2,66.4
turnin 79495 Metzen the Reindeer | Kaymard Copperpinch @ 1454:53.2,66.4
accept 8794 The Horde Needs Your Help! | Senior Sergeant Kai'jin @ 1454:51.6,66.4
accept 6964 The Reason for the Season | Furmund @ 1454:50.9,65.3
turnin 6961 Great-father Winter is Here! | Great-father Winter @ 1454:52.5,69.2
accept 8873 The Lunar Festival | Lunar Festival Herald @ 1454:51.0,70.5
accept 8874 The Lunar Festival | Lunar Festival Herald @ 1454:51.0,70.5
accept 8875 The Lunar Festival | Lunar Festival Herald @ 1454:51.0,70.5
turnin 8794 The Horde Needs Your Help! | Warlord Gorchuk @ 1454:34.9,74.9
turnin 6964 The Reason for the Season | Sagorne Creststrider @ 1454:38.7,35.9
accept 7061 The Feast of Winter Veil | Sagorne Creststrider @ 1454:38.7,35.9
accept 8677 Darkhorn the Elder | Elder Darkhorn @ 1454:41.1,33.8
turnin 8677 Darkhorn the Elder | Elder Darkhorn @ 1454:41.1,33.8
turnin 8873 The Lunar Festival | Lunar Festival Harbinger @ 1454:41.7,32.0
turnin 8874 The Lunar Festival | Lunar Festival Harbinger @ 1454:41.7,32.0
turnin 8875 The Lunar Festival | Lunar Festival Harbinger @ 1454:41.7,32.0
[WARRIOR] note Class quests: Beach Bot (level 55)
[WARRIOR] accept 84135 Beach Bot | Half-Buried Mech @ 1446:59.2,91.5
[WARRIOR] turnin 84135 Beach Bot | Access Hatch @ 1446:59.3,91.5
note Travel to The Barrens
[WARLOCK] turnin 3631 Summon Felsteed | Strahad Farsan @ 1413:62.6,35.5
accept 8680 Windtotem the Elder | Elder Windtotem @ 1413:62.7,36.7
turnin 8680 Windtotem the Elder | Elder Windtotem @ 1413:62.7,36.7
turnin 4147 Marvon's Workshop | Liv Rizzlefix @ 1413:62.5,38.7
accept 96339 Legacy Reward: Replica Ironforge Air Rifle | Innkeeper Wiley @ 1413:62.0,39.4
turnin 96339 Legacy Reward: Replica Ironforge Air Rifle | Innkeeper Wiley @ 1413:62.0,39.4
accept 96383 Legacy Reward: Spectral Bear Cub | Innkeeper Wiley @ 1413:62.0,39.4
turnin 96383 Legacy Reward: Spectral Bear Cub | Innkeeper Wiley @ 1413:62.0,39.4
accept 8717 Moonwarden the Elder | Elder Moonwarden @ 1413:51.4,30.7
turnin 8717 Moonwarden the Elder | Elder Moonwarden @ 1413:51.4,30.7
accept 8686 High Mountain the Elder | Elder High Mountain @ 1413:45.1,57.9
turnin 8686 High Mountain the Elder | Elder High Mountain @ 1413:45.1,57.9
[DUNGEON1477] note Dungeon: The Temple of Atal'Hakkar, levels 50 to 60. Not for you? Skip this dungeon in the ... menu.
[DUNGEON1477] accept 4146 Zapper Fuel | Liv Rizzlefix @ 1413:62.5,38.7
[DUNGEON1477] accept 1446 Jammal'an the Prophet | Atal'ai Exile @ 1425:33.8,75.2
[DUNGEON1477] group 109 1477 Find a group for The Temple of Atal'Hakkar @ 1435:70.0,54.0
[DUNGEON1477] dungeon 109 1477 Run The Temple of Atal'Hakkar: its quests are done inside @ 1435:70.0,54.0
[DUNGEON1477] turnin 1446 Jammal'an the Prophet | Atal'ai Exile @ 1425:33.8,75.2
[DUNGEON1477] turnin 4146 Zapper Fuel | Larion @ 1449:45.5,8.7
note Travel to Silithus
accept 8285 The Deserter | Geologist Larksbane @ 1451:49.7,37.5
accept 8719 Bladesing the Elder | Elder Bladesing @ 1451:49.0,37.7
turnin 8719 Bladesing the Elder | Elder Bladesing @ 1451:49.0,37.7
accept 9416 Report to General Kirika | Scout Bloodfist @ 1451:49.0,36.7
turnin 9416 Report to General Kirika | General Kirika @ 1451:50.8,69.5
accept 9422 Scouring the Desert | General Kirika @ 1451:50.8,69.5
do 9422 Scouring the Desert | Find and deliver Silithyst to the Silithyst Extractor then speak with… @ 1451:50.9,69.3
turnin 9422 Scouring the Desert | General Kirika @ 1451:50.8,69.5
turnin 8285 The Deserter | Hermit Ortell @ 1451:67.2,69.8
accept 8279 The Twilight Lexicon | Hermit Ortell @ 1451:67.2,69.8
accept 8654 Primestone the Elder | Elder Primestone @ 1451:21.1,10.5
turnin 8654 Primestone the Elder | Elder Primestone @ 1451:21.1,10.5
do 8279 The Twilight Lexicon | Bring the three chapters of the Twilight Lexicon to Hermit Ortell in… @ 1451:40.9,42.2
turnin 8279 The Twilight Lexicon | Hermit Ortell @ 1451:67.2,69.8
accept 8287 A Terrible Purpose | Hermit Ortell @ 1451:67.2,69.8
turnin 8287 A Terrible Purpose | Commander Mar'alith @ 1451:49.2,34.2
note Travel to Winterspring
accept 977 Are We There, Yeti? | Umi Rumplesnicker @ 1452:60.9,37.6
accept 8672 Stonespire the Elder | Elder Stonespire @ 1452:61.5,37.8
turnin 8672 Stonespire the Elder | Elder Stonespire @ 1452:61.5,37.8
accept 6606 A Little Luck | Harlo Wigglesworth @ 1452:61.1,38.4
turnin 6606 A Little Luck | Witch Doctor Mau'ari @ 1452:61.9,38.3
accept 8726 Brightspear the Elder | Elder Brightspear @ 1452:55.6,43.6
turnin 8726 Brightspear the Elder | Elder Brightspear @ 1452:55.6,43.6
accept 8464 Winterfall Activity | Salfa @ 1452:27.7,34.5
do 8464 Winterfall Activity | Salfa wants you to kill 8 Winterfall Shaman, 8 Winterfall Den… @ 1452:66.8,37.0
do 977 Are We There, Yeti? | Collect 2 Pristine Yeti Horns for Umi Rumplesnicker in Everlook. @ 1452:70.3,40.6
turnin 977 Are We There, Yeti? | Umi Rumplesnicker @ 1452:60.9,37.6
accept 5163 Are We There, Yeti? | Umi Rumplesnicker @ 1452:60.9,37.6
do 5163 Are We There, Yeti? | Take Umi's Mechanical Yeti and scare her friends with it: @ 1452:61.5,38.6
turnin 5163 Are We There, Yeti? | Umi Rumplesnicker @ 1452:60.9,37.6
turnin 8464 Winterfall Activity | Salfa @ 1452:27.7,34.5
note Travel to Tanaris
turnin 4494 March of the Silithid | Alchemist Pestlezugg @ 1446:50.9,27.0
accept 8684 Dreamseer the Elder | Elder Dreamseer @ 1446:51.6,27.0
turnin 8684 Dreamseer the Elder | Elder Dreamseer @ 1446:51.6,27.0
accept 8671 Ragetotem the Elder | Elder Ragetotem @ 1446:36.0,80.1
turnin 8671 Ragetotem the Elder | Elder Ragetotem @ 1446:36.0,80.1
[WARRIOR] accept 84135 Beach Bot | Half-Buried Mech @ 1446:59.2,91.5
[WARRIOR] turnin 84135 Beach Bot | Access Hatch @ 1446:59.3,91.5
note Travel to Thunder Bluff
turnin 7061 The Feast of Winter Veil | Cairne Bloodhoof @ 1456:60.3,51.7
accept 8678 Proudhorn the Elder | Elder Proudhorn @ 1456:73.0,23.4
turnin 8678 Proudhorn the Elder | Elder Proudhorn @ 1456:73.0,23.4
accept 9368 The Festival of Fire | Festival Talespinner @ 1456:21.6,27.2
do 9368 The Festival of Fire | Touch the bonfires within Orgrimmar, Thunder Bluff, and the… @ 1456:21.0,26.8
turnin 9368 The Festival of Fire | Festival Talespinner @ 1456:21.6,27.2
note Take the zeppelin from Orgrimmar to Tirisfal Glades or Grom'gol (Stranglethorn Vale), then head for Eastern Plaguelands
accept 5281 The Restless Souls | Caretaker Alen @ 1423:69.9,53.7
accept 8650 Snowcrown the Elder | Elder Snowcrown @ 1423:71.7,50.7
turnin 8650 Snowcrown the Elder | Elder Snowcrown @ 1423:71.7,50.7
accept 84398 A Study of the Light | Oran Snakewrithe @ 1423:71.9,48.3
do 84398 A Study of the Light | Finish the objectives @ 1423:71.9,48.3
accept 9665 Bolstering Our Defenses | Emmisary Gormok @ 1423:70.4,47.9
accept 84400 The Knight and the Lady | Oran Snakewrithe @ 1423:47.3,42.2
do 84400 The Knight and the Lady | Finish the objectives @ 1423:47.3,42.2
do 9665 Bolstering Our Defenses | Capture Crown Guard Tower, Eastwall Tower, Northpass Tower and… @ 1423:59.0,39.4
turnin 9665 Bolstering Our Defenses | Emmisary Gormok @ 1423:70.4,47.9
accept 8688 Windrun the Elder | Elder Windrun @ 1423:34.1,64.1
turnin 8688 Windrun the Elder | Elder Windrun @ 1423:34.1,64.1
accept 6133 The Ranger Lord's Behest | Nathanos Blightcaller @ 1423:22.2,63.5
accept 6144 The Call to Command | Nathanos Blightcaller @ 1423:22.2,63.5
accept 6024 Hameya's Plea | Torn Scroll @ 1423:22.9,73.0
turnin 5281 The Restless Souls | Egan @ 1423:11.4,26.6
accept 84401 Scourge: Undead Menace or Misunderstood? | Oran Snakewrithe @ 1423:26.4,15.1
do 84401 Scourge: Undead Menace or Misunderstood? | Finish the objectives @ 1423:26.4,15.1
do 6133 The Ranger Lord's Behest | Travel to the northern borders of the Eastern Plaguelands and recover… @ 1423:45.7,13.2
do 6024 Hameya's Plea | Kill Infiltrator Hameya. Use his key on the Mound of Dirt behind the… @ 1423:62.0,11.1
turnin 6133 The Ranger Lord's Behest | Nathanos Blightcaller @ 1423:22.2,63.5
turnin 6024 Hameya's Plea | Mound of Dirt @ 1423:23.6,73.8
note Travel to Undercity
turnin 84398 A Study of the Light | Oran Snakewrithe @ 1458:73.1,32.9
turnin 84400 The Knight and the Lady | Oran Snakewrithe @ 1458:73.1,32.9
turnin 84401 Scourge: Undead Menace or Misunderstood? | Oran Snakewrithe @ 1458:73.1,32.9
accept 8867 Lunar Fireworks | Lunar Festival Harbinger @ 1458:65.6,36.0
do 8867 Lunar Fireworks | Launch 8 Lunar Fireworks and 2 Cluster Fireworks and return to a… @ 1458:66.0,36.9
turnin 8867 Lunar Fireworks | Lunar Festival Harbinger @ 1458:65.6,36.0
accept 8648 Darkcore the Elder | Elder Darkcore @ 1458:66.6,38.2
turnin 8648 Darkcore the Elder | Elder Darkcore @ 1458:66.6,38.2
accept 4769 Vivian Lagrave and the Darkstone Tablet | Apothecary Zinge @ 1458:50.1,68.0
turnin 6144 The Call to Command | Varimathras @ 1458:56.2,92.2
note Travel to Western Plaguelands
turnin 5050 Good Luck Charm | Janice Felstone @ 1422:38.4,54.0
accept 84395 Undead Potatoes | Oran Snakewrithe @ 1422:38.2,54.6
do 84395 Undead Potatoes | Finish the objectives @ 1422:38.2,54.6
accept 8722 Meadowrun the Elder | Elder Meadowrun @ 1422:66.0,47.8
turnin 8722 Meadowrun the Elder | Elder Meadowrun @ 1422:66.0,47.8
accept 6023 Unfinished Business | Kirsta Deepshadow @ 1422:51.9,28.1
do 6023 Unfinished Business | Kill Huntsman Radley and Cavalier Durgen before returning to Kirsta… @ 1422:57.8,36.1
turnin 6023 Unfinished Business | Kirsta Deepshadow @ 1422:51.9,28.1
accept 84402 Necromancy 101 | Oran Snakewrithe @ 1422:69.4,72.8
do 84402 Necromancy 101 | Finish the objectives @ 1422:69.4,72.8
accept 8714 Moonstrike the Elder | Elder Moonstrike @ 1422:69.2,73.5
turnin 8714 Moonstrike the Elder | Elder Moonstrike @ 1422:69.2,73.5
note Travel to Badlands
turnin 4133 Vivian Lagrave | Shadowmage Vivian Lagrave @ 1418:2.9,47.8
turnin 4769 Vivian Lagrave and the Darkstone Tablet | Shadowmage Vivian Lagrave @ 1418:2.9,47.8
accept 4122 Grark Lorkrub | Lexlort @ 1418:5.9,47.6
accept 98325 Blood and Thunder | Warlord Goretooth @ 1418:5.8,47.5
turnin 98325 Blood and Thunder | Warlord Goretooth @ 1418:5.8,47.5
note Travel to Burning Steppes
learnflight 70 Learn the flight point: Flame Crest, Burning Steppes @ 1428:65.6,24.2
turnin 4122 Grark Lorkrub | Grark Lorkrub @ 1428:40.2,34.2
accept 84396 Magma or Lava? | Oran Snakewrithe @ 1428:26.4,24.4
do 84396 Magma or Lava? | Finish the objectives @ 1428:26.4,24.4
accept 8683 Dawnstrider the Elder | Elder Dawnstrider @ 1428:64.5,23.9
turnin 8683 Dawnstrider the Elder | Elder Dawnstrider @ 1428:64.5,23.9
accept 8636 Rumblerock the Elder | Elder Rumblerock @ 1428:83.1,47.4
turnin 8636 Rumblerock the Elder | Elder Rumblerock @ 1428:83.1,47.4
note Travel to Undercity
turnin 84395 Undead Potatoes | Oran Snakewrithe @ 1458:73.1,32.9
turnin 84402 Necromancy 101 | Oran Snakewrithe @ 1458:73.1,32.9
turnin 84396 Magma or Lava? | Oran Snakewrithe @ 1458:73.1,32.9
note Travel to Searing Gorge
accept 7722 What the Flux? | Master Smith Burninate @ 1427:38.8,28.5
do 7722 What the Flux? | Somewhere in the Slag Pit of the Cauldron you will find the Secret… @ 1427:40.5,35.7
turnin 7722 What the Flux? | Master Smith Burninate @ 1427:38.8,28.5
accept 8651 Ironband the Elder | Elder Ironband @ 1427:21.5,79.0
turnin 8651 Ironband the Elder | Elder Ironband @ 1427:21.5,79.0
note Travel to Stranglethorn Vale
accept 8674 Winterhoof the Elder | Elder Winterhoof @ 1434:26.5,76.5
turnin 8674 Winterhoof the Elder | Elder Winterhoof @ 1434:26.5,76.5
accept 83934 Show Me the Money! | Pix Xizzix @ 1434:28.4,75.8
turnin 83934 Show Me the Money! | Pix Xizzix @ 1434:28.4,75.8
accept 8716 Starglade the Elder | Elder Starglade @ 1434:53.1,18.4
turnin 8716 Starglade the Elder | Elder Starglade @ 1434:53.1,18.4
level 58 | Run Lower Blackrock Spire or Dire Maul with a group, or kill monsters in this zone, until level 58
note Take the zeppelin from Tirisfal Glades or Grom'gol (Stranglethorn Vale) to Orgrimmar, then head for Orgrimmar
accept 8883 Valadar Starsong | Lunar Festival Harbinger @ 1454:41.7,32.0
accept 84155 An Earnest Proposition | Mokvar @ 1454:35.2,37.4
turnin 84155 An Earnest Proposition | Mokvar @ 1454:35.2,37.4
accept 84156 An Earnest Proposition | Mokvar @ 1454:35.2,37.4
turnin 84156 An Earnest Proposition | Mokvar @ 1454:35.2,37.4
accept 84157 An Earnest Proposition | Mokvar @ 1454:35.2,37.4
turnin 84157 An Earnest Proposition | Mokvar @ 1454:35.2,37.4
accept 84158 An Earnest Proposition | Mokvar @ 1454:35.2,37.4
turnin 84158 An Earnest Proposition | Mokvar @ 1454:35.2,37.4
accept 84159 An Earnest Proposition | Mokvar @ 1454:35.2,37.4
turnin 84159 An Earnest Proposition | Mokvar @ 1454:35.2,37.4
accept 84160 An Earnest Proposition | Mokvar @ 1454:35.2,37.4
turnin 84160 An Earnest Proposition | Mokvar @ 1454:35.2,37.4
accept 84161 An Earnest Proposition | Mokvar @ 1454:35.2,37.4
turnin 84161 An Earnest Proposition | Mokvar @ 1454:35.2,37.4
accept 84162 An Earnest Proposition | Mokvar @ 1454:35.2,37.4
turnin 84162 An Earnest Proposition | Mokvar @ 1454:35.2,37.4
[WARRIOR] note Class quests: Poacher's Den (level 58)
[WARRIOR] accept 84211 Poacher's Den | Red Bag @ 1428:53.0,24.4
[WARRIOR] do 84211 Poacher's Den | Recover the rest of the materials and return to Nami in Everlook. @ 1428:50.8,30.2
[WARRIOR] turnin 84211 Poacher's Den | Nami @ 1452:61.2,37.0
[DRUID] note Class quests: An Earnest Proposition (level 58)
[DRUID] accept 8913 An Earnest Proposition | Mokvar @ 1454:35.0,38.3
[DRUID] do 8913 An Earnest Proposition | Acquire 15 Silithus Venom Samples and 20 gold and bring them along… @ 1451:44.9,56.4
[DRUID] turnin 8913 An Earnest Proposition | Mokvar @ 1454:35.0,38.3
[HUNTER] note Class quests: An Earnest Proposition (level 58)
[HUNTER] accept 8914 An Earnest Proposition | Mokvar @ 1454:35.0,38.3
[HUNTER] do 8914 An Earnest Proposition | Acquire 15 Silithus Venom Samples and 20 gold and bring them along… @ 1451:44.9,56.4
[HUNTER] turnin 8914 An Earnest Proposition | Mokvar @ 1454:35.0,38.3
[MAGE] note Class quests: An Earnest Proposition (level 58)
[MAGE] accept 8915 An Earnest Proposition | Mokvar @ 1454:35.0,38.3
[MAGE] do 8915 An Earnest Proposition | Acquire 15 Silithus Venom Samples and 20 gold and bring them along… @ 1451:44.9,56.4
[MAGE] turnin 8915 An Earnest Proposition | Mokvar @ 1454:35.0,38.3
[PRIEST] note Class quests: An Earnest Proposition (level 58)
[PRIEST] accept 8916 An Earnest Proposition | Mokvar @ 1454:35.0,38.3
[PRIEST] do 8916 An Earnest Proposition | Acquire 15 Silithus Venom Samples and 20 gold and bring them along… @ 1451:44.9,56.4
[PRIEST] turnin 8916 An Earnest Proposition | Mokvar @ 1454:35.0,38.3
[ROGUE] note Class quests: An Earnest Proposition (level 58)
[ROGUE] accept 8917 An Earnest Proposition | Mokvar @ 1454:35.0,38.3
[ROGUE] do 8917 An Earnest Proposition | Acquire 15 Silithus Venom Samples and 20 gold and bring them along… @ 1451:44.9,56.4
[ROGUE] turnin 8917 An Earnest Proposition | Mokvar @ 1454:35.0,38.3
[SHAMAN] note Class quests: An Earnest Proposition (level 58)
[SHAMAN] accept 8918 An Earnest Proposition | Mokvar @ 1454:35.0,38.3
[SHAMAN] do 8918 An Earnest Proposition | Acquire 15 Silithus Venom Samples and 20 gold and bring them along… @ 1451:44.9,56.4
[SHAMAN] turnin 8918 An Earnest Proposition | Mokvar @ 1454:35.0,38.3
[WARLOCK] note Class quests: An Earnest Proposition (level 58)
[WARLOCK] accept 8919 An Earnest Proposition | Mokvar @ 1454:35.0,38.3
[WARLOCK] do 8919 An Earnest Proposition | Acquire 15 Silithus Venom Samples and 20 gold and bring them along… @ 1451:44.9,56.4
[WARLOCK] turnin 8919 An Earnest Proposition | Mokvar @ 1454:35.0,38.3
[WARRIOR] note Class quests: An Earnest Proposition (level 58)
[WARRIOR] accept 8920 An Earnest Proposition | Mokvar @ 1454:35.0,38.3
[WARRIOR] do 8920 An Earnest Proposition | Acquire 15 Silithus Venom Samples and 20 gold and bring them along… @ 1451:44.9,56.4
[WARRIOR] turnin 8920 An Earnest Proposition | Mokvar @ 1454:35.0,38.3
[SHAMAN] note Class quests: Material Assistance (level 58)
[SHAMAN] accept 7667 Material Assistance | Sagorne Creststrider @ 1454:38.7,35.9
[SHAMAN] do 7667 Material Assistance | If you are interested in helping Sagorne Crestrider in Orgrimmar's… @ 1428:64.6,44.0
[SHAMAN] turnin 7667 Material Assistance | Sagorne Creststrider @ 1454:38.7,35.9
[SHAMAN] accept 8258 The Darkreaver Menace | Sagorne Creststrider @ 1454:38.7,35.9
[SHAMAN] turnin 8258 The Darkreaver Menace | Sagorne Creststrider @ 1454:38.7,35.9
note Travel to Moonglade
learnflight 63 Learn the flight point: Nighthaven, Moonglade @ 1450:44.3,45.7
learnflight 69 Learn the flight point: Moonglade @ 1450:32.2,66.3
[SKYBORNE,TAUREN,DRUID] turnin 98340 The Great Cat Spirit | Dendrite Starblaze @ 1450:56.2,30.6
turnin 8883 Valadar Starsong | Valadar Starsong @ 1450:53.6,35.3
turnin 1123 Rabine Saturna | Rabine Saturna @ 1450:51.7,45.1
level 60 | Run Scholomance or Stratholme with a group, or kill monsters in this zone, until level 60
]==] },
}

for _, g in ipairs(GUIDES) do
    local name, text = g.name, g.text
    local guide = { name = name, builtin = true, faction = "Horde" }
    setmetatable(guide, { __index = function(t, k)
        if k ~= "steps" then return nil end
        local parsed = ns.GuideParse(text, name)
        rawset(t, "steps", parsed.steps)
        return parsed.steps
    end })
    ns.builtinGuides[name] = guide
end
