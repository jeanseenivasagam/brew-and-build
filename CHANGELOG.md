# Changelog

All notable changes to **Brew & Build**, an unofficial mod for T3 Code, are documented in this file.

Versions read `v<T3 Code version>-mod.<number>`. Releases before `v0.1.15-mod.4` were private builds.

## v0.1.15-mod.4 (2026-12-11)

First public release.

### Features
- Automatic updates from GitHub: the mod downloads new releases, checks their SHA-256, and offers Update & Restart.
- Friendlier setup: it says what to install when something is missing, with a Check again button.
- New `t3-mod updates` command to check now or turn automatic updates off and on.
- The setup program is now `BrewAndBuild-Setup.exe`.

### Stability Fixes
- A failed build now says it failed; only a patch that does not fit a newer T3 Code is shown as on hold.
- A release that changes only the mod's scripts is no longer skipped.
- A build that is waiting for another one is no longer reported as stalled.
- Unexpected script errors now give a reason and a failing exit code.
- `install.ps1 -Silent` works, and silent setup failures are written to `update.log`.
- Setup no longer reports a failure after a successful install on accounts whose temporary folder has a short (`JANEDO~1`) name, such as user names with a space.
- Only the T3 Code 0.1.15 patch ships. Update T3 Code first if you are on an older version.

## Earlier private builds

Versions from `v0.1.13` to `v0.1.15-mod.3` were not published. Between them they added the token telemetry bar, Auto-Guard, the subscription quota chip, one-click handoff, cost by project, extra Claude and Antigravity accounts, the Antigravity Orchestrator picker, the Draft & Malt theme, the in-app mod updater, and the Brew & Build name and icon.
