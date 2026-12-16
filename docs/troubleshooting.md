# Troubleshooting

Start with:

```powershell
t3-mod status
t3-mod preflight
```

`status` shows what is installed and whether the mod is current. `preflight` checks the prerequisites and says what to run for anything missing. Neither changes anything.

## The log

```text
%LOCALAPPDATA%\t3code-telemetry-mod\update.log
```

Paste that line into File Explorer's address bar. Each build writes its steps there with how long they took. Read it before sharing it: it contains your Windows user name in file paths.

## Installing

**Windows protected your PC.** The setup program is not code-signed. Choose **More info → Run anyway**. To check the file first, compare `Get-FileHash .\BrewAndBuild-Setup.exe` with `SHA256SUMS.txt` on the release page.

**Git or Vite+ is "required" but I just installed it.** Open a new terminal, or close and reopen setup. Programs that were already open do not see new PATH entries.

**T3 Code was not found.** Install the official app first. If it is in an unusual folder, pass it with `--app` or `-App` ([details](installation.md#t3-code-in-an-unusual-folder)).

**"This release is made for 0.1.16, 0.1.15: update T3 Code first."** Update the official app, then run setup again.

**Setup could not finish.** Your T3 Code is unchanged. The window shows the last lines of the log; the full log is at the path above. Common causes are no internet connection, too little disk space, or antivirus holding a file. Run setup again after fixing the cause.

<img src="images/setup-error.png" alt="Setup reporting a failure" width="440">

**A silent install did nothing.** Check the exit code and the log.

## Opening

**"T3 Code is already open."** Quit the official app, including its tray icon, then open the mod again.

**"T3 Code was updated to ..."** The official app updated itself. Run `t3-mod update`.

**"The files of your installed T3 Code changed since the mod was built."** A repair, a reinstall, or another add-on that edits the app does this. Run `t3-mod update`. If you use other add-ons that change T3 Code, apply them first and rebuild the mod afterwards.

**Windows says t3-mod is not recognized.** Open a new terminal after installing.

## Updating

**On hold** or **Build failed** are explained in [Updates](updates.md#on-hold-and-build-failed).

**Build stalled** or **Build did not start.** The build printed nothing for two minutes (90 seconds before its first line), so the app stopped it. [The log](#the-log) names the step. Check your connection, then choose the button again or run `t3-mod update`.

**The update button says Waiting.** Another update task holds the build. It starts when that one ends. After a few minutes it gives up and says what held it.

**"Another update is still being prepared."** A background build is running. Wait for it to finish. If the message keeps coming back long after, a stuck build process is holding on: restart Windows and try again.

**"failed its SHA-256 check".** The download was damaged or does not match what was published. It was thrown away. It will be tried again later; if it keeps happening, open an issue.

## Features

**No telemetry bar.** Turn on **Settings → Threads → Token telemetry**. It is not on mobile.

**The countdown shows `--:--`.** No reply in this thread has reported its token use yet, so there is nothing to count from. It appears after a reply that does. Some providers never report it, and setting 5m or 60m does not change that.

**No quota shown.** Sign in with `claude auth login` or `agy`, then reopen the mod. Some organization plans have no personal limit to show.

**Background work stopped by itself.** That is probably [Auto-Guard](features.md#auto-guard). Click **Resume** in the composer.

## Starting over

```powershell
t3-mod uninstall
```

Then run setup again. Your official app and your threads are not touched.

Report problems with the mod in this repository, not to the T3 Code project. If the problem also happens in the official app, report it [upstream](https://github.com/pingdotgg/t3code).
