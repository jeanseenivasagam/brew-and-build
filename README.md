<h1 align="center">
  <img src="docs/promo/hero.png" alt="Brew &amp; Build: a Windows app for coding agents" width="100%">
</h1>

<p align="center">
  <a href="https://github.com/jeanseenivasagam/brew-and-build/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/jeanseenivasagam/brew-and-build?style=flat-square&color=f59e0b&labelColor=1a1713&label=release"></a>
  <img alt="Windows 11" src="https://img.shields.io/badge/platform-Windows%2011-f59e0b?style=flat-square&labelColor=1a1713">
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/license-MIT-f59e0b?style=flat-square&labelColor=1a1713"></a>
</p>

> [!IMPORTANT]
> **Brew & Build 1.1.0 and later is the official version.** Download [`BrewAndBuild-win-Setup.exe`](https://github.com/jeanseenivasagam/brew-and-build/releases/latest/download/BrewAndBuild-win-Setup.exe) and run it **once**. After that, updates download and install by themselves. You never need to download the `.exe` again.
>
> **The older `v0.1.16-mod.*` releases (the patch mod for T3 Code) are legacy and no longer maintained.** Moving from the mod? [Read this first](#coming-from-the-mod).

**Brew & Build is an unofficial fork based on T3 Code 0.1.18. It is not affiliated with, endorsed by, or maintained by T3 Tools, Inc.**

<p align="center">
  See what your agent threads cost, and spend less.<br>
  <b>Brew &amp; Build</b> is a Windows app for running coding agents, with a live cache clock, a context meter, Auto-Guard, and per-project costs.
</p>

<p align="center">
  <a href="docs/Brew-and-Build-Starter-Guide.pdf"><b>Starter Guide (PDF)</b></a>
</p>

## Install

**You need:** Windows 11 and at least one AI tool you are signed in to, such as Claude Code. [Git for Windows](https://git-scm.com/download/win) is recommended. You do **not** need T3 Code or any build tools.

1. Download [`BrewAndBuild-win-Setup.exe`](https://github.com/jeanseenivasagam/brew-and-build/releases/latest/download/BrewAndBuild-win-Setup.exe).
2. **Click it once, then wait.** The installer is large (about 330 MB) and not code-signed yet, so Windows Defender scans it first. Nothing may appear for up to 15 seconds. Do not click it a second time: two installers at once can get in each other's way.
3. If Windows shows **Windows protected your PC**, choose **More info**, then **Run anyway**.
4. It installs for your user only and opens the app when it finishes.

**Want to check the file first?** In PowerShell, in the folder you saved it to, run `Get-FileHash .\BrewAndBuild-win-Setup.exe`. The result must match the `BrewAndBuild-win-Setup.exe` line in `SHA256SUMS.txt` on the [release page](https://github.com/jeanseenivasagam/brew-and-build/releases/latest).

**You only do this once.** After that, updates download and install inside the app. You never need to run the `.exe` again.

If you use T3 Code, Brew & Build offers to copy your threads and settings on first start. See [Your data](#your-data).

## Updates

Brew & Build checks this repository's latest release when it starts and every hour after. A new version downloads in the background. Choose **Restart now**, or just close the app and it installs then. [More →](docs/updates.md)

## Your data

Brew & Build keeps its own data in `%USERPROFILE%\.brewandbuild`. On first start it offers to copy your T3 Code data there. Quit T3 Code first. The copy only reads `%USERPROFILE%\.t3`, so T3 Code keeps working as before. After the copy the two apps do not share new threads.

## Coming from the mod

The mod (`v0.1.16-mod.*`) does not update itself to this app. Move once:

1. Quit the mod's app.
2. Install Brew & Build as above, and let it copy your data on first start.
3. Optional: run `t3-mod uninstall` to remove the mod.

Keep `%USERPROFILE%\.t3`: extra accounts you added in the mod, and older worktrees, still live there.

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
  <img src="docs/promo/feature-costs-quota.png" alt="The Trends chart with cost by project per week, and the subscription quota popover with the pace in words" width="100%">
</p>

### Costs and quota
What each project, thread and question cost, and how long your agents worked. **Trends** shows how that changes by day, week, month or year, and you can search your projects and export them to Excel, PDF or CSV. The quota window shows where your Claude or Antigravity limit stands, when it resets, and whether you are using it too fast. [Costs →](docs/features.md#cost-by-project) · [Trends →](docs/features.md#trends) · [Quota →](docs/features.md#subscription-quota)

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
- [A second Claude, Antigravity, DeepSeek, or OpenCode account](docs/features.md#more-accounts-and-models) without signing out of the first, plus 1-click OpenCode install and browser sign-in.
- [Cross-Provider Orchestrator](docs/features.md#cross-provider-orchestrator): pair a Planner model with an Executor from any enabled provider, add an optional Reviewer model for read-only diff and test review, let the Planner resolve technical questions automatically (on by default), enforce server-side Reviewer caps and duplicate-loop guards with structured partial failure reports, preserve delegated task outcomes in Recover without AI, see on each message who did the work with working **Open thread** links for Executor and Reviewer handoffs, choose Auto or Always hand over, toggle it per thread in the model picker footer, and override any role per thread.
- [Your own API key](docs/features.md#use-an-api-key-instead-of-a-subscription) for OpenRouter, DeepSeek or Gemini. We have not tested these steps with a live key.
- [Gemini App](docs/features.md#gemini-app): use Google's Gemini web app in the right panel, with your own Google account. Send it a message with one click. Each thread keeps its own Gemini chat, and switching between the last two is instant.
- [Agent right panel access](docs/features.md#agent-right-panel-access): optional, off by default. Lets agents open files, diffs and other tabs beside the chat, and read terminal output. A second switch lets them [read the last reply in the thread's linked Gemini chat](docs/features.md#let-agents-read-gemini-replies).
- [Tools](docs/features.md#tools): add MCP servers for your agents to use.
- [Skills](docs/features.md#skills): see every skill your agents can find, edit your own skills, and switch off or safely recycle the ones you do not need.
- [Suggest next prompt fallback](docs/features.md#suggest-next-prompt-fallback): optional, off-by-default fallback using your configured Text generation model for providers without native prompt suggestions (such as Antigravity and DeepSeek ACP).
- [To-dos strip](docs/features.md#to-dos-strip): one line above the composer shows how far the agent is with its to-do list. Click it to see every step.
- [Text Polish](docs/features.md#text-polish): optional, off by default. Select text in the composer, right-click it and choose Polish to fix spelling, grammar and wording. You see the result before it replaces anything.
- [Quote a Thought](docs/features.md#quote-a-thought): cite part of the AI's thinking in your message, or ask about it in a side chat.
- [Side chats](docs/features.md#side-chats): ask something on the side, click an active thread row or its count pill to expand saved ones (newest created first), start one from `+ New side chat` or the thread right-click menu, rename them, and find them by title in sidebar search.
- [Connect your phone](docs/features.md#connect-your-phone) over your own Wi-Fi or Tailscale.

Click the mug beside **Brew & Build** at the top of the sidebar, or press `Ctrl+K` and type `Brew`, for the [full list](docs/features.md).

## Privacy

Brew & Build sends no usage analytics. The app still talks to the AI providers you sign in to, checks GitHub for updates and for the list of available models, and asks Google for the icons of websites linked in your threads. If you open Gemini App, it loads Google's Gemini website, and what you type there goes to Google.

## Documentation

| Guide | Covers |
| --- | --- |
| [Starter Guide (PDF)](docs/Brew-and-Build-Starter-Guide.pdf) | Install, daily use, and how to spend less |
| [Features](docs/features.md) | What each feature does and how to use it |
| [Updates](docs/updates.md) | How updates arrive and how to turn them off |
| [Troubleshooting](docs/troubleshooting.md) | Common problems and where the logs are |
| [Changelog](CHANGELOG.md) | What changed |

## Reporting problems

Open an issue here, not in the T3 Code project. If the same problem happens in T3 Code itself, it belongs [upstream](https://github.com/pingdotgg/t3code).

## Credits and license

Built from the [T3 Code](https://github.com/pingdotgg/t3code) source code by T3 Tools, Inc. and its contributors; see [CREDITS.md](CREDITS.md).

MIT, see [LICENSE](LICENSE). Portions Copyright (c) 2026 T3 Tools Inc. "T3 Code" is a trademark of T3 Tools, Inc., used here only to say what this app is built from.
