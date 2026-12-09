## Release checklist

The release workflow prints this list into its job summary, under the strict audit's table. Tick it before the
`[release]` or `[beta]` commit, not after.

### Before the commit

- [ ] `## Version:` is the same in all five TOCs and `ns.version` in `FantasyGlassUI/Core.lua` says it too
      (a release: `14.5.0`; a beta: `14.5.0-beta.1`, raised for each new beta). (15.0) Set it on release day only,
      with `python3 tools/set_version.py <version>`, never by hand.
- [ ] (15.0) A new minor version (`15.1.0`) was a beta for three days first: the workflow refuses the release until
      a `15.1.0-beta.N` tag is three days old (`.github/beta-first.sh`). `[no-beta]` in the message skips it for an
      urgent fix only; patch releases (`15.1.1`) need no beta.
- [ ] `RELEASE.md` holds this version's notes only (CurseForge shows it as the changelog), and
      `FantasyGlassUI/CHANGELOG.md` has the same entry at the top.
- [ ] Every new phrase is translated in `FantasyGlassUI_Locales/Locales.lua`, and the website was rebuilt after it.
- [ ] `python3 tests/fgui_dev/release_gate.py` passes, and `python3 tests/fgui_dev/strict_audits.py` passed on the
      commit (the workflow runs it again before tagging; the Windows audit runs on every push to a release branch).
- [ ] Logged in once on WoW Forever with the build: no error at login, `/fgui check` clean, `/fgui selftest` passes,
      `/fgui blocked` says none after a dungeon or a boss fight (`tests/fgui_dev/LIVE_CHECKLIST.md`).

### The commit

- [ ] A release: on `main`, `[release]` in the commit message.
- [ ] A beta: on `main`, a `beta/<name>` branch or a `release-<version>` branch, `[beta]` in the commit message.
      CurseForge files it as Beta (the packager reads "beta" in the tag) and the GitHub release is a prerelease.
- [ ] Never both `[release]` and `[beta]` in one message.

### After the run

- [ ] The GitHub release has the zip and `strict-audit.md` (the table below); a beta is marked as a prerelease.
- [ ] CurseForge shows the file with the right type (Release or Beta) and the notes from `RELEASE.md`.
- [ ] The website's changelog and the Discord post name the new version.
