use std::env;
use std::path::PathBuf;
use std::process::Command;

fn main() {
    println!("cargo:rerun-if-changed=assets/icon/horizon-zero.rc");
    println!("cargo:rerun-if-changed=assets/icon/horizon-zero.ico");

    if env::var("CARGO_CFG_TARGET_OS").as_deref() != Ok("windows") {
        return;
    }

    let out_dir = PathBuf::from(env::var("OUT_DIR").expect("OUT_DIR not set"));
    let obj_path = out_dir.join("horizon_zero_res.o");
    let rc_path = PathBuf::from("assets/icon/horizon-zero.rc");

    let windres_target = match env::var("CARGO_CFG_TARGET_ARCH").as_deref() {
        Ok("aarch64") => "aarch64-w64-mingw32",
        Ok("x86_64") => "x86_64-w64-mingw32",
        Ok("x86") => "i686-w64-mingw32",
        other => panic!("Unsupported Windows arch for resource embedding: {other:?}"),
    };

    let tool = ["llvm-windres", "windres"]
        .into_iter()
        .find(|cand| {
            Command::new(cand)
                .arg("--version")
                .output()
                .map(|o| o.status.success())
                .unwrap_or(false)
        })
        .expect("Could not find llvm-windres or windres to embed Windows icon & version info");

    let status = Command::new(tool)
        .args([
            "-I.",
            "-O",
            "coff",
            &format!("--target={windres_target}"),
            rc_path.to_str().unwrap(),
            "-o",
            obj_path.to_str().unwrap(),
        ])
        .status()
        .expect("Failed to execute windres");

    assert!(status.success(), "{tool} failed with status {status}");
    println!("cargo:rustc-link-arg-bins={}", obj_path.display());
}
