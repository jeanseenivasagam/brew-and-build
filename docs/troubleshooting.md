# Troubleshooting

## Installing

**Nothing happens after I double-click the installer.** Windows Defender is scanning the large, unsigned file first. This can take up to 15 seconds. Click it once and wait. If you click it again, a second installer starts, and it may show a message that Brew & Build is already installed. Close that message without choosing **Repair** and let the first installer finish.

**Windows protected your PC.** The installer is not code-signed yet. Choose **More info**, then **Run anyway**. To check the file first, compare `Get-FileHash .\BrewAndBuild-win-Setup.exe` with `SHA256SUMS.txt` on the release page.

**The installer stays on the Brew & Build picture for several minutes.** If part of the install failed, the message about it can be hidden behind that picture. End `BrewAndBuild-win-Setup.exe` in Task Manager, then run it again.

**It did not offer to copy my T3 Code data.** It asks only on first start, when `%USERPROFILE%\.t3` holds data and Brew & Build has none yet.

## Updates

**No update arrives.** Check that you can open the [latest release](https://github.com/jeanseenivasagam/brew-and-build/releases/latest), and that `T3CODE_DISABLE_AUTO_UPDATE` is not set. The app looks again every hour.

**The mod never offers version 1.1.** The legacy mod does not update to the standalone app. [Move once](../README.md#coming-from-the-mod).

## Features

**No telemetry bar.** Turn on **Settings → Threads → Token telemetry**.

**The countdown shows `--:--`.** No reply in this thread has reported its token use yet. Some providers never report it.

**No quota shown.** Sign in with `claude auth login` or `agy`, then reopen the app. Some organization plans have no personal limit to show.

**Background work stopped by itself.** That is probably [Auto-Guard](features.md#auto-guard). Click **Resume** in the composer.

## Logs

| What | Where |
| --- | --- |
| The app and its agents | `%USERPROFILE%\.brewandbuild\userdata\logs` |
| Installing and updating | `%LOCALAPPDATA%\velopack` |

Logs contain your Windows user name in file paths. Read them before you share them.

## Removing it

Uninstall **Brew & Build** in **Windows Settings → Apps**. Your data in `%USERPROFILE%\.brewandbuild` stays; delete that folder too if you want it gone.

**Removing a legacy `v0.1.16-mod.*` install manually.** From version `1.16.1`, standalone Brew & Build automatically removes leftover legacy `Brew & Build (Mod)` installs on startup. If you ever need to remove the legacy mod by hand, close **Brew & Build (Mod)** first, then run `t3-mod uninstall` in PowerShell (or delete `%LOCALAPPDATA%\t3code-telemetry-mod` and the `Brew & Build (Mod)` Start Menu shortcut). Keep `%USERPROFILE%\.brewandbuild` and `%USERPROFILE%\.t3` intact so your threads, worktrees, and added accounts stay safe.

Report problems in this repository, not to the T3 Code project. If the problem also happens in T3 Code, report it [upstream](https://github.com/pingdotgg/t3code).
