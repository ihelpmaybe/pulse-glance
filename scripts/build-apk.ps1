# Build phone and/or Wear OS debug APKs when Android SDK + Gradle wrapper are available.
param(
  [ValidateSet("phone", "wear", "all")]
  [string]$Target = "phone"
)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$android = Join-Path $root "android"
$wrapper = Join-Path $android "gradlew.bat"

function Fail([string]$msg) {
  Write-Host "BLOCKED: $msg" -ForegroundColor Yellow
  exit 2
}

if (-not (Get-Command java -ErrorAction SilentlyContinue)) {
  Fail "JDK not on PATH (need 17+)."
}

$lean = Join-Path $root ".android-sdk"
$siblingLean = Join-Path (Split-Path -Parent (Split-Path -Parent $root)) "pulse-hex-smartwatch\.android-sdk"
$sdk = $env:ANDROID_HOME
if (-not $sdk) { $sdk = $env:ANDROID_SDK_ROOT }
if (-not $sdk -and (Test-Path $lean)) { $sdk = $lean }
if (-not $sdk -and (Test-Path $siblingLean)) { $sdk = $siblingLean }
if (-not $sdk) {
  $guess = Join-Path $env:LOCALAPPDATA "Android\Sdk"
  if (Test-Path $guess) { $sdk = $guess }
}
if (-not $sdk -or -not (Test-Path $sdk)) {
  Fail "Android SDK missing. Install Android Studio / cmdline-tools, set ANDROID_HOME, then retry."
}

if (-not (Test-Path $wrapper)) {
  Fail "gradlew.bat missing under android/. Generate the Gradle wrapper first."
}

$props = Join-Path $android "local.properties"
$sdkProp = ($sdk -replace '\\', '/')
"sdk.dir=$sdkProp" | Set-Content -Path $props -Encoding ASCII

Push-Location $android
try {
  switch ($Target) {
    "phone" { & .\gradlew.bat ":phone:assembleDebug" --no-daemon }
    "wear" { & .\gradlew.bat ":wear:assembleDebug" --no-daemon }
    "all" { & .\gradlew.bat ":phone:assembleDebug" ":wear:assembleDebug" --no-daemon }
  }
  if ($LASTEXITCODE -ne 0) { Fail "Gradle failed ($LASTEXITCODE)." }

  if ($Target -eq "phone" -or $Target -eq "all") {
    $apk = Join-Path $android "phone\build\outputs\apk\debug\phone-debug.apk"
    if (Test-Path $apk) { Write-Host "APK: $apk" } else { Fail "Gradle finished but phone APK not found at $apk" }
  }
  if ($Target -eq "wear" -or $Target -eq "all") {
    $apk = Join-Path $android "wear\build\outputs\apk\debug\wear-debug.apk"
    if (Test-Path $apk) { Write-Host "APK: $apk" } else { Fail "Gradle finished but Wear APK not found at $apk" }
  }
} finally {
  Pop-Location
}
