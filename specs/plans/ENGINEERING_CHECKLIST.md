# Engineering checklist — actual evidence

This continuation does not redefine the original checklist to mark unverified work complete. A source-level milestone is distinct from complete runtime acceptance.

| Item | Status | Evidence and remaining requirements |
|---|---|---|
| 1 Starcut recovery | Complete (bounded) | Prior fix retained, regression suite passes. |
| 2 Callback diagnostic overhead | Complete (bounded) | Previous comparative microbenchmark, unchanged hot-path implementation. Not live FPS. |
| 3 Timer/hidden-window audit | Partial | Visibility-aware helper, six additional window timer call sites (two Mail, ThreatMeter, GroupLoot, Reminders, Journey), operation-scoped bank pointer, retry after wrapper removal and stale mail callback isolation. All 206 literal timer/script matches inventoried (includes declarations and clearing OnUpdate); comprehensive dynamic lifetime review and client hook acceptance not complete. InspectFrame is load-on-demand; retained legacy discovery polling rather than risking loss of updates. |
| 4 Observed-file coverage | Complete (bounded) | Fresh 175/249 non-data files, 70.28%; 176/253 all files. Not branch coverage. |
| 5 Legacy dependency declarations | Partial | All 186 literal initializers in 172 groups parsed; four identified direct cross-group namespace-call candidates reviewed, all optional and explicitly declared. Runtime graph audit added to selftest; 43 load-order checks. No speculative hard requirements added. Indirect/dynamic dependency analysis and real startup validation remain. |
| 6 Duplicate functionality | Partial | Shared window dimensions, short name, planner number/text/setting functions; redundant protected-call wrappers removed. Remaining exact one-line candidates are local secret-check aliases, intentionally retained to keep lexical context. Scanner does not prove exhaustive semantic equivalence of large modules. |
| 7 Plugin API | Partial | Pending registration reservations counted toward handle quota; reentrant disposal refused; unreadable cancellation retained for retry. New and prior v1 mock tests pass. External third-party plugin and actual-client compatibility not verified. |
| 8 Commands/documentation | Partial; static milestone complete | 164 literal legacy handler declarations, reserved words and 110 canonical routes inventoried. All canonical targets found; canonical docs match. Legacy metadata audit reports noncallable entries and reserved overlaps; public command reference preserved. Real behavior of every legacy handler and dynamically registered plugin command not tested. |
| 9 UI/window lifecycle | Partial | Safer shared position reads, keyboard label traversal, visibility-scoped timers. Actual screen-size/font-scaling matrix, real keyboard behavior and protected-frame/taint validation outstanding. |
| 10 Plurals/accessibility | Partial; literal translation milestone complete | 58 detected single-line TrN pairs, 115 distinct keys, ten locale tables including regional variants, no missing detected keys. New Russian forms for three count labels; French zero multiword labels; mail translations and keyboard-read fault isolation. Native grammar and actual rendered accessibility across all languages unverified; scan excludes dynamic/multiline pairs. |
| 11 Strict CI | Blocked | Current strict repository files and dependencies unavailable; attempted strict audit returned nonzero (see validation/strict.log). |
| 12 Live performance/combat | Blocked | No actual Forever client available. Follow live acceptance guide. |

Original checklist status remains 3 bounded complete, 7 partial, 2 blocked. The seven partial workstreams have concrete additional implementation and static checks, not a claim that their exhaustive requirements are finished. No new ratings assigned.
