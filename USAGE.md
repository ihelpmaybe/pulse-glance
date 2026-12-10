# How to use Pulse Glance

Unofficial tool. **Not financial advice.** No seed phrases. No wallet signing.

Shows **DexScreener** USD prices (and 24h change) for coins you pick, plus a simple **PulseChain** up/slow/down heartbeat.

**Default coins (premiers):** HEX, PLS, PLSX, INC, PRVX.
You can add **any** coin DexScreener knows via link, contract address, or ticker.

## Android phone

1. Install `pulse-glance.apk` from [Releases](https://github.com/ihelpmaybe/pulse-glance/releases/latest) (or build from source).
2. Open **Pulse Glance** once.
3. Optional: paste a DexScreener URL, `0x…` contract, or ticker → **Add coin**.
4. Tap **Refresh** when you want fresh quotes.
5. Add the home-screen widget: long-press home → **Widgets** → **Pulse Glance** → drag on. Resize taller if you want more rows.
6. The widget shows **up to five** watchlist coins + Pulse status.

**Sync to Wear OS:** with the phone app and Wear app installed and the watch paired, tap **Sync to watch** (or open the watch app — it can request the list). The phone owns the list; the watch displays it.

## Wear OS / Galaxy Watch

1. Build or download the Wear APK (`pulse-glance-wear.apk` when published, or build with `-Target wear`).
2. Enable **Developer options** → **ADB debugging** / **Wireless debugging** on the watch.
3. Sideload with `adb install` (same Wi‑Fi as your PC). Helper: `scripts/install-wear.ps1`.
4. Open **Pulse Glance** on the watch → **Refresh**.
5. Scroll the list for each coin. Quotes work standalone; the watchlist comes from the phone when synced.

## iPhone + Apple Watch

There is **no** prebuilt App Store binary from this project. Build from [`apple/`](./apple/).

1. On a Mac: follow [`apple/README.md`](./apple/README.md) (`xcodegen` → Xcode → sign with your team).
2. Install **Pulse Glance** on iPhone.
3. Add the iOS home-screen widget (up to five coins + Pulse).
4. The Watch app embeds with the iPhone build. Open **Pulse Glance** on Apple Watch → **Refresh**.
5. On iPhone, use **Sync to Apple Watch** after changing the watchlist (WatchConnectivity).
6. Optional: add a Pulse Glance complication / Smart Stack widget on the watch face.

## Privacy & safety

- Read-only market / chain data (DexScreener + public PulseChain RPC).
- No custody. No connect wallet.
- Token contract addresses in defaults are public premiers — not a personal portfolio.

## Build from source

See the root [README](./README.md) (Android) and [apple/README.md](./apple/README.md) (Apple).
