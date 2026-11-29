## 13.5.9

- Speed, from a /fgui perf report in Stormwind (7 ms a second for the whole add-on):
  - Nameplate selection (the heaviest, 1.7 ms/s): three times a second only your target's plate and the
    plates lit now are looked at; every plate once in 3 seconds.
  - `ns:Throttle(label, every, fn)`: an OnUpdate that counts time outside the guard and runs the guarded body
    only when due. The info bar, the waypoint arrow, the menu painter and the bag windows use it (they ran a
    protected call every frame).
  - Buffs: a styled buff button out of sight is skipped until it shows.
  - The hidden-frame keeper is timed by /fgui perf ("Hidden game frames"); it was not counted before.
  - The Celestial sky holds still in a fight (no shooting stars), and moves again after it.
  - The fallback cast bar writes its countdown only when it changes.
