# 16.0 batch D: bars, icons, chat, tooltips, bags, layout, game windows

New files: `FantasyGlassUI/Bars16.lua`, `Screen16.lua`, `Chat16.lua`, `Tips16.lua`, `Layout16.lua`,
`FantasyGlassUI_Locales/Locales16_D.lua` (82 texts in all 8 languages), tests `tests/dev156/D_16_*.lua` (4 files).
Small hooks in existing files: ActionBars.lua (fade tick, key short forms), MoveMode.lua (grid size, guides),
ChatMore.lua (whisper tabs), Helpers.lua (quiet errors pass through the short forms), AccessMore145.lua (32 px hit
areas), Tracker.lua (progress bars). HealthNeeds.lua regenerated.

## Switch keys added (all off by default; sliders/cycles default to the old behaviour)
Switches: `barCdStyle16`, `barIdleFade16`, `durabilityLow16`, `errorsShort16`, `errorsMove16`, `readingRulerGame16`,
`hitAreas32`, `chatTabCounts16`, `whisperDetails16`, `tipCompact16`, `tipStatDiff16`, `moveGuides16`, `edgeDock16`,
`trackerBars16`.
Rows: `barCdSize16` (15), `barCdMin16` (0), `barIdleAlpha16` (40), `chatStamps16` ("game"), `tipPlace16` ("game"),
`tipCorner16` ("BOTTOMRIGHT"), `moveGrid16` (8).
Command: `/fgui barpages` (registered via ns.api.RegisterCommand, so COMMANDS.md's registry table is unchanged).

## Per idea
1. Action bars
   - Cooldown numbers in the design's font: **Already existed** (ActionBars.lua CountdownFont). Outline, size slider and minimum time: **Done** (`barCdStyle16`, uses Cooldown:SetMinimumCountdownDuration, buttons only touched out of combat).
   - Keybind short forms + hide option: **Already existed** (Abbrev gives S1/C1/A1/M4/WU/WD; `barHotkeys`). Added Spacebar/Page Up/Down/Backspace/Insert/Delete/Home short forms (harmless restyle).
   - Macro names off by default with a switch: **Already existed** (`barMacroNames`).
   - Out-of-range / out-of-power tints, colour-vision safe: **Already existed** (`barButtonStates`, ns.ButtonTint uses ns:Signal).
   - Fade out of combat to a chosen strength: **Done** (`barIdleFade16` + `barIdleAlpha16`, alpha only, back on hover/drag/combat/move mode).
   - Stance, pet and totem bars in the button shape with their own size: **Already existed** (skinned via SkinButton; per-bar size on the Bars tab; totems sized in move mode).
   - Bar paging preview: **Done** (`/fgui barpages`; form pages for warriors, druids, rogues, priests named by spell).
2. Icons and status
   - One icon border per design for buttons and bag slots: **Already existed** (ThemeCharacter.lua IconEdge, LookSech155 bag edges); loot via Polish.lua.
   - Buffs as Signature diamonds with outlined durations and a thin timer ring: **Partly** (starcutAuras already cuts them and plates the time; no timer ring added).
   - Micro menu and bag bar in one hover panel: **Partly existed** (microMode HIDE gives a "Menu" button listing the windows, HOVER shows them on hover). Not folded further.
   - Status strip: **Already existed** (InfoBar.lua: clock, FPS, latency, durability, bag space, each a switch).
   - Durability figure under 30%: **Done** (`durabilityLow16`, Starcut diamond + ring, movable).
3. Chat
   - Tabs with dividers and unread counts: **Done** (`chatTabCounts16`; counts lines only, never reads them).
   - Whispers as conversations: **Already existed** (ChatMore.lua whisper window, tab per person, unread). Class mark and last time: **Done** (`whisperDetails16`).
   - Bubble shapes by group: **Already existed** in part (bubbleShapes by family; rim, tail and glow already in the channel's colour: party/raid/say). Skipped a separate shape per group.
   - Timestamps off/short/full in a faint colour: **Done** (`chatStamps16` writes the showTimestamps CVar with a faint colour code; "game" leaves it alone).
4. Tooltips
   - Placement modes + compact mode: **Done** (`tipPlace16`, `tipCorner16`, `tipCompact16`; placement skipped in combat like tooltipCursor).
   - Side-by-side compare with stat changes: **Done** as stat-change lines (`tipStatDiff16`, C_Item.GetItemStats vs the worn slot, colour-vision-safe good/bad). The game's own Shift compare is unchanged.
5. Bags and tracker
   - Sections as columns with dividers: **Skipped** (would rewrite BagWindow.lua's layout; sections with headings already exist).
   - New items marked by a glint: **Already existed** (BagWindow new-item glow).
   - Tracker progress bars in the bar shape: **Done** (`trackerBars16`, ns:NewStatusBar + StarcutStyleBar). One-line collapsed mode: **Already existed** (`trackerCompact`).
6. Layout
   - Alignment guides in move mode: **Done** (`moveGuides16`).
   - Snap grid with chosen size, only while moving: **Done** (`moveGrid16`; grid already showed only in move mode).
   - Edge docking, outside combat only: **Done** (`edgeDock16`; skips protected frames, releases on combat and move mode).
   - Layout packs as one line, no theme: **Already existed** (Profiles.lua ExportLayout/ImportLayout, /fgui layout).
7. Game windows: **Already existed** for all listed (Windows.lua skins Character, Spellbook, Talents, Merchant, Trade, Mail, Loot, World map, Game menu; Character.lua item level per slot; LootRoll.lua quality rims; MapCoords.lua). Compact character stats: **Skipped**.
8. Error messages moved, restyled, shortened: **Done** (`errorsMove16`, `errorsShort16`; font restyle already in GameWindows "errors"; works with quietErrors without a second listener).
9. Accessibility
   - Larger click areas >= 32 px: **Done** (`hitAreas32` on top of the existing bigHitAreas, which stays at 28 so its tests hold).
   - Reading ruler over quest log and books: **Done** (`readingRulerGame16`: QuestMapFrame.DetailsFrame, QuestLogPopupDetailFrame, QuestFrame, ItemTextFrame, GossipFrame).
   - Calm mode: **Already existed** (AccessMore145 CalmScreen / ns.CALM_SCREEN, motionPreset).
   - Accessibility profile share: **Already existed** (/fgui access copy / paste).

## Needs in-game checking
- Cooldown:SetMinimumCountdownDuration on the game's action buttons (present in the API dump; guarded).
- Chat timestamps with a colour code in the showTimestamps CVar (the game's settings menu may show it as custom).
- Chat tab badge position on docked tabs, and the tab fade carrying the badge.
- Druid form page order (cat, prowl, bear, moonkin) on WoW: Forever's bonus bars.
- Edge docking with panels that other code re-anchors; tooltip corner offsets.
- Reading ruler frame names for the quest log on this client.
No new art: only existing Media (starcut diamond/ring, FLAT) is reused.
