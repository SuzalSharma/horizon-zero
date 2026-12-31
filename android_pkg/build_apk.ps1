param(
    [string]$Version = "3.0.1",
    [switch]$SkipCargo
)

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$sdk  = 'C:\Users\suraj\AppData\Local\Android\Sdk'
$bt   = "$sdk\build-tools\35.0.1"
$ndk  = "$sdk\ndk\27.3.13750724"
$ndkBin = "$ndk\toolchains\llvm\prebuilt\windows-x86_64\bin"
$jar  = "$sdk\platforms\android-35\android.jar"
$targetDir = 'C:\Users\suraj\.gemini\antigravity\scratch\horizon-zero-rs\target'

$env:ANDROID_HOME = $sdk
$env:ANDROID_NDK_HOME = $ndk
$env:JAVA_HOME = 'C:\Program Files\Eclipse Adoptium\jdk-8.0.514.1-hotspot'

if (-not $SkipCargo) {
    $env:CARGO_TARGET_DIR = $targetDir
    $env:CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER = "$ndkBin\aarch64-linux-android26-clang.cmd"
    $env:CC_aarch64_linux_android = "$ndkBin\aarch64-linux-android26-clang.cmd"
    $env:CXX_aarch64_linux_android = "$ndkBin\aarch64-linux-android26-clang++.cmd"
    $env:AR_aarch64_linux_android = "$ndkBin\llvm-ar.exe"
    $env:CARGO_TARGET_AARCH64_LINUX_ANDROID_RUSTFLAGS = '-C link-arg=-Wl,-z,max-page-size=16384'
    Push-Location $root
    try {
        cargo build --release --lib --target aarch64-linux-android
        if ($LASTEXITCODE -ne 0) { throw "Android cargo build failed ($LASTEXITCODE)" }
    } finally {
        Pop-Location
    }
}

$soPath = "$targetDir\aarch64-linux-android\release\libhorizon_zero_v3.so"
if (-not (Test-Path $soPath)) { throw "Missing native library: $soPath" }

$work = Join-Path $PSScriptRoot '_build'
if (Test-Path $work) { Remove-Item -Recurse -Force $work }
New-Item -ItemType Directory -Force -Path "$work\stage\assets\textures", "$work\stage\assets\licenses", "$work\stage\lib\arm64-v8a", "$root\dist" | Out-Null

Write-Host '=== aapt2 compile ==='
& "$bt\aapt2.exe" compile --dir "$PSScriptRoot\res" -o "$work\res.zip"
if ($LASTEXITCODE -ne 0) { throw "aapt2 compile failed ($LASTEXITCODE)" }

Write-Host '=== aapt2 link (manifest + icons) ==='
$rawApk = "$work\horizon-zero-raw.apk"
& "$bt\aapt2.exe" link `
    -I $jar `
    --manifest "$PSScriptRoot\AndroidManifest.xml" `
    -o $rawApk `
    "$work\res.zip"
if ($LASTEXITCODE -ne 0) { throw "aapt2 link failed ($LASTEXITCODE)" }

Write-Host '=== Stage assets & lib/arm64-v8a/libhorizon_zero_v3.so ==='
Copy-Item -Force "$root\bin\assets\*.hzmesh" "$work\stage\assets\"
Get-ChildItem "$root\bin\assets\textures" -File | Where-Object { $_.Extension -match '^\.(jpg|jpeg|png)$' } | Copy-Item -Destination "$work\stage\assets\textures\" -Force
Copy-Item -Force "$root\bin\assets\textures\ATTRIBUTION.md" "$work\stage\assets\textures\"
Copy-Item -Force "$root\.licenses\*" "$work\stage\assets\licenses\"
Copy-Item -Force $soPath "$work\stage\lib\arm64-v8a\libhorizon_zero_v3.so"

# Use JDK jar.exe (writes strict POSIX '/' paths + TRUE ZIP_STORED method=0 with -0!)
$jarExe = "$env:JAVA_HOME\bin\jar.exe"
Write-Host '=== Pack DEFLATED (.hzmesh, .md, .txt) via jar.exe ==='
& $jarExe -uf $rawApk -C "$work\stage" 'assets/bio_dna.hzmesh' `
    -C "$work\stage" 'assets/bio_gfp.hzmesh' `
    -C "$work\stage" 'assets/bio_hhb.hzmesh' `
    -C "$work\stage" 'assets/endurance.hzmesh' `
    -C "$work\stage" 'assets/jwst.hzmesh' `
    -C "$work\stage" 'assets/mol_atp.hzmesh' `
    -C "$work\stage" 'assets/mol_c60.hzmesh' `
    -C "$work\stage" 'assets/mol_caffeine.hzmesh' `
    -C "$work\stage" 'assets/mol_dopamine.hzmesh' `
    -C "$work\stage" 'assets/textures/ATTRIBUTION.md' `
    -C "$work\stage" 'assets/licenses'
