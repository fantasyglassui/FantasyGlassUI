## 13.5.11

- Nameplates: our bar follows the game's bar color however the game sets it (through the bar's texture too),
  on every plate check as well as when told. A hostile mob's plate showed gray while the game's bar was red.
- Nameplates: a threat or class color we put on the game's bar is taken off again when it no longer applies
  (the fight ends, the plate gets another unit, the color-blind setting changes): the color the game noted last
  (`bar.r`, `.g`, `.b`, read only) is put back, or the unit's reaction color. Before, the game never set its color
  again, so a plate could stay in an old threat color (gray with "No color", green for a tank).
