# Features

What Brew & Build adds to the [T3 Code](https://github.com/pingdotgg/t3code) app it is built from. Pictures use sample data.

## All features in one place

Click the mug beside **Brew & Build** at the top of the sidebar, or press `Ctrl+K` and type `Brew` or a feature's name. All 13 features are listed, each with its own icon, and each entry takes you to the feature or its setting. Entries that live in a thread's Thread menu open that menu for you.

<!-- features:start -->
| Feature | What it does | Where |
| --- | --- | --- |
| [Telemetry bar](#token-telemetry-bar) | The readouts under the composer. | Under the composer |
| [Cache countdown and Nudge](#cache-countdown-and-nudge) | How long Claude's prompt cache stays warm. | Telemetry bar |
| [Context meter and handoff](#context-meter-and-handoff) | Carry a summary into a fresh thread. | Telemetry bar |
| [Cheat sheet](#thread-menu-and-quick-reference) | When to hand off, and what the keys do. | Info button on the telemetry bar |
| [Recover without AI](#recover-without-ai) | A fresh thread from local notes, even at 0% quota. | Thread menu |
| [Orchestrate a task](#orchestrate-a-task) | Plan, build and review across your accounts. | Thread menu |
| [Send shortcuts](#sending-while-the-ai-works) | Queue, steer, or send and move on. | Settings → Keybindings |
| [Auto-Guard](#auto-guard) | Pauses automated work past your limits. | Settings → Threads |
| [Subscription quota](#subscription-quota) | How much of your plan limit is left. | Telemetry bar and Usage |
| [Cost by project](#cost-by-project) | Tokens and cost per project and thread. | Usage → Cost → Project |
| [More accounts and models](#more-accounts-and-models) | Add a second account without signing out. | Settings → Providers |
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

For work with several steps that one account may not finish. Open **Thread → Orchestrate a task**, describe the task and how to tell it works, and choose who does each part:

- **Planner** writes a short plan. It is asked not to edit.
- **Builder** makes the edits and runs the tests.
- **Reviewer** (optional) is given only the plan, the diff and the test output, and is asked not to edit.

Add fallback accounts to any step. An account that has this much of a limit left or less (the **safety floor**: 5%, 10% or 20%), or that fails, is passed over, and the next one takes over with notes about what is done. If no account is left for a step, the run stops and waits for you. The run shows in **Workflows**, with the step it is on.

**Decision cards.** When a choice is yours to make, such as wording, look or scope, the builder is told to stop and ask instead of guessing. The card lists two or three options with their trade-offs and marks one as **Recommended**. Pick **Something else** to type your own answer. The run waits until you choose.

**Alerts.** You are told when a workflow run needs you, finishes, ends early or pauses. Click the alert to open the run.

- **Needs you**: the run has a question, or it stopped trying after a step kept failing.
- **Run paused**: a step failed, and the run will try again by itself.

Alerts follow your notification settings, and none is shown for a run you are already looking at.

**The result** is a short summary: **What changed**, **What was checked** and **What needs you**. The checks are what the builder reported, so look over anything important yourself.

<img src="images/orchestrate.png" alt="The Orchestrate a task window with a planner, builder and reviewer" width="480">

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

<img src="images/quota-popover.png" alt="Subscription quota with a green, an amber and a red bar" width="450">

Claude needs a signed-in Claude Code. Antigravity needs a signed-in `agy` command line and shows that account. Plans without a personal limit say so.

In the model picker, **Antigravity Orchestrator** is marked **High usage**, because it can spend your Google limit much faster than a single model.

## Cost by project

Open **Usage**, choose **Cost** or **Tokens**, then set **Breakdown** to **Project**. It shows tokens and estimated cost for each project, then each thread and model inside it, and follows the time range and provider filters.

<img src="images/usage-projects.png" alt="Cost by project and thread" width="640">

It counts work run in Brew & Build threads only, so it can total less than your provider reports. A **+** after a cost means the real figure is higher: subagent work, some providers, and older turns have no token counts, and a model with no known price is not counted. Costs are estimates, not a bill.

## More accounts and models

**Settings → Providers → Add Claude account** signs in a second account in its own folder, so your first sign-in stays as it is. Added accounts show a blue Claude mark. You pick the account in the model picker; nothing switches by itself. **Add Antigravity account** works the same way.

<img src="images/add-claude-account.png" alt="Adding a second Claude account" width="450">

- **Antigravity Orchestrator** in the model picker lets you choose the underlying model and its thinking level.
- **Refresh models** in Providers reloads the model list, and you can add custom model IDs.
- A local DeepSeek agent that you already run shows its own icon, and you can add more accounts for it.

<img src="images/antigravity-orchestrator.png" alt="Choosing the model and thinking level for Antigravity Orchestrator" width="300">

## Draft & Malt theme

A warm light and dark theme. Choose **Draft & Malt** in **Settings → Appearance**, where you also set the paper grain strength (Off, Subtle, Medium). The sun or moon button in a thread's header switches between light and dark.

![Draft & Malt in light mode](images/app-light.png)

<img src="images/theme-card.png" alt="The Draft &amp; Malt theme card" width="320">

## Updates in the app

Brew & Build updates itself. A new version downloads in the background and installs when you close the app, or right away with **Restart now**. **Settings → About** shows your version and the T3 Code release it is built from. See [Updates](updates.md).
