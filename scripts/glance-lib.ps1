# Shared read-only glance: DexScreener watchlist (any chain) + PulseChain block age.
# Shape matches shared/glance.schema.json. Edit shared/watchlist.json for desktop.

$ErrorActionPreference = "Stop"

function Format-Usd([string]$Raw) {
  if ([string]::IsNullOrWhiteSpace($Raw)) { return "—" }
  $n = 0.0
  $style = [Globalization.NumberStyles]::Float
  $culture = [Globalization.CultureInfo]::InvariantCulture
  if (-not [double]::TryParse($Raw, $style, $culture, [ref]$n)) { return "—" }
  if ($n -ge 1) {
    $text = $n.ToString("N2", $culture).TrimEnd("0").TrimEnd(".")
  } elseif ($n -ge 0.0001) {
    $text = $n.ToString("0.000000", $culture).TrimEnd("0").TrimEnd(".")
  } else {
    $text = $n.ToString("0.00000000", $culture).TrimEnd("0").TrimEnd(".")
  }
  return "$" + $text
}

function Format-ChangeSecondary($Quote, [string]$OkHint = "24h") {
  if (-not $Quote -or -not $Quote.priceUsd) { return "Price unavailable" }
  if ($null -eq $Quote.change24h) { return $OkHint }
  $n = [double]$Quote.change24h
  $sign = if ($n -gt 0) { "+" } else { "" }
  return ("{0}{1:0.0}% · {2}" -f $sign, $n, $OkHint)
}

function Get-Prop($Obj, [string]$Name) {
  if ($null -eq $Obj) { return $null }
  $prop = $Obj.PSObject.Properties[$Name]
  if ($null -eq $prop) { return $null }
  return $prop.Value
}

function Get-TokenQuotes {
  param(
    [Parameter(Mandatory = $true)]
    [string]$ChainId,
    [Parameter(Mandatory = $true)]
    [string[]]$Addresses
  )
  $out = @{}
  try {
    $joined = [string]::Join(",", $Addresses)
    $url = "https://api.dexscreener.com/tokens/v1/$ChainId/$joined"
    $raw = Invoke-RestMethod -Uri $url -TimeoutSec 20
    $pairList = New-Object System.Collections.Generic.List[object]
    if ($raw -is [System.Collections.IEnumerable] -and -not ($raw -is [string])) {
      foreach ($item in $raw) { [void]$pairList.Add($item) }
    } elseif ($null -ne $raw) {
      [void]$pairList.Add($raw)
    }
    $bestLiq = @{}
    foreach ($pair in $pairList) {
      $baseToken = Get-Prop $pair "baseToken"
      $base = ([string](Get-Prop $baseToken "address")).ToLowerInvariant()
      $symbol = [string](Get-Prop $baseToken "symbol")
      $priceUsd = [string](Get-Prop $pair "priceUsd")
      if (-not $base -or -not $priceUsd) { continue }
      $liq = 0.0
      $liqObj = Get-Prop $pair "liquidity"
      $liqRaw = Get-Prop $liqObj "usd"
      [void][double]::TryParse([string]$liqRaw, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$liq)
      $key = ("{0}:{1}" -f $ChainId.ToLowerInvariant(), $base)
      $prev = $bestLiq[$key]
      if ($null -eq $prev -or $liq -ge $prev) {
        $bestLiq[$key] = $liq
        $change = $null
        $pc = Get-Prop $pair "priceChange"
        $h24 = Get-Prop $pc "h24"
        $tmp = 0.0
        if ($null -ne $h24 -and [double]::TryParse([string]$h24, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$tmp)) {
          $change = $tmp
        }
        $pairUrl = Get-Prop $pair "url"
        if ($pairUrl) { $pairUrl = [string]$pairUrl } else { $pairUrl = $null }
        $out[$key] = [ordered]@{
          symbol = $symbol
          priceUsd = $priceUsd
          change24h = $change
          pairUrl = $pairUrl
          chainId = $ChainId.ToLowerInvariant()
          address = $base
        }
      }
    }
  } catch {
    return @{}
  }
  return $out
}

