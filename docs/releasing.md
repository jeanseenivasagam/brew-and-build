# Releasing

Installed copies update from the latest GitHub Release of the repository named in `lib\release.ps1` and `RELEASE_MANIFEST.json`. Publishing a release therefore sends code to every user's PC. Publish only what you have built and tested.

## What you need

- Rust (MSVC, or the GNU toolchain with WinLibs) to build the setup program
- The [GitHub CLI](https://cli.github.com), signed in with `gh auth login`, for `-Publish`
- [safe-anything 1.2.1](https://github.com/erkamyaman/safe-anything/releases/tag/v1.2.1): check the Windows zip against its `SHA256SUMS` and put `safe-anything.exe` in `%LOCALAPPDATA%\Programs\safe-anything\1.2.1\`
- Two-factor authentication on the GitHub account. Whoever can publish releases here controls what users install

## Steps

1. **Update the patch** if the app changed. In the app worktree, commit everything, then export one squashed commit on top of the upstream base. Leave out the generated translation catalogs, which the build recreates:

   ```bash
   BASE=$(cat <repo>/patches/0.1.16/base.txt)
   SQUASH=$(git commit-tree "HEAD^{tree}" -p "$BASE" -m "Brew & Build: unofficial mod for T3 Code 0.1.16")
   git format-patch --full-index --binary "$BASE..$SQUASH" --stdout -- . \
     ':(exclude)apps/web/src/i18n/translations' ':(exclude)apps/mobile/src/i18n/translations' \
     > <repo>/patches/0.1.16/brew-and-build.patch
   ```

   Commit with the identity you want published: the patch carries the author.

2. **For a new T3 Code version**, add `patches\<version>\brew-and-build.patch` and `base.txt` (the full upstream commit), and list both in `installer\src\main.rs`. Keeping the previous folder lets people who have not updated T3 Code yet receive fixes.
3. **Name the version** `v<T3 Code version>-mod.<number>` at the top of both `CHANGELOG.md` and `RELEASE_MANIFEST.json`. Numbers must only go up: installed copies ignore anything not newer.
4. **Commit and push.**
5. **Dry run.** Runs the tests, builds the setup program, scans what ships with `installer\safety-check.ps1`, and writes the release files to `dist\release\<version>\` without uploading:

   ```powershell
   .\installer\release.ps1
   ```

6. **Publish.** Needs a clean working tree and a pushed commit:

   ```powershell
   .\installer\release.ps1 -Publish
   ```

## The release files

| File | Purpose |
| --- | --- |
| `BrewAndBuild-Setup.exe` | What new users download |
| `BrewAndBuild-<version>.zip` | What installed copies download |
| `update.json` | `version`, `asset`, and `sha256`, read from `releases/latest/download/` |
| `SHA256SUMS.txt` | For people who check downloads by hand |

Only files tracked by Git are packaged, and the script stops if a file contains your user folder, computer name, or an AI attribution address.

A draft or pre-release is not "latest", so installed copies ignore it. To withdraw a bad release, publish a higher number with the fix. Deleting it only stops new downloads.

## Tests

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\mod.tests.ps1   # scripts
cargo test --manifest-path installer\Cargo.toml                             # setup program
```

One script test opens the real setup window for a few seconds, with stand-in install steps. It installs nothing and closes no app.

The app's own tests run in the app worktree with `vp test run <files>`.

Do not try the real installer on a PC where you are working in T3 Code: it closes the app and any task running in it.
