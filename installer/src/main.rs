//! Self-contained one-click Windows installer for Brew & Build, an unofficial T3 Code mod.
//!
//! Zero external crates, zero sidecar DLLs, and zero console windows (`windows_subsystem = "windows"`
//! with `CREATE_NO_WINDOW`). Unpacks to a scratch folder and hands over to `lib/setup-ui.ps1`,
//! which confirms, installs, and opens the mod, or does it unattended with `--silent`.

#![cfg_attr(not(test), windows_subsystem = "windows")]

use std::env;
use std::ffi::OsStr;
use std::fs;
use std::io::Write;
use std::os::windows::ffi::OsStrExt;
use std::os::windows::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::{Command, ExitCode, Stdio};
use std::ptr::null_mut;

const MOD_NAME: &str = "t3code-telemetry-mod";
const CREATE_NO_WINDOW: u32 = 0x0800_0000;
const APP_FOLDER_NAMES: [&str; 6] = [
    "t3code",
    "t3-code",
    "t3code-nightly",
    "t3-code-nightly",
    "T3 Code",
    "T3 Code (Nightly)",
];
const CHANGELOG_TEXT: &str = include_str!("../../CHANGELOG.md");

struct EmbeddedFile {
    rel_path: &'static str,
    bytes: &'static [u8],
}

macro_rules! payload {
    ($($path:literal),+ $(,)?) => {
        &[$(EmbeddedFile {
            rel_path: $path,
            bytes: include_bytes!(concat!("../../", $path)),
        }),+]
    };
}

const PAYLOAD: &[EmbeddedFile] = payload![
    "t3-mod.ps1",
    "install.ps1",
    "README.md",
    "CREDITS.md",
    "CHANGELOG.md",
    "RELEASE_MANIFEST.json",
    "LICENSE",
    "assets/app.ico",
    "assets/app.png",
    "lib/t3mod.cjs",
    "lib/paths.ps1",
    "lib/release.ps1",
    "lib/setup-ui.ps1",
    "lib/update-splash.ps1",
    "lib/launch-hidden.vbs",
    "patches/0.1.15/brew-and-build.patch",
    "patches/0.1.15/base.txt",
    "patches/0.1.16/brew-and-build.patch",
    "patches/0.1.16/base.txt",
];

struct Options {
    app: Option<String>,
    source_dir: Option<PathBuf>,
    extract_only: bool,
    uninstall: bool,
    silent: bool,
    show_help: bool,
}

fn is_silent_flag(arg: &str) -> bool {
    ["--silent", "-silent", "/silent", "/s", "--no-pause"]
        .iter()
        .any(|flag| arg.eq_ignore_ascii_case(flag))
}

fn parse_args(args: &[String]) -> Result<Options, String> {
    let mut opts = Options {
        app: None,
        source_dir: None,
        extract_only: false,
        uninstall: false,
        silent: false,
        show_help: false,
    };
    let mut i = 0;
    while i < args.len() {
        match args[i].as_str() {
            "-h" | "--help" | "/?" => opts.show_help = true,
            "--extract-only" => opts.extract_only = true,
            "--uninstall" => opts.uninstall = true,
            flag if is_silent_flag(flag) => opts.silent = true,
            "--app" | "-App" => {
                let value = args
                    .get(i + 1)
                    .ok_or_else(|| format!("Missing value for {}", args[i]))?;
                opts.app = Some(value.clone());
                i += 1;
            }
            "--source-dir" => {
                let value = args
                    .get(i + 1)
                    .ok_or_else(|| format!("Missing value for {}", args[i]))?;
                opts.source_dir = Some(PathBuf::from(value));
                i += 1;
            }
            other => return Err(format!("Unexpected argument: {other}")),
        }
        i += 1;
    }
    Ok(opts)
}

fn parse_latest_changelog_version(text: &str) -> String {
    for raw in text.lines() {
        let line = raw.trim();
        if let Some(rest) = line.strip_prefix("## ") {
            return rest.trim().to_string();
        }
    }
    String::from("(unknown version)")
}

fn strip_ansi(text: &str) -> String {
    let mut out = String::with_capacity(text.len());
    let mut chars = text.chars().peekable();
    while let Some(c) = chars.next() {
        if c == '\x1b' && chars.peek() == Some(&'[') {
            chars.next();
            for next in chars.by_ref() {
                if next.is_ascii_alphabetic() {
                    break;
                }
            }
            continue;
        }
        out.push(c);
    }
    out
}

