# Architecture review

## Semantic refactoring
- Identical numeric readers in 11 files now use PlannerReadNumber; PlannerPath uses PlannerCleanText. Exact semantics retained, including the original no-coercion and nonfinite policy; different numeric helpers were deliberately not unified.
- Three unit-name readers share ReadUnitName. Two farming-position readers share GoldFarmPosition. Theme comparison and editor preview share the weighted palette distance.
- Whole-source lexical inventory: 249 non-data files, 1,062,801 tokens, 324 retained cross-file fragments, 22 short helper groups. Exact token candidates are not proof of semantic duplication. First-occurrence hashing may miss some pairings; the report is not a complete semantic equivalence analysis.
- Reviewed examples retained: Consumables/QuickKeys secure button templates (distinct protected behavior); AuctionPost/EconomyMarket panel rendering (distinct owners/lifecycle); ChatBubbles/SpeechNotes drawing (different layers); Auras/Nameplates (different frame ownership). Additional large-module candidates remain in the inventory for separate review.

## Dynamic dependency analysis
`runtime-dependencies.json` includes consumer file and callsite, provider file and definition line, call count and fixture names. 119 file-level edges, 697 callsite edges, 178 observed called files. Four observed circular groups:
- API / CommandRegistry: public command registration and registry checks.
- CallbackGuards / ClientValues: safety predicates and guarded callbacks.
- Mail / SharedTimers: event/operation callbacks and shared scheduling.
- ThemeReason / ThemeRules: theme selection and explanation.
These are observed runtime relationships, not proven initialization cycles. Do not add mandatory startup edges merely because a runtime call is observed. Six new core load-order contracts and two component RequiredDeps checks protect shared providers. The mocked trace omits tail calls, C-mediated calls, extracted chunks, unexercised paths, and actual client calls. Exhaustive dynamic dependencies remain unverified.
