# Write shared/live-glance.json from public PulseChain + DexScreener reads.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "glance-lib.ps1")
$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root "shared\live-glance.json"
$json = Get-PulseGlance | ConvertTo-Json -Depth 6
[System.IO.File]::WriteAllText($out, $json.Trim() + "`n")
Write-Output $json
