## 14.0.0

- Redesigned themes, secondary accents, per-window and character themes, theme rules and Starcut visual effects.
- Added light themes (including light Frost, Midnight and Warm) and themed chat bubbles; retired eleven look-alike themes, moving their wearers to the twin.
- Integrated Studio, Alerts, gameplay analytics, community content and searchable commands with legacy aliases.
- Fixed theme comparison rendering, temporary theme and accent restoration, animation speed and Starcut driver reuse.
- Reduced redundant visual updates, added action-slot indexing and bounded palette caching.
- Strengthened saved-data validation, retention previews, recovery, settings history and plugin lifecycle cleanup.
- Expanded keyboard navigation, contrast checks, localized labels and internal performance diagnostics.
- Chat: no more "attempt to perform string conversion on a secret string value" error when a boss yells in an encounter. The add-on no longer rewrites the game's channel names or chat colour table (that tainted the chat window); class-coloured names stay on through the game's own setting, and channel names are the game's again.
- Privacy: whisper notes never show, are read aloud or listed in Streamer mode, and switching Streamer mode on clears notes already waiting or showing. Speech notes share one roster read and run only while notes are up. Saved data from before profiles stays in place for manual recovery and never expires.
- Live-client acceptance and strict dependency-based audits remain required before public release.
