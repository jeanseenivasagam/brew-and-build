# Security

Brew & Build is an unofficial fork based on the T3 Code source code. It is not made by or affiliated with T3 Tools, Inc.

## Reporting a problem

Please report a vulnerability privately: open the **Security** tab of [this repository](https://github.com/jeanseenivasagam/brew-and-build) and choose **Report a vulnerability**. Please do not post details in a public issue first.

Do not include sign-in tokens, API keys, or your Windows user name in a report. Logs contain file paths, so read them first.

This is a one-person project, so replies are best effort. Only the latest release is supported.

## What stays on your computer

- Brew & Build sends no usage analytics and has no account of its own.
- Threads, settings and notes are kept in `%USERPROFILE%\.brewandbuild`.
- The limit readouts use the sign-in that each provider's own tool keeps, and ask only that provider how much is left.

## Network use

- The AI providers you sign in to.
- GitHub, for updates and for the list of available models.
- Google, for the icons of websites linked in your threads.

## Honest limits

- Windows 11 only.
- The installer and app are not code-signed, so Windows asks you to confirm them. You can compare the installer with `SHA256SUMS.txt` from the release.
- Updates are checked against the checksum in the release. That is not a signature: it trusts whoever can publish releases to this repository.
- Security fixes from T3 Code arrive only when Brew & Build moves to the release that has them.
- Text added by Brew & Build is English only in places.

## Removing it

Uninstall it in **Windows Settings → Apps**. Your data stays until you delete `%USERPROFILE%\.brewandbuild`.