function Get-Watchlist {
  param([string]$Root)
  $path = Join-Path $Root "shared\watchlist.json"
  if (-not (Test-Path -LiteralPath $path)) {
    return @(
      [ordered]@{ chainId = "pulsechain"; address = "0x2b591e99afE9f32eAA6214f7B7629768c40Eeb39"; label = "HEX" },
      [ordered]@{ chainId = "pulsechain"; address = "0xA1077a294dDE1B09bB078844df40758a5D0f9a27"; label = "PLS" }
    )
  }
  $raw = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
  $list = @()
  foreach ($item in $raw) {
    $list += [ordered]@{
      chainId = [string]$item.chainId
      address = [string]$item.address
      label = $(if ($item.label) { [string]$item.label } else { "TOKEN" })
    }
  }
  if ($list.Count -eq 0) {
    return @(
      [ordered]@{ chainId = "pulsechain"; address = "0x2b591e99afE9f32eAA6214f7B7629768c40Eeb39"; label = "HEX" },
      [ordered]@{ chainId = "pulsechain"; address = "0xA1077a294dDE1B09bB078844df40758a5D0f9a27"; label = "PLS" }
    )
  }
  return $list
}

function Get-PulseChainAge {
  try {
    $body = '{"jsonrpc":"2.0","method":"eth_getBlockByNumber","params":["latest",false],"id":1}'
    $rpc = Invoke-RestMethod -Method Post -Uri "https://rpc.pulsechain.com" -ContentType "application/json" -Body $body -TimeoutSec 20
    $ts = [Convert]::ToInt64(([string]$rpc.result.timestamp).Replace("0x", ""), 16)
    $age = [int]([DateTimeOffset]::UtcNow.ToUnixTimeSeconds() - $ts)
    if ($age -lt 0) { $age = 0 }
    $status = "down"
    if ($age -le 30) { $status = "up" }
    elseif ($age -le 180) { $status = "degraded" }
    return @{ status = $status; blockAgeSec = $age }
  } catch {
    return @{ status = "unknown"; blockAgeSec = $null }
  }
}

function Get-PulseGlance {
  param([string]$Root)
  if (-not $Root) { $Root = Split-Path $PSScriptRoot -Parent }
  $watch = @(Get-Watchlist -Root $Root | Select-Object -First 8)
  $chain = Get-PulseChainAge
  $quotes = @{}
  $watch | Group-Object { $_.chainId.ToLowerInvariant() } | ForEach-Object {
    $addrs = @($_.Group | ForEach-Object { $_.address })
    $part = Get-TokenQuotes -ChainId $_.Name -Addresses $addrs
    foreach ($key in $part.Keys) { $quotes[$key] = $part[$key] }
  }
  $strips = @()
  foreach ($item in $watch) {
    $key = ("{0}:{1}" -f $item.chainId.ToLowerInvariant(), $item.address.ToLowerInvariant())
    $q = $quotes[$key]
    $label = if ($q -and $q.symbol) { [string]$q.symbol } else { [string]$item.label }
    $strip = [ordered]@{
      label = $label
      primary = (Format-Usd $(if ($q) { $q.priceUsd } else { $null }))
      secondary = (Format-ChangeSecondary $q "24h")
      change24h = $(if ($q) { $q.change24h } else { $null })
      pairUrl = $(if ($q) { $q.pairUrl } else { $null })
      chainId = [string]$item.chainId
      address = [string]$item.address
    }
    $strips += $strip
  }
  while ($strips.Count -lt 2) {
    $strips += [ordered]@{
      label = "—"
      primary = "—"
      secondary = "Empty slot"
      change24h = $null
      pairUrl = $null
      chainId = $null
      address = $null
    }
  }
  [ordered]@{
    updatedAt = [DateTimeOffset]::UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ")
    source = "DexScreener"
    strips = $strips
    hex = $strips[0]
    pls = $strips[1]
    chain = [ordered]@{
      name = "PulseChain"
      status = [string]$chain.status
      blockAgeSec = $chain.blockAgeSec
    }
  }
}
