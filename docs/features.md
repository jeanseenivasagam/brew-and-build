# Features

What Brew & Build adds to the [T3 Code](https://github.com/pingdotgg/t3code) app it is built from. Pictures use sample data.

## All features in one place

Click the mug beside **Brew & Build** at the top of the sidebar, or press `Ctrl+K` and type `Brew` or a feature's name. All 15 features are listed, each with its own icon, and each entry takes you to the feature or its setting. Entries that live in a thread's Thread menu open that menu for you.

<!-- features:start -->
| Feature | What it does | Where |
| --- | --- | --- |
| [Telemetry bar](#token-telemetry-bar) | The readouts under the composer. | Under the composer |
| [Cache countdown and Nudge](#cache-countdown-and-nudge) | How long Claude's prompt cache stays warm. | Telemetry bar |
| [Context meter and handoff](#context-meter-and-handoff) | Carry a summary into a fresh thread. | Telemetry bar |
| [Cheat sheet](#thread-menu-and-quick-reference) | When to hand off, and what the keys do. | Info button on the telemetry bar |
| [Recover without AI](#recover-without-ai) | A fresh thread from local notes, even at 0% quota. | Thread menu |
| [Orchestrate a task](#orchestrate-a-task) | Plan, build and review across your accounts. | Telemetry bar and Thread menu |
| [Send shortcuts](#sending-while-the-ai-works) | Queue, steer, or send and move on. | Settings → Keybindings |
| [Auto-Guard](#auto-guard) | Pauses automated work past your limits. | Settings → Threads |
| [Subscription quota](#subscription-quota) | How much of your plan limit is left. | Telemetry bar and Usage |
| [Cost by project](#cost-by-project) | Tokens and cost per project and thread. | Usage → Cost → Project |
| [More accounts and models](#more-accounts-and-models) | Add a second account without signing out. | Settings → Providers |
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
- **Thread → Orchestrate a task** plans, builds and reviews a task across your accounts. See [Orchestrate a task](#orchestrate-a-task).
- **Thread → Recover without AI** starts a fresh thread from local notes. See [Recover without AI](#recover-without-ai).
- **Thread → Clear session** starts a fresh session in the same thread. Click again to confirm.
- **Thread → Auto-Guard** turns [Auto-Guard](#auto-guard) on or off.
- **ⓘ** opens the cheat sheet, which says when to use `/clear`, Hand off, `/compact`, and rewind.

The cheat sheet has three tabs: **Brew & Build**, **Claude Code** and **Antigravity**. It opens on the tab for the thread's provider, and on that tab it leaves out commands the agent does not offer. Rows that run many agents or keep taking turns (`Ultracode`, `/goal`, `/batch`, Orchestrate a task) carry an amber **High usage** mark, because one of them can spend much more of your limit than a single turn. The **Ultracode** switch in the model picker shows the same mark. The list scrolls when the window is short.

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

### Orchestrate a task

For work with several steps that one account may not finish. Click **Orchestrator** on the telemetry bar, or use the Thread menu or `Ctrl+K`. Describe the task and how to tell it works, then choose **Start run**. The window shows who does each part, and **Change defaults** opens the settings.

<img src="images/orchestrate.png" alt="The Orchestrate a task window with the task and one line of defaults" width="480">

Set the defaults once in **Settings → Threads → Orchestrator**. They are saved on this device:

- **Planner** writes a short plan. It is asked not to edit.
- **Builder** makes the edits and runs the tests.
- **Reviewer** (optional) is given only the plan, the diff and the test output, and is asked not to edit.

Leave Planner or Builder on **Automatic** to use the thread's own account. Add fallback accounts to any role. An account that has this much of a limit left or less (the **quota floor**: 5%, 10% or 20%), or that fails, is passed over, and the next one takes over with notes about what is done. A signed-out account stays in your list and is skipped until you sign in again. If no account is left for a step, the run stops and waits for you. The run shows in **Workflows**, with the step it is on.

<img src="images/orchestrator-settings.png" alt="Orchestrator settings with a planner, builder and reviewer" width="640">

**Back and forth.** While a workflow run is working or waiting for you, the button on the telemetry bar shows it, such as **Orchestrator: Step 4** or **Orchestrator: Needs you**. Click it in any thread that has started to open the run. In Workflows, **Back to threads** returns you to where you were. To start another run meanwhile, use the Thread menu or `Ctrl+K`.

![The Orchestrator button while a run is working, and when it needs you](images/orchestrator-pill.png)

**Decision cards.** When a choice is yours to make, such as wording, look or scope, the builder is told to stop and ask instead of guessing. The card lists two or three options with their trade-offs and marks one as **Recommended**. Pick **Something else** to type your own answer. The run waits until you choose.

<img src="images/decision-card.png" alt="A decision card with three options, one marked Recommended" width="640">

**Alerts.** You are told when a workflow run needs you, finishes, ends early or pauses. Click the alert to open the run.

- **Needs you**: the run has a question, or it stopped trying after a step kept failing.
- **Run paused**: a step failed, and the run will try again by itself.

Alerts follow your notification settings, and none is shown for a run you are already looking at.

**The result** is a short summary: **What changed**, **What was checked** and **What needs you**. The checks are what the builder reported, so look over anything important yourself.

Good to know:

- It needs Workflows to be on: **Settings → Labs**.
- It uses at least two agent turns, so it is marked **High usage**. For a small change, send a normal message instead. The planner says so when a task is small.
- Only one run works in a folder at a time, and the menu item is greyed out while a turn is running in the thread.
- "Asked not to edit" is an instruction to the agent. It is not enforced for planner or reviewer.

### Sending while the AI works

| Key | While a turn is running | While the thread is idle |
| --- | --- | --- |
| `Enter` | Steers the turn, or queues the message, as set under **Settings** | Sends |
| `Ctrl+Enter` | The other of steer and queue | Sends and opens the next thread |

A thread can look busy while no turn is running, for example while it waits on background tests. So that you are not moved by surprise, `Ctrl+Enter` sends and **stays** while background work is running, while a queue is on hold, and for two seconds after a turn ends. A note says when that happened (a dictated message stays without one). You can change or unassign these keys under **Settings → Keybindings**; the cheat sheet shows the keys you have.

### Quote a Thought

When the AI shows a **Thought** block, open it and select some text. **Cite** adds the quote to your message, and **Ask in side chat** opens a side chat about it. Clicking a quote taken from a Thought tells you where it came from; it does not jump there.

<img src="images/thought-cite.png" alt="Selected text in a Thought block with the Cite and Ask in side chat buttons" width="560">

### Side chats

A side chat is a small chat beside your main one. It knows what the main thread is about, and the main thread carries on without being disturbed.

Open the right panel and choose **Side chat**, or press `S` while the panel's list is showing. The `+` menu at the top of the panel has it too.

- **The first one** starts at once.
- **After that,** Side chat shows a list: **New side chat** on top, then the saved ones, the last opened first. Press `S` again, or `Enter`, for a new one.

**Closing is not deleting.** When you close a side chat, it stays saved under its main thread, and a short note offers **Reopen**. Only a side chat without any messages is dropped when you close it. To remove one for good, use the trash icon at the top of the side chat. It always asks first, even when **Delete confirmation** is off in **Settings > General**.

## Auto-Guard

Auto-Guard pauses work that no person started, such as scheduled tasks, messages from other agents, and `/goal` loops, when either:

- the conversation passes **65%** of the context window, or
- there are **12** automated turns in a row without a message from you.

![Auto-Guard paused at the context limit](images/auto-guard.png)

While Auto-Guard is off, a crossed-out shield shows on the bar; click it to turn Auto-Guard back on.

Your own messages are never paused. When it pauses, choose **Hand off**, or **Resume** in the composer to carry on. It is on by default; change the limits under **Settings → Threads → Token telemetry**.

## Subscription quota

The bar shows where the selected account stands against its limit and when that resets. **Match provider display** in **Settings → General** is on by default and reads Claude as % used and Antigravity as % left; turn it off to choose one reading with **Show usage consumed**. Click the chip for every limit window, each with its reset time over a full-width bar. The bars are green until 75% is used, amber from there, and red at 90% used or more. A limit that is 98% used or more turns to foam.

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

## Gemini App

Use Google's own Gemini web app beside your work, in the desktop app. You sign in with your own Google account, so your chats, models and plan are the same as on the Gemini website. It needs no API key.

**To open it:** open the right panel and choose **Gemini App**, directly below **Browser**. While that list is showing, you can also press `G`. The first time, sign in to Google as you would in a browser.

- **It stays open.** There is one Gemini page for the whole app. Switching tabs or threads does not reload it, and you stay signed in after a restart.
- **The bar above the page** has **New chat**, **Reload** and **Open in browser**, plus a **Linked** indicator when the thread is bound to a chat. The `...` menu has **Link this chat** (or **Link this Notebook**), **Open linked chat**, **Unlink** and **Clear session**, which signs you out of Gemini in this app. Clear session asks first, and your chats stay in your Google account.
- **Send messages from your thread.** Click the four-point Gemini star in any message footer to open Gemini if hidden, fill the message into Gemini's box, verify that all text arrived, and focus it so you press Send. If Gemini's box cannot be reached or cuts text off, the full message is copied to your clipboard instead.
- **Attachments.** Image attachments paste into Gemini and wait for upload to finish without touching your clipboard. Videos, PDFs and other files leave your text filled and show a notice with a **Download** button for each file to attach by hand.
- **One Gemini chat per thread.** Each thread binds to its own Gemini chat or Notebook (treating `/u/<n>/` account links as the same chat). Sending from a Notebook follows its first redirect to the new chat automatically; clicking an unrelated chat in Gemini's sidebar never overwrites the link. Deleted chats clear their stale link only when you are surely signed in, and deleting a thread removes its saved link.
- **Safety guards.** Existing unsent drafts in Gemini are never overwritten (choose **Append**, **Copy** or **Cancel**). Sending from another thread stops with a mismatch dialog so a message never goes into the wrong thread's chat silently. A light check warns on common secret patterns before filling and cancels auto-send. Sending waits while Gemini is replying or another send is running.
- **Links to other sites** open in your normal browser.
- **App shortcuts** such as `Ctrl+K` still work while you are in the page. Copy, paste and undo work as usual.

**Settings → Browser → Gemini App** has three switches:

| Switch | Starts | What it does |
| --- | --- | --- |
| **Show Gemini App** | On | Offers Gemini App in the right panel and shows the message-footer star button. Turning it off hides both and closes the page, while keeping you signed in. |
| **Share Browser's cookies with Gemini App** | Off | Uses the Google sign-in from Browser's Default profile, so you sign in once for both. Agents that use Browser can then reach the same Google account. Leave it off to keep Gemini separate. |
| **Auto-send messages to Gemini** | Off | Submits plain-text messages automatically when you click the star button in a matched idle chat. You can also hold `Shift+Click`. Always drops back to fill and focus for attachments, drafts, chat mismatches or secret warnings. |

If Google refuses to sign you in inside the app, a note says so and offers **Open in system browser**.

Your agents never read your Gemini replies, and Gemini gets no access to the app. What you send or upload in Gemini goes to Google, just like on its website.

## Tools

**Settings → Tools** is where you add MCP servers, which give your agents extra tools. You can add one yourself or bring in one that your agents already use, and see any that failed to start. Signing in to a server from this page needs the **MCP gateway**, which you turn on in **Settings → Labs**.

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
| Personal, in a standard folder | Yes | Yes, in the desktop app |
| In a project | Yes | No |
| Linked from another folder | No | No |
| Built-in, plugin or synced | No | No |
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
