# Apple widgets (scaffold)

Product brand: **Pulse Glance**.

## Planned surfaces (Mac / Xcode)

| Target | Job |
|--------|-----|
| watchOS face | Already under `PulseHexWatch Watch App/` |
| iOS home-screen widget | WidgetKit — HEX / PLS / chain from shared glance JSON |
| macOS widget (optional) | Same WidgetKit timeline later |

## Scaffold rule

Do not invent a second data shape. Widget timelines must map to `shared/glance.schema.json`.

Wire WidgetKit targets on a Mac in Xcode. This Windows tree keeps the contract + watch sources only until that pass.

## Stub fields to render

- `hex.label` / `hex.primary` / `hex.secondary`
- `pls.label` / `pls.primary` / `pls.secondary`
- `chain.name` / `chain.status` / `chain.blockAgeSec`
