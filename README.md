# Brew & Build

**An unofficial Windows mod for the [T3 Code](https://github.com/pingdotgg/t3code) desktop app** that shows what your agent threads cost, and helps you spend less.

> [!IMPORTANT]
> Brew & Build is built on **T3 Code** by [T3 Tools, Inc.](https://t3.codes) and its contributors. T3 Code is the app; this mod is a set of changes on top of it.
>
> It is **not** an official T3 Code release and **not** a fork of the T3 Code repository. It is a patch plus an installer that rebuilds your own copy of T3 Code on your PC. T3 Tools does not endorse or support it. See [CREDITS.md](CREDITS.md).

![Brew & Build in the dark Draft & Malt theme](docs/images/app-dark.png)

## What you get

| | |
| --- | --- |
| **[Token telemetry bar](docs/features.md#token-telemetry-bar)** | Prompt-cache countdown, context meter, quick effort switch, and a one-click handoff, under the composer |
| **[Auto-Guard](docs/features.md#auto-guard)** | Pauses background work before it runs up a large bill |
| **[Subscription quota](docs/features.md#subscription-quota)** | How much of your Claude or Antigravity limit is used, and when it resets |
| **[Cost by project](docs/features.md#cost-by-project)** | What each project and thread used, on the Usage page |
| **[More accounts](docs/features.md#more-accounts-and-models)** | Add a second Claude or Antigravity account without signing out of the first |
| **[Draft & Malt theme](docs/features.md#draft--malt-theme)** | A warm light and dark theme with a one-click switch |
| **[Automatic updates](docs/updates.md)** | New releases arrive by themselves; you choose when to restart |

![The telemetry bar](docs/images/telemetry-bar.png)

## Before you install

- Windows 10 or 11
- The official **T3 Code 0.1.15** desktop app ([download](https://github.com/pingdotgg/t3code/releases/tag/v0.1.15))
- [Git for Windows](https://git-scm.com/download/win): `winget install --id Git.Git -e`
- [Vite+](https://viteplus.dev), which T3 Code builds with and which provides Node.js: `irm https://vite.plus/ps1 | iex`
- A few GB of free disk space

Claude Code and the Antigravity CLI are optional. Only their quota readouts need them.

## Install

1. Download **`BrewAndBuild-Setup.exe`** from the [latest release](https://github.com/jeanseenivasagam/brew-and-build/releases/latest).
2. Quit T3 Code, then run it. The program is not code-signed, so Windows may show **Windows protected your PC**: choose **More info → Run anyway**.
3. Click **Install**. The first build takes several minutes, then the mod opens by itself.

Later, open **Brew & Build (Mod)** from the Start Menu. Your official T3 Code stays as it was, and both use the same threads and projects.

<img src="docs/images/setup-welcome.png" alt="The setup window checking prerequisites" width="440">

Prefer a terminal, a zip, or an unattended install? See the [installation guide](docs/installation.md).

## Documentation

| Guide | Covers |
| --- | --- |
| [Installation](docs/installation.md) | Every way to install, what setup changes, silent mode, uninstall |
| [Updates](docs/updates.md) | How updates arrive, how downloads are checked, "on hold" and "Build failed" |
| [Features](docs/features.md) | What each feature does and how to use it |
| [Troubleshooting](docs/troubleshooting.md) | Common problems and the log file |
| [Screenshots](docs/snapshots.md) | One picture for every feature |
| [Releasing](docs/releasing.md) | For maintainers |

## Commands

Setup adds a `t3-mod` command. Open a new terminal to use it.

| Command | What it does |
| --- | --- |
| `t3-mod status` | Shows your T3 Code version and whether the mod is built and current |
| `t3-mod update` | Gets the latest release and rebuilds. Add `-Force` to rebuild anyway |
| `t3-mod updates` | Checks for a newer release now. `updates off` and `updates on` control checking |
| `t3-mod launch` | Opens the mod, as the Start Menu shortcut does |
| `t3-mod preflight` | Checks prerequisites and optional sign-ins without changing anything |
| `t3-mod uninstall` | Removes the mod. Your T3 Code and your data stay |

## How it works

1. Reads the version and upstream commit your installed T3 Code was built from.
2. Downloads that source from `pingdotgg/t3code` and applies [the mod's patch](patches).
3. Builds the JavaScript bundles on your PC. No native code is compiled.
4. Copies your app to `%LOCALAPPDATA%\t3code-telemetry-mod\app` and puts the new bundles in the copy.

This repository contains no T3 Code binaries, logos, or icons. The mod adds no analytics or tracking of its own; "telemetry" means the readouts it shows you. T3 Code's own settings still apply.

## Reporting problems

Open an issue here, not in the T3 Code project. If the same problem happens in the official app, it belongs [upstream](https://github.com/pingdotgg/t3code).

## License

MIT, see [LICENSE](LICENSE). The patch modifies T3 Code source code, which is MIT licensed by T3 Tools Inc. "T3 Code" is a trademark of T3 Tools, Inc., used here only to say which app this mod works with.
