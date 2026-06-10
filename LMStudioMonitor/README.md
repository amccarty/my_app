# LM Studio Monitor

A native macOS menu bar app (Swift + SwiftUI) that monitors a local or remote
[LM Studio](https://lmstudio.ai) inference server.

## Features

| What                  | How                                                                          |
|-----------------------|------------------------------------------------------------------------------|
| **Server status**     | Green/red dot — checks reachability every N seconds                         |
| **Loaded model**      | Name, quantization, backend (MLX / llama.cpp), context window size          |
| **Available models**  | Count of downloaded-but-unloaded models                                      |
| **CPU usage**         | System-wide CPU % via macOS Mach kernel statistics                           |
| **GPU usage**         | Device utilisation % via IOKit IOAccelerator (Apple Silicon & AMD/NVIDIA)    |
| **Settings window**   | Configure host, port, API key, HTTPS toggle, poll interval                   |

> **Note on active inference requests:** LM Studio's REST API does not expose
> an in-flight request counter. This can be added later by intercepting
> streaming SSE events on the client side.

---

## Requirements

- macOS 13 Ventura or later
- Xcode 15+ **or** Swift 5.9+ toolchain
- LM Studio 0.3.6+ with the local server running (`LM Studio → Local Server → Start`)

---

## Quick Start

### Option A — Open in Xcode (recommended)

```
open LMStudioMonitor/Package.swift
```

Xcode will resolve the package automatically. Press **⌘R** to build and run.
The app will appear in the menu bar with no Dock icon.

### Option B — Build from the terminal

```bash
cd LMStudioMonitor
swift build -c release
.build/release/LMStudioMonitor
```

### Option C — Run directly (debug)

```bash
cd LMStudioMonitor
swift run
```

---

## Project Structure

```
LMStudioMonitor/
├── Package.swift
└── Sources/LMStudioMonitor/
    ├── LMStudioMonitorApp.swift   — @main entry point, MenuBarExtra + Settings scenes
    ├── AppState.swift             — ObservableObject: polling loop, persisted settings
    ├── LMStudioClient.swift       — async/await URLSession API client
    ├── SystemMonitor.swift        — CPU (Mach) + GPU (IOKit) sampling
    ├── Models.swift               — Decodable API response types, ServerStatus enum
    ├── MenuBarView.swift          — Menu content + menu bar icon label
    └── SettingsView.swift         — Preferences form
```

---

## API Endpoints Used

| Endpoint              | Purpose                                    |
|-----------------------|--------------------------------------------|
| `GET /api/v0/models`  | List all models with `state` (loaded/not)  |
| `GET /v1/models`      | Health check (OpenAI-compatible)           |

Authentication: set an **API Key** in Settings if your LM Studio instance has
`Server Authorization` enabled (LM Studio → Local Server → API Keys).

---

## Configuration

All settings are persisted in `UserDefaults` under the `lmstudio_*` keys:

| Key                      | Default       | Description                   |
|--------------------------|---------------|-------------------------------|
| `lmstudio_host`          | `localhost`   | Hostname or IP address        |
| `lmstudio_port`          | `1234`        | TCP port                      |
| `lmstudio_api_key`       | *(empty)*     | Bearer token (optional)       |
| `lmstudio_use_https`     | `false`       | Use HTTPS instead of HTTP     |
| `lmstudio_poll_interval` | `5.0`         | Seconds between polls (2–60)  |

---

## Running at Login

To have the app launch automatically:

1. Build a `.app` bundle in Xcode: **Product → Archive → Distribute → Copy App**.
2. Open **System Settings → General → Login Items**.
3. Click **+** and select the `LMStudioMonitor.app` you exported.
