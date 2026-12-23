# Changelog

This project follows [Semantic Versioning](https://semver.org).

## 1.0.0 (23 December 2026)

The first version.

- Covers every connected display in black and ignores the keyboard, media keys, trackpad and mouse.
- Hold ⌘W for 3 seconds to leave. Works with either Command key and any keyboard layout.
- Turns itself off after 10 minutes, or any time from 1 to 60 minutes. The limit can be turned off.
- Hold ⇧⌘W for 3 seconds while cleaning to open settings.
- ⌘⌥Esc, the power button and sleep always work.
- Shows how to leave each time it starts.
- Blanks the app area of the Touch Bar.
- Walks through the one permission it needs, with the right names for macOS 13 to 27.
- A classic icon for macOS 13 to 15, and a layered one for macOS 26 and later that follows the Default, Dark, Clear and Tinted styles, also inside the app.
- Stops and explains itself when macOS hides key presses from it or takes its permission away.

Known limits: the Touch Bar's Control Strip stays visible, the app isn't notarized, and blocking has been verified by hand only with a
built-in keyboard and trackpad.
