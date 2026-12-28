# Updates

Brew & Build updates itself. You download the installer once.

1. It checks this repository's latest GitHub release shortly after it starts, then every hour.
2. A new version downloads in the background. Updates are normally small, usually a few MB. The full package, about 325 MB, is downloaded only when you come from an older version or skipped a release. After a small delta download finishes, the pill shows **Preparing…** for about 20 to 30 seconds while the update package is assembled locally.
3. When it is ready you see **Update ready**. Choose **Restart now**, or carry on: it installs when you close the app. After **Restart now** the window closes, and Brew & Build opens again by itself, usually within 30 seconds.

The download is checked against the checksum published with the release. That catches a broken download. It is **not** a signature: it trusts whoever can publish releases to this repository.

**Settings → About** shows your version and the T3 Code release it is built from.

## Turn updates off

Add a Windows user environment variable named `T3CODE_DISABLE_AUTO_UPDATE` with the value `1`, then restart the app. Remove it to turn updates back on.

## Going back

Brew & Build never moves to a lower version by itself. To go back, uninstall it in **Windows Settings → Apps**, then run the installer from the older release. Your data in `%USERPROFILE%\.brewandbuild` stays. A newer version may have changed that data in a way an older one cannot read.
