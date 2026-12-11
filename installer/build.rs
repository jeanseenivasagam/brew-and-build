//! Embeds the Brew & Build beer mug application icon into the setup program.

use std::env;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

fn main() {
    println!("cargo:rerun-if-changed=build.rs");
    println!("cargo:rerun-if-changed=../assets/app.ico");

    let manifest_dir = PathBuf::from(env::var("CARGO_MANIFEST_DIR").expect("CARGO_MANIFEST_DIR"));
    let ico_src = manifest_dir.join("..").join("assets").join("app.ico");
    assert!(ico_src.is_file(), "Missing icon at {}", ico_src.display());

    let out_dir = PathBuf::from(env::var("OUT_DIR").expect("OUT_DIR"));
    let ico_copy = out_dir.join("app.ico");
    let rc_path = out_dir.join("app_icon.rc");
    let obj_path = out_dir.join("app_icon.o");
    fs::copy(&ico_src, &ico_copy).expect("copy app.ico to OUT_DIR");
    fs::write(&rc_path, "1 ICON \"app.ico\"\n").expect("write app_icon.rc");

    let cc = env::var("CARGO_TARGET_X86_64_PC_WINDOWS_GNU_LINKER").unwrap_or_default();
    let windres = Path::new(&cc)
        .parent()
        .and_then(|dir| {
            ["windres.exe", "x86_64-w64-mingw32-windres.exe"]
                .into_iter()
                .map(|name| dir.join(name))
                .find(|p| p.is_file())
        })
        .map(|p| p.to_string_lossy().into_owned())
        .unwrap_or_else(|| "windres".to_string());

    let status = Command::new(&windres)
        .current_dir(&out_dir)
        .args(["app_icon.rc", "-O", "coff", "-o", "app_icon.o"])
        .status()
        .expect("failed to invoke windres");
    assert!(
        status.success() && obj_path.is_file(),
        "windres failed compiling app_icon.rc"
    );

    println!("cargo:rustc-link-arg-bin=brew-and-build-setup={}", obj_path.display());
}
