fn main() {
    #[cfg(not(target_os = "android"))]
    horizon_zero_v3::run_desktop();
}
