# Teleprompter

A native macOS teleprompter app with **real-time speech recognition**. It listens to your voice and automatically scrolls the script to follow along as you speak.

Built with SwiftUI and Apple's Speech framework.

## Features

- **Voice-tracked scrolling** — the app listens through your microphone and advances the script as it recognizes your words
- **Auto-scroll mode** — optional timed auto-scroll with adjustable speed, pauses automatically when silence is detected
- **Double-click to reposition** — double-click any word to jump there and resume voice tracking from that point
- **Script management** — create, edit, and organize multiple scripts in the sidebar
- **Import scripts** — paste from clipboard or import `.txt` and `.docx` files
- **Floating window** — pin the teleprompter above all other windows and across all desktops
- **Adjustable display** — font size, scroll speed, and words-per-line are all configurable from the toolbar
- **Keyboard shortcuts** — control everything without touching the mouse

## Keyboard Shortcuts

| Key | Action |
|-----|--------|
| `Space` | Play / Pause |
| `R` | Reset to beginning |
| `A` | Toggle auto-scroll |
| `+` / `-` | Increase / Decrease font size |
| `S` | Toggle sidebar |
| `F` | Toggle floating window |

## Requirements

- macOS 13.0+
- Xcode 15+
- Microphone access (the app will request permission on first launch)

## Getting Started

1. Clone the repository
   ```bash
   git clone https://github.com/srahalh/Teleprompter.git
   ```
2. Open `Teleprompter.xcodeproj` in Xcode
3. Build and run (`Cmd + R`)
4. Grant microphone permission when prompted
5. Create a new script or import one, then press **Space** to start

## How It Works

The app uses Apple's `SFSpeechRecognizer` to capture live audio and match recognized words against your script. A 5-word lookahead window with fuzzy matching (accent-insensitive, prefix-based) keeps the highlight synced even if pronunciation isn't perfect.

The current word is highlighted in yellow with an underline. Past words fade to gray. A red indicator line marks the reading position at 40% from the top of the screen.

## Architecture

```
Teleprompter/
├── Models/
│   └── Script.swift              # Script data model
├── Services/
│   ├── ScriptManager.swift       # Persistence & import (txt, docx)
│   └── SpeechRecognitionService  # Microphone capture & speech-to-text
├── ViewModels/
│   └── TeleprompterViewModel     # Playback state, word matching, auto-scroll
└── Views/
    ├── TeleprompterApp.swift     # App entry point
    ├── ContentView.swift         # Navigation, floating window, keyboard handler
    ├── TeleprompterView.swift    # Script display, scroll sync, toolbar
    ├── ScriptListSidebar.swift   # Script list sidebar
    ├── ScriptEditorView.swift    # Script editor
    └── ControlsView.swift        # Shared control components
```

## License

MIT
