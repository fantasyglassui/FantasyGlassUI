## 14.6.0

The biggest update since 14.0: everything since 14.0.3, in one release.

### Highlights

- **Plan your route around your character:** professions, rested experience, danger, reputation goals and your pace in each zone.
- **Know where your gold goes:** a ledger, a crafting queue that finds the cheapest materials, undercut warnings and a posting helper at the auction house.
- **Goals and collections:** a collector's planner, a gear plan, pet care for hunters and warlocks, and records like most gold in an hour.
- **Better fights:** a ready check summary, a pull check, wipe review, and colour-blind debuff letters.
- **Easier to read and use:** larger text up to 175%, settings read aloud, a Minimal look, and windows that snap together.
- **Safer in boss fights:** errors explained in plain words, and a feature that misbehaves switches itself off instead of spamming you.
- **Your settings come with you:** old themes, accents and auction prices carry over when you update.

### Guide and route planner

- **Professions on the route:** trainers, recipes and gathering fit into your plan where they're on the way.
- **Rested experience planner:** how much rested experience you have, when it will be full, and which character to play today.
- **Danger on the route:** dangerous areas and elites are marked, with a choice to plan a safer way.
- **Pace per zone:** after a few runs, the planner times quests at your own speed in each zone.
- **Reputation goals:** `/fgui repgoal <faction> honored` adds a goal, shows how much is left, and lists the quests and turn-ins that get you there.
- **Quest chains:** the next steps of a chain are shown as one line.
- **Guides anyone can write:** make a guide step by step, share it, and report a problem with any step.
- **Ask the way:** `/fgui ask where is the nearest innkeeper` (or flight master, trainer, repairs, mailbox) lists the three nearest and points the arrow at the first.
- **Quieter in fights:** the guide panel shrinks to the step you're on, and spoken directions can be muted per zone.

### Gold, auction house, bags and mail

Nothing is ever bought, sold or posted for you: the add-on shows the way and you click.

- **Where your gold went:** a ledger of what you earned and spent each day, by kind.
- **Crafting queue** (`/fgui craftqueue`): the crafts you want, the materials still to buy after counting bags, bank and alts, and the cheapest source for each.
- **Gold an hour by activity** (`/fgui farm activities`), a **weekly gold goal** gem under the minimap (`/fgui goldweek`), **worth selling on alts** (`/fgui altsell`), **disenchant or sell** (`/fgui disenchant`) and **node values by zone** (`/fgui nodevalues`).
- **Repair forecast** (`/fgui repair`): one line when you join a group, if a run would leave your gear under 50%.
- **Nearest merchant:** vendor flips and shopping lists point to the nearest merchant you've seen selling the item.
- **Posting helper:** a usual price for what you're selling, with Fill in price, which checks the live price first. **Undercut by:** a panel beside the Auctions tab shows which of your auctions have been undercut.
- **Bags and bank:** sort by worth, quest and reagent sections, a new-item glow, bag fill bars, bind marks, junk review, profession bags, a bank tab ring, recent searches, every character's storage in one list, and Shift to compare.
- **Mail and vendors:** mail preview, a mailbox summary (shown only when there's mail), and vendor search.

### Goals, collections and records

- **Collector's planner** (`/fgui collect`), **gear plan** (`/fgui gearplan`) and **pet care** (`/fgui petcare`).
- **More goal kinds** (pets, toys, profession skill), **goal templates**, **target dates** with "days left", and **sharing goals** as a code.
- **Reagent watch:** says once when class reagents run low, and when a merchant sells one.
- **Open lockouts** (`/fgui lockouts open`) and the **closest character** to a level or profession goal.
- **Records:** most gold made in an hour and your longest streak of days played, in `/fgui stats`.

### Fights, groups and raids

- **Ready check summary**, **pull check**, **pull and break bars** (`/fgui timer break 5`) and **wipe review** (`/fgui wipe`).
- **Death recap:** `/fgui death` leads with the last five hits and who dealt them.
- **Colour-blind debuff letters** (M, C, P, D) on raid cells.
- **Compact threat for tanks**, a **healer raid layout**, and group cooldowns **ordered by time left** (each off as it comes).
- **Cast bars:** casts you can't interrupt are washed grey, and the words stay white and readable on a pale bar.
- **Execute line by class** (`/fgui execute 30` sets your own), greyed out-of-range frames, and run timelines in `/fgui runs`.

### Look, accessibility and windows

- **Larger text** at 125%, 150% or 175%, **settings said aloud**, a choice of **reading voice**, **Calm screen**, a **light preset** for older computers, **bigger hit areas** and **Hold to confirm**. `/fgui access check` suggests settings that may help.
- A fourth look, **Minimal**; **automatic Starcut detail**; a minimap sun and moon switch; readable chat bubble gems on light themes; a compact quest tracker and quests grouped by zone.
- Windows **snap to each other** (hold Shift to place freely) and remember their places **per screen size**.
- **Right-click a setting** to keep its explanation open, search shows each setting's value, and **What changed?** lists every setting you've changed.

### Safety, privacy and reliability

- **Errors in plain words**, and `/fgui errors` lists this session's errors.
- A feature that keeps failing **stops itself** after three errors; `/fgui revive <feature>` turns it back on.
- **Boss fights:** the game's hidden values are read safely in about 30 more places, and chat highlights pause during a boss fight.
- **Safe mode** (`/fgui safe`) starts only the core next time. The add-on never reloads the game on its own; you type `/reload`.
- `/fgui taint`, named blocked actions and `/fgui support status` for problem reports.
- **Streamer mode** also stops whispers being read aloud, even mid-sentence.
- **Typing dots in chat bubbles** (off as it comes): only a hidden add-on message is sent, never your words.

### Fixes and saved-data upgrades

- A retired theme and its custom accent carry over; old auction prices move to your current auction house, with damaged rows kept aside rather than deleted; the data tidy-up rechecks before it deletes.
- Fixed: the green shield behind the level when the level badge is off; a Lua error when opening the auction house; old gold ledger entries reported as saved but dropped; wrong numbers from future activity times, malformed lockouts, bad reputation numbers and a negative rested pool; a herb bag's icon; "1 items" and similar; two translations with an arrow the game's font can't draw; secondary professions lost when a primary slot is empty.

