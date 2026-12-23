<p align="center">
  <img src="docs/screenshots/icon.png" width="128" alt="The CleanSlate icon: a blue cloth wiping a dark screen">
</p>

# CleanSlate

![macOS 13 or later, Apple silicon and Intel](https://img.shields.io/badge/macOS-13%2B%20%C2%B7%20Apple%20silicon%20%26%20Intel-555)
[![License: GPL v3](https://img.shields.io/badge/license-GPLv3-555)](LICENSE)

CleanSlate is a small, native Mac app for cleaning your screen and keyboard. Open it and every display
turns black while the keyboard, trackpad and mouse are ignored, so you can wipe everything down without
typing, clicking or opening anything. **Hold ⌘W for 3 seconds** and your Mac is back as you left it.

**[Download](../../releases/latest)** · [Install guide](docs/INSTALL.md) ·
[Troubleshooting](docs/TROUBLESHOOTING.md) · [Compatibility](docs/COMPATIBILITY.md) ·
[Changelog](CHANGELOG.md)

![The reminder shown when cleaning starts](docs/screenshots/reminder.png)

## Contents

[Features](#features) · [Requirements](#requirements) · [Install](#install) ·
[First-time setup](#first-time-setup) · [Use CleanSlate](#use-cleanslate) ·
[If something goes wrong](#if-something-goes-wrong) · [Touch Bar](#touch-bar) ·
[Privacy and security](#privacy-and-security) · [Questions](#questions) ·
[Documentation](#documentation) · [Build from source](#build-from-source) ·
[Status and limits](#status-and-limits) · [License](#license)

## Features

- **Opens straight into cleaning.** No menus, no menu bar icon, nothing running in the background.
- **Covers every connected display**, including one you plug in halfway through.
- **Ignores the keyboard, media keys, trackpad and mouse**, both built in and external.
- **Blacks out the Touch Bar's app area** on MacBook Pros that have one. See [Touch Bar](#touch-bar).
- **Reminds you how to leave** each time it starts, then fades to pure black.
- **Turns itself off** after 10 minutes, or any time from 1 to 60 minutes. You can also turn the limit off.
- **Keeps the Mac awake** while you clean.
- **Small and native.** Swift and AppKit, about 1.5 MB, with no third-party code and no network access.

## Requirements

- macOS 13 Ventura or later, on Apple silicon or Intel.
- One permission, which CleanSlate walks you through the first time.

CleanSlate has been checked by hand only on macOS 15.8 on an Apple silicon MacBook Pro with Touch Bar.
[Compatibility](docs/COMPATIBILITY.md) lists what is tested and what is not.

## Install

CleanSlate is ad hoc signed and **not notarized by Apple**, so macOS asks you to approve it once. You
don't need to turn off any macOS protection.

1. Download `CleanSlate-<version>.dmg` from the [Releases](../../releases) page.
2. Open the disk image and drag **CleanSlate** onto **Applications**.
3. Open CleanSlate. When macOS says it could not verify it, choose **Done**.
4. Open **System Settings › Privacy & Security**, scroll down and choose **Open Anyway**.

![The installer window](docs/screenshots/installer.png)

The installer window shows these steps too. The [install guide](docs/INSTALL.md) covers macOS 13 and 14,
checking the download, updating and removing CleanSlate.

## First-time setup

macOS lets an app block input only if you allow it in System Settings. A short walkthrough opens the
right page and moves on by itself once the switch is on.

| 1. Welcome | 2. Turn on one switch |
| --- | --- |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/welcome-dark.png"><img alt="The welcome page" src="docs/screenshots/welcome-light.png"></picture> | <picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/permission-dark.png"><img alt="The permission page, with three steps" src="docs/screenshots/permission-light.png"></picture> |
| **3. Choose a time limit** | **4. Ready** |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/timelimit-dark.png"><img alt="The time limit page, set to 10 minutes" src="docs/screenshots/timelimit-light.png"></picture> | <picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/ready-dark.png"><img alt="The ready page, showing how to exit" src="docs/screenshots/ready-light.png"></picture> |

The switch has a different name in each macOS:

| macOS | Under Privacy & Security |
| --- | --- |
| 13 to 26 | **Accessibility** |
| 27.0 to 27.2 | **Device Control and Data Access** |
| 27.3 or later | **System & App Protection Override**, then **Override System Protections** |

The permission lets CleanSlate receive input before other apps do, which is how it can drop it.
[Permissions](docs/PERMISSIONS.md) explains exactly what is used and why.

## Use CleanSlate

| To | Do this |
| --- | --- |
| Start cleaning | Open CleanSlate |
| **Stop cleaning** | **Hold ⌘W for 3 seconds**, with either Command key |
| Stop right away | Press ⌘⌥Esc |
| Open settings | While cleaning, hold **⇧⌘W** for 3 seconds |

If you do nothing, CleanSlate turns itself off after 10 minutes and quits. Setup asks for the time you want, and settings can change it.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/settings-dark.png">
  <img alt="CleanSlate's settings" src="docs/screenshots/settings-light.png" width="480">
</picture>

On a laptop, wipe the keys gently: the power button and Touch ID still belong to macOS.

## If something goes wrong

CleanSlate can't lock you out for long. Any one of these gives your Mac back:

1. Hold **⌘W** for 3 seconds.
2. Press **⌘⌥Esc**. CleanSlate stops at once and macOS shows Force Quit.
3. Press the **power button** or close the lid. CleanSlate stops when the Mac sleeps or locks.
4. Wait for the time limit, 10 minutes unless you changed or turned it off.

If you turn the time limit off, only the first three work. Keep that in mind on a Mac whose keyboard is failing.

Everything CleanSlate does lasts only as long as its process. If it crashes or freezes, macOS removes
the block; a watchdog also ends CleanSlate if it stops responding for 10 seconds.

## Touch Bar

On a MacBook Pro with a Touch Bar, CleanSlate blanks the part apps are allowed to draw, including the Esc
key on models where it is on the Touch Bar.

**macOS keeps its own Control Strip**, the brightness and volume buttons on the right, visible. No public
API lets an app hide it, and CleanSlate doesn't use private ones. To black out the whole bar, open **System
Settings › Keyboard › Touch Bar Settings** and turn off **Show Control Strip**. CleanSlate's settings have
a button that takes you there.

Whether touches on the Control Strip are ignored has **not been verified**, so treat it as live.

## Privacy and security

- **Nothing is recorded.** While cleaning, CleanSlate drops each event as it arrives. It looks only for the
  exit keys, Force Quit and the power button.
- **Nothing is sent.** There is no networking code, no telemetry, no account and no update check.
- **Three settings are stored**: the time limit, whether it is on, and whether setup is finished.
- **macOS protections stay on.** No administrator password, helper, kernel extension or login item.

See [Privacy](PRIVACY.md) and [Security](SECURITY.md).

## Questions

**Why does macOS say it can't verify CleanSlate?** It isn't signed with an Apple Developer ID or
notarized. Follow the [install guide](docs/INSTALL.md). If macOS says it is *damaged* or *malware*
instead, don't override it: delete it and download it again.

**I turned the switch on and it still asks.** macOS ties the permission to one exact copy. Select
CleanSlate in the list, remove it with the minus button, then add it again. You need to do this after
each update too.

**What if the permission gets turned off later?** CleanSlate notices when you open it, or within about a second
while cleaning. It never leaves you with a black screen and a live keyboard. It opens a page that walks you
through turning the permission back on, and moves on by itself.

**Can I leave one display on?** No. CleanSlate assumes you are cleaning everything that is connected.

**Will it wipe liquid damage away?** No. CleanSlate stops accidental input, nothing else. Follow
[Apple's cleaning advice](https://support.apple.com/en-us/103258), and shut the Mac down for anything
wetter than a lightly damp cloth.

More answers are in [Troubleshooting](docs/TROUBLESHOOTING.md).

## Documentation

| For | Read |
| --- | --- |
| Installing, updating and removing | [Install CleanSlate](docs/INSTALL.md) |
| Something went wrong | [Troubleshooting](docs/TROUBLESHOOTING.md) |
| Which Macs and versions work | [Compatibility](docs/COMPATIBILITY.md) |
| What the permission allows | [Permissions](docs/PERMISSIONS.md) |
| What is stored and sent | [Privacy](PRIVACY.md) |
| Reporting a vulnerability | [Security](SECURITY.md) |
| How it is built | [Architecture](docs/ARCHITECTURE.md), [Testing](docs/TESTING.md), [Contributing](CONTRIBUTING.md) |
| Changing the icon | [Icon](docs/ICON.md) |
| Making a release | [Releasing](docs/RELEASING.md) |

## Build from source

You need Xcode 16 or later, or just the Command Line Tools with Swift 6. There are no dependencies to
download.

```sh
./scripts/test.sh      # unit tests, with simulated input only
./scripts/build.sh     # build/CleanSlate.app, universal
./scripts/package.sh   # dist/CleanSlate-<version>.dmg, .zip and .sha256
```

You can also open `CleanSlate.xcodeproj` and press Run, which opens settings instead of starting to
clean. See [Contributing](CONTRIBUTING.md).

## Status and limits

- Blocking input has been verified with one Mac's built-in keyboard and trackpad. That includes the
  three-finger swipe between desktops. Media keys and external keyboards and mice are still to be checked. [Testing](docs/TESTING.md) lists everything.
- The Touch Bar's Control Strip stays visible unless you hide it in System Settings.
- The power button, Touch ID and closing the lid keep working, on purpose.
- While an app such as Terminal uses Secure Keyboard Entry, macOS hides key presses from CleanSlate.
  CleanSlate then stops and tells you, rather than pretending the keyboard is blocked.
- Intel Macs, macOS versions other than 15.8 and physical external displays are untested.

## License

Copyright © 2026 CleanSlate contributors.

CleanSlate is free software under the [GNU General Public License, version 3](LICENSE). You may use, study, share and change it. If you share a
changed version, share its source code under the same license. It comes with no warranty. It is independent of Apple.
