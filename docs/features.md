# Features

What Brew & Build adds on top of [T3 Code](https://github.com/pingdotgg/t3code). Pictures use sample data.

## All features in one place

Click the mug beside **Brew & Build** at the top of the sidebar, or press `Ctrl+K` and type a feature's name. Each entry takes you to the feature or its setting.

<!-- features:start -->
| Feature | What it does | Where |
| --- | --- | --- |
| [Telemetry bar](#token-telemetry-bar) | The readouts under the composer. | Under the composer |
| [Cache countdown and Nudge](#cache-countdown-and-nudge) | How long Claude's prompt cache stays warm. | Telemetry bar |
| [Context meter and handoff](#context-meter-and-handoff) | Carry a summary into a fresh thread. | Telemetry bar |
| [Cheat sheet](#thread-menu-and-quick-reference) | When to hand off, and what the keys do. | Info button on the telemetry bar |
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
- **Thread → Clear session** starts a fresh session in the same thread. Click again to confirm.
- **Thread → Auto-Guard** turns [Auto-Guard](#auto-guard) on or off.
- **ⓘ** explains when to use `/clear`, Hand off, `/compact`, and rewind.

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

The bar shows how much of the selected account's limit is left and when it resets (or how much is used, if **Usage → Limits** is set to show that). Click it for every limit window. A limit that is 98% used or more turns to foam.

The numbers are read again after a turn ends, when you open them, and when you switch accounts, at most about once a minute. **Updated … ago** shows how old they are. Google's figure for Antigravity can move by a point on its own.

<img src="images/quota-popover.png" alt="Subscription quota with a weekly limit at 98%" width="450">

Claude needs a signed-in Claude Code. Antigravity needs a signed-in `agy` command line and shows that account. Plans without a personal limit say so.

In the model picker, **Antigravity Orchestrator** is marked **High usage**, because it can spend your Google limit much faster than a single model.

## Cost by project

Open **Usage**, choose **Cost** or **Tokens**, then set **Breakdown** to **Project**. It shows tokens and estimated cost for each project, then each thread and model inside it, and follows the time range and provider filters.

<img src="images/usage-projects.png" alt="Cost by project and thread" width="640">

It counts work run in T3 Code threads only, so it can total less than your provider reports. A **+** after a cost means the real figure is higher: subagent work, some providers, and older turns have no token counts, and a model with no known price is not counted. Costs are estimates, not a bill.

## More accounts and models

**Settings → Providers → Add Claude account** signs in a second account in its own folder, so your first sign-in stays as it is. Added accounts show a blue Claude mark. You pick the account in the model picker; nothing switches by itself. **Add Antigravity account** works the same way.

<img src="images/add-claude-account.png" alt="Adding a second Claude account" width="450">

- **Antigravity Orchestrator** in the model picker lets you choose the underlying model and its thinking level.
- **Refresh models** in Providers reloads the model list, and you can add custom model IDs.
- A local DeepSeek agent that you already run shows its own icon, and you can add more accounts for it.

<img src="images/antigravity-orchestrator.png" alt="Choosing the model and thinking level for Antigravity Orchestrator" width="300">

## Draft & Malt theme

A warm light and dark theme. The sun or moon button in a thread's header switches between them. **Settings → Appearance** has the themes and the paper grain strength (Off, Subtle, Medium).

![Draft & Malt in light mode](images/app-light.png)

![Theme settings](images/themes.png)

## Updates in the app

The mod updates itself and follows T3 Code releases. See [Updates](updates.md).
