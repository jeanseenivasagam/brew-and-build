# Installation

Brew & Build is an unofficial mod for [T3 Code](https://github.com/pingdotgg/t3code). It needs the official app installed first and builds a patched copy of it.

## 1. Get the prerequisites

| Needed | How to get it |
| --- | --- |
| Windows 10 or 11 | |
| T3 Code 0.1.16 (0.1.15 still works) | [Release page](https://github.com/pingdotgg/t3code/releases/tag/v0.1.16) |
| Git for Windows | `winget install --id Git.Git -e` or [download](https://git-scm.com/download/win) |
| Vite+ (includes Node.js) | In PowerShell: `irm https://vite.plus/ps1 \| iex` |
| Free disk space | A few GB: about 1 GB for the patched copy, plus source and build tools |

Open a new window after installing Git or Vite+ so they are found.

| Optional | Used for |
| --- | --- |
| Claude Code, signed in (`claude auth login`) | The Claude quota readout |
| Antigravity CLI `agy`, signed in | The Antigravity quota readout |

Everything else works without them.

## 2. Install

Quit Brew & Build first if you already have it. It cannot be replaced while it is open.

### With the setup program

1. Download `BrewAndBuild-Setup.exe` from the [latest release](https://github.com/jeanseenivasagam/brew-and-build/releases/latest).
2. Quit T3 Code.
3. Run the setup program. It is not code-signed, so Windows SmartScreen may stop it: choose **More info → Run anyway**.

Setup checks your PC first. If something required is missing, it says what to run. Install it, then click **Check again**.

<img src="images/setup-missing.png" alt="Setup listing what to install" width="440">

Click **Install**. If T3 Code is still open, setup warns you that it will close it, which stops any task it is running. The first build takes several minutes.

<img src="images/setup-progress.png" alt="Setup showing build progress" width="440">

### From PowerShell

Download `BrewAndBuild-<version>.zip` from the latest release, unzip it, and run this in that folder:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1
```

Or clone the repository:

```powershell
git clone https://github.com/jeanseenivasagam/brew-and-build.git "$HOME\brew-and-build"
powershell -NoProfile -ExecutionPolicy Bypass -File "$HOME\brew-and-build\install.ps1"
```

`-ExecutionPolicy Bypass` applies to that one process. Your execution policy is not changed.

### Unattended

Both installers can run without a window. They print nothing, write to the [log](troubleshooting.md#the-log), and report success with the exit code (0 means installed).

Unattended installs never close an app for you. If the mod is open, the install fails at its last step.

```powershell
.\BrewAndBuild-Setup.exe --silent          # -Silent also works
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1 -Silent
```

To wait for the setup program in a script, use `Start-Process -Wait -PassThru` and read `ExitCode`.

### T3 Code in an unusual folder

Setup looks in `%LOCALAPPDATA%\Programs` and `Program Files`. Otherwise, point it at the folder:

```powershell
.\BrewAndBuild-Setup.exe --app "D:\Apps\T3 Code"
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1 -App "D:\Apps\T3 Code"
```

## 3. Open it

Use **Brew & Build (Mod)** in the Start Menu. You can pin it to the taskbar.

- **One at a time.** The mod and the official app share a window profile. Quit one before opening the other.
- **Same data.** Both use `~\.t3`, so your threads and projects appear in both. Settings that only the mod has are ignored by the official app.
- **Language.** New labels from the mod show in English until they are translated.

## What setup changes

| Change | Where |
| --- | --- |
| The mod, its source cache, patched app, and logs | `%LOCALAPPDATA%\t3code-telemetry-mod` |
| A Start Menu shortcut | **Brew & Build (Mod)** |
| The `t3-mod` command | Added to your user PATH |

Your installed T3 Code is only read. Adding a Claude account from inside the app creates a folder under `~\.t3\claude-profiles`.

## Uninstall

Quit the mod, then run one of:

```powershell
t3-mod uninstall
.\BrewAndBuild-Setup.exe --uninstall
```

This removes the folder, shortcut, and PATH entry above. The official app and your `~\.t3` data stay.