/// A silent run has no window, so a failure that stops it early is written to update.log.
fn log_failure(message: &str) {
    let Ok(local) = env::var("LOCALAPPDATA") else {
        return;
    };
    let folder = Path::new(&local).join(MOD_NAME);
    let _ = fs::create_dir_all(&folder);
    if let Ok(mut log) = fs::OpenOptions::new()
        .create(true)
        .append(true)
        .open(folder.join("update.log"))
    {
        let _ = writeln!(log, "setup: {message}");
    }
}

fn default_source_dir() -> Result<PathBuf, String> {
    let local_app_data = env::var("LOCALAPPDATA")
        .ok()
        .filter(|v| !v.trim().is_empty())
        .ok_or_else(|| "LOCALAPPDATA environment variable is not set.".to_string())?;
    Ok(Path::new(&local_app_data).join(MOD_NAME).join("source"))
}

fn find_stock_t3_code(explicit: Option<&str>) -> Option<PathBuf> {
    if let Some(raw) = explicit.map(str::trim).filter(|s| !s.is_empty()) {
        let candidate = PathBuf::from(raw);
        let dir = if candidate.is_file() {
            candidate.parent().map(Path::to_path_buf)?
        } else if candidate.is_dir() {
            candidate
        } else {
            return None;
        };
        if dir.join("resources").join("app.asar").is_file() {
            return Some(dir);
        }
        return None;
    }
    let mut bases = Vec::new();
    if let Ok(local) = env::var("LOCALAPPDATA") {
        bases.push(PathBuf::from(local).join("Programs"));
    }
    if let Ok(pf) = env::var("ProgramFiles") {
        bases.push(PathBuf::from(pf));
    }
    for base in bases {
        for name in APP_FOLDER_NAMES {
            let dir = base.join(name);
            if dir.join("resources").join("app.asar").is_file() {
                return Some(dir);
            }
        }
    }
    None
}

fn extract_payload(target_dir: &Path) -> Result<(), String> {
    fs::create_dir_all(target_dir)
        .map_err(|e| format!("Could not create {}: {e}", target_dir.display()))?;
    for entry in PAYLOAD {
        let dest = target_dir.join(entry.rel_path);
        if let Some(parent) = dest.parent() {
            fs::create_dir_all(parent)
                .map_err(|e| format!("Could not create {}: {e}", parent.display()))?;
        }
        fs::write(&dest, entry.bytes)
            .map_err(|e| format!("Could not write {}: {e}", dest.display()))?;
    }
    Ok(())
}

// --- Minimal Native Win32 FFI (MessageBoxW) ---------------------------------------------------

#[allow(non_snake_case, clippy::upper_case_acronyms)]
mod win32 {
    use std::ffi::c_void;

    pub type HWND = *mut c_void;
    pub type UINT = u32;

    pub const MB_OK: UINT = 0x0000_0000;
    pub const MB_OKCANCEL: UINT = 0x0000_0001;
    pub const MB_ICONERROR: UINT = 0x0000_0010;
    pub const MB_ICONWARNING: UINT = 0x0000_0030;
    pub const MB_ICONINFORMATION: UINT = 0x0000_0040;

    pub const IDOK: i32 = 1;

    #[link(name = "user32")]
    extern "system" {
        pub fn MessageBoxW(hWnd: HWND, lpText: *const u16, lpCaption: *const u16, uType: UINT) -> i32;
    }
}

fn to_wide(s: &str) -> Vec<u16> {
    OsStr::new(s).encode_wide().chain(Some(0)).collect()
}

fn msg_box(title: &str, body: &str, flags: win32::UINT) -> i32 {
    let msg_w = to_wide(body);
    let cap_w = to_wide(title);
    unsafe { win32::MessageBoxW(null_mut(), msg_w.as_ptr(), cap_w.as_ptr(), flags) }
}

