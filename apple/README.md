# Apple — Pulse Glance

SwiftUI + WidgetKit + watchOS sources for **Pulse Glance**.

**Source only.** You need a **Mac with Xcode** to compile, sign, and install.

Everyday steps: [../USAGE.md](../USAGE.md).

## Targets

| Target | What you get |
|--------|----------------|
| `PulseGlance` | iPhone app — watchlist, refresh, sync to Apple Watch |
| `PulseGlanceWidget` | iPhone home widget — up to five coins + Pulse |
| `PulseGlanceWatch` | Apple Watch app |
| `PulseGlanceWatchWidget` | Watch complications / Smart Stack |

App Group: `group.com.ihelpmaybe.pulsechainwidgets`.

## Generate Xcode project

```bash
cd apple
xcodegen generate
open PulseGlance.xcodeproj
```

Set your Development Team in Xcode, then build/run on device or simulator.
