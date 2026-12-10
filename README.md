# Pulse Glance

DexScreener watchlist prices (any coin) + PulseChain heartbeat.

- **Android phone** — config app + home-screen widget (up to five coins + Pulse)
- **Wear OS** — Galaxy Watch / Wear OS 3+ app
- **Apple** — iPhone + Apple Watch sources under [`apple/`](./apple/) (Mac/Xcode required)

**How to use:** [USAGE.md](./USAGE.md)

No seed phrases. No signing. Unofficial. Not financial advice.

Sister app: [Hex Countdown](https://github.com/ihelpmaybe/hex-countdown).

## Defaults

Premiers on first launch: **HEX, PLS, PLSX, INC, PRVX**.  
Add any DexScreener coin with a link, `0x` contract, or ticker.  
The **phone owns the watchlist** and can sync it to Wear OS / Apple Watch.

## Android — build

```powershell
# Phone home-screen widget
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build-apk.ps1 -Target phone

# Wear OS (Galaxy Watch 4+ / other Wear OS 3+)
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build-apk.ps1 -Target wear

# Both
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build-apk.ps1 -Target all
```

APKs:

- `android/phone/build/outputs/apk/debug/phone-debug.apk`
- `android/wear/build/outputs/apk/debug/wear-debug.apk`

## Android phone — use

1. Install the phone APK (Release or local build).
2. Open **Pulse Glance** → manage coins → **Refresh**.
3. **Sync to watch** when a Wear device is paired.
4. Home screen → **Widgets** → **Pulse Glance** → resize if you want all five rows.

## Wear OS — install & use

1. On the watch: Settings → About → tap Software version 5× → Developer options → enable **ADB debugging** and **Wireless debugging**.
2. Pair/connect from a PC on the same Wi‑Fi (`adb pair` then `adb connect`).
3. Install:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install-wear.ps1
```

   Or: `adb install android/wear/build/outputs/apk/debug/wear-debug.apk`

4. Open **Pulse Glance** on the watch → **Refresh**.

Quotes work without a phone. With the phone app paired, sync loads the phone watchlist.

## Apple Watch / iPhone

See [`apple/README.md`](./apple/README.md) and [USAGE.md](./USAGE.md). Source is ready; build only on a Mac.

## Docs

| Doc | Purpose |
|-----|---------|
| [USAGE.md](./USAGE.md) | Stranger how-to for every platform |
| [docs/PRODUCT.md](./docs/PRODUCT.md) | What is real / non-goals |
| [STATUS.md](./STATUS.md) | Maintainer status |
| [apple/README.md](./apple/README.md) | Xcode / watchOS build |
