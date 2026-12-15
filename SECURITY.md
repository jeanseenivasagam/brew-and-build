# Security

Brew & Build is an unofficial mod for the T3 Code desktop app. It is not made by or affiliated with T3 Tools, Inc. Problems in T3 Code itself belong with [T3 Code](https://github.com/pingdotgg/t3code), not here.

## Reporting a problem

Please report a vulnerability privately: open the **Security** tab of [this repository](https://github.com/jeanseenivasagam/brew-and-build) and choose **Report a vulnerability**. Please do not post details in a public issue first.

Do not include sign-in tokens, API keys, or your Windows user name in a report. If you attach `update.log`, read it first: it contains file paths.

This is a one-person project, so replies are best effort. Only the latest release is supported.

## What stays on your computer

- The mod adds no analytics, tracking, or account of its own. Readouts, notes, and settings stay on your PC, under `%LOCALAPPDATA%\t3code-telemetry-mod` and your normal T3 Code data folder.
- The limit readouts use the sign-in that each provider's own tool already keeps, and ask only that provider's own service how much is left. The mod does not copy a sign-in anywhere else.
- Recover without AI builds its notes from your local thread data. Nothing is sent anywhere until you start the new thread with an account you chose.
- The Orchestrator runs on the accounts you pick, in your own project folder. It does not run on its own.

## The only network use of the mod

- It checks this repository's latest GitHub release every few hours, unless you turn that off. See [docs/updates.md](docs/updates.md).
- It downloads the T3 Code source from GitHub to build the patched copy.

A downloaded release is checked against the SHA-256 published with it. That catches a broken or altered download. It is not a signature, so it trusts whoever can publish releases to this repository.

## Honest limits

- Windows 10 and 11 only. The setup and updater are PowerShell scripts.
- The setup program is not code-signed, so Windows asks you to confirm it. You can compare it with `SHA256SUMS.txt` from the release.
- Scripts run with `-ExecutionPolicy Bypass` for their own process only. Your machine setting is not changed.
- Labels added by the mod are English only.
- It works with the T3 Code version named in each release. Other versions are not supported.

## Removing it

`t3-mod uninstall` removes the mod. Your T3 Code and your data stay. See [docs/installation.md](docs/installation.md#uninstall).
