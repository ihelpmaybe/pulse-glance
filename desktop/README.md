# Desktop glance (Windows)

Local-only face for **Pulse Glance**. Same JSON shape as the watch and phone widgets.

## Run

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\desktop\start-glance.ps1
```

Then open `http://127.0.0.1:8791/` in a browser you already have open. The script does **not** launch a browser.

## API

`GET /api/glance` — live HEX / WPLS prices + PulseChain block age. Also writes `shared/live-glance.json`.

One-shot refresh without the server:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\refresh-glance.ps1
```
