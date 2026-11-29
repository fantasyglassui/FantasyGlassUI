local _, ns = ...

------------------------------------------------------------------------------------------
-- The Alliance levelling guides (13.5.8): a 1-14 guide for each Alliance start (Human, Dwarf and Gnome,
-- Night Elf, Skyborne), then one 14-60 guide for every race. Every quest, NPC and place comes from
-- QuestieDB's WoW: Forever data (github.com/Questie/QuestieDB, GPL-3.0): a simulated character took the
-- nearest pick-up, objective or hand-in at each moment, its level rising with the experience. Quests a
-- group or a dungeon needs are left out; race and class quests are in, marked [HUMAN] or [WARRIOR] so only
-- those characters see them (Guide.lua passes the rest by). Where nothing is left at your level, a
-- "level" step says so, with a dungeon that suits it.
-- (13.5.12) Alliance 14-60 has a block for each dungeon with quests for everyone: its quests taken out in the world,
-- a group, the run, the hand-ins, every step marked [DUNGEON<area id>]. Skip this dungeon passes a block; Dungeon
-- quests in guides (the planner window) off passes them all. The blocks count no experience towards the guide's
-- levels, so the guide is the same with them or without.
-- (13.5.13) It goes through The Barrens and Mount Hyjal as well. Shen'dralas is left to the route planner: its
-- quests follow the Magram or Gelkis centaur chains, and which one is yours depends on the clan you side with.
-- (13.5.16) Each class's quest chains are in too, a block for each chain where you reach its first quest's level
-- ("[DRUID] note Class quests: ..."), every step marked with its class (and race, where the chain is one race's), so
-- only that class sees them; Plan class quests off passes them by. They count no experience towards the guide.
-- They are parsed the first time they are looked at, so a character who never opens them pays nothing.
------------------------------------------------------------------------------------------

local GUIDES = {
    { name = "Human 1-14 (Northshire)", text = [==[
accept 783 A Threat Within | Deputy Willem @ 1429:48.2,42.9
turnin 783 A Threat Within | Marshal McBride @ 1429:48.9,41.6
accept 7 Kobold Camp Cleanup | Marshal McBride @ 1429:48.9,41.6
[WARLOCK] accept 1598 The Stolen Tome | Drusilla La Salle @ 1429:49.9,42.6
accept 5261 Eagan Peltskinner | Deputy Willem @ 1429:48.2,42.9
turnin 5261 Eagan Peltskinner | Eagan Peltskinner @ 1429:48.9,40.2
accept 33 Wolves Across the Border | Eagan Peltskinner @ 1429:48.9,40.2
do 33 Wolves Across the Border | Bring 8 pieces of Tough Wolf Meat to Eagan Peltskinner outside… @ 1429:47.5,40.5
turnin 33 Wolves Across the Border | Eagan Peltskinner @ 1429:48.9,40.2
accept 18 Brotherhood of Thieves | Deputy Willem @ 1429:48.2,42.9
accept 3903 Milly Osworth | Deputy Willem @ 1429:48.2,42.9
turnin 3903 Milly Osworth | Milly Osworth @ 1429:50.7,39.4
accept 3904 Milly's Harvest | Milly Osworth @ 1429:50.7,39.4
do 7 Kobold Camp Cleanup | Kill 10 Kobold Vermin, then return to Marshal McBride. @ 1429:48.9,36.4
turnin 7 Kobold Camp Cleanup | Marshal McBride @ 1429:48.9,41.6
accept 15 Investigate Echo Ridge | Marshal McBride @ 1429:48.9,41.6
[WARRIOR] accept 3100 Simple Letter | Marshal McBride @ 1429:48.9,41.6
[PALADIN] accept 3101 Consecrated Letter | Marshal McBride @ 1429:48.9,41.6
[ROGUE] accept 3102 Encrypted Letter | Marshal McBride @ 1429:48.9,41.6
[PRIEST] accept 3103 Hallowed Letter | Marshal McBride @ 1429:48.9,41.6
[MAGE] accept 3104 Glyphic Letter | Marshal McBride @ 1429:48.9,41.6
[WARLOCK] accept 3105 Tainted Letter | Marshal McBride @ 1429:48.9,41.6
[HUNTER] accept 92479 A Scribbled Letter | Marshal McBride @ 1429:48.9,41.6
[WARRIOR] turnin 3100 Simple Letter | Llane Beshere @ 1429:50.2,42.3
[PALADIN] turnin 3101 Consecrated Letter | Brother Sammuel @ 1429:50.4,42.1
[WARLOCK] turnin 3105 Tainted Letter | Drusilla La Salle @ 1429:49.9,42.6
[HUNTER] turnin 92479 A Scribbled Letter | Tordrin Sternblade @ 1429:51.2,40.8
[ROGUE] turnin 3102 Encrypted Letter | Jorik Kerridan @ 1429:50.3,39.9
[PRIEST] turnin 3103 Hallowed Letter | Priestess Anetta @ 1429:49.8,39.5
[MAGE] turnin 3104 Glyphic Letter | Khelden Bremen @ 1429:49.7,39.4
accept 2158 Rest and Relaxation | Falkhaan Isenstrider @ 1429:45.6,47.7
do 3904 Milly's Harvest | Bring 8 crates of Milly's Harvest to Milly Osworth at Northshire… @ 1429:53.9,48.8
do 18 Brotherhood of Thieves | Bring 12 Red Burlap Bandanas to Deputy Willem outside the Northshire… @ 1429:54.1,47.8
turnin 18 Brotherhood of Thieves | Deputy Willem @ 1429:48.2,42.9
accept 6 Bounty on Garrick Padfoot | Deputy Willem @ 1429:48.2,42.9
turnin 3904 Milly's Harvest | Milly Osworth @ 1429:50.7,39.4
accept 3905 Grape Manifest | Milly Osworth @ 1429:50.7,39.4
turnin 3905 Grape Manifest | Brother Neals @ 1429:49.5,41.6
do 15 Investigate Echo Ridge | Kill 10 Kobold Workers, then report back to Marshal McBride. @ 1429:49.3,34.7
turnin 15 Investigate Echo Ridge | Marshal McBride @ 1429:48.9,41.6
accept 21 Skirmish at Echo Ridge | Marshal McBride @ 1429:48.9,41.6
[WARLOCK] do 1598 The Stolen Tome | Retrieve the Powers of the Void for Drusilla La Salle. @ 1429:56.7,44.0
[WARLOCK] turnin 1598 The Stolen Tome | Drusilla La Salle @ 1429:49.9,42.6
do 6 Bounty on Garrick Padfoot | Kill Garrick Padfoot and bring his head to Deputy Willem at… @ 1429:57.5,48.2
turnin 6 Bounty on Garrick Padfoot | Deputy Willem @ 1429:48.2,42.9
[PRIEST] accept 5623 In Favor of the Light | Priestess Anetta @ 1429:49.8,39.5
do 21 Skirmish at Echo Ridge | Kill 12 Kobold Laborers, then return to Marshal McBride at Northshire… @ 1429:49.0,28.4
turnin 21 Skirmish at Echo Ridge | Marshal McBride @ 1429:48.9,41.6
accept 54 Report to Goldshire | Marshal McBride @ 1429:48.9,41.6
accept 96627 The Adventurer | Marshal McBride @ 1429:48.9,41.6
accept 99127 A Net Disaster | Jason Mathers @ 1429:47.5,62.2
accept 99143 Bottles and Baubles | Lee Brown @ 1429:47.6,62.3
turnin 96627 The Adventurer | Sam Sarsaparilla @ 1429:44.9,63.4
accept 95998 The Great Outdoors | Sam Sarsaparilla @ 1429:44.9,63.4
do 95998 The Great Outdoors | Sit near Sam's Basic Campfire and wait until you receive the Boosted… @ 1429:44.9,63.2
turnin 95998 The Great Outdoors | Sam Sarsaparilla @ 1429:44.9,63.4
accept 96626 Camping 101: Cooking | Sam Sarsaparilla @ 1429:44.9,63.4
turnin 2158 Rest and Relaxation | Innkeeper Farley @ 1429:43.8,65.8
[PRIEST] turnin 5623 In Favor of the Light | Priestess Josetta @ 1429:43.3,65.7
[PRIEST] accept 5624 Garments of the Light | Priestess Josetta @ 1429:43.3,65.7
turnin 54 Report to Goldshire | Marshal Dughan @ 1429:42.1,65.9
do 96626 Camping 101: Cooking | Speak with Tomas in Goldshire to learn to become a cook. @ 1429:44.4,66.0
turnin 96626 Camping 101: Cooking | Tomas @ 1429:44.4,66.0
[PRIEST] do 5624 Garments of the Light | Find Guard Roberts and heal his wounds using Lesser Heal (Rank 2)… @ 1429:48.1,68.0
[PRIEST] turnin 5624 Garments of the Light | Priestess Josetta @ 1429:43.3,65.7
do 99127 A Net Disaster | Check the fishing nets in Crystal Lake. @ 1429:48.8,64.7
turnin 99127 A Net Disaster | Jason Mathers @ 1429:47.5,62.2
accept 99128 Slimy Menace | Jason Mathers @ 1429:47.5,62.2
do 99128 Slimy Menace | Kill the murlocs at Crystal Lake. @ 1429:54.5,66.7
do 99143 Bottles and Baubles | Collect 6 pieces of shiny junk from the nearby Murloc camp. @ 1429:56.6,67.3
accept 91725 Stolen Enchanting Supplies | Blixie Fitzwink @ 1429:63.2,72.6
accept 91723 Delicate Instruments | Hamish Bergwort @ 1429:65.1,69.8
accept 52 Protect the Frontier | Guard Thomas @ 1429:74.0,72.2
accept 91733 Downstream | Ormin Pelford @ 1429:76.5,71.9
accept 83 Red Linen Goods | Sara Timberlain @ 1429:79.5,68.8
accept 5545 A Bundle of Trouble | Supervisor Raelen @ 1429:81.4,66.1
accept 91732 Good Steel | Hagar Lowe @ 1429:82.5,63.8
do 5545 A Bundle of Trouble | Bring 8 Bundles of Wood to Raelen at the Eastvale Logging Camp. @ 1429:80.2,60.0
turnin 5545 A Bundle of Trouble | Supervisor Raelen @ 1429:81.4,66.1
do 52 Protect the Frontier | Kill 8 Prowlers and 5 Young Forest Bears, and then return to Guard… @ 1429:77.5,74.5
turnin 52 Protect the Frontier | Guard Thomas @ 1429:74.0,72.2
do 91733 Downstream | Collect the Waterlogged Axe, Waterlogged Saw, and Waterlogged Toolbox… @ 1429:76.7,82.4
turnin 91733 Downstream | Ormin Pelford @ 1429:76.5,71.9
turnin 99143 Bottles and Baubles | Lee Brown @ 1429:47.6,62.3
turnin 99128 Slimy Menace | Jason Mathers @ 1429:47.5,62.2
accept 99129 A Man About a Murloc | Jason Mathers @ 1429:47.5,62.2
turnin 99129 A Man About a Murloc | Remy "Two Times" @ 1429:42.1,67.3
accept 40 A Fishy Peril | Remy "Two Times" @ 1429:42.1,67.3
accept 99130 An Enticing Offer | Remy "Two Times" @ 1429:42.1,67.3
turnin 40 A Fishy Peril | Marshal Dughan @ 1429:42.1,65.9
accept 35 Further Concerns | Marshal Dughan @ 1429:42.1,65.9
do 83 Red Linen Goods | Bring 6 Red Linen Bandanas to Sara Timberlain at the Eastvale Logging… @ 1429:47.5,74.1
accept 106 Young Lovers | Maybell Maclure @ 1429:43.1,89.6
accept 88 Princess Must Die! | Ma Stonefield @ 1429:34.7,84.5
accept 85 Lost Necklace | "Auntie" Bernice Stonefield @ 1429:34.5,84.2
turnin 106 Young Lovers | Tommy Joe Stonefield @ 1429:29.8,86.0
accept 111 Speak with Gramma | Tommy Joe Stonefield @ 1429:29.8,86.0
turnin 111 Speak with Gramma | Gramma Stonefield @ 1429:34.9,83.9
accept 107 Note to William | Gramma Stonefield @ 1429:34.9,83.9
turnin 85 Lost Necklace | Billy Maclure @ 1429:43.1,85.7
accept 86 Pie for Billy | Billy Maclure @ 1429:43.1,85.7
do 99130 An Enticing Offer | Collect 6 Vials of Animal Blood and 18 Duskweed Petals for murloc… @ 1429:41.4,84.4
turnin 99130 An Enticing Offer | Remy "Two Times" @ 1429:42.1,67.3
accept 99131 Baited for Success | Remy "Two Times" @ 1429:42.1,67.3
turnin 107 Note to William | William Pestle @ 1429:43.3,65.7
accept 112 Collecting Kelp | William Pestle @ 1429:43.3,65.7
turnin 99131 Baited for Success | Jason Mathers @ 1429:47.5,62.2
do 112 Collecting Kelp | Bring 4 Crystal Kelp Fronds to William Pestle in Goldshire. @ 1429:54.5,66.7
turnin 112 Collecting Kelp | William Pestle @ 1429:43.3,65.7
accept 114 The Escape | William Pestle @ 1429:43.3,65.7
accept 109 Report to Gryan Stoutmantle | Farmer Saldean @ 1429:42.1,65.9
turnin 114 The Escape | Maybell Maclure @ 1429:43.1,89.6
do 86 Pie for Billy | Bring 4 Chunks of Boar Meat to Auntie Bernice Stonefield at the… @ 1429:50.1,79.7
turnin 86 Pie for Billy | "Auntie" Bernice Stonefield @ 1429:34.5,84.2
accept 84 Back to Billy | "Auntie" Bernice Stonefield @ 1429:34.5,84.2
turnin 84 Back to Billy | Billy Maclure @ 1429:43.1,85.7
accept 87 Goldtooth | Billy Maclure @ 1429:43.1,85.7
do 87 Goldtooth | Bring Bernice's Necklace to "Auntie" Bernice Stonefield at the… @ 1429:41.7,78.0
turnin 87 Goldtooth | "Auntie" Bernice Stonefield @ 1429:34.5,84.2
turnin 35 Further Concerns | Guard Thomas @ 1429:74.0,72.2
accept 37 Find the Lost Guards | Guard Thomas @ 1429:74.0,72.2
turnin 83 Red Linen Goods | Sara Timberlain @ 1429:79.5,68.8
turnin 37 Find the Lost Guards | A half-eaten body @ 1429:72.7,60.3
accept 45 Discover Rolf's Fate | A half-eaten body @ 1429:72.7,60.3
turnin 45 Discover Rolf's Fate | Rolf's corpse @ 1429:79.8,55.5
accept 71 Report to Thomas | Rolf's corpse @ 1429:79.8,55.5
turnin 71 Report to Thomas | Guard Thomas @ 1429:74.0,72.2
accept 39 Deliver Thomas' Report | Guard Thomas @ 1429:74.0,72.2
do 88 Princess Must Die! | Kill Princess, grab her collar, then bring it back to Ma Stonefield… @ 1429:69.7,79.2
turnin 39 Deliver Thomas' Report | Marshal Dughan @ 1429:42.1,65.9
accept 59 Cloth and Leather Armor | Marshal Dughan @ 1429:42.1,65.9
[HUNTER] accept 94792 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
turnin 88 Princess Must Die! | Ma Stonefield @ 1429:34.7,84.5
turnin 59 Cloth and Leather Armor | Sara Timberlain @ 1429:79.5,68.8
do 91723 Delicate Instruments | Kill 8 Kobold Geomancers in Jasperlode Mine, then return to Hamish… @ 1429:64.5,56.5
do 91732 Good Steel | Collect 4 Mining Tools from Jasperlode Mine, then return to Hagar… @ 1429:61.5,51.5
turnin 91723 Delicate Instruments | Hamish Bergwort @ 1429:65.1,69.8
accept 91724 Delicate Instruments | Hamish Bergwort @ 1429:65.1,69.8
turnin 91732 Good Steel | Hagar Lowe @ 1429:82.5,63.8
do 91724 Delicate Instruments | Kill 6 Defias Rogue Wizards at Stone Cairn Lake, then return to… @ 1429:73.4,52.5
turnin 91724 Delicate Instruments | Hamish Bergwort @ 1429:65.1,69.8
[HUNTER] do 94792 Taming the Beast | Use the Taming Rod to tame a Rockhide Boar. Practice your skills… @ 1429:57.2,76.4
[HUNTER] turnin 94792 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[HUNTER] accept 94863 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[HUNTER] do 94863 Taming the Beast | Use the Taming Rod to tame a Gray Forest Wolf. Practice your skills… @ 1429:65.1,64.4
[HUNTER] turnin 94863 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
do 91725 Stolen Enchanting Supplies | Collect 5 Stolen Enchanting Supplies from gnoll camps around Stone… @ 1429:66.6,41.8
turnin 91725 Stolen Enchanting Supplies | Blixie Fitzwink @ 1429:63.2,72.6
[ROGUE] note Class quests: Snatch and Grab (level 10)
[ROGUE] accept 2206 Snatch and Grab | Master Mathias Shaw @ 1453:78.3,70.7
[ROGUE] do 2206 Snatch and Grab | Find the Defias Dockmaster and recover the Shipping Schedule for… @ 1429:48.1,87.0
[ROGUE] turnin 2206 Snatch and Grab | Master Mathias Shaw @ 1453:78.3,70.7
[ROGUE] accept 2300 SI:7 | Keryn Sylvius @ 1429:43.9,65.9
[ROGUE] turnin 2300 SI:7 | Renzik "The Shiv" @ 1453:78.3,71.1
[ROGUE] note Class quests: Road to Salvation (level 10)
[ROGUE] accept 2218 Road to Salvation | Hogral Bakkan @ 1426:47.6,52.6
[ROGUE] turnin 2218 Road to Salvation | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] accept 2238 Simple Subterfugin' | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] turnin 2238 Simple Subterfugin' | Onin MacHammar @ 1426:25.2,44.5
[ROGUE] accept 2239 Onin's Report | Onin MacHammar @ 1426:25.2,44.5
[ROGUE] turnin 2239 Onin's Report | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] accept 2299 To Hulfdan! | Hogral Bakkan @ 1426:47.6,52.6
[ROGUE] turnin 2299 To Hulfdan! | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] accept 2298 Kingly Shakedown | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] turnin 2298 Kingly Shakedown | Renzik "The Shiv" @ 1453:78.3,71.1
[ROGUE] note Class quests: The Apple Falls (level 10)
[ROGUE] accept 2241 The Apple Falls | Jannok Breezesong @ 1438:56.4,60.1
[ROGUE] turnin 2241 The Apple Falls | Syurna @ 1457:37.0,21.9
[ROGUE] accept 2242 Destiny Calls | Syurna @ 1457:37.0,21.9
[ROGUE] turnin 2242 Destiny Calls | Syurna @ 1457:37.0,21.9
[ROGUE] accept 2259 Erion Shadewhisper | Jannok Breezesong @ 1438:56.4,60.1
[ROGUE] turnin 2259 Erion Shadewhisper | Erion Shadewhisper @ 1457:34.5,25.9
[ROGUE] accept 2260 Erion's Behest | Erion Shadewhisper @ 1457:34.5,25.9
[ROGUE] turnin 2260 Erion's Behest | Renzik "The Shiv" @ 1453:78.3,71.1
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 94465 Call of Fire | Bruegs Kindleborn @ 1426:87.9,44.8
[SHAMAN] turnin 94465 Call of Fire | Braldir Ashmantle @ 1432:32.2,66.0
[ROGUE] note Class quests: The Horn of Xelthos (level 1)
[ROGUE] accept 78261 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78261 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78307 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78307 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78676 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78676 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78699 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78699 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[PRIEST] note Class quests: Divine Grace (level 10)
[PRIEST] accept 94773 Divine Grace | High Priestess Laurena @ 1453:49.5,44.6
[PRIEST] turnin 94773 Divine Grace | High Priestess Laurena @ 1453:49.5,44.6
[HUNTER,ROGUE,WARRIOR] note Class quests: A Gently Shaken Gift (level 1)
[HUNTER,ROGUE,WARRIOR] accept 8767 A Gently Shaken Gift | Gently Shaken Gift @ 1455:33.5,65.6
[HUNTER,ROGUE,WARRIOR] turnin 8767 A Gently Shaken Gift | Gently Shaken Gift @ 1455:33.5,65.6
[WARLOCK] note Class quests: Beginnings (level 1)
[WARLOCK] accept 1599 Beginnings | Alamar Grimm @ 1426:28.6,66.1
[WARLOCK] do 1599 Beginnings | Bring 3 Feather Charms to Alamar Grimm in Anvilmar. @ 1426:30.4,80.9
[WARLOCK] turnin 1599 Beginnings | Alamar Grimm @ 1426:28.6,66.1
[MAGE] note Class quests: Speak with Belann (level 10)
[MAGE] accept 93791 Speak with Belann | Anathamaas Aetherwind @ 2521:65.9,80.6
[MAGE] turnin 93791 Speak with Belann | Belann Windwood @ 2521:62.9,77.4
[MAGE] accept 93797 Boughs in the Wind | Belann Windwood @ 2521:62.9,77.4
[MAGE] turnin 93797 Boughs in the Wind | Belann Windwood @ 2521:62.9,77.4
[WARRIOR] note Class quests: Bartleby the Drunk (level 10)
[WARRIOR] accept 1639 Bartleby the Drunk | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] turnin 1639 Bartleby the Drunk | Bartleby @ 1453:76.8,52.5
[WARRIOR] accept 1640 Beat Bartleby | Bartleby @ 1453:76.8,52.5
[WARRIOR] turnin 1640 Beat Bartleby | Bartleby @ 1453:76.8,52.5
[WARRIOR] accept 1665 Bartleby's Mug | Bartleby @ 1453:76.8,52.5
[WARRIOR] turnin 1665 Bartleby's Mug | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] accept 1666 Marshal Haggard | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] turnin 1666 Marshal Haggard | Marshal Haggard @ 1429:84.6,69.4
[WARRIOR] accept 1667 Dead-tooth Jack | Marshal Haggard @ 1429:84.6,69.4
[WARRIOR] do 1667 Dead-tooth Jack | Retrieve Haggard's Badge from Dead-tooth Jack's camp, and return to… @ 1429:89.3,78.9
[WARRIOR] turnin 1667 Dead-tooth Jack | Marshal Haggard @ 1429:84.6,69.4
[WARRIOR] note Class quests: Muren Stormpike (level 10)
[WARRIOR] accept 1679 Muren Stormpike | Granis Swiftaxe @ 1426:47.4,52.6
[WARRIOR] turnin 1679 Muren Stormpike | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] accept 1678 Vejrek | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] do 1678 Vejrek | Bring Vejrek's Head to Muren Stormpike in Ironforge. @ 1426:27.8,58.0
[WARRIOR] turnin 1678 Vejrek | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] accept 1680 Tormus Deepforge | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] turnin 1680 Tormus Deepforge | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] accept 1681 Ironband's Compound | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] do 1681 Ironband's Compound | Bring a load of Umbral Ore to Tormus Deepforge in Ironforge. @ 1426:78.0,62.2
[WARRIOR] turnin 1681 Ironband's Compound | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] accept 1682 Grey Iron Weapons | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] turnin 1682 Grey Iron Weapons | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] note Class quests: Elanaria (level 10)
[WARRIOR] accept 1684 Elanaria | Kyra Windblade @ 1438:56.2,59.2
[WARRIOR] turnin 1684 Elanaria | Elanaria @ 1457:57.3,34.6
[WARRIOR] accept 1683 Vorlus Vilehoof | Elanaria @ 1457:57.3,34.6
[WARRIOR] do 1683 Vorlus Vilehoof | Bring the Horn of Vorlus to Elanaria in Darnassus. @ 1438:47.2,63.6
[WARRIOR] turnin 1683 Vorlus Vilehoof | Elanaria @ 1457:57.3,34.6
[WARRIOR] accept 1686 The Shade of Elura | Elanaria @ 1457:57.3,34.6
[WARRIOR] do 1686 The Shade of Elura | Bring 8 loads of Elunite Ore and the Medallion of Elura to Elanaria… @ 1439:32.2,44.4
[WARRIOR] turnin 1686 The Shade of Elura | Elanaria @ 1457:57.3,34.6
[WARRIOR] accept 1692 Smith Mathiel | Elanaria @ 1457:57.3,34.6
[WARRIOR] turnin 1692 Smith Mathiel | Mathiel @ 1457:59.5,45.4
[WARRIOR] accept 1693 Weapons of Elunite | Mathiel @ 1457:59.5,45.4
[WARRIOR] turnin 1693 Weapons of Elunite | Mathiel @ 1457:59.5,45.4
[WARLOCK] note Class quests: Surena Caledon (level 10)
[WARLOCK] accept 1688 Surena Caledon | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] do 1688 Surena Caledon | Retrieve Surena's Choker for Gakin the Darkbinder in Stormwind. @ 1429:71.0,80.8
[WARLOCK] turnin 1688 Surena Caledon | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] accept 1689 The Binding | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] turnin 1689 The Binding | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] note Class quests: The Slaughtered Lamb (level 10)
[WARLOCK] accept 1715 The Slaughtered Lamb | Lago Blackwrench @ 1455:47.6,9.3
[WARLOCK] turnin 1715 The Slaughtered Lamb | Gakin the Darkbinder @ 1453:39.2,85.2
[MAGE] note Class quests: Mirror Lake (level 10)
[MAGE] accept 1861 Mirror Lake | Jennea Cannon @ 1453:49.6,85.8
[MAGE] turnin 1861 Mirror Lake | Jennea Cannon @ 1453:49.6,85.8
[MAGE] note Class quests: Speak with Bink (level 10)
[MAGE] accept 1879 Speak with Bink | Magis Sparkmantle @ 1426:47.5,52.1
[MAGE] turnin 1879 Speak with Bink | Bink @ 1455:27.2,8.3
[MAGE] accept 1880 Mage-tastic Gizmonitor | Bink @ 1455:27.2,8.3
[MAGE] do 1880 Mage-tastic Gizmonitor | Bring Bink her Mage-tastic Gizmonitor. @ 1426:27.7,36.4
[MAGE] turnin 1880 Mage-tastic Gizmonitor | Bink @ 1455:27.2,8.3
[MAGE] note Class quests: Speak with Un'thuwa (level 10)
[MAGE] accept 1883 Speak with Un'thuwa | Uthel'nay @ 1454:39.2,86.3
[MAGE] turnin 1883 Speak with Un'thuwa | Un'Thuwa @ 1411:56.3,75.1
note Travel to Westfall
learnflight 4 Learn the flight point: Sentinel Hill, Westfall @ 1436:56.6,52.7
turnin 109 Report to Gryan Stoutmantle | Gryan Stoutmantle @ 1436:56.3,47.5
accept 12 The People's Militia | Gryan Stoutmantle @ 1436:56.3,47.5
accept 102 Patrolling Westfall | Captain Danuvin @ 1436:56.4,47.6
accept 6181 A Swift Message | Quartermaster Lewis @ 1436:57.0,47.2
turnin 6181 A Swift Message | Thor @ 1436:56.5,52.6
accept 153 Red Leather Bandanas | Scout Galiaan @ 1436:54.0,53.0
accept 92744 Murloc Gills | Alba Fairmoon @ 1436:52.5,53.0
do 102 Patrolling Westfall | Bring 8 Gnoll Paws to Captain Danuvin on Sentinel Hill. @ 1436:48.2,61.2
turnin 102 Patrolling Westfall | Captain Danuvin @ 1436:56.4,47.6
accept 9 The Killing Fields | Farmer Saldean @ 1436:56.0,31.2
accept 22 Goretusk Liver Pie | Salma Saldean @ 1436:56.4,30.5
accept 36 Westfall Stew | Verna Furlbrow @ 1436:59.9,19.4
accept 64 The Forgotten Heirloom | Farmer Furlbrow @ 1436:60.0,19.4
accept 151 Poor Old Blanchy | Verna Furlbrow @ 1436:59.9,19.4
turnin 36 Westfall Stew | Salma Saldean @ 1436:56.4,30.5
do 151 Poor Old Blanchy | Verna Furlbrow in Westfall wants you to bring her 8 Handfuls of Oats. @ 1436:49.0,34.2
do 9 The Killing Fields | Farmer Saldean wants you to kill 20 Harvest Watchers. @ 1436:45.9,36.1
do 12 The People's Militia | Gryan Stoutmantle wants you to kill 15 Defias Trappers and 15 Defias… @ 1436:46.4,36.9
turnin 9 The Killing Fields | Farmer Saldean @ 1436:56.0,31.2
turnin 151 Poor Old Blanchy | Verna Furlbrow @ 1436:59.9,19.4
do 64 The Forgotten Heirloom | Farmer Furlbrow wants you to retrieve his pocket watch from the… @ 1436:49.3,19.3
turnin 64 The Forgotten Heirloom | Farmer Furlbrow @ 1436:60.0,19.4
turnin 12 The People's Militia | Gryan Stoutmantle @ 1436:56.3,47.5
accept 13 The People's Militia | Gryan Stoutmantle @ 1436:56.3,47.5
do 22 Goretusk Liver Pie | Salma Saldean needs 8 Goretusk livers to make a Goretusk Liver Pie. @ 1436:52.3,44.9
turnin 22 Goretusk Liver Pie | Salma Saldean @ 1436:56.4,30.5
do 92744 Murloc Gills | Alba Fairmoon wants you to collect 7 Longshore Murloc Gills along the… @ 1436:32.4,26.6
turnin 92744 Murloc Gills | Alba Fairmoon @ 1436:52.5,53.0
do 153 Red Leather Bandanas | Bring 15 Red Leather Bandanas to Scout Galiaan at Sentinel Hill. @ 1436:38.8,56.9
do 13 The People's Militia | Gryan Stoutmantle wants you to kill 15 Defias Pillagers and 15 Defias… @ 1436:38.6,58.1
turnin 153 Red Leather Bandanas | Scout Galiaan @ 1436:54.0,53.0
turnin 13 The People's Militia | Gryan Stoutmantle @ 1436:56.3,47.5
accept 14 The People's Militia | Gryan Stoutmantle @ 1436:56.3,47.5
do 14 The People's Militia | Gryan Stoutmantle wants you to kill 15 Defias Highwaymen, 5 Defias… @ 1436:46.4,78.3
turnin 14 The People's Militia | Gryan Stoutmantle @ 1436:56.3,47.5
[PALADIN] note Class quests: Tome of Divinity (level 12)
[PALADIN] accept 2998 Tome of Divinity | Brother Wilhelm @ 1429:41.1,66.0
[PALADIN] turnin 2998 Tome of Divinity | Duthorian Rall @ 1453:50.5,47.5
[PALADIN] note Class quests: Tome of Divinity (level 12)
[PALADIN] accept 3681 Tome of Divinity | Brandur Ironhammer @ 1455:23.1,6.1
[PALADIN] turnin 3681 Tome of Divinity | Duthorian Rall @ 1453:50.5,47.5
[PALADIN] note Class quests: The Tome of Divinity (level 12)
[PALADIN] accept 1641 The Tome of Divinity | Duthorian Rall @ 1453:50.5,47.5
[PALADIN] turnin 1641 The Tome of Divinity | Duthorian Rall @ 1453:50.5,47.5
[PALADIN] note Class quests: The Symbol of Life (level 12)
[PALADIN] accept 1790 The Symbol of Life | Duthorian Rall @ 1453:50.5,47.5
[PALADIN] turnin 1790 The Symbol of Life | Duthorian Rall @ 1453:50.5,47.5
note Travel to Loch Modan
learnflight 8 Learn the flight point: Thelsamar, Loch Modan @ 1432:33.9,50.8
accept 224 In Defense of the King's Lands | Mountaineer Cobbleflint @ 1432:22.1,73.1
accept 267 The Trogg Threat | Captain Rugelfuss @ 1432:23.2,73.7
accept 86585 Banner of the Fallen | Mountaineer Ylva @ 1432:31.8,86.4
do 86585 Banner of the Fallen | Raise the standard of Ironforge, call out the trogg Headsplitter and… @ 1432:31.8,86.2
turnin 86585 Banner of the Fallen | Captain Rugelfuss @ 1432:23.2,73.7
do 224 In Defense of the King's Lands | Mountaineer Cobbleflint of the southern guard tower wants you to kill… @ 1432:32.4,72.4
do 267 The Trogg Threat | Bring 8 Trogg Stone Teeth to Captain Rugelfuss in the southern guard… @ 1432:35.0,76.3
turnin 267 The Trogg Threat | Captain Rugelfuss @ 1432:23.2,73.7
turnin 224 In Defense of the King's Lands | Mountaineer Cobbleflint @ 1432:22.1,73.1
accept 237 In Defense of the King's Lands | Mountaineer Gravelgaw @ 1432:23.5,76.4
do 237 In Defense of the King's Lands | Mountaineer Gravelgaw in the southern guard tower wants you to kill… @ 1432:34.8,82.4
turnin 237 In Defense of the King's Lands | Mountaineer Gravelgaw @ 1432:23.5,76.4
accept 263 In Defense of the King's Lands | Mountaineer Wallbang @ 1432:23.5,74.5
accept 416 Rat Catching | Mountaineer Kadrell @ 1432:34.2,47.8
accept 1339 Mountaineer Stormpike's Task | Mountaineer Kadrell @ 1432:34.2,47.8
accept 436 Ironband's Excavation | Jern Hornhelm @ 1432:37.2,47.4
accept 2038 Bingles' Missing Supplies | Bingles Blastenheimer @ 1432:63.6,47.9
accept 298 Excavation Progress Report | Prospector Ironband @ 1432:65.9,65.6
turnin 436 Ironband's Excavation | Magmar Fellhew @ 1432:64.9,66.7
accept 297 Gathering Idols | Magmar Fellhew @ 1432:64.9,66.7
do 297 Gathering Idols | Bring Magmar Fellhew 8 Carved Stone Idols. @ 1432:70.6,64.8
turnin 297 Gathering Idols | Magmar Fellhew @ 1432:64.9,66.7
accept 86758 Twisting the Knife | Marek Ironheart @ 1432:81.8,61.7
accept 257 A Hunter's Boast | Daryl the Youngling @ 1432:83.5,65.5
do 257 A Hunter's Boast | Kill 6 Mountain Buzzards and return to Daryl the Youngling in the… @ 1432:75.8,70.5
turnin 257 A Hunter's Boast | Daryl the Youngling @ 1432:83.5,65.5
accept 258 A Hunter's Challenge | Daryl the Youngling @ 1432:83.5,65.5
turnin 298 Excavation Progress Report | Jern Hornhelm @ 1432:37.2,47.4
turnin 1339 Mountaineer Stormpike's Task | Mountaineer Stormpike @ 1432:24.8,18.4
accept 307 Filthy Paws | Mountaineer Stormpike @ 1432:24.8,18.4
do 416 Rat Catching | Bring 12 Tunnel Rat Ears to Mountaineer Kadrell in Thelsamar. @ 1432:35.5,23.9
do 307 Filthy Paws | Go to the Silver Stream Mine and collect 4 loads of Miners' Gear. @ 1432:35.3,24.4
turnin 307 Filthy Paws | Mountaineer Stormpike @ 1432:24.8,18.4
turnin 416 Rat Catching | Mountaineer Kadrell @ 1432:34.2,47.8
do 86758 Twisting the Knife | Find and defeat the crocolisk Daggerfang and bring back Marek's knife. @ 1432:62.9,46.9
do 258 A Hunter's Challenge | Kill 5 Elder Mountain Boars and return to Daryl the Youngling in the… @ 1432:64.9,38.8
turnin 86758 Twisting the Knife | Marek Ironheart @ 1432:81.8,61.7
turnin 258 A Hunter's Challenge | Daryl the Youngling @ 1432:83.5,65.5
do 263 In Defense of the King's Lands | Mountaineer Wallbang in the southern guard tower wants you to kill 10… @ 1432:38.1,87.7
turnin 263 In Defense of the King's Lands | Mountaineer Wallbang @ 1432:23.5,74.5
accept 217 In Defense of the King's Lands | Captain Rugelfuss @ 1432:23.2,73.7
do 217 In Defense of the King's Lands | Kill the Trogg leader, Grawmug, and his two guards, Gnasher and… @ 1432:34.6,90.5
turnin 217 In Defense of the King's Lands | Captain Rugelfuss @ 1432:23.2,73.7
do 2038 Bingles' Missing Supplies | Find and return Bingles' supplies: @ 1432:51.8,24.1
turnin 2038 Bingles' Missing Supplies | Bingles Blastenheimer @ 1432:63.6,47.9
[MAGE] note Class quests: Report to Jennea (level 15)
[MAGE] accept 1919 Report to Jennea | Dink @ 1455:27.2,8.6
[MAGE] turnin 1919 Report to Jennea | Jennea Cannon @ 1453:49.6,85.8
[MAGE] accept 1920 Investigate the Blue Recluse | Jennea Cannon @ 1453:49.6,85.8
[MAGE] do 1920 Investigate the Blue Recluse | Obtain a Cantation of Manifestation and a Chest of Containment… @ 1453:49.5,85.5
[MAGE] turnin 1920 Investigate the Blue Recluse | Jennea Cannon @ 1453:49.6,85.8
[MAGE] accept 1921 Gathering Materials | Jennea Cannon @ 1453:49.6,85.8
[MAGE] do 1921 Gathering Materials | Bring 10 Linen Cloth and the 6 Charged Rift Gems to Wynne Larson in… @ 1453:49.8,85.8
[MAGE] turnin 1921 Gathering Materials | Wynne Larson @ 1453:51.8,83.5
[MAGE] accept 1941 Manaweave Robe | Wynne Larson @ 1453:51.8,83.5
[MAGE] turnin 1941 Manaweave Robe | Wynne Larson @ 1453:51.8,83.5
note Next: the Alliance 14-60 guide
]==] },
    { name = "Dwarf and Gnome 1-14 (Coldridge Valley)", text = [==[
accept 179 Dwarven Outfitters | Sten Stoutarm @ 1426:29.9,71.2
accept 2160 Supplies to Tannok | Hands Springsprocket @ 1426:33.9,72.2
[WARLOCK] accept 1599 Beginnings | Alamar Grimm @ 1426:28.6,66.1
accept 183 The Boar Hunter | Talin Keeneye @ 1426:22.6,71.4
do 183 The Boar Hunter | Talin Keeneye would like you to kill 12 Small Crag Boars. @ 1426:22.4,71.6
turnin 183 The Boar Hunter | Talin Keeneye @ 1426:22.6,71.4
accept 182 The Troll Cave | Grelin Whitebeard @ 1426:25.1,75.7
do 179 Dwarven Outfitters | Sten Stoutarm would like 8 pieces of Tough Wolf Meat. @ 1426:29.0,74.5
turnin 179 Dwarven Outfitters | Sten Stoutarm @ 1426:29.9,71.2
accept 233 Coldridge Valley Mail Delivery | Sten Stoutarm @ 1426:29.9,71.2
[DWARF,WARRIOR] accept 3106 Simple Rune | Sten Stoutarm @ 1426:29.9,71.2
[DWARF,PALADIN] accept 3107 Consecrated Rune | Sten Stoutarm @ 1426:29.9,71.2
[DWARF,HUNTER] accept 3108 Etched Rune | Sten Stoutarm @ 1426:29.9,71.2
[DWARF,ROGUE] accept 3109 Encrypted Rune | Sten Stoutarm @ 1426:29.9,71.2
[DWARF,PRIEST] accept 3110 Hallowed Rune | Sten Stoutarm @ 1426:29.9,71.2
[GNOME,WARRIOR] accept 3112 Simple Memorandum | Sten Stoutarm @ 1426:29.9,71.2
[GNOME,ROGUE] accept 3113 Encrypted Memorandum | Sten Stoutarm @ 1426:29.9,71.2
[GNOME,MAGE] accept 3114 Glyphic Memorandum | Sten Stoutarm @ 1426:29.9,71.2
[GNOME,WARLOCK] accept 3115 Tainted Memorandum | Sten Stoutarm @ 1426:29.9,71.2
[GNOME,PRIEST] accept 98574 Hallowed Memorandum | Sten Stoutarm @ 1426:29.9,71.2
[DWARF,SHAMAN] accept 98581 Archaic Rune | Sten Stoutarm @ 1426:29.9,71.2
accept 170 A New Threat | Balir Frosthammer @ 1426:29.7,71.2
[DWARF,PALADIN] turnin 3107 Consecrated Rune | Bromos Grummner @ 1426:28.8,68.3
accept 3361 A Refugee's Quandary | Felix Whindlebolt @ 1426:28.6,67.6
[DWARF,ROGUE] turnin 3109 Encrypted Rune | Solm Hargrin @ 1426:28.4,67.5
[GNOME,ROGUE] turnin 3113 Encrypted Memorandum | Solm Hargrin @ 1426:28.4,67.5
[DWARF,WARRIOR] turnin 3106 Simple Rune | Thran Khorman @ 1426:28.8,67.2
[GNOME,WARRIOR] turnin 3112 Simple Memorandum | Thran Khorman @ 1426:28.8,67.2
[DWARF,HUNTER] turnin 3108 Etched Rune | Thorgas Grimson @ 1426:29.2,67.5
[DWARF,PRIEST] turnin 3110 Hallowed Rune | Branstock Khalder @ 1426:28.6,66.4
[GNOME,PRIEST] turnin 98574 Hallowed Memorandum | Branstock Khalder @ 1426:28.6,66.4
[GNOME,MAGE] turnin 3114 Glyphic Memorandum | Marryk Nurribit @ 1426:28.7,66.4
[GNOME,WARLOCK] turnin 3115 Tainted Memorandum | Alamar Grimm @ 1426:28.6,66.1
[DWARF,SHAMAN] turnin 98581 Archaic Rune | Teo Hammerstorm @ 1426:28.8,66.2
turnin 233 Coldridge Valley Mail Delivery | Talin Keeneye @ 1426:22.6,71.4
accept 234 Coldridge Valley Mail Delivery | Talin Keeneye @ 1426:22.6,71.4
turnin 234 Coldridge Valley Mail Delivery | Grelin Whitebeard @ 1426:25.1,75.7
do 170 A New Threat | Balir Frosthammer wants you to kill 6 Rockjaw Troggs and 6 Burly… @ 1426:26.0,74.2
turnin 170 A New Threat | Balir Frosthammer @ 1426:29.7,71.2
do 182 The Troll Cave | Grelin Whitebeard would like you to kill 14 Frostmane Troll Whelps. @ 1426:26.8,79.9
accept 3364 Scalding Mornbrew Delivery | Nori Pridedrift @ 1426:25.0,76.0
turnin 182 The Troll Cave | Grelin Whitebeard @ 1426:25.1,75.7
accept 218 The Stolen Journal | Grelin Whitebeard @ 1426:25.1,75.7
accept 97277 Grund and Gozwin | Grund Drokda @ 1426:28.7,67.5
turnin 3364 Scalding Mornbrew Delivery | Durnan Furcutter @ 1426:28.8,66.4
accept 3365 Bring Back the Mug | Durnan Furcutter @ 1426:28.8,66.4
[DWARF,SHAMAN] accept 94373 Call of Earth | Teo Hammerstorm @ 1426:28.8,66.2
do 97277 Grund and Gozwin | Find Grund and Gozwin's camp in the hills to the northwest. Recover… @ 1426:27.4,62.9
turnin 97277 Grund and Gozwin | Grund Drokda @ 1426:28.7,67.5
turnin 3365 Bring Back the Mug | Nori Pridedrift @ 1426:25.0,76.0
do 3361 A Refugee's Quandary | Bring Felix's Box, Felix's Chest and Felix's Bucket of Bolts to Felix… @ 1426:22.8,80.0
[DWARF,SHAMAN] do 94373 Call of Earth | Bring 2 Frostmane Bear Pendants to Teo Hammerstorm in Anvilmar. @ 1426:28.1,80.2
[WARLOCK] do 1599 Beginnings | Bring 3 Feather Charms to Alamar Grimm in Anvilmar. @ 1426:30.4,80.9
do 218 The Stolen Journal | Grelin Whitebeard wants you to kill Grik'nir the Cold, and retrieve… @ 1426:30.5,80.2
turnin 218 The Stolen Journal | Grelin Whitebeard @ 1426:25.1,75.7
accept 282 Senir's Observations | Grelin Whitebeard @ 1426:25.1,75.7
turnin 3361 A Refugee's Quandary | Felix Whindlebolt @ 1426:28.6,67.6
[PRIEST] accept 5626 In Favor of the Light | Branstock Khalder @ 1426:28.6,66.4
[WARLOCK] turnin 1599 Beginnings | Alamar Grimm @ 1426:28.6,66.1
[DWARF,SHAMAN] turnin 94373 Call of Earth | Teo Hammerstorm @ 1426:28.8,66.2
[SHAMAN] accept 94374 Call of Earth | Teo Hammerstorm @ 1426:28.8,66.2
[SHAMAN] turnin 94374 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] accept 94375 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[SHAMAN] turnin 94375 Call of Earth | Teo Hammerstorm @ 1426:28.8,66.2
turnin 282 Senir's Observations | Mountaineer Thalos @ 1426:33.5,71.8
accept 420 Senir's Observations | Mountaineer Thalos @ 1426:33.5,71.8
accept 96628 The Adventurer | Mountaineer Thalos @ 1426:33.5,71.8
turnin 420 Senir's Observations | Senir Whitebeard @ 1426:46.7,53.8
accept 98322 Secure the Mountain | Senir Whitebeard @ 1426:46.7,53.8
turnin 96628 The Adventurer | Eric Brighthammer @ 1426:46.6,53.8
accept 96608 The Great Outdoors | Eric Brighthammer @ 1426:46.6,53.8
do 96608 The Great Outdoors | Sit near Eric's Basic Campfire and wait until you receive the Boosted… @ 1426:46.7,53.8
turnin 96608 The Great Outdoors | Eric Brighthammer @ 1426:46.6,53.8
accept 96629 Camping 101: Cooking | Eric Brighthammer @ 1426:46.6,53.8
accept 384 Beer Basted Boar Ribs | Ragnar Thunderbrew @ 1426:46.8,52.4
turnin 2160 Supplies to Tannok | Tannok Frosthammer @ 1426:47.2,52.2
[PRIEST] turnin 5626 In Favor of the Light | Maxan Anvol @ 1426:47.3,52.2
[PRIEST] accept 5625 Garments of the Light | Maxan Anvol @ 1426:47.3,52.2
accept 99158 Dawn in the Mountains | Maxan Anvol @ 1426:47.3,52.2
[SHAMAN] accept 96243 Call of Earth | Eldrun Stormbreaker @ 1426:47.6,52.0
accept 403 Guarded Thunderbrew Barrel | Guarded Thunder Ale Barrel @ 1426:47.7,52.7
turnin 403 Guarded Thunderbrew Barrel | Guarded Thunder Ale Barrel @ 1426:47.7,52.7
do 96629 Camping 101: Cooking | Speak with Gremlock Pilsnor in Kharanos to learn to become a cook. @ 1426:47.7,52.3
turnin 96629 Camping 101: Cooking | Gremlock Pilsnor @ 1426:47.7,52.3
accept 400 Tools for Steelgrill | Tharek Blackstone @ 1426:46.0,51.7
accept 98321 Flintfire's Shipment | Tognus Flintfire @ 1426:45.3,51.9
turnin 98322 Secure the Mountain | Mountaineer Gretchen @ 1426:44.1,57.1
accept 98319 Secure the Mountain | Mountaineer Gretchen @ 1426:44.1,57.1
do 384 Beer Basted Boar Ribs | Ragnar Thunderbrew in Kharanos wants 6 Crag Boar Ribs and a mug of… @ 1426:44.0,55.6
[PRIEST] do 5625 Garments of the Light | Find Mountaineer Dolf and heal his wounds using Lesser Heal (Rank 2)… @ 1426:45.8,54.6
turnin 384 Beer Basted Boar Ribs | Ragnar Thunderbrew @ 1426:46.8,52.4
[PRIEST] turnin 5625 Garments of the Light | Maxan Anvol @ 1426:47.3,52.2
accept 412 Operation Recombobulation | Razzle Sprysprocket @ 1426:45.9,49.4
accept 317 Stocking Jetsteam | Pilot Bellowfiz @ 1426:49.4,48.4
turnin 400 Tools for Steelgrill | Beldin Steelgrill @ 1426:50.4,49.1
accept 5541 Ammo for Rumbleshot | Loslor Rudge @ 1426:50.1,49.4
turnin 99158 Dawn in the Mountains | Father Gavin @ 1426:57.7,44.9
accept 99159 Finding Warmth | Father Gavin @ 1426:57.7,44.9
accept 95212 Never Saddle on Quality | Rudra Amberstill @ 1426:63.1,49.9
accept 433 The Public Servant | Senator Mehr Stonehallow @ 1426:68.7,56.0
accept 432 Those Blasted Troggs! | Foreman Stonebrow @ 1426:69.1,56.3
do 432 Those Blasted Troggs! | Kill 6 Rockjaw Skullthumpers for Foreman Stonebrow at the Gol'Bolar… @ 1426:70.3,57.1
turnin 432 Those Blasted Troggs! | Foreman Stonebrow @ 1426:69.1,56.3
do 433 The Public Servant | Kill 10 Rockjaw Bonesnappers for Senator Mehr Stonehallow at the… @ 1426:72.4,52.9
turnin 433 The Public Servant | Senator Mehr Stonehallow @ 1426:68.7,56.0
do 95212 Never Saddle on Quality | Collect 6 Pristine Leopard Pelts and deliver them to Amberstill Ranch. @ 1426:74.8,56.8
turnin 95212 Never Saddle on Quality | Rudra Amberstill @ 1426:63.1,49.9
do 99159 Finding Warmth | Collect 14 pieces of firewood. @ 1426:56.0,52.2
turnin 99159 Finding Warmth | Father Gavin @ 1426:57.7,44.9
accept 99160 Rime's Wrath | Father Gavin @ 1426:57.7,44.9
accept 99162 Treacherous Cold | Father Gavin @ 1426:57.7,44.9
do 99160 Rime's Wrath | Destroy 10 minor ice elementals. @ 1426:55.6,44.6
turnin 99160 Rime's Wrath | Father Gavin @ 1426:57.7,44.9
accept 99161 Rime's Wrath | Father Gavin @ 1426:57.7,44.9
do 99161 Rime's Wrath | Kill Avala and retrieve its core. @ 1426:58.3,42.1
turnin 99161 Rime's Wrath | Father Gavin @ 1426:57.7,44.9
accept 8827 Winter's Presents | Wonderform Operator @ 1426:53.2,35.6
accept 98326 Frosthowl | Gretta Ganter @ 1426:31.5,44.6
accept 310 Bitter Rivals | Marleth Barleybrew @ 1426:30.2,45.5
accept 315 The Perfect Stout | Rejold Barleybrew @ 1426:30.2,45.7
accept 312 Tundra MacGrann's Stolen Stash | Tundra MacGrann @ 1426:34.6,51.6
do 312 Tundra MacGrann's Stolen Stash | Retrieve Tundra MacGrann's dried meats from the stolen meat locker in… @ 1426:38.5,53.9
turnin 312 Tundra MacGrann's Stolen Stash | Tundra MacGrann @ 1426:34.6,51.6
do 98326 Frosthowl | Slay Frosthowl and collect the Sack of Fish for Gretta Ganter in… @ 1426:39.3,48.8
do 98321 Flintfire's Shipment | Collect 8 Flintfire Shipments from the Grizzled Den for Tongus… @ 1426:41.1,47.2
do 98319 Secure the Mountain | Find Mountaineer Cornelius in the Grizzled Den for Mountaineer… @ 1426:43.0,49.6
turnin 98321 Flintfire's Shipment | Tognus Flintfire @ 1426:45.3,51.9
turnin 310 Bitter Rivals | Unguarded Thunder Ale Barrel @ 1426:47.7,52.7
accept 311 Return to Marleth | Unguarded Thunder Ale Barrel @ 1426:47.7,52.7
accept 96408 A Visitor to Dun Morogh | Beldin Steelgrill @ 1426:50.4,49.1
turnin 98319 Secure the Mountain | Mountaineer Gretchen @ 1426:44.1,57.1
accept 98323 Secure the Mountain | Mountaineer Gretchen @ 1426:44.1,57.1
do 5541 Ammo for Rumbleshot | Bring Rumbleshot's Ammo to Hegnar Rumbleshot in Dun Morogh. @ 1426:44.1,57.0
do 317 Stocking Jetsteam | Gather 4 Chunks of Boar Meat and 2 Thick Bear Furs, and deliver them… @ 1426:44.0,55.6
turnin 98323 Secure the Mountain | Senir Whitebeard @ 1426:46.7,53.8
[WARRIOR] accept 1679 Muren Stormpike | Granis Swiftaxe @ 1426:47.4,52.6
[ROGUE] accept 2218 Road to Salvation | Hogral Bakkan @ 1426:47.6,52.6
[GNOME,PRIEST] accept 94824 Confounding Flash | Maxan Anvol @ 1426:47.3,52.2
[GNOME,MAGE] accept 1879 Speak with Bink | Magis Sparkmantle @ 1426:47.5,52.1
[DWARF,SHAMAN] accept 94449 Call of Fire | Eldrun Stormbreaker @ 1426:47.6,52.0
turnin 317 Stocking Jetsteam | Pilot Bellowfiz @ 1426:49.4,48.4
accept 318 Evershine | Pilot Bellowfiz @ 1426:49.4,48.4
turnin 98326 Frosthowl | Gretta Ganter @ 1426:31.5,44.6
turnin 311 Return to Marleth | Marleth Barleybrew @ 1426:30.2,45.5
turnin 318 Evershine | Rejold Barleybrew @ 1426:30.2,45.7
accept 319 A Favor for Evershine | Rejold Barleybrew @ 1426:30.2,45.7
do 412 Operation Recombobulation | Bring Razzle Sprysprocket in Kharanos 8 Restabilization Cogs and 8… @ 1426:26.0,40.8
turnin 412 Operation Recombobulation | Razzle Sprysprocket @ 1426:45.9,49.4
do 319 A Favor for Evershine | Kill 6 Ice Claw Bears, 8 Elder Crag Boars, and 8 Snow Leopards, and… @ 1426:40.5,47.2
turnin 319 A Favor for Evershine | Rejold Barleybrew @ 1426:30.2,45.7
accept 320 Return to Bellowfiz | Rejold Barleybrew @ 1426:30.2,45.7
turnin 320 Return to Bellowfiz | Pilot Bellowfiz @ 1426:49.4,48.4
turnin 96408 A Visitor to Dun Morogh | Earthseer Farsen @ 1426:64.9,58.5
accept 96392 Farsen's Watch | Earthseer Farsen @ 1426:64.9,58.5
do 96392 Farsen's Watch | Speak with Earthseer Farsen and ask him to lend you his far sight to… @ 1426:64.9,58.5
turnin 96392 Farsen's Watch | Earthseer Farsen @ 1426:64.9,58.5
accept 96390 Nip 'Em in the Bud | Earthseer Farsen @ 1426:64.9,58.5
do 99162 Treacherous Cold | Collect the rifles of fallen mountaineers. @ 1426:59.9,50.1
turnin 99162 Treacherous Cold | Father Gavin @ 1426:57.7,44.9
turnin 5541 Ammo for Rumbleshot | Hegnar Rumbleshot @ 1426:40.7,65.1
[DWARF,HUNTER] accept 6074 The Hunter's Path | Thorgas Grimson @ 1426:29.2,67.5
[SHAMAN] turnin 96243 Call of Earth | Teo Hammerstorm @ 1426:28.8,66.2
[DWARF,HUNTER] turnin 6074 The Hunter's Path | Grif Wildheart @ 1426:45.8,53.0
do 315 The Perfect Stout | Bring 6 Shimmerweeds to Rejold Barleybrew in the Brewnall Village. @ 1426:42.0,36.0
turnin 315 The Perfect Stout | Rejold Barleybrew @ 1426:30.2,45.7
accept 413 Shimmer Stout | Rejold Barleybrew @ 1426:30.2,45.7
accept 415 Rejold's New Brew | Pilot Bellowfiz @ 1426:46.0,51.7
turnin 415 Rejold's New Brew | Rejold Barleybrew @ 1426:30.2,45.7
accept 419 The Lost Pilot | Pilot Hammerfoot @ 1426:83.9,39.2
turnin 419 The Lost Pilot | A Dwarven Corpse @ 1426:79.7,36.2
accept 417 A Pilot's Revenge | A Dwarven Corpse @ 1426:79.7,36.2
do 417 A Pilot's Revenge | Kill Mangeclaw. @ 1426:78.3,37.8
turnin 417 A Pilot's Revenge | Pilot Hammerfoot @ 1426:83.9,39.2
[DWARF,SHAMAN] turnin 94449 Call of Fire | Bruegs Kindleborn @ 1426:87.9,44.8
[SHAMAN] accept 94465 Call of Fire | Bruegs Kindleborn @ 1426:87.9,44.8
turnin 413 Shimmer Stout | Mountaineer Barleybrew @ 1426:86.3,48.8
accept 414 Stout to Kadrell | Mountaineer Barleybrew @ 1426:86.3,48.8
do 96390 Nip 'Em in the Bud | Slay 10 Dark Iron Spies in Dun Morogh. @ 1426:77.4,61.3
turnin 96390 Nip 'Em in the Bud | Earthseer Farsen @ 1426:64.9,58.5
[DWARF,PALADIN] accept 2997 Tome of Divinity | Azar Stronghammer @ 1426:47.6,52.1
[ROGUE] note Class quests: Seek out SI: 7 (level 10)
[ROGUE] accept 2205 Seek out SI: 7 | Keryn Sylvius @ 1429:43.9,65.9
[ROGUE] turnin 2205 Seek out SI: 7 | Master Mathias Shaw @ 1453:78.3,70.7
[ROGUE] accept 2206 Snatch and Grab | Master Mathias Shaw @ 1453:78.3,70.7
[ROGUE] do 2206 Snatch and Grab | Find the Defias Dockmaster and recover the Shipping Schedule for… @ 1429:48.1,87.0
[ROGUE] turnin 2206 Snatch and Grab | Master Mathias Shaw @ 1453:78.3,70.7
[ROGUE] accept 2300 SI:7 | Keryn Sylvius @ 1429:43.9,65.9
[ROGUE] turnin 2300 SI:7 | Renzik "The Shiv" @ 1453:78.3,71.1
[SHAMAN] note Class quests: Earth Sapta (level 4)
[SHAMAN] accept 94472 Earth Sapta | Teo Hammerstorm @ 1426:28.8,66.2
[SHAMAN] turnin 94472 Earth Sapta | Teo Hammerstorm @ 1426:28.8,66.2
[ROGUE] note Class quests: Simple Subterfugin' (level 10)
[ROGUE] accept 2238 Simple Subterfugin' | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] turnin 2238 Simple Subterfugin' | Onin MacHammar @ 1426:25.2,44.5
[ROGUE] accept 2239 Onin's Report | Onin MacHammar @ 1426:25.2,44.5
[ROGUE] turnin 2239 Onin's Report | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] accept 2299 To Hulfdan! | Hogral Bakkan @ 1426:47.6,52.6
[ROGUE] turnin 2299 To Hulfdan! | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] accept 2298 Kingly Shakedown | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] turnin 2298 Kingly Shakedown | Renzik "The Shiv" @ 1453:78.3,71.1
[ROGUE] note Class quests: The Apple Falls (level 10)
[ROGUE] accept 2241 The Apple Falls | Jannok Breezesong @ 1438:56.4,60.1
[ROGUE] turnin 2241 The Apple Falls | Syurna @ 1457:37.0,21.9
[ROGUE] accept 2242 Destiny Calls | Syurna @ 1457:37.0,21.9
[ROGUE] turnin 2242 Destiny Calls | Syurna @ 1457:37.0,21.9
[ROGUE] accept 2259 Erion Shadewhisper | Jannok Breezesong @ 1438:56.4,60.1
[ROGUE] turnin 2259 Erion Shadewhisper | Erion Shadewhisper @ 1457:34.5,25.9
[ROGUE] accept 2260 Erion's Behest | Erion Shadewhisper @ 1457:34.5,25.9
[ROGUE] turnin 2260 Erion's Behest | Renzik "The Shiv" @ 1453:78.3,71.1
[DWARF,SHAMAN] note Class quests: Call of Fire (level 10)
[DWARF,SHAMAN] accept 94466 Call of Fire | Braldir Ashmantle @ 1432:32.2,66.0
[DWARF,SHAMAN] do 94466 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Braldir Ashmantle in Loch… @ 1432:35.5,80.1
[DWARF,SHAMAN] turnin 94466 Call of Fire | Braldir Ashmantle @ 1432:32.2,66.0
[DWARF,SHAMAN] accept 94467 Call of Fire | Braldir Ashmantle @ 1432:32.2,66.0
[DWARF,SHAMAN] do 94467 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[DWARF,SHAMAN] turnin 94467 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[DWARF,SHAMAN] accept 94468 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[DWARF,SHAMAN] turnin 94468 Call of Fire | Bruegs Kindleborn @ 1426:87.9,44.8
[DWARF,SHAMAN] accept 94473 Fire Sapta | Braldir Ashmantle @ 1432:32.2,66.0
[DWARF,SHAMAN] turnin 94473 Fire Sapta | Braldir Ashmantle @ 1432:32.2,66.0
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
[HUNTER] note Class quests: Taming the Beast (level 10)
[HUNTER] accept 94792 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[HUNTER] do 94792 Taming the Beast | Use the Taming Rod to tame a Rockhide Boar. Practice your skills… @ 1429:57.2,76.4
[HUNTER] turnin 94792 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[HUNTER] accept 94863 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[HUNTER] do 94863 Taming the Beast | Use the Taming Rod to tame a Gray Forest Wolf. Practice your skills… @ 1429:65.1,64.4
[HUNTER] turnin 94863 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[DWARF,HUNTER] accept 94864 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[DWARF,HUNTER] do 94864 Taming the Beast | Use the Taming Rod to tame a Young Forest Bear. Practice your skills… @ 1429:63.3,77.0
[DWARF,HUNTER] turnin 94864 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[DWARF,HUNTER] accept 94793 Training the Beast | Josephine Carson @ 1429:41.1,66.2
[DWARF,HUNTER] turnin 94793 Training the Beast | Isaac Chan @ 1429:41.8,66.4
[GNOME,PRIEST] note Class quests: Confounding Flash (level 10)
[GNOME,PRIEST] accept 94817 Confounding Flash | High Priestess Mims @ 1455:24.8,10.0
[GNOME,PRIEST] turnin 94817 Confounding Flash | High Priestess Mims @ 1455:24.8,10.0
[DWARF,PALADIN] note Class quests: Tome of Divinity (level 12)
[DWARF,PALADIN] accept 2999 Tome of Divinity | Brandur Ironhammer @ 1455:23.1,6.1
[DWARF,PALADIN] turnin 2999 Tome of Divinity | Tiza Battleforge @ 1455:27.6,12.2
[DWARF,PALADIN] note Class quests: Tome of Divinity (level 12)
[DWARF,PALADIN] accept 3000 Tome of Divinity | Lord Grayson Shadowbreaker @ 1453:48.4,50.2
[DWARF,PALADIN] turnin 3000 Tome of Divinity | Tiza Battleforge @ 1455:27.6,12.2
[DWARF,PRIEST] note Class quests: Desperate Prayer (level 10)
[DWARF,PRIEST] accept 5634 Desperate Prayer | Lariia @ 1457:40.4,88.7
[DWARF,PRIEST] turnin 5634 Desperate Prayer | High Priestess Laurena @ 1453:49.5,44.6
[DWARF,PRIEST] note Class quests: Desperate Prayer (level 10)
[DWARF,PRIEST] accept 5636 Desperate Prayer | Laurna Morninglight @ 1438:55.6,56.8
[DWARF,PRIEST] turnin 5636 Desperate Prayer | High Priestess Laurena @ 1453:49.5,44.6
[DWARF,PRIEST] note Class quests: Desperate Prayer (level 10)
[DWARF,PRIEST] accept 5637 Desperate Prayer | Priestess Josetta @ 1429:43.3,65.7
[DWARF,PRIEST] turnin 5637 Desperate Prayer | High Priestess Laurena @ 1453:49.5,44.6
[DWARF,PRIEST] note Class quests: Desperate Prayer (level 10)
[DWARF,PRIEST] accept 5638 Desperate Prayer | Nara Meideros @ 1453:35.7,63.2
[DWARF,PRIEST] turnin 5638 Desperate Prayer | High Priestess Laurena @ 1453:49.5,44.6
[DWARF,PRIEST] note Class quests: Desperate Prayer (level 10)
[DWARF,PRIEST] accept 5639 Desperate Prayer | High Priest Rohan @ 1455:24.7,8.2
[DWARF,PRIEST] turnin 5639 Desperate Prayer | High Priestess Laurena @ 1453:49.5,44.6
[WARLOCK] note Class quests: The Stolen Tome (level 1)
[WARLOCK] accept 1598 The Stolen Tome | Drusilla La Salle @ 1429:49.9,42.6
[WARLOCK] do 1598 The Stolen Tome | Retrieve the Powers of the Void for Drusilla La Salle. @ 1429:56.7,44.0
[WARLOCK] turnin 1598 The Stolen Tome | Drusilla La Salle @ 1429:49.9,42.6
[MAGE] note Class quests: Speak with Belann (level 10)
[MAGE] accept 93791 Speak with Belann | Anathamaas Aetherwind @ 2521:65.9,80.6
[MAGE] turnin 93791 Speak with Belann | Belann Windwood @ 2521:62.9,77.4
[MAGE] accept 93797 Boughs in the Wind | Belann Windwood @ 2521:62.9,77.4
[MAGE] turnin 93797 Boughs in the Wind | Belann Windwood @ 2521:62.9,77.4
[WARRIOR] note Class quests: A Warrior's Training (level 10)
[WARRIOR] accept 1638 A Warrior's Training | Lyria Du Lac @ 1429:41.1,65.8
[WARRIOR] turnin 1638 A Warrior's Training | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] accept 1639 Bartleby the Drunk | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] turnin 1639 Bartleby the Drunk | Bartleby @ 1453:76.8,52.5
[WARRIOR] accept 1640 Beat Bartleby | Bartleby @ 1453:76.8,52.5
[WARRIOR] turnin 1640 Beat Bartleby | Bartleby @ 1453:76.8,52.5
[WARRIOR] accept 1665 Bartleby's Mug | Bartleby @ 1453:76.8,52.5
[WARRIOR] turnin 1665 Bartleby's Mug | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] accept 1666 Marshal Haggard | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] turnin 1666 Marshal Haggard | Marshal Haggard @ 1429:84.6,69.4
[WARRIOR] accept 1667 Dead-tooth Jack | Marshal Haggard @ 1429:84.6,69.4
[WARRIOR] do 1667 Dead-tooth Jack | Retrieve Haggard's Badge from Dead-tooth Jack's camp, and return to… @ 1429:89.3,78.9
[WARRIOR] turnin 1667 Dead-tooth Jack | Marshal Haggard @ 1429:84.6,69.4
[DWARF,PALADIN] note Class quests: The Tome of Divinity (level 12)
[DWARF,PALADIN] accept 1645 The Tome of Divinity | Tiza Battleforge @ 1455:27.6,12.2
[DWARF,PALADIN] turnin 1645 The Tome of Divinity | Tiza Battleforge @ 1455:27.6,12.2
[WARRIOR] note Class quests: Vejrek (level 10)
[WARRIOR] accept 1678 Vejrek | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] do 1678 Vejrek | Bring Vejrek's Head to Muren Stormpike in Ironforge. @ 1426:27.8,58.0
[WARRIOR] turnin 1678 Vejrek | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] accept 1680 Tormus Deepforge | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] turnin 1680 Tormus Deepforge | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] accept 1681 Ironband's Compound | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] do 1681 Ironband's Compound | Bring a load of Umbral Ore to Tormus Deepforge in Ironforge. @ 1426:78.0,62.2
[WARRIOR] turnin 1681 Ironband's Compound | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] accept 1682 Grey Iron Weapons | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] turnin 1682 Grey Iron Weapons | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] note Class quests: Elanaria (level 10)
[WARRIOR] accept 1684 Elanaria | Kyra Windblade @ 1438:56.2,59.2
[WARRIOR] turnin 1684 Elanaria | Elanaria @ 1457:57.3,34.6
[WARRIOR] accept 1683 Vorlus Vilehoof | Elanaria @ 1457:57.3,34.6
[WARRIOR] do 1683 Vorlus Vilehoof | Bring the Horn of Vorlus to Elanaria in Darnassus. @ 1438:47.2,63.6
[WARRIOR] turnin 1683 Vorlus Vilehoof | Elanaria @ 1457:57.3,34.6
[WARRIOR] accept 1686 The Shade of Elura | Elanaria @ 1457:57.3,34.6
[WARRIOR] do 1686 The Shade of Elura | Bring 8 loads of Elunite Ore and the Medallion of Elura to Elanaria… @ 1439:32.2,44.4
[WARRIOR] turnin 1686 The Shade of Elura | Elanaria @ 1457:57.3,34.6
[WARRIOR] accept 1692 Smith Mathiel | Elanaria @ 1457:57.3,34.6
[WARRIOR] turnin 1692 Smith Mathiel | Mathiel @ 1457:59.5,45.4
[WARRIOR] accept 1693 Weapons of Elunite | Mathiel @ 1457:59.5,45.4
[WARRIOR] turnin 1693 Weapons of Elunite | Mathiel @ 1457:59.5,45.4
[WARLOCK] note Class quests: Gakin's Summons (level 10)
[WARLOCK] accept 1685 Gakin's Summons | Remen Marcot @ 1429:44.5,66.3
[WARLOCK] turnin 1685 Gakin's Summons | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] note Class quests: Surena Caledon (level 10)
[WARLOCK] accept 1688 Surena Caledon | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] do 1688 Surena Caledon | Retrieve Surena's Choker for Gakin the Darkbinder in Stormwind. @ 1429:71.0,80.8
[WARLOCK] turnin 1688 Surena Caledon | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] accept 1689 The Binding | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] turnin 1689 The Binding | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] note Class quests: The Slaughtered Lamb (level 10)
[WARLOCK] accept 1715 The Slaughtered Lamb | Lago Blackwrench @ 1455:47.6,9.3
[WARLOCK] turnin 1715 The Slaughtered Lamb | Gakin the Darkbinder @ 1453:39.2,85.2
[DWARF,PALADIN] note Class quests: The Symbol of Life (level 12)
[DWARF,PALADIN] accept 1789 The Symbol of Life | Tiza Battleforge @ 1455:27.6,12.2
[DWARF,PALADIN] turnin 1789 The Symbol of Life | Tiza Battleforge @ 1455:27.6,12.2
[GNOME,MAGE] note Class quests: Speak with Jennea (level 10)
[GNOME,MAGE] accept 1860 Speak with Jennea | Zaldimar Wefhellt @ 1429:43.2,66.2
[GNOME,MAGE] turnin 1860 Speak with Jennea | Jennea Cannon @ 1453:49.6,85.8
[GNOME,MAGE] accept 1861 Mirror Lake | Jennea Cannon @ 1453:49.6,85.8
[GNOME,MAGE] turnin 1861 Mirror Lake | Jennea Cannon @ 1453:49.6,85.8
[GNOME,MAGE] note Class quests: Mage-tastic Gizmonitor (level 10)
[GNOME,MAGE] accept 1880 Mage-tastic Gizmonitor | Bink @ 1455:27.2,8.3
[GNOME,MAGE] do 1880 Mage-tastic Gizmonitor | Bring Bink her Mage-tastic Gizmonitor. @ 1426:27.7,36.4
[GNOME,MAGE] turnin 1880 Mage-tastic Gizmonitor | Bink @ 1455:27.2,8.3
[MAGE] note Class quests: Speak with Un'thuwa (level 10)
[MAGE] accept 1883 Speak with Un'thuwa | Uthel'nay @ 1454:39.2,86.3
[MAGE] turnin 1883 Speak with Un'thuwa | Un'Thuwa @ 1411:56.3,75.1
[DWARF,HUNTER] note Class quests: Taming the Beast (level 10)
[DWARF,HUNTER] accept 6064 Taming the Beast | Grif Wildheart @ 1426:45.8,53.0
[DWARF,HUNTER] turnin 6064 Taming the Beast | Grif Wildheart @ 1426:45.8,53.0
[DWARF,HUNTER] accept 6084 Taming the Beast | Grif Wildheart @ 1426:45.8,53.0
[DWARF,HUNTER] turnin 6084 Taming the Beast | Grif Wildheart @ 1426:45.8,53.0
[DWARF,HUNTER] accept 6085 Taming the Beast | Grif Wildheart @ 1426:45.8,53.0
[DWARF,HUNTER] turnin 6085 Taming the Beast | Grif Wildheart @ 1426:45.8,53.0
[DWARF,HUNTER] accept 6086 Training the Beast | Grif Wildheart @ 1426:45.8,53.0
[DWARF,HUNTER] turnin 6086 Training the Beast | Belia Thundergranite @ 1455:70.9,85.8
note Travel to Ironforge
learnflight 6 Learn the flight point: Ironforge, Dun Morogh @ 1455:55.9,47.9
turnin 8827 Winter's Presents | Greatfather Winter @ 1455:33.2,65.4
accept 8803 A Festive Gift | Festive Gift @ 1455:34.0,65.9
turnin 8803 A Festive Gift | Festive Gift @ 1455:34.0,65.9
accept 2039 Find Bingles | Gnoarn @ 1455:69.2,50.5
[ROGUE] turnin 2218 Road to Salvation | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] accept 2238 Simple Subterfugin' | Hulfdan Blackbeard @ 1455:52.0,14.8
[WARLOCK] accept 1715 The Slaughtered Lamb | Lago Blackwrench @ 1455:47.6,9.3
[DWARF,PALADIN] turnin 2997 Tome of Divinity | Tiza Battleforge @ 1455:27.6,12.2
[GNOME,PRIEST] turnin 94824 Confounding Flash | High Priestess Mims @ 1455:24.8,10.0
[DWARF,PRIEST] accept 5639 Desperate Prayer | High Priest Rohan @ 1455:24.7,8.2
[GNOME,MAGE] turnin 1879 Speak with Bink | Bink @ 1455:27.2,8.3
[WARRIOR] turnin 1679 Muren Stormpike | Muren Stormpike @ 1455:70.8,90.3
note Travel to Loch Modan
learnflight 8 Learn the flight point: Thelsamar, Loch Modan @ 1432:33.9,50.8
[SHAMAN] turnin 94465 Call of Fire | Braldir Ashmantle @ 1432:32.2,66.0
[DWARF,SHAMAN] accept 94466 Call of Fire | Braldir Ashmantle @ 1432:32.2,66.0
accept 267 The Trogg Threat | Captain Rugelfuss @ 1432:23.2,73.7
accept 224 In Defense of the King's Lands | Mountaineer Cobbleflint @ 1432:22.1,73.1
do 224 In Defense of the King's Lands | Mountaineer Cobbleflint of the southern guard tower wants you to kill… @ 1432:32.4,72.4
do 267 The Trogg Threat | Bring 8 Trogg Stone Teeth to Captain Rugelfuss in the southern guard… @ 1432:35.0,76.3
[DWARF,SHAMAN] do 94466 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Braldir Ashmantle in Loch… @ 1432:35.5,80.1
turnin 267 The Trogg Threat | Captain Rugelfuss @ 1432:23.2,73.7
turnin 224 In Defense of the King's Lands | Mountaineer Cobbleflint @ 1432:22.1,73.1
accept 237 In Defense of the King's Lands | Mountaineer Gravelgaw @ 1432:23.5,76.4
[DWARF,SHAMAN] turnin 94466 Call of Fire | Braldir Ashmantle @ 1432:32.2,66.0
[DWARF,SHAMAN] accept 94467 Call of Fire | Braldir Ashmantle @ 1432:32.2,66.0
[DWARF,SHAMAN] do 94467 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[DWARF,SHAMAN] turnin 94467 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[DWARF,SHAMAN] accept 94468 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
turnin 414 Stout to Kadrell | Mountaineer Kadrell @ 1432:34.2,47.8
accept 416 Rat Catching | Mountaineer Kadrell @ 1432:34.2,47.8
accept 1339 Mountaineer Stormpike's Task | Mountaineer Kadrell @ 1432:34.2,47.8
accept 6387 Honor Students | Brock Stoneseeker @ 1432:37.0,47.8
turnin 6387 Honor Students | Thorgrum Borrelson @ 1432:33.9,51.0
turnin 2039 Find Bingles | Bingles Blastenheimer @ 1432:63.6,47.9
accept 2038 Bingles' Missing Supplies | Bingles Blastenheimer @ 1432:63.6,47.9
accept 298 Excavation Progress Report | Prospector Ironband @ 1432:65.9,65.6
accept 86758 Twisting the Knife | Marek Ironheart @ 1432:81.8,61.7
accept 257 A Hunter's Boast | Daryl the Youngling @ 1432:83.5,65.5
do 257 A Hunter's Boast | Kill 6 Mountain Buzzards and return to Daryl the Youngling in the… @ 1432:75.8,70.5
turnin 257 A Hunter's Boast | Daryl the Youngling @ 1432:83.5,65.5
turnin 298 Excavation Progress Report | Jern Hornhelm @ 1432:37.2,47.4
turnin 1339 Mountaineer Stormpike's Task | Mountaineer Stormpike @ 1432:24.8,18.4
accept 307 Filthy Paws | Mountaineer Stormpike @ 1432:24.8,18.4
do 416 Rat Catching | Bring 12 Tunnel Rat Ears to Mountaineer Kadrell in Thelsamar. @ 1432:35.5,23.9
do 307 Filthy Paws | Go to the Silver Stream Mine and collect 4 loads of Miners' Gear. @ 1432:35.3,24.4
turnin 307 Filthy Paws | Mountaineer Stormpike @ 1432:24.8,18.4
turnin 416 Rat Catching | Mountaineer Kadrell @ 1432:34.2,47.8
accept 86585 Banner of the Fallen | Mountaineer Ylva @ 1432:31.8,86.4
do 86585 Banner of the Fallen | Raise the standard of Ironforge, call out the trogg Headsplitter and… @ 1432:31.8,86.2
do 237 In Defense of the King's Lands | Mountaineer Gravelgaw in the southern guard tower wants you to kill… @ 1432:34.8,82.4
turnin 237 In Defense of the King's Lands | Mountaineer Gravelgaw @ 1432:23.5,76.4
accept 263 In Defense of the King's Lands | Mountaineer Wallbang @ 1432:23.5,74.5
turnin 86585 Banner of the Fallen | Captain Rugelfuss @ 1432:23.2,73.7
do 263 In Defense of the King's Lands | Mountaineer Wallbang in the southern guard tower wants you to kill 10… @ 1432:38.1,87.7
turnin 263 In Defense of the King's Lands | Mountaineer Wallbang @ 1432:23.5,74.5
accept 217 In Defense of the King's Lands | Captain Rugelfuss @ 1432:23.2,73.7
do 217 In Defense of the King's Lands | Kill the Trogg leader, Grawmug, and his two guards, Gnasher and… @ 1432:34.6,90.5
turnin 217 In Defense of the King's Lands | Captain Rugelfuss @ 1432:23.2,73.7
accept 436 Ironband's Excavation | Jern Hornhelm @ 1432:37.2,47.4
turnin 436 Ironband's Excavation | Magmar Fellhew @ 1432:64.9,66.7
accept 297 Gathering Idols | Magmar Fellhew @ 1432:64.9,66.7
do 297 Gathering Idols | Bring Magmar Fellhew 8 Carved Stone Idols. @ 1432:70.6,64.8
turnin 297 Gathering Idols | Magmar Fellhew @ 1432:64.9,66.7
accept 258 A Hunter's Challenge | Daryl the Youngling @ 1432:83.5,65.5
do 86758 Twisting the Knife | Find and defeat the crocolisk Daggerfang and bring back Marek's knife. @ 1432:62.9,46.9
do 258 A Hunter's Challenge | Kill 5 Elder Mountain Boars and return to Daryl the Youngling in the… @ 1432:64.9,38.8
turnin 86758 Twisting the Knife | Marek Ironheart @ 1432:81.8,61.7
turnin 258 A Hunter's Challenge | Daryl the Youngling @ 1432:83.5,65.5
do 2038 Bingles' Missing Supplies | Find and return Bingles' supplies: @ 1432:51.8,24.1
turnin 2038 Bingles' Missing Supplies | Bingles Blastenheimer @ 1432:63.6,47.9
note Next: the Alliance 14-60 guide
]==] },
    { name = "Night Elf 1-14 (Shadowglen)", text = [==[
learnflight 27 Learn the flight point: Rut'theran Village, Teldrassil @ 1438:58.4,93.9
accept 456 The Balance of Nature | Conservator Ilthalaine @ 1438:58.7,44.3
accept 458 The Woodland Protector | Melithar Staghelm @ 1438:59.9,42.5
turnin 458 The Woodland Protector | Tarindrella @ 1438:57.8,45.2
accept 459 The Woodland Protector | Tarindrella @ 1438:57.8,45.2
accept 97977 Nature's Call | Tarindrella @ 1438:57.8,45.2
accept 2159 Dolanaar Delivery | Porthannius @ 1438:61.2,47.6
do 456 The Balance of Nature | Kill 7 Young Nightsabers and 4 Young Thistle Boars and return to… @ 1438:61.3,43.7
accept 4495 A Good Friend | Dirania Silvershine @ 1438:60.9,42.0
turnin 456 The Balance of Nature | Conservator Ilthalaine @ 1438:58.7,44.3
accept 457 The Balance of Nature | Conservator Ilthalaine @ 1438:58.7,44.3
[WARRIOR] accept 3116 Simple Sigil | Conservator Ilthalaine @ 1438:58.7,44.3
[HUNTER] accept 3117 Etched Sigil | Conservator Ilthalaine @ 1438:58.7,44.3
[ROGUE] accept 3118 Encrypted Sigil | Conservator Ilthalaine @ 1438:58.7,44.3
[PRIEST] accept 3119 Hallowed Sigil | Conservator Ilthalaine @ 1438:58.7,44.3
[DRUID] accept 3120 Verdant Sigil | Conservator Ilthalaine @ 1438:58.7,44.3
[HUNTER] turnin 3117 Etched Sigil | Ayanna Everstride @ 1438:58.7,40.5
[DRUID] turnin 3120 Verdant Sigil | Mardant Strongoak @ 1438:58.6,40.3
[PRIEST] turnin 3119 Hallowed Sigil | Shanda @ 1438:59.2,40.4
[ROGUE] turnin 3118 Encrypted Sigil | Frahun Shadewhisper @ 1438:59.6,38.7
[WARRIOR] turnin 3116 Simple Sigil | Alyissia @ 1438:59.6,38.4
do 457 The Balance of Nature | Conservator Ilthalaine needs you to kill 7 Mangy Nightsabers and 7… @ 1438:60.8,35.7
turnin 4495 A Good Friend | Iverron @ 1438:54.6,33.0
accept 3519 A Friend in Need | Iverron @ 1438:54.6,33.0
accept 916 Webwood Venom | Gilshalan Windwalker @ 1438:57.8,41.6
turnin 457 The Balance of Nature | Conservator Ilthalaine @ 1438:58.7,44.3
turnin 3519 A Friend in Need | Dirania Silvershine @ 1438:60.9,42.0
accept 3521 Iverron's Antidote | Dirania Silvershine @ 1438:60.9,42.0
do 459 The Woodland Protector | Collect 8 Fel Moss and bring them to Tarindrella. @ 1438:54.9,43.5
turnin 459 The Woodland Protector | Tarindrella @ 1438:57.8,45.2
accept 488 Zenn's Bidding | Zenn Foulhoof @ 1438:60.4,56.2
accept 96606 The Great Outdoors | Lyreena Duskblade @ 1438:57.6,56.6
do 96606 The Great Outdoors | Sit near Lyreena's Basic Campfire and wait until you receive the… @ 1438:57.7,56.7
turnin 96606 The Great Outdoors | Lyreena Duskblade @ 1438:57.6,56.6
accept 96634 Camping 101: Cooking | Lyreena Duskblade @ 1438:57.6,56.6
accept 475 A Troubling Breeze | Athridas Bearmantle @ 1438:56.0,57.3
accept 997 Denalan's Earth | Syral Bladeleaf @ 1438:56.1,57.7
accept 87288 Soft Saber Pelts | Aldia @ 1438:55.5,57.1
accept 932 Twisted Hatred | Tallonkai Swiftroot @ 1438:55.6,57.0
accept 2438 The Emerald Dreamcatcher | Tallonkai Swiftroot @ 1438:55.6,57.0
turnin 2159 Dolanaar Delivery | Innkeeper Keldamyr @ 1438:55.6,59.8
do 96634 Camping 101: Cooking | Speak with Zarrin in Dolanaar to learn to become a cook. @ 1438:57.1,61.3
turnin 96634 Camping 101: Cooking | Zarrin @ 1438:57.1,61.3
turnin 997 Denalan's Earth | Denalan @ 1438:60.9,68.5
accept 919 Timberling Sprouts | Denalan @ 1438:60.9,68.5
accept 99046 The Lost Runner | Sentinel Kyra Starsong @ 1438:56.0,59.5
accept 487 The Road to Darnassus | Moon Priestess Amara @ 1438:54.6,58.5
do 87288 Soft Saber Pelts | Bring 6 Soft Nightsaber Pelts to Aldria. @ 1438:52.9,58.5
do 488 Zenn's Bidding | Bring Zenn Foulhoof outside of Dolanaar 3 Nightsaber Fangs, 3 Strigid… @ 1438:51.8,58.5
turnin 87288 Soft Saber Pelts | Aldia @ 1438:55.5,57.1
turnin 488 Zenn's Bidding | Zenn Foulhoof @ 1438:60.4,56.2
accept 489 Seek Redemption! | Syral Bladeleaf @ 1438:56.1,57.7
turnin 475 A Troubling Breeze | Gaerolas Talvethren @ 1438:66.3,58.5
accept 476 Gnarlpine Corruption | Gaerolas Talvethren @ 1438:66.3,58.5
do 2438 The Emerald Dreamcatcher | Bring the Emerald Dreamcatcher to Tallonkai Swiftroot in Dolanaar. @ 1438:68.0,59.6
turnin 476 Gnarlpine Corruption | Athridas Bearmantle @ 1438:56.0,57.3
accept 483 The Relics of Wakening | Athridas Bearmantle @ 1438:56.0,57.3
turnin 2438 The Emerald Dreamcatcher | Tallonkai Swiftroot @ 1438:55.6,57.0
accept 2459 Ferocitas the Dream Eater | Tallonkai Swiftroot @ 1438:55.6,57.0
accept 98391 The Sisterhood of Elune | Laurna Morninglight @ 1438:55.6,56.8
accept 99053 Escaping Ban'ethil | Sentinel Lynessa Duskblossom @ 1438:45.5,59.2
accept 2541 The Sleeping Druid | Oben Rageclaw @ 1438:44.9,61.6
do 483 The Relics of Wakening | Retrieve the Relics of Wakening and bring them to Athridas Bearmantle… @ 1438:44.4,60.7
do 2541 The Sleeping Druid | Bring a Shaman Voodoo Charm to Oben Rageclaw in the Ban'ethil Barrow… @ 1438:44.5,60.5
turnin 2541 The Sleeping Druid | Oben Rageclaw @ 1438:44.9,61.6
turnin 483 The Relics of Wakening | Athridas Bearmantle @ 1438:56.0,57.3
do 489 Seek Redemption! | Collect 3 Fel Cones and give them to Zenn Foulhoof outside of… @ 1438:54.0,65.3
do 919 Timberling Sprouts | Bring 12 Timberling Sprouts to Denalan at Lake Al'Ameth. @ 1438:55.1,69.9
turnin 919 Timberling Sprouts | Denalan @ 1438:60.9,68.5
turnin 489 Seek Redemption! | Zenn Foulhoof @ 1438:60.4,56.2
[PRIEST] accept 5622 In Favor of Elune | Shanda @ 1438:59.2,40.4
do 97977 Nature's Call | Collect 4 Gnarlpine Totems and bring them to Tarindrella. @ 1438:55.1,39.7
turnin 97977 Nature's Call | Tarindrella @ 1438:57.8,45.2
[PRIEST] turnin 5622 In Favor of Elune | Laurna Morninglight @ 1438:55.6,56.8
[PRIEST] accept 5621 Garments of the Moon | Laurna Morninglight @ 1438:55.6,56.8
accept 486 Ursal the Mauler | Athridas Bearmantle @ 1438:56.0,57.3
[PRIEST] do 5621 Garments of the Moon | Find Sentinel Shaya and heal her wounds using Lesser Heal (Rank 2)… @ 1438:57.2,63.5
[PRIEST] turnin 5621 Garments of the Moon | Laurna Morninglight @ 1438:55.6,56.8
do 932 Twisted Hatred | Kill Lord Melenas and bring his head to Tallonkai Swiftroot in… @ 1438:51.3,50.2
turnin 932 Twisted Hatred | Tallonkai Swiftroot @ 1438:55.6,57.0
accept 98403 Twisted Hatred | Tallonkai Swiftroot @ 1438:55.6,57.0
turnin 98403 Twisted Hatred | Tallonkai Swiftroot @ 1438:55.6,57.0
do 487 The Road to Darnassus | Slay 6 Gnarlpine Ambushers and return to Sentinel Amara Nightwalker… @ 1438:46.5,53.4
do 99053 Escaping Ban'ethil | Help Sentinel Lynessa Duskblossom escape Ban'ethil Barrow Den, and… @ 1438:43.1,51.6
turnin 487 The Road to Darnassus | Moon Priestess Amara @ 1438:54.6,58.5
turnin 99053 Escaping Ban'ethil | Sentinel Kyra Starsong @ 1438:56.0,59.5
accept 930 The Glowing Fruit | Strange Fruited Plant @ 1438:42.6,76.2
do 486 Ursal the Mauler | Kill Ursal the Mauler and return to Athridas Bearmantle in Dolanaar. @ 1438:38.8,79.8
turnin 930 The Glowing Fruit | Denalan @ 1438:60.9,68.5
turnin 486 Ursal the Mauler | Athridas Bearmantle @ 1438:56.0,57.3
do 2459 Ferocitas the Dream Eater | Tallonkai Swiftroot in Dolanaar wants you to kill 7 Gnarlpine Mystics… @ 1438:68.6,52.3
turnin 2459 Ferocitas the Dream Eater | Tallonkai Swiftroot @ 1438:55.6,57.0
turnin 99046 The Lost Runner | Sentinel Eralya Leafshadow @ 1438:37.5,36.8
accept 99047 Not Dead Yet | Sentinel Eralya Leafshadow @ 1438:37.5,36.8
accept 937 The Enchanted Glade | Sentinel Arynia Cloudsbreak @ 1438:38.3,34.4
accept 931 The Shimmering Frond | Strange Fronded Plant @ 1438:34.6,28.8
do 937 The Enchanted Glade | Acquire 6 Bloodfeather Belts and bring them to Sentinel Arynia… @ 1438:34.8,35.0
turnin 937 The Enchanted Glade | Sentinel Arynia Cloudsbreak @ 1438:38.3,34.4
accept 98392 Darkness in the Glade | Sentinel Arynia Cloudsbreak @ 1438:38.3,34.4
do 98392 Darkness in the Glade | Collect Hatescreech's Amulet, Windmistress Gaedress' Amulet, and… @ 1438:33.2,36.1
turnin 98392 Darkness in the Glade | Sentinel Arynia Cloudsbreak @ 1438:38.3,34.4
[HUNTER] accept 6072 The Hunter's Path | Ayanna Everstride @ 1438:58.7,40.5
do 3521 Iverron's Antidote | Collect 7 Hyacinth Mushrooms, 4 Moonpetal Lilies, and 1 Webwood Ichor… @ 1438:57.2,35.1
turnin 3521 Iverron's Antidote | Dirania Silvershine @ 1438:60.9,42.0
accept 3522 Iverron's Antidote | Dirania Silvershine @ 1438:60.9,42.0
turnin 3522 Iverron's Antidote | Iverron @ 1438:54.6,33.0
do 916 Webwood Venom | Bring 10 Webwood Venom Sacs to Gilshalan Windwalker at Aldrassil. @ 1438:56.9,28.2
turnin 916 Webwood Venom | Gilshalan Windwalker @ 1438:57.8,41.6
accept 917 Webwood Egg | Gilshalan Windwalker @ 1438:57.8,41.6
[PRIEST] accept 5629 Returning Home | Laurna Morninglight @ 1438:55.6,56.8
turnin 99047 Not Dead Yet | Byancie @ 1438:55.3,56.8
[WARRIOR] accept 1684 Elanaria | Kyra Windblade @ 1438:56.2,59.2
[HUNTER] turnin 6072 The Hunter's Path | Dazalar @ 1438:56.7,59.5
[ROGUE] accept 2241 The Apple Falls | Jannok Breezesong @ 1438:56.4,60.1
[DRUID] accept 5923 Heeding the Call | Kal @ 1438:56.0,61.6
turnin 931 The Shimmering Frond | Denalan @ 1438:60.9,68.5
accept 2399 The Sprouted Fronds | Sprouted Frond @ 1438:60.8,68.6
turnin 2399 The Sprouted Fronds | Sprouted Frond @ 1438:60.8,68.6
do 917 Webwood Egg | Bring a Webwood Egg to Gilshalan in Aldrassil. @ 1438:56.8,26.5
turnin 917 Webwood Egg | Gilshalan Windwalker @ 1438:57.8,41.6
accept 920 Tenaron's Summons | Gilshalan Windwalker @ 1438:57.8,41.6
turnin 920 Tenaron's Summons | Tenaron Stormgrip @ 1438:59.1,39.5
[ROGUE] note Class quests: Seek out SI: 7 (level 10)
[ROGUE] accept 2205 Seek out SI: 7 | Keryn Sylvius @ 1429:43.9,65.9
[ROGUE] turnin 2205 Seek out SI: 7 | Master Mathias Shaw @ 1453:78.3,70.7
[ROGUE] accept 2206 Snatch and Grab | Master Mathias Shaw @ 1453:78.3,70.7
[ROGUE] do 2206 Snatch and Grab | Find the Defias Dockmaster and recover the Shipping Schedule for… @ 1429:48.1,87.0
[ROGUE] turnin 2206 Snatch and Grab | Master Mathias Shaw @ 1453:78.3,70.7
[ROGUE] accept 2300 SI:7 | Keryn Sylvius @ 1429:43.9,65.9
[ROGUE] turnin 2300 SI:7 | Renzik "The Shiv" @ 1453:78.3,71.1
[ROGUE] note Class quests: Road to Salvation (level 10)
[ROGUE] accept 2218 Road to Salvation | Hogral Bakkan @ 1426:47.6,52.6
[ROGUE] turnin 2218 Road to Salvation | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] accept 2238 Simple Subterfugin' | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] turnin 2238 Simple Subterfugin' | Onin MacHammar @ 1426:25.2,44.5
[ROGUE] accept 2239 Onin's Report | Onin MacHammar @ 1426:25.2,44.5
[ROGUE] turnin 2239 Onin's Report | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] accept 2299 To Hulfdan! | Hogral Bakkan @ 1426:47.6,52.6
[ROGUE] turnin 2299 To Hulfdan! | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] accept 2298 Kingly Shakedown | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] turnin 2298 Kingly Shakedown | Renzik "The Shiv" @ 1453:78.3,71.1
[ROGUE] note Class quests: Destiny Calls (level 10)
[ROGUE] accept 2242 Destiny Calls | Syurna @ 1457:37.0,21.9
[ROGUE] turnin 2242 Destiny Calls | Syurna @ 1457:37.0,21.9
[ROGUE] accept 2259 Erion Shadewhisper | Jannok Breezesong @ 1438:56.4,60.1
[ROGUE] turnin 2259 Erion Shadewhisper | Erion Shadewhisper @ 1457:34.5,25.9
[ROGUE] accept 2260 Erion's Behest | Erion Shadewhisper @ 1457:34.5,25.9
[ROGUE] turnin 2260 Erion's Behest | Renzik "The Shiv" @ 1453:78.3,71.1
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 94465 Call of Fire | Bruegs Kindleborn @ 1426:87.9,44.8
[SHAMAN] turnin 94465 Call of Fire | Braldir Ashmantle @ 1432:32.2,66.0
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
[HUNTER] note Class quests: Taming the Beast (level 10)
[HUNTER] accept 94792 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[HUNTER] do 94792 Taming the Beast | Use the Taming Rod to tame a Rockhide Boar. Practice your skills… @ 1429:57.2,76.4
[HUNTER] turnin 94792 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[HUNTER] accept 94863 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[HUNTER] do 94863 Taming the Beast | Use the Taming Rod to tame a Gray Forest Wolf. Practice your skills… @ 1429:65.1,64.4
[HUNTER] turnin 94863 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[HUNTER] accept 94864 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[HUNTER] do 94864 Taming the Beast | Use the Taming Rod to tame a Young Forest Bear. Practice your skills… @ 1429:63.3,77.0
[HUNTER] turnin 94864 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[HUNTER] accept 94793 Training the Beast | Josephine Carson @ 1429:41.1,66.2
[HUNTER] turnin 94793 Training the Beast | Isaac Chan @ 1429:41.8,66.4
[PRIEST] note Class quests: Returning Home (level 10)
[PRIEST] accept 5628 Returning Home | Priestess Josetta @ 1429:43.3,65.7
[PRIEST] turnin 5628 Returning Home | Priestess Alathea @ 1457:39.5,81.2
[PRIEST] accept 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[PRIEST] turnin 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[PRIEST] note Class quests: Stars of Elune (level 10)
[PRIEST] accept 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[PRIEST] turnin 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[PRIEST] note Class quests: Returning Home (level 10)
[PRIEST] accept 5630 Returning Home | Maxan Anvol @ 1426:47.3,52.2
[PRIEST] turnin 5630 Returning Home | Priestess Alathea @ 1457:39.5,81.2
[PRIEST] accept 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[PRIEST] turnin 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[PRIEST] note Class quests: Returning Home (level 10)
[PRIEST] accept 5631 Returning Home | Brother Joshua @ 1453:49.5,45.2
[PRIEST] turnin 5631 Returning Home | Priestess Alathea @ 1457:39.5,81.2
[PRIEST] accept 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[PRIEST] turnin 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[PRIEST] note Class quests: Returning Home (level 10)
[PRIEST] accept 5632 Returning Home | Nara Meideros @ 1453:35.7,63.2
[PRIEST] turnin 5632 Returning Home | Priestess Alathea @ 1457:39.5,81.2
[PRIEST] accept 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[PRIEST] turnin 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[PRIEST] note Class quests: Returning Home (level 10)
[PRIEST] accept 5633 Returning Home | Braenna Flintcrag @ 1455:24.4,9.2
[PRIEST] turnin 5633 Returning Home | Priestess Alathea @ 1457:39.5,81.2
[PRIEST] accept 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[PRIEST] turnin 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[WARLOCK] note Class quests: The Stolen Tome (level 1)
[WARLOCK] accept 1598 The Stolen Tome | Drusilla La Salle @ 1429:49.9,42.6
[WARLOCK] do 1598 The Stolen Tome | Retrieve the Powers of the Void for Drusilla La Salle. @ 1429:56.7,44.0
[WARLOCK] turnin 1598 The Stolen Tome | Drusilla La Salle @ 1429:49.9,42.6
[WARLOCK] note Class quests: Beginnings (level 1)
[WARLOCK] accept 1599 Beginnings | Alamar Grimm @ 1426:28.6,66.1
[WARLOCK] do 1599 Beginnings | Bring 3 Feather Charms to Alamar Grimm in Anvilmar. @ 1426:30.4,80.9
[WARLOCK] turnin 1599 Beginnings | Alamar Grimm @ 1426:28.6,66.1
[MAGE] note Class quests: Speak with Belann (level 10)
[MAGE] accept 93791 Speak with Belann | Anathamaas Aetherwind @ 2521:65.9,80.6
[MAGE] turnin 93791 Speak with Belann | Belann Windwood @ 2521:62.9,77.4
[MAGE] accept 93797 Boughs in the Wind | Belann Windwood @ 2521:62.9,77.4
[MAGE] turnin 93797 Boughs in the Wind | Belann Windwood @ 2521:62.9,77.4
[WARRIOR] note Class quests: A Warrior's Training (level 10)
[WARRIOR] accept 1638 A Warrior's Training | Lyria Du Lac @ 1429:41.1,65.8
[WARRIOR] turnin 1638 A Warrior's Training | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] accept 1639 Bartleby the Drunk | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] turnin 1639 Bartleby the Drunk | Bartleby @ 1453:76.8,52.5
[WARRIOR] accept 1640 Beat Bartleby | Bartleby @ 1453:76.8,52.5
[WARRIOR] turnin 1640 Beat Bartleby | Bartleby @ 1453:76.8,52.5
[WARRIOR] accept 1665 Bartleby's Mug | Bartleby @ 1453:76.8,52.5
[WARRIOR] turnin 1665 Bartleby's Mug | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] accept 1666 Marshal Haggard | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] turnin 1666 Marshal Haggard | Marshal Haggard @ 1429:84.6,69.4
[WARRIOR] accept 1667 Dead-tooth Jack | Marshal Haggard @ 1429:84.6,69.4
[WARRIOR] do 1667 Dead-tooth Jack | Retrieve Haggard's Badge from Dead-tooth Jack's camp, and return to… @ 1429:89.3,78.9
[WARRIOR] turnin 1667 Dead-tooth Jack | Marshal Haggard @ 1429:84.6,69.4
[WARRIOR] note Class quests: Muren Stormpike (level 10)
[WARRIOR] accept 1679 Muren Stormpike | Granis Swiftaxe @ 1426:47.4,52.6
[WARRIOR] turnin 1679 Muren Stormpike | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] accept 1678 Vejrek | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] do 1678 Vejrek | Bring Vejrek's Head to Muren Stormpike in Ironforge. @ 1426:27.8,58.0
[WARRIOR] turnin 1678 Vejrek | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] accept 1680 Tormus Deepforge | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] turnin 1680 Tormus Deepforge | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] accept 1681 Ironband's Compound | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] do 1681 Ironband's Compound | Bring a load of Umbral Ore to Tormus Deepforge in Ironforge. @ 1426:78.0,62.2
[WARRIOR] turnin 1681 Ironband's Compound | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] accept 1682 Grey Iron Weapons | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] turnin 1682 Grey Iron Weapons | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] note Class quests: Vorlus Vilehoof (level 10)
[WARRIOR] accept 1683 Vorlus Vilehoof | Elanaria @ 1457:57.3,34.6
[WARRIOR] do 1683 Vorlus Vilehoof | Bring the Horn of Vorlus to Elanaria in Darnassus. @ 1438:47.2,63.6
[WARRIOR] turnin 1683 Vorlus Vilehoof | Elanaria @ 1457:57.3,34.6
[WARRIOR] accept 1686 The Shade of Elura | Elanaria @ 1457:57.3,34.6
[WARRIOR] do 1686 The Shade of Elura | Bring 8 loads of Elunite Ore and the Medallion of Elura to Elanaria… @ 1439:32.2,44.4
[WARRIOR] turnin 1686 The Shade of Elura | Elanaria @ 1457:57.3,34.6
[WARRIOR] accept 1692 Smith Mathiel | Elanaria @ 1457:57.3,34.6
[WARRIOR] turnin 1692 Smith Mathiel | Mathiel @ 1457:59.5,45.4
[WARRIOR] accept 1693 Weapons of Elunite | Mathiel @ 1457:59.5,45.4
[WARRIOR] turnin 1693 Weapons of Elunite | Mathiel @ 1457:59.5,45.4
[WARLOCK] note Class quests: Gakin's Summons (level 10)
[WARLOCK] accept 1685 Gakin's Summons | Remen Marcot @ 1429:44.5,66.3
[WARLOCK] turnin 1685 Gakin's Summons | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] note Class quests: Surena Caledon (level 10)
[WARLOCK] accept 1688 Surena Caledon | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] do 1688 Surena Caledon | Retrieve Surena's Choker for Gakin the Darkbinder in Stormwind. @ 1429:71.0,80.8
[WARLOCK] turnin 1688 Surena Caledon | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] accept 1689 The Binding | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] turnin 1689 The Binding | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] note Class quests: The Slaughtered Lamb (level 10)
[WARLOCK] accept 1715 The Slaughtered Lamb | Lago Blackwrench @ 1455:47.6,9.3
[WARLOCK] turnin 1715 The Slaughtered Lamb | Gakin the Darkbinder @ 1453:39.2,85.2
[DRUID] note Class quests: Moonglade (level 10)
[DRUID] accept 5921 Moonglade | Mathrengyl Bearwalker @ 1457:35.4,8.4
[DRUID] turnin 5921 Moonglade | Dendrite Starblaze @ 1450:56.2,30.6
[DRUID] accept 5929 Great Bear Spirit | Dendrite Starblaze @ 1450:56.2,30.6
[DRUID] turnin 5929 Great Bear Spirit | Dendrite Starblaze @ 1450:56.2,30.6
[DRUID] accept 5931 Back to Darnassus | Dendrite Starblaze @ 1450:56.2,30.6
[DRUID] turnin 5931 Back to Darnassus | Mathrengyl Bearwalker @ 1457:35.4,8.4
[DRUID] accept 6001 Body and Heart | Mathrengyl Bearwalker @ 1457:35.4,8.4
[DRUID] turnin 6001 Body and Heart | Mathrengyl Bearwalker @ 1457:35.4,8.4
[DRUID] note Class quests: Heeding the Call (level 10)
[DRUID] accept 5924 Heeding the Call | Fylerian Nightwing @ 1457:33.5,8.3
[DRUID] turnin 5924 Heeding the Call | Mathrengyl Bearwalker @ 1457:35.4,8.4
[DRUID] note Class quests: Heeding the Call (level 10)
[DRUID] accept 5925 Heeding the Call | Denatharion @ 1457:34.8,7.4
[DRUID] turnin 5925 Heeding the Call | Mathrengyl Bearwalker @ 1457:35.4,8.4
[MAGE] note Class quests: Speak with Un'thuwa (level 10)
[MAGE] accept 1883 Speak with Un'thuwa | Uthel'nay @ 1454:39.2,86.3
[MAGE] turnin 1883 Speak with Un'thuwa | Un'Thuwa @ 1411:56.3,75.1
[HUNTER] note Class quests: Taming the Beast (level 10)
[HUNTER] accept 6063 Taming the Beast | Dazalar @ 1438:56.7,59.5
[HUNTER] turnin 6063 Taming the Beast | Dazalar @ 1438:56.7,59.5
[HUNTER] accept 6101 Taming the Beast | Dazalar @ 1438:56.7,59.5
[HUNTER] turnin 6101 Taming the Beast | Dazalar @ 1438:56.7,59.5
[HUNTER] accept 6102 Taming the Beast | Dazalar @ 1438:56.7,59.5
[HUNTER] turnin 6102 Taming the Beast | Dazalar @ 1438:56.7,59.5
[HUNTER] accept 6103 Training the Beast | Dazalar @ 1438:56.7,59.5
[HUNTER] turnin 6103 Training the Beast | Jocaste @ 1457:40.4,8.6
note Travel to Darnassus
turnin 98391 The Sisterhood of Elune | Sister Aquinne @ 1457:28.9,45.8
accept 2519 The Temple of the Moon | Sister Aquinne @ 1457:28.9,45.8
[ROGUE] turnin 2241 The Apple Falls | Syurna @ 1457:37.0,21.9
[DRUID] turnin 5923 Heeding the Call | Mathrengyl Bearwalker @ 1457:35.4,8.4
[DRUID] accept 5921 Moonglade | Mathrengyl Bearwalker @ 1457:35.4,8.4
[WARRIOR] turnin 1684 Elanaria | Elanaria @ 1457:57.3,34.6
[PRIEST] turnin 5629 Returning Home | Priestess Alathea @ 1457:39.5,81.2
[PRIEST] accept 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[PRIEST] turnin 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
turnin 2519 The Temple of the Moon | Priestess A'moora @ 1457:36.6,85.9
accept 98067 Eyes of the Sentinels | Sentinel Dalia Sunblade @ 1457:39.6,89.5
do 98067 Eyes of the Sentinels | Place Sentinel Owls at the entrance to the Cenarion Hold depths, the… @ 1457:66.5,15.3
turnin 98067 Eyes of the Sentinels | Sentinel Dalia Sunblade @ 1457:39.6,89.5
note Travel to Darkshore
learnflight 26 Learn the flight point: Auberdine, Darkshore @ 1439:36.4,45.6
accept 953 The Fall of Ameth'Aran | Sentinel Tysha Moonblade @ 1439:40.3,59.7
do 953 The Fall of Ameth'Aran | Study the tablets which tell of Ameth'Aran and of its fall, then… @ 1439:43.3,58.7
turnin 953 The Fall of Ameth'Aran | Sentinel Tysha Moonblade @ 1439:40.3,59.7
accept 3524 Washed Ashore | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
accept 98025 WANTED: Jai'vhanel | WANTED: Murkdeep! @ 1439:37.2,44.2
accept 983 Buzzbox 827 | Wizbang Cranktoggle @ 1439:37.0,44.1
accept 958 Tools of the Highborne | Thundris Windweaver @ 1439:37.4,40.1
do 983 Buzzbox 827 | Collect 6 Crawler Legs and place them in Buzzbox 827. @ 1439:36.9,41.8
turnin 983 Buzzbox 827 | Buzzbox 827 @ 1439:36.6,46.3
accept 1001 Buzzbox 411 | Buzzbox 827 @ 1439:36.6,46.3
do 3524 Washed Ashore | Recover Sea Creature Bones from the beached sea creature just south… @ 1439:36.4,50.9
turnin 3524 Washed Ashore | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
accept 4681 Washed Ashore | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
do 4681 Washed Ashore | Recover the Sea Turtle Remains from the Skeletal Sea Turtle in the… @ 1439:31.8,46.3
turnin 4681 Washed Ashore | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
accept 963 For Love Eternal | Cerellean Whiteclaw @ 1439:35.7,43.7
do 1001 Buzzbox 411 | Collect 3 Thresher Eyes from Darkshore Threshers in the deep sea near… @ 1439:33.8,38.4
accept 4723 Beached Sea Creature | Beached Sea Creature @ 1439:41.9,31.5
turnin 1001 Buzzbox 411 | Buzzbox 411 @ 1439:42.0,28.6
accept 1002 Buzzbox 323 | Buzzbox 411 @ 1439:42.0,28.6
accept 4725 Beached Sea Turtle | Beached Sea Turtle @ 1439:44.2,20.6
accept 4727 Beached Sea Turtle | Beached Sea Turtle @ 1439:53.1,18.1
turnin 4723 Beached Sea Creature | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
turnin 4725 Beached Sea Turtle | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
turnin 4727 Beached Sea Turtle | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
accept 4722 Beached Sea Turtle | Beached Sea Turtle @ 1439:37.1,62.2
accept 4728 Beached Sea Creature | Beached Sea Creature @ 1439:36.0,70.9
accept 4730 Beached Sea Creature | Beached Sea Creature @ 1439:32.7,80.8
turnin 4722 Beached Sea Turtle | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
turnin 4728 Beached Sea Creature | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
turnin 4730 Beached Sea Creature | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
do 1002 Buzzbox 323 | Collect 6 Moonstalker Fangs and place them in Buzzbox 323. @ 1439:43.1,54.6
do 98025 WANTED: Jai'vhanel | Find and slay the owl known as Jai'vhanel and take one of her… @ 1439:44.1,58.3
do 958 Tools of the Highborne | Retrieve 7 Highborne Relics for Thundris Windweaver in Auberdine. @ 1439:42.8,60.2
do 963 For Love Eternal | Free the spirit of Anaya Dawnrunner and bring her pendant back to… @ 1439:41.8,60.7
turnin 98025 WANTED: Jai'vhanel | Sentinel Glynda Nal'Shea @ 1439:37.7,43.4
accept 947 Cave Mushrooms | Barithras Moonshade @ 1439:37.3,43.6
turnin 963 For Love Eternal | Cerellean Whiteclaw @ 1439:35.7,43.7
accept 982 Deep Ocean, Vast Sea | Gorbold Steelhand @ 1439:38.1,41.2
turnin 958 Tools of the Highborne | Thundris Windweaver @ 1439:37.4,40.1
turnin 1002 Buzzbox 323 | Buzzbox 323 @ 1439:51.3,24.6
accept 1003 Buzzbox 525 | Buzzbox 323 @ 1439:51.3,24.6
do 947 Cave Mushrooms | Bring 5 Scaber Stalks and 1 Death Cap to Barithras Moonshade in… @ 1439:55.5,35.3
turnin 947 Cave Mushrooms | Barithras Moonshade @ 1439:37.3,43.6
accept 948 Onu | Barithras Moonshade @ 1439:37.3,43.6
do 982 Deep Ocean, Vast Sea | Recover the Silver Dawning's Lockbox and the Mist Veil's Lockbox for… @ 1439:38.2,28.8
turnin 982 Deep Ocean, Vast Sea | Gorbold Steelhand @ 1439:38.1,41.2
turnin 948 Onu | Onu @ 1439:43.5,76.3
do 1003 Buzzbox 525 | Collect 4 Grizzled Scalps from Grizzled Thistle Bears to the south of… @ 1439:39.8,80.8
turnin 1003 Buzzbox 525 | Buzzbox 525 @ 1439:41.4,80.6
note Take the boat from Theramore to Menethil Harbor, or from Auberdine to Stormwind Harbor, then head for Loch Modan
learnflight 8 Learn the flight point: Thelsamar, Loch Modan @ 1432:33.9,50.8
accept 224 In Defense of the King's Lands | Mountaineer Cobbleflint @ 1432:22.1,73.1
accept 267 The Trogg Threat | Captain Rugelfuss @ 1432:23.2,73.7
accept 86585 Banner of the Fallen | Mountaineer Ylva @ 1432:31.8,86.4
do 86585 Banner of the Fallen | Raise the standard of Ironforge, call out the trogg Headsplitter and… @ 1432:31.8,86.2
turnin 86585 Banner of the Fallen | Captain Rugelfuss @ 1432:23.2,73.7
do 224 In Defense of the King's Lands | Mountaineer Cobbleflint of the southern guard tower wants you to kill… @ 1432:32.4,72.4
do 267 The Trogg Threat | Bring 8 Trogg Stone Teeth to Captain Rugelfuss in the southern guard… @ 1432:35.0,76.3
turnin 267 The Trogg Threat | Captain Rugelfuss @ 1432:23.2,73.7
turnin 224 In Defense of the King's Lands | Mountaineer Cobbleflint @ 1432:22.1,73.1
accept 237 In Defense of the King's Lands | Mountaineer Gravelgaw @ 1432:23.5,76.4
do 237 In Defense of the King's Lands | Mountaineer Gravelgaw in the southern guard tower wants you to kill… @ 1432:34.8,82.4
turnin 237 In Defense of the King's Lands | Mountaineer Gravelgaw @ 1432:23.5,76.4
accept 263 In Defense of the King's Lands | Mountaineer Wallbang @ 1432:23.5,74.5
accept 416 Rat Catching | Mountaineer Kadrell @ 1432:34.2,47.8
accept 1339 Mountaineer Stormpike's Task | Mountaineer Kadrell @ 1432:34.2,47.8
accept 436 Ironband's Excavation | Jern Hornhelm @ 1432:37.2,47.4
accept 2038 Bingles' Missing Supplies | Bingles Blastenheimer @ 1432:63.6,47.9
accept 298 Excavation Progress Report | Prospector Ironband @ 1432:65.9,65.6
turnin 436 Ironband's Excavation | Magmar Fellhew @ 1432:64.9,66.7
accept 297 Gathering Idols | Magmar Fellhew @ 1432:64.9,66.7
do 297 Gathering Idols | Bring Magmar Fellhew 8 Carved Stone Idols. @ 1432:70.6,64.8
turnin 297 Gathering Idols | Magmar Fellhew @ 1432:64.9,66.7
accept 86758 Twisting the Knife | Marek Ironheart @ 1432:81.8,61.7
accept 257 A Hunter's Boast | Daryl the Youngling @ 1432:83.5,65.5
do 257 A Hunter's Boast | Kill 6 Mountain Buzzards and return to Daryl the Youngling in the… @ 1432:75.8,70.5
turnin 257 A Hunter's Boast | Daryl the Youngling @ 1432:83.5,65.5
accept 258 A Hunter's Challenge | Daryl the Youngling @ 1432:83.5,65.5
turnin 298 Excavation Progress Report | Jern Hornhelm @ 1432:37.2,47.4
turnin 1339 Mountaineer Stormpike's Task | Mountaineer Stormpike @ 1432:24.8,18.4
accept 307 Filthy Paws | Mountaineer Stormpike @ 1432:24.8,18.4
do 416 Rat Catching | Bring 12 Tunnel Rat Ears to Mountaineer Kadrell in Thelsamar. @ 1432:35.5,23.9
do 307 Filthy Paws | Go to the Silver Stream Mine and collect 4 loads of Miners' Gear. @ 1432:35.3,24.4
turnin 307 Filthy Paws | Mountaineer Stormpike @ 1432:24.8,18.4
turnin 416 Rat Catching | Mountaineer Kadrell @ 1432:34.2,47.8
do 86758 Twisting the Knife | Find and defeat the crocolisk Daggerfang and bring back Marek's knife. @ 1432:62.9,46.9
do 258 A Hunter's Challenge | Kill 5 Elder Mountain Boars and return to Daryl the Youngling in the… @ 1432:64.9,38.8
turnin 86758 Twisting the Knife | Marek Ironheart @ 1432:81.8,61.7
turnin 258 A Hunter's Challenge | Daryl the Youngling @ 1432:83.5,65.5
do 263 In Defense of the King's Lands | Mountaineer Wallbang in the southern guard tower wants you to kill 10… @ 1432:38.1,87.7
turnin 263 In Defense of the King's Lands | Mountaineer Wallbang @ 1432:23.5,74.5
accept 217 In Defense of the King's Lands | Captain Rugelfuss @ 1432:23.2,73.7
do 217 In Defense of the King's Lands | Kill the Trogg leader, Grawmug, and his two guards, Gnasher and… @ 1432:34.6,90.5
turnin 217 In Defense of the King's Lands | Captain Rugelfuss @ 1432:23.2,73.7
do 2038 Bingles' Missing Supplies | Find and return Bingles' supplies: @ 1432:51.8,24.1
accept 250 A Dark Threat Looms | Chief Engineer Hinderweir VII @ 1432:46.0,13.6
turnin 250 A Dark Threat Looms | Suspicious Barrel @ 1432:56.0,13.2
accept 199 A Dark Threat Looms | Suspicious Barrel @ 1432:56.0,13.2
turnin 199 A Dark Threat Looms | Chief Engineer Hinderweir VII @ 1432:46.0,13.6
accept 86614 Silver of the Waves | Discarded Fishing Toolbox @ 1432:48.1,39.4
turnin 86614 Silver of the Waves | Khara Deepwater @ 1432:40.3,39.3
turnin 2038 Bingles' Missing Supplies | Bingles Blastenheimer @ 1432:63.6,47.9
[DRUID] note Class quests: A Lesson to Learn (level 16)
[DRUID] accept 27 A Lesson to Learn | Mathrengyl Bearwalker @ 1457:35.4,8.4
[DRUID] turnin 27 A Lesson to Learn | Dendrite Starblaze @ 1450:56.2,30.6
[DRUID] accept 29 Trial of the Lake | Dendrite Starblaze @ 1450:56.2,30.6
[DRUID] turnin 29 Trial of the Lake | Tajarri @ 1450:36.5,40.1
[DRUID] accept 272 Trial of the Sea Lion | Tajarri @ 1450:36.5,40.1
[DRUID] turnin 272 Trial of the Sea Lion | Dendrite Starblaze @ 1450:56.2,30.6
[DRUID] accept 5061 Aquatic Form | Dendrite Starblaze @ 1450:56.2,30.6
[DRUID] turnin 5061 Aquatic Form | Mathrengyl Bearwalker @ 1457:35.4,8.4
[ROGUE] note Class quests: Redridge Rendezvous (level 16)
[ROGUE] accept 2281 Redridge Rendezvous | Renzik "The Shiv" @ 1453:78.3,71.1
[ROGUE] turnin 2281 Redridge Rendezvous | Lucius @ 1433:23.0,52.0
[ROGUE] accept 2282 Alther's Mill | Lucius @ 1433:23.0,52.0
[ROGUE] do 2282 Alther's Mill | Open Lucius's Lockbox, recover the Token of Thievery and return it to… @ 1433:47.0,44.7
[ROGUE] turnin 2282 Alther's Mill | Lucius @ 1433:23.0,52.0
[ROGUE] note Class quests: Horns of Nez'ra (level 16)
[ROGUE] accept 2358 Horns of Nez'ra | Arantir @ 1433:23.0,52.3
[ROGUE] do 2358 Horns of Nez'ra | Return the Horns of Nez'ra to Arantir's Shadow in Lakeshire. @ 1433:61.3,53.3
[ROGUE] turnin 2358 Horns of Nez'ra | Arantir @ 1433:23.0,52.3
[DRUID] note Class quests: Lessons Anew (level 14)
[DRUID] accept 6121 Lessons Anew | Mathrengyl Bearwalker @ 1457:35.4,8.4
[DRUID] turnin 6121 Lessons Anew | Dendrite Starblaze @ 1450:56.2,30.6
[DRUID] accept 6122 The Principal Source | Dendrite Starblaze @ 1450:56.2,30.6
[DRUID] turnin 6122 The Principal Source | Alanndarian Nightsong @ 1439:37.7,40.7
[DRUID] accept 6123 Gathering the Cure | Alanndarian Nightsong @ 1439:37.7,40.7
[DRUID] do 6123 Gathering the Cure | Bring 5 Earthroot and 12 Lunar Funguses to Alanndarian Nightsong in… @ 1439:44.0,50.5
[DRUID] turnin 6123 Gathering the Cure | Alanndarian Nightsong @ 1439:37.7,40.7
[DRUID] accept 6124 Curing the Sick | Alanndarian Nightsong @ 1439:37.7,40.7
[DRUID] turnin 6124 Curing the Sick | Dendrite Starblaze @ 1450:56.2,30.6
[DRUID] accept 6125 Power over Poison | Dendrite Starblaze @ 1450:56.2,30.6
[DRUID] turnin 6125 Power over Poison | Mathrengyl Bearwalker @ 1457:35.4,8.4
note Next: take the boat from Auberdine (Darkshore) to Stormwind Harbor and follow the Alliance 14-60 guide
]==] },
    { name = "Skyborne 1-14 (Zephras Isle)", text = [==[
accept 92460 Coming of Age | Ailee Farheart @ 2521:42.8,23.4
turnin 92460 Coming of Age | Rorian the Dayseeker @ 2521:42.0,23.5
accept 92461 Harmony in Balance | Rorian the Dayseeker @ 2521:42.0,23.5
accept 92462 Infestation Investigation | Elatrell Featherlight @ 2521:43.4,24.8
do 92461 Harmony in Balance | Slay 8 Vuldren Juveniles in Thendal Grove. @ 2521:44.6,25.6
accept 94414 The Anchors of Zephras | Halaan Hawk-Eye @ 2521:43.8,24.0
do 94414 The Anchors of Zephras | Speak with Halaan Hawk-Eye and borrow his gift to view the anchor… @ 2521:43.8,24.0
turnin 94414 The Anchors of Zephras | Halaan Hawk-Eye @ 2521:43.8,24.0
turnin 92461 Harmony in Balance | Rorian the Dayseeker @ 2521:42.0,23.5
accept 92464 Elemental Unrest | Rorian the Dayseeker @ 2521:42.0,23.5
[MAGE] accept 92481 A Student of the Arcane | Rorian the Dayseeker @ 2521:42.0,23.5
[HUNTER] accept 92482 The Way of the Hunter | Rorian the Dayseeker @ 2521:42.0,23.5
[ROGUE] accept 92483 At Home in the Shadows | Rorian the Dayseeker @ 2521:42.0,23.5
[DRUID] accept 92485 A Student of Nature | Rorian the Dayseeker @ 2521:42.0,23.5
[WARRIOR] accept 92532 The Warrior's Path | Rorian the Dayseeker @ 2521:42.0,23.5
[MAGE] turnin 92481 A Student of the Arcane | Dorii Brightwhisper @ 2521:41.6,23.4
[DRUID] turnin 92485 A Student of Nature | Xyton Silverwind @ 2521:41.6,23.4
[HUNTER] turnin 92482 The Way of the Hunter | Tai'ree Farsight @ 2521:42.4,23.4
accept 93552 Harvesting Windstones | Dalia the Collector @ 2521:43.2,24.0
[WARRIOR] turnin 92532 The Warrior's Path | Blademaster Ren @ 2521:43.4,24.2
[ROGUE] turnin 92483 At Home in the Shadows | Akeri Duskblade @ 2521:43.6,24.2
accept 92597 Reading the Leylines | Falorne Fallwind @ 2521:43.2,24.8
do 93552 Harvesting Windstones | Collect 15 Windstone Clusters from Raw Windstones in Thendal Grove. @ 2521:44.2,24.9
turnin 93552 Harvesting Windstones | Dalia the Collector @ 2521:43.2,24.0
turnin 92464 Elemental Unrest | Yala Windwatcher @ 2521:47.2,21.8
accept 92465 Agitators | Yala Windwatcher @ 2521:47.2,21.8
do 92465 Agitators | Slay 6 Roiling Winds and 7 Al'Aketh Converts in Thendal Grove. @ 2521:47.6,20.0
turnin 92465 Agitators | Yala Windwatcher @ 2521:47.2,21.8
accept 92469 Return to Rorian | Yala Windwatcher @ 2521:47.2,21.8
turnin 92469 Return to Rorian | Rorian the Dayseeker @ 2521:42.0,23.5
accept 92471 Aetheen of the Gales | Rorian the Dayseeker @ 2521:42.0,23.5
turnin 92471 Aetheen of the Gales | Aetheen of the Gales @ 2521:42.6,23.6
accept 92470 Foul Matriarch | Aetheen of the Gales @ 2521:42.6,23.6
turnin 92470 Foul Matriarch | Aetheen of the Gales @ 2521:42.6,23.6
accept 92472 The Next Step | Aetheen of the Gales @ 2521:42.6,23.6
accept 96638 The Adventurer | Aetheen of the Gales @ 2521:42.6,23.6
accept 92473 Aggressive Encroachment | Valreaa Valewind @ 2521:42.4,25.0
accept 92544 Al'Aketh Thugs | Hanaa Nightwind @ 2521:38.2,30.2
do 92544 Al'Aketh Thugs | Slay 6 Al'Aketh Brutes, 4 Al'Aketh Neophytes, and Malduko Cloudcrush… @ 2521:36.8,33.0
turnin 92544 Al'Aketh Thugs | Hanaa Nightwind @ 2521:38.2,30.2
do 92473 Aggressive Encroachment | Collect 6 Scrawny Ursera Claws from Scrawny Ursera in Thendal Grove. @ 2521:40.0,27.2
turnin 92473 Aggressive Encroachment | Valreaa Valewind @ 2521:42.4,25.0
do 92462 Infestation Investigation | Slay 8 Pesky Cirrusflies in Thendal Grove. @ 2521:44.6,27.4
turnin 92462 Infestation Investigation | Elatrell Featherlight @ 2521:43.4,24.8
accept 92463 The Cirrusfly Queen | Elatrell Featherlight @ 2521:43.4,24.8
do 92463 The Cirrusfly Queen | Destroy the Cirrusfly Queen in Thendal Grove. @ 2521:48.4,28.5
turnin 92463 The Cirrusfly Queen | Elatrell Featherlight @ 2521:43.4,24.8
do 92597 Reading the Leylines | Use your Read Leyline racial ability at the leyline in Thendal Grove. @ 2521:46.3,17.9
turnin 92597 Reading the Leylines | Falorne Fallwind @ 2521:43.2,24.8
turnin 96638 The Adventurer | Raan Wildwind @ 2521:41.6,44.8
accept 96101 The Great Outdoors | Raan Wildwind @ 2521:41.6,44.8
do 96101 The Great Outdoors | Sit near Raan's Basic Campfire and wait until you receive the Boosted… @ 2521:41.7,44.8
turnin 96101 The Great Outdoors | Raan Wildwind @ 2521:41.6,44.8
accept 96646 Camping 101: Cooking | Raan Wildwind @ 2521:41.6,44.8
turnin 92472 The Next Step | Constable Aonda @ 2521:45.4,45.4
accept 93461 Welcome to Shen'dar Village | Constable Aonda @ 2521:45.4,45.4
accept 92596 The High Order | Rathiril Sunlance @ 2521:45.0,46.4
do 93461 Welcome to Shen'dar Village | Speak with Rathiril Sunlance and Coriella Calmbreeze in Shen'dar… @ 2521:45.0,46.4
do 92596 The High Order | Have a seat and speak with Rathiril Sunlance. @ 2521:45.0,46.4
turnin 92596 The High Order | Rathiril Sunlance @ 2521:45.0,46.4
accept 94413 A Magical Affront | Rathiril Sunlance @ 2521:45.0,46.4
turnin 93461 Welcome to Shen'dar Village | Constable Aonda @ 2521:45.4,45.4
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
do 92553 Restocking the Larders | Collect 3 Small Eggs and 8 Strider Meat from creatures found… @ 2521:42.2,49.4
turnin 92553 Restocking the Larders | Zerril Softbreeze @ 2521:43.9,43.8
do 94413 A Magical Affront | Slay 6 Windshaper Novice Seers in Shen'dar Highlands. @ 2521:38.8,47.6
turnin 94413 A Magical Affront | Rathiril Sunlance @ 2521:45.0,46.4
accept 94493 A Sacrifice in Vain | Elegael Thornpaw @ 2521:61.6,39.2
turnin 94493 A Sacrifice in Vain | Elegael Thornpaw @ 2521:61.6,39.2
accept 94485 Tears of the Lady | Elegael Thornpaw @ 2521:61.6,39.2
accept 94486 Feathers for Binding | Elegael Thornpaw @ 2521:61.6,39.2
accept 94487 Unwanted and Unworthy | Elegael Thornpaw @ 2521:61.6,39.2
do 94485 Tears of the Lady | Collect 8 Lady's Tear Moss. @ 2521:60.8,38.7
turnin 94485 Tears of the Lady | Elegael Thornpaw @ 2521:61.6,39.2
do 94487 Unwanted and Unworthy | Collect 10 Bloodied Heirlooms from Al'Aketh Footsoldiers and Al'Aketh… @ 2521:63.6,37.6
turnin 94487 Unwanted and Unworthy | Elegael Thornpaw @ 2521:61.6,39.2
do 94486 Feathers for Binding | Collect 20 feathers from the Shadowgale Shrieklings in Shadowgale… @ 2521:58.8,39.0
turnin 94486 Feathers for Binding | Elegael Thornpaw @ 2521:61.6,39.2
accept 94488 The Ties That Bind | Elegael Thornpaw @ 2521:61.6,39.2
accept 94489 The Wounds of Betrayal | Elegael Thornpaw @ 2521:61.6,39.2
accept 93165 Mercy Falls on Deaf Ears | Vayn Moongaze @ 2521:63.3,38.1
do 94488 The Ties That Bind | Kill Commander Haalien and bring his head to Elegael Thornpaw in the… @ 2521:65.5,36.3
do 94489 The Wounds of Betrayal | Enter the Nightfang Den and heal 7 druids and find Jorel Windsinger… @ 2521:64.5,34.7
turnin 94488 The Ties That Bind | Elegael Thornpaw @ 2521:61.6,39.2
turnin 94489 The Wounds of Betrayal | Elegael Thornpaw @ 2521:61.6,39.2
accept 93159 The Strange Hermit | Strange Hermit @ 2521:54.0,38.9
do 93159 The Strange Hermit | Speak with the Strange Hermit in the Shadowgale Forest and learn more… @ 2521:54.0,38.9
turnin 93159 The Strange Hermit | Strange Hermit @ 2521:54.0,38.9
accept 93160 The Forest's Bounty | Strange Hermit @ 2521:54.0,38.9
accept 93172 Free the Hollows | Strange Hermit @ 2521:54.0,38.9
do 93160 The Forest's Bounty | Gather 8 Shadowgale Acorns in Shadowgale Forest. @ 2521:58.8,38.7
turnin 93160 The Forest's Bounty | Strange Hermit @ 2521:54.0,38.9
do 92517 The Criminal Element | Kill 10 Highlands Bandits and their leader, "Badwind" Bennic in the… @ 2521:48.8,37.2
do 93319 Pilfered Windstones | Collect 10 Pilfered Windstones from the Highlands Bandits in the… @ 2521:48.8,37.2
[HUNTER] accept 94007 Taming the Beast | Elayaa Easewind @ 2521:45.3,44.2
turnin 92517 The Criminal Element | Constable Aonda @ 2521:45.4,45.4
accept 93036 Infiltrating the Cult | Constable Aonda @ 2521:45.4,45.4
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
accept 92551 Stolen Supplies | Danarii Bellowveil @ 2521:45.2,45.2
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
[MAGE] accept 93791 Speak with Belann | Anathamaas Aetherwind @ 2521:62.9,77.4
[MAGE] turnin 93791 Speak with Belann | Belann Windwood @ 2521:62.9,77.4
[DRUID] turnin 94006 The Great Ursera Spirit | Urs'endris @ 2521:69.8,61.6
[DRUID] accept 94638 Strength and Mercy | Urs'endris @ 2521:69.8,61.6
do 93165 Mercy Falls on Deaf Ears | Collect 5 Al'Aketh Cultist's Ears from the Al'Aketh cultists in… @ 2521:63.6,52.0
turnin 93165 Mercy Falls on Deaf Ears | Vayn Moongaze @ 2521:63.3,38.1
do 94896 Aid For The Refugees | Collect 8 Abandoned Belongings from the ruins of Ban'aethal. @ 2521:58.4,32.7
do 93172 Free the Hollows | Destroy 10 Wind Hollows in Shadowgale Forest. @ 2521:57.6,32.2
do 94897 The Fate of a Loved One | Find Resaan in the Ruins of Ban'aethal. @ 2521:57.0,29.4
turnin 93172 Free the Hollows | Strange Hermit @ 2521:54.0,38.9
[WARRIOR] do 94003 The Skybreaker Bulwark | Reclaim the Skybreaker Bulwark from Zaal Stormshield at the Shrine of… @ 2521:56.6,50.4
do 92551 Stolen Supplies | Collect 10 packs of Stolen Shen'dar Supplies from Falaath Village in… @ 2521:49.8,56.2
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
turnin 92551 Stolen Supplies | Danarii Bellowveil @ 2521:45.2,45.2
do 92516 Hippogryph Harassment | Slay 8 Hippogryph Youths, 6 Hippogryph Protectors and a Hippogryph… @ 2521:37.0,53.6
do 93951 A Little Beauty | Collect 8 Hippogryph Down feathers in the Shen'dar Highlands. @ 2521:36.0,54.3
turnin 92516 Hippogryph Harassment | Teeri Wellwind @ 2521:44.4,45.0
turnin 93951 A Little Beauty | Taleen Shimmerthread @ 2521:44.8,44.2
do 93926 The Western Watch | Find Peacekeeper Vaaniel at the western watchtower. @ 2521:42.4,62.0
turnin 93926 The Western Watch | Peacekeeper Vaaniel @ 2521:42.4,62.0
accept 93927 A Last Request | Peacekeeper Vaaniel @ 2521:42.4,62.0
do 93927 A Last Request | Collect the note you found near the dead peacekeeper and read it to… @ 2521:41.0,64.0
turnin 93927 A Last Request | Constable Aonda @ 2521:45.4,45.4
accept 92701 To Valanaar | Constable Aonda @ 2521:45.4,45.4
accept 93948 Deliver the Signet | Constable Aonda @ 2521:45.4,45.4
turnin 92701 To Valanaar | Valennia Stormfist @ 2521:66.2,76.6
turnin 93948 Deliver the Signet | Talaanis Shadowsong @ 2521:66.2,76.5
accept 92699 The Supreme Magister | Valennia Stormfist @ 2521:66.2,76.6
accept 93949 Bugged | Valennia Stormfist @ 2521:66.2,76.6
turnin 92699 The Supreme Magister | Elaadrin Evengale @ 2521:66.6,79.9
accept 92709 A Grand Adventure | Elaadrin Evengale @ 2521:66.6,79.9
do 92709 A Grand Adventure | Listen to what Elaadrin Evengale in Valanaar has to say. @ 2521:66.6,79.9
turnin 92709 A Grand Adventure | Elaadrin Evengale @ 2521:66.6,79.9
accept 92727 The Missing Scholar | Dondallion Whisperwind @ 2521:66.2,79.8
accept 92741 Unwelcome Visitors | Iaadaria Bitterwind @ 2521:66.3,79.5
do 93949 Bugged | Kill Skyhoppers in Valanaar until you've eliminated 8 Enchanted… @ 2521:62.4,75.4
turnin 93949 Bugged | Valennia Stormfist @ 2521:66.2,76.6
turnin 92727 The Missing Scholar | Bloodstained Satchel @ 2521:53.5,72.2
accept 92849 The Missing Scholar | Bloodstained Satchel @ 2521:53.5,72.2
[HUNTER] do 94979 Taming the Beast | Use the Taming Rod to tame an Ornery Galestrider in the Gustberry… @ 2521:54.8,72.8
[HUNTER] turnin 94979 Taming the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[HUNTER] accept 94013 Taming the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[HUNTER] do 94013 Taming the Beast | Use the Taming Rod to tame a Vuldren Alpha in the Gustberry Lowlands… @ 2521:57.2,70.5
[HUNTER] turnin 94013 Taming the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[HUNTER] accept 94050 Training the Beast | Quel'ana Quickgale @ 2521:59.6,72.6
[HUNTER] turnin 94050 Training the Beast | Quel'dora Quickgale @ 2521:59.6,72.6
do 92849 The Missing Scholar | Keep searching for Fillion Flamebreeze. @ 2521:50.6,65.4
turnin 92849 The Missing Scholar | Fillion Flamebreeze @ 2521:52.0,69.4
accept 92850 The Missing Scholar | Fillion Flamebreeze @ 2521:52.0,69.4
do 92850 The Missing Scholar | Slay the Shriekling Matriarch in the Shriekling Den then return its… @ 2521:51.9,65.6
turnin 92850 The Missing Scholar | Fillion Flamebreeze @ 2521:66.2,79.8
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
do 92684 Ornery Ornery Galestriders | Gather 7 Lowlands Galestrider Tenderloins from the Ornery… @ 2521:54.8,72.8
turnin 92684 Ornery Ornery Galestriders | Aamelia Windfield @ 2521:46.7,82.0
accept 92685 The Hills Have Eyes | Aamelia Windfield @ 2521:46.7,82.0
do 92685 The Hills Have Eyes | Loot 7 Blood-Stained Bandit Masks from Highwayman Bandits in the… @ 2521:47.4,75.0
turnin 92685 The Hills Have Eyes | Aamelia Windfield @ 2521:46.7,82.0
accept 92693 Standing Our Ground | Aamelia Windfield @ 2521:46.7,82.0
do 92693 Standing Our Ground | Speak with Aamelia Windfield when you are ready to confront the… @ 2521:46.7,82.0
turnin 92693 Standing Our Ground | Aamelia Windfield @ 2521:46.7,82.0
accept 92703 Deliver the News | Aamelia Windfield @ 2521:46.7,82.0
turnin 92703 Deliver the News | Alvarion Windfield @ 2521:62.1,73.3
do 92741 Unwelcome Visitors | Travel to Shadowgale Forest and collect 8 Shriekling Talons for… @ 2521:58.8,39.0
turnin 92741 Unwelcome Visitors | Iaadaria Bitterwind @ 2521:66.3,79.5
[ROGUE] note Class quests: Seek out SI: 7 (level 10)
[ROGUE] accept 2205 Seek out SI: 7 | Keryn Sylvius @ 1429:43.9,65.9
[ROGUE] turnin 2205 Seek out SI: 7 | Master Mathias Shaw @ 1453:78.3,70.7
[ROGUE] accept 2206 Snatch and Grab | Master Mathias Shaw @ 1453:78.3,70.7
[ROGUE] do 2206 Snatch and Grab | Find the Defias Dockmaster and recover the Shipping Schedule for… @ 1429:48.1,87.0
[ROGUE] turnin 2206 Snatch and Grab | Master Mathias Shaw @ 1453:78.3,70.7
[ROGUE] accept 2300 SI:7 | Keryn Sylvius @ 1429:43.9,65.9
[ROGUE] turnin 2300 SI:7 | Renzik "The Shiv" @ 1453:78.3,71.1
[ROGUE] note Class quests: Road to Salvation (level 10)
[ROGUE] accept 2218 Road to Salvation | Hogral Bakkan @ 1426:47.6,52.6
[ROGUE] turnin 2218 Road to Salvation | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] accept 2238 Simple Subterfugin' | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] turnin 2238 Simple Subterfugin' | Onin MacHammar @ 1426:25.2,44.5
[ROGUE] accept 2239 Onin's Report | Onin MacHammar @ 1426:25.2,44.5
[ROGUE] turnin 2239 Onin's Report | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] accept 2299 To Hulfdan! | Hogral Bakkan @ 1426:47.6,52.6
[ROGUE] turnin 2299 To Hulfdan! | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] accept 2298 Kingly Shakedown | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] turnin 2298 Kingly Shakedown | Renzik "The Shiv" @ 1453:78.3,71.1
[ROGUE] note Class quests: The Apple Falls (level 10)
[ROGUE] accept 2241 The Apple Falls | Jannok Breezesong @ 1438:56.4,60.1
[ROGUE] turnin 2241 The Apple Falls | Syurna @ 1457:37.0,21.9
[ROGUE] accept 2242 Destiny Calls | Syurna @ 1457:37.0,21.9
[ROGUE] turnin 2242 Destiny Calls | Syurna @ 1457:37.0,21.9
[ROGUE] accept 2259 Erion Shadewhisper | Jannok Breezesong @ 1438:56.4,60.1
[ROGUE] turnin 2259 Erion Shadewhisper | Erion Shadewhisper @ 1457:34.5,25.9
[ROGUE] accept 2260 Erion's Behest | Erion Shadewhisper @ 1457:34.5,25.9
[ROGUE] turnin 2260 Erion's Behest | Renzik "The Shiv" @ 1453:78.3,71.1
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 94465 Call of Fire | Bruegs Kindleborn @ 1426:87.9,44.8
[SHAMAN] turnin 94465 Call of Fire | Braldir Ashmantle @ 1432:32.2,66.0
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
[HUNTER] note Class quests: Taming the Beast (level 10)
[HUNTER] accept 94792 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[HUNTER] do 94792 Taming the Beast | Use the Taming Rod to tame a Rockhide Boar. Practice your skills… @ 1429:57.2,76.4
[HUNTER] turnin 94792 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[HUNTER] accept 94863 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[HUNTER] do 94863 Taming the Beast | Use the Taming Rod to tame a Gray Forest Wolf. Practice your skills… @ 1429:65.1,64.4
[HUNTER] turnin 94863 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[DRUID] note Class quests: Child of Nature (level 10)
[DRUID] accept 94912 Child of Nature | Archmage Ansirem Runeweaver @ 1416:14.2,59.7
[DRUID] turnin 94912 Child of Nature | Sheldras Moontree @ 1453:35.8,67.4
[DRUID] note Class quests: Moonglade (level 10)
[DRUID] accept 94914 Moonglade | Sheldras Moontree @ 1453:35.8,67.4
[DRUID] turnin 94914 Moonglade | Dendrite Starblaze @ 1450:56.2,30.6
[WARLOCK] note Class quests: The Stolen Tome (level 1)
[WARLOCK] accept 1598 The Stolen Tome | Drusilla La Salle @ 1429:49.9,42.6
[WARLOCK] do 1598 The Stolen Tome | Retrieve the Powers of the Void for Drusilla La Salle. @ 1429:56.7,44.0
[WARLOCK] turnin 1598 The Stolen Tome | Drusilla La Salle @ 1429:49.9,42.6
[WARLOCK] note Class quests: Beginnings (level 1)
[WARLOCK] accept 1599 Beginnings | Alamar Grimm @ 1426:28.6,66.1
[WARLOCK] do 1599 Beginnings | Bring 3 Feather Charms to Alamar Grimm in Anvilmar. @ 1426:30.4,80.9
[WARLOCK] turnin 1599 Beginnings | Alamar Grimm @ 1426:28.6,66.1
[MAGE] note Class quests: Boughs in the Wind (level 10)
[MAGE] accept 93797 Boughs in the Wind | Belann Windwood @ 2521:62.9,77.4
[MAGE] turnin 93797 Boughs in the Wind | Belann Windwood @ 2521:62.9,77.4
[WARRIOR] note Class quests: A Warrior's Training (level 10)
[WARRIOR] accept 1638 A Warrior's Training | Lyria Du Lac @ 1429:41.1,65.8
[WARRIOR] turnin 1638 A Warrior's Training | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] accept 1639 Bartleby the Drunk | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] turnin 1639 Bartleby the Drunk | Bartleby @ 1453:76.8,52.5
[WARRIOR] accept 1640 Beat Bartleby | Bartleby @ 1453:76.8,52.5
[WARRIOR] turnin 1640 Beat Bartleby | Bartleby @ 1453:76.8,52.5
[WARRIOR] accept 1665 Bartleby's Mug | Bartleby @ 1453:76.8,52.5
[WARRIOR] turnin 1665 Bartleby's Mug | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] accept 1666 Marshal Haggard | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] turnin 1666 Marshal Haggard | Marshal Haggard @ 1429:84.6,69.4
[WARRIOR] accept 1667 Dead-tooth Jack | Marshal Haggard @ 1429:84.6,69.4
[WARRIOR] do 1667 Dead-tooth Jack | Retrieve Haggard's Badge from Dead-tooth Jack's camp, and return to… @ 1429:89.3,78.9
[WARRIOR] turnin 1667 Dead-tooth Jack | Marshal Haggard @ 1429:84.6,69.4
[WARRIOR] note Class quests: Muren Stormpike (level 10)
[WARRIOR] accept 1679 Muren Stormpike | Granis Swiftaxe @ 1426:47.4,52.6
[WARRIOR] turnin 1679 Muren Stormpike | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] accept 1678 Vejrek | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] do 1678 Vejrek | Bring Vejrek's Head to Muren Stormpike in Ironforge. @ 1426:27.8,58.0
[WARRIOR] turnin 1678 Vejrek | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] accept 1680 Tormus Deepforge | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] turnin 1680 Tormus Deepforge | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] accept 1681 Ironband's Compound | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] do 1681 Ironband's Compound | Bring a load of Umbral Ore to Tormus Deepforge in Ironforge. @ 1426:78.0,62.2
[WARRIOR] turnin 1681 Ironband's Compound | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] accept 1682 Grey Iron Weapons | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] turnin 1682 Grey Iron Weapons | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] note Class quests: Elanaria (level 10)
[WARRIOR] accept 1684 Elanaria | Kyra Windblade @ 1438:56.2,59.2
[WARRIOR] turnin 1684 Elanaria | Elanaria @ 1457:57.3,34.6
[WARRIOR] accept 1683 Vorlus Vilehoof | Elanaria @ 1457:57.3,34.6
[WARRIOR] do 1683 Vorlus Vilehoof | Bring the Horn of Vorlus to Elanaria in Darnassus. @ 1438:47.2,63.6
[WARRIOR] turnin 1683 Vorlus Vilehoof | Elanaria @ 1457:57.3,34.6
[WARRIOR] accept 1686 The Shade of Elura | Elanaria @ 1457:57.3,34.6
[WARRIOR] do 1686 The Shade of Elura | Bring 8 loads of Elunite Ore and the Medallion of Elura to Elanaria… @ 1439:32.2,44.4
[WARRIOR] turnin 1686 The Shade of Elura | Elanaria @ 1457:57.3,34.6
[WARRIOR] accept 1692 Smith Mathiel | Elanaria @ 1457:57.3,34.6
[WARRIOR] turnin 1692 Smith Mathiel | Mathiel @ 1457:59.5,45.4
[WARRIOR] accept 1693 Weapons of Elunite | Mathiel @ 1457:59.5,45.4
[WARRIOR] turnin 1693 Weapons of Elunite | Mathiel @ 1457:59.5,45.4
[WARLOCK] note Class quests: Gakin's Summons (level 10)
[WARLOCK] accept 1685 Gakin's Summons | Remen Marcot @ 1429:44.5,66.3
[WARLOCK] turnin 1685 Gakin's Summons | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] note Class quests: Surena Caledon (level 10)
[WARLOCK] accept 1688 Surena Caledon | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] do 1688 Surena Caledon | Retrieve Surena's Choker for Gakin the Darkbinder in Stormwind. @ 1429:71.0,80.8
[WARLOCK] turnin 1688 Surena Caledon | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] accept 1689 The Binding | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] turnin 1689 The Binding | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] note Class quests: The Slaughtered Lamb (level 10)
[WARLOCK] accept 1715 The Slaughtered Lamb | Lago Blackwrench @ 1455:47.6,9.3
[WARLOCK] turnin 1715 The Slaughtered Lamb | Gakin the Darkbinder @ 1453:39.2,85.2
[MAGE] note Class quests: Speak with Un'thuwa (level 10)
[MAGE] accept 1883 Speak with Un'thuwa | Uthel'nay @ 1454:39.2,86.3
[MAGE] turnin 1883 Speak with Un'thuwa | Un'Thuwa @ 1411:56.3,75.1
[DRUID] note Class quests: Lessons Anew (level 14)
[DRUID] accept 6121 Lessons Anew | Mathrengyl Bearwalker @ 1457:35.4,8.4
[DRUID] turnin 6121 Lessons Anew | Dendrite Starblaze @ 1450:56.2,30.6
[DRUID] accept 6122 The Principal Source | Dendrite Starblaze @ 1450:56.2,30.6
[DRUID] turnin 6122 The Principal Source | Alanndarian Nightsong @ 1439:37.7,40.7
[DRUID] accept 6123 Gathering the Cure | Alanndarian Nightsong @ 1439:37.7,40.7
[DRUID] do 6123 Gathering the Cure | Bring 5 Earthroot and 12 Lunar Funguses to Alanndarian Nightsong in… @ 1439:44.0,50.5
[DRUID] turnin 6123 Gathering the Cure | Alanndarian Nightsong @ 1439:37.7,40.7
[DRUID] accept 6124 Curing the Sick | Alanndarian Nightsong @ 1439:37.7,40.7
[DRUID] turnin 6124 Curing the Sick | Dendrite Starblaze @ 1450:56.2,30.6
note Next: take the airship from Zephras Isle to Alterac Mountains, make your way to Stormwind City, and follow the Alliance 14-60 guide
]==] },
    { name = "Alliance 14-60", text = [==[
[NIGHTELF] note Take the boat from Auberdine (Darkshore) to Stormwind Harbor first
learnflight 4 Learn the flight point: Sentinel Hill, Westfall @ 1436:56.6,52.7
accept 9 The Killing Fields | Farmer Saldean @ 1436:56.0,31.2
accept 109 Report to Gryan Stoutmantle | Farmer Saldean @ 1436:56.0,31.2
accept 22 Goretusk Liver Pie | Salma Saldean @ 1436:56.4,30.5
accept 36 Westfall Stew | Verna Furlbrow @ 1436:59.9,19.4
accept 64 The Forgotten Heirloom | Farmer Furlbrow @ 1436:60.0,19.4
accept 151 Poor Old Blanchy | Verna Furlbrow @ 1436:59.9,19.4
turnin 36 Westfall Stew | Salma Saldean @ 1436:56.4,30.5
[HUMAN] accept 6181 A Swift Message | Quartermaster Lewis @ 1436:57.0,47.2
turnin 109 Report to Gryan Stoutmantle | Gryan Stoutmantle @ 1436:56.3,47.5
accept 12 The People's Militia | Gryan Stoutmantle @ 1436:56.3,47.5
accept 65 The Defias Brotherhood | Gryan Stoutmantle @ 1436:56.3,47.5
accept 102 Patrolling Westfall | Captain Danuvin @ 1436:56.4,47.6
[HUMAN] turnin 6181 A Swift Message | Thor @ 1436:56.5,52.6
[HUMAN] accept 6281 Continue to Stormwind | Thor @ 1436:56.5,52.6
accept 153 Red Leather Bandanas | Scout Galiaan @ 1436:54.0,53.0
accept 92744 Murloc Gills | Alba Fairmoon @ 1436:52.5,53.0
do 22 Goretusk Liver Pie | Salma Saldean needs 8 Goretusk livers to make a Goretusk Liver Pie. @ 1436:52.3,44.9
turnin 22 Goretusk Liver Pie | Salma Saldean @ 1436:56.4,30.5
do 151 Poor Old Blanchy | Verna Furlbrow in Westfall wants you to bring her 8 Handfuls of Oats. @ 1436:49.0,34.2
do 9 The Killing Fields | Farmer Saldean wants you to kill 20 Harvest Watchers. @ 1436:45.9,36.1
do 12 The People's Militia | Gryan Stoutmantle wants you to kill 15 Defias Trappers and 15 Defias… @ 1436:46.4,36.9
turnin 9 The Killing Fields | Farmer Saldean @ 1436:56.0,31.2
turnin 151 Poor Old Blanchy | Verna Furlbrow @ 1436:59.9,19.4
do 64 The Forgotten Heirloom | Farmer Furlbrow wants you to retrieve his pocket watch from the… @ 1436:49.3,19.3
turnin 64 The Forgotten Heirloom | Farmer Furlbrow @ 1436:60.0,19.4
turnin 12 The People's Militia | Gryan Stoutmantle @ 1436:56.3,47.5
accept 13 The People's Militia | Gryan Stoutmantle @ 1436:56.3,47.5
do 102 Patrolling Westfall | Bring 8 Gnoll Paws to Captain Danuvin on Sentinel Hill. @ 1436:48.2,61.2
accept 93928 Of Mice and Milk | Mouse @ 1436:51.8,53.9
turnin 102 Patrolling Westfall | Captain Danuvin @ 1436:56.4,47.6
do 153 Red Leather Bandanas | Bring 15 Red Leather Bandanas to Scout Galiaan at Sentinel Hill. @ 1436:38.8,56.9
do 13 The People's Militia | Gryan Stoutmantle wants you to kill 15 Defias Pillagers and 15 Defias… @ 1436:38.6,58.1
turnin 153 Red Leather Bandanas | Scout Galiaan @ 1436:54.0,53.0
turnin 13 The People's Militia | Gryan Stoutmantle @ 1436:56.3,47.5
accept 14 The People's Militia | Gryan Stoutmantle @ 1436:56.3,47.5
accept 152 The Coast Isn't Clear | Captain Grayson @ 1436:30.0,86.0
do 14 The People's Militia | Gryan Stoutmantle wants you to kill 15 Defias Highwaymen, 5 Defias… @ 1436:46.4,78.3
turnin 14 The People's Militia | Gryan Stoutmantle @ 1436:56.3,47.5
do 152 The Coast Isn't Clear | Kill 7 Tidehunters, 7 Warriors, 7 Oracles and 7 Coastrunners and… @ 1436:27.4,52.5
turnin 152 The Coast Isn't Clear | Captain Grayson @ 1436:30.0,86.0
do 92744 Murloc Gills | Alba Fairmoon wants you to collect 7 Longshore Murloc Gills along the… @ 1436:32.4,26.6
turnin 92744 Murloc Gills | Alba Fairmoon @ 1436:52.5,53.0
[ROGUE] note Class quests: Seek out SI: 7 (level 10)
[ROGUE] accept 2205 Seek out SI: 7 | Keryn Sylvius @ 1429:43.9,65.9
[ROGUE] turnin 2205 Seek out SI: 7 | Master Mathias Shaw @ 1453:78.3,70.7
[ROGUE] accept 2206 Snatch and Grab | Master Mathias Shaw @ 1453:78.3,70.7
[ROGUE] do 2206 Snatch and Grab | Find the Defias Dockmaster and recover the Shipping Schedule for… @ 1429:48.1,87.0
[ROGUE] turnin 2206 Snatch and Grab | Master Mathias Shaw @ 1453:78.3,70.7
[ROGUE] accept 2300 SI:7 | Keryn Sylvius @ 1429:43.9,65.9
[ROGUE] turnin 2300 SI:7 | Renzik "The Shiv" @ 1453:78.3,71.1
[DWARF,SHAMAN] note Class quests: Call of Earth (level 4)
[DWARF,SHAMAN] accept 94373 Call of Earth | Teo Hammerstorm @ 1426:28.8,66.2
[DWARF,SHAMAN] do 94373 Call of Earth | Bring 2 Frostmane Bear Pendants to Teo Hammerstorm in Anvilmar. @ 1426:28.1,80.2
[DWARF,SHAMAN] turnin 94373 Call of Earth | Teo Hammerstorm @ 1426:28.8,66.2
[DWARF,SHAMAN] accept 94374 Call of Earth | Teo Hammerstorm @ 1426:28.8,66.2
[DWARF,SHAMAN] turnin 94374 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[DWARF,SHAMAN] accept 94375 Call of Earth | Minor Manifestation of Earth @ 1426:24.8,61.9
[DWARF,SHAMAN] turnin 94375 Call of Earth | Teo Hammerstorm @ 1426:28.8,66.2
[DWARF,SHAMAN] accept 94472 Earth Sapta | Teo Hammerstorm @ 1426:28.8,66.2
[DWARF,SHAMAN] turnin 94472 Earth Sapta | Teo Hammerstorm @ 1426:28.8,66.2
[ROGUE] note Class quests: Road to Salvation (level 10)
[ROGUE] accept 2218 Road to Salvation | Hogral Bakkan @ 1426:47.6,52.6
[ROGUE] turnin 2218 Road to Salvation | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] accept 2238 Simple Subterfugin' | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] turnin 2238 Simple Subterfugin' | Onin MacHammar @ 1426:25.2,44.5
[ROGUE] accept 2239 Onin's Report | Onin MacHammar @ 1426:25.2,44.5
[ROGUE] turnin 2239 Onin's Report | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] accept 2299 To Hulfdan! | Hogral Bakkan @ 1426:47.6,52.6
[ROGUE] turnin 2299 To Hulfdan! | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] accept 2298 Kingly Shakedown | Hulfdan Blackbeard @ 1455:52.0,14.8
[ROGUE] turnin 2298 Kingly Shakedown | Renzik "The Shiv" @ 1453:78.3,71.1
[ROGUE] note Class quests: The Apple Falls (level 10)
[ROGUE] accept 2241 The Apple Falls | Jannok Breezesong @ 1438:56.4,60.1
[ROGUE] turnin 2241 The Apple Falls | Syurna @ 1457:37.0,21.9
[ROGUE] accept 2242 Destiny Calls | Syurna @ 1457:37.0,21.9
[ROGUE] turnin 2242 Destiny Calls | Syurna @ 1457:37.0,21.9
[ROGUE] accept 2259 Erion Shadewhisper | Jannok Breezesong @ 1438:56.4,60.1
[ROGUE] turnin 2259 Erion Shadewhisper | Erion Shadewhisper @ 1457:34.5,25.9
[ROGUE] accept 2260 Erion's Behest | Erion Shadewhisper @ 1457:34.5,25.9
[ROGUE] turnin 2260 Erion's Behest | Renzik "The Shiv" @ 1453:78.3,71.1
[DWARF,SHAMAN] note Class quests: Call of Fire (level 10)
[DWARF,SHAMAN] accept 94449 Call of Fire | Eldrun Stormbreaker @ 1455:46.2,13.0
[DWARF,SHAMAN] turnin 94449 Call of Fire | Bruegs Kindleborn @ 1426:87.9,44.8
[SHAMAN] note Class quests: Call of Fire (level 10)
[SHAMAN] accept 94465 Call of Fire | Bruegs Kindleborn @ 1426:87.9,44.8
[SHAMAN] turnin 94465 Call of Fire | Braldir Ashmantle @ 1432:32.2,66.0
[DWARF,SHAMAN] accept 94466 Call of Fire | Braldir Ashmantle @ 1432:32.2,66.0
[DWARF,SHAMAN] do 94466 Call of Fire | Bring 1 Fire Tar and 1 Reagent Pouch to Braldir Ashmantle in Loch… @ 1432:35.5,80.1
[DWARF,SHAMAN] turnin 94466 Call of Fire | Braldir Ashmantle @ 1432:32.2,66.0
[DWARF,SHAMAN] accept 94467 Call of Fire | Braldir Ashmantle @ 1432:32.2,66.0
[DWARF,SHAMAN] do 94467 Call of Fire | Defeat the Minor Manifestation of Fire, and place the Glowing Ember… @ 1432:32.0,64.4
[DWARF,SHAMAN] turnin 94467 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[DWARF,SHAMAN] accept 94468 Call of Fire | Brazier of the Dormant Flame @ 1432:31.8,64.5
[DWARF,SHAMAN] turnin 94468 Call of Fire | Bruegs Kindleborn @ 1426:87.9,44.8
[SHAMAN] accept 94473 Fire Sapta | Braldir Ashmantle @ 1432:32.2,66.0
[SHAMAN] turnin 94473 Fire Sapta | Braldir Ashmantle @ 1432:32.2,66.0
[ROGUE] note Class quests: The Horn of Xelthos (level 1)
[ROGUE] accept 78261 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78261 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78307 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78307 The Horn of Xelthos | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78676 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78676 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] accept 78699 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[ROGUE] turnin 78699 The Eye of Bhossca | Dead Drop @ 1421:47.1,71.1
[HUMAN,PRIEST] note Class quests: Divine Grace (level 10)
[HUMAN,PRIEST] accept 94773 Divine Grace | High Priestess Laurena @ 1453:49.5,44.6
[HUMAN,PRIEST] turnin 94773 Divine Grace | High Priestess Laurena @ 1453:49.5,44.6
[HUMAN,PRIEST] note Class quests: Divine Grace (level 10)
[HUMAN,PRIEST] accept 94774 Divine Grace | Priestess Josetta @ 1429:43.3,65.7
[HUMAN,PRIEST] turnin 94774 Divine Grace | High Priestess Laurena @ 1453:49.5,44.6
[HUNTER,ROGUE,WARRIOR] note Class quests: A Gently Shaken Gift (level 1)
[HUNTER,ROGUE,WARRIOR] accept 8767 A Gently Shaken Gift | Gently Shaken Gift @ 1455:33.5,65.6
[HUNTER,ROGUE,WARRIOR] turnin 8767 A Gently Shaken Gift | Gently Shaken Gift @ 1455:33.5,65.6
[NIGHTELF,HUNTER] note Class quests: The Hunter's Path (level 10)
[NIGHTELF,HUNTER] accept 6721 The Hunter's Path | Regnus Thundergranite @ 1455:69.9,82.9
[NIGHTELF,HUNTER] turnin 6721 The Hunter's Path | Dazalar @ 1438:56.7,59.5
[NIGHTELF,HUNTER] note Class quests: The Hunter's Path (level 10)
[NIGHTELF,HUNTER] accept 6722 The Hunter's Path | Einris Brightspear @ 1453:67.3,36.2
[NIGHTELF,HUNTER] turnin 6722 The Hunter's Path | Dazalar @ 1438:56.7,59.5
[HUNTER] note Class quests: Taming the Beast (level 10)
[HUNTER] accept 94792 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[HUNTER] do 94792 Taming the Beast | Use the Taming Rod to tame a Rockhide Boar. Practice your skills… @ 1429:57.2,76.4
[HUNTER] turnin 94792 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[HUNTER] accept 94863 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[HUNTER] do 94863 Taming the Beast | Use the Taming Rod to tame a Gray Forest Wolf. Practice your skills… @ 1429:65.1,64.4
[HUNTER] turnin 94863 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[DWARF,NIGHTELF,HUNTER] accept 94864 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[DWARF,NIGHTELF,HUNTER] do 94864 Taming the Beast | Use the Taming Rod to tame a Young Forest Bear. Practice your skills… @ 1429:63.3,77.0
[DWARF,NIGHTELF,HUNTER] turnin 94864 Taming the Beast | Josephine Carson @ 1429:41.1,66.2
[DWARF,NIGHTELF,HUNTER] accept 94793 Training the Beast | Josephine Carson @ 1429:41.1,66.2
[DWARF,NIGHTELF,HUNTER] turnin 94793 Training the Beast | Isaac Chan @ 1429:41.8,66.4
[GNOME,PRIEST] note Class quests: Confounding Flash (level 10)
[GNOME,PRIEST] accept 94817 Confounding Flash | High Priestess Mims @ 1455:24.8,10.0
[GNOME,PRIEST] turnin 94817 Confounding Flash | High Priestess Mims @ 1455:24.8,10.0
[GNOME,PRIEST] note Class quests: Confounding Flash (level 10)
[GNOME,PRIEST] accept 94824 Confounding Flash | Maxan Anvol @ 1426:47.3,52.2
[GNOME,PRIEST] turnin 94824 Confounding Flash | High Priestess Mims @ 1455:24.8,10.0
[SKYBORNE,DRUID] note Class quests: Child of Nature (level 10)
[SKYBORNE,DRUID] accept 94912 Child of Nature | Archmage Ansirem Runeweaver @ 1416:14.2,59.7
[SKYBORNE,DRUID] turnin 94912 Child of Nature | Sheldras Moontree @ 1453:35.8,67.4
[SKYBORNE,DRUID] note Class quests: Moonglade (level 10)
[SKYBORNE,DRUID] accept 94914 Moonglade | Sheldras Moontree @ 1453:35.8,67.4
[SKYBORNE,DRUID] turnin 94914 Moonglade | Dendrite Starblaze @ 1450:56.2,30.6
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
[DWARF,PALADIN] note Class quests: Tome of Divinity (level 12)
[DWARF,PALADIN] accept 2997 Tome of Divinity | Azar Stronghammer @ 1426:47.6,52.1
[DWARF,PALADIN] turnin 2997 Tome of Divinity | Tiza Battleforge @ 1455:27.6,12.2
[HUMAN,PALADIN] note Class quests: Tome of Divinity (level 12)
[HUMAN,PALADIN] accept 2998 Tome of Divinity | Brother Wilhelm @ 1429:41.1,66.0
[HUMAN,PALADIN] turnin 2998 Tome of Divinity | Duthorian Rall @ 1453:50.5,47.5
[DWARF,PALADIN] note Class quests: Tome of Divinity (level 12)
[DWARF,PALADIN] accept 2999 Tome of Divinity | Brandur Ironhammer @ 1455:23.1,6.1
[DWARF,PALADIN] turnin 2999 Tome of Divinity | Tiza Battleforge @ 1455:27.6,12.2
[DWARF,PALADIN] note Class quests: Tome of Divinity (level 12)
[DWARF,PALADIN] accept 3000 Tome of Divinity | Lord Grayson Shadowbreaker @ 1453:48.4,50.2
[DWARF,PALADIN] turnin 3000 Tome of Divinity | Tiza Battleforge @ 1455:27.6,12.2
[NIGHTELF,PRIEST] note Class quests: In Favor of Elune (level 5)
[NIGHTELF,PRIEST] accept 5622 In Favor of Elune | Shanda @ 1438:59.2,40.4
[NIGHTELF,PRIEST] turnin 5622 In Favor of Elune | Laurna Morninglight @ 1438:55.6,56.8
[NIGHTELF,PRIEST] accept 5621 Garments of the Moon | Laurna Morninglight @ 1438:55.6,56.8
[NIGHTELF,PRIEST] do 5621 Garments of the Moon | Find Sentinel Shaya and heal her wounds using Lesser Heal (Rank 2)… @ 1438:57.2,63.5
[NIGHTELF,PRIEST] turnin 5621 Garments of the Moon | Laurna Morninglight @ 1438:55.6,56.8
[HUMAN,PRIEST] note Class quests: In Favor of the Light (level 5)
[HUMAN,PRIEST] accept 5623 In Favor of the Light | Priestess Anetta @ 1429:49.8,39.5
[HUMAN,PRIEST] turnin 5623 In Favor of the Light | Priestess Josetta @ 1429:43.3,65.7
[HUMAN,PRIEST] accept 5624 Garments of the Light | Priestess Josetta @ 1429:43.3,65.7
[HUMAN,PRIEST] do 5624 Garments of the Light | Find Guard Roberts and heal his wounds using Lesser Heal (Rank 2)… @ 1429:48.1,68.0
[HUMAN,PRIEST] turnin 5624 Garments of the Light | Priestess Josetta @ 1429:43.3,65.7
[DWARF,GNOME,PRIEST] note Class quests: In Favor of the Light (level 5)
[DWARF,GNOME,PRIEST] accept 5626 In Favor of the Light | Branstock Khalder @ 1426:28.6,66.4
[DWARF,GNOME,PRIEST] turnin 5626 In Favor of the Light | Maxan Anvol @ 1426:47.3,52.2
[DWARF,GNOME,PRIEST] accept 5625 Garments of the Light | Maxan Anvol @ 1426:47.3,52.2
[DWARF,GNOME,PRIEST] do 5625 Garments of the Light | Find Mountaineer Dolf and heal his wounds using Lesser Heal (Rank 2)… @ 1426:45.8,54.6
[DWARF,GNOME,PRIEST] turnin 5625 Garments of the Light | Maxan Anvol @ 1426:47.3,52.2
[NIGHTELF,PRIEST] note Class quests: Returning Home (level 10)
[NIGHTELF,PRIEST] accept 5628 Returning Home | Priestess Josetta @ 1429:43.3,65.7
[NIGHTELF,PRIEST] turnin 5628 Returning Home | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] accept 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] turnin 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] note Class quests: Returning Home (level 10)
[NIGHTELF,PRIEST] accept 5629 Returning Home | Laurna Morninglight @ 1438:55.6,56.8
[NIGHTELF,PRIEST] turnin 5629 Returning Home | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] accept 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] turnin 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] note Class quests: Returning Home (level 10)
[NIGHTELF,PRIEST] accept 5630 Returning Home | Maxan Anvol @ 1426:47.3,52.2
[NIGHTELF,PRIEST] turnin 5630 Returning Home | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] accept 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] turnin 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] note Class quests: Returning Home (level 10)
[NIGHTELF,PRIEST] accept 5631 Returning Home | Brother Joshua @ 1453:49.5,45.2
[NIGHTELF,PRIEST] turnin 5631 Returning Home | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] accept 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] turnin 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] note Class quests: Returning Home (level 10)
[NIGHTELF,PRIEST] accept 5632 Returning Home | Nara Meideros @ 1453:35.7,63.2
[NIGHTELF,PRIEST] turnin 5632 Returning Home | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] accept 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] turnin 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] note Class quests: Returning Home (level 10)
[NIGHTELF,PRIEST] accept 5633 Returning Home | Braenna Flintcrag @ 1455:24.4,9.2
[NIGHTELF,PRIEST] turnin 5633 Returning Home | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] accept 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] turnin 5627 Stars of Elune | Priestess Alathea @ 1457:39.5,81.2
[DWARF,PRIEST] note Class quests: Desperate Prayer (level 10)
[DWARF,PRIEST] accept 5634 Desperate Prayer | Lariia @ 1457:40.4,88.7
[DWARF,PRIEST] turnin 5634 Desperate Prayer | High Priestess Laurena @ 1453:49.5,44.6
[DWARF,PRIEST] note Class quests: Desperate Prayer (level 10)
[DWARF,PRIEST] accept 5635 Desperate Prayer | Maxan Anvol @ 1426:47.3,52.2
[DWARF,PRIEST] turnin 5635 Desperate Prayer | High Priestess Laurena @ 1453:49.5,44.6
[DWARF,PRIEST] note Class quests: Desperate Prayer (level 10)
[DWARF,PRIEST] accept 5636 Desperate Prayer | Laurna Morninglight @ 1438:55.6,56.8
[DWARF,PRIEST] turnin 5636 Desperate Prayer | High Priestess Laurena @ 1453:49.5,44.6
[DWARF,PRIEST] note Class quests: Desperate Prayer (level 10)
[DWARF,PRIEST] accept 5637 Desperate Prayer | Priestess Josetta @ 1429:43.3,65.7
[DWARF,PRIEST] turnin 5637 Desperate Prayer | High Priestess Laurena @ 1453:49.5,44.6
[DWARF,PRIEST] note Class quests: Desperate Prayer (level 10)
[DWARF,PRIEST] accept 5638 Desperate Prayer | Nara Meideros @ 1453:35.7,63.2
[DWARF,PRIEST] turnin 5638 Desperate Prayer | High Priestess Laurena @ 1453:49.5,44.6
[DWARF,PRIEST] note Class quests: Desperate Prayer (level 10)
[DWARF,PRIEST] accept 5639 Desperate Prayer | High Priest Rohan @ 1455:24.7,8.2
[DWARF,PRIEST] turnin 5639 Desperate Prayer | High Priestess Laurena @ 1453:49.5,44.6
[WARLOCK] note Class quests: The Stolen Tome (level 1)
[WARLOCK] accept 1598 The Stolen Tome | Drusilla La Salle @ 1429:49.9,42.6
[WARLOCK] do 1598 The Stolen Tome | Retrieve the Powers of the Void for Drusilla La Salle. @ 1429:56.7,44.0
[WARLOCK] turnin 1598 The Stolen Tome | Drusilla La Salle @ 1429:49.9,42.6
[WARLOCK] note Class quests: Beginnings (level 1)
[WARLOCK] accept 1599 Beginnings | Alamar Grimm @ 1426:28.6,66.1
[WARLOCK] do 1599 Beginnings | Bring 3 Feather Charms to Alamar Grimm in Anvilmar. @ 1426:30.4,80.9
[WARLOCK] turnin 1599 Beginnings | Alamar Grimm @ 1426:28.6,66.1
[MAGE] note Class quests: Speak with Belann (level 10)
[MAGE] accept 93791 Speak with Belann | Anathamaas Aetherwind @ 2521:65.9,80.6
[MAGE] turnin 93791 Speak with Belann | Belann Windwood @ 2521:62.9,77.4
[MAGE] accept 93797 Boughs in the Wind | Belann Windwood @ 2521:62.9,77.4
[MAGE] turnin 93797 Boughs in the Wind | Belann Windwood @ 2521:62.9,77.4
[HUMAN,PALADIN] note Class quests: Tome of Divinity (level 12)
[HUMAN,PALADIN] accept 3681 Tome of Divinity | Brandur Ironhammer @ 1455:23.1,6.1
[HUMAN,PALADIN] turnin 3681 Tome of Divinity | Duthorian Rall @ 1453:50.5,47.5
[WARRIOR] note Class quests: A Warrior's Training (level 10)
[WARRIOR] accept 1638 A Warrior's Training | Lyria Du Lac @ 1429:41.1,65.8
[WARRIOR] turnin 1638 A Warrior's Training | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] accept 1639 Bartleby the Drunk | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] turnin 1639 Bartleby the Drunk | Bartleby @ 1453:76.8,52.5
[WARRIOR] accept 1640 Beat Bartleby | Bartleby @ 1453:76.8,52.5
[WARRIOR] turnin 1640 Beat Bartleby | Bartleby @ 1453:76.8,52.5
[WARRIOR] accept 1665 Bartleby's Mug | Bartleby @ 1453:76.8,52.5
[WARRIOR] turnin 1665 Bartleby's Mug | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] accept 1666 Marshal Haggard | Harry Burlguard @ 1453:77.1,53.3
[WARRIOR] turnin 1666 Marshal Haggard | Marshal Haggard @ 1429:84.6,69.4
[WARRIOR] accept 1667 Dead-tooth Jack | Marshal Haggard @ 1429:84.6,69.4
[WARRIOR] do 1667 Dead-tooth Jack | Retrieve Haggard's Badge from Dead-tooth Jack's camp, and return to… @ 1429:89.3,78.9
[WARRIOR] turnin 1667 Dead-tooth Jack | Marshal Haggard @ 1429:84.6,69.4
[HUMAN,PALADIN] note Class quests: The Tome of Divinity (level 12)
[HUMAN,PALADIN] accept 1641 The Tome of Divinity | Duthorian Rall @ 1453:50.5,47.5
[HUMAN,PALADIN] turnin 1641 The Tome of Divinity | Duthorian Rall @ 1453:50.5,47.5
[DWARF,PALADIN] note Class quests: The Tome of Divinity (level 12)
[DWARF,PALADIN] accept 1645 The Tome of Divinity | Tiza Battleforge @ 1455:27.6,12.2
[DWARF,PALADIN] turnin 1645 The Tome of Divinity | Tiza Battleforge @ 1455:27.6,12.2
[WARRIOR] note Class quests: Muren Stormpike (level 10)
[WARRIOR] accept 1679 Muren Stormpike | Granis Swiftaxe @ 1426:47.4,52.6
[WARRIOR] turnin 1679 Muren Stormpike | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] accept 1678 Vejrek | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] do 1678 Vejrek | Bring Vejrek's Head to Muren Stormpike in Ironforge. @ 1426:27.8,58.0
[WARRIOR] turnin 1678 Vejrek | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] accept 1680 Tormus Deepforge | Muren Stormpike @ 1455:70.8,90.3
[WARRIOR] turnin 1680 Tormus Deepforge | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] accept 1681 Ironband's Compound | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] do 1681 Ironband's Compound | Bring a load of Umbral Ore to Tormus Deepforge in Ironforge. @ 1426:78.0,62.2
[WARRIOR] turnin 1681 Ironband's Compound | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] accept 1682 Grey Iron Weapons | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] turnin 1682 Grey Iron Weapons | Tormus Deepforge @ 1455:48.6,42.5
[WARRIOR] note Class quests: Elanaria (level 10)
[WARRIOR] accept 1684 Elanaria | Kyra Windblade @ 1438:56.2,59.2
[WARRIOR] turnin 1684 Elanaria | Elanaria @ 1457:57.3,34.6
[WARRIOR] accept 1683 Vorlus Vilehoof | Elanaria @ 1457:57.3,34.6
[WARRIOR] do 1683 Vorlus Vilehoof | Bring the Horn of Vorlus to Elanaria in Darnassus. @ 1438:47.2,63.6
[WARRIOR] turnin 1683 Vorlus Vilehoof | Elanaria @ 1457:57.3,34.6
[WARRIOR] accept 1686 The Shade of Elura | Elanaria @ 1457:57.3,34.6
[WARRIOR] do 1686 The Shade of Elura | Bring 8 loads of Elunite Ore and the Medallion of Elura to Elanaria… @ 1439:32.2,44.4
[WARRIOR] turnin 1686 The Shade of Elura | Elanaria @ 1457:57.3,34.6
[WARRIOR] accept 1692 Smith Mathiel | Elanaria @ 1457:57.3,34.6
[WARRIOR] turnin 1692 Smith Mathiel | Mathiel @ 1457:59.5,45.4
[WARRIOR] accept 1693 Weapons of Elunite | Mathiel @ 1457:59.5,45.4
[WARRIOR] turnin 1693 Weapons of Elunite | Mathiel @ 1457:59.5,45.4
[WARLOCK] note Class quests: Gakin's Summons (level 10)
[WARLOCK] accept 1685 Gakin's Summons | Remen Marcot @ 1429:44.5,66.3
[WARLOCK] turnin 1685 Gakin's Summons | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] note Class quests: Surena Caledon (level 10)
[WARLOCK] accept 1688 Surena Caledon | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] do 1688 Surena Caledon | Retrieve Surena's Choker for Gakin the Darkbinder in Stormwind. @ 1429:71.0,80.8
[WARLOCK] turnin 1688 Surena Caledon | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] accept 1689 The Binding | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] turnin 1689 The Binding | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] note Class quests: The Slaughtered Lamb (level 10)
[WARLOCK] accept 1715 The Slaughtered Lamb | Lago Blackwrench @ 1455:47.6,9.3
[WARLOCK] turnin 1715 The Slaughtered Lamb | Gakin the Darkbinder @ 1453:39.2,85.2
[DWARF,PALADIN] note Class quests: The Symbol of Life (level 12)
[DWARF,PALADIN] accept 1789 The Symbol of Life | Tiza Battleforge @ 1455:27.6,12.2
[DWARF,PALADIN] turnin 1789 The Symbol of Life | Tiza Battleforge @ 1455:27.6,12.2
[HUMAN,PALADIN] note Class quests: The Symbol of Life (level 12)
[HUMAN,PALADIN] accept 1790 The Symbol of Life | Duthorian Rall @ 1453:50.5,47.5
[HUMAN,PALADIN] turnin 1790 The Symbol of Life | Duthorian Rall @ 1453:50.5,47.5
[NIGHTELF,DRUID] note Class quests: Moonglade (level 10)
[NIGHTELF,DRUID] accept 5921 Moonglade | Mathrengyl Bearwalker @ 1457:35.4,8.4
[NIGHTELF,DRUID] turnin 5921 Moonglade | Dendrite Starblaze @ 1450:56.2,30.6
[NIGHTELF,DRUID] accept 5929 Great Bear Spirit | Dendrite Starblaze @ 1450:56.2,30.6
[NIGHTELF,DRUID] turnin 5929 Great Bear Spirit | Dendrite Starblaze @ 1450:56.2,30.6
[NIGHTELF,DRUID] accept 5931 Back to Darnassus | Dendrite Starblaze @ 1450:56.2,30.6
[NIGHTELF,DRUID] turnin 5931 Back to Darnassus | Mathrengyl Bearwalker @ 1457:35.4,8.4
[NIGHTELF,DRUID] accept 6001 Body and Heart | Mathrengyl Bearwalker @ 1457:35.4,8.4
[NIGHTELF,DRUID] turnin 6001 Body and Heart | Mathrengyl Bearwalker @ 1457:35.4,8.4
[NIGHTELF,DRUID] note Class quests: Heeding the Call (level 10)
[NIGHTELF,DRUID] accept 5923 Heeding the Call | Kal @ 1438:56.0,61.6
[NIGHTELF,DRUID] turnin 5923 Heeding the Call | Mathrengyl Bearwalker @ 1457:35.4,8.4
[NIGHTELF,DRUID] note Class quests: Heeding the Call (level 10)
[NIGHTELF,DRUID] accept 5924 Heeding the Call | Fylerian Nightwing @ 1457:33.5,8.3
[NIGHTELF,DRUID] turnin 5924 Heeding the Call | Mathrengyl Bearwalker @ 1457:35.4,8.4
[NIGHTELF,DRUID] note Class quests: Heeding the Call (level 10)
[NIGHTELF,DRUID] accept 5925 Heeding the Call | Denatharion @ 1457:34.8,7.4
[NIGHTELF,DRUID] turnin 5925 Heeding the Call | Mathrengyl Bearwalker @ 1457:35.4,8.4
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
[GNOME,HUMAN,MAGE] note Class quests: Speak with Jennea (level 10)
[GNOME,HUMAN,MAGE] accept 1860 Speak with Jennea | Zaldimar Wefhellt @ 1429:43.2,66.2
[GNOME,HUMAN,MAGE] turnin 1860 Speak with Jennea | Jennea Cannon @ 1453:49.6,85.8
[GNOME,HUMAN,MAGE] accept 1861 Mirror Lake | Jennea Cannon @ 1453:49.6,85.8
[GNOME,HUMAN,MAGE] turnin 1861 Mirror Lake | Jennea Cannon @ 1453:49.6,85.8
[GNOME,HUMAN,MAGE] note Class quests: Speak with Bink (level 10)
[GNOME,HUMAN,MAGE] accept 1879 Speak with Bink | Magis Sparkmantle @ 1426:47.5,52.1
[GNOME,HUMAN,MAGE] turnin 1879 Speak with Bink | Bink @ 1455:27.2,8.3
[GNOME,HUMAN,MAGE] accept 1880 Mage-tastic Gizmonitor | Bink @ 1455:27.2,8.3
[GNOME,HUMAN,MAGE] do 1880 Mage-tastic Gizmonitor | Bring Bink her Mage-tastic Gizmonitor. @ 1426:27.7,36.4
[GNOME,HUMAN,MAGE] turnin 1880 Mage-tastic Gizmonitor | Bink @ 1455:27.2,8.3
[MAGE] note Class quests: Speak with Un'thuwa (level 10)
[MAGE] accept 1883 Speak with Un'thuwa | Uthel'nay @ 1454:39.2,86.3
[MAGE] turnin 1883 Speak with Un'thuwa | Un'Thuwa @ 1411:56.3,75.1
[GNOME,HUMAN,MAGE] note Class quests: Report to Jennea (level 15)
[GNOME,HUMAN,MAGE] accept 1919 Report to Jennea | Dink @ 1455:27.2,8.6
[GNOME,HUMAN,MAGE] turnin 1919 Report to Jennea | Jennea Cannon @ 1453:49.6,85.8
[GNOME,HUMAN,MAGE] accept 1920 Investigate the Blue Recluse | Jennea Cannon @ 1453:49.6,85.8
[GNOME,HUMAN,MAGE] do 1920 Investigate the Blue Recluse | Obtain a Cantation of Manifestation and a Chest of Containment… @ 1453:49.5,85.5
[GNOME,HUMAN,MAGE] turnin 1920 Investigate the Blue Recluse | Jennea Cannon @ 1453:49.6,85.8
[GNOME,HUMAN,MAGE] accept 1921 Gathering Materials | Jennea Cannon @ 1453:49.6,85.8
[GNOME,HUMAN,MAGE] do 1921 Gathering Materials | Bring 10 Linen Cloth and the 6 Charged Rift Gems to Wynne Larson in… @ 1453:49.8,85.8
[GNOME,HUMAN,MAGE] turnin 1921 Gathering Materials | Wynne Larson @ 1453:51.8,83.5
[GNOME,HUMAN,MAGE] accept 1941 Manaweave Robe | Wynne Larson @ 1453:51.8,83.5
[GNOME,HUMAN,MAGE] turnin 1941 Manaweave Robe | Wynne Larson @ 1453:51.8,83.5
[NIGHTELF,HUNTER] note Class quests: Taming the Beast (level 10)
[NIGHTELF,HUNTER] accept 6063 Taming the Beast | Dazalar @ 1438:56.7,59.5
[NIGHTELF,HUNTER] turnin 6063 Taming the Beast | Dazalar @ 1438:56.7,59.5
[NIGHTELF,HUNTER] accept 6101 Taming the Beast | Dazalar @ 1438:56.7,59.5
[NIGHTELF,HUNTER] turnin 6101 Taming the Beast | Dazalar @ 1438:56.7,59.5
[NIGHTELF,HUNTER] accept 6102 Taming the Beast | Dazalar @ 1438:56.7,59.5
[NIGHTELF,HUNTER] turnin 6102 Taming the Beast | Dazalar @ 1438:56.7,59.5
[NIGHTELF,HUNTER] accept 6103 Training the Beast | Dazalar @ 1438:56.7,59.5
[NIGHTELF,HUNTER] turnin 6103 Training the Beast | Jocaste @ 1457:40.4,8.6
[DWARF,HUNTER] note Class quests: Taming the Beast (level 10)
[DWARF,HUNTER] accept 6064 Taming the Beast | Grif Wildheart @ 1426:45.8,53.0
[DWARF,HUNTER] turnin 6064 Taming the Beast | Grif Wildheart @ 1426:45.8,53.0
[DWARF,HUNTER] accept 6084 Taming the Beast | Grif Wildheart @ 1426:45.8,53.0
[DWARF,HUNTER] turnin 6084 Taming the Beast | Grif Wildheart @ 1426:45.8,53.0
[DWARF,HUNTER] accept 6085 Taming the Beast | Grif Wildheart @ 1426:45.8,53.0
[DWARF,HUNTER] turnin 6085 Taming the Beast | Grif Wildheart @ 1426:45.8,53.0
[DWARF,HUNTER] accept 6086 Training the Beast | Grif Wildheart @ 1426:45.8,53.0
[DWARF,HUNTER] turnin 6086 Training the Beast | Belia Thundergranite @ 1455:70.9,85.8
[NIGHTELF,HUNTER] note Class quests: The Hunter's Path (level 10)
[NIGHTELF,HUNTER] accept 6071 The Hunter's Path | Jocaste @ 1457:40.4,8.6
[NIGHTELF,HUNTER] turnin 6071 The Hunter's Path | Dazalar @ 1438:56.7,59.5
[NIGHTELF,HUNTER] note Class quests: The Hunter's Path (level 10)
[NIGHTELF,HUNTER] accept 6072 The Hunter's Path | Ayanna Everstride @ 1438:58.7,40.5
[NIGHTELF,HUNTER] turnin 6072 The Hunter's Path | Dazalar @ 1438:56.7,59.5
[NIGHTELF,HUNTER] note Class quests: The Hunter's Path (level 10)
[NIGHTELF,HUNTER] accept 6073 The Hunter's Path | Dorion @ 1457:42.2,7.3
[NIGHTELF,HUNTER] turnin 6073 The Hunter's Path | Dazalar @ 1438:56.7,59.5
[DWARF,HUNTER] note Class quests: The Hunter's Path (level 10)
[DWARF,HUNTER] accept 6074 The Hunter's Path | Thorgas Grimson @ 1426:29.2,67.5
[DWARF,HUNTER] turnin 6074 The Hunter's Path | Grif Wildheart @ 1426:45.8,53.0
[DWARF,HUNTER] note Class quests: The Hunter's Path (level 10)
[DWARF,HUNTER] accept 6075 The Hunter's Path | Regnus Thundergranite @ 1455:69.9,82.9
[DWARF,HUNTER] turnin 6075 The Hunter's Path | Grif Wildheart @ 1426:45.8,53.0
[DWARF,HUNTER] note Class quests: The Hunter's Path (level 10)
[DWARF,HUNTER] accept 6076 The Hunter's Path | Einris Brightspear @ 1453:67.3,36.2
[DWARF,HUNTER] turnin 6076 The Hunter's Path | Grif Wildheart @ 1426:45.8,53.0
[NIGHTELF,SKYBORNE,DRUID] note Class quests: Lessons Anew (level 14)
[NIGHTELF,SKYBORNE,DRUID] accept 6121 Lessons Anew | Mathrengyl Bearwalker @ 1457:35.4,8.4
[NIGHTELF,SKYBORNE,DRUID] turnin 6121 Lessons Anew | Dendrite Starblaze @ 1450:56.2,30.6
[NIGHTELF,SKYBORNE,DRUID] accept 6122 The Principal Source | Dendrite Starblaze @ 1450:56.2,30.6
[NIGHTELF,SKYBORNE,DRUID] turnin 6122 The Principal Source | Alanndarian Nightsong @ 1439:37.7,40.7
[NIGHTELF,SKYBORNE,DRUID] accept 6123 Gathering the Cure | Alanndarian Nightsong @ 1439:37.7,40.7
[NIGHTELF,SKYBORNE,DRUID] do 6123 Gathering the Cure | Bring 5 Earthroot and 12 Lunar Funguses to Alanndarian Nightsong in… @ 1439:44.0,50.5
[NIGHTELF,SKYBORNE,DRUID] turnin 6123 Gathering the Cure | Alanndarian Nightsong @ 1439:37.7,40.7
[NIGHTELF,SKYBORNE,DRUID] accept 6124 Curing the Sick | Alanndarian Nightsong @ 1439:37.7,40.7
[NIGHTELF,SKYBORNE,DRUID] turnin 6124 Curing the Sick | Dendrite Starblaze @ 1450:56.2,30.6
[NIGHTELF,DRUID] accept 6125 Power over Poison | Dendrite Starblaze @ 1450:56.2,30.6
[NIGHTELF,DRUID] turnin 6125 Power over Poison | Mathrengyl Bearwalker @ 1457:35.4,8.4
[DWARF,GNOME,SHAMAN] note Class quests: Call of Earth (level 4)
[DWARF,GNOME,SHAMAN] accept 96243 Call of Earth | Eldrun Stormbreaker @ 1455:46.2,13.0
[DWARF,GNOME,SHAMAN] turnin 96243 Call of Earth | Teo Hammerstorm @ 1426:28.8,66.2
note Travel to Loch Modan
learnflight 8 Learn the flight point: Thelsamar, Loch Modan @ 1432:33.9,50.8
accept 224 In Defense of the King's Lands | Mountaineer Cobbleflint @ 1432:22.1,73.1
accept 267 The Trogg Threat | Captain Rugelfuss @ 1432:23.2,73.7
accept 86585 Banner of the Fallen | Mountaineer Ylva @ 1432:31.8,86.4
do 86585 Banner of the Fallen | Raise the standard of Ironforge, call out the trogg Headsplitter and… @ 1432:31.8,86.2
turnin 86585 Banner of the Fallen | Captain Rugelfuss @ 1432:23.2,73.7
do 224 In Defense of the King's Lands | Mountaineer Cobbleflint of the southern guard tower wants you to kill… @ 1432:32.4,72.4
do 267 The Trogg Threat | Bring 8 Trogg Stone Teeth to Captain Rugelfuss in the southern guard… @ 1432:35.0,76.3
turnin 267 The Trogg Threat | Captain Rugelfuss @ 1432:23.2,73.7
turnin 224 In Defense of the King's Lands | Mountaineer Cobbleflint @ 1432:22.1,73.1
accept 237 In Defense of the King's Lands | Mountaineer Gravelgaw @ 1432:23.5,76.4
do 237 In Defense of the King's Lands | Mountaineer Gravelgaw in the southern guard tower wants you to kill… @ 1432:34.8,82.4
turnin 237 In Defense of the King's Lands | Mountaineer Gravelgaw @ 1432:23.5,76.4
accept 263 In Defense of the King's Lands | Mountaineer Wallbang @ 1432:23.5,74.5
accept 416 Rat Catching | Mountaineer Kadrell @ 1432:34.2,47.8
accept 1339 Mountaineer Stormpike's Task | Mountaineer Kadrell @ 1432:34.2,47.8
[DWARF,GNOME] accept 6387 Honor Students | Brock Stoneseeker @ 1432:37.0,47.8
accept 436 Ironband's Excavation | Jern Hornhelm @ 1432:37.2,47.4
[DWARF,GNOME] turnin 6387 Honor Students | Thorgrum Borrelson @ 1432:33.9,51.0
[DWARF,GNOME] accept 6391 Ride to Ironforge | Thorgrum Borrelson @ 1432:33.9,51.0
accept 86614 Silver of the Waves | Discarded Fishing Toolbox @ 1432:45.6,43.5
turnin 86614 Silver of the Waves | Khara Deepwater @ 1432:40.3,39.3
accept 2038 Bingles' Missing Supplies | Bingles Blastenheimer @ 1432:63.6,47.9
accept 298 Excavation Progress Report | Prospector Ironband @ 1432:65.9,65.6
turnin 436 Ironband's Excavation | Magmar Fellhew @ 1432:64.9,66.7
accept 297 Gathering Idols | Magmar Fellhew @ 1432:64.9,66.7
do 297 Gathering Idols | Bring Magmar Fellhew 8 Carved Stone Idols. @ 1432:70.6,64.8
turnin 297 Gathering Idols | Magmar Fellhew @ 1432:64.9,66.7
accept 86758 Twisting the Knife | Marek Ironheart @ 1432:81.8,61.7
accept 257 A Hunter's Boast | Daryl the Youngling @ 1432:83.5,65.5
do 257 A Hunter's Boast | Kill 6 Mountain Buzzards and return to Daryl the Youngling in the… @ 1432:75.8,70.5
turnin 257 A Hunter's Boast | Daryl the Youngling @ 1432:83.5,65.5
accept 258 A Hunter's Challenge | Daryl the Youngling @ 1432:83.5,65.5
turnin 298 Excavation Progress Report | Jern Hornhelm @ 1432:37.2,47.4
accept 301 Report to Ironforge | Jern Hornhelm @ 1432:37.2,47.4
turnin 1339 Mountaineer Stormpike's Task | Mountaineer Stormpike @ 1432:24.8,18.4
accept 307 Filthy Paws | Mountaineer Stormpike @ 1432:24.8,18.4
accept 1338 Stormpike's Order | Mountaineer Stormpike @ 1432:24.8,18.4
accept 250 A Dark Threat Looms | Chief Engineer Hinderweir VII @ 1432:46.0,13.6
turnin 250 A Dark Threat Looms | Suspicious Barrel @ 1432:56.0,13.2
accept 199 A Dark Threat Looms | Suspicious Barrel @ 1432:56.0,13.2
turnin 199 A Dark Threat Looms | Chief Engineer Hinderweir VII @ 1432:46.0,13.6
accept 161 A Dark Threat Looms | Chief Engineer Hinderweir VII @ 1432:46.0,13.6
do 2038 Bingles' Missing Supplies | Find and return Bingles' supplies: @ 1432:51.8,24.1
turnin 2038 Bingles' Missing Supplies | Bingles Blastenheimer @ 1432:63.6,47.9
do 86758 Twisting the Knife | Find and defeat the crocolisk Daggerfang and bring back Marek's knife. @ 1432:62.9,46.9
do 258 A Hunter's Challenge | Kill 5 Elder Mountain Boars and return to Daryl the Youngling in the… @ 1432:64.9,38.8
turnin 86758 Twisting the Knife | Marek Ironheart @ 1432:81.8,61.7
turnin 258 A Hunter's Challenge | Daryl the Youngling @ 1432:83.5,65.5
do 263 In Defense of the King's Lands | Mountaineer Wallbang in the southern guard tower wants you to kill 10… @ 1432:38.1,87.7
turnin 263 In Defense of the King's Lands | Mountaineer Wallbang @ 1432:23.5,74.5
accept 217 In Defense of the King's Lands | Captain Rugelfuss @ 1432:23.2,73.7
do 217 In Defense of the King's Lands | Kill the Trogg leader, Grawmug, and his two guards, Gnasher and… @ 1432:34.6,90.5
turnin 217 In Defense of the King's Lands | Captain Rugelfuss @ 1432:23.2,73.7
do 307 Filthy Paws | Go to the Silver Stream Mine and collect 4 loads of Miners' Gear. @ 1432:35.3,24.4
do 416 Rat Catching | Bring 12 Tunnel Rat Ears to Mountaineer Kadrell in Thelsamar. @ 1432:35.5,23.9
turnin 307 Filthy Paws | Mountaineer Stormpike @ 1432:24.8,18.4
turnin 416 Rat Catching | Mountaineer Kadrell @ 1432:34.2,47.8
[NIGHTELF,DRUID] note Class quests: A Lesson to Learn (level 16)
[NIGHTELF,DRUID] accept 27 A Lesson to Learn | Mathrengyl Bearwalker @ 1457:35.4,8.4
[NIGHTELF,DRUID] turnin 27 A Lesson to Learn | Dendrite Starblaze @ 1450:56.2,30.6
[NIGHTELF,DRUID] accept 29 Trial of the Lake | Dendrite Starblaze @ 1450:56.2,30.6
[NIGHTELF,DRUID] turnin 29 Trial of the Lake | Tajarri @ 1450:36.5,40.1
[NIGHTELF,DRUID] accept 272 Trial of the Sea Lion | Tajarri @ 1450:36.5,40.1
[NIGHTELF,DRUID] turnin 272 Trial of the Sea Lion | Dendrite Starblaze @ 1450:56.2,30.6
[NIGHTELF,DRUID] accept 5061 Aquatic Form | Dendrite Starblaze @ 1450:56.2,30.6
[NIGHTELF,DRUID] turnin 5061 Aquatic Form | Mathrengyl Bearwalker @ 1457:35.4,8.4
[ROGUE] note Class quests: Redridge Rendezvous (level 16)
[ROGUE] accept 2281 Redridge Rendezvous | Renzik "The Shiv" @ 1453:78.3,71.1
[ROGUE] turnin 2281 Redridge Rendezvous | Lucius @ 1433:23.0,52.0
[ROGUE] accept 2282 Alther's Mill | Lucius @ 1433:23.0,52.0
[ROGUE] do 2282 Alther's Mill | Open Lucius's Lockbox, recover the Token of Thievery and return it to… @ 1433:47.0,44.7
[ROGUE] turnin 2282 Alther's Mill | Lucius @ 1433:23.0,52.0
[ROGUE] note Class quests: Horns of Nez'ra (level 16)
[ROGUE] accept 2358 Horns of Nez'ra | Arantir @ 1433:23.0,52.3
[ROGUE] do 2358 Horns of Nez'ra | Return the Horns of Nez'ra to Arantir's Shadow in Lakeshire. @ 1433:61.3,53.3
[ROGUE] turnin 2358 Horns of Nez'ra | Arantir @ 1433:23.0,52.3
note Travel to Redridge Mountains
learnflight 5 Learn the flight point: Lakeshire, Redridge @ 1433:25.3,59.0
turnin 65 The Defias Brotherhood | Wiley the Black @ 1433:21.4,45.4
accept 132 The Defias Brotherhood | Wiley the Black @ 1433:21.4,45.4
accept 129 A Free Lunch | Darcy @ 1433:21.5,44.3
accept 127 Selling Fish | Dockmaster Baren @ 1433:22.6,47.4
accept 125 The Lost Tools | Foreman Oslow @ 1433:27.1,48.6
accept 120 Messenger to Stormwind | Magistrate Solomon @ 1433:24.9,44.5
accept 3741 Hilary's Necklace | Shawn @ 1433:24.2,53.6
do 3741 Hilary's Necklace | Find Hilary's Necklace, and return it to Hilary in Lakeshire. @ 1433:20.6,54.0
turnin 3741 Hilary's Necklace | Hilary @ 1433:24.1,53.6
accept 98387 Blackrock Blockade | Marshal Marris @ 1433:28.4,49.0
do 125 The Lost Tools | Foreman Oslow of Lakeshire wants you to retrieve his toolbox from the… @ 1433:36.4,54.7
turnin 125 The Lost Tools | Foreman Oslow @ 1433:27.1,48.6
accept 89 The Everstill Bridge | Foreman Oslow @ 1433:27.1,48.6
turnin 129 A Free Lunch | Guard Parker @ 1433:10.4,71.3
accept 130 Visit the Herbalist | Guard Parker @ 1433:10.4,71.3
accept 244 Encroaching Gnolls | Guard Parker @ 1433:10.4,71.3
turnin 244 Encroaching Gnolls | Deputy Feldon @ 1433:25.6,60.0
accept 246 Assessing the Threat | Deputy Feldon @ 1433:25.6,60.0
accept 98407 Show of Force | Deputy Feldon @ 1433:25.6,60.0
turnin 130 Visit the Herbalist | Martie Jainrose @ 1433:16.8,46.3
accept 131 Delivering Daffodils | Martie Jainrose @ 1433:16.8,46.3
turnin 131 Delivering Daffodils | Darcy @ 1433:21.5,44.3
do 89 The Everstill Bridge | Bring 5 Iron Pikes and 5 Iron Rivets to Foreman Oslow in Lakeshire. @ 1433:22.3,29.4
turnin 89 The Everstill Bridge | Foreman Oslow @ 1433:27.1,48.6
accept 98386 Alther's Mill | Foreman Oslow @ 1433:27.1,48.6
do 127 Selling Fish | Bring 10 Spotted Sunfish to Dockmaster Baren in Lakeshire. @ 1433:46.3,56.3
turnin 127 Selling Fish | Dockmaster Baren @ 1433:22.6,47.4
do 98407 Show of Force | Collect 5 Spiked Collars from Redridge Thrashers for Deputy Feldon… @ 1433:10.4,66.3
turnin 98407 Show of Force | Deputy Feldon @ 1433:25.6,60.0
do 246 Assessing the Threat | Kill 10 Redridge Mongrels and 6 Redridge Poachers, then report back… @ 1433:26.2,81.1
turnin 246 Assessing the Threat | Deputy Feldon @ 1433:25.6,60.0
do 98386 Alther's Mill | Slay 12 Greater Tarantulas and destroy 6 Tarantula Eggs in Alther's… @ 1433:47.3,42.1
turnin 98386 Alther's Mill | Foreman Oslow @ 1433:27.1,48.6
do 98387 Blackrock Blockade | Bring 8 Stolen Weapons and 10 Blackrock Supplies to Marshal Marris in… @ 1433:69.1,79.1
turnin 98387 Blackrock Blockade | Marshal Marris @ 1433:28.4,49.0
accept 91 Solomon's Law | Bailiff Conacher @ 1433:24.6,44.3
do 91 Solomon's Law | Bring 10 Shadowhide Pendants to Bailiff Conacher in the Lakeshire… @ 1433:73.8,47.4
turnin 91 Solomon's Law | Bailiff Conacher @ 1433:24.6,44.3
[DUNGEON1581] note Dungeon: The Deadmines, levels 17 to 26. Not for you? Skip this dungeon in the ... menu.
[DUNGEON1581] accept 167 Oh Brother. . . | Wilder Thistlenettle @ 1453:70.3,40.8
[DUNGEON1581] accept 168 Collecting Memories | Wilder Thistlenettle @ 1453:70.3,40.8
[DUNGEON1581] accept 2040 Underground Assault | Shoni the Shilent @ 1453:62.6,34.1
[DUNGEON1581] group 36 1581 Find a group for The Deadmines @ 1436:43.0,72.0
[DUNGEON1581] dungeon 36 1581 Run The Deadmines: its quests are done inside @ 1436:43.0,72.0
[DUNGEON1581] turnin 167 Oh Brother. . . | Wilder Thistlenettle @ 1453:70.3,40.8
[DUNGEON1581] turnin 168 Collecting Memories | Wilder Thistlenettle @ 1453:70.3,40.8
[DUNGEON1581] turnin 2040 Underground Assault | Shoni the Shilent @ 1453:62.6,34.1
[DUNGEON718] note Dungeon: Wailing Caverns, levels 17 to 24. Not for you? Skip this dungeon in the ... menu.
[DUNGEON718] accept 959 Trouble at the Docks | Crane Operator Bigglefuzz @ 1413:63.1,37.6
[DUNGEON718] accept 1487 Deviate Eradication | Ebru @ 1413:46.0,35.7
[DUNGEON718] accept 1486 Deviate Hides | Nalpak @ 1413:46.0,35.7
[DUNGEON718] group 43 718 Find a group for Wailing Caverns @ 1413:46.0,36.0
[DUNGEON718] dungeon 43 718 Run Wailing Caverns: its quests are done inside @ 1413:46.0,36.0
[DUNGEON718] turnin 1487 Deviate Eradication | Ebru @ 1413:46.0,35.7
[DUNGEON718] turnin 1486 Deviate Hides | Nalpak @ 1413:46.0,35.7
[DUNGEON718] turnin 959 Trouble at the Docks | Crane Operator Bigglefuzz @ 1413:63.1,37.6
note Travel to Duskwood
learnflight 12 Learn the flight point: Darkshire, Duskwood @ 1431:77.6,44.4
accept 163 Raven Hill | Elaine Carevin @ 1431:75.3,48.8
accept 164 Deliveries to Sven | Elaine Carevin @ 1431:75.3,48.8
accept 245 Eight-Legged Menaces | Watcher Dodds @ 1431:45.1,67.0
turnin 163 Raven Hill | Jitters @ 1431:18.4,56.4
accept 5 Jitters' Growling Gut | Jitters @ 1431:18.4,56.4
turnin 164 Deliveries to Sven | Sven Yorgen @ 1431:7.8,34.1
accept 226 Wolves at Our Heels | Lars @ 1431:7.7,33.2
do 245 Eight-Legged Menaces | Kill 15 Pygmy Venom Web Spiders, and then report back to Watcher… @ 1431:28.8,27.6
do 226 Wolves at Our Heels | Kill 12 Starving Dire Wolves and 8 Rabid Dire Wolves, then return to… @ 1431:30.5,25.6
turnin 226 Wolves at Our Heels | Lars @ 1431:7.7,33.2
turnin 245 Eight-Legged Menaces | Watcher Dodds @ 1431:45.1,67.0
turnin 5 Jitters' Growling Gut | Chef Grual @ 1431:73.8,43.5
note Travel to Stormwind City
learnflight 2 Learn the flight point: Stormwind, Elwynn @ 1453:71.6,72.3
[HUMAN] turnin 6281 Continue to Stormwind | Osric Strang @ 1453:77.2,61.0
[ROGUE] accept 2281 Redridge Rendezvous | Renzik "The Shiv" @ 1453:78.3,71.1
turnin 120 Messenger to Stormwind | General Marcus Jonathan @ 1453:69.2,82.7
accept 121 Messenger to Stormwind | General Marcus Jonathan @ 1453:69.2,82.7
[DWARF,PALADIN] accept 3000 Tome of Divinity | Lord Grayson Shadowbreaker @ 1453:48.4,50.2
turnin 1338 Stormpike's Order | Furen Longbeard @ 1453:64.6,37.2
accept 97220 Philmor's Favor | Manifest Clerk Philmor @ 1453:30.5,28.8
turnin 97220 Philmor's Favor | Elaine Trias @ 1453:66.6,73.4
accept 97222 Gatehouse Goods | Elaine Trias @ 1453:66.6,73.4
do 97222 Gatehouse Goods | Carry the Gatehouse Shipment up the stairs in Trias' shop and leave… @ 1453:66.5,74.8
turnin 97222 Gatehouse Goods | Elaine Trias @ 1453:66.6,73.4
note Travel to Wetlands
learnflight 7 Learn the flight point: Menethil Harbor, Wetlands @ 1437:9.5,59.7
turnin 161 A Dark Threat Looms | Ashlan Stonesmirk @ 1437:50.0,18.2
accept 274 A Dark Threat Looms | Ashlan Stonesmirk @ 1437:50.0,18.2
accept 469 Daily Delivery | Einar Stonegrip @ 1437:49.9,39.4
accept 98197 Spoils of War | Valstag Ironjaw @ 1437:10.1,56.9
turnin 469 Daily Delivery | James Halloran @ 1437:8.6,55.7
do 98197 Spoils of War | Recover 6 Khaz Modan Timber and 30 Khaz Modan Iron from Menethil… @ 1437:11.4,53.0
turnin 98197 Spoils of War | Valstag Ironjaw @ 1437:10.1,56.9
note Travel to Ironforge
learnflight 6 Learn the flight point: Ironforge, Dun Morogh @ 1455:55.9,47.9
[DWARF,GNOME] turnin 6391 Ride to Ironforge | Golnir Bouldertoe @ 1455:51.5,26.3
turnin 301 Report to Ironforge | Prospector Stormpike @ 1455:74.6,11.7
accept 302 Powder to Ironband | Prospector Stormpike @ 1455:74.6,11.7
accept 2039 Find Bingles | Gnoarn @ 1455:69.2,50.5
accept 2041 Speak with Shoni | Gnoarn @ 1455:69.2,50.5
[DWARF,PALADIN] turnin 3000 Tome of Divinity | Tiza Battleforge @ 1455:27.6,12.2
[GNOME,HUMAN,MAGE] accept 1919 Report to Jennea | Dink @ 1455:27.2,8.6
[HUMAN,PALADIN] accept 3681 Tome of Divinity | Brandur Ironhammer @ 1455:23.1,6.1
note Travel to Loch Modan
turnin 274 A Dark Threat Looms | Chief Engineer Hinderweir VII @ 1432:46.0,13.6
turnin 302 Powder to Ironband | Jern Hornhelm @ 1432:37.2,47.4
accept 468 Report to Mountaineer Rockgar | Mountaineer Kadrell @ 1432:34.2,47.8
turnin 2039 Find Bingles | Bingles Blastenheimer @ 1432:63.6,47.9
turnin 468 Report to Mountaineer Rockgar | Mountaineer Rockgar @ 1432:25.4,10.4
[NIGHTELF,SKYBORNE,DRUID] note Class quests: The Great Cat Spirit (level 20)
[NIGHTELF,SKYBORNE,DRUID] accept 98393 The Great Cat Spirit | Mathrengyl Bearwalker @ 1457:35.4,8.4
[NIGHTELF,SKYBORNE,DRUID] turnin 98393 The Great Cat Spirit | Dendrite Starblaze @ 1450:56.2,30.6
[NIGHTELF,DRUID] accept 98394 The Great Cat Spirit | Dendrite Starblaze @ 1450:56.2,30.6
[NIGHTELF,DRUID] turnin 98394 The Great Cat Spirit | Great Cat Spirit @ 1450:58.4,73.5
[NIGHTELF,DRUID] accept 98396 The Great Cat Spirit | Great Cat Spirit @ 1450:58.4,73.5
[NIGHTELF,DRUID] do 98396 The Great Cat Spirit | Recover the Relic of the Fang, Relic of the Claw, and Relic of the… @ 1450:74.4,65.5
[NIGHTELF,DRUID] turnin 98396 The Great Cat Spirit | Great Cat Spirit @ 1450:58.4,73.5
[NIGHTELF,DRUID] accept 98731 Blessings of the Great Cat Spirit | Great Cat Spirit @ 1450:58.4,73.5
[NIGHTELF,DRUID] turnin 98731 Blessings of the Great Cat Spirit | Dendrite Starblaze @ 1450:56.2,30.6
[NIGHTELF,SKYBORNE,DRUID] accept 98397 To Darnassus | Dendrite Starblaze @ 1450:56.2,30.6
[NIGHTELF,SKYBORNE,DRUID] turnin 98397 To Darnassus | Mathrengyl Bearwalker @ 1457:35.4,8.4
[SHAMAN] note Class quests: Call of Water (level 20)
[SHAMAN] accept 94494 Call of Water | Eldrun Stormbreaker @ 1455:46.2,13.0
[SHAMAN] turnin 94494 Call of Water | Norric Lochthane @ 1432:41.8,19.0
[DWARF,SHAMAN] accept 94495 Call of Water | Norric Lochthane @ 1432:41.8,19.0
[DWARF,SHAMAN] turnin 94495 Call of Water | Hervdana Saegrund @ 1437:65.6,76.4
[DWARF,GNOME,SHAMAN] accept 94497 Call of Water | Hervdana Saegrund @ 1437:65.6,76.4
[DWARF,GNOME,SHAMAN] turnin 94497 Call of Water | Hervdana Saegrund @ 1437:65.6,76.4
[DWARF,GNOME,SHAMAN] accept 94499 Call of Water | Hervdana Saegrund @ 1437:65.6,76.4
[DWARF,GNOME,SHAMAN] turnin 94499 Call of Water | Hervdana Saegrund @ 1437:65.6,76.4
[DWARF,GNOME,SHAMAN] accept 94500 Call of Water | Hervdana Saegrund @ 1437:65.6,76.4
[DWARF,GNOME,SHAMAN] turnin 94500 Call of Water | Hervdana Saegrund @ 1437:65.6,76.4
[DWARF,SHAMAN] accept 94501 Call of Water | Hervdana Saegrund @ 1437:65.6,76.4
[DWARF,SHAMAN] turnin 94501 Call of Water | Norric Lochthane @ 1432:41.8,19.0
[DWARF,GNOME,SHAMAN] accept 94502 Call of Water | Norric Lochthane @ 1432:41.8,19.0
[DWARF,GNOME,SHAMAN] do 94502 Call of Water | Drink the Water Sapta and Cleanse the corruption at Stendel's Pond in… @ 1421:38.8,44.3
[DWARF,GNOME,SHAMAN] turnin 94502 Call of Water | Forgotten Shrine @ 1436:45.4,60.1
[SHAMAN] accept 94616 Water Sapta | Norric Lochthane @ 1432:41.8,19.0
[SHAMAN] turnin 94616 Water Sapta | Norric Lochthane @ 1432:41.8,19.0
[ROGUE] note Class quests: Mathias and the Defias (level 20)
[ROGUE] accept 2360 Mathias and the Defias | Master Mathias Shaw @ 1453:78.3,70.7
[ROGUE] turnin 2360 Mathias and the Defias | Agent Kearnen @ 1436:68.5,70.1
[ROGUE] accept 2359 Klaven's Tower | Agent Kearnen @ 1436:68.5,70.1
[ROGUE] do 2359 Klaven's Tower | Steal the Defias Tower Key, break into the Defias Tower and uncover… @ 1436:70.4,73.9
[ROGUE] turnin 2359 Klaven's Tower | Master Mathias Shaw @ 1453:78.3,70.7
[ROGUE] accept 2607 The Touch of Zanzil | Master Mathias Shaw @ 1453:78.3,70.7
[ROGUE] turnin 2607 The Touch of Zanzil | Doc Mixilpixil @ 1453:80.1,69.9
[ROGUE] accept 2608 The Touch of Zanzil | Doc Mixilpixil @ 1453:80.1,69.9
[ROGUE] turnin 2608 The Touch of Zanzil | Doc Mixilpixil @ 1453:80.1,69.9
[ROGUE] accept 2609 The Touch of Zanzil | Doc Mixilpixil @ 1453:80.1,69.9
[ROGUE] do 2609 The Touch of Zanzil | Bring Doc Mixilpixil one bundle of Simple Wildflowers, one Leaded… @ 1453:50.8,60.4
[ROGUE] turnin 2609 The Touch of Zanzil | Doc Mixilpixil @ 1453:80.1,69.9
[DWARF,PRIEST] note Class quests: A Lack of Fear (level 20)
[DWARF,PRIEST] accept 5641 A Lack of Fear | High Priestess Laurena @ 1453:49.5,44.6
[DWARF,PRIEST] turnin 5641 A Lack of Fear | High Priest Rohan @ 1455:24.7,8.2
[DWARF,PRIEST] note Class quests: A Lack of Fear (level 20)
[DWARF,PRIEST] accept 5645 A Lack of Fear | Toldren Deepiron @ 1455:25.2,10.8
[DWARF,PRIEST] turnin 5645 A Lack of Fear | High Priest Rohan @ 1455:24.7,8.2
[DWARF,PRIEST] note Class quests: A Lack of Fear (level 20)
[DWARF,PRIEST] accept 5647 A Lack of Fear | Lariia @ 1457:40.4,88.7
[DWARF,PRIEST] turnin 5647 A Lack of Fear | High Priest Rohan @ 1455:24.7,8.2
[NIGHTELF,PRIEST] note Class quests: Elune's Grace (level 20)
[NIGHTELF,PRIEST] accept 5672 Elune's Grace | Laurna Morninglight @ 1438:55.6,56.8
[NIGHTELF,PRIEST] turnin 5672 Elune's Grace | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] note Class quests: Elune's Grace (level 20)
[NIGHTELF,PRIEST] accept 5673 Elune's Grace | High Priestess Laurena @ 1453:49.5,44.6
[NIGHTELF,PRIEST] turnin 5673 Elune's Grace | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] note Class quests: Elune's Grace (level 20)
[NIGHTELF,PRIEST] accept 5674 Elune's Grace | Astarii Starseeker @ 1457:38.3,81.0
[NIGHTELF,PRIEST] turnin 5674 Elune's Grace | Priestess Alathea @ 1457:39.5,81.2
[NIGHTELF,PRIEST] note Class quests: Elune's Grace (level 20)
[NIGHTELF,PRIEST] accept 5675 Elune's Grace | High Priest Rohan @ 1455:24.7,8.2
[NIGHTELF,PRIEST] turnin 5675 Elune's Grace | Priestess Alathea @ 1457:39.5,81.2
[HUMAN,PRIEST] note Class quests: Arcane Feedback (level 20)
[HUMAN,PRIEST] accept 5676 Arcane Feedback | Brother Joshua @ 1453:49.5,45.2
[HUMAN,PRIEST] turnin 5676 Arcane Feedback | High Priestess Laurena @ 1453:49.5,44.6
[HUMAN,PRIEST] note Class quests: Arcane Feedback (level 20)
[HUMAN,PRIEST] accept 5677 Arcane Feedback | High Priest Rohan @ 1455:24.7,8.2
[HUMAN,PRIEST] turnin 5677 Arcane Feedback | High Priestess Laurena @ 1453:49.5,44.6
[DWARF,HUMAN,PALADIN] note Class quests: Bailor's Ore Shipment (level 20)
[DWARF,HUMAN,PALADIN] accept 1655 Bailor's Ore Shipment | Bailor Stonehand @ 1432:36.0,44.9
[DWARF,HUMAN,PALADIN] do 1655 Bailor's Ore Shipment | Bring Jordan's Ore Shipment to Bailor Stonehand in Loch Modan. @ 1432:70.7,22.8
[DWARF,HUMAN,PALADIN] turnin 1655 Bailor's Ore Shipment | Bailor Stonehand @ 1432:36.0,44.9
[WARRIOR] note Class quests: Yorus Barleybrew (level 20)
[WARRIOR] accept 1698 Yorus Barleybrew | Wu Shen @ 1453:80.5,59.9
[WARRIOR] turnin 1698 Yorus Barleybrew | Yorus Barleybrew @ 1433:21.5,44.7
[WARRIOR] accept 1699 The Rethban Gauntlet | Yorus Barleybrew @ 1433:21.5,44.7
[WARRIOR] do 1699 The Rethban Gauntlet | Enter the Rethban Caverns, reach the first fork, and return to Yorus… @ 1433:14.1,24.7
[WARRIOR] turnin 1699 The Rethban Gauntlet | Yorus Barleybrew @ 1433:21.5,44.7
[WARRIOR] accept 1702 The Shieldsmith | Yorus Barleybrew @ 1433:21.5,44.7
[WARRIOR] turnin 1702 The Shieldsmith | Furen Longbeard @ 1453:64.6,37.2
[WARRIOR] accept 1701 Fire Hardened Mail | Furen Longbeard @ 1453:64.6,37.2
[WARRIOR] do 1701 Fire Hardened Mail | Gather the materials Furen Longbeard requires, and bring them to him… @ 1437:50.8,62.1
[WARRIOR] turnin 1701 Fire Hardened Mail | Furen Longbeard @ 1453:64.6,37.2
[GNOME,HUMAN,WARRIOR] accept 1700 Grimand Elmore | Furen Longbeard @ 1453:64.6,37.2
[GNOME,HUMAN,WARRIOR] turnin 1700 Grimand Elmore | Grimand Elmore @ 1453:59.7,33.8
[NIGHTELF,WARRIOR] accept 1703 Mathiel | Furen Longbeard @ 1453:64.6,37.2
[NIGHTELF,WARRIOR] turnin 1703 Mathiel | Mathiel @ 1457:59.5,45.4
[DWARF,GNOME,WARRIOR] accept 1704 Klockmort Spannerspan | Furen Longbeard @ 1453:64.6,37.2
[DWARF,GNOME,WARRIOR] turnin 1704 Klockmort Spannerspan | Klockmort Spannerspan @ 1455:67.9,46.1
[WARRIOR] accept 1705 Burning Blood | Grimand Elmore @ 1453:59.7,33.8
[WARRIOR] do 1705 Burning Blood | Bring 20 vials of Burning Blood and 1 Burning Rock to Grimand Elmore… @ 1431:65.6,67.0
[WARRIOR] turnin 1705 Burning Blood | Grimand Elmore @ 1453:59.7,33.8
[WARRIOR] accept 1706 Grimand's Armor | Grimand Elmore @ 1453:59.7,33.8
[WARRIOR] turnin 1706 Grimand's Armor | Grimand Elmore @ 1453:59.7,33.8
[WARRIOR] accept 1708 Iron Coral | Klockmort Spannerspan @ 1455:67.9,46.1
[WARRIOR] do 1708 Iron Coral | Bring 20 loads of Searing Coral to Klockmort Spannerspan in Ironforge. @ 1437:8.9,70.2
[WARRIOR] turnin 1708 Iron Coral | Klockmort Spannerspan @ 1455:67.9,46.1
[WARRIOR] accept 1709 Klockmort's Creation | Klockmort Spannerspan @ 1455:67.9,46.1
[WARRIOR] turnin 1709 Klockmort's Creation | Klockmort Spannerspan @ 1455:67.9,46.1
[WARRIOR] accept 1710 Sunscorched Shells | Mathiel @ 1457:59.5,45.4
[WARRIOR] do 1710 Sunscorched Shells | Bring 20 Sunscorched Shells to Mathiel in Darnassus. @ 1441:11.8,37.1
[WARRIOR] turnin 1710 Sunscorched Shells | Mathiel @ 1457:59.5,45.4
[WARRIOR] accept 1711 Mathiel's Armor | Mathiel @ 1457:59.5,45.4
[WARRIOR] turnin 1711 Mathiel's Armor | Mathiel @ 1457:59.5,45.4
[WARRIOR] accept 1782 Furen's Armor | Furen Longbeard @ 1453:64.6,37.2
[WARRIOR] turnin 1782 Furen's Armor | Furen Longbeard @ 1453:64.6,37.2
[WARLOCK] note Class quests: Devourer of Souls (level 20)
[WARLOCK] accept 1716 Devourer of Souls | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] turnin 1716 Devourer of Souls | Takar the Seer @ 1413:49.3,57.1
[WARLOCK] accept 1738 Heartswood | Takar the Seer @ 1413:49.3,57.1
[WARLOCK] do 1738 Heartswood | Retrieve the Heartswood from Ashenvale and bring it to Gakin the… @ 1440:31.6,31.2
[WARLOCK] turnin 1738 Heartswood | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] accept 1739 The Binding | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] turnin 1739 The Binding | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] note Class quests: Gakin's Summons (level 20)
[WARLOCK] accept 1717 Gakin's Summons | Lago Blackwrench @ 1455:47.6,9.3
[WARLOCK] turnin 1717 Gakin's Summons | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] note Class quests: The Orb of Soran'ruk (level 20)
[WARLOCK] accept 1740 The Orb of Soran'ruk | Doan Karhan @ 1413:49.3,57.2
[WARLOCK] turnin 1740 The Orb of Soran'ruk | Doan Karhan @ 1413:49.3,57.2
[DWARF,HUMAN,PALADIN] note Class quests: The Tome of Valor (level 20)
[DWARF,HUMAN,PALADIN] accept 1793 The Tome of Valor | Duthorian Rall @ 1453:50.5,47.5
[DWARF,HUMAN,PALADIN] turnin 1793 The Tome of Valor | Duthorian Rall @ 1453:50.5,47.5
[DWARF,HUMAN,PALADIN] note Class quests: The Tome of Valor (level 20)
[DWARF,HUMAN,PALADIN] accept 1794 The Tome of Valor | Brandur Ironhammer @ 1455:23.1,6.1
[DWARF,HUMAN,PALADIN] turnin 1794 The Tome of Valor | Brandur Ironhammer @ 1455:23.1,6.1
note Travel to Wetlands
accept 276 Tramping Paws | Rethiel the Greenwarden @ 1437:56.4,40.4
accept 470 Digging Through the Ooze | Sida @ 1437:11.8,58.0
accept 98282 Alchemical Hazards | Caitlin Grassman @ 1437:11.9,58.8
accept 463 The Greenwarden | First Mate Fitzsimmons @ 1437:10.9,59.6
accept 279 Claws from the Deep | Karl Boran @ 1437:8.3,58.6
do 279 Claws from the Deep | Kill 12 Bluegill Murlocs. @ 1437:15.3,39.8
turnin 279 Claws from the Deep | Karl Boran @ 1437:8.3,58.6
turnin 463 The Greenwarden | Rethiel the Greenwarden @ 1437:56.4,40.4
do 470 Digging Through the Ooze | One of the oozes at Ironbeard's Tomb has Sida's bag, retrieve it and… @ 1437:45.0,26.5
turnin 470 Digging Through the Ooze | Sida @ 1437:11.8,58.0
do 98282 Alchemical Hazards | Collect an Unruptured Stalker Gland from Thelgen Rock for Caitlin… @ 1437:50.8,62.1
do 276 Tramping Paws | Kill 15 Mosshide Gnolls and 10 Mosshide Mongrels, then return to… @ 1437:62.4,69.0
turnin 276 Tramping Paws | Rethiel the Greenwarden @ 1437:56.4,40.4
accept 277 Fire Taboo | Rethiel the Greenwarden @ 1437:56.4,40.4
do 277 Fire Taboo | Bring Rethiel the Greenwarden 9 Crude Flints. @ 1437:40.0,32.0
turnin 277 Fire Taboo | Rethiel the Greenwarden @ 1437:56.4,40.4
turnin 98282 Alchemical Hazards | Caitlin Grassman @ 1437:11.9,58.8
note Take the boat from Menethil Harbor (Wetlands) to Theramore, or from Stormwind Harbor to Auberdine, then head for Darkshore
learnflight 26 Learn the flight point: Auberdine, Darkshore @ 1439:36.4,45.6
accept 729 The Absent Minded Prospector | Archaeologist Hollee @ 1439:37.4,41.8
accept 982 Deep Ocean, Vast Sea | Gorbold Steelhand @ 1439:38.1,41.2
accept 958 Tools of the Highborne | Thundris Windweaver @ 1439:37.4,40.1
accept 947 Cave Mushrooms | Barithras Moonshade @ 1439:37.3,43.6
accept 98025 WANTED: Jai'vhanel | WANTED: Murkdeep! @ 1439:37.2,44.2
accept 1138 Fruit of the Sea | Gubber Blump @ 1439:36.1,44.9
accept 3524 Washed Ashore | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
accept 963 For Love Eternal | Cerellean Whiteclaw @ 1439:35.7,43.7
accept 965 The Tower of Althalaxx | Sentinel Elissa Starbreeze @ 1439:39.0,43.5
do 3524 Washed Ashore | Recover Sea Creature Bones from the beached sea creature just south… @ 1439:36.4,50.9
turnin 3524 Washed Ashore | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
accept 4681 Washed Ashore | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
do 4681 Washed Ashore | Recover the Sea Turtle Remains from the Skeletal Sea Turtle in the… @ 1439:31.8,46.3
turnin 4681 Washed Ashore | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
accept 953 The Fall of Ameth'Aran | Sentinel Tysha Moonblade @ 1439:40.3,59.7
do 963 For Love Eternal | Free the spirit of Anaya Dawnrunner and bring her pendant back to… @ 1439:41.8,60.7
do 958 Tools of the Highborne | Retrieve 7 Highborne Relics for Thundris Windweaver in Auberdine. @ 1439:42.8,60.2
do 953 The Fall of Ameth'Aran | Study the tablets which tell of Ameth'Aran and of its fall, then… @ 1439:43.3,58.7
do 98025 WANTED: Jai'vhanel | Find and slay the owl known as Jai'vhanel and take one of her… @ 1439:44.1,58.3
turnin 953 The Fall of Ameth'Aran | Sentinel Tysha Moonblade @ 1439:40.3,59.7
accept 4722 Beached Sea Turtle | Beached Sea Turtle @ 1439:37.1,62.2
accept 4728 Beached Sea Creature | Beached Sea Creature @ 1439:36.0,70.9
accept 4730 Beached Sea Creature | Beached Sea Creature @ 1439:32.7,80.8
accept 4731 Beached Sea Turtle | Beached Sea Turtle @ 1439:31.7,83.7
accept 4732 Beached Sea Turtle | Beached Sea Turtle @ 1439:31.2,85.6
accept 4733 Beached Sea Creature | Beached Sea Creature @ 1439:31.3,87.4
turnin 729 The Absent Minded Prospector | Prospector Remtravel @ 1439:35.7,83.7
turnin 4722 Beached Sea Turtle | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
turnin 4728 Beached Sea Creature | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
turnin 4730 Beached Sea Creature | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
turnin 4731 Beached Sea Turtle | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
turnin 4732 Beached Sea Turtle | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
turnin 4733 Beached Sea Creature | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
turnin 963 For Love Eternal | Cerellean Whiteclaw @ 1439:35.7,43.7
turnin 98025 WANTED: Jai'vhanel | Sentinel Glynda Nal'Shea @ 1439:37.7,43.4
turnin 958 Tools of the Highborne | Thundris Windweaver @ 1439:37.4,40.1
accept 4723 Beached Sea Creature | Beached Sea Creature @ 1439:41.9,31.5
do 982 Deep Ocean, Vast Sea | Recover the Silver Dawning's Lockbox and the Mist Veil's Lockbox for… @ 1439:38.2,28.8
accept 4725 Beached Sea Turtle | Beached Sea Turtle @ 1439:44.2,20.6
accept 4727 Beached Sea Turtle | Beached Sea Turtle @ 1439:53.1,18.1
accept 2098 Gyromast's Retrieval | Gelkak Gyromast @ 1439:56.7,13.5
turnin 965 The Tower of Althalaxx | Balthule Shadowstrike @ 1439:55.0,24.9
accept 966 The Tower of Althalaxx | Balthule Shadowstrike @ 1439:55.0,24.9
do 966 The Tower of Althalaxx | Collect 4 Worn Parchments for Balthule Shadowstrike near the Tower of… @ 1439:56.5,26.9
turnin 966 The Tower of Althalaxx | Balthule Shadowstrike @ 1439:55.0,24.9
accept 967 The Tower of Althalaxx | Balthule Shadowstrike @ 1439:55.0,24.9
do 1138 Fruit of the Sea | Collect 6 Fine Crab Chunks for Gubber Blump in Auberdine. @ 1439:50.6,22.4
turnin 982 Deep Ocean, Vast Sea | Gorbold Steelhand @ 1439:38.1,41.2
turnin 1138 Fruit of the Sea | Gubber Blump @ 1439:36.1,44.9
turnin 4723 Beached Sea Creature | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
turnin 4725 Beached Sea Turtle | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
turnin 4727 Beached Sea Turtle | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
accept 87760 Holy Diver | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
do 947 Cave Mushrooms | Bring 5 Scaber Stalks and 1 Death Cap to Barithras Moonshade in… @ 1439:55.5,35.3
turnin 947 Cave Mushrooms | Barithras Moonshade @ 1439:37.3,43.6
accept 948 Onu | Barithras Moonshade @ 1439:37.3,43.6
turnin 948 Onu | Onu @ 1439:43.5,76.3
do 2098 Gyromast's Retrieval | Find and return the three pieces of Gelkak's Key to Gelkak Gyromast. @ 1439:36.2,71.0
turnin 2098 Gyromast's Retrieval | Gelkak Gyromast @ 1439:56.7,13.5
do 87760 Holy Diver | Find a Stormscale Beastmistress, slay her, and bring back her Rod of… @ 1439:49.6,11.8
turnin 87760 Holy Diver | Gwennyth Bly'Leggonde @ 1439:36.6,45.6
[PALADIN] note Class quests: A Strange Artifact (level 22)
[PALADIN] accept 78088 A Strange Artifact | Strange Orb @ 1439:56.2,26.5
[PALADIN] turnin 78088 A Strange Artifact | Delgren the Purifier @ 1440:26.2,38.7
[DWARF,HUMAN,PALADIN] accept 78089 Advice From Stormwind | Delgren the Purifier @ 1440:26.2,38.7
[DWARF,HUMAN,PALADIN] turnin 78089 Advice From Stormwind | Katherine the Pure @ 1453:48.5,49.1
[DWARF,HUMAN,PALADIN] accept 78090 A Second Opinion | Katherine the Pure @ 1453:48.5,49.1
[DWARF,HUMAN,PALADIN] turnin 78090 A Second Opinion | Ursula Deline @ 1453:39.9,84.2
[DWARF,HUMAN,PALADIN] accept 78091 Earning Your Salt | Ursula Deline @ 1453:39.9,84.2
[DWARF,HUMAN,PALADIN] do 78091 Earning Your Salt | Collect 14 Summoner's Salt from Blackrock Summoners in Redridge… @ 1433:61.3,53.3
[DWARF,HUMAN,PALADIN] turnin 78091 Earning Your Salt | Ursula Deline @ 1453:39.9,84.2
[DWARF,HUMAN,PALADIN] accept 78092 It Must Be Destroyed | Ursula Deline @ 1453:39.9,84.2
[DWARF,HUMAN,PALADIN] do 78092 It Must Be Destroyed | Gather 12 Motes of Mannoroth from demons in Ashenvale. Bring them… @ 1440:79.4,81.5
[DWARF,HUMAN,PALADIN] turnin 78092 It Must Be Destroyed | Spear of Mannoroth @ 1440:89.4,77.1
[DWARF,HUMAN,PALADIN] accept 78093 Return to Delgren | Shattered Orb @ 1440:89.4,77.0
[DWARF,HUMAN,PALADIN] turnin 78093 Return to Delgren | Delgren the Purifier @ 1440:26.2,38.7
note Travel to Ashenvale
learnflight 28 Learn the flight point: Astranaar, Ashenvale @ 1440:34.5,48.0
turnin 967 The Tower of Althalaxx | Delgren the Purifier @ 1440:26.2,38.7
accept 970 The Tower of Althalaxx | Delgren the Purifier @ 1440:26.2,38.7
accept 1010 Bathran's Hair | Orendil Broadleaf @ 1440:26.4,38.6
accept 1008 The Zoram Strand | Shindrell Swiftfire @ 1440:34.7,48.8
accept 1070 On Guard in Stonetalon | Sentinel Thenysil @ 1440:34.9,49.8
accept 1056 Journey to Stonetalon Peak | Faldreas Goeth'Shael @ 1440:35.8,49.1
accept 991 Raene's Cleansing | Raene Wolfrunner @ 1440:36.6,49.6
accept 1054 Culling the Threat | Raene Wolfrunner @ 1440:36.6,49.6
turnin 991 Raene's Cleansing | Teronis' Corpse @ 1440:20.3,42.3
accept 1023 Raene's Cleansing | Teronis' Corpse @ 1440:20.3,42.3
do 1023 Raene's Cleansing | Find the Glowing Gem and return to Raene Wolfrunner in Astranaar with… @ 1440:20.5,43.2
accept 1007 The Ancient Statuette | Talen @ 1440:14.8,31.3
do 1008 The Zoram Strand | Bring 20 Wrathtail Heads to Shindrell Swiftfire in Astranaar. @ 1440:10.7,24.2
do 1007 The Ancient Statuette | Bring the Ancient Statuette to Talen, in his camp near the Zoram… @ 1440:14.2,20.6
turnin 1007 The Ancient Statuette | Talen @ 1440:14.8,31.3
accept 1009 Ruuzel | Talen @ 1440:14.8,31.3
turnin 1008 The Zoram Strand | Shindrell Swiftfire @ 1440:34.7,48.8
turnin 1023 Raene's Cleansing | Raene Wolfrunner @ 1440:36.6,49.6
accept 1024 Raene's Cleansing | Raene Wolfrunner @ 1440:36.6,49.6
accept 1025 An Aggressive Defense | Raene Wolfrunner @ 1440:36.6,49.6
turnin 1024 Raene's Cleansing | Shael'dryn @ 1440:53.5,46.2
do 1025 An Aggressive Defense | Kill 1 Den Watcher, 2 Ursas, 10 Totemics, and 12 Warriors of the… @ 1440:53.8,62.0
turnin 1025 An Aggressive Defense | Raene Wolfrunner @ 1440:36.6,49.6
do 1054 Culling the Threat | Bring Dal Bloodclaw's Skull to Raene Wolfrunner in Astranaar. @ 1440:37.7,34.7
turnin 1054 Culling the Threat | Raene Wolfrunner @ 1440:36.6,49.6
do 970 The Tower of Althalaxx | Collect a Glowing Soul Gem and return it to Delgren the Purifier at… @ 1440:31.3,31.0
turnin 970 The Tower of Althalaxx | Delgren the Purifier @ 1440:26.2,38.7
accept 973 The Tower of Althalaxx | Delgren the Purifier @ 1440:26.2,38.7
do 1010 Bathran's Hair | Bring 5 Bathran's Hair to Orendil Broadleaf in Ashenvale. @ 1440:31.9,22.9
turnin 1010 Bathran's Hair | Orendil Broadleaf @ 1440:26.4,38.6
accept 1020 Orendil's Cure | Orendil Broadleaf @ 1440:26.4,38.6
turnin 1020 Orendil's Cure | Pelturas Whitemoon @ 1440:37.4,51.8
accept 1033 Elune's Tear | Pelturas Whitemoon @ 1440:37.4,51.8
accept 1026 Raene's Cleansing | Shael'dryn @ 1440:53.5,46.2
do 1033 Elune's Tear | Bring Elune's Tear to Pelturas in Astranaar. @ 1440:46.1,46.3
turnin 1033 Elune's Tear | Pelturas Whitemoon @ 1440:37.4,51.8
accept 1034 The Ruins of Stardust | Pelturas Whitemoon @ 1440:37.4,51.8
do 973 The Tower of Althalaxx | Bring Ilkrud Magthrull's Tome to Delgren the Purifier at Maestra's… @ 1440:25.3,60.7
do 1034 The Ruins of Stardust | Bring 5 Handfuls of Stardust to Pelturas in Astranaar. @ 1440:33.3,68.0
turnin 1034 The Ruins of Stardust | Pelturas Whitemoon @ 1440:37.4,51.8
turnin 973 The Tower of Althalaxx | Delgren the Purifier @ 1440:26.2,38.7
do 1026 Raene's Cleansing | Find the Wooden Key and a piece of Dartol's Rod before returning to… @ 1440:54.4,35.4
turnin 1026 Raene's Cleansing | Shael'dryn @ 1440:53.5,46.2
do 1009 Ruuzel | Bring the Ring of Zoram to Talen near the Zoram Strand. @ 1440:9.9,14.3
turnin 1009 Ruuzel | Talen @ 1440:14.8,31.3
note Travel to Stonetalon Mountains
learnflight 33 Learn the flight point: Stonetalon Peak, Stonetalon Mountains @ 1442:36.5,7.2
turnin 1070 On Guard in Stonetalon | Kaela Shadowspear @ 1442:59.9,66.8
accept 1085 On Guard in Stonetalon | Kaela Shadowspear @ 1442:59.9,66.8
turnin 1085 On Guard in Stonetalon | Gaxim Rustfizzle @ 1442:59.5,67.2
accept 1071 A Gnome's Respite | Gaxim Rustfizzle @ 1442:59.5,67.2
accept 1093 Super Reaper 6000 | Ziz Fizziks @ 1442:59.0,62.6
accept 86574 Stonetalon Supply Run | Night Elf Courier @ 1442:48.6,39.8
do 86574 Stonetalon Supply Run | Collect 6 Stonetalon Supplies from Pridewing Wyverns and deliver them… @ 1442:51.8,43.2
do 1071 A Gnome's Respite | Kill 10 Venture Co. Loggers, and 10 Venture Co. Deforesters and… @ 1442:66.4,52.3
do 1093 Super Reaper 6000 | Get the Super Reaper 6000 Blueprints for Ziz Fizziks in the… @ 1442:67.1,52.4
turnin 1093 Super Reaper 6000 | Ziz Fizziks @ 1442:59.0,62.6
accept 1094 Further Instructions | Ziz Fizziks @ 1442:59.0,62.6
turnin 1071 A Gnome's Respite | Gaxim Rustfizzle @ 1442:59.5,67.2
turnin 1056 Journey to Stonetalon Peak | Keeper Albagorm @ 1442:37.1,8.1
accept 1057 Reclaiming the Charred Vale | Keeper Albagorm @ 1442:37.1,8.1
turnin 86574 Stonetalon Supply Run | Innkeeper Faralia @ 1442:35.8,5.7
do 1057 Reclaiming the Charred Vale | Keeper Albagorm on Stonetalon Peak wants you to slay 7 Bloodfury… @ 1442:31.9,66.5
turnin 1057 Reclaiming the Charred Vale | Keeper Albagorm @ 1442:37.1,8.1
accept 1059 Reclaiming the Charred Vale | Keeper Albagorm @ 1442:37.1,8.1
note Take the boat from Theramore to Menethil Harbor, or from Auberdine to Stormwind Harbor, then head for Duskwood
accept 56 The Night Watch | Commander Althea Ebonlocke @ 1431:73.5,46.8
accept 173 Worgen in the Woods | Calor @ 1431:75.8,47.6
accept 165 The Hermit | Elaine Carevin @ 1431:75.3,48.8
accept 66 The Legend of Stalvan | Madame Eva @ 1431:75.8,45.3
accept 101 The Totem of Infliction | Madame Eva @ 1431:75.8,45.3
turnin 66 The Legend of Stalvan | Clerk Daltry @ 1431:72.5,46.9
accept 67 The Legend of Stalvan | Clerk Daltry @ 1431:72.5,46.9
do 173 Worgen in the Woods | Kill 6 Nightbane Shadow Weaver worgen for Calor in Darkshire. @ 1431:61.9,52.0
turnin 173 Worgen in the Woods | Calor @ 1431:75.8,47.6
accept 81730 Duskwood Mission I: Defeat Worgen | Field Captain Palandar @ 1431:46.6,47.6
accept 81731 Duskwood Mission II: Defeat Ogres | Field Captain Palandar @ 1431:46.6,47.6
accept 81732 Duskwood Mission III: Defeat Dragonkin | Field Captain Palandar @ 1431:46.6,47.6
accept 81736 Duskwood Mission VII: Recover Shadowscythe | Field Captain Palandar @ 1431:46.6,47.6
accept 81737 Duskwood Mission VIII: Recover Ogre Magi text | Field Captain Palandar @ 1431:46.6,47.6
accept 81738 Duskwood Mission IX: Recover Dragon Egg | Field Captain Palandar @ 1431:46.6,47.6
accept 81745 Duskwood Mission XVI: Rescue Kroll Mountainshade | Field Captain Palandar @ 1431:46.6,47.6
turnin 81745 Duskwood Mission XVI: Rescue Kroll Mountainshade | Field Captain Palandar @ 1431:46.6,47.6
accept 81746 Duskwood Mission XVII: Rescue Alara Grovemender | Field Captain Palandar @ 1431:46.6,47.6
turnin 81746 Duskwood Mission XVII: Rescue Alara Grovemender | Field Captain Palandar @ 1431:46.6,47.6
accept 81747 Duskwood Mission XVIII: Rescue Elenora Marshwalker | Field Captain Palandar @ 1431:46.6,47.6
turnin 81747 Duskwood Mission XVIII: Rescue Elenora Marshwalker | Field Captain Palandar @ 1431:46.6,47.6
turnin 165 The Hermit | Abercrombie @ 1431:28.1,31.5
accept 148 Supplies from Darkshire | Abercrombie @ 1431:28.1,31.5
do 101 The Totem of Infliction | Bring 10 Ghoul Fangs, 10 Skeleton Fingers and 5 Vials of Spider Venom… @ 1431:25.4,39.0
accept 95 Sven's Revenge | Sven Yorgen @ 1431:7.8,34.1
turnin 95 Sven's Revenge | Mound of loose dirt @ 1431:49.9,77.7
accept 230 Sven's Camp | Mound of loose dirt @ 1431:49.9,77.7
do 81732 Duskwood Mission III: Defeat Dragonkin | Defeat 3 Wyrmkin Terrorwalkers and 10 Nightterror Whelps in the… @ 1431:49.6,74.4
do 81738 Duskwood Mission IX: Recover Dragon Egg | Recover an Unhatched Green Dragon Egg in the Duskwood Nightmare… @ 1431:49.5,72.5
turnin 81732 Duskwood Mission III: Defeat Dragonkin | Field Captain Palandar @ 1431:45.6,51.2
turnin 81738 Duskwood Mission IX: Recover Dragon Egg | Field Captain Palandar @ 1431:45.6,51.2
turnin 101 The Totem of Infliction | Madame Eva @ 1431:75.8,45.3
turnin 148 Supplies from Darkshire | Madame Eva @ 1431:75.8,45.3
accept 149 Ghost Hair Thread | Madame Eva @ 1431:75.8,45.3
turnin 149 Ghost Hair Thread | Blind Mary @ 1431:82.0,59.1
accept 154 Return the Comb | Blind Mary @ 1431:82.0,59.1
turnin 154 Return the Comb | Madame Eva @ 1431:75.8,45.3
accept 157 Deliver the Thread | Madame Eva @ 1431:75.8,45.3
do 81736 Duskwood Mission VII: Recover Shadowscythe | Recover the Shadowscythe in the Duskwood Nightmare Incursion upstairs… @ 1431:65.7,67.4
do 81730 Duskwood Mission I: Defeat Worgen | Defeat 10 Nightmare Runners and 10 Nightmare Weavers in the Duskwood… @ 1431:64.2,71.2
turnin 81730 Duskwood Mission I: Defeat Worgen | Field Captain Palandar @ 1431:45.6,51.2
turnin 81736 Duskwood Mission VII: Recover Shadowscythe | Field Captain Palandar @ 1431:45.6,51.2
turnin 157 Deliver the Thread | Abercrombie @ 1431:28.1,31.5
accept 158 Zombie Juice | Abercrombie @ 1431:28.1,31.5
turnin 230 Sven's Camp | Sven Yorgen @ 1431:7.8,34.1
accept 262 The Shadowy Figure | Sven Yorgen @ 1431:7.8,34.1
turnin 158 Zombie Juice | Tavernkeep Smitts @ 1431:73.8,44.5
accept 156 Gather Rot Blossoms | Tavernkeep Smitts @ 1431:73.8,44.5
turnin 262 The Shadowy Figure | Madame Eva @ 1431:75.8,45.3
accept 265 The Shadowy Search Continues | Madame Eva @ 1431:75.8,45.3
accept 221 Worgen in the Woods | Calor @ 1431:75.8,47.6
turnin 265 The Shadowy Search Continues | Clerk Daltry @ 1431:72.5,46.9
accept 266 Inquire at the Inn | Clerk Daltry @ 1431:72.5,46.9
turnin 266 Inquire at the Inn | Tavernkeep Smitts @ 1431:73.8,44.5
accept 453 Finding the Shadowy Figure | Tavernkeep Smitts @ 1431:73.8,44.5
do 221 Worgen in the Woods | Kill 12 Nightbane Dark Runner worgen for Calor in Darkshire. @ 1431:65.1,67.4
turnin 221 Worgen in the Woods | Calor @ 1431:75.8,47.6
do 56 The Night Watch | Commander Althea Ebonlocke of Darkshire wants you to kill 8 Skeletal… @ 1431:79.5,71.2
turnin 56 The Night Watch | Commander Althea Ebonlocke @ 1431:73.5,46.8
accept 57 The Night Watch | Commander Althea Ebonlocke @ 1431:73.5,46.8
turnin 453 Finding the Shadowy Figure | Jitters @ 1431:18.4,56.4
accept 268 Return to Sven | Jitters @ 1431:18.4,56.4
do 156 Gather Rot Blossoms | Gather 8 Rot Blossoms and bring them to Tavernkeep Smitts in… @ 1431:20.6,46.4
do 57 The Night Watch | Commander Althea Ebonlocke of Darkshire wants you to kill 15 Skeletal… @ 1431:20.6,46.4
turnin 268 Return to Sven | Sven Yorgen @ 1431:7.8,34.1
accept 323 Proving Your Worth | Sven Yorgen @ 1431:7.8,34.1
do 323 Proving Your Worth | Kill 15 Skeletal Raiders, 3 Skeletal Healers and 3 Skeletal Warders… @ 1431:16.9,35.0
turnin 323 Proving Your Worth | Sven Yorgen @ 1431:7.8,34.1
accept 269 Seeking Wisdom | Sven Yorgen @ 1431:7.8,34.1
turnin 156 Gather Rot Blossoms | Tavernkeep Smitts @ 1431:73.8,44.5
accept 159 Juice Delivery | Tavernkeep Smitts @ 1431:73.8,44.5
turnin 57 The Night Watch | Commander Althea Ebonlocke @ 1431:73.5,46.8
turnin 159 Juice Delivery | Abercrombie @ 1431:28.1,31.5
accept 133 Ghoulish Effigy | Abercrombie @ 1431:28.1,31.5
do 133 Ghoulish Effigy | Gather 7 Ghoul Ribs and bring them to Abercrombie at his shack. @ 1431:23.7,34.1
turnin 133 Ghoulish Effigy | Abercrombie @ 1431:28.1,31.5
do 81731 Duskwood Mission II: Defeat Ogres | Defeat 3 Deranged Ogres and 3 Demented Fire Weavers in the Duskwood… @ 1431:34.6,75.6
do 81737 Duskwood Mission VIII: Recover Ogre Magi text | Recover an Ogre Magi Text in the Duskwood Nightmare Incursion within… @ 1431:35.7,80.1
turnin 81731 Duskwood Mission II: Defeat Ogres | Field Captain Palandar @ 1431:45.4,51.2
turnin 81737 Duskwood Mission VIII: Recover Ogre Magi text | Field Captain Palandar @ 1431:45.4,51.2
note Travel to Wetlands
accept 275 Blisters on The Land | Rethiel the Greenwarden @ 1437:56.4,40.4
accept 98245 Razormaw Needling | Howin Kindfeather @ 1437:49.6,42.0
accept 294 Ormer's Revenge | Ormer Ironbraid @ 1437:38.2,50.9
accept 299 Uncovering the Past | Prospector Whelgar @ 1437:38.8,52.4
do 299 Uncovering the Past | Prospector Whelgar wants you to scour the excavation site in search… @ 1437:34.2,47.7
turnin 299 Uncovering the Past | Prospector Whelgar @ 1437:38.8,52.4
accept 305 In Search of The Excavation Team | Tarrel Rockweaver @ 1437:11.5,52.2
accept 472 Fall of Dun Modr | Harlo Barnaby @ 1437:10.8,55.9
accept 473 Report to Captain Stoutfist | Valstag Ironjaw @ 1437:10.1,56.9
turnin 473 Report to Captain Stoutfist | Captain Stoutfist @ 1437:9.9,57.5
accept 98221 From the Ashes | Captain Stoutfist @ 1437:9.9,57.5
turnin 98221 From the Ashes | Captain Stoutfist @ 1437:9.9,57.5
accept 281 Reclaiming Goods | Karl Boran @ 1437:8.3,58.6
turnin 281 Reclaiming Goods | Damaged Crate @ 1437:13.5,41.4
accept 284 The Search Continues | Damaged Crate @ 1437:13.5,41.4
turnin 284 The Search Continues | Sealed Barrel @ 1437:13.6,38.2
accept 285 Search More Hovels | Sealed Barrel @ 1437:13.6,38.2
turnin 285 Search More Hovels | Half-buried Barrel @ 1437:13.9,34.8
accept 286 Return the Statuette | Half-buried Barrel @ 1437:13.9,34.8
turnin 286 Return the Statuette | Karl Boran @ 1437:8.3,58.6
turnin 305 In Search of The Excavation Team | Merrin Rockweaver @ 1437:38.9,52.3
accept 306 In Search of The Excavation Team | Merrin Rockweaver @ 1437:38.9,52.3
turnin 306 In Search of The Excavation Team | Tarrel Rockweaver @ 1437:11.5,52.2
do 294 Ormer's Revenge | Ormer Ironbraid at the Whelgar Excavation Site wants you to kill 10… @ 1437:25.2,49.8
turnin 294 Ormer's Revenge | Ormer Ironbraid @ 1437:38.2,50.9
accept 295 Ormer's Revenge | Ormer Ironbraid @ 1437:38.2,50.9
do 295 Ormer's Revenge | Ormer Ironbraid wants you to kill 10 Mottled Scytheclaw raptors and… @ 1437:33.9,48.3
turnin 295 Ormer's Revenge | Ormer Ironbraid @ 1437:38.2,50.9
accept 296 Ormer's Revenge | Ormer Ironbraid @ 1437:38.2,50.9
do 296 Ormer's Revenge | Ormer Ironbraid at the Whelgar Excavation Site wants you to kill… @ 1437:33.3,51.5
turnin 296 Ormer's Revenge | Ormer Ironbraid @ 1437:38.2,50.9
turnin 472 Fall of Dun Modr | Longbraid the Grim @ 1437:49.8,18.3
do 275 Blisters on The Land | Kill 8 Fen Creepers, then return to Rethiel the Greenwarden in the… @ 1437:35.6,33.5
turnin 275 Blisters on The Land | Rethiel the Greenwarden @ 1437:56.4,40.4
do 98245 Razormaw Needling | Collect 10 Razormaw Incisors for Howin Kindfeather. @ 1437:67.6,31.6
turnin 98245 Razormaw Needling | Howin Kindfeather @ 1437:49.6,42.0
[GNOME,HUMAN,MAGE] note Class quests: High Sorcerer Andromath (level 26)
[GNOME,HUMAN,MAGE] accept 1939 High Sorcerer Andromath | Jennea Cannon @ 1453:49.6,85.8
[GNOME,HUMAN,MAGE] turnin 1939 High Sorcerer Andromath | High Sorcerer Andromath @ 1453:48.7,87.6
[GNOME,HUMAN,MAGE] accept 1938 Ur's Treatise on Shadow Magic | High Sorcerer Andromath @ 1453:48.7,87.6
[GNOME,HUMAN,MAGE] do 1938 Ur's Treatise on Shadow Magic | Bring Ur's Treatise on Shadow Magic to High Sorcerer Andromath in… @ 1433:73.8,47.6
[GNOME,HUMAN,MAGE] turnin 1938 Ur's Treatise on Shadow Magic | High Sorcerer Andromath @ 1453:48.7,87.6
[GNOME,HUMAN,MAGE] accept 1940 Pristine Spider Silk | High Sorcerer Andromath @ 1453:48.7,87.6
[GNOME,HUMAN,MAGE] do 1940 Pristine Spider Silk | Bring 8 Pristine Spider Silk to Wynne Larson in Stormwind. @ 1431:32.6,48.2
[GNOME,HUMAN,MAGE] turnin 1940 Pristine Spider Silk | Wynne Larson @ 1453:51.8,83.5
[GNOME,HUMAN,MAGE] accept 1942 Astral Knot Garment | Wynne Larson @ 1453:51.8,83.5
[GNOME,HUMAN,MAGE] turnin 1942 Astral Knot Garment | Wynne Larson @ 1453:51.8,83.5
[DUNGEON719] note Dungeon: Blackfathom Deeps, levels 24 to 32. Not for you? Skip this dungeon in the ... menu.
[DUNGEON719] accept 971 Knowledge in the Deeps | Gerrig Bonegrip @ 1455:50.8,5.6
[DUNGEON719] accept 1199 Twilight Falls | Argent Guard Manados @ 1457:55.2,24.0
[DUNGEON719] group 48 719 Find a group for Blackfathom Deeps @ 1440:14.0,14.0
[DUNGEON719] dungeon 48 719 Run Blackfathom Deeps: its quests are done inside @ 1440:14.0,14.0
[DUNGEON719] turnin 971 Knowledge in the Deeps | Gerrig Bonegrip @ 1455:50.8,5.6
[DUNGEON719] turnin 1199 Twilight Falls | Argent Guard Manados @ 1457:55.2,24.0
[DUNGEON717] note Dungeon: The Stockade, levels 24 to 32. Not for you? Skip this dungeon in the ... menu.
[DUNGEON717] accept 377 Crime and Punishment | Councilman Millstipe @ 1431:71.9,47.8
[DUNGEON717] accept 386 What Comes Around... | Guard Berton @ 1433:21.2,46.6
[DUNGEON717] accept 387 Quell The Uprising | Warden Thelwater @ 1453:51.5,69.4
[DUNGEON717] accept 388 The Color of Blood | Nikova Raskol @ 1453:73.8,54.6
[DUNGEON717] group 34 717 Find a group for The Stockade @ 1453:41.0,57.0
[DUNGEON717] dungeon 34 717 Run The Stockade: its quests are done inside @ 1453:41.0,57.0
[DUNGEON717] turnin 387 Quell The Uprising | Warden Thelwater @ 1453:51.5,69.4
[DUNGEON717] turnin 388 The Color of Blood | Nikova Raskol @ 1453:73.8,54.6
[DUNGEON717] turnin 377 Crime and Punishment | Councilman Millstipe @ 1431:71.9,47.8
[DUNGEON717] turnin 386 What Comes Around... | Guard Berton @ 1433:21.2,46.6
note Travel to Stormwind City
turnin 2041 Speak with Shoni | Shoni the Shilent @ 1453:62.6,34.1
[DWARF,PRIEST] accept 5641 A Lack of Fear | High Priestess Laurena @ 1453:49.5,44.6
[HUMAN,PRIEST] accept 5676 Arcane Feedback | Brother Joshua @ 1453:49.5,45.2
[HUMAN,PRIEST] turnin 5676 Arcane Feedback | High Priestess Laurena @ 1453:49.5,44.6
turnin 269 Seeking Wisdom | Bishop Farthing @ 1453:49.9,46.0
accept 270 The Doomed Fleet | Bishop Farthing @ 1453:49.9,46.0
[HUMAN,PALADIN] turnin 3681 Tome of Divinity | Duthorian Rall @ 1453:50.5,47.5
[DWARF,HUMAN,PALADIN] accept 1793 The Tome of Valor | Duthorian Rall @ 1453:50.5,47.5
[DWARF,HUMAN,PALADIN] turnin 1793 The Tome of Valor | Duthorian Rall @ 1453:50.5,47.5
accept 2923 Tinkmaster Overspark | Brother Sarno @ 1453:51.0,48.4
accept 343 Speaking of Fortitude | Brother Kristoff @ 1453:55.0,54.2
[WARRIOR] accept 1698 Yorus Barleybrew | Wu Shen @ 1453:80.5,59.9
[ROGUE] accept 2360 Mathias and the Defias | Master Mathias Shaw @ 1453:78.3,70.7
[GNOME,HUMAN,MAGE] turnin 1919 Report to Jennea | Jennea Cannon @ 1453:49.6,85.8
[GNOME,HUMAN,MAGE] accept 1939 High Sorcerer Andromath | Jennea Cannon @ 1453:49.6,85.8
[GNOME,HUMAN,MAGE] turnin 1939 High Sorcerer Andromath | High Sorcerer Andromath @ 1453:48.7,87.6
turnin 343 Speaking of Fortitude | Milton Sheaf @ 1453:77.1,30.2
note Travel to Redridge Mountains
[ROGUE] turnin 2281 Redridge Rendezvous | Lucius @ 1433:23.0,52.0
[ROGUE] accept 2282 Alther's Mill | Lucius @ 1433:23.0,52.0
accept 180 WANTED: Lieutenant Fangore | Wanted: Lieutenant Fangore @ 1433:21.7,46.4
[WARRIOR] turnin 1698 Yorus Barleybrew | Yorus Barleybrew @ 1433:21.5,44.7
turnin 121 Messenger to Stormwind | Magistrate Solomon @ 1433:24.9,44.5
accept 34 An Unwelcome Guest | Martie Jainrose @ 1433:16.8,46.3
do 34 An Unwelcome Guest | Martie Jainrose of Lakeshire wants you to kill Bellygrub. Bring her… @ 1433:10.6,49.3
turnin 34 An Unwelcome Guest | Martie Jainrose @ 1433:16.8,46.3
accept 128 Blackrock Bounty | Guard Howe @ 1433:26.4,57.9
[ROGUE] do 2282 Alther's Mill | Open Lucius's Lockbox, recover the Token of Thievery and return it to… @ 1433:47.0,44.7
[ROGUE] turnin 2282 Alther's Mill | Lucius @ 1433:23.0,52.0
do 128 Blackrock Bounty | Kill 15 Blackrock Champions and Guard Howe in Lakeshire will reward… @ 1433:24.5,11.2
turnin 128 Blackrock Bounty | Guard Howe @ 1433:26.4,57.9
do 180 WANTED: Lieutenant Fangore | Kill Lieutenant Fangore and return to Magistrate Solomon in Lakeshire… @ 1433:75.1,37.1
turnin 180 WANTED: Lieutenant Fangore | Magistrate Solomon @ 1433:24.9,44.5
note Travel to Westfall
turnin 132 The Defias Brotherhood | Gryan Stoutmantle @ 1436:56.3,47.5
turnin 67 The Legend of Stalvan | Old Footlocker @ 1436:41.5,66.7
accept 68 The Legend of Stalvan | Old Footlocker @ 1436:41.5,66.7
accept 104 The Coastal Menace | Captain Grayson @ 1436:30.0,86.0
do 104 The Coastal Menace | Bring a scale of Old Murk-Eye to Captain Grayson at the Westfall… @ 1436:29.3,76.0
turnin 104 The Coastal Menace | Captain Grayson @ 1436:30.0,86.0
[ROGUE] turnin 2360 Mathias and the Defias | Agent Kearnen @ 1436:68.5,70.1
[ROGUE] accept 2359 Klaven's Tower | Agent Kearnen @ 1436:68.5,70.1
[ROGUE] do 2359 Klaven's Tower | Steal the Defias Tower Key, break into the Defias Tower and uncover… @ 1436:70.4,73.9
note Travel to Duskwood
turnin 68 The Legend of Stalvan | Clerk Daltry @ 1431:72.5,46.9
accept 58 The Night Watch | Commander Althea Ebonlocke @ 1431:73.5,46.8
accept 222 Worgen in the Woods | Calor @ 1431:75.8,47.6
accept 134 Ogre Thieves | Abercrombie @ 1431:28.1,31.5
do 58 The Night Watch | Commander Althea Ebonlocke of Darkshire wants you to kill 20 Plague… @ 1431:23.7,34.1
turnin 58 The Night Watch | Commander Althea Ebonlocke @ 1431:73.5,46.8
do 222 Worgen in the Woods | Kill 8 Nightbane Vile Fang and 8 Nightbane Tainted One worgen for… @ 1431:72.0,74.7
turnin 222 Worgen in the Woods | Calor @ 1431:75.8,47.6
accept 223 Worgen in the Woods | Calor @ 1431:75.8,47.6
turnin 223 Worgen in the Woods | Jonathan Carevin @ 1431:75.3,49.0
do 134 Ogre Thieves | Return Abercrombie's Crate to Abercrombie. @ 1431:33.4,76.3
turnin 134 Ogre Thieves | Abercrombie @ 1431:28.1,31.5
accept 160 Note to the Mayor | Abercrombie @ 1431:28.1,31.5
turnin 160 Note to the Mayor | Lord Ello Ebonlocke @ 1431:71.9,46.4
accept 251 Translate Abercrombie's Note | Lord Ello Ebonlocke @ 1431:71.9,46.4
turnin 251 Translate Abercrombie's Note | Sirra Von'Indi @ 1431:72.6,47.6
accept 401 Wait for Sirra to Finish | Sirra Von'Indi @ 1431:72.6,47.6
turnin 401 Wait for Sirra to Finish | Sirra Von'Indi @ 1431:72.6,47.6
accept 252 Translation to Ello | Sirra Von'Indi @ 1431:72.6,47.6
turnin 252 Translation to Ello | Lord Ello Ebonlocke @ 1431:71.9,46.4
note Travel to Ironforge
[DWARF,PRIEST] turnin 5641 A Lack of Fear | High Priest Rohan @ 1455:24.7,8.2
[SHAMAN] accept 94494 Call of Water | Eldrun Stormbreaker @ 1455:46.2,13.0
[WARLOCK] accept 1717 Gakin's Summons | Lago Blackwrench @ 1455:47.6,9.3
turnin 2923 Tinkmaster Overspark | Tinkmaster Overspark @ 1455:69.5,50.3
accept 8768 A Gaily Wrapped Present | Gaily Wrapped Present @ 1455:33.8,66.4
turnin 8768 A Gaily Wrapped Present | Gaily Wrapped Present @ 1455:33.8,66.4
note Travel to Hillsbrad Foothills
learnflight 14 Learn the flight point: Southshore, Hillsbrad @ 1424:49.4,52.1
accept 536 Down the Coast | Lieutenant Farren Orinelle @ 1424:51.5,58.4
accept 98071 Brewer's Trade | Brewmeister Bilger @ 1424:52.1,58.7
turnin 98071 Brewer's Trade | Brewmeister Bilger @ 1424:52.1,58.7
accept 98459 A Lack of Virtue | Tom "Half-fish" Wilson @ 1424:51.2,66.4
do 536 Down the Coast | Kill 10 Torn Fin Tidehunters and 10 Torn Fin Oracles for Lieutenant… @ 1424:43.4,68.2
turnin 536 Down the Coast | Lieutenant Farren Orinelle @ 1424:51.5,58.4
note Travel to Wetlands
turnin 270 The Doomed Fleet | Glorin Steelbrow @ 1437:10.6,60.6
accept 321 Lightforge Iron | Glorin Steelbrow @ 1437:10.6,60.6
turnin 98459 A Lack of Virtue | Bart Tidewater @ 1437:8.7,58.1
turnin 321 Lightforge Iron | Waterlogged Chest @ 1437:12.1,64.2
accept 324 The Lost Ingots | Waterlogged Chest @ 1437:12.1,64.2
do 324 The Lost Ingots | Gather 5 Lightforge Ingots, then return to Glorin Steelbrow in the… @ 1437:11.8,64.4
turnin 324 The Lost Ingots | Glorin Steelbrow @ 1437:10.6,60.6
accept 322 Blessed Arm | Glorin Steelbrow @ 1437:10.6,60.6
accept 87491 Spark of Freedom | Captive Fire Elemental @ 1437:45.6,16.6
turnin 87491 Spark of Freedom | Roggo Harlbarrow @ 1437:49.9,18.1
accept 631 The Thandol Span | Rhag Garmason @ 1437:49.9,18.2
turnin 631 The Thandol Span | Ebenezer Rustlocke's Corpse @ 1437:51.3,8.0
accept 632 The Thandol Span | Ebenezer Rustlocke's Corpse @ 1437:51.3,8.0
turnin 632 The Thandol Span | Rhag Garmason @ 1437:49.9,18.2
note Travel to Stranglethorn Vale
learnflight 19 Learn the flight point: Booty Bay, Stranglethorn @ 1434:27.5,77.7
turnin 93928 Of Mice and Milk | Hemet Nesingwary @ 1434:35.7,10.8
accept 583 Welcome to the Jungle | Barnil Stonepot @ 1434:35.7,10.5
turnin 583 Welcome to the Jungle | Hemet Nesingwary @ 1434:35.7,10.8
accept 185 Tiger Mastery | Ajeck Rouack @ 1434:35.6,10.6
accept 190 Panther Mastery | Sir S. J. Erlgadin @ 1434:35.5,10.6
do 185 Tiger Mastery | Ajeck Rouack of Nesingwary's Expedition wants you to kill 10 Young… @ 1434:35.1,12.1
turnin 185 Tiger Mastery | Ajeck Rouack @ 1434:35.6,10.6
do 190 Panther Mastery | Sir S. J. Erlgadin of Nesingwary's Expedition wants you to kill 10… @ 1434:40.5,11.4
turnin 190 Panther Mastery | Sir S. J. Erlgadin @ 1434:35.5,10.6
accept 575 Supply and Demand | Drizzlik @ 1434:28.3,77.6
do 575 Supply and Demand | Bring 2 Large River Crocolisk Skins to Drizzlik in Booty Bay. @ 1434:36.9,10.5
turnin 575 Supply and Demand | Drizzlik @ 1434:28.3,77.6
note Take the boat from Menethil Harbor (Wetlands) to Theramore, or from Stormwind Harbor to Auberdine, then head for Ashenvale
accept 1021 Vile Satyr! Dryads in Danger! | Illiyana @ 1440:21.7,53.3
accept 1022 The Howling Vale | Sentinel Melyria Frostshadow @ 1440:22.2,53.0
accept 4581 Kayneth Stillwind | Shindrell Swiftfire @ 1440:34.7,48.8
accept 1035 Fallen Sky Lake | Pelturas Whitemoon @ 1440:37.4,51.8
accept 1140 The Tower of Althalaxx | Delgren the Purifier @ 1440:26.2,38.7
accept 86757 Slowing the Orc Advance | Shandrina @ 1440:49.5,67.1
accept 98417 Vengeful Trail | Maseara Autumnmoon @ 1440:81.0,50.2
do 98417 Vengeful Trail | Maseara Autumnmoon wants you to search west of Forest Song, amongst… @ 1440:81.3,50.3
turnin 98417 Vengeful Trail | Maseara Autumnmoon @ 1440:81.0,50.2
accept 98418 Shared Fury | Maseara Autumnmoon @ 1440:81.0,50.2
turnin 1021 Vile Satyr! Dryads in Danger! | Anilia @ 1440:78.3,44.8
accept 1031 The Branch of Cenarius | Anilia @ 1440:78.3,44.8
do 98418 Shared Fury | Kill 5 Xavian Rogues, 5 Felsworn, 5 Betrayers, and 5 Hellcallers… @ 1440:78.4,45.1
do 1031 The Branch of Cenarius | Kill Geltharis and return the Branch of Cenarius to Illiyana at… @ 1440:78.1,46.4
turnin 98418 Shared Fury | Maseara Autumnmoon @ 1440:81.0,50.2
turnin 4581 Kayneth Stillwind | Kayneth Stillwind @ 1440:85.2,44.7
accept 1011 Forsaken Diseases | Kayneth Stillwind @ 1440:85.2,44.7
do 86757 Slowing the Orc Advance | Bring 6 Jagged Orc Swords and 4 Curved Orc Daggers to Shandrina. @ 1440:87.0,59.4
do 1011 Forsaken Diseases | Bring a Bottle of Disease to Kayneth Stillwind in Forest Song. @ 1440:75.3,71.9
turnin 86757 Slowing the Orc Advance | Shandrina @ 1440:49.5,67.1
turnin 1031 The Branch of Cenarius | Illiyana @ 1440:21.7,53.3
turnin 1011 Forsaken Diseases | Kayneth Stillwind @ 1440:85.2,44.7
accept 1012 Insane Druids | Kayneth Stillwind @ 1440:85.2,44.7
do 1140 The Tower of Althalaxx | Free the trapped Highborne souls in Night Run and Satyrnaar, then… @ 1440:66.6,57.0
do 1012 Insane Druids | Kill the druids: Taneel Darkwood, Uthil Mooncall, Mavoris… @ 1440:77.2,74.0
do 1035 Fallen Sky Lake | Retrieve a Fallen Moonstone from the Shadethicket Oracle, then bring… @ 1440:66.7,82.2
turnin 1012 Insane Druids | Kayneth Stillwind @ 1440:85.2,44.7
turnin 1035 Fallen Sky Lake | Pelturas Whitemoon @ 1440:37.4,51.8
turnin 1140 The Tower of Althalaxx | Delgren the Purifier @ 1440:26.2,38.7
do 1022 The Howling Vale | Go to the Howling Vale and study the Tome of Mel'Thandris, then… @ 1440:50.5,39.1
turnin 1022 The Howling Vale | Sentinel Melyria Frostshadow @ 1440:22.2,53.0
note Travel to Thousand Needles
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
note Travel to The Barrens
learnflight 80 Learn the flight point: Ratchet, The Barrens @ 1413:63.1,37.1
turnin 1094 Further Instructions | Sputtervalve @ 1413:63.0,37.2
accept 1095 Further Instructions | Sputtervalve @ 1413:63.0,37.2
accept 1483 Ziz Fizziks | Sputtervalve @ 1413:63.0,37.2
accept 1221 Blueleaf Tubers | Mebok Mizzyrix @ 1413:62.4,37.6
do 1221 Blueleaf Tubers | Grab a Crate with Holes. @ 1413:62.3,37.6
turnin 1221 Blueleaf Tubers | Mebok Mizzyrix @ 1413:62.4,37.6
note Travel to Stonetalon Mountains
turnin 1095 Further Instructions | Ziz Fizziks @ 1442:59.0,62.6
turnin 1483 Ziz Fizziks | Ziz Fizziks @ 1442:59.0,62.6
accept 1096 Gerenzo Wrenchwhistle | Ziz Fizziks @ 1442:59.0,62.6
do 1096 Gerenzo Wrenchwhistle | Bring Gerenzo Wrenchwhistle's Mechanical Arm to Ziz Fizziks in the… @ 1442:62.7,40.2
turnin 1096 Gerenzo Wrenchwhistle | Ziz Fizziks @ 1442:59.0,62.6
level 30 | Run Gnomeregan (Dun Morogh) with a group, or kill monsters in this zone, until level 30
note Take the boat from Theramore to Menethil Harbor, or from Auberdine to Stormwind Harbor, then head for Stranglethorn Vale
accept 186 Tiger Mastery | Ajeck Rouack @ 1434:35.6,10.6
accept 191 Panther Mastery | Sir S. J. Erlgadin @ 1434:35.5,10.6
accept 194 Raptor Mastery | Hemet Nesingwary @ 1434:35.7,10.8
accept 203 The Second Rebellion | Sergeant Yohwa @ 1434:38.0,3.3
accept 204 Bad Medicine | Sergeant Yohwa @ 1434:38.0,3.3
accept 215 Jungle Secrets | Private Thorsen @ 1434:38.0,3.4
turnin 215 Jungle Secrets | Lieutenant Doren @ 1434:38.0,3.0
do 204 Bad Medicine | Bring 7 Jungle Remedies and 1 Venom Fern Extract to Sergeant Yohwa at… @ 1434:44.9,9.5
do 203 The Second Rebellion | Kill 15 Kurzen Jungle Fighters. @ 1434:44.6,10.0
do 186 Tiger Mastery | Ajeck Rouack of Nesingwary's Expedition wants you to kill 10… @ 1434:45.5,14.5
turnin 186 Tiger Mastery | Ajeck Rouack @ 1434:35.6,10.6
turnin 203 The Second Rebellion | Sergeant Yohwa @ 1434:38.0,3.3
turnin 204 Bad Medicine | Sergeant Yohwa @ 1434:38.0,3.3
do 191 Panther Mastery | Sir S. J. Erlgadin of Nesingwary's Expedition wants you to kill 10… @ 1434:29.4,13.6
turnin 191 Panther Mastery | Sir S. J. Erlgadin @ 1434:35.5,10.6
do 194 Raptor Mastery | Hemet Nesingwary wants you to kill 10 Stranglethorn Raptors. @ 1434:25.7,15.8
turnin 194 Raptor Mastery | Hemet Nesingwary @ 1434:35.7,10.8
accept 198 Supplies to Private Thorsen | Krazek @ 1434:26.9,77.2
turnin 198 Supplies to Private Thorsen | Private Thorsen @ 1434:38.0,3.4
[SHAMAN] note Class quests: Call of Air (level 30)
[SHAMAN] accept 94789 Call of Air | Eldrun Stormbreaker @ 1455:46.2,13.0
[SHAMAN] turnin 94789 Call of Air | Veyric Thunderhame @ 1417:59.8,27.4
[SHAMAN] accept 96264 Elemental Aid | Veyric Thunderhame @ 1417:59.8,27.4
[SHAMAN] turnin 96264 Elemental Aid | Veyric Thunderhame @ 1417:59.8,27.4
[DWARF,SHAMAN] accept 79358 Storm, Earth, and Fire | Veyric Thunderhame @ 1417:59.8,27.4
[DWARF,SHAMAN] do 79358 Storm, Earth, and Fire | Collect 5 Twisted Fire Totems, 5 Twisted Earth Totems, 5 Twisted Air… @ 1445:57.5,14.7
[DWARF,SHAMAN] turnin 79358 Storm, Earth, and Fire | Rau Cliffrunner @ 1441:46.1,51.7
[DWARF,SHAMAN] accept 96135 Heed My Call | Veyric Thunderhame @ 1417:59.8,27.4
[DWARF,SHAMAN] do 96135 Heed My Call | Use the Twisted Totems to put an end to the quilboar ritual. @ 1441:54.6,41.4
[DWARF,SHAMAN] turnin 96135 Heed My Call | Veyric Thunderhame @ 1417:59.8,27.4
[SHAMAN] accept 96016 The Tempest's Weapons | Veyric Thunderhame @ 1417:59.8,27.4
[SHAMAN] turnin 96016 The Tempest's Weapons | Bath'rah the Windwatcher @ 1416:80.5,66.9
[DRUID,HUNTER,ROGUE] note Class quests: Wild Leather Vest (level 30)
[DRUID,HUNTER,ROGUE] accept 82657 Wild Leather Vest | Pratt McGrubben @ 1444:30.6,42.7
[DRUID,HUNTER,ROGUE] turnin 82657 Wild Leather Vest | Pratt McGrubben @ 1444:30.6,42.7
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
[WARLOCK] note Class quests: Seeking Strahad (level 30)
[WARLOCK] accept 1798 Seeking Strahad | Gakin the Darkbinder @ 1453:39.2,85.2
[WARLOCK] turnin 1798 Seeking Strahad | Strahad Farsan @ 1413:62.6,35.5
[WARLOCK] accept 1758 Tome of the Cabal | Strahad Farsan @ 1413:62.6,35.5
[WARLOCK] turnin 1758 Tome of the Cabal | Krom Stoutarm @ 1455:74.2,9.4
[WARLOCK] accept 1802 Tome of the Cabal | Krom Stoutarm @ 1455:74.2,9.4
[WARLOCK] do 1802 Tome of the Cabal | Retrieve the Moldy Tome and Tattered Manuscript for Krom Stoutarm in… @ 1424:27.8,72.8
[WARLOCK] turnin 1802 Tome of the Cabal | Krom Stoutarm @ 1455:74.2,9.4
[WARLOCK] accept 1804 Tome of the Cabal | Krom Stoutarm @ 1455:74.2,9.4
[WARLOCK] do 1804 Tome of the Cabal | Bring the Reconstructed Tome and 3 Rods of Channeling to Strahad… @ 1437:49.3,47.5
[WARLOCK] turnin 1804 Tome of the Cabal | Strahad Farsan @ 1413:62.6,35.5
[WARLOCK] accept 1795 The Binding | Strahad Farsan @ 1413:62.6,35.5
[WARLOCK] turnin 1795 The Binding | Strahad Farsan @ 1413:62.6,35.5
[MAGE] note Class quests: Journey to the Marsh (level 30)
[MAGE] accept 1947 Journey to the Marsh | Jennea Cannon @ 1453:49.6,85.8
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
note Travel to Hillsbrad Foothills
accept 559 Farren's Proof | Lieutenant Farren Orinelle @ 1424:51.5,58.4
accept 98463 Talk of the Town | Barkeep Kelly @ 1424:51.6,58.6
accept 659 Hints of a New Plague? | Phin Odelic @ 1424:50.4,59.0
accept 565 Bartolo's Yeti Fur Cloak | Bartolo Ginsetti @ 1424:49.4,55.5
accept 564 Costly Menace | Darren Malvew @ 1424:52.4,56.0
do 559 Farren's Proof | Collect 10 Murloc Heads from the murlocs on the Western Strand for… @ 1424:32.9,71.4
turnin 559 Farren's Proof | Lieutenant Farren Orinelle @ 1424:51.5,58.4
accept 560 Farren's Proof | Lieutenant Farren Orinelle @ 1424:51.5,58.4
turnin 560 Farren's Proof | Marshal Redpath @ 1424:49.5,58.7
accept 561 Farren's Proof | Marshal Redpath @ 1424:49.5,58.7
turnin 561 Farren's Proof | Lieutenant Farren Orinelle @ 1424:51.5,58.4
accept 562 Stormwind Ho! | Lieutenant Farren Orinelle @ 1424:51.5,58.4
do 562 Stormwind Ho! | Kill 10 Daggerspine Shorehunters and 10 Daggerspine Sirens for… @ 1424:57.2,68.3
turnin 562 Stormwind Ho! | Lieutenant Farren Orinelle @ 1424:51.5,58.4
accept 563 Reassignment | Lieutenant Farren Orinelle @ 1424:51.5,58.4
do 565 Bartolo's Yeti Fur Cloak | Bring Bartolo Ginsetti of Southshore a Bolt of Wool, a Hillman's… @ 1424:44.5,31.2
do 564 Costly Menace | Darren Malvew of Southshore wants you to kill 8 Mountain Lions and 10… @ 1424:38.8,24.6
turnin 565 Bartolo's Yeti Fur Cloak | Bartolo Ginsetti @ 1424:49.4,55.5
turnin 564 Costly Menace | Darren Malvew @ 1424:52.4,56.0
note Travel to Stormwind City
[ROGUE] turnin 2359 Klaven's Tower | Master Mathias Shaw @ 1453:78.3,70.7
accept 690 Malin's Request | Archmage Malin @ 1453:50.5,87.5
[WARLOCK] turnin 1717 Gakin's Summons | Gakin the Darkbinder @ 1453:39.2,85.2
accept 1274 The Missing Diplomat | Thomas @ 1453:49.6,44.5
turnin 322 Blessed Arm | Grimand Elmore @ 1453:59.7,33.8
accept 325 Armed and Ready | Grimand Elmore @ 1453:59.7,33.8
turnin 563 Reassignment | Major Samuelson @ 1453:75.8,36.7
turnin 1274 The Missing Diplomat | Bishop DeLavey @ 1453:80.2,44.1
accept 1241 The Missing Diplomat | Bishop DeLavey @ 1453:80.2,44.1
turnin 1241 The Missing Diplomat | Jorgen @ 1453:76.3,85.1
accept 1242 The Missing Diplomat | Jorgen @ 1453:76.3,85.1
turnin 1242 The Missing Diplomat | Elling Trias @ 1453:66.0,74.1
accept 1243 The Missing Diplomat | Elling Trias @ 1453:66.0,74.1
note Travel to Arathi Highlands
learnflight 16 Learn the flight point: Refuge Pointe, Arathi @ 1417:45.8,46.1
turnin 659 Hints of a New Plague? | Quae @ 1417:60.2,53.9
turnin 690 Malin's Request | Skuerto @ 1417:46.6,47.0
accept 681 Northfold Manor | Captain Nials @ 1417:45.8,47.6
do 681 Northfold Manor | Kill 10 Syndicate Highwaymen and 6 Syndicate Mercenaries. @ 1417:33.6,29.2
turnin 681 Northfold Manor | Captain Nials @ 1417:45.8,47.6
[WARLOCK] note Class quests: In Search of Menara Voidrender (level 31)
[WARLOCK] accept 4737 In Search of Menara Voidrender | Zevrost @ 1454:48.5,45.4
[WARLOCK] turnin 4737 In Search of Menara Voidrender | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] note Class quests: In Search of Menara Voidrender (level 31)
[WARLOCK] accept 4738 In Search of Menara Voidrender | Demisette Cloyce @ 1453:39.2,85.0
[WARLOCK] turnin 4738 In Search of Menara Voidrender | Menara Voidrender @ 1413:62.5,35.5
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
[DUNGEON721] note Dungeon: Gnomeregan, levels 29 to 38. Not for you? Skip this dungeon in the ... menu.
[DUNGEON721] accept 2924 Essential Artificials | Klockmort Spannerspan @ 1455:67.9,46.1
[DUNGEON721] accept 2929 The Grand Betrayal | High Tinker Mekkatorque @ 1455:68.8,49.0
[DUNGEON721] accept 2928 Gyrodrillmatic Excavationators | Shoni the Shilent @ 1453:62.6,34.1
[DUNGEON721] group 90 721 Find a group for Gnomeregan @ 1426:24.0,38.0
[DUNGEON721] dungeon 90 721 Run Gnomeregan: its quests are done inside @ 1426:24.0,38.0
[DUNGEON721] turnin 2924 Essential Artificials | Klockmort Spannerspan @ 1455:67.9,46.1
[DUNGEON721] turnin 2929 The Grand Betrayal | High Tinker Mekkatorque @ 1455:68.8,49.0
[DUNGEON721] turnin 2928 Gyrodrillmatic Excavationators | Shoni the Shilent @ 1453:62.6,34.1
note Travel to Stranglethorn Vale
turnin 98463 Talk of the Town | Nixxrax Fillamug @ 1434:27.0,77.2
accept 189 Bloodscalp Ears | Kebok @ 1434:27.0,77.1
accept 605 Singing Blue Shards | Crank Fizzlebub @ 1434:27.1,77.2
accept 97329 Where's the Key? | Zimmix Sputterspark @ 1434:25.0,13.0
do 189 Bloodscalp Ears | Acquire 15 Bloodscalp Ears and return them to Kebok in Booty Bay. @ 1434:24.7,11.5
do 97329 Where's the Key? | Bring the Primitive Key obtained from the trolls at the Ruins of… @ 1434:24.1,10.7
turnin 97329 Where's the Key? | Zimmix Sputterspark @ 1434:25.2,11.3
accept 97331 Zimmix's Great Escape | Zimmix Sputterspark @ 1434:25.2,11.3
do 97331 Zimmix's Great Escape | Escort Zimmix Sputterspark away from the Ruins of Zul'Kunda then tell… @ 1434:26.9,11.4
accept 187 Tiger Mastery | Ajeck Rouack @ 1434:35.6,10.6
accept 200 Bookie Herod | Lieutenant Doren @ 1434:38.0,3.0
turnin 200 Bookie Herod | Bookie Herod's Records @ 1434:43.7,9.4
do 187 Tiger Mastery | Ajeck Rouack of Nesingwary's Expedition wants you to kill 10 Elder… @ 1434:33.5,18.3
turnin 187 Tiger Mastery | Ajeck Rouack @ 1434:35.6,10.6
do 605 Singing Blue Shards | Bring 10 Singing Crystal Shards to Crank Fizzlebub. @ 1434:37.0,41.7
turnin 97331 Zimmix's Great Escape | Wharfmaster Lozgil @ 1434:26.4,73.6
turnin 189 Bloodscalp Ears | Kebok @ 1434:27.0,77.1
turnin 605 Singing Blue Shards | Crank Fizzlebub @ 1434:27.1,77.2
note Travel to Duskwood
turnin 325 Armed and Ready | Sven Yorgen @ 1431:7.8,34.1
accept 225 The Weathered Grave | A Weathered Grave @ 1431:17.7,29.1
accept 254 Digging Through the Dirt | Eliza's Grave Dirt @ 1431:28.9,30.8
turnin 254 Digging Through the Dirt | Eliza's Grave Dirt @ 1431:28.9,30.8
turnin 225 The Weathered Grave | Sirra Von'Indi @ 1431:72.6,47.6
accept 227 Morgan Ladimore | Sirra Von'Indi @ 1431:72.6,47.6
turnin 227 Morgan Ladimore | Commander Althea Ebonlocke @ 1431:73.5,46.8
turnin 1243 The Missing Diplomat | Watcher Backus @ 1431:74.8,44.2
accept 1244 The Missing Diplomat | Watcher Backus @ 1431:74.8,44.2
do 1244 The Missing Diplomat | Find the Defias Docket and return it to Watcher Backus in Duskwood. @ 1431:23.9,72.1
turnin 1244 The Missing Diplomat | Watcher Backus @ 1431:74.8,44.2
accept 1245 The Missing Diplomat | Watcher Backus @ 1431:74.8,44.2
note Take the boat from Menethil Harbor (Wetlands) to Theramore, or from Stormwind Harbor to Auberdine, then head for Dustwallow Marsh
learnflight 32 Learn the flight point: Theramore, Dustwallow Marsh @ 1445:67.5,51.2
accept 1219 The Orc Report | Loose Dirt @ 1445:55.4,25.9
accept 81570 Jarl Needs a Blade | "Swamp Eye" Jarl @ 1445:55.4,26.3
turnin 81570 Jarl Needs a Blade | "Swamp Eye" Jarl @ 1445:55.4,26.3
accept 1282 They Call Him Smiling Jim | Guard Byron @ 1445:66.2,46.1
turnin 1219 The Orc Report | Theramore Lieutenant @ 1445:65.1,47.2
accept 1220 Captain Vimes | Theramore Lieutenant @ 1445:65.1,47.2
turnin 1282 They Call Him Smiling Jim | Captain Garran Vimes @ 1445:68.2,48.6
turnin 1220 Captain Vimes | Captain Garran Vimes @ 1445:68.2,48.6
accept 1253 The Black Shield | Black Shield @ 1445:29.6,48.6
accept 1284 Suspicious Hoofprints | Suspicious Hoofprint @ 1445:29.7,47.6
turnin 1253 The Black Shield | Captain Garran Vimes @ 1445:68.2,48.6
turnin 1284 Suspicious Hoofprints | Captain Garran Vimes @ 1445:68.2,48.6
accept 1319 The Black Shield | Captain Garran Vimes @ 1445:68.2,48.6
turnin 1319 The Black Shield | Caz Twosprocket @ 1445:64.8,50.4
accept 1320 The Black Shield | Caz Twosprocket @ 1445:64.8,50.4
turnin 1320 The Black Shield | Captain Garran Vimes @ 1445:68.2,48.6
level 32 | Run Gnomeregan (Dun Morogh) with a group, or kill monsters in this zone, until level 32
[DUNGEON796] note Dungeon: Scarlet Monastery, levels 26 to 45. Not for you? Skip this dungeon in the ... menu.
[DUNGEON796] accept 1050 Mythology of the Titans | Librarian Mae Paledust @ 1455:75.0,12.5
[DUNGEON796] accept 96800 Past Due | Magus Olvek @ 1416:9.4,62.4
[DUNGEON796] group 189 796 Find a group for Scarlet Monastery @ 1420:84.0,35.0
[DUNGEON796] dungeon 189 796 Run Scarlet Monastery: its quests are done inside @ 1420:84.0,35.0
[DUNGEON796] turnin 1050 Mythology of the Titans | Librarian Mae Paledust @ 1455:75.0,12.5
[DUNGEON796] turnin 96800 Past Due | Magus Olvek @ 1416:9.4,62.4
accept 1177 Hungry! | Mudcrush Durtfeet @ 1445:35.1,38.3
do 1177 Hungry! | Mudcrush Durtfeet in northern Dustwallow wants 8 Mirefin Heads. @ 1445:57.5,14.7
turnin 1177 Hungry! | Mudcrush Durtfeet @ 1445:35.1,38.3
note Travel to Desolace
learnflight 37 Learn the flight point: Nijel's Point, Desolace @ 1443:64.7,10.4
accept 1437 Vahlarriel's Search | Vahlarriel Demonslayer @ 1443:66.4,11.8
turnin 1437 Vahlarriel's Search | Malem Chest @ 1443:56.5,17.8
accept 1465 Vahlarriel's Search | Malem Chest @ 1443:56.5,17.8
turnin 1465 Vahlarriel's Search | Vahlarriel Demonslayer @ 1443:66.4,11.8
accept 1438 Vahlarriel's Search | Vahlarriel Demonslayer @ 1443:66.4,11.8
accept 97284 Vahlarriel's Vengeance | Vahlarriel Demonslayer @ 1443:66.4,11.8
turnin 1438 Vahlarriel's Search | Dalinda Malem @ 1443:54.9,26.1
accept 1439 Search for Tyranis | Dalinda Malem @ 1443:54.9,26.1
do 97284 Vahlarriel's Vengeance | Slay Burning Blade orcs at Thunder Axe Fortress in the Desolace, then… @ 1443:54.8,27.8
do 1439 Search for Tyranis | Find Tyranis Malem in Desolace. @ 1443:53.0,29.1
turnin 1439 Search for Tyranis | Dalinda Malem @ 1443:54.9,26.1
accept 5741 Sceptre of Light | Azore Aldamort @ 1443:38.9,27.2
accept 6161 Claim Rackmore's Treasure! | Rackmore's Log @ 1443:36.1,30.4
do 6161 Claim Rackmore's Treasure! | Find Rackmore's Silver Key. Find Rackmore's Golden Key. Find and open… @ 1443:33.0,22.1
turnin 6161 Claim Rackmore's Treasure! | Rackmore's Chest @ 1443:30.0,8.7
turnin 97284 Vahlarriel's Vengeance | Vahlarriel Demonslayer @ 1443:66.4,11.8
do 5741 Sceptre of Light | Get the Sceptre of Light and then return it to Azore Aldamort at the… @ 1443:55.2,30.1
turnin 5741 Sceptre of Light | Azore Aldamort @ 1443:38.9,27.2
note Take the boat from Theramore to Menethil Harbor, or from Auberdine to Stormwind Harbor, then head for Stranglethorn Vale
accept 195 Raptor Mastery | Hemet Nesingwary @ 1434:35.7,10.8
do 195 Raptor Mastery | Hemet Nesingwary wants you to kill 10 Lashtail Raptors. @ 1434:33.0,23.9
turnin 195 Raptor Mastery | Hemet Nesingwary @ 1434:35.7,10.8
accept 97420 Reduce, Reuse, Reconcile | Gnaz Blunderflame @ 1434:51.0,35.2
do 97420 Reduce, Reuse, Reconcile | Acquire 4 Drums of Crude Oil from the Venture Co. operations at Lake… @ 1434:42.5,18.5
turnin 97420 Reduce, Reuse, Reconcile | Gnaz Blunderflame @ 1434:51.0,35.2
accept 577 Some Assembly Required | Drizzlik @ 1434:28.3,77.6
accept 213 Hostile Takeover | Kebok @ 1434:27.0,77.1
do 577 Some Assembly Required | Bring 5 Snapjaw Crocolisks Skins to Drizzlik in Booty Bay. @ 1434:40.7,22.2
do 213 Hostile Takeover | Retrieve 8 Tumbled Crystals and return them to Kebok in Booty Bay. @ 1434:44.2,20.1
turnin 577 Some Assembly Required | Drizzlik @ 1434:28.3,77.6
turnin 213 Hostile Takeover | Kebok @ 1434:27.0,77.1
level 33 | Run Gnomeregan (Dun Morogh) with a group, or kill monsters in this zone, until level 33
accept 616 The Haunted Isle | Krazek @ 1434:26.9,77.2
turnin 616 The Haunted Isle | Baron Revilgaz @ 1434:27.2,76.9
accept 188 Tiger Mastery | Ajeck Rouack @ 1434:35.6,10.6
accept 210 Krazek's Cookery | Corporal Kaleb @ 1434:37.7,3.3
accept 328 The Hidden Key | Bookie Herod's Records @ 1434:43.7,9.4
turnin 328 The Hidden Key | Bookie Herod's Strongbox @ 1434:49.6,7.6
accept 329 The Spy Revealed! | Bookie Herod's Strongbox @ 1434:49.6,7.6
turnin 329 The Spy Revealed! | Lieutenant Doren @ 1434:38.0,3.0
accept 330 Patrol Schedules | Lieutenant Doren @ 1434:38.0,3.0
turnin 330 Patrol Schedules | Corporal Sethman @ 1434:37.7,3.4
accept 331 Report to Doren | Corporal Sethman @ 1434:37.7,3.4
turnin 331 Report to Doren | Lieutenant Doren @ 1434:38.0,3.0
do 188 Tiger Mastery | Ajeck Rouack of Nesingwary's Expedition wants you to kill Sin'Dall… @ 1434:32.2,17.4
turnin 188 Tiger Mastery | Ajeck Rouack @ 1434:35.6,10.6
turnin 210 Krazek's Cookery | Krazek @ 1434:26.9,77.2
note Travel to Swamp of Sorrows
accept 1389 Draenethyst Crystals | Magtoor @ 1435:26.0,31.4
accept 93585 This Light of Mine | Father Tuttle @ 1435:26.0,31.4
turnin 93585 This Light of Mine | Magtoor @ 1435:26.0,31.4
accept 1396 Encroaching Wildlife | Watcher Biggs @ 1435:26.7,59.8
do 1396 Encroaching Wildlife | Kill 8 Young Sawtooth Crocolisks, 10 Sorrow Spinners and 10 Swamp… @ 1435:33.2,43.2
turnin 1396 Encroaching Wildlife | Watcher Biggs @ 1435:26.7,59.8
accept 1421 The Lost Caravan | Watcher Biggs @ 1435:26.7,59.8
do 1389 Draenethyst Crystals | Bring 6 Draenethyst crystals to Magtoor at The Harborage in the Swamp… @ 1435:62.3,23.6
do 1421 The Lost Caravan | Find the Caravan Chest in the Fallow Sanctuary, obtain the Wizards'… @ 1435:64.5,18.3
turnin 1389 Draenethyst Crystals | Magtoor @ 1435:26.0,31.4
turnin 1421 The Lost Caravan | Watcher Biggs @ 1435:26.7,59.8
level 34 | Run Gnomeregan (Dun Morogh) with a group, or kill monsters in this zone, until level 34
note Travel to Arathi Highlands
accept 642 The Princess Trapped | Shards of Myzrael @ 1417:62.5,33.7
accept 658 Hints of a New Plague? | Quae @ 1417:60.2,53.9
do 658 Hints of a New Plague? | Find the Forsaken Courier and bring back her Sealed Folder to Quae… @ 1417:52.5,61.5
turnin 658 Hints of a New Plague? | Quae @ 1417:60.2,53.9
accept 657 Hints of a New Plague? | Quae @ 1417:60.2,53.9
turnin 657 Hints of a New Plague? | Kinelory @ 1417:60.2,53.9
accept 92872 Dutiful Steps | Caretaker Alaric @ 1417:29.0,59.7
turnin 92872 Dutiful Steps | Caretaker Alaric @ 1417:29.0,59.7
do 642 The Princess Trapped | Gather 12 Motes of Myzrael, then bring them to the Iridescent Shards… @ 1417:81.8,35.9
turnin 642 The Princess Trapped | Iridescent Shards @ 1417:84.3,30.9
accept 651 Stones of Binding | Iridescent Shards @ 1417:84.3,30.9
do 651 Stones of Binding | Gather the Burning Key, the Cresting Key and the Thundering Key from… @ 1417:25.8,30.6
turnin 651 Stones of Binding | Stone of Inner Binding @ 1417:36.2,57.4
note Travel to Stranglethorn Vale
accept 192 Panther Mastery | Sir S. J. Erlgadin @ 1434:35.5,10.6
accept 207 Kurzen's Mystery | Brother Nimetz @ 1434:37.8,3.6
accept 574 Special Forces | Sergeant Yohwa @ 1434:38.0,3.3
do 574 Special Forces | Kill 10 Kurzen Commandoes and 6 Kurzen Headshrinkers. @ 1434:46.2,7.8
turnin 574 Special Forces | Lieutenant Doren @ 1434:38.0,3.0
do 207 Kurzen's Mystery | Find the 4 tablets and bring their legends back to Brother Nimetz. @ 1434:22.9,12.0
turnin 207 Kurzen's Mystery | Brother Nimetz @ 1434:37.8,3.6
do 192 Panther Mastery | Sir S. J. Erlgadin of Nesingwary's Expedition wants you to kill 10… @ 1434:41.3,34.8
turnin 192 Panther Mastery | Sir S. J. Erlgadin @ 1434:35.5,10.6
level 35 | Run Scarlet Monastery (Tirisfal Glades) with a group, or kill monsters in this zone, until level 35
note Travel to Badlands
accept 710 Study of the Elements: Rock | Lotwil Veriatus @ 1418:25.9,44.9
do 710 Study of the Elements: Rock | Find 10 Small Stone Shards and bring them to Lotwil Veriatus in the… @ 1418:18.8,43.0
turnin 710 Study of the Elements: Rock | Lotwil Veriatus @ 1418:25.9,44.9
accept 711 Study of the Elements: Rock | Lotwil Veriatus @ 1418:25.9,44.9
accept 719 A Dwarf and His Tools | Prospector Ryedol @ 1418:53.4,43.4
accept 718 Mirages | Sigrun Ironhew @ 1418:53.8,43.3
accept 720 A Sign of Hope | Crumpled Map @ 1418:53.0,33.9
turnin 720 A Sign of Hope | Prospector Ryedol @ 1418:53.4,43.4
do 719 A Dwarf and His Tools | Find Ryedol's Lucky Pick and return it to Prospector Ryedol south of… @ 1418:43.4,30.1
turnin 719 A Dwarf and His Tools | Prospector Ryedol @ 1418:53.4,43.4
do 718 Mirages | Retrieve the Supply Crate for Sigrun Ironhew. @ 1418:66.9,23.4
turnin 718 Mirages | Sigrun Ironhew @ 1418:53.8,43.3
do 711 Study of the Elements: Rock | Bring 3 Large Stone Slabs to Lotwil Veriatus in the Badlands. @ 1418:40.5,78.3
turnin 711 Study of the Elements: Rock | Lotwil Veriatus @ 1418:25.9,44.9
[PALADIN] note Class quests: The Broken Hammer (level 35)
[PALADIN] accept 79939 The Broken Hammer | Broken Warhammer @ 1443:52.7,84.8
[PALADIN] turnin 79939 The Broken Hammer | Katherine the Pure @ 1453:48.5,49.1
[DWARF,HUMAN,PALADIN] accept 79940 A Lost Brother | Katherine the Pure @ 1453:48.5,49.1
[DWARF,HUMAN,PALADIN] turnin 79940 A Lost Brother | Katherine the Pure @ 1453:48.5,49.1
[PALADIN] note Class quests: Battle at the Mannoroc Coven (level 35)
[PALADIN] accept 96438 Battle at the Mannoroc Coven | Katherine the Pure @ 1453:48.5,49.1
[PALADIN] turnin 96438 Battle at the Mannoroc Coven | Broken Warhammer @ 1443:52.7,84.8
[WARLOCK] note Class quests: Shard of a Felhound (level 35)
[WARLOCK] accept 4962 Shard of a Felhound | Acolyte Wytula @ 1413:62.6,35.3
[WARLOCK] turnin 4962 Shard of a Felhound | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] note Class quests: Shard of an Infernal (level 35)
[WARLOCK] accept 4963 Shard of an Infernal | Acolyte Magaz @ 1413:62.6,35.2
[WARLOCK] turnin 4963 Shard of an Infernal | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] note Class quests: Knowledge of the Orb of Orahil (level 35)
[WARLOCK] accept 4965 Knowledge of the Orb of Orahil | Briarthorn @ 1455:50.4,5.7
[WARLOCK] turnin 4965 Knowledge of the Orb of Orahil | Menara Voidrender @ 1413:62.5,35.5
[WARLOCK] note Class quests: Knowledge of the Orb of Orahil (level 35)
[WARLOCK] accept 4967 Knowledge of the Orb of Orahil | Zevrost @ 1454:48.5,45.4
[WARLOCK] turnin 4967 Knowledge of the Orb of Orahil | Menara Voidrender @ 1413:62.5,35.5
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
level 36 | Run Scarlet Monastery (Tirisfal Glades) with a group, or kill monsters in this zone, until level 36
accept 733 Scrounging | Sigrun Ironhew @ 1418:53.8,43.3
do 733 Scrounging | Get 7 pieces of Scrap Metal for Sigrun. @ 1418:10.6,77.6
turnin 733 Scrounging | Sigrun Ironhew @ 1418:53.8,43.3
note Travel to Riverglades
learnflight 3276 Learn the flight point: Farholde Keep, Riverglades @ 2548:60.6,81.6
accept 94842 Unsavory Plant Food | Halligan Turner @ 2548:40.4,63.5
accept 94931 Stolen Saws | Halligan Turner @ 2548:40.4,63.5
accept 94961 Biting the Hand | Fuzzle @ 2548:47.2,51.2
accept 95642 Abominable Magics | Apprentice Claire @ 2548:47.6,47.6
turnin 95642 Abominable Magics | Apprentice Claire @ 2548:47.6,47.6
do 94961 Biting the Hand | Bring 20 Twilight Finger Bones to Fuzzle. @ 2548:46.6,49.0
turnin 94961 Biting the Hand | Fuzzle @ 2548:47.5,48.4
accept 94925 A Fur Trade | Watcher Cornelius @ 2548:58.9,61.3
do 94925 A Fur Trade | Bring 8 Prized Lion Hides to Watcher Terral. @ 2548:59.3,53.9
turnin 94925 A Fur Trade | Watcher Cornelius @ 2548:58.9,61.3
accept 95059 Frazzlespark's Crate | Friz Frazzlespark @ 2548:77.0,52.8
accept 95121 A Taste of the Sea | Fimbo Greasemitz @ 2548:79.0,54.0
turnin 95059 Frazzlespark's Crate | Demar Brant @ 2548:66.4,80.8
accept 94881 Curious Trinkets | Ashe Amberhall @ 2548:66.6,81.0
accept 95603 Bats in the Belfry | Sister Rowland @ 2548:61.8,83.0
do 95603 Bats in the Belfry | Kill 5 Roosting Duskbats in the Farholde Cathedral for Sister Rowland. @ 2548:60.8,85.0
turnin 95603 Bats in the Belfry | Sister Rowland @ 2548:61.8,83.0
do 95121 A Taste of the Sea | Gather 12 Murloc Eyes and 6 pieces of Sand Crawler Meat for Fimbo… @ 2548:71.0,69.5
do 94842 Unsavory Plant Food | Gather 4 Jumbo Crawfish Shells, 4 pieces of Fresh Manure, and 8… @ 2548:70.6,67.8
turnin 95121 A Taste of the Sea | Fimbo Greasemitz @ 2548:79.0,54.0
turnin 94842 Unsavory Plant Food | Halligan Turner @ 2548:42.0,59.7
accept 94843 From Seed to Sprout | Halligan Turner @ 2548:42.0,59.7
turnin 94843 From Seed to Sprout | Halligan Turner @ 2548:42.0,59.7
do 94881 Curious Trinkets | Retrieve 25 Twilight Charms from Twilight Shadowmancers and Twilight… @ 2548:46.6,49.0
turnin 94881 Curious Trinkets | Ashe Amberhall @ 2548:66.6,81.0
do 94931 Stolen Saws | Recover 8 Saw Blades from the gnoll camps in Bristle Hills for… @ 2548:20.4,69.4
turnin 94931 Stolen Saws | Halligan Turner @ 2548:40.4,63.5
note Travel to Desolace
accept 261 Down the Scarlet Path | Brother Anton @ 1443:66.5,7.9
accept 93224 Carved Centaur Totems | Captain Pentigast @ 1443:66.7,10.9
accept 5501 Bone Collector | Bibbly F'utzbuckle @ 1443:62.3,39.0
accept 79229 Highway Robbery | Extinguished Campfire @ 1443:47.5,54.6
do 5501 Bone Collector | Bring 10 Kodo Bones from the Kodo Graveyard to Bibbly F'utzbuckle at… @ 1443:51.1,60.0
turnin 5501 Bone Collector | Bibbly F'utzbuckle @ 1443:62.3,39.0
turnin 79229 Highway Robbery | Bibbly F'utzbuckle @ 1443:62.3,39.0
do 93224 Carved Centaur Totems | Acquire 5 Carved Centaur Totems by slaying centaur of any clan… @ 1443:65.8,72.3
do 261 Down the Scarlet Path | Destroy 30 Undead Ravagers, then return to Brother Anton at Nijel's… @ 1443:63.9,89.0
turnin 93224 Carved Centaur Totems | Captain Pentigast @ 1443:66.7,10.9
turnin 261 Down the Scarlet Path | Brother Anton @ 1443:66.5,7.9
level 37 | Run Scarlet Monastery (Tirisfal Glades) with a group, or kill monsters in this zone, until level 37
note Take the boat from Theramore to Menethil Harbor, or from Auberdine to Stormwind Harbor, then head for Stranglethorn Vale
accept 196 Raptor Mastery | Hemet Nesingwary @ 1434:35.7,10.8
accept 205 Troll Witchery | Brother Nimetz @ 1434:37.8,3.6
do 205 Troll Witchery | Bring 4 Skullsplitter Fetishes to Brother Nimetz at the Rebel Camp. @ 1434:45.9,38.0
turnin 205 Troll Witchery | Brother Nimetz @ 1434:37.8,3.6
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
do 606 Scaring Shaky | Bring 5 Mistvale Giblets to "Shaky" Phillipe in Booty Bay. @ 1434:33.0,64.8
turnin 606 Scaring Shaky | "Shaky" Phillipe @ 1434:26.9,73.6
accept 607 Return to MacKinley | "Shaky" Phillipe @ 1434:26.9,73.6
turnin 607 Return to MacKinley | "Sea Wolf" MacKinley @ 1434:27.8,77.1
do 196 Raptor Mastery | Hemet Nesingwary wants you to kill 10 Jungle Stalkers. @ 1434:28.9,44.2
do 600 Venture Company Mining | Bring 10 Singing Blue Crystals to Crank Fizzlebub in Booty Bay. @ 1434:41.4,43.8
turnin 196 Raptor Mastery | Hemet Nesingwary @ 1434:35.7,10.8
turnin 600 Venture Company Mining | Crank Fizzlebub @ 1434:27.1,77.2
[SHAMAN] note Class quests: Challenge of the Desert Wolf (level 37)
[SHAMAN] accept 95753 Challenge of the Desert Wolf | Odd Totem @ 1446:43.0,41.2
[SHAMAN] turnin 95753 Challenge of the Desert Wolf | Odd Totem @ 1446:45.6,37.8
note Travel to Stormwind City
turnin 1245 The Missing Diplomat | Elling Trias @ 1453:66.0,74.1
accept 1246 The Missing Diplomat | Elling Trias @ 1453:66.0,74.1
accept 1363 Mazen's Behest | Mazen Mac'Nadir @ 1453:51.8,74.2
turnin 1363 Mazen's Behest | Acolyte Dellis @ 1453:51.4,73.8
turnin 1246 The Missing Diplomat | Dashel Stonefist @ 1453:74.3,59.2
level 38 | Run Razorfen Downs (The Barrens) with a group, or kill monsters in this zone, until level 38
level 39 | Run Razorfen Downs (The Barrens) with a group, or kill monsters in this zone, until level 39
[DUNGEON722] note Dungeon: Razorfen Downs, levels 37 to 46. Not for you? Skip this dungeon in the ... menu.
[DUNGEON722] accept 3636 Bring the Light | Archbishop Benedictus @ 1453:50.3,45.5
[DUNGEON722] accept 6626 A Host of Evil | Myriam Moonsinger @ 1413:49.0,94.9
[DUNGEON722] accept 96773 The Coldbringer's Eye | Archmage Lan'dalock @ 1416:15.4,74.0
[DUNGEON722] group 129 722 Find a group for Razorfen Downs @ 1413:50.0,93.0
[DUNGEON722] dungeon 129 722 Run Razorfen Downs: its quests are done inside @ 1413:50.0,93.0
[DUNGEON722] turnin 6626 A Host of Evil | Myriam Moonsinger @ 1413:49.0,94.9
[DUNGEON722] turnin 3636 Bring the Light | Archbishop Benedictus @ 1453:50.3,45.5
[DUNGEON722] turnin 96773 The Coldbringer's Eye | Archmage Lan'dalock @ 1416:15.4,74.0
note Travel to Stranglethorn Vale
accept 209 Skullsplitter Tusks | Kebok @ 1434:27.0,77.1
accept 604 The Bloodsail Buccaneers | Fleet Master Seahorn @ 1434:27.2,77.0
accept 617 Akiris by the Bundle | Privateer Bloads @ 1434:26.8,76.4
accept 576 Keep An Eye Out | Dizzy One-Eye @ 1434:28.6,75.9
do 576 Keep An Eye Out | Dizzy One-Eye in Booty Bay wants you to retrieve his eye from the… @ 1434:29.9,81.2
turnin 576 Keep An Eye Out | Dizzy One-Eye @ 1434:28.6,75.9
do 604 The Bloodsail Buccaneers | Fleet Master Seahorn in Booty Bay wants you to kill 10 Bloodsail… @ 1434:27.2,82.7
turnin 604 The Bloodsail Buccaneers | Fleet Master Seahorn @ 1434:27.2,77.0
do 617 Akiris by the Bundle | Bring 10 Bundles of Akiris Reed to Privateer Bloads in Booty Bay. @ 1434:26.2,62.4
turnin 617 Akiris by the Bundle | Privateer Bloads @ 1434:26.8,76.4
do 209 Skullsplitter Tusks | Acquire 18 Skullsplitter Tusks and return them to Kebok. @ 1434:46.5,38.8
turnin 209 Skullsplitter Tusks | Kebok @ 1434:27.0,77.1
level 40 | Run Razorfen Downs (The Barrens) with a group, or kill monsters in this zone, until level 40
accept 621 Zanzil's Secret | Crank Fizzlebub @ 1434:27.1,77.2
accept 609 Voodoo Dues | "Sea Wolf" MacKinley @ 1434:27.8,77.1
do 621 Zanzil's Secret | Bring 12 samples of Zanzil's Mixture to Crank Fizzlebub in Booty Bay. @ 1434:39.6,57.9
do 609 Voodoo Dues | Bring Maury's Clubbed Foot, Jon-Jon's Golden Spyglass, and Chucky's… @ 1434:34.9,51.8
turnin 609 Voodoo Dues | "Sea Wolf" MacKinley @ 1434:27.8,77.1
turnin 621 Zanzil's Secret | Crank Fizzlebub @ 1434:27.1,77.2
[NIGHTELF,DRUID] note Class quests: Wisdom of the Guardians (level 40)
[NIGHTELF,DRUID] accept 81924 Wisdom of the Guardians | Tyrisius @ 1444:57.2,69.0
[NIGHTELF,DRUID] turnin 81924 Wisdom of the Guardians | Tyrisius @ 1444:57.2,69.0
[DWARF,HUMAN,PALADIN] note Class quests: The Tome of Nobility (level 40)
[DWARF,HUMAN,PALADIN] accept 4485 The Tome of Nobility | Arthur the Faithful @ 1453:49.6,49.8
[DWARF,HUMAN,PALADIN] turnin 4485 The Tome of Nobility | Duthorian Rall @ 1453:50.5,47.5
[DWARF,HUMAN,PALADIN] note Class quests: The Tome of Nobility (level 40)
[DWARF,HUMAN,PALADIN] accept 4486 The Tome of Nobility | Brandur Ironhammer @ 1455:23.1,6.1
[DWARF,HUMAN,PALADIN] turnin 4486 The Tome of Nobility | Duthorian Rall @ 1453:50.5,47.5
[WARLOCK] note Class quests: Summon Felsteed (level 40)
[WARLOCK] accept 4487 Summon Felsteed | Briarthorn @ 1455:50.4,5.7
[WARLOCK] turnin 4487 Summon Felsteed | Strahad Farsan @ 1413:62.6,35.5
[WARLOCK] note Class quests: Summon Felsteed (level 40)
[WARLOCK] accept 4488 Summon Felsteed | Demisette Cloyce @ 1453:39.2,85.0
[WARLOCK] turnin 4488 Summon Felsteed | Strahad Farsan @ 1413:62.6,35.5
[WARLOCK] note Class quests: Summon Felsteed (level 40)
[WARLOCK] accept 4490 Summon Felsteed | Strahad Farsan @ 1413:62.6,35.5
[WARLOCK] turnin 4490 Summon Felsteed | Strahad Farsan @ 1413:62.6,35.5
[DWARF,HUMAN,PALADIN] note Class quests: The Tome of Nobility (level 40)
[DWARF,HUMAN,PALADIN] accept 1661 The Tome of Nobility | Duthorian Rall @ 1453:50.5,47.5
[DWARF,HUMAN,PALADIN] turnin 1661 The Tome of Nobility | Duthorian Rall @ 1453:50.5,47.5
note Take the boat from Menethil Harbor (Wetlands) to Theramore, or from Stormwind Harbor to Auberdine, then head for Feralas
learnflight 31 Learn the flight point: Thalanaar, Feralas @ 1444:89.5,45.9
learnflight 41 Learn the flight point: Feathermoon, Feralas @ 1444:30.3,43.3
turnin 1059 Reclaiming the Charred Vale | Falfindel Waywarder @ 1444:89.6,46.6
accept 2982 The High Wilderness | Angelas Moonbreeze @ 1444:31.8,45.6
accept 2866 The Ruins of Solarsal | Shandris Feathermoon @ 1444:30.3,46.2
accept 4124 The Missing Courier | Latronicus Moonspear @ 1444:30.4,46.2
turnin 4124 The Missing Courier | Ginro Hearthkindle @ 1444:31.9,45.1
accept 4125 The Missing Courier | Ginro Hearthkindle @ 1444:31.9,45.1
turnin 2866 The Ruins of Solarsal | Solarsal Gazebo @ 1444:26.3,52.3
accept 2867 Return to Feathermoon Stronghold | Solarsal Gazebo @ 1444:26.3,52.3
turnin 2867 Return to Feathermoon Stronghold | Shandris Feathermoon @ 1444:30.3,46.2
accept 3130 Against the Hatecrest | Shandris Feathermoon @ 1444:30.3,46.2
turnin 3130 Against the Hatecrest | Latronicus Moonspear @ 1444:30.4,46.2
accept 2869 Against the Hatecrest | Latronicus Moonspear @ 1444:30.4,46.2
turnin 4125 The Missing Courier | Wrecked Row Boat @ 1444:45.4,65.0
accept 4127 Boat Wreckage | Wrecked Row Boat @ 1444:45.4,65.0
turnin 4127 Boat Wreckage | Ginro Hearthkindle @ 1444:31.9,45.1
accept 4129 The Knife Revealed | Ginro Hearthkindle @ 1444:31.9,45.1
turnin 4129 The Knife Revealed | Quintis Jonespyre @ 1444:32.5,43.8
accept 4130 Psychometric Reading | Quintis Jonespyre @ 1444:32.5,43.8
turnin 4130 Psychometric Reading | Ginro Hearthkindle @ 1444:31.9,45.1
accept 4131 The Woodpaw Gnolls | Ginro Hearthkindle @ 1444:31.9,45.1
do 2869 Against the Hatecrest | Bring 10 Hatecrest Naga Scales to Latronicus Moonspear in Feathermoon… @ 1444:26.7,63.7
turnin 2869 Against the Hatecrest | Latronicus Moonspear @ 1444:30.4,46.2
turnin 4131 The Woodpaw Gnolls | Large Leather Backpacks @ 1444:73.3,56.3
do 2982 The High Wilderness | Angelas Moonbreeze wants you to kill 8 Gordunni Warlocks, 8 Gordunni… @ 1444:60.6,57.6
turnin 2982 The High Wilderness | Angelas Moonbreeze @ 1444:31.8,45.6
note Travel to Dustwallow Marsh
accept 1252 Lieutenant Paval Reethe | Theramore Guard Badge @ 1445:29.8,48.2
accept 98205 Whelps are the Worst! | Drazzit Dripvalve @ 1445:41.0,75.8
accept 98215 Dragon Scales, Post Burnt Tails | Drazzit Dripvalve @ 1445:41.0,75.8
do 98205 Whelps are the Worst! | Slay 8 Searing Hatchlings and 8 Searing Whelps. @ 1445:45.5,73.1
turnin 98205 Whelps are the Worst! | Drazzit Dripvalve @ 1445:41.0,75.8
do 98215 Dragon Scales, Post Burnt Tails | Bring 20 Shed Dark Dragonscales to Drazzit Dripvalve. @ 1445:45.1,69.7
turnin 98215 Dragon Scales, Post Burnt Tails | Drazzit Dripvalve @ 1445:41.0,75.8
turnin 1252 Lieutenant Paval Reethe | Captain Garran Vimes @ 1445:68.2,48.6
accept 1259 Lieutenant Paval Reethe | Captain Garran Vimes @ 1445:68.2,48.6
turnin 1259 Lieutenant Paval Reethe | Adjutant Tesoran @ 1445:68.0,48.1
accept 1285 Daelin's Men | Adjutant Tesoran @ 1445:68.0,48.1
turnin 1285 Daelin's Men | Captain Garran Vimes @ 1445:68.2,48.6
accept 1286 The Deserters | Captain Garran Vimes @ 1445:68.2,48.6
turnin 1286 The Deserters | Balos Jacken @ 1445:36.1,54.3
accept 1287 The Deserters | Balos Jacken @ 1445:36.1,54.3
turnin 1287 The Deserters | Captain Garran Vimes @ 1445:68.2,48.6
level 41 | Run Razorfen Downs (The Barrens) with a group, or kill monsters in this zone, until level 41
note Travel to Tanaris
learnflight 39 Learn the flight point: Gadgetzan, Tanaris @ 1446:51.0,29.3
accept 1690 Wastewander Justice | Chief Engineer Bilgewhizzle @ 1446:52.5,28.5
accept 1707 Water Pouch Bounty | Spigot Operator Luglunket @ 1446:52.5,28.4
accept 2875 WANTED: Andre Firebeard | Wanted Poster @ 1446:51.8,27.0
accept 97536 Gnomish Garbage | Jhordy Lapforge @ 1446:52.3,26.9
turnin 97536 Gnomish Garbage | Jhordy Lapforge @ 1446:52.3,26.9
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
level 42 | Run Uldaman (Badlands) with a group, or kill monsters in this zone, until level 42
accept 2781 WANTED: Caliph Scorpidsting | Wanted Poster @ 1446:51.8,27.0
do 2781 WANTED: Caliph Scorpidsting | Bring the head of Caliph Scorpidsting to Chief Engineer Bilgewhizzle… @ 1446:61.8,38.2
turnin 2781 WANTED: Caliph Scorpidsting | Chief Engineer Bilgewhizzle @ 1446:52.5,28.5
[MAGE] note Class quests: A Lesson in Literacy (level 42)
[MAGE] accept 82084 A Lesson in Literacy | Owen Thadd @ 1458:73.4,33.0
[MAGE] do 82084 A Lesson in Literacy | Track down and collect the spellbook materials requested by the… @ 1425:39.1,52.6
[MAGE] turnin 82084 A Lesson in Literacy | Owen Thadd @ 1458:73.4,33.0
note Travel to Feralas
accept 2821 The Mark of Quality | Pratt McGrubben @ 1444:30.6,42.7
[DRUID,HUNTER,ROGUE] accept 82657 Wild Leather Vest | Pratt McGrubben @ 1444:30.6,42.7
[DRUID,HUNTER,ROGUE] turnin 82657 Wild Leather Vest | Pratt McGrubben @ 1444:30.6,42.7
accept 2870 Against Lord Shalzaru | Latronicus Moonspear @ 1444:30.4,46.2
accept 4135 The Writhing Deep | Large Leather Backpacks @ 1444:73.3,56.3
turnin 4135 The Writhing Deep | Zukk'ash Pod @ 1444:72.1,63.7
do 2821 The Mark of Quality | Bring 10 Thick Yeti Hides to Pratt McGrubben in Feathermoon… @ 1444:52.3,58.5
turnin 2821 The Mark of Quality | Pratt McGrubben @ 1444:30.6,42.7
do 2870 Against Lord Shalzaru | Eliminate Lord Shalzaru, and then bring the Mysterious Relic he… @ 1444:28.5,70.5
turnin 2870 Against Lord Shalzaru | Latronicus Moonspear @ 1444:30.4,46.2
accept 2871 Delivering the Relic | Latronicus Moonspear @ 1444:30.4,46.2
turnin 2871 Delivering the Relic | Vestia Moonspear @ 1444:30.1,45.1
level 43 | Run Uldaman (Badlands) with a group, or kill monsters in this zone, until level 43
level 44 | Run Uldaman (Badlands) with a group, or kill monsters in this zone, until level 44
accept 7733 Improved Quality | Pratt McGrubben @ 1444:30.6,42.7
do 7733 Improved Quality | Bring 10 Rage Scar Yeti Hides to Pratt McGrubben at Feathermoon… @ 1444:53.8,32.0
turnin 7733 Improved Quality | Pratt McGrubben @ 1444:30.6,42.7
[PALADIN] note Class quests: The Price of Hope (level 44)
[PALADIN] accept 82135 The Price of Hope | Aeonas the Vindicated @ 1448:45.0,52.0
[PALADIN] turnin 82135 The Price of Hope | Katherine the Pure @ 1453:48.5,49.1
note Travel to Tanaris
accept 97530 Dunemaul Dues | Security Chief Bilgewhizzle @ 1446:67.1,23.9
accept 3161 Gahz'ridian | Marvon Rivetseeker @ 1446:52.7,45.9
do 97530 Dunemaul Dues | Security Chief Bilgewhizzle of Steamwheedle Port in Tanaris wants you… @ 1446:40.7,56.9
do 3161 Gahz'ridian | Marvon Rivetseeker in Tanaris wants you to collect 30 Gahz'ridian… @ 1446:46.2,63.3
turnin 3161 Gahz'ridian | Marvon Rivetseeker @ 1446:52.7,45.9
turnin 97530 Dunemaul Dues | Security Chief Bilgewhizzle @ 1446:67.1,23.9
level 45 | Run Zul'Farrak (Tanaris) with a group, or kill monsters in this zone, until level 45
accept 5863 The Dunemaul Compound | Andi Lynn @ 1446:52.8,27.4
accept 2605 The Thirsty Goblin | Marin Noggenfogger @ 1446:51.8,28.7
do 5863 The Dunemaul Compound | Andi Lynn in Gadgetzan wants you to destroy the Dunemaul Compound by… @ 1446:40.7,56.9
do 2605 The Thirsty Goblin | Collect a Laden Dew Gland and bring it to Marin Noggenfogger in… @ 1446:29.4,66.3
turnin 2605 The Thirsty Goblin | Marin Noggenfogger @ 1446:51.8,28.7
accept 2606 In Good Taste | Marin Noggenfogger @ 1446:51.8,28.7
turnin 5863 The Dunemaul Compound | Andi Lynn @ 1446:52.8,27.4
turnin 2606 In Good Taste | Sprinkle @ 1446:51.1,26.9
[PALADIN] note Class quests: In Search of Aeonas (level 45)
[PALADIN] accept 96476 In Search of Aeonas | Katherine the Pure @ 1453:48.5,49.1
[PALADIN] turnin 96476 In Search of Aeonas | Aeonas the Vindicated @ 1448:45.0,52.0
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
[PALADIN] note Class quests: The Mysterious Merchant (level 45)
[PALADIN] accept 81764 The Mysterious Merchant | Katherine the Pure @ 1453:48.5,49.1
[PALADIN] turnin 81764 The Mysterious Merchant | Elrick @ 1445:66.4,45.4
[PALADIN] note Class quests: Elrick, Paladin of the Silver Hand (level 45)
[PALADIN] accept 81765 Elrick, Paladin of the Silver Hand | Elrick @ 1445:66.4,45.4
[PALADIN] turnin 81765 Elrick, Paladin of the Silver Hand | Innkeeper Janene @ 1445:66.6,45.2
[PALADIN] note Class quests: Materials of Significance (level 45)
[PALADIN] accept 81790 Materials of Significance | Gregory @ 1448:44.6,52.0
[PALADIN] do 81790 Materials of Significance | Use the hints in Gregory's Note to determine where to find the… @ 1448:44.5,41.2
[PALADIN] turnin 81790 Materials of Significance | Gregory @ 1448:44.6,52.0
[PALADIN] note Class quests: The Ritual (level 45)
[PALADIN] accept 81885 The Ritual | Aeonas the Vindicated @ 1448:45.0,52.0
[PALADIN] turnin 81885 The Ritual | Aeonas the Vindicated @ 1448:45.0,52.0
[DRUID,HUNTER] note Class quests: Brought to Heel (level 45)
[DRUID,HUNTER] accept 81919 Brought to Heel | Bloodmage Lynnore @ 1419:50.6,14.3
[DRUID,HUNTER] do 81919 Brought to Heel | Bring the fel lifeblood of Calefactus the Unleashed to Bloodmage… @ 1419:47.8,38.0
[DRUID,HUNTER] turnin 81919 Brought to Heel | Bloodmage Lynnore @ 1419:50.6,14.3
note Travel to Azshara
learnflight 64 Learn the flight point: Talrendis Point, Azshara @ 1447:11.9,77.5
accept 5535 Spiritual Unrest | Loh'atu @ 1447:11.4,78.2
accept 5536 A Land Filled with Hatred | Loh'atu @ 1447:11.4,78.2
accept 89001 Home on the Range | Berdun Cliffbrew @ 1447:12.4,77.2
do 5535 Spiritual Unrest | Destroy 6 Highborne Apparitions and 6 Highborne Lichlings before… @ 1447:16.6,69.4
turnin 5535 Spiritual Unrest | Loh'atu @ 1447:11.4,78.2
do 5536 A Land Filled with Hatred | Kill 6 Haldarr Satyr, 2 Haldarr Tricksters, 2 Haldarr Felsworn and… @ 1447:19.8,62.2
turnin 5536 A Land Filled with Hatred | Loh'atu @ 1447:11.4,78.2
do 89001 Home on the Range | Bring 5 Mosshoof Hides to Berdun Cliffbrew at Talrendis Point in… @ 1447:40.4,69.1
turnin 89001 Home on the Range | Berdun Cliffbrew @ 1447:12.4,77.2
note Take the boat from Theramore to Menethil Harbor, or from Auberdine to Stormwind Harbor, then head for Searing Gorge
learnflight 74 Learn the flight point: Thorium Point, Searing Gorge @ 1427:37.9,30.4
accept 7723 Curse These Fat Fingers | Hansel Heavyhands @ 1427:38.6,27.8
accept 7724 Fiery Menace! | Hansel Heavyhands @ 1427:38.6,27.8
accept 7727 Incendosaurs? Whateverosaur is More Like It | Hansel Heavyhands @ 1427:38.6,27.8
accept 7728 STOLEN: Smithing Tuyere and Lookout's Spyglass | Wanted/Missing/Lost & Found @ 1427:37.6,26.5
accept 7729 JOB OPPORTUNITY: Culling the Competition | Wanted/Missing/Lost & Found @ 1427:37.6,26.5
do 7727 Incendosaurs? Whateverosaur is More Like It | Hansel Heavyhands wants you to kill 20 Incendosaurs. @ 1427:48.5,26.5
turnin 7727 Incendosaurs? Whateverosaur is More Like It | Hansel Heavyhands @ 1427:38.6,27.8
do 7729 JOB OPPORTUNITY: Culling the Competition | Slay 15 Dark Iron Taskmasters and 15 Dark Iron Slavers. Return to… @ 1427:42.8,40.5
turnin 7729 JOB OPPORTUNITY: Culling the Competition | Taskmaster Scrange @ 1427:39.0,27.5
do 7723 Curse These Fat Fingers | Hansel Heavyhands wants you to kill 20 Heavy War Golems. @ 1427:38.3,48.0
do 7728 STOLEN: Smithing Tuyere and Lookout's Spyglass | Find and return the Smithing Tuyere and Lookout's Spyglass to… @ 1427:38.1,51.4
turnin 7723 Curse These Fat Fingers | Hansel Heavyhands @ 1427:38.6,27.8
turnin 7728 STOLEN: Smithing Tuyere and Lookout's Spyglass | Taskmaster Scrange @ 1427:39.0,27.5
do 7724 Fiery Menace! | Hansel Heavyhands wants you to kill 20 Greater Lava Spiders in the… @ 1427:29.3,62.4
turnin 7724 Fiery Menace! | Hansel Heavyhands @ 1427:38.6,27.8
note Travel to The Hinterlands
learnflight 43 Learn the flight point: Aerie Peak, The Hinterlands @ 1425:11.1,46.1
accept 2877 Skulk Rock Clean-up | Fraggar Thundermantle @ 1425:14.8,44.6
accept 86616 Repurposed Totems | Farseer Maret Firetend @ 1425:14.4,42.6
accept 2988 Witherbark Cages | Gryphon Master Talonaxe @ 1425:9.8,44.5
do 2988 Witherbark Cages | Check the cages at the two Witherbark villages, then return to… @ 1425:23.3,58.8
turnin 2988 Witherbark Cages | Gryphon Master Talonaxe @ 1425:9.8,44.5
do 86616 Repurposed Totems | Bring 12 Vilebranch Totems back to Maret Firetend. @ 1425:48.0,65.6
turnin 86616 Repurposed Totems | Farseer Maret Firetend @ 1425:14.4,42.6
do 2877 Skulk Rock Clean-up | Kill 10 Green Sludges and 10 Jade Oozes, and then report back to… @ 1425:56.0,42.7
turnin 2877 Skulk Rock Clean-up | Fraggar Thundermantle @ 1425:14.8,44.6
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
note Travel to Blasted Lands
learnflight 45 Learn the flight point: Nethergarde Keep, Blasted Lands @ 1419:65.5,24.4
accept 2581 Snickerfang Jowls | Bloodmage Drazial @ 1419:50.5,14.2
accept 2583 A Boar's Vitality | Bloodmage Drazial @ 1419:50.5,14.2
accept 2585 The Decisive Striker | Bloodmage Drazial @ 1419:50.5,14.2
accept 2601 The Basilisk's Bite | Bloodmage Lynnore @ 1419:50.6,14.3
accept 2603 Vulture's Vigor | Bloodmage Lynnore @ 1419:50.6,14.3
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
level 47 | Run Maraudon (Desolace) with a group, or kill monsters in this zone, until level 47
level 48 | Run Maraudon (Desolace) with a group, or kill monsters in this zone, until level 48
[DUNGEON2100] note Dungeon: Maraudon, levels 46 to 55. Not for you? Skip this dungeon in the ... menu.
[DUNGEON2100] accept 7028 Twisted Evils | Willow @ 1443:62.2,39.6
[DUNGEON2100] accept 7065 Corruption of Earth and Seed | Keeper Marandis @ 1443:63.8,10.7
[DUNGEON2100] accept 7041 Vyletongue Corruption | Talendria @ 1443:68.5,8.9
[DUNGEON2100] accept 7067 The Pariah's Instructions | Centaur Pariah @ 1443:50.4,86.7
[DUNGEON2100] accept 7070 Shadowshard Fragments | Archmage Tervosh @ 1445:66.4,49.3
[DUNGEON2100] group 349 2100 Find a group for Maraudon @ 1443:29.0,62.0
[DUNGEON2100] dungeon 349 2100 Run Maraudon: its quests are done inside @ 1443:29.0,62.0
[DUNGEON2100] turnin 7067 The Pariah's Instructions | Centaur Pariah @ 1443:50.4,86.7
[DUNGEON2100] turnin 7028 Twisted Evils | Willow @ 1443:62.2,39.6
[DUNGEON2100] turnin 7065 Corruption of Earth and Seed | Keeper Marandis @ 1443:63.8,10.7
[DUNGEON2100] turnin 7041 Vyletongue Corruption | Talendria @ 1443:68.5,8.9
[DUNGEON2100] turnin 7070 Shadowshard Fragments | Archmage Tervosh @ 1445:66.4,49.3
note Travel to The Hinterlands
accept 81786 Hinterlands Mission I: Defeat Moonkin | Field Captain Korlian @ 1425:61.4,34.4
accept 81787 Hinterlands Mission II: Defeat Giant Turtles | Field Captain Korlian @ 1425:61.4,34.4
accept 81826 Hinterlands Mission VII: Recover Star-Touched Dragonegg | Field Captain Korlian @ 1425:61.4,34.4
accept 81830 Hinterlands Mission VIII: Recover Elunar Relic | Field Captain Korlian @ 1425:61.4,34.4
accept 81832 Hinterlands Mission IX: Recover Dreampearl | Field Captain Korlian @ 1425:61.4,34.4
accept 81835 Hinterlands Mission XII: Starshells | Field Captain Korlian @ 1425:61.4,34.4
accept 81838 Hinterlands Mission XIV: Defeat Doomkin | Field Captain Korlian @ 1425:61.4,34.4
accept 81850 Hinterlands Mission XVI: Rescue Elianar Shadowdrinker | Field Captain Korlian @ 1425:61.4,34.4
turnin 81850 Hinterlands Mission XVI: Rescue Elianar Shadowdrinker | Field Captain Korlian @ 1425:61.4,34.4
accept 81851 Hinterlands Mission XVII: Rescue Serlina Starbright | Field Captain Korlian @ 1425:61.4,34.4
turnin 81851 Hinterlands Mission XVII: Rescue Serlina Starbright | Field Captain Korlian @ 1425:61.4,34.4
accept 81852 Hinterlands Mission XVIII: Rescue Veanna Cloudsleeper | Field Captain Korlian @ 1425:61.4,34.4
turnin 81852 Hinterlands Mission XVIII: Rescue Veanna Cloudsleeper | Field Captain Korlian @ 1425:61.4,34.4
accept 82068 Fight the Nightmare Incursions | Field Captain Korlian @ 1425:61.4,34.4
turnin 82068 Fight the Nightmare Incursions | Field Captain Korlian @ 1425:61.4,34.4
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
note Take the boat from Menethil Harbor (Wetlands) to Theramore, or from Stormwind Harbor to Auberdine, then head for Feralas
accept 2844 The Giant Guardian | Rockbiter @ 1444:42.4,22.0
accept 81855 Feralas Mission I: Defeat Children of Cenarius | Field Captain Arunnel @ 1444:48.4,12.4
accept 81856 Feralas Mission II: Defeat Harpies | Field Captain Arunnel @ 1444:48.4,12.4
accept 81861 Feralas Mission VII: Recover Moonglow Dragonegg | Field Captain Arunnel @ 1444:48.4,12.4
accept 81863 Feralas Mission VIII: Recover Keeper's Notes | Field Captain Arunnel @ 1444:48.4,12.4
accept 81864 Feralas Mission IX: Recover Harpy Screed | Field Captain Arunnel @ 1444:48.4,12.4
accept 81872 Feralas Mission XVI: Rescue Mellias Earthtender | Field Captain Arunnel @ 1444:48.4,12.4
turnin 81872 Feralas Mission XVI: Rescue Mellias Earthtender | Field Captain Arunnel @ 1444:48.4,12.4
accept 81873 Feralas Mission XVII: Rescue Nerene Brooksinger | Field Captain Arunnel @ 1444:48.4,12.4
turnin 81873 Feralas Mission XVII: Rescue Nerene Brooksinger | Field Captain Arunnel @ 1444:48.4,12.4
accept 81874 Feralas Mission XVIII: Rescue Jamniss Treemender | Field Captain Arunnel @ 1444:48.4,12.4
turnin 81874 Feralas Mission XVIII: Rescue Jamniss Treemender | Field Captain Arunnel @ 1444:48.4,12.4
turnin 2844 The Giant Guardian | Shay Leafrunner @ 1444:38.2,10.3
do 81856 Feralas Mission II: Defeat Harpies | This quest is no longer available within the game. @ 1444:39.8,12.2
do 81864 Feralas Mission IX: Recover Harpy Screed | This quest is no longer available within the game. @ 1444:38.6,15.7
turnin 81856 Feralas Mission II: Defeat Harpies | Field Captain Arunnel @ 1444:48.4,12.4
turnin 81864 Feralas Mission IX: Recover Harpy Screed | Field Captain Arunnel @ 1444:48.4,12.4
do 81861 Feralas Mission VII: Recover Moonglow Dragonegg | This quest is no longer available within the game. @ 1444:50.7,17.2
turnin 81861 Feralas Mission VII: Recover Moonglow Dragonegg | Field Captain Arunnel @ 1444:48.6,12.4
do 81855 Feralas Mission I: Defeat Children of Cenarius | This quest is no longer available within the game. @ 1444:45.4,19.2
do 81863 Feralas Mission VIII: Recover Keeper's Notes | This quest is no longer available within the game. @ 1444:45.0,20.0
turnin 81855 Feralas Mission I: Defeat Children of Cenarius | Field Captain Arunnel @ 1444:48.4,12.4
turnin 81863 Feralas Mission VIII: Recover Keeper's Notes | Field Captain Arunnel @ 1444:48.4,12.4
accept 7721 Fuel for the Zapping | Zorbin Fandazzle @ 1444:44.8,43.4
accept 3445 The Sunken Temple | Angelas Moonbreeze @ 1444:31.8,45.6
do 7721 Fuel for the Zapping | Collect 10 Water Elemental Cores from the Sea Elementals and Sea… @ 1444:45.9,51.7
turnin 7721 Fuel for the Zapping | Zorbin Fandazzle @ 1444:44.8,43.4
[NIGHTELF,DRUID] accept 81924 Wisdom of the Guardians | Tyrisius @ 1444:57.2,69.0
[NIGHTELF,DRUID] turnin 81924 Wisdom of the Guardians | Tyrisius @ 1444:57.2,69.0
note Travel to Tanaris
turnin 3445 The Sunken Temple | Marvon Rivetseeker @ 1446:52.7,45.9
accept 3362 Thistleshrub Valley | Tran'rek @ 1446:51.6,26.8
accept 97540 Oasis | Tooga @ 1446:31.8,74.2
turnin 97540 Oasis | Tooga @ 1446:31.8,74.2
do 3362 Thistleshrub Valley | Tran'rek in Gadgetzan wants you to kill 8 Gnarled Thistleshrubs and 8… @ 1446:29.7,66.3
turnin 3362 Thistleshrub Valley | Tran'rek @ 1446:51.6,26.8
level 49 | Run Maraudon (Desolace) with a group, or kill monsters in this zone, until level 49
note Travel to Un'Goro Crater
learnflight 79 Learn the flight point: Marshal's Refuge, Un'Goro Crater @ 1449:45.3,6.0
accept 3844 It's a Secret to Everybody | A Wrecked Raft @ 1449:63.0,68.6
turnin 3844 It's a Secret to Everybody | A Small Pack @ 1449:63.1,69.1
accept 4290 The Fare of Lar'korwi | Torwa Pathfinder @ 1449:71.6,76.0
do 4290 The Fare of Lar'korwi | Find the carcass of Lar'korwi's freshest kill and steal a Piece of… @ 1449:68.7,56.7
turnin 4290 The Fare of Lar'korwi | Torwa Pathfinder @ 1449:71.6,76.0
accept 4243 Chasing A-Me 01 | Karna Remtravel @ 1449:46.4,13.4
accept 4503 Shizzle's Flyer | Shizzle @ 1449:44.2,11.6
accept 4141 Muigin and Larion | Muigin @ 1449:42.9,9.6
accept 3881 Expedition Salvation | Williden Marshal @ 1449:44.0,7.1
turnin 4243 Chasing A-Me 01 | A-Me 01 @ 1449:67.7,16.8
do 3881 Expedition Salvation | Bring a Crate of Foodstuffs and Research Equipment to Williden… @ 1449:68.5,36.5
do 4141 Muigin and Larion | Collect 15 Bloodpetals and return to Muigin. @ 1449:56.4,37.3
turnin 4141 Muigin and Larion | Muigin @ 1449:42.9,9.6
turnin 3881 Expedition Salvation | Williden Marshal @ 1449:44.0,7.1
do 4503 Shizzle's Flyer | Collect 8 Webbed Diemetradon Scales and 8 Webbed Pterrordax Scales… @ 1449:42.5,57.3
turnin 4503 Shizzle's Flyer | Shizzle @ 1449:44.2,11.6
level 50 | Run Maraudon (Desolace) with a group, or kill monsters in this zone, until level 50
note Travel to Felwood
learnflight 65 Learn the flight point: Talonbranch Glade, Felwood @ 1448:62.5,24.2
accept 4421 The Corruption of the Jadefire | Eridan Bluewind @ 1448:51.4,81.5
accept 5156 Verifying the Corruption | Taronn Redfeather @ 1448:50.9,81.6
accept 5155 Forces of Jaedenar | Greta Mosshoof @ 1448:51.2,82.1
accept 8460 Timbermaw Ally | Grazle @ 1448:50.9,85.0
do 8460 Timbermaw Ally | Grazle wants you to prove yourself by killing 6 Deadwood Warriors, 6… @ 1448:48.3,90.9
turnin 8460 Timbermaw Ally | Grazle @ 1448:50.9,85.0
[PALADIN] accept 81885 The Ritual | Aeonas the Vindicated @ 1448:45.0,52.0
[PALADIN] turnin 81885 The Ritual | Aeonas the Vindicated @ 1448:45.0,52.0
[WARLOCK] accept 7601 What Niby Commands | Niby the Almighty @ 1448:41.4,44.9
[WARLOCK] turnin 7601 What Niby Commands | Impsy @ 1448:41.4,45.0
do 5156 Verifying the Corruption | Seek out and destroy 2 Entropic Beasts and 2 Entropic Horrors while… @ 1448:43.5,40.4
turnin 5156 Verifying the Corruption | Taronn Redfeather @ 1448:50.9,81.6
do 4421 The Corruption of the Jadefire | Kill 11 Jadefire Felsworns, 9 Jadefire Shadowstalkers, 9 Jadefire… @ 1448:37.1,69.9
do 5155 Forces of Jaedenar | Enter Jaedenar and slay 4 Jaedenar Hounds, 4 Jaedenar Guardsmen, 6… @ 1448:37.7,61.2
turnin 4421 The Corruption of the Jadefire | Eridan Bluewind @ 1448:51.4,81.5
accept 4906 Further Corruption | Eridan Bluewind @ 1448:51.4,81.5
turnin 5155 Forces of Jaedenar | Greta Mosshoof @ 1448:51.2,82.1
do 4906 Further Corruption | Eridan Bluewind in Felwood wants you to kill 8 Jadefire Hellcallers… @ 1448:42.1,18.7
turnin 4906 Further Corruption | Eridan Bluewind @ 1448:51.4,81.5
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
[PRIEST] accept 8254 Cenarion Aid | High Priestess Laurena @ 1453:49.5,44.6
[PRIEST] turnin 8254 Cenarion Aid | Ogtinc @ 1447:42.4,42.6
[PRIEST] accept 8255 Of Coursers We Know | Ogtinc @ 1447:42.4,42.6
[PRIEST] do 8255 Of Coursers We Know | Acquire 4 Healthy Courser Glands and bring them to Ogtinc in Azshara… @ 1447:48.0,74.7
[PRIEST] turnin 8255 Of Coursers We Know | Ogtinc @ 1447:42.4,42.6
[PRIEST] accept 8256 The Ichor of Undeath | Ogtinc @ 1447:42.4,42.6
[PRIEST] do 8256 The Ichor of Undeath | Acquire an Ichor of Undeath for Ogtinc in Azshara. Ogtinc resides… @ 1447:17.3,68.5
[PRIEST] turnin 8256 The Ichor of Undeath | Ogtinc @ 1447:42.4,42.6
[PRIEST] accept 8257 Blood of Morphaz | Ogtinc @ 1447:42.4,42.6
[PRIEST] turnin 8257 Blood of Morphaz | Greta Mosshoof @ 1448:51.2,82.1
[DWARF,HUMAN,PALADIN] note Class quests: Dispelling Evil (level 50)
[DWARF,HUMAN,PALADIN] accept 8414 Dispelling Evil | Commander Ashlam Valorfist @ 1422:42.7,84.0
[DWARF,HUMAN,PALADIN] do 8414 Dispelling Evil | Collect 20 Minion's Scourgestones and bring them to High Priest… @ 1422:48.2,65.4
[DWARF,HUMAN,PALADIN] turnin 8414 Dispelling Evil | High Priest Thel'danis @ 1422:52.0,83.3
[DWARF,HUMAN,PALADIN] accept 8416 Inert Scourgestones | High Priest Thel'danis @ 1422:52.0,83.3
[DWARF,HUMAN,PALADIN] turnin 8416 Inert Scourgestones | Commander Ashlam Valorfist @ 1422:42.7,84.0
[DWARF,HUMAN,PALADIN] accept 8418 Forging the Mightstone | Commander Ashlam Valorfist @ 1422:42.7,84.0
[DWARF,HUMAN,PALADIN] turnin 8418 Forging the Mightstone | Commander Ashlam Valorfist @ 1422:42.7,84.0
[DWARF,HUMAN,PALADIN] note Class quests: Chillwind Point (level 50)
[DWARF,HUMAN,PALADIN] accept 8415 Chillwind Point | Lord Grayson Shadowbreaker @ 1453:48.4,50.2
[DWARF,HUMAN,PALADIN] turnin 8415 Chillwind Point | Commander Ashlam Valorfist @ 1422:42.7,84.0
[WARRIOR] note Class quests: A Troubled Spirit (level 50)
[WARRIOR] accept 8417 A Troubled Spirit | Torm Ragetotem @ 1456:57.2,87.4
[WARRIOR] turnin 8417 A Troubled Spirit | Fallen Hero of the Horde @ 1435:34.3,66.1
[WARLOCK] note Class quests: An Imp's Request (level 50)
[WARLOCK] accept 8419 An Imp's Request | Demisette Cloyce @ 1453:39.2,85.0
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
[DRUID] accept 9063 Torwa Pathfinder | Turak Runetotem @ 1448:61.9,24.5
[DRUID] turnin 9063 Torwa Pathfinder | Torwa Pathfinder @ 1449:71.6,76.0
[DRUID] accept 9052 Bloodpetal Poison | Torwa Pathfinder @ 1449:71.6,76.0
[DRUID] do 9052 Bloodpetal Poison | Collect 8 Bloodcap and 8 Gorishi Stings, and return to Torwa… @ 1449:48.1,75.1
[DRUID] turnin 9052 Bloodpetal Poison | Torwa Pathfinder @ 1449:71.6,76.0
[DRUID] accept 9051 Toxic Test | Torwa Pathfinder @ 1449:71.6,76.0
[DRUID] turnin 9051 Toxic Test | Torwa Pathfinder @ 1449:71.6,76.0
[DRUID] accept 9053 A Better Ingredient | Torwa Pathfinder @ 1449:71.6,76.0
[DRUID] turnin 9053 A Better Ingredient | Torwa Pathfinder @ 1449:71.6,76.0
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
accept 86611 Stag Lord's Bauble | Statue of Malorne @ 1448:42.0,47.5
[WARLOCK] accept 7602 Flawless Fel Essence | Impsy @ 1448:41.4,45.0
[WARLOCK] do 7602 Flawless Fel Essence | Impsy in Felwood has asked that you bring him three Flawless Fel… @ 1448:38.6,50.9
[WARLOCK] turnin 7602 Flawless Fel Essence | Impsy @ 1448:41.4,45.0
turnin 86611 Stag Lord's Bauble | Golhine the Hooded @ 1448:61.9,24.5
turnin 8462 Speak to Nafien | Nafien @ 1448:64.8,8.1
accept 8461 Deadwood of the North | Nafien @ 1448:64.8,8.1
do 8461 Deadwood of the North | Nafien would like you to kill 6 Deadwood Den Watchers, 6 Deadwood… @ 1448:62.3,9.2
turnin 8461 Deadwood of the North | Nafien @ 1448:64.8,8.1
accept 8465 Speak to Salfa | Nafien @ 1448:64.8,8.1
do 86577 A Sampling of Putrescence | Bring 8 Putrescent Bear Organs and 10 Putrescent Wolf Organs to Kelek… @ 1448:44.7,63.3
turnin 86577 A Sampling of Putrescence | Kelek Skykeeper @ 1448:51.1,81.8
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
learnflight 52 Learn the flight point: Everlook, Winterspring @ 1452:62.3,36.6
turnin 8465 Speak to Salfa | Salfa @ 1452:27.7,34.5
turnin 980 The New Springs | Donova Snowden @ 1452:31.3,45.2
note Take the boat from Theramore to Menethil Harbor, or from Auberdine to Stormwind Harbor, then head for Western Plaguelands
learnflight 66 Learn the flight point: Chillwind Camp, Western Plaguelands @ 1422:42.9,85.0
accept 4984 The Wildlife Suffers Too | Mulgris Deepriver @ 1422:53.7,64.7
accept 5142 Little Pamela | Marlene Redpath @ 1422:49.2,78.6
accept 5401 Argent Dawn Commission | Argent Officer Pureheart @ 1422:43.0,83.5
turnin 5401 Argent Dawn Commission | Argent Officer Pureheart @ 1422:43.0,83.5
accept 5021 Better Late Than Never | Janice Felstone @ 1422:38.4,54.0
turnin 5021 Better Late Than Never | Janice's Parcel @ 1422:38.7,55.2
accept 5022 Better Late Than Never | Janice's Parcel @ 1422:38.7,55.2
do 4984 The Wildlife Suffers Too | Destroy 8 Diseased Wolves, and then return to Mulgris Deepriver at… @ 1422:46.5,44.9
turnin 4984 The Wildlife Suffers Too | Mulgris Deepriver @ 1422:53.7,64.7
note Travel to Eastern Plaguelands
learnflight 67 Learn the flight point: Light's Hope Chapel, Eastern Plaguelands @ 1423:71.7,49.6
turnin 5142 Little Pamela | Pamela Redpath @ 1423:31.1,78.0
accept 6021 Zaeldarr the Outcast | Caretaker Alen @ 1423:69.9,53.7
accept 6164 Augustus' Receipt Book | Augustus the Touched @ 1423:11.4,26.4
do 6164 Augustus' Receipt Book | Bring Augustus' Receipt Book to Augustus the Touched in Terrordale. @ 1423:14.0,24.2
turnin 6164 Augustus' Receipt Book | Augustus the Touched @ 1423:11.4,26.4
do 6021 Zaeldarr the Outcast | Bring Zaeldarr's Head to Caretaker Alen at Light's Hope Chapel. @ 1423:23.1,72.6
turnin 6021 Zaeldarr the Outcast | Caretaker Alen @ 1423:69.9,53.7
note Travel to Stormwind City
turnin 5022 Better Late Than Never | Royal Factor Bathrilor @ 1453:57.2,48.1
accept 5048 Good Natured Emma | Royal Factor Bathrilor @ 1453:57.2,48.1
[DWARF,HUMAN,PALADIN] accept 8415 Chillwind Point | Lord Grayson Shadowbreaker @ 1453:48.4,50.2
turnin 5048 Good Natured Emma | Ol' Emma @ 1453:60.2,57.0
accept 5050 Good Luck Charm | Ol' Emma @ 1453:60.2,57.0
accept 5066 A Call to Arms: The Plaguelands! | Crier Goodman @ 1453:56.4,74.1
note Travel to Western Plaguelands
[DWARF,HUMAN,PALADIN] turnin 8415 Chillwind Point | Commander Ashlam Valorfist @ 1422:42.7,84.0
turnin 5066 A Call to Arms: The Plaguelands! | Commander Ashlam Valorfist @ 1422:42.7,84.0
accept 5092 Clear the Way | Commander Ashlam Valorfist @ 1422:42.7,84.0
do 5092 Clear the Way | Kill 10 Skeletal Flayers and 10 Slavering Ghouls in Sorrow Hill. @ 1422:49.5,76.0
turnin 5092 Clear the Way | Commander Ashlam Valorfist @ 1422:42.7,84.0
accept 5215 The Scourge Cauldrons | Commander Ashlam Valorfist @ 1422:42.7,84.0
turnin 5215 The Scourge Cauldrons | High Priestess MacDonnell @ 1422:43.0,84.5
turnin 5050 Good Luck Charm | Janice Felstone @ 1422:38.4,54.0
level 52 | Run The Temple of Atal'Hakkar (Swamp of Sorrows) with a group, or kill monsters in this zone, until level 52
accept 5058 Mrs. Dalson's Diary | Mrs. Dalson's Diary @ 1422:47.8,50.7
turnin 5058 Mrs. Dalson's Diary | Mrs. Dalson's Diary @ 1422:47.8,50.7
accept 4985 The Wildlife Suffers Too | Mulgris Deepriver @ 1422:53.7,64.7
accept 5097 All Along the Watchtowers | Commander Ashlam Valorfist @ 1422:42.7,84.0
do 5097 All Along the Watchtowers | Using the Beacon Torch, mark each tower in Andorhal; you will need to… @ 1422:42.3,66.2
turnin 5097 All Along the Watchtowers | Commander Ashlam Valorfist @ 1422:42.7,84.0
accept 6004 Unfinished Business | Kirsta Deepshadow @ 1422:51.9,28.1
do 6004 Unfinished Business | Kill 2 Scarlet Medics, 2 Scarlet Hunters, 2 Scarlet Magi and 2… @ 1422:50.2,42.2
turnin 6004 Unfinished Business | Kirsta Deepshadow @ 1422:51.9,28.1
do 4985 The Wildlife Suffers Too | Destroy 8 Diseased Grizzlies, and then return to Mulgris Deepriver at… @ 1422:60.5,52.0
turnin 4985 The Wildlife Suffers Too | Mulgris Deepriver @ 1422:53.7,64.7
note Travel to Eastern Plaguelands
accept 5542 Demon Dogs | Tirion Fordring @ 1423:5.2,35.6
accept 5543 Blood Tinged Skies | Tirion Fordring @ 1423:5.2,35.6
accept 5544 Carrion Grubbage | Tirion Fordring @ 1423:5.2,35.6
do 5543 Blood Tinged Skies | Slay 30 Plaguebats and return to Tirion Fordring. @ 1423:30.0,64.2
turnin 5543 Blood Tinged Skies | Tirion Fordring @ 1423:5.2,35.6
do 5544 Carrion Grubbage | Seek out the Carrion Grubs and Devourers of the region. Slay them and… @ 1423:44.1,49.2
do 5542 Demon Dogs | Slay 20 Plaguehound Runts, 5 Plaguehounds and 5 Frenzied… @ 1423:47.6,44.7
turnin 5542 Demon Dogs | Tirion Fordring @ 1423:5.2,35.6
turnin 5544 Carrion Grubbage | Tirion Fordring @ 1423:5.2,35.6
level 53 | Run Blackrock Depths (Searing Gorge) with a group, or kill monsters in this zone, until level 53
level 54 | Run Blackrock Depths (Searing Gorge) with a group, or kill monsters in this zone, until level 54
note Take the boat from Menethil Harbor (Wetlands) to Theramore, or from Stormwind Harbor to Auberdine, then head for Mount Hyjal
learnflight 559 Learn the flight point: Summit of Eternity, Mount Hyjal @ 2482:68.6,44.1
learnflight 3242 Learn the flight point: Tainted Foothills, Mount Hyjal @ 2482:55.1,82.5
accept 90865 Eyes of the Watchers | Eluneth @ 2482:18.4,61.8
accept 96674 Ewe Wandered Off | Mirt @ 2482:15.8,52.6
turnin 96674 Ewe Wandered Off | Mirt @ 2482:15.8,52.6
accept 95027 Feathers in Flight | Hnaz Blunderflame @ 2482:15.6,50.2
accept 93615 Kits and Cats | Shalla'kal @ 2482:31.4,50.0
turnin 93615 Kits and Cats | Shalla'kal @ 2482:31.4,50.0
accept 96979 Sacred Refreshment | Galvinquam Leafsyre @ 2482:32.6,54.2
turnin 96979 Sacred Refreshment | Galvinquam Leafsyre @ 2482:32.6,54.2
do 90865 Eyes of the Watchers | Retrieve 8 Watcher's Eyes for Eluneth. @ 2482:23.9,52.5
turnin 90865 Eyes of the Watchers | Eluneth @ 2482:18.8,61.8
accept 93952 Balance Through Strength | Brerufa @ 2482:20.8,71.4
do 93952 Balance Through Strength | Defeat 9 Deadwood Den Guardians and return to Brerufa. @ 2482:24.0,66.8
turnin 93952 Balance Through Strength | Brerufa @ 2482:20.8,71.4
do 95027 Feathers in Flight | Head south into the valley and collect owl feathers from their nests. @ 2482:27.2,76.8
accept 95317 Notation, Notation, Notation | Curious Crow @ 2482:48.4,85.8
do 95317 Notation, Notation, Notation | Find 12 Fel Ash Experimentation Notes. @ 2482:42.8,71.8
turnin 95317 Notation, Notation, Notation | Curious Crow @ 2482:48.4,85.8
turnin 95027 Feathers in Flight | Hnaz Blunderflame @ 2482:15.6,50.2
note Travel to Winterspring
accept 3783 Are We There, Yeti? | Umi Rumplesnicker @ 1452:60.9,37.6
accept 6603 Trouble in Winterspring! | Meggi Peppinrocker @ 1452:60.7,38.2
accept 5244 The Ruins of Kel'Theril | Wynd Nightchaser @ 1452:52.0,30.4
turnin 5244 The Ruins of Kel'Theril | Jaron Stoneshaper @ 1452:52.1,30.4
do 3783 Are We There, Yeti? | Collect 10 Thick Yeti Furs for Umi Rumplesnicker in Everlook. @ 1452:54.4,36.3
turnin 3783 Are We There, Yeti? | Umi Rumplesnicker @ 1452:60.9,37.6
accept 977 Are We There, Yeti? | Umi Rumplesnicker @ 1452:60.9,37.6
do 977 Are We There, Yeti? | Collect 2 Pristine Yeti Horns for Umi Rumplesnicker in Everlook. @ 1452:70.3,40.6
turnin 977 Are We There, Yeti? | Umi Rumplesnicker @ 1452:60.9,37.6
accept 5163 Are We There, Yeti? | Umi Rumplesnicker @ 1452:60.9,37.6
do 5163 Are We There, Yeti? | Take Umi's Mechanical Yeti and scare her friends with it: @ 1452:61.5,38.6
turnin 5163 Are We There, Yeti? | Umi Rumplesnicker @ 1452:60.9,37.6
turnin 6603 Trouble in Winterspring! | Donova Snowden @ 1452:31.3,45.2
accept 5082 Threat of the Winterfall | Donova Snowden @ 1452:31.3,45.2
accept 8464 Winterfall Activity | Salfa @ 1452:27.7,34.5
do 5082 Threat of the Winterfall | Donova Snowden in Winterspring wants you to kill 8 Winterfall… @ 1452:39.8,42.7
turnin 5082 Threat of the Winterfall | Donova Snowden @ 1452:31.3,45.2
do 8464 Winterfall Activity | Salfa wants you to kill 8 Winterfall Shaman, 8 Winterfall Den… @ 1452:66.8,37.0
turnin 8464 Winterfall Activity | Salfa @ 1452:27.7,34.5
note Travel to Silithus
learnflight 73 Learn the flight point: Cenarion Hold, Silithus @ 1451:50.7,34.6
accept 8277 Deadly Desert Venom | Beetix Ficklespragg @ 1451:51.6,38.6
accept 8280 Securing the Supply Lines | Windcaller Proudhorn @ 1451:51.1,38.3
accept 8284 The Twilight Mystery | Geologist Larksbane @ 1451:49.7,37.5
do 8280 Securing the Supply Lines | Windcaller Proudhorn at Cenarion Hold in Silithus wants you to kill… @ 1451:55.7,28.6
do 8277 Deadly Desert Venom | Beetix Ficklespragg at Cenarion Hold in Silithus wants you to gather… @ 1451:58.5,27.7
turnin 8277 Deadly Desert Venom | Beetix Ficklespragg @ 1451:51.6,38.6
accept 8278 Noggle's Last Hope | Beetix Ficklespragg @ 1451:51.6,38.6
turnin 8280 Securing the Supply Lines | Windcaller Proudhorn @ 1451:51.1,38.3
accept 8281 Stepping Up Security | Windcaller Proudhorn @ 1451:51.1,38.3
do 8281 Stepping Up Security | Windcaller Proudhorn at Cenarion Hold in Silithus wants you to slay… @ 1451:39.5,50.8
turnin 8281 Stepping Up Security | Windcaller Proudhorn @ 1451:51.1,38.3
do 8278 Noggle's Last Hope | Beetix Ficklespragg at Cenarion Hold in Silithus wants you to gather… @ 1451:39.5,68.6
turnin 8278 Noggle's Last Hope | Beetix Ficklespragg @ 1451:51.6,38.6
accept 8282 Noggle's Lost Satchel | Noggle Ficklespragg @ 1451:51.6,38.5
do 8284 The Twilight Mystery | Geologist Larksbane at Cenarion Hold in Silithus wants you to collect… @ 1451:24.0,13.7
turnin 8284 The Twilight Mystery | Geologist Larksbane @ 1451:49.7,37.5
do 8282 Noggle's Lost Satchel | Retrieve Noggle's Satchel from the mountains in the south of Silithus… @ 1451:44.6,91.4
turnin 8282 Noggle's Lost Satchel | Noggle Ficklespragg @ 1451:51.6,38.5
level 55 | Run Blackrock Depths (Searing Gorge) with a group, or kill monsters in this zone, until level 55
accept 8285 The Deserter | Geologist Larksbane @ 1451:49.7,37.5
turnin 8285 The Deserter | Hermit Ortell @ 1451:67.2,69.8
[WARRIOR] note Class quests: Beach Bot (level 55)
[WARRIOR] accept 84135 Beach Bot | Half-Buried Mech @ 1446:59.2,91.5
[WARRIOR] turnin 84135 Beach Bot | Access Hatch @ 1446:59.3,91.5
level 56 | Run Lower Blackrock Spire or Dire Maul with a group, or kill monsters in this zone, until level 56
accept 8279 The Twilight Lexicon | Hermit Ortell @ 1451:67.2,69.8
accept 8719 Bladesing the Elder | Elder Bladesing @ 1451:49.0,37.7
turnin 8719 Bladesing the Elder | Elder Bladesing @ 1451:49.0,37.7
accept 9415 Report to Marshal Bluewall | Rifleman Torrig @ 1451:50.7,34.7
turnin 9415 Report to Marshal Bluewall | Marshal Bluewall @ 1451:33.3,51.1
accept 9419 Scouring the Desert | Marshal Bluewall @ 1451:33.3,51.1
do 9419 Scouring the Desert | Find and deliver Silithyst to the Silithyst Extractor, then speak… @ 1451:33.0,50.8
turnin 9419 Scouring the Desert | Marshal Bluewall @ 1451:33.3,51.1
do 8279 The Twilight Lexicon | Bring the three chapters of the Twilight Lexicon to Hermit Ortell in… @ 1451:40.9,42.2
accept 8654 Primestone the Elder | Elder Primestone @ 1451:21.1,10.5
turnin 8654 Primestone the Elder | Elder Primestone @ 1451:21.1,10.5
turnin 8279 The Twilight Lexicon | Hermit Ortell @ 1451:67.2,69.8
accept 8287 A Terrible Purpose | Hermit Ortell @ 1451:67.2,69.8
turnin 8287 A Terrible Purpose | Commander Mar'alith @ 1451:49.2,34.2
note Travel to The Barrens
accept 8680 Windtotem the Elder | Elder Windtotem @ 1413:62.7,36.7
turnin 8680 Windtotem the Elder | Elder Windtotem @ 1413:62.7,36.7
accept 96339 Legacy Reward: Replica Ironforge Air Rifle | Innkeeper Wiley @ 1413:62.0,39.4
turnin 96339 Legacy Reward: Replica Ironforge Air Rifle | Innkeeper Wiley @ 1413:62.0,39.4
accept 96383 Legacy Reward: Spectral Bear Cub | Innkeeper Wiley @ 1413:62.0,39.4
turnin 96383 Legacy Reward: Spectral Bear Cub | Innkeeper Wiley @ 1413:62.0,39.4
accept 8717 Moonwarden the Elder | Elder Moonwarden @ 1413:51.4,30.7
turnin 8717 Moonwarden the Elder | Elder Moonwarden @ 1413:51.4,30.7
accept 8686 High Mountain the Elder | Elder High Mountain @ 1413:45.1,57.9
turnin 8686 High Mountain the Elder | Elder High Mountain @ 1413:45.1,57.9
note Travel to Winterspring
accept 4861 Enraged Wildkin | Jaron Stoneshaper @ 1452:52.1,30.4
accept 8672 Stonespire the Elder | Elder Stonespire @ 1452:61.5,37.8
turnin 8672 Stonespire the Elder | Elder Stonespire @ 1452:61.5,37.8
accept 6604 Enraged Wildkin | Harlo Wigglesworth @ 1452:61.1,38.4
accept 6606 A Little Luck | Harlo Wigglesworth @ 1452:61.1,38.4
turnin 6606 A Little Luck | Witch Doctor Mau'ari @ 1452:61.9,38.3
accept 8726 Brightspear the Elder | Elder Brightspear @ 1452:55.6,43.6
turnin 8726 Brightspear the Elder | Elder Brightspear @ 1452:55.6,43.6
turnin 6604 Enraged Wildkin | Jaron Stoneshaper @ 1452:52.1,30.4
turnin 4861 Enraged Wildkin | Damaged Crate @ 1452:59.0,59.8
accept 4863 Enraged Wildkin | Damaged Crate @ 1452:59.0,59.8
turnin 4863 Enraged Wildkin | Jaron's Wagon @ 1452:61.4,60.7
accept 4864 Enraged Wildkin | Jaron's Wagon @ 1452:61.4,60.7
do 4864 Enraged Wildkin | Pick up Jaron's Supplies from the snow, then find the wildkin that… @ 1452:65.2,23.6
turnin 4864 Enraged Wildkin | Jaron Stoneshaper @ 1452:52.1,30.4
note Travel to Mount Hyjal
accept 92017 Cleansing Winds | Marn Euhorn @ 2482:68.4,46.6
accept 99670 Return to Jereman | Tiala Whitemane @ 2482:68.8,50.4
accept 93422 Blackthorne Blackout | Rhylin Stonethorn @ 2482:70.6,51.2
turnin 93422 Blackthorne Blackout | Rhylin Stonethorn @ 2482:70.6,51.2
turnin 99670 Return to Jereman | Jereman @ 2482:41.4,45.0
do 92017 Cleansing Winds | Collect 5 Grand Hippogryph Feathers and 3 Oily Chimaera Hair for Marn. @ 2482:78.4,37.2
turnin 92017 Cleansing Winds | Marn Euhorn @ 2482:68.6,46.6
accept 92016 Rootwork | Marn Euhorn @ 2482:68.6,46.6
turnin 92016 Rootwork | Marn Euhorn @ 2482:68.6,46.6
note Take the boat from Theramore to Menethil Harbor, or from Auberdine to Stormwind Harbor, then head for Ironforge
accept 3448 Passing the Burden | Historian Karnik @ 1455:77.5,11.8
turnin 3448 Passing the Burden | Tymor @ 1455:31.0,4.8
accept 3450 An Easy Pickup | Tymor @ 1455:31.0,4.8
accept 8866 Bronzebeard the Elder | Elder Bronzebeard @ 1455:29.2,17.1
turnin 8866 Bronzebeard the Elder | Elder Bronzebeard @ 1455:29.2,17.1
accept 7062 The Reason for the Season | Goli Krumn @ 1455:30.3,59.4
accept 7261 The Sovereign Imperative | Lieutenant Rotimer @ 1455:32.2,63.3
accept 79482 Stolen Winter Veil Treats | Wulmort Jinglepocket @ 1455:33.4,65.4
accept 79492 Metzen the Reindeer | Wulmort Jinglepocket @ 1455:33.4,65.4
turnin 79492 Metzen the Reindeer | Wulmort Jinglepocket @ 1455:33.4,65.4
accept 8898 Dearest Colara, | Tormek Stoneriver @ 1455:32.6,66.2
accept 7042 Stolen Winter Veil Treats | Wulmort Jinglepocket @ 1455:33.7,67.2
turnin 3450 An Easy Pickup | Xiggs Fuselighter @ 1455:70.9,94.6
accept 3451 Signal for Pickup | Xiggs Fuselighter @ 1455:70.9,94.6
turnin 3451 Signal for Pickup | Xiggs Fuselighter @ 1455:70.9,94.6
accept 3483 Signal for Pickup | Xiggs Fuselighter @ 1455:70.9,94.6
turnin 3483 Signal for Pickup | Xiggs Fuselighter @ 1455:70.9,94.6
accept 8795 The Alliance Needs Your Help! | Master Sergeant Fizzlebolt @ 1455:27.5,73.3
turnin 8795 The Alliance Needs Your Help! | Field Marshal Snowfall @ 1455:61.0,73.8
turnin 7062 The Reason for the Season | Historian Karnik @ 1455:77.5,11.8
accept 7063 The Feast of Winter Veil | Historian Karnik @ 1455:77.5,11.8
turnin 7063 The Feast of Winter Veil | King Magni Bronzebeard @ 1455:39.1,56.2
note Travel to Eastern Plaguelands
accept 5281 The Restless Souls | Caretaker Alen @ 1423:69.9,53.7
accept 8650 Snowcrown the Elder | Elder Snowcrown @ 1423:71.7,50.7
turnin 8650 Snowcrown the Elder | Elder Snowcrown @ 1423:71.7,50.7
accept 9664 Establishing New Outposts | Emmisary Whitebeard @ 1423:71.5,49.7
do 9664 Establishing New Outposts | Capture Crown Guard Tower, Eastwall Tower, Northpass Tower and… @ 1423:59.0,39.4
turnin 9664 Establishing New Outposts | Emmisary Whitebeard @ 1423:71.5,49.7
accept 84398 A Study of the Light | Jennea Cannon @ 1423:71.9,48.3
do 84398 A Study of the Light | Finish the objectives @ 1423:71.9,48.3
turnin 5281 The Restless Souls | Egan @ 1423:11.4,26.6
accept 84401 Scourge: Undead Menace or Misunderstood? | Jennea Cannon @ 1423:26.4,15.1
do 84401 Scourge: Undead Menace or Misunderstood? | Finish the objectives @ 1423:26.4,15.1
note Travel to Stormwind City
turnin 8898 Dearest Colara, | Colara Dean @ 1453:61.7,75.5
accept 8796 The Alliance Needs Your Help! | Master Sergeant Maclure @ 1453:61.5,70.6
turnin 84398 A Study of the Light | Jennea Cannon @ 1453:49.6,85.8
turnin 84401 Scourge: Undead Menace or Misunderstood? | Jennea Cannon @ 1453:49.6,85.8
accept 84394 Greater Friend of the Library | Jennea Cannon @ 1453:49.6,85.8
turnin 84394 Greater Friend of the Library | Jennea Cannon @ 1453:49.6,85.8
accept 8646 Hammershout the Elder | Elder Hammershout @ 1453:36.3,66.1
turnin 8646 Hammershout the Elder | Elder Hammershout @ 1453:36.3,66.1
accept 6182 The First and the Last | Highlord Bolvar Fordragon @ 1453:80.2,38.4
turnin 6182 The First and the Last | Master Mathias Shaw @ 1453:78.3,70.7
accept 6183 Honor the Dead | Master Mathias Shaw @ 1453:78.3,70.7
turnin 6183 Honor the Dead | Master Mathias Shaw @ 1453:78.3,70.7
accept 6184 Flint Shadowmore | Master Mathias Shaw @ 1453:78.3,70.7
[MAGE] note Class quests: Research Access (level 1)
[MAGE] accept 97286 Research Access | Owen Thadd @ 1453:48.9,86.5
[MAGE] turnin 97286 Research Access | Owen Thadd @ 1453:48.9,86.5
note Travel to Western Plaguelands
turnin 6184 Flint Shadowmore | Flint Shadowmore @ 1422:43.6,84.5
accept 5533 Scholomance | Commander Ashlam Valorfist @ 1422:42.7,84.0
turnin 5533 Scholomance | Alchemist Arbington @ 1422:42.7,83.8
accept 8714 Moonstrike the Elder | Elder Moonstrike @ 1422:69.2,73.5
turnin 8714 Moonstrike the Elder | Elder Moonstrike @ 1422:69.2,73.5
accept 84402 Necromancy 101 | Jennea Cannon @ 1422:69.4,72.8
do 84402 Necromancy 101 | Finish the objectives @ 1422:69.4,72.8
accept 8722 Meadowrun the Elder | Elder Meadowrun @ 1422:66.0,47.8
turnin 8722 Meadowrun the Elder | Elder Meadowrun @ 1422:66.0,47.8
accept 6023 Unfinished Business | Kirsta Deepshadow @ 1422:51.9,28.1
do 6023 Unfinished Business | Kill Huntsman Radley and Cavalier Durgen before returning to Kirsta… @ 1422:57.8,36.1
turnin 6023 Unfinished Business | Kirsta Deepshadow @ 1422:51.9,28.1
accept 84395 Undead Potatoes | Jennea Cannon @ 1422:38.2,54.6
do 84395 Undead Potatoes | Finish the objectives @ 1422:38.2,54.6
note Travel to Alterac Mountains
turnin 7261 The Sovereign Imperative | Lieutenant Haggerdin @ 1416:39.5,81.2
turnin 79482 Stolen Winter Veil Treats | Strange Snowman @ 1416:35.6,72.6
turnin 7042 Stolen Winter Veil Treats | The Abominable Greench @ 1416:35.4,72.5
[ROGUE] accept 80453 Best Laid Plans | Fahrad @ 1416:84.5,80.3
[ROGUE] accept 80526 Fool Me Twice | Fahrad @ 1416:84.5,80.3
[ROGUE] turnin 80526 Fool Me Twice | Fahrad @ 1416:84.5,80.3
[ROGUE] turnin 80453 Best Laid Plans | Zan Shivsproket @ 1416:86.0,80.0
note Travel to Burning Steppes
learnflight 71 Learn the flight point: Morgan's Vigil, Burning Steppes @ 1428:84.4,68.3
accept 3823 Extinguish the Firegut | Oralius @ 1428:84.6,68.7
accept 8636 Rumblerock the Elder | Elder Rumblerock @ 1428:83.1,47.4
turnin 8636 Rumblerock the Elder | Elder Rumblerock @ 1428:83.1,47.4
do 3823 Extinguish the Firegut | Slay 15 Firegut Ogre-Mages, 7 Firegut Ogres, and 7 Firegut Ogre… @ 1428:80.0,44.6
turnin 3823 Extinguish the Firegut | Oralius @ 1428:84.6,68.7
accept 3824 Gor'tesh the Brute Lord | Oralius @ 1428:84.6,68.7
accept 8683 Dawnstrider the Elder | Elder Dawnstrider @ 1428:64.5,23.9
turnin 8683 Dawnstrider the Elder | Elder Dawnstrider @ 1428:64.5,23.9
accept 84396 Magma or Lava? | Jennea Cannon @ 1428:26.4,24.4
do 84396 Magma or Lava? | Finish the objectives @ 1428:26.4,24.4
do 3824 Gor'tesh the Brute Lord | Find Gor'tesh, somewhere to the west of Dreadmaul Rock. Kill Gor'tesh… @ 1428:39.3,55.3
turnin 3824 Gor'tesh the Brute Lord | Oralius @ 1428:84.6,68.7
accept 3825 Ogre Head On A Stick = Party | Oralius @ 1428:84.6,68.7
do 3825 Ogre Head On A Stick = Party | Take Gor'tesh's Lopped Off Head and place it at the top of Dreadmaul… @ 1428:81.0,46.8
turnin 3825 Ogre Head On A Stick = Party | Oralius @ 1428:84.6,68.7
note Travel to Stormwind City
turnin 84402 Necromancy 101 | Jennea Cannon @ 1453:49.6,85.8
turnin 84395 Undead Potatoes | Jennea Cannon @ 1453:49.6,85.8
turnin 84396 Magma or Lava? | Jennea Cannon @ 1453:49.6,85.8
note Travel to Blasted Lands
accept 8647 Bellowrage the Elder | Elder Bellowrage @ 1419:57.9,54.9
turnin 8647 Bellowrage the Elder | Elder Bellowrage @ 1419:57.9,54.9
note Travel to Eastern Plaguelands
accept 6024 Hameya's Plea | Torn Scroll @ 1423:22.9,73.0
accept 8688 Windrun the Elder | Elder Windrun @ 1423:34.1,64.1
turnin 8688 Windrun the Elder | Elder Windrun @ 1423:34.1,64.1
do 6024 Hameya's Plea | Kill Infiltrator Hameya. Use his key on the Mound of Dirt behind the… @ 1423:62.0,11.1
turnin 6024 Hameya's Plea | Mound of Dirt @ 1423:23.6,73.8
note Travel to Searing Gorge
accept 7722 What the Flux? | Master Smith Burninate @ 1427:38.8,28.5
do 7722 What the Flux? | Somewhere in the Slag Pit of the Cauldron you will find the Secret… @ 1427:40.5,35.7
turnin 7722 What the Flux? | Master Smith Burninate @ 1427:38.8,28.5
note Travel to Stranglethorn Vale
level 58 | Run Lower Blackrock Spire or Dire Maul with a group, or kill monsters in this zone, until level 58
note Travel to Ironforge
turnin 8796 The Alliance Needs Your Help! | Field Marshal Snowfall @ 1455:61.0,73.8
[NIGHTELF,DRUID] accept 84147 An Earnest Proposition | Deliana @ 1455:43.2,52.6
[NIGHTELF,DRUID] turnin 84147 An Earnest Proposition | Deliana @ 1455:43.2,52.6
accept 84148 An Earnest Proposition | Deliana @ 1455:43.2,52.6
turnin 84148 An Earnest Proposition | Deliana @ 1455:43.2,52.6
accept 84149 An Earnest Proposition | Deliana @ 1455:43.2,52.6
turnin 84149 An Earnest Proposition | Deliana @ 1455:43.2,52.6
[PALADIN] accept 84150 An Earnest Proposition | Deliana @ 1455:43.2,52.6
[PALADIN] turnin 84150 An Earnest Proposition | Deliana @ 1455:43.2,52.6
accept 84151 An Earnest Proposition | Deliana @ 1455:43.2,52.6
turnin 84151 An Earnest Proposition | Deliana @ 1455:43.2,52.6
accept 84152 An Earnest Proposition | Deliana @ 1455:43.2,52.6
turnin 84152 An Earnest Proposition | Deliana @ 1455:43.2,52.6
accept 84153 An Earnest Proposition | Deliana @ 1455:43.2,52.6
turnin 84153 An Earnest Proposition | Deliana @ 1455:43.2,52.6
accept 84154 An Earnest Proposition | Deliana @ 1455:43.2,52.6
turnin 84154 An Earnest Proposition | Deliana @ 1455:43.2,52.6
[WARRIOR] note Class quests: Poacher's Den (level 58)
[WARRIOR] accept 84211 Poacher's Den | Red Bag @ 1428:53.0,24.4
[WARRIOR] do 84211 Poacher's Den | Recover the rest of the materials and return to Nami in Everlook. @ 1428:50.8,30.2
[WARRIOR] turnin 84211 Poacher's Den | Nami @ 1452:61.2,37.0
[DRUID] note Class quests: An Earnest Proposition (level 58)
[DRUID] accept 8905 An Earnest Proposition | Deliana @ 1455:43.5,52.6
[DRUID] do 8905 An Earnest Proposition | Acquire 15 Winterspring Blood Samples and 20 gold and bring them… @ 1452:56.1,19.4
[DRUID] turnin 8905 An Earnest Proposition | Deliana @ 1455:43.5,52.6
[HUNTER] note Class quests: An Earnest Proposition (level 58)
[HUNTER] accept 8906 An Earnest Proposition | Deliana @ 1455:43.5,52.6
[HUNTER] do 8906 An Earnest Proposition | Acquire 15 Winterspring Blood Samples and 20 gold and bring them… @ 1452:56.1,19.4
[HUNTER] turnin 8906 An Earnest Proposition | Deliana @ 1455:43.5,52.6
[MAGE] note Class quests: An Earnest Proposition (level 58)
[MAGE] accept 8907 An Earnest Proposition | Deliana @ 1455:43.5,52.6
[MAGE] do 8907 An Earnest Proposition | Acquire 15 Winterspring Blood Samples and 20 gold and bring them… @ 1452:56.1,19.4
[MAGE] turnin 8907 An Earnest Proposition | Deliana @ 1455:43.5,52.6
[PALADIN] note Class quests: An Earnest Proposition (level 58)
[PALADIN] accept 8908 An Earnest Proposition | Deliana @ 1455:43.5,52.6
[PALADIN] do 8908 An Earnest Proposition | Acquire 15 Winterspring Blood Samples and 20 gold and bring them… @ 1452:56.1,19.4
[PALADIN] turnin 8908 An Earnest Proposition | Deliana @ 1455:43.5,52.6
[PRIEST] note Class quests: An Earnest Proposition (level 58)
[PRIEST] accept 8909 An Earnest Proposition | Deliana @ 1455:43.5,52.6
[PRIEST] do 8909 An Earnest Proposition | Acquire 15 Winterspring Blood Samples and 20 gold and bring them… @ 1452:56.1,19.4
[PRIEST] turnin 8909 An Earnest Proposition | Deliana @ 1455:43.5,52.6
[ROGUE] note Class quests: An Earnest Proposition (level 58)
[ROGUE] accept 8910 An Earnest Proposition | Deliana @ 1455:43.5,52.6
[ROGUE] do 8910 An Earnest Proposition | Acquire 15 Winterspring Blood Samples and 20 gold and bring them… @ 1452:56.1,19.4
[ROGUE] turnin 8910 An Earnest Proposition | Deliana @ 1455:43.5,52.6
[WARLOCK] note Class quests: An Earnest Proposition (level 58)
[WARLOCK] accept 8911 An Earnest Proposition | Deliana @ 1455:43.5,52.6
[WARLOCK] do 8911 An Earnest Proposition | Acquire 15 Winterspring Blood Samples and 20 gold and bring them… @ 1452:56.1,19.4
[WARLOCK] turnin 8911 An Earnest Proposition | Deliana @ 1455:43.5,52.6
[WARRIOR] note Class quests: An Earnest Proposition (level 58)
[WARRIOR] accept 8912 An Earnest Proposition | Deliana @ 1455:43.5,52.6
[WARRIOR] do 8912 An Earnest Proposition | Acquire 15 Winterspring Blood Samples and 20 gold and bring them… @ 1452:56.1,19.4
[WARRIOR] turnin 8912 An Earnest Proposition | Deliana @ 1455:43.5,52.6
note Travel to Stranglethorn Vale
accept 8674 Winterhoof the Elder | Elder Winterhoof @ 1434:26.5,76.5
turnin 8674 Winterhoof the Elder | Elder Winterhoof @ 1434:26.5,76.5
accept 83934 Show Me the Money! | Pix Xizzix @ 1434:28.4,75.8
turnin 83934 Show Me the Money! | Pix Xizzix @ 1434:28.4,75.8
accept 8716 Starglade the Elder | Elder Starglade @ 1434:53.1,18.4
turnin 8716 Starglade the Elder | Elder Starglade @ 1434:53.1,18.4
level 60 | Run Scholomance or Stratholme with a group, or kill monsters in this zone, until level 60
]==] },
}

for _, g in ipairs(GUIDES) do
    local name, text = g.name, g.text
    local guide = { name = name, builtin = true, faction = "Alliance" }   -- (13.5.14: listed for the Alliance only)
    setmetatable(guide, { __index = function(t, k)
        if k ~= "steps" then return nil end
        local parsed = ns.GuideParse(text, name)
        rawset(t, "steps", parsed.steps)
        return parsed.steps
    end })
    ns.builtinGuides[name] = guide
end
