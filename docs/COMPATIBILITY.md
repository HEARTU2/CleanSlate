# Compatibility

**Verified** means seen working on real hardware. **Expected** means built for it, but not tried.

## macOS

| Version | Status |
| --- | --- |
| 15.8 | Verified: windows, displays, Touch Bar, time limit, blocking the built-in keyboard and trackpad, ⌘W and ⇧⌘W |
| 13, 14 | Expected. The oldest version CleanSlate builds for |
| 26 | Expected. The source compiles without warnings against the macOS 26.2 SDK |
| 27.0 to 27.2 | Expected. Setup uses the new permission name |
| 27.3 or later | Expected. Setup explains **Override System Protections** |

## Macs

| Mac | Status |
| --- | --- |
| 13-inch MacBook Pro (M2) with Touch Bar | Verified, as above |
| Other Apple silicon Macs | Expected |
| Intel Macs | Expected. The app is universal; its Intel half has been compiled but never run |
| iMac, Mac mini, Mac Studio, Mac Pro | Expected. Nothing depends on a built-in keyboard, trackpad or display |

## Displays

CleanSlate covers every connected display. There is no setting for it.

- Verified with three simulated displays, plugging one in and unplugging two during a session. No physical
  external display has been tried.
- Mirrored displays should share one cover. Displays that need a driver, such as DisplayLink, should work because
  macOS presents them as ordinary displays; none has been tried.
- An iPad used with Sidecar counts as a display. Its own touchscreen is not blocked. With Universal Control,
  the other device keeps its own input.

## Keyboards, mice and trackpads

CleanSlate blocks input as macOS delivers it, not device by device, so USB and Bluetooth devices need no special
handling. None has been tested yet.

- **⌘W** means the key that types W in the current layout, so AZERTY, Dvorak and others work.
- **Power button and Touch ID** keep working, including on a Magic Keyboard.
- **An external keyboard's or mouse's own functions**, such as pairing buttons or lighting, happen inside the
  device and can't be blocked.
- **Bluetooth devices** that disconnect during cleaning can still be left behind with the time limit, the
  power button or another keyboard.
- **Trackpad gestures** such as Mission Control are meant to be blocked, but macOS handles some of them at a low
  level. Not yet verified.
- **Remote control**, such as Screen Sharing, has not been tested. Remote input may still get through.

## Touch Bar

| Part | During cleaning |
| --- | --- |
| App area | Black. Verified on the 13-inch MacBook Pro (M2) |
| Esc on the Touch Bar (models without an Esc key) | Expected to be black |
| Control Strip | **Stays visible.** macOS draws it, and no public API hides it |
| Touches on the Control Strip | Not verified. Treat it as live |

To black out the whole bar, turn off **Show Control Strip** in **System Settings › Keyboard › Touch Bar Settings**.
Macs without a Touch Bar never see it mentioned, in setup or in settings.

Private interfaces can cover the Control Strip. CleanSlate doesn't use them: they are undocumented, can break in
any update, and could leave the strip blank after a crash.

## Known interactions

- **Secure Keyboard Entry.** While a password field or an app such as Terminal uses it, macOS hides key presses from
  apps like CleanSlate. CleanSlate stops within about a second and explains.
- **Full-screen apps and Spaces.** Covered. Verified by starting over another app's full-screen window.
- **Other apps that intercept input**, such as key remappers, may see events first. A remapper that swallows ⌘W also hides
  it from CleanSlate; ⌘⌥Esc, the power button and the time limit remain.
- **App icon on macOS 26 and later.** A layered icon follows the Default, Dark, Clear and Tinted styles, in the Dock and inside the app. Tested on
  macOS 26.7 with an empty app that has the same icons. See [Icon](ICON.md).

Tried it on something not listed? Please open a *Hardware or macOS report*.
