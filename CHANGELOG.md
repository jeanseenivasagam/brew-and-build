# Changelog

All notable changes to **Brew & Build**, an unofficial mod for T3 Code, are documented in this file.

Versions read `v<T3 Code version>-mod.<number>`. Releases before `v0.1.15-mod.4` were private builds.

## v0.1.16-mod.2 (2026-12-13)

These changes apply to T3 Code 0.1.16.

### Features
- **Everything in one place.** Click the mug beside **Brew & Build** at the top of the sidebar, or press `Ctrl+K`, to see every feature with a line about it and jump straight to it. The name still goes home.
- The cheat sheet lists the send keys you have bound.

### Stability Fixes
- `Ctrl+Enter` no longer moves you to another thread while this one has background work or a held queue, or has only just finished a turn. It sends, stays, and says why (a dictated message stays without the note).
- The "Auto-Guard is off" shield turns Auto-Guard on when clicked.
- Screen readers hear Auto-Guard pauses and handoff progress, and the context meter can be reached with the keyboard.
- `Enter` submits in the Add Antigravity and Add DeepSeek account dialogs.
- The provider card in Settings is optimized by React Compiler again, so it redraws less.

## v0.1.16-mod.1 (2026-12-13)

Support for T3 Code 0.1.16, which clears the "0.1.16 on hold" notice, and fixes to the Usage page.

### Features
- Works with T3 Code 0.1.16. T3 Code 0.1.15 keeps working; its patch is unchanged, so the Usage fixes below arrive with the T3 Code update.
- The Usage page shows cache writes next to cached input, so the token totals add up.
- Cost by project follows the provider filter and your model aliases.

### Stability Fixes
- Cost by project no longer applies long-context prices to the added-up tokens of many turns, which priced Claude Haiku 5.5 five times too high.
- One-hour Claude cache writes are priced at the one-hour rate. This applies to turns run from now on; older turns did not record it.
- A turn that is still running, or that used no tokens, no longer marks a project cost as incomplete.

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
