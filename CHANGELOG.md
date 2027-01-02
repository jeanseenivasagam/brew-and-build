# Changelog

All notable changes to **Brew & Build** are documented in this file.

Versions from 1.1.0 are the standalone app. Versions that read `v<T3 Code version>-mod.<number>` are the legacy patch mod, which is no longer maintained.

## 1.26.0 (2027-01-03)

### Added
- **1-click OpenCode Install and Sign-in.** In **Settings > Providers > OpenCode**, install `@opencode/cli` directly from the app when `opencode` is missing, and sign in or sign out using OpenCode's browser device flow (`opencode auth login opencode --method device`) without leaving Brew & Build.
- **Add OpenCode account with isolated profiles.** A new **+ Add OpenCode account** button in **Settings > Providers** creates a separate OpenCode account with its own `~/.brewandbuild/opencode-profiles/<slug>` XDG data, config, cache, and state folders, supporting either an optional `OPENCODE_API_KEY` or browser device sign-in.

## 1.25.0 (2027-01-02)

### Added
- **Server-side Cross-Provider Orchestrator guards.** Enforced the Reviewer call limit (max 2 per parent run: 1 technical tie-break and 1 QA review pass) and a repeated identical-delegation loop guard (blocking a 3rd identical non-retry call in the same run) in the server runtime rather than relying on prompt rules alone.
- **Structured partial reports on failed or stopped child tasks.** When an Executor or Reviewer child fails, is cancelled, or is interrupted before writing a final summary, the Planner now receives a bounded partial report listing the stop reason, error (if any), files changed, and last tool or test run instead of an empty summary.
- **Durable delegated task outcomes in Recover without AI.** Recovery packets now include a **Delegated tasks** section summarizing up to the last 6 app-owned Executor and Reviewer runs (status and clipped outcome), so finished or failed delegated work survives recovery and handoffs.

### Fixed
- **Restored Preparing update progress state.** Restored the `downloadPhase: "preparing"` update progress handling in `desktopUpdate.logic.ts` so the sidebar update pill shows **Preparing...** during local delta rebuilds.

## 1.24.1 (2027-01-02)

### Improved
- **Cleaner Cross-Provider Orchestrator footer.** Replaced the inline wrapped role row and summary paragraph with a compact, vertically stacked pipeline (`1 Planner`, `2 Executor`, and optional `3 Reviewer`) with aligned model pills, dynamic mode hints (`Larger jobs` in Auto, `All edits and builds` in Always), responsive narrow-popover wrapping, and a hover tooltip on the icon-only **Configure** button.
- **Clearer Auto vs. Always handoff modes.** Added themed hover tooltips directly on the **Auto** and **Always** buttons in the composer footer, aligned the group's ARIA label (`Handoff mode`), and added a **Handoff mode (per thread)** explanation row in **Settings > Providers > Orchestrator**.

## 1.24.0 (2027-01-02)

### Added
- **Optional Reviewer Model for the Cross-Provider Orchestrator.** In **Settings > Providers > Orchestrator**, choose a **Reviewer Model** to check the diff and test results without editing files, and to weigh in on complex code trade-offs. It is unset by default. Each task can call on it at most once for a technical tie-break and once for a QA review pass. You can override it for one thread in the model picker footer, and **Reset** returns it to your Settings default. If the Reviewer's provider is signed out or unavailable, Settings and the footer show a warning and sending is blocked until you fix it or clear the Reviewer.
- **Resolve technical questions automatically (on by default).** A new switch in **Settings > Providers > Orchestrator** lets the Planner answer routine and complex code questions itself and note key choices in its reply. It still asks you about design, look and feel, content, manual testing, final review and irreversible actions such as commits, pushes, releases, deletes, secrets and paid actions. Turn the switch off to send more questions to you.

### Improved
- **The Orchestrator status line shows Reviewer handoffs.** Each message can show a **Reviewer** line alongside the **Handed to** Executor line, or on its own when only the Reviewer was used. Both lines have a working **Open thread** link. A Reviewer on the same provider as the Executor is counted with the Executor line.

## 1.23.6 (2027-01-01)

### Fixed
- **Ultracode stays in the thread where you turn it on.** Starting a new thread, side chat, fork, delegated task (`delegate_task`), launched thread (`t3_thread_launch`), scheduled task (`schedule_task`) or remote delegation no longer carries Ultracode over unless it is part of your saved default model or requested in that task. Your chosen effort level is kept, and an old Ultracode effort level maps to Extra High with Ultracode on. Mobile-only draft, new-chat and side-chat paths are unchanged for now. (Upstream `pingdotgg/t3code#42447`, PR `#63879`.)

## 1.23.5 (2027-01-01)

### Improved
- **Running to-dos stand out.** In the To-dos strip above the composer and in the Tasks list in Thread details, each running step now has a tinted row, a bar on the left and bold text. Steps stay in the order your agent created them.
- **Text Polish in Usage.** A new **Text Polish** card under the totals shows how many polishes you ran (with any failures), the median and slowest time, and the model used. Tokens and cost say **Not reported** unless your provider reports them, and a very small cost reads **Under $0.01**. These calls stay out of thread and project totals. The app keeps the newest 500 calls in a small local log with no prompt text.

## 1.23.4 (2027-01-01)

### Fixed
- **The Polish progress bar no longer shows a scrollbar.** While it worked, its spinner was drawn too large and its turning corners made a thin scrollbar flicker beside **Cancel**. The spinner is now the right size.
- **Polish is quick again after a right-click.** Selecting text in the composer starts the model program in the background, as before 1.23.3, so **Polish** in the right-click menu does not wait for it to start. Nothing is shown or sent when you select.
- **A finished side chat's notification opens the side chat.** Clicking a "Thread completed" notification, or **Open thread** on its in-app popup, now takes you to the side chat itself, not to its main thread.

