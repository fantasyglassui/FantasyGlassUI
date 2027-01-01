"""Retail audit: the add-on uses only what retail World of Warcraft has, or what it checks for first.

The same scan as tests/forever_audit.py (every game global, C_ field, event, setting, template, atlas and frame
method the add-on reaches for), checked against tests/retail_api.json.gz: the live retail client's names, made by
tests/make_forever_api.py with --retail from the live branches of BlizzardInterfaceResources and wow-ui-source.

Like the Forever audit, a guarded use (a name looked up before it is called, or read through a helper that
tolerates its absence) is still found. The names below are WoW: Forever's own, used on purpose and each guarded so
that retail, which lacks them, is not hurt; each says how. Any other name retail lacks fails the audit, and so does
an allowed name that is no longer used (the list stays true) or that retail has gained (no longer needed).
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import forever_audit as audit  # noqa: E402

audit.use_api("tests/retail_api.json.gz")

# WoW: Forever's own names: {name: why retail is not hurt}. A name is as the audit lists it.
FOREVER_ONLY = {
    # the swing timer (FantasyGlassUI/SwingTimer.lua): off on retail (ns.RETAIL_OFF), and its event is registered
    # through a pcall, its range check and swing type looked up before use
    "C_SwingTimer": "swing timer: off on retail (ns.RETAIL_OFF.swingTimer); looked up with type() first",
    "C_SwingTimer.IsTargetWithinSwingRange (as R)": "swing timer: off on retail; only called when R has it",
    "C_SwingTimer.EnableRangeCheck (as R)": "swing timer: off on retail; only called when R has it",
    "Enum.PlayerSwingType": "swing timer: off on retail; read as `Enum and Enum.PlayerSwingType`, type()-checked",
    "PLAYER_SWING": "swing timer: off on retail; registered through pcall; the self-check lists it as a client event",
    # Forever's classic-style windows: each read through _G and skipped when it is not a table
    "BankFramePurchaseButton": "the older bank's buy button, one candidate of several; IsVisible asked only when it is there",
    "CharacterFrameRightPaneHost": "Forever's character window; restyled only when _G has it",
    "PVPRankFrame": "Forever's PvP rank page; restyled only when _G has it",
    "LFGParentFrame": "Forever's group finder; restyled only when _G has it",
    "LFGParentFramePortrait": "Forever's group finder portrait; hidden only when _G has it",
}


def main():
    found, _ = audit.scan()
    print(f"Retail {audit.API['build']} (interface {audit.API.get('interface')}): {len(audit.files)} files checked")
    allowed_seen, fail = set(), False
    for kind, names in found.items():
        left = {n: locs for n, locs in names.items() if n not in FOREVER_ONLY}
        allowed_seen |= set(names) & set(FOREVER_ONLY)
        if left:
            fail = True
            print(f"\n{kind.replace('Forever', 'retail')}: {len(left)}")
            for name, locs in sorted(left.items()):
                print(f"  {name}   " + ", ".join(locs[:4]) + (f" (+{len(locs) - 4} more)" if len(locs) > 4 else ""))
    stale = sorted(set(FOREVER_ONLY) - allowed_seen)
    if stale:
        fail = True
        print("\nAllowed as WoW: Forever's own, but no longer found missing (take them off FOREVER_ONLY): " + ", ".join(stale))
    if fail:
        sys.exit(1)
    print(f"Everything else the add-on uses is in retail; {len(FOREVER_ONLY)} WoW: Forever names are used only behind a check:")
    for name, why in sorted(FOREVER_ONLY.items()):
        print(f"  {name}: {why}")
    sys.exit(0)


if __name__ == "__main__":
    main()
