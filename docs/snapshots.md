# Screenshots

One picture for every major feature. All of them use made-up projects and numbers.

## Checklist

| ✓ | Feature | Image | Made from |
| --- | --- | --- | --- |
| ✅ | App overview, dark | `app-dark.png` | Demo app |
| ✅ | App overview, light | `app-light.png` | Demo app |
| ✅ | Feature search (`Ctrl+K`), all 13 features | `hub.png` | Demo app |
| ✅ | Recover without AI | `recover.png` | Demo app |
| ✅ | Orchestrate a task | `orchestrate.png` | Demo app |
| ✅ | Ultracode, High usage | `ultracode.png` | Demo app |
| ✅ | Themes in settings | `themes.png` | Demo app |
| ✅ | Add a Claude account | `add-claude-account.png` | Demo app |
| ✅ | Telemetry bar | `telemetry-bar.png` | App component |
| ✅ | Cache countdown states | `cache-states.png` | App component |
| ✅ | Handoff | `handoff-ready.png` | App component |
| ✅ | Auto-Guard | `auto-guard.png` | App component |
| ✅ | Subscription quota | `quota-popover.png` | App component |
| ✅ | Cost by project | `usage-projects.png` | App component |
| ✅ | Token-saving cheat sheet | `cheat-sheet.png` | App component |
| ✅ | Antigravity Orchestrator | `antigravity-orchestrator.png` | App component |
| ✅ | Update building | `update-building.png` | App component |
| ✅ | Update on hold | `update-on-hold.png` | App component |
| ✅ | Build failed | `update-failed.png` | App component |
| ✅ | Applying an update | `updating-overlay.png` | App component |
| ✅ | Update window, dark | `update-window-dark.png` | Windows script |
| ✅ | Update window, light | `update-window-light.png` | Windows script |
| ✅ | Setup, ready to install | `setup-welcome.png` | Windows script |
| ✅ | Setup, something missing | `setup-missing.png` | Windows script |
| ✅ | Setup, installing | `setup-progress.png` | Windows script |
| ✅ | Setup, failed | `setup-error.png` | Windows script |
| ✅ | README banner | `promo/hero.png` | Showcase art |
| ✅ | Video poster | `promo/video-poster.jpg` | Showcase art |
| ✅ | Feature: telemetry | `promo/feature-telemetry.png` | Showcase art |
| ✅ | Feature: Auto-Guard | `promo/feature-auto-guard.png` | Showcase art |
| ✅ | Feature: costs and quota | `promo/feature-costs-quota.png` | Showcase art |
| ✅ | Feature: day and night | `promo/feature-day-night.png` | Showcase art |
| ✅ | Feature: cheat sheet | `promo/feature-cheat-sheet.png` | Showcase art |

## Gallery

### The app

![Dark mode](images/app-dark.png)
*A thread in Draft & Malt, with the telemetry bar under the composer.*

![Light mode](images/app-light.png)
*The same thread in light mode. The moon button in the header switches back.*

<img src="images/hub.png" alt="Feature search" width="640">

*Every feature in one place: press `Ctrl+K` and type `Brew`. All 13 are listed.*

![Theme settings](images/themes.png)
*Draft & Malt sits alongside T3 Code's own themes.*

<img src="images/add-claude-account.png" alt="Add Claude account" width="450">

*A second Claude account, without signing out of the first.*

### Keeping costs down

![Telemetry bar](images/telemetry-bar.png)
*Cache time left, context used, and quota in one row.*

![Cache states](images/cache-states.png)
*Warm, last minute, expired. The Hand off button warms up as context fills.*

![Handoff](images/handoff-ready.png)
*The summary is written: continue in a fresh, cheap thread.*

![Auto-Guard](images/auto-guard.png)
*Background work paused before the context grew further.*

<img src="images/quota-popover.png" alt="Quota" width="450">

*Every limit window and when it resets. Claude reads as % used. Green while there is room, amber from 75% used, red from 90%. Nearly spent turns to foam.*

<img src="images/usage-projects.png" alt="Cost by project" width="640">

*Which project and thread used the most.*

<img src="images/cheat-sheet.png" alt="Token-saving cheat sheet" width="420">

*Which command to reach for, from the info button on the bar. Amber rows spend a lot.*

<img src="images/ultracode.png" alt="Ultracode with a High usage mark" width="420">

*The Ultracode switch in the model picker carries the same mark.*

<img src="images/recover.png" alt="Recover without AI" width="640">

*Thread menu: start a fresh thread from local notes, with the account you pick.*

<img src="images/orchestrate.png" alt="Orchestrate a task" width="360">

*A planner, a builder and a reviewer, with fallback accounts.*

<img src="images/antigravity-orchestrator.png" alt="Antigravity Orchestrator" width="300">

*Pick the model behind Orchestrator and how hard it thinks.*

### Updates

<img src="images/update-building.png" alt="Building" width="260">

*A new version building in the background.*

<img src="images/update-on-hold.png" alt="On hold" width="260">

*A newer T3 Code the mod does not fit yet. Nothing breaks.*

<img src="images/update-failed.png" alt="Failed" width="260">

*A build that really failed. The reason is in Settings → About.*

<img src="images/updating-overlay.png" alt="Updating" width="380">

*After you choose Update & Restart.*

<img src="images/update-window-dark.png" alt="Update window, dark" width="380"> <img src="images/update-window-light.png" alt="Update window, light" width="380">

*Shown while the app is closed and its files are swapped.*

### Setup

<img src="images/setup-welcome.png" alt="Setup ready" width="420"> <img src="images/setup-missing.png" alt="Setup with missing tools" width="420">

*Ready to install, or told exactly what to install first.*

<img src="images/setup-progress.png" alt="Setup installing" width="420"> <img src="images/setup-error.png" alt="Setup failed" width="420">

*Live progress, and a clear message with the log if something goes wrong.*

## Retaking a picture

Never capture your own app: it shows your projects, account names, and computer name.

- **Demo app.** Run the mod's source with an empty home folder and no copied data (`vp run dev --no-seed --home-dir <empty folder>`), set `T3CODE_ENVIRONMENT_LABEL` to a neutral name, add a made-up project, and use the free Replay (dev) provider. It reports no model name or cache window, so the two app overview pictures use temporary stand-ins for both. Revert those edits afterwards.
- **App components.** Render the component with sample values in a temporary browser test, save it with `page.screenshot`, then delete the test.
- **Windows scripts.** `lib/setup-ui.ps1` and `lib/update-splash.ps1` have a `-Snapshot` option that draws a window to a PNG without installing anything.

Look at every new picture before committing it.

### Showcase art

The pictures the [README](../README.md) opens with. They frame the screenshots above on a plain background, with no extra data and no logos but the mug.

<img src="promo/hero.png" alt="README banner" width="640">

*The banner, with the app in night and day.*

<img src="promo/video-poster.jpg" alt="Video poster" width="640">

*The poster that links to the 77-second tour.*

<img src="promo/feature-telemetry.png" alt="Telemetry card" width="420"> <img src="promo/feature-auto-guard.png" alt="Auto-Guard card" width="420">

<img src="promo/feature-costs-quota.png" alt="Costs and quota card" width="420"> <img src="promo/feature-day-night.png" alt="Day and night card" width="420">

<img src="promo/feature-cheat-sheet.png" alt="Cheat sheet card" width="420">

*One card for each headline feature.*
