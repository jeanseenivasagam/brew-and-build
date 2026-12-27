# Credits

## T3 Code

Brew & Build exists because of [**T3 Code**](https://github.com/pingdotgg/t3code) by
[T3 Tools, Inc.](https://t3.codes) and its contributors. The interface, the server, the provider
adapters and almost every line that runs are theirs. Brew & Build is a set of changes on top.

**Brew & Build is an unofficial fork based on the T3 Code source code. It is not affiliated with,
endorsed by, or maintained by T3 Tools, Inc.**

- The repository holds the changes as patch files. The build fetches T3 Code at one pinned commit,
  applies them, replaces its names and icons, and packages the result.
- The releases contain that built app, including T3 Code's code under its MIT license, which ships
  inside the app as `resources\LICENSE.txt` and is reproduced in [LICENSE](LICENSE).
- "T3 Code", "T3 Connect" and "T3 Tools" are trademarks of T3 Tools, Inc., used here only to say
  what this app is built from. See T3 Code's
  [trademark policy](https://github.com/pingdotgg/t3code/blob/main/TRADEMARK.md).

Please report problems with Brew & Build here, not to the T3 Code project.

## Chatbox companion

The animated chatbox companion is powered by [**busy-clawd**](https://github.com/samyin999/busy-clawd)
by samyin999 (MIT License, Copyright (c) 2026 samyin999), adapted to run from Brew & Build's
provider-agnostic thread state. The MIT license covers the code only; the Clawd character belongs to
Anthropic.

## Tools used to build it

- [Velopack](https://velopack.io) makes the installer and the automatic updates.
- [Electron](https://www.electronjs.org) and [electron-builder](https://www.electron.build) package the app.
- [Vite+](https://viteplus.dev) and [Rust](https://www.rust-lang.org) build it.

## Other names and marks

Claude and Claude Code (Anthropic), Antigravity and Gemini (Google), DeepSeek (DeepSeek), and
Windows (Microsoft) are trademarks of their owners. Their names and marks appear only to identify
the services you connect to. None of those companies endorses this app.
