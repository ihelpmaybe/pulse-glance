# Status — Pulse Glance (`pulse-hex-smartwatch`)

## Mode

`face` — DexScreener watchlist glances (any coin) + PulseChain heartbeat.

## Recent

- 2026-12-10 — Apple Watch source: Wear-parity SwiftUI, premiers, WatchConnectivity sync, complications, XcodeGen watchOS targets under `apple/` (no Mac binary yet).
- 2026-12-10 — Phone widget shows up to five watchlist coins + Pulse status.
- 2026-12-10 — Phone owns watchlist (premiers default; any Dex coin). Pushes to paired Wear via MessageClient; watch requests on open. Sync button on phone.
- 2026-12-10 — Wear OS APK wired into Gradle; logos + full-face splash; shared `WatchlistStore` in `:core`.
- 2026-12-10 — Phone paste DexScreener link / contract / ticker → watchlist. Schema `strips[]` + `shared/watchlist.json`.
- 2026-12-07 — Schema v0.3: `source`, `change24h`, `pairUrl`. DexScreener batch quotes. Phone WorkManager 30m. Desktop cards link to pairs.

## Next

1. Apple Watch **source** is ready under `apple/PulseGlanceWatch/` — still needs a Mac/Xcode pass to compile, sign, and prove on hardware.
2. Optional Play / GitHub Release packaging for the Wear APK beside the phone APK.
