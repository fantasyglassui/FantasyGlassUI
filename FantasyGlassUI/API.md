# Fantasy Glass UI: a guide for plugin authors

Fantasy Glass UI offers other add-ons a small, stable API through the global table `FantasyGlassUI_API`. This guide
covers all of it as it stands in 14.0: what each call does, what it returns, and the rules it keeps for you.

- [Getting started](#getting-started)
- [The rules every plugin shares](#the-rules-every-plugin-shares)
- [Info bar](#info-bar) · [Themes](#themes) · [Commands](#commands) · [Tools tab and the guide](#tools-tab-and-the-guide) · [Panels](#panels)
- [Looking like Fantasy Glass UI](#looking-like-fantasy-glass-ui) · [Starcut for your frames](#starcut-for-your-frames-140)
- [Messages](#messages) · [Questions](#questions)
- [Plugins: events, timers and commands of your own](#plugins-events-timers-and-commands-of-your-own-140)
- [The command list](#the-command-list-140)
- [Read-only data and the developer tools](#read-only-data-and-the-developer-tools-140)
- [What changed in 14.0](#what-changed-in-140)

## Getting started

Add `## OptionalDeps: FantasyGlassUI` to your TOC so your add-on loads after this one, then:

```lua
local FG = FantasyGlassUI_API
if FG and FG.version >= 1 then
    -- your code
end
```

`FG.version` is the API version (still 1 in 14.0). Within one API version nothing in this guide changes or goes
away. 14.0 only added to it, so for anything marked (14.0) check for the call itself rather than the version:

```lua
if FG and FG.StarcutSkinWindow then FG.StarcutSkinWindow(MyAddonFrame) end
if FG and FG.Extensions then --[[ the plugin calls ]] end
```

`FG.addonVersion` is Fantasy Glass UI's own version ("14.0.3"). Anything in Fantasy Glass UI that this guide does not
describe may change in any release, so use only what is here.

## The rules every plugin shares

- **Nothing here is a sandbox.** Your add-on runs as ordinary Lua with the same rights as any add-on. The limits
  below keep one plugin from flooding the others; they are not security.
- **Fights.** WoW Forever locks protected frames in a fight. Calls that change frames refuse a protected or forbidden
  frame (they return `false`) and either wait for the fight to end (Starcut) or refuse while it lasts (panels,
  plugin commands). Your own code must keep the same rule.
- **Hidden values.** In an encounter the game hides some values from add-ons (bar colors, sizes, names, chat
  senders). Event arguments handed to a plugin have those removed (they arrive as `nil`), and only strings, numbers
  and booleans are passed on. Never compare or do sums on a value you read from a game frame without checking it.
- **The game's own actions.** Nothing in this API buys, learns, trains, sends mail or chat, or takes any action only
  Blizzard's interface may take, and nothing gives your add-on the right to. Leave those to the player and the
  game's windows.
- **Errors.** A call given the wrong kind of argument raises an error that starts with `FantasyGlassUI_API:`. A
  plugin callback that fails three times in a row is paused (see [Plugins](#plugins-events-timers-and-commands-of-your-own-140)).

## Info bar

`FG.RegisterInfoPiece(key, label, textFunction, options)`

Adds a piece of text to the info bar at the top of the screen. `textFunction()` is called about once a second and
returns a string (it may hold color codes), or `nil` to show nothing. The piece appears in the bar's right-click
list under `label`, where players switch it on and off. Pass `{ defaultOff = true }` as `options` to start it
switched off. Registering the same `key` again replaces its function and label. Returns the piece's key.

```lua
FG.RegisterInfoPiece("myaddon:honor", "Honor", function()
    return "|cffffffff" .. (MyAddon.honor or 0) .. "|r honor"
end)
```

## Themes

`FG.RegisterTheme(key, name, definition)`

Adds a theme to the theme picker, listed with the others of its family. `definition` is
`{ style = "GLASS", "FANTASY" or "CELESTIAL", panel = { r, g, b }, rim = { r, g, b }, accent = { r, g, b } }` with
colors from 0 to 1 (a color left out takes a default). A pale panel gets dark lettering, as the add-on's light themes
do. Returns the theme's id (`"P:" .. key`). Registering the same key again replaces it.

## Commands

`FG.RegisterCommand(word, function(rest) end, helpLine)`

`/fgui <word> ...` runs your function with the rest of the line. `word` is letters and numbers; `helpLine` is shown
by `/fgui help` and in the command list. A word that is taken, by the add-on or another plugin, raises an error,
and since 14.0 so does one of the add-on's own command families (`theme`, `starcut`, `tools` and the rest): pick a
word that is clearly yours. Returns the word.

New plugins should rather use a command under their own name, which can never collide:
`/fgui plugin <your-id> <command>` (see [Plugins](#plugins-events-timers-and-commands-of-your-own-140)).

## Tools tab and the guide

- `FG.RegisterToolWindow(label, function() end, meta)`: a button on the Tools tab (and in the Tools search and the
  quick menu's All tools) that opens your window. Returns the command word it was given (`plugin1`, `plugin2` ...),
  so `/fgui plugin1` opens it too. `meta` (optional, 14.0) gives the tool a lasting id and a category:

  ```lua
  FG.RegisterToolWindow("My statistics", OpenStatistics, {
      id = "myaddon:statistics",             -- letters, digits, _ - and : ; never reused for something else
      category = "Your characters",
  })
  ```

  With an id, players can make it a favorite and find it under Recent, and both last between sessions. The
  categories are `Groups and raids`, `Your characters`, `Bags, gear and trade`, `People and notes`, `The world`,
  `The add-on itself` and `Extensions`; any other goes under Extensions. An id that is already used is refused.
  Tools open only when the player asks and never in a fight.
- `FG.RegisterGuideTopic({ title = ..., text = ..., keys = "words people might type", command = "/myaddon" })`: an
  answer for "Ask the guide" on the Tools tab. Returns its number.

## Panels

`FG.RegisterPanel(frame, key, label)`

Lets your frame be dragged with `/fgui move` and saves its place with the player's layout. Returns `true`, or `false`
for a frame that is protected or forbidden, or during a fight (register it again after the fight).

## Looking like Fantasy Glass UI

- `FG.GetColor(role)` returns r, g, b for `"accent"`, `"border"`, `"bg"`, `"text"`, `"dim"` or `"faint"`, in the
  player's theme (light themes give dark words, so ask rather than assume).
- `FG.GetFonts()` returns the body font file and the heading font file.
- `FG.GetStyle()` returns the family (`"GLASS"`, `"FANTASY"` or `"CELESTIAL"`) and the theme's id.
- `FG.Style(frame, alpha)` dresses a frame made with `BackdropTemplate` as Fantasy Glass UI dresses its own windows
  (background, rim, and the theme's corner work) and keeps it so through theme changes. Returns `false` for a frame
  without a backdrop, a protected or forbidden frame, or during a fight.
- `FG.StyleText(fontString, size, isTitle)` sets a font string in the add-on's lettering (Larger text included).
- `FG.OnThemeChanged(function() end)` runs your function after every change of theme or accent.

## Starcut for your frames (14.0)

Starcut is the add-on's frame style: windows with small cut corners and a fine rim along each cut, square buttons
cut like a gem, bars cut to points at both ends with a glow in their own color. These calls give your frames the
same cut. Each one follows the player's theme, their accent and color-blind setting, and the frame style: under
Classic frames, or with "Starcut on frames only", your frames go back to how they were (their own textures are only
masked, never replaced). A forbidden frame is refused (`false`). In a fight the work waits until the fight ends, so
a queued request returns `true` (acceptance, not completion). The queue is limited to 128 requests; a full queue returns `false`. Frames are rechecked before deferred work, and an immediate Lua error returns `false`. Actual protected-frame behavior still depends on the client.

- `FG.StarcutIsOn()`: is Starcut on for windows, buttons and bars right now?
- `FG.StarcutSkinWindow(frame, kind)`: cuts a window's corners (`kind` `"window"`, the default) or a tooltip's
  smaller ones (`"tip"`). The textures in its BACKGROUND and BORDER layers are cut; new ones are picked up each
  time it shows. Big windows on Fantasy and Celestial themes get a small star on their two top corners.
- `FG.StarcutSkinButton(button, parts)`: a square button cut like a gem, with a rim in the theme's Starcut
  color. `parts` is `{ icon = texture, also = { more textures to cut }, cooldown = cooldown frame, ownRim = true }`;
  with `ownRim` you color the rim yourself (`button.scFacetRim`), as the bags do by item quality.
- `FG.StarcutSkinBar(statusBar, glow)`: a status bar cut to points, with a fine rim and a dark line under it.
  Pass `glow = false` for bars that come by the dozen. Its glow takes the bar's color whenever you set it.
- `FG.StarcutColors()` returns `{ rim = { r, g, b, a }, ring = ..., shade = ..., shine = ..., style = "GLASS" }`:
  the theme's Starcut rim, the diamond ring, the inner shadow and the highlight (a copy; ask again after a change).
- `FG.StarcutGem(texture, shape)` sets a texture of yours to the theme's gem, and keeps it the theme's gem
  through every theme change; with `shape` (one of `FG.StarcutGemShapes`) it is that gem, fixed. Returns the
  shape. The gems are white, so tint them with `SetVertexColor`.
- `FG.OnStarcutChanged(function(isOn) end)` runs your function when Starcut is switched on or off and after
  every change of theme, for anything of yours that should follow it.

```lua
local FG = FantasyGlassUI_API
if FG and FG.StarcutSkinWindow then
    FG.StarcutSkinWindow(MyAddonFrame)
    FG.StarcutSkinBar(MyAddonFrame.progress)
    FG.StarcutSkinButton(MyAddonFrame.button, { icon = MyAddonFrame.button.icon })
    FG.OnStarcutChanged(function(on) MyAddonFrame.title:SetShown(not on) end)
end
```

## Messages

- `FG.Toast(title, text, icon)`: a notice in the corner of the screen, in the player's theme.
- `FG.Flash(text, r, g, b)`: a line in the middle of the screen for a moment.
- `FG.Speak(text)`: says the text aloud, only when the player has spoken alerts switched on (else `false`).

## Questions

- `FG.IsFeatureOn(key)`: is that feature switched on and running? (The keys are those `/fgui check` lists.)
- `FG.GetRole()`: `"TANK"`, `"HEALER"`, `"DAMAGE"`, or `nil` before the player has chosen.

## Plugins: events, timers and commands of your own (14.0)

`FG.Extensions` (version 1) gives a plugin a handle that owns everything it registers, so the plugin can take it all
back in one call, and so one plugin's broken callback is paused instead of erroring every frame.

`FG.Extensions.RegisterPlugin(id, version, options)` returns a handle, or `nil` and the reason. `id` is letters,
digits, `_` and `-` (up to 64; lowercase if you will add commands), `version` your own version string. `options`
(optional) is `{ minAPI = 1, maxAPI = 1 }`: the extension versions your code works with; outside them the call
fails with "incompatible extension version". An id can be registered once until its handle is disposed. Up to 64
plugins.

The handle:

- `handle.Subscribe(key, event, function(event, ...) end)`: runs your function on a game event. The arguments are
  the event's, with hidden values removed and only strings, numbers and booleans kept (up to 32). Events the WoW
  Forever client restricts (the combat log among them) are refused. Returns a cancel function, or `nil` and why.
- `handle.Every(key, seconds, function(now) end, { allowCombat = true })`: runs your function every `seconds` (0.05
  to 86400). Timers wait out fights unless `allowCombat` is true. Returns a cancel function.
- `handle.RegisterCommand(name, function(rest) end, helpLine)`: adds `/fgui plugin <id> <name>`, listed in
  `/fgui help` and the command list. `name` is lowercase letters, digits, `_` and `-`; `helpLine` up to 160
  characters without `|`. Refused during a fight. Returns a cancel function.
- `handle.Reset(key)`: lifts the pause on a callback (see below). For a command, the key is `"cmd-" .. name`.
- `handle.Dispose()`: cancels everything the handle owns and frees its id. Returns `false` if cleanup could not complete; remaining callbacks are inert, the id stays reserved, and disposal can be retried. Individual cancel functions also retain their registration if cleanup fails.

`key` names the registration within your plugin (letters, digits, `_` and `-`, up to 64) and can be used once at a
time. A plugin may own up to 32 registrations at once, and registers from a budget of 64 that refills by 8 a
second. Across all plugins: at most 128 kinds of event and 512 subscriptions (64 per event).

**The pause.** Every callback runs protected. One that errors three times in a row is paused, and the chat says
`Extension paused: plugin:<id>:<key>`. Fix the cause, then call `handle.Reset(key)`. The developer tools
(`/fgui fg14`) list every callback with its calls, time and errors.

```lua
local FG = FantasyGlassUI_API
if FG and FG.Extensions then
    local p = assert(FG.Extensions.RegisterPlugin("myplugin", "1.0", { minAPI = 1, maxAPI = 1 }))
    p.Subscribe("bags", "BAG_UPDATE_DELAYED", function() MyPlugin:CountBags() end)
    p.Every("clock", 60, function() MyPlugin:Tick() end)
    local cancel = assert(p.RegisterCommand("summary", function(rest)
        print("My plugin summary")                 -- the player typed /fgui plugin myplugin summary
    end, "My plugin summary"))
    -- cancel() removes only the command; p.Dispose() removes everything the plugin owns
end
```

Also on `FG.Extensions` (each returns a copy, never the add-on's own tables):

- `ListPlugins()`: `{ { id, version }, ... }`, sorted by id.
- `Capabilities()`: which parts of the game this client offers: `{ fishingLoot, map, profiler, combat, price }`.
- `Diagnostics()`: per callback key, its calls, milliseconds, worst call, errors and whether it is paused.
- The add-on's own records, read-only: `GetFishingSession()`, `GetFishingHistory()`, `GetFishingMaps()`,
  `GetGatherMap()`, `GetGatherRanking()`, `GetPriceAnalysis(itemID)`, `EstimateSale(cost, sale, chance, fee, deposit)`,
  `EstimateCraft(reagents, outputs, chance, fee, deposit)`, `ValueItems(items)`. They describe what the player recorded; they ask the game for nothing.

## The command list (14.0)

`FG.Commands` (version 1) reads the add-on's command list, the one `/fgui help` and Tools > Commands show.

- `FG.Commands.List(query)`: the commands matching `query` (all of them with `""`), each a fresh table:
  `path` (`"theme why"`), `description`, `usage`, `owner` (`"FantasyGlassUI"` or a plugin's id), `available`,
  `legacy` (an older spelling kept working) and `outsideCombat` (true when it is refused in a fight).
  `available` says whether the command can run now, not whether it has anything to show.
- `FG.Commands.Audit()`: a list of problems in the command list (a missing target, a word claimed twice); empty
  when all is well.

Never run what `List` returns: show it, or let the player type it. `FantasyGlassUI/COMMANDS.md` lists every command.

## Read-only data and the developer tools (14.0)

These tables came with 14.0's Studio, Alerts and developer tools. Each has its own `version` (1); they read and
copy, and take no action in the game.

- `FG.Roadmap`: the developer tools (Tools > Developer tools, or `/fgui fg14`).
  - `RegisterWidget(id, label, function() return "text" end)`: a row in the developer tools window, its text
    asked for when the window refreshes. Up to 64 widgets. Returns a cancel function.
  - `RegisterProvider(key, fn)`, `Read(key, ...)`, `Providers()`: a named source of data others can read
    (`Read` returns a copy of what `fn` returns). The add-on's own: `performance`, `world`, `fishing`,
    `encounters`, `recommend`.
  - `RegisterNotification(key, event, function(...) return "message" end, cooldownSeconds)`: a notice in the corner
    when a game event fires, no more often than the cooldown (5 seconds to a day). Returns a cancel function.
  - `RegisterModule(id, { start = function() end, requires = { "other-module" } })`: a module started after the
    ones it requires; `Modules()` lists each with its state and error.
  - `CheckCompatibility()`: the API, extension and roadmap versions, `Capabilities()` and `Conflicts()` (features
    another add-on has taken over) in one table. Also `Diagnostics()` and `Memory()` (outside fights only).
  - `World`, `Market`, `Gathering`, `Combat`, `Planner`: the records behind the developer tools.
- `FG.Fantasy15`: the Alerts and the advisors. `Report()`, `Recommend(minutes, goal)`, `Rules.List()`,
  `Market.Statement(...)`, `Market.BreakEven(...)`, `Inventory.Summary()`, `Coach.Review(...)`,
  `Studio.Layout(...)`, `Studio.Collisions(...)` and the community codes, `Nexus.List()` and `Nexus.Export(...)`.
- `FG.Workbench`: the Studio. `GetLayout()`, `GetAnimation()`, `GetOverlayPoints()`, `AvailableSessions()`,
  `CompareSessions(...)`, `Encode(...)` and `Decode(...)` (the `FGN1;` codes the Studio layouts page lists),
  `GetBenchmark()`.
- `FG.ReleaseDiagnostics`: `GetResult()`, `GetReportLines()` (independent report lines, or nil before a completed benchmark), `GetStorageStatus()`, `GetLifecycle()`, `GetLoadedAddons()`.

These are for reading and for tools like a companion add-on or a dashboard. Calls that save something there
(`Rules.Save`, `Rules.Remove`, `Atlas.Observe`, `Nexus.Publish`, `CaptureSession`) change the
player's own records: call them only when the player asked for it.

## What changed in 14.0

- Starcut for your frames: `StarcutIsOn`, `StarcutSkinWindow`, `StarcutSkinButton`, `StarcutSkinBar`,
  `StarcutColors`, `StarcutGem`, `StarcutGemShapes` and `OnStarcutChanged`.
- Plugins: `Extensions.RegisterPlugin` and its handle (events, timers, commands under `/fgui plugin <id>`, the pause
  and `Reset`), and the read-only data on `Extensions`.
- Tools: `RegisterToolWindow` takes a third argument, `{ id, category }`, for favorites, recents and categories.
- Commands: `Commands.List` and `Commands.Audit`; `RegisterCommand` refuses the add-on's own command families.
- `RegisterTheme` takes `style = "CELESTIAL"`; `GetStyle` can return it.
- `RegisterPanel` and `Style` return `false` for protected or forbidden frames and during a fight, instead of
  touching them.
- The developer tables: `Roadmap`, `Fantasy15`, `Workbench` and `ReleaseDiagnostics`.

Every 13.x call works as before, and `FG.version` is still 1.

### Platinum lifecycle and preflight additions (development)

`Extensions.RegisterPlugin(id, version, { minAPI = 1, maxAPI = 1, requires = { "provider" } })` optionally requires up to 16 already-active plugin IDs. Registration does not load other addons. Providers cannot be disposed while another registered plugin requires them; dispose consumers first. `Extensions.DescribePlugin(id)` returns a copied snapshot with `active`, `handles`, and `requires`. Version 1 registrations without `requires` remain compatible.

`Commands.Validate(text)` checks registered route syntax without executing the handler or writing command history. It returns `{ path, canonical, valid, available }`, or nil for an unrecognized route or a command that resolves to a legacy guide name. `valid` means argument validation only, not successful execution; `available` is context-sensitive. Legacy commands not represented by a registry route still use their original dispatcher.

### Platinum 14.6 contracts

`Extensions.Contract()` returns independent version and lifecycle metadata. API version 1 remains supported; no legacy API removals or new deprecations are introduced. Dispose dependents before providers; owned resources are canceled in reverse registration order and failed cleanup can be retried. Reentrant disposal is refused. `Commands.LegacyAudit()` returns sorted independent lists of routed, documented and undocumented literal legacy table handlers. An undocumented handler is a review candidate, not evidence that it is unused.

### Starcut deferred request recovery (14.6.0)

A deferred Starcut request returns `true` only after the bounded listener is ready and the request is queued. A registration or script-installation failure returns `false` without retaining the rejected request; the next request may retry. No new public API version is required. A successful enqueue is not a guarantee that a later styling mutation will succeed (the frame may become forbidden or unavailable).

### Developer validation notes (14.6)

`Commands.LegacyAudit()` also returns an `invalid` list for registered string handler names that do not match canonical registry word syntax. These are reported rather than removed; legacy dispatch keeps its previous grammar. `Extensions.RegisterPlugin` registration methods require a callable cancellation handle from the underlying runtime; a rejected registration does not reserve the key. The public API and extension version remain 1.

Engineering continuation: `Extensions` rejects disposal while a registration is in progress; pending registrations count toward the existing 32-handle quota. Unreadable cancellation results retain the owned handle for retry. `Commands.LegacyAudit()` adds `invalidHandlers` (non-callable string-keyed entries) and `reservedOverlaps` (legacy keys overlapping reserved/canonical roots; intentional aliases can appear). Existing fields and version 1 remain unchanged.

Engineering reliability follow-up: extension timer registration is transactional with respect to the shared driver. A driver-arm failure does not publish a job or consume a resource handle; callers may retry. The API version stays at 1.

### 14.6.0 compatibility notes

The existing version 1 interface remains in place. Re-registering a legacy info-bar piece with a readable label updates the existing piece rather than leaving the old label visible. Plugin resource ownership and disposal remain independent for each plugin. Optional integrations are tested using simulated public contracts; these checks do not certify any particular third-party addon build or live client.

### Reforged optional market services

The advanced market-watch service (`FG.Roadmap.Market`) and manual financial-ledger service (`FG.Fantasy15.Market`) are available only after the optional `FantasyGlassUI_Workbench` addon is loaded. Check for these tables before calling their functions; Core-only startup intentionally leaves them absent. Existing saved market and ledger data is not deleted. Shared pricing calculations and basic Auction House styling remain in Core.
