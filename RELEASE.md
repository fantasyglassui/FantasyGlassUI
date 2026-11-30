## 13.5.23

- Chat bubbles: the words are the theme's light text (ns:Role("text")), not the channel color: a red yell on a dark pane
  was hard to read. The channel is in the bubble instead: its rim, the tail's edge, the tab's rim, the accent bar
  (Glass), the inner glow (Celestial), the corner brackets (Fantasy) and a soft halo round the pane take the game's
  chat color for that kind (ChatTypeInfo: yell, party, raid, an NPC's yell). A plain say keeps the theme's own colors.
- The name tab carries the speaker's class mark (the game's class circles); an NPC's name and mark are gold.
- Starcut: a small cut gem on each corner and a glint on the name tab. Fantasy: a seal where the tail joins.
- A new line pops in (a short fade and grow from the tail); a yell gives the bubble a small shake. Chat bubbles pop
  in (bubbleMotion, the Chat settings) turns it off.
- Letters no font of the game's can draw are taken out of the bubble (emoji, their joiners and selectors, the symbol
  and dingbat blocks), so no empty boxes show.
