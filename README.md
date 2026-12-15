<h1 align="center">
  <img src="docs/promo/hero.png" alt="Brew &amp; Build: an unofficial mod for T3 Code (Windows)" width="100%">
</h1>

<p align="center">
  <a href="https://github.com/jeanseenivasagam/brew-and-build/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/jeanseenivasagam/brew-and-build?style=flat-square&color=f59e0b&labelColor=1a1713&label=release"></a>
  <img alt="Windows 10 and 11" src="https://img.shields.io/badge/platform-Windows%2010%20%7C%2011-f59e0b?style=flat-square&labelColor=1a1713">
  <img alt="Works with T3 Code 0.1.16" src="https://img.shields.io/badge/T3%20Code-0.1.16-f59e0b?style=flat-square&labelColor=1a1713">
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/license-MIT-f59e0b?style=flat-square&labelColor=1a1713"></a>
</p>

<p align="center">
  See what your agent threads cost, and spend less.<br>
  <b>Brew &amp; Build</b> adds a live cache clock, a context meter, Auto-Guard, and per-project costs to <a href="https://github.com/pingdotgg/t3code">T3 Code</a>.
</p>

> [!IMPORTANT]
> Brew & Build is an **unofficial patch and overlay** for **T3 Code** by [T3 Tools, Inc.](https://t3.codes) and its contributors. It is **not** an official T3 Code release, **not** a fork of the T3 Code repository, and **not** endorsed or supported by T3 Tools. The installer rebuilds your own copy of T3 Code on your PC. See [CREDITS.md](CREDITS.md).

<br>

<p align="center">
  <a href="https://drive.google.com/file/d/1wcFP3ECgBA3TTmF67f-TwjNHgnbsfdmC/view?usp=sharing" title="Watch the 77-second tour">
    <img src="docs/promo/video-poster.jpg" alt="Play the 77-second Brew &amp; Build tour" width="860">
  </a>
  <br>
  <sub>▶ Watch the 77-second tour</sub>
</p>

<br>

## What you get

<p align="center">
  <img src="docs/promo/feature-telemetry.png" alt="The telemetry bar in three states: warm, last minute, expired" width="100%">
</p>

### Live telemetry
A cache countdown and a context meter sit right under the composer, so you can see a thread getting expensive before it does. [How it works →](docs/features.md#token-telemetry-bar)

<br>

<p align="center">
  <img src="docs/promo/feature-auto-guard.png" alt="Auto-Guard paused at the context limit, then a handoff ready to continue" width="100%">
</p>

### Auto-Guard
Pauses background work that no person started once the context or turn limit is passed. Your own messages are never paused. [Details →](docs/features.md#auto-guard)

<br>

<p align="center">
  <img src="docs/promo/feature-costs-quota.png" alt="Cost by project and the subscription quota popover" width="100%">
</p>

### Costs and quota
What each project and thread used, plus how much of your Claude or Antigravity limit is left and when it resets. [Costs →](docs/features.md#cost-by-project) · [Quota →](docs/features.md#subscription-quota)

<br>

<p align="center">
  <img src="docs/promo/feature-day-night.png" alt="Draft and Malt theme, split between night and day" width="100%">
</p>

### Draft & Malt, day or night
A warm light and dark theme with a one-click switch in the header. [Theme →](docs/features.md#draft--malt-theme)

<br>

<p align="center">
  <img src="docs/promo/feature-cheat-sheet.png" alt="The token-saving cheat sheet" width="100%">
</p>

### Cheat sheet
The info button on the bar says when to use `/clear`, Hand off, `/compact`, and rewind. It has tabs for Brew & Build, Claude Code and Antigravity, and marks commands that spend a lot with **High usage**. [Quick reference →](docs/features.md#thread-menu-and-quick-reference)

<br>

Also included:

- [Recover without AI](docs/features.md#recover-without-ai): when a turn stops, even at 0% quota, start a fresh thread from notes written on your PC.
- [Orchestrate a task](docs/features.md#orchestrate-a-task): a planner, a builder and an optional reviewer, with fallback accounts when one runs low.
- [A second Claude or Antigravity account](docs/features.md#more-accounts-and-models) without signing out of the first.

### Everything in one place

Click the mug beside **Brew & Build** at the top of the sidebar, or press `Ctrl+K`.

<!-- features:start -->
| Feature | What it does |
| --- | --- |
| [Telemetry bar](docs/features.md#token-telemetry-bar) | The readouts under the composer. |
| [Cache countdown and Nudge](docs/features.md#cache-countdown-and-nudge) | How long Claude's prompt cache stays warm. |
| [Context meter and handoff](docs/features.md#context-meter-and-handoff) | Carry a summary into a fresh thread. |
| [Cheat sheet](docs/features.md#thread-menu-and-quick-reference) | When to hand off, and what the keys do. |
| [Recover without AI](docs/features.md#recover-without-ai) | A fresh thread from local notes, even at 0% quota. |
| [Orchestrate a task](docs/features.md#orchestrate-a-task) | Plan, build and review across your accounts. |
| [Send shortcuts](docs/features.md#sending-while-the-ai-works) | Queue, steer, or send and move on. |
| [Auto-Guard](docs/features.md#auto-guard) | Pauses automated work past your limits. |
| [Subscription quota](docs/features.md#subscription-quota) | How much of your plan limit is left. |
| [Cost by project](docs/features.md#cost-by-project) | Tokens and cost per project and thread. |
| [More accounts and models](docs/features.md#more-accounts-and-models) | Add a second account without signing out. |
| [Draft & Malt theme](docs/features.md#draft--malt-theme) | Warm light and dark, one-click switch. |
| [Updates in the app](docs/features.md#updates-in-the-app) | You choose when to restart. |
<!-- features:end -->

## Quick install

**You need:** Windows 10 or 11, the official T3 Code desktop app, version [0.1.16](https://github.com/pingdotgg/t3code/releases/tag/v0.1.16) (0.1.15 still works), [Git for Windows](https://git-scm.com/download/win) (`winget install --id Git.Git -e`), and [Vite+](https://viteplus.dev) (`irm https://vite.plus/ps1 | iex`). Allow a few GB of disk space. Claude Code and the Antigravity CLI are optional; only their quota readouts need them.

1. Download **`BrewAndBuild-Setup.exe`** from the [latest release](https://github.com/jeanseenivasagam/brew-and-build/releases/latest).
2. Quit T3 Code, then run it. The program is not code-signed, so Windows may show **Windows protected your PC**: choose **More info → Run anyway**.
3. Click **Install**. The first build takes several minutes, then the mod opens by itself.

Later, open **Brew & Build (Mod)** from the Start Menu. Your official T3 Code stays as it was, and both use the same threads and projects.

<p align="center">
  <img src="docs/images/setup-welcome.png" alt="The setup window checking prerequisites" width="420">
</p>

Prefer a terminal, a zip, or an unattended install? See the [installation guide](docs/installation.md).

## Automatic updates

While the mod is open it checks this repository's latest GitHub release every few hours. A new version is downloaded and checked against the SHA-256 published with the release, then the mod asks before building it. **Nothing restarts until you choose Update & Restart.** If the swap fails, your previous version opens again. [How updates work →](docs/updates.md)

## Documentation

| Guide | Covers |
| --- | --- |
| [Installation](docs/installation.md) | Every way to install, what setup changes, silent mode, uninstall |
| [Features](docs/features.md) | What each feature does and how to use it |
| [Updates](docs/updates.md) | How updates arrive, how downloads are checked, "on hold" and "Build failed" |
| [Troubleshooting](docs/troubleshooting.md) | Common problems and the log file |
| [Screenshots](docs/snapshots.md) | Every picture, one for every feature and window |
| [Releasing](docs/releasing.md) | For maintainers |

<details>
<summary><b>The <code>t3-mod</code> command</b></summary>

<br>

Setup adds a `t3-mod` command. Open a new terminal to use it.

| Command | What it does |
| --- | --- |
| `t3-mod status` | Shows your T3 Code version and whether the mod is built and current |
| `t3-mod update` | Gets the latest release and rebuilds. Add `-Force` to rebuild anyway |
| `t3-mod updates` | Checks for a newer release now. `updates off` and `updates on` control checking |
| `t3-mod launch` | Opens the mod, as the Start Menu shortcut does |
| `t3-mod preflight` | Checks prerequisites and optional sign-ins without changing anything |
| `t3-mod uninstall` | Removes the mod. Your T3 Code and your data stay |

</details>

<details>
<summary><b>How it works</b></summary>

<br>

1. Reads the version and upstream commit your installed T3 Code was built from.
2. Downloads that source from `pingdotgg/t3code` and applies [the mod's patch](patches).
3. Builds the JavaScript bundles on your PC. No native code is compiled.
4. Copies your app to `%LOCALAPPDATA%\t3code-telemetry-mod\app` and puts the new bundles in the copy.

This repository contains no T3 Code binaries, logos, or icons. The mod adds no analytics or tracking of its own; "telemetry" means the readouts it shows you. T3 Code's own settings still apply.

</details>

## Reporting problems

Open an issue here, not in the T3 Code project. If the same problem happens in the official app, it belongs [upstream](https://github.com/pingdotgg/t3code).

## Credits and license

Built on [T3 Code](https://github.com/pingdotgg/t3code) by T3 Tools, Inc. and its contributors; see [CREDITS.md](CREDITS.md).

MIT, see [LICENSE](LICENSE). The patch modifies T3 Code source code, which is MIT licensed by T3 Tools Inc. "T3 Code" is a trademark of T3 Tools, Inc., used here only to say which app this mod works with. Not affiliated with or endorsed by T3 Tools.
