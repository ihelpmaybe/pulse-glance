# Install Pulse Glance Wear APK onto a Galaxy Watch via phone Bluetooth ADB hub
# or a direct wireless ADB target.
param(
  [string]$Apk = "",
  [string]$WatchSerial = "127.0.0.1:4444",
  [string]$PhoneSerial = ""
)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$sdkAdb = Join-Path (Split-Path -Parent (Split-Path -Parent $root)) "pulse-hex-smartwatch\.android-sdk\platform-tools\adb.exe"
$adb = if (Test-Path $sdkAdb) { $sdkAdb } elseif (Get-Command adb -ErrorAction SilentlyContinue) { "adb" } else { throw "adb not found" }

if (-not $Apk) {
  $Apk = Join-Path $root "android\wear\build\outputs\apk\debug\wear-debug.apk"
}
if (-not (Test-Path $Apk)) { throw "APK missing: $Apk — build with scripts/build-apk.ps1 -Target wear" }

if (-not $PhoneSerial) {
  $phones = & $adb devices | Select-String -Pattern "^\S+\s+device" | ForEach-Object {
    ($_ -split "\s+")[0]
  } | Where-Object { $_ -notmatch "^(127\.0\.0\.1|localhost):" }
  if ($phones.Count -ge 1) { $PhoneSerial = $phones[0] }
}

Write-Host "ADB: $adb"
Write-Host "Phone: $PhoneSerial"
Write-Host "Watch target: $WatchSerial"
Write-Host "APK: $Apk"

if ($PhoneSerial) {
  & $adb -s $PhoneSerial forward --remove tcp:4444 2>$null
  & $adb -s $PhoneSerial forward tcp:4444 localabstract:/adb-hub
  & $adb disconnect $WatchSerial 2>$null
  & $adb connect $WatchSerial
  Start-Sleep -Seconds 2
}

& $adb devices -l
$state = (& $adb devices | Select-String -Pattern ([regex]::Escape($WatchSerial))).ToString()
if ($state -notmatch "device$") {
  Write-Host @"
BLOCKED: watch ADB not ready ($state).

On the watch (not the phone):
1. Settings → About watch → Software information
2. Tap Software version 7 times until Developer options unlocks
3. Developer options → enable ADB debugging
4. Enable Debug over Bluetooth (and/or Wireless debugging)
5. Accept the Allow debugging prompt on the watch
6. Re-run this script
"@ -ForegroundColor Yellow
  exit 2
}

& $adb -s $WatchSerial install -r $Apk
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $adb -s $WatchSerial shell am start -n com.ihelpmaybe.pulsehexwear/.MainActivity
Write-Host "Installed and launched Pulse Glance on watch."
