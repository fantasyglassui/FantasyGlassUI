## 13.5.15

- Guides: every built-in guide learns each flight point of your faction the first time it works that flight
  master's zone (39 for each faction), as `learnflight <node> Learn the flight point: <name> @ map:x,y` (ticked when
  the game says you know it). The nodes come from the game's flight tables (site-src/tools/mapdata/FlightData.lua),
  each placed on the zone its name gives ("Crossroads, The Barrens"), so one near a zone's edge lands in the right one.
- Guides: the planner window's switches hold for written guides: Dungeon runs in my route (the [DUNGEON<id>] steps),
  Plan class quests (steps marked for a class) and Learn new flight points on the way (learnflight steps); off, those
  steps are passed by. The separate "Dungeon quests in guides" switch of 13.5.12 is gone (Dungeon runs in my route
  does it).
- Guides: each 1-14 guide ends with a note naming the 14-60 guide to follow.