if ($LASTEXITCODE -ne 0) { throw "jar deflated add failed ($LASTEXITCODE)" }

Write-Host '=== Pack TRUE ZIP_STORED (-0) for .jpg/.png & libhorizon_zero_v3.so ==='
$storedArgs = @('-u0f', $rawApk)
Get-ChildItem "$work\stage\assets\textures" -File | Where-Object { $_.Extension -match '^\.(jpg|jpeg|png)$' } | Sort-Object Name | ForEach-Object {
    $storedArgs += '-C'
    $storedArgs += "$work\stage"
    $storedArgs += "assets/textures/$($_.Name)"
}
$storedArgs += '-C'
$storedArgs += "$work\stage"
$storedArgs += 'lib/arm64-v8a/libhorizon_zero_v3.so'
& $jarExe @storedArgs
if ($LASTEXITCODE -ne 0) { throw "jar stored add failed ($LASTEXITCODE)" }

Write-Host '=== Verify ZERO backslashes & exact STORED/DEFLATED entries ==='
Add-Type -AssemblyName System.IO.Compression.FileSystem
$chk = [System.IO.Compression.ZipFile]::OpenRead($rawApk)
try {
    $bad = @($chk.Entries | Where-Object { $_.FullName -like '*\*' })
    if ($bad.Count -gt 0) {
        throw "Found $($bad.Count) backslash entries in APK: $($bad[0].FullName)"
    }
    $soEntry = $chk.Entries | Where-Object { $_.FullName -eq 'lib/arm64-v8a/libhorizon_zero_v3.so' }
    if (-not $soEntry) { throw "Missing .so entry" }
    if ($soEntry.Length -ne $soEntry.CompressedLength) {
        throw "libhorizon_zero_v3.so is NOT pure ZIP_STORED ($($soEntry.Length) vs $($soEntry.CompressedLength))"
    }
    Write-Host "OK: $($chk.Entries.Count) entries, 0 backslashes, .so pure ZIP_STORED ($($soEntry.Length) bytes)."
} finally {
    $chk.Dispose()
}

Write-Host '=== zipalign (16 KB page alignment) ==='
$alignedApk = "$work\horizon-zero-aligned.apk"
& "$bt\zipalign.exe" -f -P 16 4 $rawApk $alignedApk
if ($LASTEXITCODE -ne 0) { throw "zipalign failed ($LASTEXITCODE)" }

Write-Host '=== apksigner sign ==='
$outApk = "$root\dist\HORIZON-ZERO-v$Version-android-arm64.apk"
$ks = "$PSScriptRoot\horizon-zero-dev.jks"
if (-not (Test-Path $ks)) {
    & "$env:JAVA_HOME\bin\keytool.exe" -genkeypair -keystore $ks -alias hz_dev -keyalg RSA -keysize 2048 -validity 10000 -storepass android -keypass android -dname 'CN=HORIZON ZERO Dev,O=SuzalSharma,C=US'
    if ($LASTEXITCODE -ne 0) { throw "keytool failed ($LASTEXITCODE)" }
}
& "$bt\apksigner.bat" sign `
    --ks $ks `
    --ks-key-alias hz_dev `
    --ks-pass pass:android `
    --key-pass pass:android `
    --out $outApk `
    $alignedApk
if ($LASTEXITCODE -ne 0) { throw "apksigner sign failed ($LASTEXITCODE)" }

Write-Host '=== Verify APK ==='
& "$bt\apksigner.bat" verify --verbose $outApk
if ($LASTEXITCODE -ne 0) { throw "apksigner verify failed ($LASTEXITCODE)" }
& "$bt\zipalign.exe" -c -P 16 4 $outApk
if ($LASTEXITCODE -ne 0) { throw "zipalign check failed ($LASTEXITCODE)" }
& "$bt\aapt2.exe" dump badging $outApk | Select-Object -First 25

Remove-Item -Recurse -Force $work
$it = Get-Item $outApk
$hash = (Get-FileHash -Algorithm SHA256 $outApk).Hash
Write-Host ("APK READY: {0} ({1:N2} MB, {2} bytes)" -f $it.FullName, ($it.Length / 1MB), $it.Length)
Write-Host ("SHA-256:   {0}" -f $hash)
