# Poker Blinds Timer

A poker tournament clock for **Web** and **Linux** (Flutter), designed for mouse and keyboard.

## Features

- Large countdown to the next blind increase, with a progress bar (turns amber in the final minute)
- Current **small blind**, **big blind** and **ante**, plus the next level and time until the next break
- Wall clock (time of day)
- Breaks, automatic level advancement, add/remove time, skip forward/back
- Drift-free timing: the countdown is computed from the system clock, not by counting ticks
- Blind structure editor: edit, add, remove and drag-to-reorder levels and breaks
- Progression generator (starting blind, growth multiplier, level count/length, breaks, antes)
- Structure and tournament name are saved automatically (browser storage on web, app data on Linux)

## Keyboard shortcuts

| Key | Action |
| --- | --- |
| Space / Enter | Start / pause |
| → or N | Next level |
| ← or P | Previous level |
| ↑ or + | Add 1 minute |
| ↓ or − | Remove 1 minute |
| R | Restart current level |
| Shift + R | Restart tournament |
| S | Edit blind structure |
| H or ? | Show shortcuts |

In the structure editor: **Ctrl+S** saves, **Esc** cancels.

## Running

```sh
flutter pub get
flutter run -d chrome   # Web
flutter run -d linux    # Linux desktop

flutter build web       # output in build/web
flutter build linux     # output in build/linux/x64/release/bundle
```

## Development

```sh
flutter analyze
flutter test
```

Code layout:

- `lib/models/blind_level.dart` – level model, default structure, progression generator
- `lib/models/tournament_controller.dart` – clock/state logic
- `lib/models/structure_storage.dart` – persistence
- `lib/screens/timer_screen.dart` – main tournament display
- `lib/screens/settings_screen.dart` – blind structure editor
