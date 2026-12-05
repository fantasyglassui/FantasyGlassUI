# Live release acceptance (not executed here)

Back up the addon folders and SavedVariables. Compare d6d7edb7 and this candidate on the same client build, settings, character, hardware and route. Keep profiling settings identical; repeat each run at least three times and compare medians and spikes, not just one average. Record addon CPU, memory growth, FPS/frame time if available, callback counts, and errors. Do not enable unrelated settings between runs.

- Quiet idle: 60 seconds. Crowded city: 120 seconds. Auction house/mail: 120 seconds including open/close/reopen and inbox/write transitions. Dungeon: 300 seconds. Raid: 600 seconds. Extended gameplay: 1–4 hours.
- Commands: `/fgui perf session start 300 5` (adjust duration to scenario), `/fgui perf session report`, `/fgui perf session export`. Save reports with baseline/candidate and scenario identifiers. Compare both with profiling on and off where possible; diagnostics overhead is separate from baseline gameplay.
- Combat and taint: normal actions while entering/leaving combat, protected frames and Starcut request while locked, queued request applied once after unlock, no blocked actions or new errors. Review `/fgui support taint` and `/fgui support errors`. Use client logs for taint verification; mock tests cannot establish real protection.
- Accessibility and visuals: 1080p, 1440p, 4K and ultrawide as available, font sizes 100/125/150/175%, all theme families, reduced motion, keyboard focus, translated labels/counts, wrapping and window bounds. Fresh install and existing saved-data migration.
- Strict CI: run full current repository pipeline with actual pinned dependencies and required scripts, and attach output. This package does not include replacements for the current authoritative audits.

Additional closeout acceptance: repeatedly open and close bag/bank windows, move between inventory slots with and without combat, click Open All twice, close mail during collection, and confirm the collection summary and idle timer counts. Verify theme texture classification and saved-window positioning across resolutions.

## Continuation acceptance
- Check `/fgui selftest` includes Module dependency declarations. Check startup on clean and upgraded profiles with optional features independently disabled.
- Open and close bank tab pointer, inbox/send mail, threat meter, group loot, map and loss-of-control UI; verify repeated opens, animation cleanup, refresh cadence, no lost updates, no idle timer leaks. Verify close/reopen during mail collection safely, outside combat.
- Test keyboard focus on windows with disabled/hidden/forbidden controls, and all supported resolution/font-scale settings. Review the new plural labels in each locale.
- Exercise real third-party plugin consumers, dependency registration and cancellation failure recovery.
