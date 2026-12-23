# Notes for coding agents

CleanSlate is a small macOS app that blacks out the displays and blocks input for cleaning. Read
[Architecture](docs/ARCHITECTURE.md) before changing behavior.

## Commands

```sh
./scripts/test.sh
./scripts/build.sh
./scripts/package.sh --no-layout
```

`build/CleanSlate.app --args --settings` opens settings. **Opening the app without it starts cleaning** if the permission is on.

## Rules

- **Never start real input blocking without the person at the Mac agreeing first.** Tests use simulated input. They must not create an
  event tap, cover a display or ask for a permission.
- Every way out goes through `CleaningSession.end(_:)`. Don't add a second one.
- Never block ⌘⌥Esc, the power button, sleep, restart or shut-down. The time limit stays on by default.
- Cover the displays only after the test event proves that blocking works.
- Keep the event tap on the main run loop, and its callback free of allocation, logging and waiting.
- Never store, log or show key presses. No networking, telemetry, updater or third-party code.
- Never set `NSApp.applicationIconImage`. Show the icon with `AppIconImage`, not SwiftUI's `Image`. Keep `design/AppIcon.icon` out of the `CleanSlate` folder. See [Icon](docs/ICON.md).
- Every effect must end with the process. No helper, login item, kernel extension, administrator access, private API or change to system
  settings.
- Cover every display, always. There is deliberately no option.
- Write a failing test first for changes in `Core`, `Input`, `Display/DisplayPlan` and `Permission`.
- Don't claim that something works unless it was seen working. Keep the tables in [Compatibility](docs/COMPATIBILITY.md) and
  [Testing](docs/TESTING.md) honest.
- Get the owner's approval before pushing, tagging or publishing.

## Good to know

- New Swift files are picked up by the Xcode project and scripts by themselves.
- Each build has a new ad hoc signature, so the permission must be removed and added again to test one by hand.
- Screens are described in one place each: `SetupView`, `SettingsView`, `ReminderView` and `scripts/make-dmg-background.swift`.