/// Runs one `t3-mod` command from the extracted payload, hidden, and returns what it printed.
fn run_mod_command(source_dir: &Path, command: &str) -> Result<String, String> {
    let script = source_dir.join("t3-mod.ps1");
    let output = Command::new("powershell.exe")
        .current_dir(env::temp_dir())
        .args(["-NoProfile", "-ExecutionPolicy", "Bypass", "-File"])
        .arg(&script)
        .arg(command)
        .creation_flags(CREATE_NO_WINDOW)
        .stdin(Stdio::null())
        .output()
        .map_err(|e| format!("Failed to launch PowerShell: {e}"))?;
    let text = strip_ansi(&String::from_utf8_lossy(&output.stdout));
    if output.status.success() {
        Ok(text.trim().to_string())
    } else {
        let error = strip_ansi(&String::from_utf8_lossy(&output.stderr));
        Err(format!("{text}\n{error}").trim().to_string())
    }
}

/// Reverts the mod. The stock app and its shortcut are never changed, so removal restores them.
fn run_uninstall(opts: &Options) -> Result<(), String> {
    let title = "Brew & Build (Mod) Uninstall";
    if !opts.silent
        && msg_box(
            title,
            "Remove Brew & Build (Mod)?\n\n\
             This removes its patched copy, build cache, shortcut and t3-mod command.\n\
             The official T3 Code app and your threads are not touched.\n\n\
             Quit the mod before continuing.",
            win32::MB_OKCANCEL | win32::MB_ICONWARNING,
        ) != win32::IDOK
    {
        return Ok(());
    }
    // A throwaway copy of the script: uninstalling deletes the usual source folder.
    let scratch = env::temp_dir().join(format!("t3mod-uninstall-{}", std::process::id()));
    extract_payload(&scratch)?;
    let result = run_mod_command(&scratch, "uninstall");
    let _ = fs::remove_dir_all(&scratch);
    let report = result?;
    if !opts.silent {
        msg_box(title, &report, win32::MB_OK | win32::MB_ICONINFORMATION);
    }
    Ok(())
}

/// The exit code setup-ui.ps1 uses once its window has shown the failure itself.
const FAILURE_ALREADY_SHOWN: i32 = 2;

fn run_setup_script(opts: &Options, source_dir: &Path, stock_dir: &Path) -> Result<u8, String> {
    let scratch = env::temp_dir().join(format!("t3mod-setup-{}", std::process::id()));
    extract_payload(&scratch)?;
    let mut command = Command::new("powershell.exe");
    command
        .current_dir(env::temp_dir())
        .args(["-NoProfile", "-STA", "-ExecutionPolicy", "Bypass", "-File"])
        .arg(scratch.join("lib").join("setup-ui.ps1"))
        .arg("-SourceDir")
        .arg(source_dir)
        .arg("-App")
        .arg(stock_dir)
        .arg("-Version")
        .arg(parse_latest_changelog_version(CHANGELOG_TEXT))
        .creation_flags(CREATE_NO_WINDOW)
        .stdin(Stdio::null())
        .stdout(Stdio::null());
    if opts.silent {
        command.arg("-Silent");
    }
    let output = command
        .output()
        .map_err(|e| format!("Failed to launch PowerShell: {e}"));
    let _ = fs::remove_dir_all(&scratch);
    let output = output?;
    let code = output.status.code().unwrap_or(1);
    // Silent runs report through the exit code and update.log alone.
    if opts.silent || code == 0 || code == FAILURE_ALREADY_SHOWN {
        return Ok(u8::try_from(code).unwrap_or(1));
    }
    Err(format!(
        "The setup window could not run (exit code {code}).\n\n{}",
        strip_ansi(&String::from_utf8_lossy(&output.stderr)).trim()
    ))
}

fn run_one_click(opts: &Options) -> Result<u8, String> {
    let source_dir = match &opts.source_dir {
        Some(dir) => dir.clone(),
        None => default_source_dir()?,
    };

    if opts.extract_only {
        extract_payload(&source_dir)?;
        return Ok(0);
    }

    if opts.uninstall {
        run_uninstall(opts)?;
        return Ok(0);
    }

    let stock_dir = find_stock_t3_code(opts.app.as_deref()).ok_or_else(|| {
        "T3 Code was not found on this PC.\n\n\
         Install the official T3 Code desktop app from https://t3.codes first, then run this\n\
         setup again (or pass --app \"<path to T3 Code folder>\")."
            .to_string()
    })?;

    run_setup_script(opts, &source_dir, &stock_dir)
}

