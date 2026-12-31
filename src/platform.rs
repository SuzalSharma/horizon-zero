//! Cross-platform asset, storage & logging abstraction (Windows Desktop + Android APK).
use std::path::PathBuf;

#[cfg(target_os = "android")]
static ANDROID_APP: std::sync::OnceLock<winit::platform::android::activity::AndroidApp> =
    std::sync::OnceLock::new();

#[cfg(target_os = "android")]
pub fn set_android_app(app: winit::platform::android::activity::AndroidApp) {
    let _ = ANDROID_APP.set(app);
}

#[cfg(target_os = "android")]
pub fn android_app() -> Option<&'static winit::platform::android::activity::AndroidApp> {
    ANDROID_APP.get()
}

pub fn read_asset(rel: &str) -> Option<Vec<u8>> {
    #[cfg(target_os = "android")]
    {
        use std::ffi::CString;
        use std::io::Read;
        let app = ANDROID_APP.get()?;
        let normalized = rel.replace('\\', "/");
        let cstr = CString::new(normalized).ok()?;
        let mut asset = app.asset_manager().open(&cstr)?;
        let mut buf = Vec::with_capacity(asset.length());
        asset.read_to_end(&mut buf).ok()?;
        Some(buf)
    }
    #[cfg(not(target_os = "android"))]
    {
        let mut candidates = Vec::new();
        if let Ok(mut exe) = std::env::current_exe() {
            exe.pop();
            candidates.push(exe.join("assets").join(rel));
            if let Some(p1) = exe.parent() {
                if let Some(p2) = p1.parent() {
                    candidates.push(p2.join("assets").join(rel));
                }
            }
        }
        candidates.push(PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("assets").join(rel));
        candidates.into_iter().find(|p| p.exists()).and_then(|p| std::fs::read(p).ok())
    }
}

pub fn settings_dir() -> PathBuf {
    #[cfg(target_os = "android")]
    {
        if let Some(p) = ANDROID_APP.get().and_then(|a| a.internal_data_path()) {
            return p;
        }
        PathBuf::from(".")
    }
    #[cfg(not(target_os = "android"))]
    {
        let mut p = std::env::current_exe().unwrap_or_else(|_| PathBuf::from("."));
        p.pop();
        p
    }
}

#[cfg(not(target_os = "android"))]
pub fn captures_dir() -> PathBuf {
    let mut d = settings_dir();
    d.push("captures");
    d
}

#[cfg(target_os = "android")]
pub fn captures_dir() -> PathBuf {
    let mut d = ANDROID_APP
        .get()
        .and_then(|a| a.external_data_path())
        .unwrap_or_else(settings_dir);
    d.push("captures");
    d
}

#[cfg(target_os = "android")]
extern "C" {
    fn __android_log_write(prio: i32, tag: *const std::ffi::c_char, text: *const std::ffi::c_char) -> i32;
}

pub fn log_info(msg: &str) {
    #[cfg(target_os = "android")]
    unsafe {
        if let (Ok(tag), Ok(cmsg)) = (
            std::ffi::CString::new("HorizonZeroV3"),
            std::ffi::CString::new(msg),
        ) {
            __android_log_write(4, tag.as_ptr(), cmsg.as_ptr());
        }
    }
    #[cfg(not(target_os = "android"))]
    {
        println!("{msg}");
    }
}

pub fn log_err(msg: &str) {
    #[cfg(target_os = "android")]
    unsafe {
        if let (Ok(tag), Ok(cmsg)) = (
            std::ffi::CString::new("HorizonZeroV3"),
            std::ffi::CString::new(msg),
        ) {
            __android_log_write(6, tag.as_ptr(), cmsg.as_ptr());
        }
    }
    #[cfg(not(target_os = "android"))]
    {
        eprintln!("{msg}");
    }
}
