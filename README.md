# Pulse Glance

DexScreener watchlist prices (any coin) + PulseChain heartbeat.

- **Android phone** — config app + home-screen widget (up to five coins + Pulse)
- **Wear OS** — Galaxy Watch / Wear OS 3+ app

**Install:** [Releases](https://github.com/ihelpmaybe/pulse-glance/releases/latest) · **How to use:** [USAGE.md](./USAGE.md)

No seed phrases. No signing. Unofficial. Not financial advice.

Sister app: [Hex Countdown](https://github.com/ihelpmaybe/hex-countdown).

## Defaults

Premiers on first launch: **HEX, PLS, PLSX, INC, PRVX**.  
Add any DexScreener coin with a link, `0x` contract, or ticker.  
The **phone owns the watchlist** and can sync it to Wear OS.

## Android — build

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build-apk.ps1 -Target phone
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build-apk.ps1 -Target wear
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build-apk.ps1 -Target all
```

APKs:

- `android/phone/build/outputs/apk/debug/phone-debug.apk`
- `android/wear/build/outputs/apk/debug/wear-debug.apk`

## Android phone — use

1. Install `pulse-glance.apk` from Releases (or local build).
2. Open **Pulse Glance** → manage coins → **Refresh**.
3. **Sync to watch** when a Wear device is paired.
4. Home screen → **Widgets** → **Pulse Glance** → resize if you want all five rows.

## Wear OS — install & use

1. On the watch: Settings → About → tap Software version 5× → Developer options → enable **ADB debugging** and **Wireless debugging**.
2. Pair/connect from a PC on the same Wi‑Fi (`adb pair` then `adb connect`).
3. Install with `scripts/install-wear.ps1` or `adb install` the Wear APK from Releases.
4. Open **Pulse Glance** on the watch → **Refresh**.

Quotes work without a phone. With the phone app paired, sync loads the phone watchlist.

## Docs

| Doc | Purpose |
|-----|---------|
| [USAGE.md](./USAGE.md) | Stranger how-to |
| [docs/PRODUCT.md](./docs/PRODUCT.md) | What is real / non-goals |
| [STATUS.md](./STATUS.md) | Maintainer status |
