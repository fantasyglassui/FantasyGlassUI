# Fantasy Glass UI: API for other add-ons

Fantasy Glass UI offers a small, stable API to other add-ons through the global table
`FantasyGlassUI_API`. Within one API `version` nothing listed here changes. Anything else in
Fantasy Glass UI may change between releases, so use only what is described here.

Add `## OptionalDeps: FantasyGlassUI` to your TOC so your add-on loads after this one, then:

```lua
local FG = FantasyGlassUI_API
if FG and FG.version >= 1 then
    -- your code
end
```

## Info bar

`FG.RegisterInfoPiece(key, label, textFunction, options)`

Adds a piece of text to the info bar at the top of the screen. `textFunction()` is called about
once a second and returns a string (it may hold color codes), or `nil` to show nothing. The piece
appears in the bar's right-click list under `label`, where players switch it on and off. Pass
`{ defaultOff = true }` as `options` to start it switched off. Returns the piece's key.

```lua
FG.RegisterInfoPiece("myaddon:honor", "Honor", function()
    return "|cffffffff" .. (MyAddon.honor or 0) .. "|r honor"
end)
```

## Themes

`FG.RegisterTheme(key, name, definition)`

Adds a theme to the Look tab, listed with the others of its family. `definition` is
`{ style = "GLASS" or "FANTASY", panel = { r, g, b }, rim = { r, g, b }, accent = { r, g, b } }`
with colors from 0 to 1. Returns the theme's id.

## Commands, Tools tab and the guide

- `FG.RegisterCommand(word, function(rest) end, helpLine)`: `/fgui <word> ...` runs your function
  with the rest of the line. `helpLine` is shown by `/fgui help`. A word that is taken raises an error.
- `FG.RegisterToolWindow(label, function() end)`: a button on the Tools tab that opens your window.
- `FG.RegisterGuideTopic({ title = ..., text = ..., keys = "words people might type", command = "/myaddon" })`:
  an answer for "Ask the guide" on the Tools tab.

## Panels

`FG.RegisterPanel(frame, key, label)`

Lets your frame be dragged with `/fgui move` and saves its place with the player's layout.

## Looking like Fantasy Glass UI

- `FG.GetColor(role)` returns r, g, b for `"accent"`, `"border"`, `"bg"`, `"text"`, `"dim"` or `"faint"`.
- `FG.GetFonts()` returns the body font file and the heading font file.
- `FG.GetStyle()` returns `"GLASS"` or `"FANTASY"`, and the theme's id.
- `FG.Style(frame, alpha)` dresses a frame made with `BackdropTemplate` as Fantasy Glass UI dresses
  its own windows (background, rim, and the theme's corner work). It follows theme changes.
- `FG.StyleText(fontString, size, isTitle)` sets a font string in the add-on's lettering.
- `FG.OnThemeChanged(function() end)` runs your function after every change of theme or accent.

## Messages

- `FG.Toast(title, text, icon)`: a notice in the corner of the screen.
- `FG.Flash(text, r, g, b)`: a line in the middle of the screen for a moment.
- `FG.Speak(text)`: says the text aloud, only when the player has spoken alerts switched on.

## Questions

- `FG.IsFeatureOn(key)`: is that feature switched on and running? (The keys are those `/fgui check` lists.)
- `FG.GetRole()`: `"TANK"`, `"HEALER"`, `"DAMAGE"`, or `nil` before the player has chosen.
- `FG.version` is the API version (1). `FG.addonVersion` is Fantasy Glass UI's version.

### Shared tool discovery (development integration)

The existing `RegisterToolWindow(label, fn)` call and its generated `/fgui pluginN` alias remain supported. Add an optional third argument to give a tool a durable ID and a category:

```lua
local command = FG.RegisterToolWindow("My statistics", OpenStatistics, {
    id = "myaddon:statistics",
    category = "Your characters",
})
```

Use an addon-qualified unique ID (letters, digits, underscores, hyphens, and colons). IDs must not be reused for unrelated tools. Stable IDs allow account-local favorites and recent entries across sessions; older calls without an ID remain discoverable but are not persisted as favorites. Known categories are `Groups and raids`, `Your characters`, `Bags, gear and trade`, `People and notes`, `The world`, `The add-on itself`, and `Extensions`. Unknown categories use Extensions. Registration is bounded, and duplicate stable IDs are rejected. The registry's UI launches are user-initiated and unavailable during combat; plugins still must honor all client restrictions themselves. Registered windows appear in the existing settings Tools page and search. The quick palette keeps its existing built-ins and a link to All tools. This API does not grant new Blizzard permissions or sandbox third-party addons.

### Final integration hardening (development branch)

`FantasyGlassUI_API.Extensions.RegisterPlugin(id, version, {minAPI=1, maxAPI=1})` optionally negotiates the supported extension API version. Omit the options for existing version-1 callers. `Extensions.Negotiate(min, max)` returns the available version and shared limits, or nil with an error. A plugin may own up to 32 live subscriptions/timers, with a 64-registration burst and 8 credits regenerated per second. The shared dispatcher accepts at most 128 event kinds and 512 subscriptions (64 per event). These are API service limits, not a security sandbox; arbitrary Lua addons are not isolated by this API. Disposing a handle releases owned callbacks. Events restricted in the bundled Forever snapshot are not registered. Game actions remain player-controlled.

Integrated internal tools: `/fgui fgsupport` (aggregate report, manual copy), `/fgui fgcompact preview 7` (explicit preview, followed by token-linked apply; `undo CONFIRM` restores the most recent unchanged operation), `/fgui profilemergegroups new | base | source | group1,group2` (creates an inactive copy, maps merge and arrays replace), `/fgui studiotools` (eligible opened addon-owned list windows; no protected frame editing). `/fgui historydata export weekly` exports archived character summaries. Review all exported data before sharing. Scoped backup integrity tokens detect accidental corruption, not malicious modification. Existing whole-account backup files may retain earlier copies.

## Consolidated commands (additive, Commands API v1)

`FG.Commands.List(query)` returns fresh metadata records (`path`, `description`, `usage`, `owner`, `available`, `legacy`, and `outsideCombat` when known). Availability describes routing/known combat state, not a guarantee that feature data exists. `FG.Commands.Audit()` reports missing canonical targets or root collisions. The original `FG.RegisterCommand` still accepts free, nonreserved single words; new registrations cannot take a canonical family or reserved legacy root.

For new plugins, use a lowercase ASCII identifier and command name (start with a letter; then letters, digits, underscores or hyphens; each at most 64 characters):

```lua
local FG = FantasyGlassUI_API
local handle = assert(FG.Extensions.RegisterPlugin("myplugin", "1.0"))
local cancel = assert(handle.RegisterCommand("summary", function(rest)
    -- Display only plugin-owned information; rest is the player's raw argument text.
    print("My plugin summary")
end, "My plugin summary"))
-- Player types /fgui plugin myplugin summary
-- cancel() removes only the command; handle.Dispose() removes all owned resources.
```

Command registrations share the existing handle and token-bucket budgets. Namespaced callbacks are circuit-broken on repeated failures, participate in cleanup, and are blocked in combat. `handle.Reset("cmd-summary")` resets that callback's circuit. Third-party Lua is not sandboxed. The registry exposes read-only metadata through copied records; never execute help/search results directly. Built-in legacy aliases remain supported. See [COMMANDS.md](COMMANDS.md) for generated command syntax.
