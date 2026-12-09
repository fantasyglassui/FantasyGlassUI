local _, ns = ...

-- Live acceptance (15.0, idea 172): specs/plans/LIVE_ACCEPTANCE.md as steps for /fgui acceptance.
-- Made by tools/live_acceptance_lua.py from that file; do not edit by hand (the text is for testers, in English).
ns.LIVE_ACCEPTANCE = {
    { id = "1dac98a8", section = "Release acceptance", text = "Back up the addon folders and SavedVariables. Compare d6d7edb7 and this candidate on the same client build, settings, character, hardware and route." },
    { id = "6900cba7", section = "Release acceptance", text = "Keep profiling settings identical; repeat each run at least three times and compare medians and spikes, not just one average." },
    { id = "8b0e344b", section = "Release acceptance", text = "Record addon CPU, memory growth, FPS/frame time if available, callback counts, and errors. Do not enable unrelated settings between runs." },
    { id = "3378316e", section = "Release acceptance", text = "Quiet idle: 60 seconds. Crowded city: 120 seconds. Auction house/mail: 120 seconds including open/close/reopen and inbox/write transitions. Dungeon: 300 seconds." },
    { id = "987a0403", section = "Release acceptance", text = "Raid: 600 seconds. Extended gameplay: 1-4 hours." },
    { id = "879f38af", section = "Release acceptance", text = "Commands: /fgui perf session start 300 5 (adjust duration to scenario), /fgui perf session report, /fgui perf session export." },
    { id = "ca90ec26", section = "Release acceptance", text = "Save reports with baseline/candidate and scenario identifiers." },
    { id = "c9e30cc0", section = "Release acceptance", text = "Compare both with profiling on and off where possible; diagnostics overhead is separate from baseline gameplay." },
    { id = "0fa851a6", section = "Release acceptance", text = "Combat and taint: normal actions while entering/leaving combat, protected frames and Starcut request while locked, queued request applied once after unlock, no blocked actions or new errors." },
    { id = "6707d1e7", section = "Release acceptance", text = "Review /fgui support taint and /fgui support errors. Use client logs for taint verification; mock tests cannot establish real protection." },
    { id = "6c1217ae", section = "Release acceptance", text = "Accessibility and visuals: 1080p, 1440p, 4K and ultrawide as available, font sizes 100/125/150/175%, all theme families, reduced motion, keyboard focus, translated labels/counts, wrapping and window bounds." },
    { id = "4fda447a", section = "Release acceptance", text = "Fresh install and existing saved-data migration." },
    { id = "61e1aff1", section = "Release acceptance", text = "Strict CI: run full current repository pipeline with actual pinned dependencies and required scripts, and attach output." },
    { id = "97fefc4f", section = "Release acceptance", text = "This package does not include replacements for the current authoritative audits." },
    { id = "76874edd", section = "Release acceptance", text = "Additional closeout acceptance: repeatedly open and close bag/bank windows, move between inventory slots with and without combat, click Open All twice, close mail during collection, and confirm the collection summary and idle timer counts." },
    { id = "dda1fa05", section = "Release acceptance", text = "Verify theme texture classification and saved-window positioning across resolutions." },
    { id = "63e1d6f8", section = "Continuation acceptance", text = "Check /fgui selftest includes Module dependency declarations. Check startup on clean and upgraded profiles with optional features independently disabled." },
    { id = "e72cf5d4", section = "Continuation acceptance", text = "Open and close bank tab pointer, inbox/send mail, threat meter, group loot, map and loss-of-control UI; verify repeated opens, animation cleanup, refresh cadence, no lost updates, no idle timer leaks." },
    { id = "65dd9fd7", section = "Continuation acceptance", text = "Verify close/reopen during mail collection safely, outside combat." },
    { id = "7dce3bf9", section = "Continuation acceptance", text = "Test keyboard focus on windows with disabled/hidden/forbidden controls, and all supported resolution/font-scale settings. Review the new plural labels in each locale." },
    { id = "ef4352d8", section = "Continuation acceptance", text = "Exercise real third-party plugin consumers, dependency registration and cancellation failure recovery." },
}