### Improved
- **Linking a Gemini chat is easier to find.** The bar above Gemini App now has a **Link chat** button (**Link Notebook** for a Notebook) whenever the open chat is not linked to the thread. Agents can read only a chat you have linked, so this is the step that lets Claude read it. On a narrow panel the **Linked chat** and **Last chat** buttons show only their icons so nothing is cut off.
- **Clearer message for the agent.** If no chat is linked, or only a Notebook is, the agent is now told exactly where to click instead of a general refusal.

## 1.23.3 (2026-12-31)

### Improved
- **Text Polish moves into the right-click menu.** Select text in the composer (or press `Ctrl+A`), right-click it and choose **Polish**, which sits above **Cut**. The floating Polish button no longer appears on selection in the desktop app. The menu item shows only when **Enable Text Polish** is on and some text is selected, and **Cut**, **Copy**, **Paste** and **Select All** work as before.
- **A clear progress bar.** After you choose **Polish**, the bar above the composer shows **Polishing...** with a **Cancel** button, then the result with **Replace**. `Enter` replaces, `Esc` cancels and `Ctrl+Z` undoes, as before.
- **Nothing starts until you open the menu.** The quick-start of the model program now happens when the right-click menu opens, not when you select text, so selecting text to copy it no longer starts a background program.
- **Settings text updated.** **Enable Text Polish** now tells you to right-click selected text, and searching Settings for "right-click" or "context menu" finds it.

### Notes
- In a web browser there is no native menu, so the Polish button still appears beside the selection there.

## 1.23.2 (2026-12-31)

### Improved
- **Side chats open in the main pane from the sidebar.** Click a saved side chat under its thread, or press `Enter` on it, and it takes the main pane. The top bar shows **Project / Main thread / Side chat**, and clicking the main thread's name takes you back. `Ctrl`-click (`Cmd` on a Mac) or middle-click opens it in the right panel beside the main thread, as before. The same applies to side chats found through sidebar search.
- **The open side chat is always visible.** Opening a side chat expands its thread's list in the sidebar, and only the side chat in the main pane is highlighted, even if another side chat has a tab open in the right panel.

### Notes
- Opening a side chat from the right panel's **Side chat** list or the `+` menu, from **New side chat**, or from a link in a message works as before. In **Settings**, **Open subagents and side chats in** still decides where those links go.

## 1.23.1 (2026-12-31)

### Improved
- **The Polish button is easier to see.** It is now a small amber pill with a wand and the word **Polish**, beside your selected text, in both the light and dark themes. It keeps its size while it works.
- **Text Polish also fixes clearly unclear wording.** Besides spelling, grammar and punctuation, it now rewords a phrase that is clearly contradictory or unclear, as little as possible. You still see every change in the preview card, and nothing is replaced until you click **Replace**.

## 1.23.0 (2026-12-31)

### Removed
- **The Superpowers skill pack is gone.** The opt-in **Built-in packs** card in **Settings > Tools > Skills** is removed. It was off by default, so most people see no change. If you had turned it on, its skills no longer show, and the app deletes the copied files from its data folder the next time it starts. Your own skills and your other plugins are not touched. An Antigravity `skills.json` that the app wrote for the pack is tidied the next time the app writes it; one you edited yourself is left alone.

### Notes
- The To-dos strip and the Claude to-do tools from 1.22.0 are unchanged. The text Brew & Build adds for them is about 80 tokens.

## 1.22.0 (2026-12-30)

### Added
- **See who did the work.** With the Cross-Provider Orchestrator on, each message shows one line: "Handed to" your Executor with its state and a button to open its thread, or "handled this itself" with the Planner's name.
- **Auto or Always hand over.** Choose per thread in the model picker. **Always** sends every job that changes files or runs a build to the Executor.

### Improved
- **A clear handoff rule.** The Planner hands over jobs that change two or more files, or that need both edits and a test or build. Before, "larger job" was left to the model to judge.
- **A short explanation at the switch** says which model does what.

### Fixed
- **The To-dos strip can appear with current Claude models.** Claude Code leaves out its to-do tools by default on newer models. Brew & Build now turns them on and asks for a list on longer jobs. The model still decides: in our tests Opus 5.6 kept a list and Sonnet 5.5 did not.
- **The Planner shown is the one that runs.** It could name your default from Settings while the thread used another model.

## 1.21.0 (2026-12-30)

### Added
- **To-dos strip above the composer.** When an agent keeps a to-do list, one line shows how far it is, for example "2 completed · 1 in progress · 2 pending". Click it to see every step. It remembers whether you left it open, and it goes away when the list is done. It reads data the app already has, so it uses no extra tokens. It needs an agent that reports a to-do list; DeepSeek does not report one yet.

### Improved
- **Clearer rules for the Cross-Provider Orchestrator.** The Planner is now told to hand over larger jobs whole with a short brief, do jobs of a few steps itself, review the result once and send work back at most once. These rules come before skills, so a skill should not start extra planners or reviewers unless you ask.
- **Text Polish stays clear of the to-do list.** Its bar now opens above anything docked on the composer.

### Fixed
- **Agent access switches in Settings > Browser now reach open threads.** Turning on **Agents can read Gemini replies** or **Agent right panel access** did nothing in a thread whose agent session was already open. It now works from your next message. If the agent still has background work running, it works once that is finished.

## 1.20.1 (2026-12-30)

### Improved
- **Text Polish is faster.** The model program now starts when the wand appears, so a click no longer waits for it. That step sends no text and uses no tokens. Each request is also much smaller.
- **Text Polish picks a fast model for you.** The model is now **Automatic**: Claude Sonnet at a low thinking level when Claude is signed in, or else the lightest model of another provider you use. A model you already chose in **Settings > Threads** stays as it is; reset it there to use Automatic.
- **New Text Polish bar.** The result now floats just above the composer in one slim line. Longer texts mark the changed words. `Enter` replaces, `Esc` cancels.
- **Code is never touched.** Code blocks, inline code, web links and Windows paths are not sent to the model, and are put back exactly as you wrote them.

