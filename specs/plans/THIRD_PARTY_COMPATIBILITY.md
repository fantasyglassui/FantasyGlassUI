# Compatibility matrix

| Contract | Executed scope | Result |
|---|---|---|
| FantasyGlassUI API v1 | Actual core API, registry, extension runtime, two independent simulated clients | Passed |
| Questie DB contracts 4/5 | Actual PlannerSource with mocked external modules | Passed |
| Auctionator / TSM | Actual Prices adapter with mock provider signatures and fallback | Passed |
| TomTom | Extracted actual waypoint adapter, mock ownership and failures | Passed |

29 new tests. Eight baseline behavioral failures reproduced: stale info-bar label; zero-copper fallback; infinite item identifier; failing Questie load lookup; failing metadata; refused readiness registration; stale callback after reset; throwing Questie export. The baseline log also includes new-helper absence and changed TomTom contract failures; those are not counted among the eight. Four prior fixtures now explicitly load shared providers. External addon builds were not installed or executed. Their exact versions are not known; native UI and live fallback behavior require client acceptance.

For live acceptance, record the exact client build and addon versions; test each integration alone and together; toggle/reload providers; test combat transitions, hidden values, stale data, and fallback with provider absent. Verify TomTom waypoint removal and Questie route replan in game; verify price-provider units with known items. Do not claim third-party certification from mocks.
