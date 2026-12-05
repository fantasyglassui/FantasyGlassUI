# Engineering checklist — verified follow-up against dfd53ab5

| Original item | Status | Evidence and remaining limitations |
|---|---|---|
| 1 Starcut API recovery | Complete for original reproduced fault | Prior correction retained and cumulative tests pass. |
| 2 Callback diagnostic overhead | Complete for prior synthetic target | Prior optimization retained; no fresh timing benchmark in this pass. |
| 3 Timer and hidden-window lifecycle | Partial; identified recovery fault corrected | Bounded visible-window retries; stale callbacks invalidated; extension driver arms before publication and disarm failure cannot resurrect logical jobs; fallback delayed work is one-shot. Full dynamic timer review/live profiling remain. |
| 4 70% observed non-data file coverage | Complete for defined target | Fresh 175/249 (70.28%); 176/253 all files. Not full branch or line coverage. |
| 5 Legacy module dependencies | Partial | Malformed initializer entries and dependency lists reported, empty/metatable-backed declarations rejected, unreadable rollback result counted. No speculative gating dependencies added. Exhaustive runtime dependency mapping remains. |
| 6 Semantic duplicate refactoring | Partial | Common client reader now protects access and rejects nonfinite values; shared layout restore rejects malformed metatable-backed entries. Whole-codebase semantic analysis remains. |
| 7 Plugin compatibility | Partial | Driver failure is transactional; opaque callback/cancellation handles and event names rejected; resource and retry cases verified using actual runtime with mocked client. Real third-party compatibility still unverified. |
| 8 Legacy commands and documentation | Partial; canonical dispatch milestone complete | 110/110 canonical route examples mock-dispatched with valid arguments and checked for combat denial. Preflight respects legacy guide-name precedence. No destructive legacy actions executed; exhaustive actual legacy handler behavior remains. |
| 9 Responsive UI and window lifecycle | Partial | Shared frame reads reject nonfinite values and throwing accessors; saved-position and size guards reject metatables; owned keyboard buttons require readable finite geometry. Rendered layouts still need client tests. |
| 10 Plurals and accessibility | Partial | French zero-count branch avoids unreadable labels; all 58 detected plural pairs / 115 keys across ten locales pass. Native language grammar and rendered accessibility remain. |
| 11 Strict CI | Blocked | Current scripts lockaudit.py, secretaudit.py, smoke.py, test_addon.py; Lupa, Luaparser and Luacheck absent. Fallback audit clean, not strict CI. |
| 12 Live performance/combat testing | Blocked | Game client not available. |

## Fresh checks

- 858/858 named regression tests; 23 added; 110 canonical route cases within one named matrix test.
- Five separately selected new tests failed on the untouched baseline and pass in the new build (see baseline-reproductions.log and tests.log).
- 253/253 Lua files compile; fallback API 23,512 reads, 505 unique global names, zero findings.
- 43 architecture contracts; 110 canonical command docs; eight primary non-English localization tables; ten plural tables.
- 583/583 files compared against an independently patched extraction; 12 changed files, including two documentation files.

No ratings have been increased without live measurements. The source archive is installable as a candidate, not certified stable.