### Fixed
- The Text Polish result no longer overlaps the edge of the composer.

## 1.20.0 (2026-12-30)

### Added
- **Text Polish (off by default).** Select text in the composer and click the wand to fix spelling, grammar and wording. You see the result before it replaces anything, and `Ctrl+Z` brings your own words back. Turn it on and choose its model in **Settings > Threads**. Nothing is sent until you click, and only the selected text is sent. See [Text Polish](docs/features.md#text-polish).

## 1.19.0 (2026-12-29)

### Added
- **Agents can read Gemini replies (off by default).** A new switch in **Settings > Browser** lets agents read the last question and reply in the Gemini chat linked to their thread, while that chat is open in the app. It also needs **Agent right panel access**. The reply is marked as untrusted and goes to the agent's AI provider. Agents cannot send, open or switch chats, or see your chat list, and agents doing delegated work are refused. Turning the switch off stops them at once, even in the middle of a turn.

## 1.18.0 (2026-12-29)

### Added
- **Agent right panel access (off by default).** A new switch in **Settings > Browser** lets agents see and arrange the right panel of their own thread: open a file at a line, the diff, a terminal, linked items, subagents, a side chat or a device, switch, close and reopen tabs, and maximize or restore the panel. They can also read the last lines of that thread's terminals. If you change the panel yourself, your choice wins and the agent has to look again first. Agents cannot type in a terminal, close a terminal or side chat, or use the Gemini App tab. Agents doing delegated work can look at the main thread's panel but not change it. Turning the switch off stops them at once, even in the middle of a turn.

### Improved
- **Fewer tokens with OpenCode 1.x.** OpenCode now starts with only the core app tools and loads the others when it needs them, instead of sending every tool description with each request.

## 1.17.0 (2026-12-28)

### Improved
- **Two-phase update progress pill (`Downloading` -> `Preparing...`).** Delta updates now show determinate transfer progress while downloading, then switch to an indeterminate **Preparing…** pill with a rotating icon ring (respecting `prefers-reduced-motion`) while Velopack rebuilds the package locally, instead of pausing on `Downloading 70%`. If a delta rebuild falls back to the full package, the pill latches back to unscaled determinate `Downloading N%`. Added a 20-minute HTTP timeout, a 5-minute progress-resetting inactivity watchdog, and a plain-language message if Velopack's `packages` lock is still held by a finishing update.
- **Calmer startup splash.** On slower cold starts, the splash screen keeps the clean Brew & Build logo for the first 5 seconds, then shows static **Connecting to environment** text without an anxious ticking stopwatch (reserving the elapsed counter for database migrations or stalls past 25 seconds).

### Fixed
- **Async, deferred legacy mod cleanup off the startup path.** Moved the one-time `Brew & Build (Mod)` cleanup out of `app.whenReady()` so it runs asynchronously 7 seconds after the main window finishes loading, uses async PowerShell and `fs.promises.rm` instead of blocking the main thread, skips the user `PATH` check on clean installs, and only writes its completion marker after full removal succeeds.

## 1.16.1 (2026-12-28)

### Fixed
- **Automatic cleanup of legacy patch-mod installs.** On startup, standalone Brew & Build now performs a one-time check for leftover legacy `Brew & Build (Mod)` installs (`%LOCALAPPDATA%\t3code-telemetry-mod`, legacy Start Menu or Desktop shortcuts, legacy `t3-mod` user `PATH` entries, and legacy mod uninstall entries) and removes them cleanly so users moving from `v0.1.16-mod.*` or updating from `1.16.0` do not end up with two Brew & Build installs side by side. If the legacy mod is still running, Brew & Build prompts you to close it first. Your data in `%USERPROFILE%\.brewandbuild` and `%USERPROFILE%\.t3` is never touched.

## 1.16.0 (2026-12-28)

### Added
- **Opt-in Suggest next prompt fallback.** Added an off-by-default **Use text generation model as fallback** switch directly below **Suggest next prompt** in **Settings > Threads** (reusing the **Text generation model** picker above it). When a provider does not send its own prompt suggestions (such as Antigravity or DeepSeek ACP), completed turns can ask your chosen text generation model using a bounded excerpt of the last exchange. Notes the extra lightweight model call per completed turn, cancels on new turns, and always yields when native provider suggestions arrive.

### Fixed
- **Compact sidebar update pill on wide sidebars.** The bottom update progress pill (`Downloading ...%`) and multi-machine update capsule now stay compact and right-aligned when widening the left sidebar instead of stretching across the entire footer, while still shrinking and truncating cleanly at narrow sidebar widths.
- **Skills and OpenSpec polish.** Guarded **Open folder** and **Open SKILL.md** in **Settings > Tools > Skills** so synthetic `acp://` and `skill://` rows only show **Copy path**, and blocked **Move to Recycle Bin** on real personal skill folders (such as `~/.agents/skills/*`) while a symlink in another personal root (such as `~/.claude/skills/*`) still points to them.

## 1.15.0 (2026-12-28)

### Added
- **Built-in pack: Superpowers (`obra/superpowers` v7.1.0, MIT) in Settings > Tools > Skills.** An opt-in, off-by-default skill pack (0 tokens when off) with 6 Core Markdown skills (`verification-before-completion`, `requesting-code-review`, `receiving-code-review`, `systematic-debugging`, `test-driven-development`, `writing-plans`) plus 4 optional higher-token skills in a collapsed section with explicit warnings (`brainstorming`, `executing-plans`, `diagnosing-superpowers`, `writing-skills`). Ships Markdown-only with zero scripts or hooks, never writes to `CLAUDE.md`, `AGENTS.md`, `GEMINI.md`, or user configs, stays read-only in the Skills list, and works on Claude Code and Antigravity (leaving custom Antigravity `skills.json` files untouched; not supported on DeepSeek ACP).
- **`+ New side chat` in the sidebar and thread context menu.** Expanded threads in the sidebar now show a subtle **`+ New side chat`** button row aligned with the nested guide line that selects the parent thread and opens a fresh side chat in the right panel. Threads with no saved side chats yet also include a **New side chat** option in the thread right-click menu.

### Fixed
- **Cross-Provider Orchestrator on unprobed ACP models.** Fixed `delegate_task` failing with option validation errors when targeting unprobed ACP models whose per-model descriptors have not been probed yet (such as Antigravity Neon -> Helium with `thought_level`, or DeepSeek ACP models with `reasoning_effort`).
- **Effort and thinking level formatting in Orchestrator labels.** Orchestrator labels and routing directives now recognize and display `thought_level`, `reasoning_effort`, and `Extra High` (`xhigh`) cleanly alongside `reasoningEffort`.

## 1.14.0 (2026-12-27)

### Added
- **Built from T3 Code 0.1.18.** Brings in more than 2,000 upstream updates and fixes:
  - **Claude Opus 5.6 and Sonnet 5.6**, with Claude Opus 5.6 as the default Claude model.
  - **Built-in GitHub Copilot** (off by default), with native fork/rewind, plan limits, historical usage, and `overageAllowed` respected in Brew & Build quota chips so overage-allowed windows at 100% are not treated as exhausted.
  - **Redesigned Provider settings**, keeping Brew & Build's **Refresh models** button and custom Antigravity model support.
  - **On-demand MCP servers** (MCP command servers start on first use), **chat file link dialog** with inline editing, **copy file to clipboard**, **composer `/secret`** for masked values or 1Password references, and optional **Keep running in tray (beta)** (off by default under **Settings > Labs**; **Restart now** and tray **Quit** still install pending updates).
- **Click an active thread row to toggle side chats.** Clicking an already-selected thread row with saved side chats now expands or collapses its nested list. Clicking an inactive row selects it without collapsing an already-expanded list, and the count pill still toggles any row without switching threads. `Ctrl+Click`, `Shift+Click`, right-click, drag-and-drop, and `Ctrl+1..9` jump shortcuts work as before.

### Changed
- **Stable creation-time sorting for side chats.** Nested sidebar side chats, sidebar search matches, and **Saved side chats** menus now sort by creation time (`createdAt`, newest created first) with matching relative timestamps, so switching between side chats no longer reshuffles the list.
- **Privacy and branding kept clean on 0.1.18.** Upstream tiered telemetry stays switched off (no-op stubs, no crash/trace reporting, and no Telemetry settings panel), and T3 Code Wrapped 2026 entry points (including `/wrapped`) are removed.
- **Cheat Sheet and provider docs updates.** Added brief notes for Gemini Helium's four thinking levels (`Low`, `Medium`, `High`, `Extra / xhigh`), Claude Opus/Sonnet 5.6 always-on adaptive thinking billing as output tokens, and the February 16, 2027 Claude Auto mode custom-router requirement.

### Fixed
- **Antigravity Gemini Helium and Extra thinking cost lookup.** `antigravityUsageReader` now recognizes `gemini-helium` as a concrete model and strips `-xhigh`, `-extra-high`, and `-extra` suffixes so LiteLLM pricing resolves accurately for Helium, Neon, and Hydrogen at Extra High thinking.

## 1.13.1 (2026-12-27)

### Removed
- **Chatbox companion (`busy-clawd`).** Removed the animated chatbox companion and its Wardrobe setting introduced in `1.13.0` to keep Brew & Build lean and focused.

## 1.13.0 (2026-12-27)

### Added
- **Chatbox companion (`busy-clawd`).** An animated pixel companion now sits on the top-right edge of the chat composer and reacts live to what the active agent is doing across every configured provider (Claude, Antigravity/Gemini, Codex, DeepSeek, OpenRouter, and others): thinking, running commands, editing diffs, reading/searching, web browsing, writing replies, compacting, waiting, errors, celebration hops on completion, resting after quiet time, 26 rotating idle quirks, click smile/wave reactions, and up to 5 mini subagent helpers. Powered by [samyin999/busy-clawd](https://github.com/samyin999/busy-clawd) (MIT license for code; the Clawd character belongs to Anthropic).
- **Companion Wardrobe picker (23 outfits).** Toggle the companion on or off and choose from `Auto (seasonal)` (plain most of the year, Santa hat in December), `Classic (no outfit)`, or 21 themed full-crew outfits (dressing both Clawd and all 5 mini helpers) under **Settings > Appearance** (also indexed in Settings search).
- **Theme calibration and low overhead.** Crisp inline pixel SVG tuned for both Draft & Malt dark and light themes, zero network calls, zero AI token cost, automatic hiding on narrow panes, mobile collapsed composers, active stash badges, or attached banners, and automatic pausing when hidden or when `prefers-reduced-motion` is enabled.

## 1.12.0 (2026-12-26)

### Added
- **Cross-Provider Orchestrator.** Pair a stronger **Orchestrator Model** (Planner) with a faster **Executor Model** from any enabled provider (Claude, Antigravity/Gemini, Codex, DeepSeek, OpenRouter, and other configured providers). Configure defaults under **Settings > Providers > Orchestrator** (also reachable from Settings search, `Ctrl+K`, or **Configure** in the model picker).
- **Per-thread toggle and overrides in the model picker.** Turn **Cross-Provider Orchestrator** on or off per thread from the model picker footer, inspect the active `Planner -> Executor` pair, and override either model for that thread without changing your Settings defaults. Antigravity's built-in **Orchestrator** row stays separate and untouched.
- **Hidden Planner-to-Executor routing.** When active, the server injects routing instructions behind the scenes so visible chat bubbles stay clean and the Planner delegates work to the chosen Executor in the same workspace via `delegate_task`.
- **Signed-out and missing provider guard.** If the chosen Planner or Executor provider is signed out, disabled, missing, or unavailable, Settings and the model picker footer warn you and sending is blocked instead of silently falling back to another model.

## 1.11.0 (2026-12-26)

### Added
- **Side chats in the sidebar.** Threads with saved side chats now show a small chat icon and count on row 3 of the card (or right before the time on settled rows). Threads without side chats look the same as before. Click the count to expand a nested list with a guide line, newest opened first, 5 rows plus **Show N more**, with the open side chat highlighted. Which lists you leave open is remembered after a restart.
- **One click to open a side chat.** Click a side chat in the sidebar (or press `Enter` with the keyboard) to select its main thread and open the side chat in the right panel.
- **Find side chats in sidebar search.** Matching side chat titles appear nested under their main thread, even when the main thread's own title does not match.
- **Rename a side chat.** Right-click a side chat in the sidebar and choose **Rename**, double-click it, or press `F2`. You can also rename from the side chat header with the pencil button or by double-clicking the title. The new title updates across the sidebar, tab, **Saved side chats**, and sidebar search.

### Changed
- **Clearer side chat menus.** **Side chat** in **Open a surface** now shows a `v` arrow when saved side chats exist, and **Saved side chats** marks tabs that are already open with a muted **Open** label.

## 1.10.3 (2026-12-26)

### Added
- **More than 10 images in one Gemini message.** Gemini takes 10 files per message. When a message has more images than Gemini has room for, the app now combines them into numbered sheets, in order, and adds those. The sheets share all the free places, so each image stays as large as possible. A note says how many images went into how many sheets.
- **PDFs go along.** PDFs on a message are now added to Gemini's box too, up to 32 MB each. Other files still get a **Download** button.

### Changed
- **Smaller app.** Files that the app never uses are left out of the package.

## 1.10.2 (2026-12-25)

### Added
- **Instant switching between two Gemini chats.** The app now keeps up to two Gemini pages open: the one you see and the one you used before it. Going back to a thread whose chat is still open shows it at once, without loading Gemini again.
- **Drafts and replies wait in their own page.** An unsent draft, attached files or a running reply stay with their thread while you use Gemini in another one. The app never reuses or closes such a page by itself.
- **Easy on memory.** A second page opens only when you need it. It closes after 10 minutes without use, or about a minute after Gemini leaves the screen.

### Changed
- **The star is stricter about threads.** It now also asks where a message should go when Gemini shows a chat that another thread opened, even if that chat was never linked. It no longer adds a message to another thread's unsent draft in a new chat.
- **A send stays with its page.** If Gemini moves to another chat before the message is in, the app stops and copies your text to the clipboard.
- **The star waits only for its own chat.** A reply running in another thread's Gemini page no longer blocks it.

## 1.10.1 (2026-12-25)

### Added
- **Gemini follows your threads.** When you switch to another thread with Gemini App open, Gemini goes to that thread's linked chat. If you never linked one, it goes back to the chat you last opened while that thread showed Gemini. A thread that never opened a chat leaves the page as it is.
- **Nothing gets lost on a switch.** Gemini stays where it is while it is replying, or while its box holds unsent text or attached files. **Linked chat** or **Last chat** in the bar above the page then takes you to the thread's own chat.
- **Up to 10 files per Gemini message.** That is Gemini's own limit. If a message has more images, the first ones go along and a note offers the rest as a download, for a follow-up message.

### Changed
- **One Download all button.** When more than four files need adding by hand, the note shows one button instead of one for each file.

### Fixed
- **Files attached in Gemini now count as a draft.** Clicking the star no longer mixes a message with files you had already added there, and auto-send leaves them alone.

### Removed
- **Orchestrator.** The button under the composer, the **Orchestrate a task** window, its settings and its workflow are gone, along with the Windows notifications for workflow runs. T3 Code's own Workflows are still there under **Settings > Labs**, and **Back to threads** still takes you out of them. **Antigravity Orchestrator** in the model picker is a different feature and stays.

## 1.10.0 (2026-12-25)

### Added
- **Send a message to Gemini.** Click the star under any message. Gemini App opens, the message goes into Gemini's box, and you press Send. If the text cannot be filled in completely, the app copies it to your clipboard and tells you.
- **Images go along.** Images on a message are added to Gemini too. For videos, PDFs and other files, a note offers a **Download** button for each one, so you can add them by hand.
- **One Gemini chat for each thread.** A thread remembers its own Gemini chat or Notebook. In Gemini App's `...` menu you can choose **Link this chat**, **Open linked chat** or **Unlink**. Deleting a thread also removes its link.
- **Checks before anything is filled in.** The app never overwrites a draft in Gemini. It asks first if the open chat belongs to another thread, or if the message looks like it contains a password or key. It waits while Gemini is replying.
- **Auto-send, off by default.** Hold `Shift` and click the star, or turn on **Auto-send messages to Gemini** in **Settings > Browser > Gemini App**. It sends text only, and only into a new chat or the chat linked to the thread.

### Fixed
- **Buttons under messages stayed invisible.** On some PCs, Copy, Fork, Reply and the time did not appear when you pointed at a message. They are now always faintly visible and brighten when you point at the message.

## 1.9.1 (2026-12-24)

### Added
- **Find your side chats again.** **Side chat (S)** now lists the side chats saved in the thread, the last opened first, with **New side chat** on top. It works the same in **Open a surface** and in the `+` menu of the right panel. If the thread has no saved side chats, `S` still starts one at once. If it has some, press `S` twice for a new one.
- **A note when you close a side chat.** It says that the side chat is saved, and **Reopen** brings it back. A side chat without any messages still closes without a note and is not kept.

### Changed
- **Clearer buttons.** Pointing at `x` on a side chat says which thread it stays saved under. Pointing at the trash icon says **Delete side chat**.
- **Deleting a side chat with the trash icon always asks first**, even when **Delete confirmation** is off in **Settings > General**.

## 1.9.0 (2026-12-24)

### Added
- **Gemini App in the right panel.** Use Google's own Gemini web app beside your work. It sits directly below **Browser**, and `G` opens it while the panel's list is showing. Sign in with your own Google account. It uses no API key, and it is in the desktop app only.
- **One Gemini page that stays put.** The same page stays open when you switch tabs or threads, and you stay signed in after a restart. The bar above it has **New chat**, **Reload**, **Open in browser** and **Clear session**, which asks first.
- **Its own sign-in.** Gemini App keeps its cookies apart from **Browser**. If you would rather sign in once for both, turn on **Share Browser's cookies with Gemini App** in **Settings > Browser > Gemini App**. Agents that use Browser can then reach the same Google account, so it is off by default.
- **A switch to hide it.** Turn off **Show Gemini App** in the same place if you do not want it. You stay signed in for when you turn it back on.

## 1.8.0 (2026-12-24)

### Added
- **Edit a skill in the app.** In **Settings > Tools > Skills**, open one of your own skills or a project's skill and choose **Edit** to change its `SKILL.md`. If the file changed on disk after you opened it, the app warns you and does not overwrite it.
- **Move a skill to the Recycle Bin.** In the desktop app, you can remove a skill you keep in one of the standard skill folders in your Windows user folder. The app shows the exact folder and asks first. If the Recycle Bin is not available, nothing is deleted. Project, linked, built-in, plugin and synced skills cannot be removed here, and neither can skills in extra account folders.
- **Search projects.** Find a project by name in **Usage > Breakdown > Project**. `Escape` clears the search first.

### Changed
- **A clearer export window.** **Export all** and **Export project** now open a small form. Pick a **Format** (CSV, Excel or PDF) and what to **Split by** (day, week, month or year), then press one button that says what you get, such as **Export Excel**. In a web browser or on a phone, the PDF button says **Print PDF**. Your choices stay until you close Usage.
- **Export all still saves every project** while you search, so time spent on several projects at once is counted correctly. A note in the form says so.

### Fixed
- **Missing prices for some Gemini models.** Models with `-tiered` in their name, and models that the price list knows under another name, now show a cost. This includes past work, so your totals may go up.

## 1.7.0 (2026-12-24)

### Added
- **Trends in Usage.** A new chart shows how cost, tokens, active time and agent runtime change by day, week, month or year. Bars are stacked by your top five projects. Cost and tokens can also be stacked by provider. Point at a bar, or use the arrow keys, to read its numbers.
- **Four quick answers above the chart.** Your top project, how much of your input came from the cache, about how much the cache saved you, and your active time.
- **Excel export.** Save one project or all of them as an `.xlsx` workbook with three sheets: a summary, cost and tokens by model, and time worked. Dates, money and hours are real values, so you can sort and add them up.
- **PDF export.** Save a report with totals, a cost chart and tables, ready to print or send. In a web browser or on a phone, the print window opens instead, where you can save it as a PDF.

### Changed
- **A clearer restart message.** After **Restart now**, the app says that the window will close and that Brew & Build opens again by itself, usually within 30 seconds. The message stays up long enough to read. It replaces a bar that always said 10%.

## 1.6.0 (2026-12-24)

### Added
- **Cost per question.** Open a thread in **Usage > Project** to see each message it ran, newest first, with its tokens, runtime, cost and share of the table's total. Messages sent by another agent or a schedule are marked.
- **Usage by day, week, month or year.** Split each project by period, and look back over **1 year** or **All time**.
- **CSV export.** Save one project or all of them, by day, week, month or year, and open the file in Excel or another spreadsheet app.
- **Agent runtime beside Cost.** Each project and thread shows how long its agents worked. Runs that overlap count once per project.
- **Sorting for projects and threads.** Sort by cost, date or name, in either direction.
- **Quote a Thought.** Select text in an AI **Thought** block, then choose **Cite** to add it to your message or **Ask in side chat** to ask about it.
- **Skills list.** **Settings > Tools > Skills** shows the skills your agents can find. Search and filter them, read the full description, open the folder, and switch a skill off where the agent allows it. It is in `Ctrl+K` too.
- **Guide: connect your phone.** [Features](docs/features.md#connect-your-phone) explains how to pair a phone over your own Wi-Fi or Tailscale, without T3 Connect.

### Changed
- **Long time ranges say what they cover.** The totals at the top of Usage come from your agents' logs and reach back up to 92 days. The Project list keeps everything recorded in Brew & Build threads. A note on the page says so.

### Fixed
- **Tailscale HTTPS pairing links open the app.** In a browser they led to a page that does not exist.
- **New installs get their own machine ID** when they copy T3 Code data, so a phone can save both apps. Existing installs keep the ID they have. If your phone says this PC is already saved, see [Connect your phone](docs/features.md#connect-your-phone).

## 1.5.0 (2026-12-23)

### Added
- **Orchestrator settings.** Choose who plans, builds and reviews once, in **Settings > Threads > Orchestrator**, with fallback accounts and the quota floor. Choices you already saved are kept.
- **Orchestrator button on the telemetry bar.** Start a run without opening a menu. The Thread menu and `Ctrl+K` still work.
- **A way back to a running task.** While a workflow run is working or waiting for you, the button shows it, such as **Orchestrator: Step 4** or **Orchestrator: Needs you**. Click it from any thread that has started to open the run.
- **Back to threads** button in Workflows.
- **Tools in `Ctrl+K`.** The Tools page, where you add MCP servers, is now in the feature list, in the Settings sidebar and in the settings search. Before, it stayed hidden until a server was set up.
- **Guide: use an API key.** [Features](docs/features.md#use-an-api-key-instead-of-a-subscription) explains how to use OpenRouter, DeepSeek or Gemini with your own key. We have not tested these steps with a live key.

### Changed
- **A smaller Orchestrate window.** It now asks only for the task and shows your saved choices on one line, with a link to change them.

### Fixed
- **Signed-out fallback accounts are no longer lost.** They stay in your Orchestrator list, marked as signed out, and are skipped until you sign in again.

## 1.4.0 (2026-12-23)

### Added
- **Decision cards.** When an orchestrated task reaches a choice that is yours to make, the builder is told to stop and ask instead of guessing. The card shows two or three options with their trade-offs and marks one as **Recommended**. You can also pick **Something else** and type your own answer. The run waits until you choose.
- **Run alerts.** Brew & Build tells you when a workflow run needs an answer, finishes, ends early or pauses. Click the alert to open that run. **Needs you** appears only when the run cannot go on without you. A pause that tries again by itself says **Run paused**. Alerts follow your existing notification settings and use no AI.
- **Quota pace in words.** Each limit in the **Subscription quota** window now says whether you have room to spare, are about on pace, or are running fast. When you are running fast, it can also show about when the limit runs out. That time is always marked as an estimate.

### Changed
- **Step pills in Workflows.** The list now says **Step 7** while a run is going and **19 steps** once it has ended. This replaces a row of small dots that overlapped.
- **Plainer finish summaries.** An orchestrated task now ends with **What changed**, **What was checked** and **What needs you**, in short points. Notes from the reviewer are listed as optional.

## 1.3.0 (2026-12-22)

Now built from T3 Code 0.1.17 (it was 0.1.16), with more than 2,000 fixes and speed-ups from the T3 Code project.

**Before you update:** the first start upgrades your thread database, and 1.2.5 may not be able to read it afterwards. If you want a way back, close the app and copy `%USERPROFILE%\.brewandbuild` somewhere safe first.

### Added
- **Fork from the message box.** Type `/fork` to start a new thread from the last finished reply.
- **Record audio** in the message box, for models that can listen to it.
- **Safer pasted keys.** When you paste text with API keys in it, the app can store them in a private file, one by one or all together, instead of sending them in your message.
- **Pick a GitHub account** per owner or repository when you are signed in to more than one.
- **Broadcast mode (beta)** hides sensitive details while you share your screen. It is in **Settings > Labs**.
- **Database upgrade progress** on the start screen, if an upgrade takes a while.

### Changed
- **Claude in Chrome stays off unless you ask for it.** T3 Code 0.1.17 can turn it on by itself when the Chrome extension is installed. Brew & Build does not, so agents never use your signed-in browser on their own. To turn it on, add `--chrome` to the launch arguments of a Claude provider in **Settings > Providers**.
- **Usage limits in the thread details** are grouped by provider, and each group folds away.

### Removed
- The last parts of the old mod updater. The app's own updates, the progress ring and **Restart now** work as before.

## 1.2.5 (2026-12-22)

### Fixed
- **No more Windows progress window when an update is waiting.** If an update is waiting when Brew & Build starts, it now installs quietly and then the app opens. If you reopen the app within a few seconds of closing it, you may need to open it once more when the update finishes. This takes effect for updates after 1.2.5.
- **Opening the app a second time no longer risks closing the running window.** A waiting update is only installed at startup when no other copy of Brew & Build is open.
- **Earlier providers show as whole icons in the sidebar.** When a thread was handed from one provider to another, the earlier provider was cut down to a thin grey sliver beside the current icon. It is now a complete grey icon.

## 1.2.4 (2026-12-22)

### Added
- **Paste original.** When a long paste turns into a `pasted-text.txt` attachment, a **Paste original** button beside it puts the full text back in the message box so you can edit it. Ctrl+Z brings the attachment back. The button is hidden after an app restart and for text over 120,000 bytes.

### Changed
- **Long pastes collapse sooner.** Pasted text of 4 KB or more now becomes an attachment (it was 32 KB). Use Ctrl+Shift+V to paste it inline instead.
- **Pasted images stay in the thumbnail row.** Pasting an image after typing no longer also adds an `image.png` chip inside your text. Other files keep their chips.

## 1.2.3 (2026-12-19)

### Fixed
- **Google sign-in works inside the Browser panel again.** Gmail, other Google services and "Continue with Google" windows on other sites (such as VirusTotal) now sign in right in the panel instead of sending you to your default browser. WhatsApp Web and Cloudflare checks keep working.
- Opening Gmail in the Browser panel no longer shows a `PreviewOperationError`.

### Added
- If Google ever refuses a sign-in inside the Browser panel, a notice offers an **Open in browser** button. Nothing opens unless you click it.

## 1.2.2 (2026-12-19)

### Fixed
- Google sign-in from the Browser panel now also works on sites that open a sign-in window first (such as VirusTotal): the window closes and the page you were on opens in your default browser. The notice stays on screen longer.
- The download ring on the update button fits inside the button and no longer touches the progress bar.

## 1.2.1 (2026-12-18)

### Fixed
- **Google sign-in from the Browser panel.** Google refuses sign-in inside apps, so a page in the Browser panel that asks for a Google sign-in now opens in your default browser, with a short notice. Sign in there to continue. Pop-up windows from the Browser panel also no longer show a menu bar.

### Changed
- **Every release is scanned on VirusTotal before it is published.** The installer of each new release is uploaded to VirusTotal automatically, and the release is held back if Microsoft or another major engine flags it.

## 1.2.0 (2026-12-18)

The first release that arrives as a small delta update.

### Added
- **Active time and Agent runtime on the Usage page.** **Totals** now shows **Active time**: your prompts, approvals and stops, plus the reading in between, while no idle gap is over 15 minutes. **Agent runtime** is the time agents spent working, counted separately. The projects table has a **Time** column, and opening a project or thread shows its Active time, Agent runtime and **Session span**. Covers Brew & Build threads only.

### Changed
- **Much smaller updates.** Updating from 1.1.1 to 1.2.0 downloads only what changed instead of the full package of about 325 MB. Anyone on an older version, such as 1.1.0, gets the full package automatically.

## 1.1.1 (2026-12-17)

A small maintenance release. It is also the first update that arrives inside the app from 1.1.0.

### Changed
- **Clearer file details.** `BrewAndBuild.exe` and the process monitor now show **Brew & Build** and the version in Properties, Details and Task Manager.
- **A slightly smaller install.** Removed `elevate.exe`, a leftover helper nothing in the app calls, and two unused copies of the process monitor.
- **First install note.** The README, the troubleshooting page and the Starter Guide now say to click the installer once and wait up to 15 seconds while Windows scans it.

## 1.1.0 (2026-12-16)

The first standalone release, and the official version of Brew & Build. Built from T3 Code 0.1.16.

### Changed
- **One installer.** Run `BrewAndBuild-win-Setup.exe` once. You no longer need T3 Code, Git or Vite+ to install, and nothing is built on your PC.
- **Automatic updates.** New versions download in the background and install on **Restart now** or when you close the app.
- **Its own data folder,** `%USERPROFILE%\.brewandbuild`, with a one-time copy of your T3 Code data on first start. `%USERPROFILE%\.t3` is only read.
- **Its own name, icons and command** (`brewandbuild`).

### Removed
- Usage analytics. The app sends none.
- T3 Connect, WSL and SSH remote environments.
- The patch installer and the `t3-mod` command.

## v0.1.16-mod.5 (2026-12-16)

These changes apply to T3 Code 0.1.16. T3 Code 0.1.15 keeps working; its patch is unchanged, so the app changes below arrive with the T3 Code update.

### Features
- **Match provider display is on by default:** Claude limits read as % used and Antigravity limits as % left. It is turned on for everyone, including anyone who switched it off in mod.4. Turn it off in **Settings → General → Display** to choose one reading with **Show usage consumed**.
- **A clearer Subscription quota popover:** each limit has its name, the clock time it resets and its percentage over a full-width bar.
- **Quota bars in that popover turn amber from 75% used**, and red from 90% used.
- **Faster rebuilds after an update:** two steps that changed nothing you see are skipped.
- **A build log that shows where time goes:** `update.log` records each step with its duration, and the end of the output when a step fails.

### Stability Fixes
- The update button says **Waiting…** while another update task runs, and no longer claims to be building.
- A build that never starts is stopped after 90 seconds, and a silent one after 2 minutes, with a message and a way to retry. It was 5 minutes.
- A build that crashes now says it failed instead of staying on **Building mod**.
- The update pill's icon no longer crowds its rounded edge.

New text from the mod shows in English in every language.

## v0.1.16-mod.4 (2026-12-15)

These changes apply to T3 Code 0.1.16. T3 Code 0.1.15 keeps working; its patch is unchanged, so the features below arrive with the T3 Code update.

### Features
- **Recover without AI:** when a turn stops (usage limit, failure, or you stopped it), a **Recover** button starts a fresh thread from short notes written on your PC. No model is called, so it works at 0% quota. It is also in **Thread → Recover without AI**.
- **Orchestrate a task:** **Thread → Orchestrate a task** runs a planner, a builder and an optional reviewer on the accounts you pick. When an account is low or fails, the next one takes over with notes. It needs Workflows (**Settings → Labs**) and is marked High usage.
- **A cheat sheet for your agent:** tabs for Brew & Build, Claude Code and Antigravity, opening on the thread's provider. Commands that spend a lot carry an amber **High usage** mark, and so does the **Ultracode** switch in the model picker. The list scrolls on a short window, and `/btw` is listed.
- **Quota bars show how much is left:** green above 20%, amber at 20% or less, red at 10% or less.
- **Match provider display (optional):** a new switch in **Settings → General → Display** shows Claude limits as % used and Antigravity limits as % left, like each app's own panel. It applies to **Usage → Limits**, the telemetry bar chip and the Subscription quota popover, and the pace line follows. It is off by default, and when it is on it takes over from **Show usage consumed**.
- The Brew & Build list (`Ctrl+K` or the sidebar mug) now has 13 features, including Recover and Orchestrate.
- A [SECURITY.md](SECURITY.md) says how to report a problem privately and what the mod does with your data.

### Stability Fixes
- Searching `Brew` in `Ctrl+K` shows every feature, not just three.
- A greyed-out entry in the Brew & Build list now says why when you pick it.
- The `t3-mod` command works when your Windows user name has accents or non-Latin letters.
- **Recover** no longer offers an account that is signed out.

## v0.1.16-mod.3 (2026-12-15)

These changes apply to T3 Code 0.1.16. T3 Code 0.1.15 keeps working; its patch is unchanged, so the features below arrive with the T3 Code update.

### Features
- **Cleaner telemetry bar:** the Low / Med / High buttons and Auto-Nudge are gone. Hand off sits in the Thread menu and takes over its button once context passes 60%, and the Auto-Guard switch moved there from the cheat sheet.
- **Fresher usage limits:** Claude and Antigravity limits are read again after a turn ends, when you open them, and when you switch accounts, at most about once a minute and less often after a failed read. **Updated … ago** shows their age, and the bar follows the Usage page's choice of % left or % used.
- **Updates ask first.** The mod checks every few hours instead of every few minutes, and asks before building.
- A note under the bar says when a different model or account means your next message re-sends the chat without the cache.
- Antigravity Orchestrator is marked **High usage** in the model picker.
- Every row in the Brew & Build list (`Ctrl+K` or the sidebar mug) has its own icon.
- The CLAUDE.md template tells agents not to start helper agents for small tasks.

### Stability Fixes
- **Nudge** sends a short "reply OK" ping instead of `.`, which could make the agent pick up earlier work.
- The cache countdown and Nudge show on Claude threads only.
- An untouched Antigravity limit no longer shows a countdown.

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
