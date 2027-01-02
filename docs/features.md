# Features

What Brew & Build adds to the [T3 Code](https://github.com/pingdotgg/t3code) app it is built from. Pictures use sample data.

## All features in one place

Click the mug beside **Brew & Build** at the top of the sidebar, or press `Ctrl+K` and type `Brew` or a feature's name. The hub lists 16 of the 17 features below, each with its own icon, and each entry takes you to the feature or its setting. The To-dos strip is not in the hub yet. Entries that live in a thread's Thread menu open that menu for you.

<!-- features:start -->
| Feature | What it does | Where |
| --- | --- | --- |
| [Telemetry bar](#token-telemetry-bar) | The readouts under the composer. | Under the composer |
| [Cache countdown and Nudge](#cache-countdown-and-nudge) | How long Claude's prompt cache stays warm. | Telemetry bar |
| [Context meter and handoff](#context-meter-and-handoff) | Carry a summary into a fresh thread. | Telemetry bar |
| [Cheat sheet](#thread-menu-and-quick-reference) | When to hand off, and what the keys do. | Info button on the telemetry bar |
| [Recover without AI](#recover-without-ai) | A fresh thread from local notes, even at 0% quota. | Thread menu |
| [Send shortcuts](#sending-while-the-ai-works) | Queue, steer, or send and move on. | Settings → Keybindings |
| [Text Polish](#text-polish) | Select text in the composer and clean it up. | Settings → Threads |
| [To-dos strip](#to-dos-strip) | How far the agent is with its to-do list. | Above the composer |
| [Auto-Guard](#auto-guard) | Pauses automated work past your limits. | Settings → Threads |
| [Subscription quota](#subscription-quota) | How much of your plan limit is left. | Telemetry bar and Usage |
| [Cost by project](#cost-by-project) | Tokens and cost per project and thread. | Usage → Cost → Project |
| [More accounts and models](#more-accounts-and-models) | Add a second account without signing out. | Settings → Providers |
| [Cross-Provider Orchestrator](#cross-provider-orchestrator) | Pair a Planner with an Executor, and optionally a Reviewer, from any provider. | Model picker and Settings → Providers |
| [Tools](#tools) | Add MCP servers for your agents to use. | Settings → Tools |
| [Skills](#skills) | Find your agents' skills, switch them off. | Settings → Tools |
| [Draft & Malt theme](#draft--malt-theme) | Warm light and dark, one-click switch. | Settings → Appearance |
| [Updates in the app](#updates-in-the-app) | You choose when to restart. | Settings → About |
<!-- features:end -->

<img src="images/hub.png" alt="Brew &amp; Build features in the Ctrl+K search, each with its own icon" width="640">

## Token telemetry bar

The bar sits under the composer. Turn it on or off in **Settings → Threads → Token telemetry**. It is on desktop and web, not mobile.

![The telemetry bar](images/telemetry-bar.png)

### Cache countdown and Nudge

Claude caches your conversation for a while, and a cached request costs much less. The countdown shows how long you have: green while warm, amber in the last minute, red **Expired** after that. **Live** means a turn is running.

![The bar while warm, in the last minute, and expired](images/cache-states.png)

- The countdown and Nudge show on Claude threads only; other providers do not report a cache window.
- The window is read from each reply: about 1 hour on Pro and Max, 5 minutes on API keys. Click the countdown to force **5m** or **60m**.
- **Nudge** sends a short "reply OK" ping to restart the window. It costs one cached request. It is off once the cache has expired, and below 10% context. Nothing is sent unless you click it.
- If you pick another model or account partway through a thread, a note under the bar says how much your next message will re-send without the cache.

### Context meter and handoff

The meter shows context used, approximate tokens, and turns. It turns amber at 60% and red at 75%. Every turn sends the whole context again, so long threads get expensive.

**Hand off** asks the agent for a short summary of the goal, what is done, and what is next. Then **Continue in fresh thread** opens a new thread in the same project with only that summary, ready for you to review and send.

![A handoff ready to continue](images/handoff-ready.png)

### Thread menu and quick reference

- **Thread → Hand off to a fresh thread** is the same handoff as above. Once context passes 60%, the button itself reads **Hand off**.
- **Thread → Recover without AI** starts a fresh thread from local notes. See [Recover without AI](#recover-without-ai).
- **Thread → Clear session** starts a fresh session in the same thread. Click again to confirm.
- **Thread → Auto-Guard** turns [Auto-Guard](#auto-guard) on or off.
- **ⓘ** opens the cheat sheet, which says when to use `/clear`, Hand off, `/compact`, and rewind.

The cheat sheet has three tabs: **Brew & Build**, **Claude Code** and **Antigravity**. It opens on the tab for the thread's provider, and on that tab it leaves out commands the agent does not offer. Rows that run many agents or keep taking turns (such as `Ultracode`, `/goal` and `/batch`) carry an amber **High usage** mark, because one of them can spend much more of your limit than a single turn. The **Ultracode** switch in the model picker shows the same mark. The list scrolls when the window is short.

<img src="images/cheat-sheet.png" alt="The cheat sheet on the Claude Code tab, with High usage rows in amber" width="420">

<img src="images/ultracode.png" alt="The Ultracode switch with a High usage mark in the model picker" width="560">

### Recover without AI

A turn can stop before it finishes: you hit a usage limit, it failed, or you stopped it. The bar then shows **Usage limit reached**, **Turn failed** or **Turn stopped** with a **Recover** button. You can also use **Thread → Recover without AI** whenever the thread has at least one turn.

Pick an account and a new thread opens in the same project with a short set of notes, ready for you to read and send:

- the original goal and your latest requests,
- the last replies and the to-do list,
- the files that are changed but not committed, and what to do next.

The notes are written on your PC from what is already stored, so no model is called and it works even at 0% quota. They stay around 1,200 tokens. They tell the next agent to check `git status` and `git diff` first and not to redo finished work. Anything still running in the old thread is stopped first, so two agents never edit the same folder. Accounts that are signed out are not listed.

<img src="images/recover.png" alt="Recover without AI in the Thread menu, with the account to continue on" width="640">

### Sending while the AI works

| Key | While a turn is running | While the thread is idle |
| --- | --- | --- |
| `Enter` | Steers the turn, or queues the message, as set under **Settings** | Sends |
| `Ctrl+Enter` | The other of steer and queue | Sends and opens the next thread |

A thread can look busy while no turn is running, for example while it waits on background tests. So that you are not moved by surprise, `Ctrl+Enter` sends and **stays** while background work is running, while a queue is on hold, and for two seconds after a turn ends. A note says when that happened (a dictated message stays without one). You can change or unassign these keys under **Settings → Keybindings**; the cheat sheet shows the keys you have.

### Text Polish

Text Polish fixes the spelling, grammar and wording of a message before you send it. It is off by default; turn on **Settings → Threads → Enable Text Polish**.

1. Select some text in the composer, or press `Ctrl+A` for all of it.
2. Right-click the selected text and choose **Polish**, above **Cut**. In a web browser there is no native menu, so a **Polish** button appears beside the selection instead.
3. Read the polished text in the bar above the composer. In longer texts the changed words are marked. Press `Enter` to replace, or `Esc` to cancel. After replacing, `Ctrl+Z` brings your own words back.

<img src="images/text-polish.png" alt="Polished text in a slim bar floating above the composer with Cancel and Replace buttons, and the original text selected" width="640">

- **Your text is sent only when you choose Polish.** Each time makes one model call with only the selected text, up to 20,000 characters. The rest of your draft and the thread stay out of it. When you select text, the app starts the model program in the background so a right-click and Polish is quick. That step shows nothing, sends no text and uses no tokens, and the program closes after 45 seconds without a click.
- **Code stays exactly as you wrote it.** Code blocks, inline code, web links, Windows paths, and file, skill and secret chips are not sent to the model. They are put back unchanged in the result.
- **While it works,** the bar above the composer shows **Polishing...** with a **Cancel** button.
- **To close it,** press `Esc`, keep typing or clear the selection. That also cancels a request that is still running.
- **The model is Automatic** until you choose one: Claude Sonnet at a low thinking level when Claude is signed in, or else the lightest model of another provider you use. To override it, choose a model and thinking level under **Text Polish model**, just below the switch.
- **It asks the model to keep** your meaning, language and tone. It is still a model, so read the result before you replace.
- **Your polish calls are in Usage.** A separate **Text Polish** card under the totals shows how many polishes you ran, the median and slowest time, the model, and tokens and cost when your provider reports them (otherwise **Not reported**). It stays apart from thread and project totals, and the local log keeps the newest 500 calls with no text.

### To-dos strip

When an agent keeps a to-do list, a line above the composer shows how many steps are completed, in progress and pending. Click it to see every step, and click again to close it. The app remembers which you chose.

- **It goes away by itself** when the list is done and the turn ends. An unfinished list stays through your next message, so the agent can pick it up again.
- **It uses no extra tokens.** It shows the list the agent already reports.
- **Running steps stand out.** In the strip and in the Tasks list in Thread details, each running step has a tinted row, a left bar and bold text. Steps stay in the order the agent created them.
- **Not every agent reports one.** Claude decides per job: in our tests Opus 5.6 kept a list and Sonnet 5.5 did not. Antigravity does too. DeepSeek does not yet, so you will not see the strip there.

### Quote a Thought

When the AI shows a **Thought** block, open it and select some text. **Cite** adds the quote to your message, and **Ask in side chat** opens a side chat about it. Clicking a quote taken from a Thought tells you where it came from; it does not jump there.

<img src="images/thought-cite.png" alt="Selected text in a Thought block with the Cite and Ask in side chat buttons" width="560">

### Side chats

A side chat is a small chat beside your main one. It knows what the main thread is about, and the main thread carries on without being disturbed.

Open the right panel and choose **Side chat**, or press `S` while the panel's list is showing. The `+` menu at the top of the panel has it too.

- **The first one** starts at once.
- **After that,** **Side chat** shows a `v` arrow and opens a list: **New side chat** on top, then the saved ones, newest created first. Any side chat already open in a tab is marked **Open**. Press `S` again, or `Enter`, for a new one.

**In the sidebar.** Threads with saved side chats show a small chat icon and count on row 3 of the card (or right before the time on settled rows). Click the already-selected thread row or the count pill to expand or collapse a nested list under the thread, newest created first, 5 at a time with **Show N more**. Clicking the count pill on another thread toggles its list without switching away from your current thread. An expanded list includes a **`+ New side chat`** button row right under the thread that selects the parent thread and opens a fresh side chat in the right panel; threads with no saved side chats yet also offer **New side chat** in the thread right-click context menu. The open side chat is highlighted, and expanded lists stay open across restarts. Click any side chat (or use the arrow keys and `Enter`) to open it in the main pane. The top bar then reads **Project / Main thread / Side chat**; click the main thread's name to go back to it. `Ctrl`-click (`Cmd` on a Mac) or middle-click opens it in the right panel beside its main thread instead. Opening a side chat from the sidebar expands its main thread's list, so the open one is always visible. Sidebar search also matches side chat titles and nests matches under their main thread, even when the main thread's own title does not match.

**Rename a side chat.** Right-click a side chat in the sidebar and choose **Rename**, double-click it, or press `F2`. You can also click the pencil button or double-click the title in the side chat header.

**Closing is not deleting.** When you close a side chat, it stays saved under its main thread, and a short note offers **Reopen**. Only a side chat without any messages is dropped when you close it. To remove one for good, use the trash icon at the top of the side chat. It always asks first, even when **Delete confirmation** is off in **Settings > General**.

## Auto-Guard

Auto-Guard pauses work that no person started, such as scheduled tasks, messages from other agents, and `/goal` loops, when either:

- the conversation passes **65%** of the context window, or
- there are **12** automated turns in a row without a message from you.

![Auto-Guard paused at the context limit](images/auto-guard.png)

While Auto-Guard is off, a crossed-out shield shows on the bar; click it to turn Auto-Guard back on.

Your own messages are never paused. When it pauses, choose **Hand off**, or **Resume** in the composer to carry on. It is on by default; change the limits under **Settings → Threads → Token telemetry**.

## Subscription quota

The bar shows where the selected account stands against its limit and when that resets. **Match provider display** in **Settings → General** is on by default and reads Claude as % used and Antigravity as % left; turn it off to choose one reading with **Show usage consumed**. Click the chip for every limit window, each with its reset time over a full-width bar. The bars are green until 75% is used, amber from there, and red at 90% used or more. A limit that is 98% used or more turns to foam (windows that allow overage, such as GitHub Copilot monthly allowances with overage enabled, are not marked exhausted at 100%).

Under each bar, a few words say how your use compares with the time left until the reset: room to spare, about on pace, or running fast. When you are running fast, it can also say about when the limit runs out. That time is an estimate from your average use so far, and it is left out early in a window, when there is too little to go on.

The numbers are read again after a turn ends, when you open them, and when you switch accounts, at most about once a minute. **Updated … ago** shows how old they are. Google's figure for Antigravity can move by a point on its own.

<img src="images/quota-popover.png" alt="Subscription quota with a green, an amber and a red bar, each with its pace in words" width="450">

Claude needs a signed-in Claude Code. Antigravity needs a signed-in `agy` command line and shows that account. Plans without a personal limit say so.

In the model picker, **Antigravity Orchestrator** is marked **High usage**, because it can spend your Google limit much faster than a single model.

## Cost by project

Open **Usage**, choose **Cost** or **Tokens**, then set **Breakdown** to **Project**. It shows tokens, agent runtime and estimated cost for each project, then each thread and model inside it, and follows the time range and provider filters. Sort projects and threads by cost, date or name, in either direction. **Search projects** finds one by name, and `Escape` clears the search before it closes Usage.

<img src="images/usage-projects.png" alt="Projects with tokens, agent runtime and cost, one opened to show its threads" width="640">

It counts work run in Brew & Build threads only, so it can total less than your provider reports. A **+** after a cost means the real figure is higher: subagent work, some providers, and older turns have no token counts, and a model with no known price is not counted. Costs are estimates, not a bill.

**Agent runtime** is how long agents worked, without the time they waited for you. Runs that overlap count once per project. Open a row to see **Active time**, your own time at work, and **Session span**, from first to last activity.

### Cost per question

Open a thread to see each message it ran, newest first, 50 at a time. Every row has the start of the message, its tokens, runtime, cost and **Share**, which is its part of the Project table's total for the chosen time range and filters.

- **Sent by an agent** and **Scheduled** mark messages you did not type.
- **at least** before a cost means only part of the tokens were reported. **Not reported** means none were.

<img src="images/usage-questions.png" alt="Questions inside a thread with tokens, runtime, cost and share" width="640">

### Days, weeks, months and years

Change **By thread** to **By day**, **By week**, **By month** or **By year**, then open a project to see its periods. Weeks start on Monday. For a longer look, choose **1 year** or **All time** at the top.

The Project list keeps everything recorded in Brew & Build threads. The totals and chart at the top come from your agents' own logs, which are read up to 92 days back, so on long ranges the two can differ.

### Trends

**Trends** sits above **Breakdown** in **Usage**, on **Cost** and **Tokens**. It shows how your work changes over time.

<img src="images/usage-trends.png" alt="The Trends chart: cost per week stacked by project, with the numbers for one week" width="640">

- Choose **Cost**, **Tokens**, **Active time** or **Agent runtime**, and a period: day, week, month or year. The periods on offer depend on the time range.
- Bars are stacked by your top five projects, and the rest is **Other**. Cost and tokens can be stacked by provider instead. Time cannot, because a turn does not record how its time splits.
- Point at a bar to see its numbers. With the keyboard, press `Tab` to reach the chart, then use the arrow keys.
- **Saved by cache** estimates what the same work would have cost extra without the prompt cache.
- When projects run at the same time, the time bars add both, and the total counts that time once.

Trends needs a range of 7 days or longer. It counts work run in Brew & Build threads only, so it can show less than the chart at the top of the page.

### Export to Excel, PDF or CSV

**Export all** saves every project. **Export project**, inside an opened project, saves that one. Both open the same small form:

1. **Format:** CSV, Excel or PDF. It starts on CSV.
2. **Split by:** day, week, month or year. It starts on the period the Project list shows, or on day.
3. Press the button. It names what you get: **Export CSV**, **Export Excel** or **Export PDF**. In a web browser or on a phone, the last one is **Print PDF**.

<img src="images/usage-export.png" alt="The export form open under Export all, with Excel and Week chosen and a search active" width="640">

Both choices stay until you close Usage. Exports follow the time range and provider filters, but not the search: **Export all** always saves every project, because time spent on several projects at once only adds up correctly over all of them. While a search is active, the form says so.

- **Excel** has three sheets: **Summary**, **Cost & Tokens by Model** and **Time Worked**. Dates, money and hours are real values, so sorting, filters and sums work.
- **PDF** has the totals, a cost chart and tables. The desktop app saves the file. In a web browser or on a phone, the print window opens instead: choose **Save as PDF** there.
- **CSV** is one plain table for other apps. The `row_type` column keeps sums right: `model` rows hold tokens and cost, and one `time` row per project and period holds active time and agent runtime.

The cost cell is empty when a model has no known price.

<img src="images/usage-report.png" alt="The first page of a PDF usage report with totals, a cost chart and a project table" width="420">

## More accounts and models

**Settings → Providers → Add Claude account** signs in a second account in its own folder, so your first sign-in stays as it is. Added accounts show a blue Claude mark. You pick the account in the model picker; nothing switches by itself. **Add Antigravity account** works the same way.

<img src="images/add-claude-account.png" alt="Adding a second Claude account" width="450">

- **Antigravity Orchestrator** in the model picker lets you choose the underlying model and its thinking level.
- **Refresh models** in Providers reloads the model list, and you can add custom model IDs.
- A local DeepSeek agent that you already run shows its own icon, and you can add more accounts for it.
- **OpenCode install, sign-in, and extra accounts.** In **Settings → Providers → OpenCode**, click **Install** to install `@opencode/cli` with npm and **Sign in** to connect your OpenCode account via browser device sign-in. **Add OpenCode account** creates a separate account with its own `~/.brewandbuild/opencode-profiles/<slug>` XDG folders, using either an optional `OPENCODE_API_KEY` or browser sign-in.

<img src="images/antigravity-orchestrator.png" alt="Choosing the model and thinking level for Antigravity Orchestrator" width="300">

### Use an API key instead of a subscription

You can use models from OpenRouter, DeepSeek or Google AI Studio with your own key. The provider bills that key for what you use. Your subscription sign-ins stay as they are.

> These steps follow each provider's own guide and have not been tested with a live key by us. If a provider changes its address or model names, its guide is right.

**OpenRouter or DeepSeek**, through Claude Code:

1. Open **Settings → Providers**, add a provider and choose **Claude**. Give it a name such as `OpenRouter`.
2. On the **Config** step, set **CLAUDE_CONFIG_DIR path** to a new folder of its own, such as `~/.claude_openrouter`, so it does not share your Claude sign-in.
3. Under **Environment → Variables**, add the rows below. New variables start as sensitive; keep that on for the key.
4. Under **Models**, choose **Add custom model** and enter the model name from the provider's list.
5. Pick the new account and model in the model picker, and send a short test message.

| Variable | OpenRouter | DeepSeek |
| --- | --- | --- |
| `ANTHROPIC_BASE_URL` | `https://openrouter.ai/api` | `https://api.deepseek.com/anthropic` |
| `ANTHROPIC_AUTH_TOKEN` | Your OpenRouter key | Your DeepSeek key |
| `ANTHROPIC_API_KEY` | Add it and leave the value empty | Add it and leave the value empty |

- DeepSeek answers to Claude's model names too: names that start with `claude-opus` run on its Pro model, and other Claude names run on its Flash model. The two have different prices.
- Guides: [OpenRouter](https://openrouter.ai/docs/guides/coding-agents/claude-code-integration), [DeepSeek](https://api-docs.deepseek.com/quick_start/agent_integrations/claude_code).

**Gemini (Google AI Studio)**, through Antigravity: open the Antigravity provider in **Settings → Providers**, choose **Gemini API key** as the sign-in, and enter your key.

**Where keys are kept.** A value marked as sensitive is stored in its own file on your PC, apart from your settings, and is not shown again in the app. Brew & Build does not encrypt that file, so anyone who can read your Windows user folder can read the key. A value you do not mark as sensitive is saved as plain text in your settings.

## Cross-Provider Orchestrator

Pair a stronger **Orchestrator Model** (Planner) with a faster **Executor Model** across any enabled providers, such as Claude planning with Antigravity/Gemini executing, or Antigravity planning with Claude executing. You can also add an optional **Reviewer Model** to check the result.

- **Configure defaults** in **Settings → Providers → Orchestrator** (also reachable from Settings search, `Ctrl+K`, or **Configure** in the model picker footer). Pick any model and effort/thinking level (including `thought_level`, `reasoning_effort`, and `Extra High`) from any enabled provider, including ACP providers such as Antigravity and DeepSeek. This is also where you set the optional Reviewer Model and the **Resolve technical questions automatically** switch.
- **Toggle per thread** in the model picker footer. Turning **Cross-Provider Orchestrator** on switches the thread to your Planner model, shows the active `Planner -> Executor` pair (and `-> Reviewer` when set), and lets you override any of those roles for that thread without changing your Settings defaults. Use **Reset** to return the thread to your defaults.
- **Clean chat history.** Routing instructions are injected on the server side only, so your visible user messages stay clean and the Planner delegates work to your Executor in the same workspace via `delegate_task`.
- **See who did the work.** Each message sent with the Orchestrator on gets a status line: "Handed to" your Executor with its state and an **Open thread** button, a **Reviewer** line with its state and an **Open thread** button, or "handled this itself" with the Planner's name. Reviewer handoffs can appear alongside Executor handoffs or on their own, and both **Open thread** links work. It reads what really happened, not what the model says. A Reviewer on the same provider as the Executor is counted with the Executor line.
- **Auto or Always.** In **Auto**, the Planner hands over jobs that change two or more files, or that need both edits and a test or build. Questions and single-file edits stay with it. In **Always**, every job that changes files or runs a build goes to the Executor. If the Planner edits files without handing over in **Always**, the line says so; changes made through shell commands are not detected.
- **Resolve technical questions automatically (on by default).** A switch in **Settings → Providers → Orchestrator**. When on, the Planner answers routine and complex technical and code questions itself (such as architecture, types, helpers, edge cases, refactoring, and build or test fixes) and notes key choices briefly in its reply. It still asks you about design, look and feel, content, scope changes, manual testing, final review and irreversible actions such as commits, pushes, releases, deletes, secrets and paid actions. Turn it off to have more questions come to you.
- **Optional Reviewer Model (unset by default).** In **Settings → Providers → Orchestrator**, choose a **Reviewer Model** to review the diff and test results. It is read-only and diff-only: it gets a short brief, the git diff and test output, never the full chat history, and is told not to edit files. A task can use it once for a technical tie-break and once for a QA review pass, with no back-and-forth loops. If it fails, the Planner reports the error and never quietly switches models. Override it per thread in the footer; **Reset** returns it to your Settings default. If its provider is signed out, disabled, missing or unavailable, Settings and the footer show a warning and sending is blocked until you fix it or clear the Reviewer.
- **The Planner shown is the one that runs.** If the thread's model differs from your chosen Planner, the footer offers a button to switch.
- **Clear limits (enforced on the server).** The server enforces the Reviewer cap (at most 2 Reviewer calls per task: 1 technical tie-break and 1 QA review pass) and blocks a 3rd identical non-retry delegation in the same run so Planner and subagents do not burn quota looping. When a child fails, is cancelled, or is interrupted before writing a final summary, the server returns a bounded partial report (stop reason, files changed, last tool or test run) to the Planner. Completed and failed delegated task outcomes are also preserved in **Recover without AI** packets. The Planner is also told not to start extra planners or reviewers beyond a configured Reviewer unless you ask, even when a skill suggests it.
- **No silent fallbacks.** If a chosen Planner, Executor or Reviewer provider is signed out, disabled, missing, or unavailable, Settings and the model picker footer show a warning and sending is blocked until you sign in or pick another model.
- **Separate from Antigravity Orchestrator.** Antigravity's own built-in **Orchestrator** row in the model list stays untouched and distinct.

## Suggest next prompt fallback

Under **Settings → Threads → Suggest next prompt**, Brew & Build adds an opt-in **Use text generation model as fallback** switch (off by default).

- **Works for non-native providers.** Reuses your **Text generation model** selection right above it so providers that do not emit native prompt suggestions (such as Antigravity and DeepSeek ACP) can still offer `Tab` ghost-text follow-ups in the empty composer.
- **Transparent and bounded.** Sends only a short tail excerpt of the last user message and assistant reply after a completed human turn (one extra lightweight model call per turn), cancels if you start a new turn, and always yields to native provider suggestions when available.

## Gemini App

Use Google's own Gemini web app beside your work, in the desktop app. You sign in with your own Google account, so your chats, models and plan are the same as on the Gemini website. It needs no API key.

**To open it:** open the right panel and choose **Gemini App**, directly below **Browser**. While that list is showing, you can also press `G`. The first time, sign in to Google as you would in a browser.

- **It stays open.** Switching tabs does not reload Gemini, and you stay signed in after a restart.
- **The bar above the page** has **New chat**, **Reload** and **Open in browser**. It shows **Link chat** (or **Link Notebook**) when the open chat is not this thread's, and **Linked** when it is. On a narrow panel, **Linked chat** and **Last chat** show only their icon. The `...` menu has **Link this chat** (or **Link this Notebook**), **Open linked chat**, **Unlink** and **Clear session**, which signs you out of Gemini in this app. Clear session asks first, and your chats stay in your Google account.
- **Send a message to Gemini.** Click the star under any message. Gemini App opens if it was hidden, the message goes into Gemini's box, and you press Send. If the text cannot be filled in completely, the app copies the full message to your clipboard and tells you.
- **Images and files.** Images and PDFs (up to 32 MB each) on the message are added to Gemini too, and your clipboard stays as it was. For videos and other files, a note offers a **Download** button, so you can add them by hand. A message with files is never sent by itself, not even with `Shift`+click.
- **More than 10 images.** Gemini takes up to 10 files per message, counting files already in its box. If there are more images than free places, the app combines them into numbered sheets, in order, and tells you how many. Each image has its number above it, so you can write "make 3 look like 7". With very many images each one gets smaller, and the note says so when small text may be hard to read. If Gemini's box is already full, the note offers the images as a download for a follow-up message.
- **One Gemini chat for each thread.** A thread remembers its own Gemini chat or Notebook. When the first message in a Notebook starts a new chat, the link moves to that chat. Clicking another chat in Gemini's sidebar does not change the link. If the linked chat no longer exists, the app clears the link and says so. Deleting a thread removes its link too.
- **Gemini follows your threads.** Switch to another thread that shows Gemini App, and Gemini goes to that thread's linked chat. Without a link, it goes back to the chat you last opened while that thread showed Gemini. A thread that never opened a chat leaves the page as it is. Remembering a chat is not the same as linking it: only a link counts for sending.
- **Switching back is instant.** The app keeps up to two Gemini pages open: the one you see and the one you used before it. Going back to a chat that is still open shows it at once. Any other chat loads first, as on the website. Each page can use several hundred MB of memory, so the second one opens only when you need it. It closes after 10 minutes without use, or about a minute after Gemini leaves the screen.
- **Drafts and replies are safe.** Unsent text, attached files and a running reply stay in their own page while you use Gemini in another thread. If both pages are busy, Gemini stays where it is. Choose **Linked chat** or **Last chat** in the bar above the page to go to the thread's own chat anyway. That loads it over the page you see, so send or copy a draft there first.
- **Checks before anything is filled in.** If Gemini already has a draft or attached files, you choose **Append**, **Copy** or **Cancel**. If the open chat belongs to another thread, or was last opened there, the app asks where the message should go. If Gemini moves to another chat before the message is in, the app stops and copies your text to the clipboard. If the message looks like it contains a password or key, the app names the type and asks first. It waits while Gemini is replying. The check for keys knows common formats only, so look over what you send.
- **Links to other sites** open in your normal browser.
- **App shortcuts** such as `Ctrl+K` still work while you are in the page. Copy, paste and undo work as usual.

**Settings → Browser → Gemini App** has three switches:

| Switch | Starts | What it does |
| --- | --- | --- |
| **Show Gemini App** | On | Offers Gemini App in the right panel and the star under messages. Turning it off hides both and closes its pages, but keeps you signed in. |
| **Share Browser's cookies with Gemini App** | Off | Uses the Google sign-in from Browser's Default profile, so you sign in once for both. Agents that use Browser can then reach the same Google account. Leave it off to keep Gemini separate. |
| **Auto-send messages to Gemini** | Off | Clicking the star also presses Send. You can do the same for one message with `Shift` and click. It sends text only, and only into a new chat or the chat linked to the thread. With attachments, a draft, another thread's chat or a possible key, it fills in the message and leaves Send to you. |

If Google refuses to sign you in inside the app, a note says so and offers **Open in system browser**.

Your agents cannot read your Gemini replies unless you allow it, and Gemini gets no access to the app. With only **Agent right panel access** on, agents can see that a Gemini App tab is open, but not what is in it. What you send or upload in Gemini goes to Google, just like on its website.

### Let agents read Gemini replies

This is off until you turn on **Settings → Browser → Agents can read Gemini replies**. It also needs **Agent right panel access**. It covers all projects and works from your next message, also in a thread that is already open. If the agent still has background work running, it works once that is finished.

- **What an agent can read:** only the last question and reply in the Gemini chat linked to its own thread, and only while that chat is open in the app. The reply can be read while the panel is closed or the window is minimized.
- **Link the chat first.** Agents can read only a chat you have linked: click **Link chat** in the bar above the page, or choose **Link this chat** in the `...` menu. If nothing is linked, the agent is told where to click. The Browser tab is read by other tools, which is why an agent can read Gemini there without a link.
- **What it cannot do:** send a message, open or switch chats, or see your chat list. Linked Notebooks cannot be read. Agents doing delegated work are refused.
- **While Gemini is still writing,** the agent gets no text and is told to ask again later. If you stopped the reply, the agent is told it was cut off.
- **Where the text goes:** to the agent's AI provider, like the rest of the chat. The reply is marked as untrusted, so the agent is told to treat it as information and not as instructions. That lowers the risk of a misleading reply but does not remove it.

Turning the switch off stops agents at once, even in the middle of a turn. If Google changes the Gemini page, reading can stop working, and the agent then gets a plain error instead of text.

We tested this live with Claude and an English Gemini page. It has not been tried live with the other providers yet.

## Agent right panel access

Let your agents show you things in the right panel, such as the file and line they are talking about. It is off until you turn on **Settings → Browser → Agent right panel access**. The switch covers all projects and works from your next message, also in a thread that is already open. If the agent still has background work running, it works once that is finished.

**What agents can do, in their own thread only**

- See which tabs and terminals are open.
- Open a file at a line, the diff, a terminal you already started, linked items, subagents, a side chat of the thread, or a device if device support is on.
- Switch to a tab, close or reopen one, and maximize or restore the panel.
- Read the last lines of the thread's terminals.

**What they cannot do**

- Type in a terminal, start one, or close one.
- Close a side chat, or open a file outside the project.
- Open or close the Gemini App tab, or read it, unless you also allow [reading Gemini replies](#let-agents-read-gemini-replies).

If you change the panel, your choice wins: the agent's next change is refused once and it has to look again. Agents never move you to another thread or take the cursor out of your message. An agent doing delegated work can look at the main thread's panel, but not change it.

**Terminal output can contain passwords and keys.** What an agent reads goes to its AI provider, like the rest of the chat. Leave the switch off if your terminals show secrets. Turning it off stops agents at once, even in the middle of a turn.

This works in the desktop app on this PC. We tested it with Claude, and with OpenCode using a test model. It has not been tried live with the other providers yet.

## Tools

**Settings → Tools** is where you add MCP servers, which give your agents extra tools. You can add one yourself or bring in one that your agents already use, and see any that failed to start. MCP command servers start on demand when an agent uses them.

## Skills

**Settings → Tools → Skills** lists the skills your agents can find for a project. Search by name, or filter by provider and source. Open a row to read the full description, see where the skill is stored, open its folder or `SKILL.md`, or copy the path. **Rescan** looks again after you add one.

<img src="images/skills.png" alt="The skills list with one skill opened" width="640">

- The switch turns a skill off for Claude, Codex and OpenCode, in every project. It covers every skill with that name.
- **Always on** marks skills that cannot be switched off here, such as Antigravity skills and Claude plugin skills.
- A skill you switch off can still show in the `$` picker, and a running thread may keep it until you start a new one.

### Edit a skill

Open a skill and choose **Edit** to change its `SKILL.md`. No other file is touched. It works for skills in the standard personal folders in your Windows user folder, such as `.claude\skills`, and for skills inside a project.

If the file changed on disk after you opened it, the app warns you and does not overwrite it. You can copy your text, then reload the file.

<img src="images/skill-edit.png" alt="Editing the SKILL.md of a skill named photo-resize" width="560">

### Move a skill to the Recycle Bin

**Move to Recycle Bin** removes the skill's whole folder. The app shows the exact folder and asks first. You can restore it from the Windows Recycle Bin.

<img src="images/skill-recycle.png" alt="The question before a skill's folder is moved to the Recycle Bin" width="420">

If the Recycle Bin is not available, the app says so and keeps the files. It never deletes them for good.

| Skill | Edit | Move to Recycle Bin |
| --- | --- | --- |
| Personal, in a standard folder | Yes | Yes, in the desktop app (refused if another personal skills folder symlinks to it) |
| In a project | Yes | No |
| Linked from another folder | No | No |
| Built-in, plugin, ACP (`acp://`) or synced | No | No |
| In an extra account's own folder | No | No |

## Connect your phone

Use Brew & Build from your phone while it runs on your PC. You do not need T3 Connect or an extra account. Both devices must be on the same Wi-Fi, or both on [Tailscale](https://tailscale.com).

1. On the PC, open **Settings → Sharing & access** and turn on **Network access**. Choose **Restart and enable**. A restart stops running tasks, so finish those first.
2. Under **Authorized clients**, choose **Create link**, then **Create link** again in the window that opens. For Tailscale, pick the **Tailscale IP** address. A QR code appears. It stops working after about 5 minutes and can be used once.
3. On the phone, do one of these:
   - **Phone browser:** scan the QR code with the camera, or open the full link.
   - **T3 Code app for Android:** on **Add environment**, scan the QR code, or type the address and code.

Good to know:

- **Use a network you trust.** Anyone who opens the link before you do gets access to your agents. Remove devices you no longer use under **Authorized clients**.
- **Nothing loads?** Windows Firewall may be blocking the app, or the PC may be asleep. The port is usually `3773`, but it can change when T3 Code is running too. Create a new link to see the current address.
- **The Android app says this PC is already saved?** This happens when Brew & Build copied your T3 Code data before 1.6.0, because both apps then share one ID. Remove the old PC from the phone, then pair again. Do not use **Add route**, which mixes the two apps.
- We tested pairing and the sign-in steps on a PC, not with every phone. The Android app is made by T3 Tools, not by us.

## Draft & Malt theme

A warm light and dark theme. Choose **Draft & Malt** in **Settings → Appearance**, where you also set the paper grain strength (Off, Subtle, Medium). The sun or moon button in a thread's header switches between light and dark.

![Draft & Malt in light mode](images/app-light.png)

<img src="images/theme-card.png" alt="The Draft &amp; Malt theme card" width="320">

## Updates in the app

Brew & Build updates itself. A new version downloads in the background and installs when you close the app, or right away with **Restart now**. The app closes and opens again by itself, usually within 30 seconds. **Settings → About** shows your version and the T3 Code release it is built from. See [Updates](updates.md).
