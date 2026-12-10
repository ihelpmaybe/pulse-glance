# Loopback desktop face for Pulse Glance. Does not open a browser.
$ErrorActionPreference = "Stop"
. (Join-Path (Split-Path -Parent $PSScriptRoot) "scripts\glance-lib.ps1")

$port = 8791
$prefix = "http://127.0.0.1:$port/"
$htmlPath = Join-Path $PSScriptRoot "glance.html"
$root = Split-Path -Parent $PSScriptRoot
$livePath = Join-Path $root "shared\live-glance.json"
$html = [System.IO.File]::ReadAllText($htmlPath)

function Write-Bytes($ctx, [int]$code, [string]$type, [byte[]]$bytes) {
  $ctx.Response.StatusCode = $code
  $ctx.Response.ContentType = $type
  $ctx.Response.Headers["Cache-Control"] = "no-store"
  $ctx.Response.ContentLength64 = $bytes.Length
  $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
  $ctx.Response.OutputStream.Close()
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add($prefix)
try {
  $listener.Start()
} catch {
  Write-Host "BLOCKED: could not listen on $prefix"
  Write-Host $_.Exception.Message
  exit 2
}

Write-Host "Pulse Glance desktop: $prefix"
Write-Host "Leave this window open. Close it to stop."

try {
  while ($listener.IsListening) {
    $ctx = $listener.GetContext()
    try {
      $path = $ctx.Request.Url.AbsolutePath
      if ($path -eq "/api/glance") {
        $json = (Get-PulseGlance | ConvertTo-Json -Depth 6).Trim() + "`n"
        [System.IO.File]::WriteAllText($livePath, $json)
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
        Write-Bytes $ctx 200 "application/json; charset=utf-8" $bytes
      } else {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($html)
        Write-Bytes $ctx 200 "text/html; charset=utf-8" $bytes
      }
    } catch {
      $msg = '{"error":"Glance refresh failed"}'
      $bytes = [System.Text.Encoding]::UTF8.GetBytes($msg)
      try { Write-Bytes $ctx 502 "application/json; charset=utf-8" $bytes } catch { }
    }
  }
} finally {
  if ($listener.IsListening) { $listener.Stop() }
  $listener.Close()
}
