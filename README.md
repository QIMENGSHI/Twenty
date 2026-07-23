# Twenty 👀

A tiny native macOS menu bar app for eye care, built around the **20-20-20 rule**:
every 20 minutes, look at something 20 feet away for 20 seconds.

## What it does

- **Work sessions** — pick a length (30 m / 1 h / 1.5 h / 2 h or custom) and start.
  The menu bar shows the remaining time live.
- **Eye-break reminders** — every 20 minutes of active work you get a macOS
  notification and a calm, translucent full-screen overlay with a 20-second
  countdown. Press Esc or click to skip.
- **Daily total** — every worked second counts toward today's total, persisted
  across relaunches and reset naturally at midnight.
- Pause/resume, automatic pause on system sleep, launch-at-login, configurable
  reminder interval and overlay duration.

## Build & run

```bash
xcodebuild -project Twenty.xcodeproj -scheme Twenty -configuration Release -derivedDataPath build build
open build/Build/Products/Release/Twenty.app
```

Or open `Twenty.xcodeproj` in Xcode and hit Run.

Requires macOS 15+. The app lives in the menu bar only (no Dock icon).

## Trying it quickly

Settings → Testing → **Test mode**: reminders every 30 s with an 8-second
overlay, so you can see the whole flow without waiting 20 minutes.
