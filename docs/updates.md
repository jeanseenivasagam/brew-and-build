# Updates

## New releases of the mod

While the mod is open, it checks this repository's latest GitHub Release every few hours. When there is a newer one, it:

1. Downloads the release zip.
2. Checks it against the SHA-256 published with the release. A download that does not match is thrown away, and nothing changes.
3. Asks before building. Choose **Build now**, or the update button, when your computer has a few minutes to spare.
4. Builds the new version in the background. The update button shows the progress, or **Waiting…** while another update task finishes first.
5. Shows **Ready to update**. Choose **Update & Restart** when it suits you.

<img src="images/update-building.png" alt="Update button showing build progress" width="260">

Because the new version is already built, the restart only swaps it in. If anything fails at that point, the previous version opens again.

<img src="images/updating-overlay.png" alt="The mod closing to apply an update" width="380">
<img src="images/update-window-dark.png" alt="The update window shown while files are swapped" width="380">

Nothing restarts until you ask it to.

### What the SHA-256 check does and does not do

It catches a broken or altered download. It is **not** a signature: it trusts whoever can publish releases to this repository. If you would rather review each change first, turn automatic checks off.

### Turn checks on or off

```powershell
t3-mod updates        # check now
t3-mod updates off    # stop asking GitHub
t3-mod updates on
```

With checks off, you can still update by hand: download a newer setup program and run it, or `git pull` the folder you installed from. The mod notices a newer copy in that folder.

If GitHub cannot be reached, the mod carries on as it is and tries again later.

### Coming from a version before v0.1.15-mod.4

Older private builds do not check GitHub. Run the current `BrewAndBuild-Setup.exe` once; updates arrive by themselves after that.

## New releases of T3 Code

The mod handles these too. When T3 Code publishes a release, the app downloads it and asks before building the mod for it. Once that is built it offers **Update & Restart**. That one restart installs T3 Code and the rebuilt mod together, so it takes longer.

The official app can also update itself while you are not using the mod. The next time you open the mod, it says so. Run:

```powershell
t3-mod update
```

## "On hold" and "Build failed"

These mean different things. In both cases your current version keeps working and nothing is installed.

| You see | Meaning | What to do |
| --- | --- | --- |
| <img src="images/update-on-hold.png" alt="Version on hold" width="200"> | The mod's changes do not fit the newer T3 Code yet | Wait. A new mod release will pick it up by itself |
| <img src="images/update-failed.png" alt="Build failed" width="200"> | The build itself broke, for example a download stopped or the disk is full | Open [the log](troubleshooting.md#the-log), fix the cause, then run `t3-mod update` |

**Settings → About** shows the reason for either one. Installing a held T3 Code release yourself, outside the mod, does not help: the mod cannot be built for it until a new mod release arrives.