fn main() -> ExitCode {
    let args: Vec<String> = env::args().skip(1).collect();
    let silent = args.iter().any(|arg| is_silent_flag(arg));
    let opts = match parse_args(&args) {
        Ok(opts) => opts,
        Err(message) => {
            if silent {
                log_failure(&message);
            } else {
                msg_box(
                    "Brew & Build (Mod) Setup",
                    &message,
                    win32::MB_OK | win32::MB_ICONERROR,
                );
            }
            return ExitCode::from(1);
        }
    };

    if opts.show_help {
        let ver = parse_latest_changelog_version(CHANGELOG_TEXT);
        let help = format!(
            "Brew & Build (Mod) Setup ({ver})\n\n\
             Double-click BrewAndBuild-Setup.exe for a guided install with live progress.\n\n\
             CLI flags:\n\
               --app <folder>        Specify T3 Code installation folder\n\
               --source-dir <dir>    Override extracted source directory\n\
               --extract-only        Extract embedded files without running install\n\
               --uninstall           Remove the mod and keep the official app\n\
               --silent, -Silent     Install with no window; the result goes to update.log"
        );
        msg_box(
            "Brew & Build (Mod) Setup",
            &help,
            win32::MB_OK | win32::MB_ICONINFORMATION,
        );
        return ExitCode::SUCCESS;
    }

    match run_one_click(&opts) {
        Ok(code) => ExitCode::from(code),
        Err(message) => {
            if opts.silent {
                log_failure(&message);
            } else {
                msg_box(
                    "Brew & Build (Mod) Setup",
                    &message,
                    win32::MB_OK | win32::MB_ICONERROR,
                );
            }
            ExitCode::from(1)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn embeds_all_required_mod_files() {
        let names: Vec<&str> = PAYLOAD.iter().map(|entry| entry.rel_path).collect();
        for required in [
            "t3-mod.ps1",
            "install.ps1",
            "CHANGELOG.md",
            "assets/app.ico",
            "assets/app.png",
            "lib/t3mod.cjs",
            "lib/paths.ps1",
            "lib/release.ps1",
            "lib/setup-ui.ps1",
            "lib/update-splash.ps1",
            "lib/launch-hidden.vbs",
            "patches/0.1.15/brew-and-build.patch",
            "patches/0.1.15/base.txt",
            "patches/0.1.16/brew-and-build.patch",
            "patches/0.1.16/base.txt",
        ] {
            assert!(names.contains(&required), "missing {required}");
        }
        assert!(PAYLOAD.iter().all(|entry| !entry.bytes.is_empty()));
    }

    #[test]
    fn parses_latest_changelog_version() {
        let version = parse_latest_changelog_version(CHANGELOG_TEXT);
        assert!(
            version.starts_with("v0.1.16-mod"),
            "unexpected version: {version}"
        );
    }

    #[test]
    fn extracts_payload_to_durable_folder() {
        let dir = env::temp_dir().join(format!("brew-setup-test-{}", std::process::id()));
        let _ = fs::remove_dir_all(&dir);
        extract_payload(&dir).expect("extract_payload");
        assert!(dir.join("t3-mod.ps1").is_file());
        assert!(dir.join("CHANGELOG.md").is_file());
        assert!(dir.join("assets").join("app.ico").is_file());
        assert!(dir.join("lib").join("launch-hidden.vbs").is_file());
        assert!(dir
            .join("patches")
            .join("0.1.16")
            .join("brew-and-build.patch")
            .is_file());
        let _ = fs::remove_dir_all(&dir);
    }

    #[test]
    fn parses_cli_flags() {
        let opts = parse_args(&[
            "--app".into(),
            "C:\\T3".into(),
            "--extract-only".into(),
            "--silent".into(),
            "--uninstall".into(),
        ])
        .expect("parse_args");
        assert_eq!(opts.app.as_deref(), Some("C:\\T3"));
        assert!(opts.extract_only);
        assert!(opts.silent);
        assert!(opts.uninstall);
        assert!(parse_args(&["--app".into()]).is_err());
    }

    #[test]
    fn accepts_silent_spellings_and_strips_ansi() {
        for flag in ["--silent", "-Silent", "/S", "--no-pause"] {
            assert!(parse_args(&[flag.into()]).expect(flag).silent, "{flag}");
        }
        assert_eq!(strip_ansi("\x1b[33mwarning\x1b[39m"), "warning");
    }
}
