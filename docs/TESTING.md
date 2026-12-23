# Testing

## Automated tests

```sh
./scripts/test.sh
```

68 tests run in under a second. They use simulated input and a hand-driven clock: they never create an event tap, cover a display or ask for a
permission, so they are safe to run anywhere.

| Tests | Cover |
| --- | --- |
| `ExitShortcutTests` | The 3-second hold with and without Shift, early release of either key, key repeats, missed releases |
| `InputFilterTests` | What is blocked, what always passes, media keys against the power button, resuming a paused tap, keyboard layouts |
| `CleaningSessionTests` | Starting, every way out, the time limit, recovery, failures, ending exactly once |
| `PhaseTests`, `FollowUpTests` | Allowed and refused state changes, and what happens after each kind of ending |
| `PermissionTests` | Which permission is missing, and page names in macOS 13 to 27 |
| `DisplayPlanTests` | Displays added, removed and resized |
| `MainSchedulerTests`, `WatchdogTests` | Real timers, and ending a stuck app |
| `OldPermissionEntryTests` | Setup explains an old permission entry at the right time |
| `AppIconImageTests` | The icon in the app uses the kind of view that follows the Dock |
| `PreferencesTests` | Safe defaults, 1 to 60 minutes, no limit, and reading what was typed |
| `MinutesBoxTests` | The number box: typing, correcting, the arrows and Return |
| `ReminderTests`, `TouchBarHardwareTests` | The reminder's wording, and which Macs have a Touch Bar |

With Xcode the script uses `xcodebuild test`; without it, Swift Testing from the Command Line Tools.

## Checked for version 1.0.0

On a 13-inch MacBook Pro (M2) with Touch Bar and macOS 15.8, in December 2026. A small test program ran the app's own display and session code with
blocking left out, so these say nothing about real input.

| Check | Result |
| --- | --- |
| Black covers the whole display, above the menu bar and Dock | Passed |
| Starting over another app's full-screen Space | Passed, 10 of 10 starts |
| Three simulated displays, one plugged in and two unplugged during a session | Passed: every display covered exactly at each half-second check |
| The reminder shows on every display, then fades to pure black | Passed |
| The time limit ends a session and removes every window | Passed: 9.03 s with a 9 s limit |
| The Mac is kept awake during a session, and not after | Passed |
| The Touch Bar's app area goes black | Passed |
| The Touch Bar's Control Strip goes black | **Failed, as documented.** macOS keeps it visible |
| Without the permission, no event tap is created and setup opens | Passed |
| Settings open in front, and quitting leaves nothing running | Passed |
| First launch through all four setup pages, into cleaning, and out with ⌘W | Passed, with simulated keys and permission |
| ⇧⌘W opens settings, and a lost permission opens its page, at launch and while cleaning | Passed, with simulated keys and permission |
| Typing in the time limit box, its arrows, and Return | Passed |
| Light and dark appearance, with and without a Touch Bar | Passed, by looking at every page |
| Disk image and ZIP: checksum, signature and contents | Passed |

### Performance

Measured on the same Mac with the universal Release build.

| Measurement | Result |
| --- | --- |
| Opening the app until its settings window is on screen | 0.43 s the first time, then 0.26 s |
| Memory, settings open | 21 MB |
| Memory, while cleaning | 19 MB |
| Processor time while cleaning, after the reminder | None measurable in 2 s |
| Size of the app | 1.5 MB |

Memory is the footprint reported by `footprint`. These are single short measurements, not a benchmark.

## Checks to do by hand

**Read this first.** These block the real keyboard and mouse. Save your work, set the time limit to 2 minutes in setup or settings,
and remember the ways out: hold ⌘W, press ⌘⌥Esc, press the power button, or wait.

### Input

| # | Check | Expected | Status |
| --- | --- | --- | --- |
| 1 | **Blocks input:** type, click, scroll | Nothing reaches the app underneath | Passed on macOS 15.8 (M2 MacBook Pro), with the built-in keyboard and trackpad |
| 2 | **Leaves on ⌘W:** hold for 3 seconds, with each Command key | Screens return, and no window closes in the app underneath | Passed on macOS 15.8 (M2 MacBook Pro): leaves cleaning. Each Command key, and the windows underneath, not checked separately |
| 3 | Let go of ⌘W after 2 seconds | Stays black | Not tested |
| 4 | ⌘Tab, ⌘Space, ⌘Q, Mission Control, screenshots | Ignored | Not tested |
| 5 | Brightness, volume and media keys | Ignored | Not tested |
| 6 | Trackpad gestures with three and four fingers | Ignored | Three-finger swipe between desktops: passed on macOS 15.8. Four fingers: not tested |
| 7 | ⌘⌥Esc | Ends at once and shows Force Quit | Not tested |
| 8 | Wait for the time limit | Screens and input return | Not tested with real input |
| 8a | **Opens settings on ⇧⌘W:** hold for 3 seconds | Screens return, settings open and stay open | Passed on macOS 15.8 (M2 MacBook Pro) |
| 8b | Turn the time limit off, then leave with ⌘W, ⌘⌥Esc and the power button | Each one works | Not tested |
| 9 | External keyboard and mouse, USB and Bluetooth | Ignored, and ⌘W works from them | Not tested |
| 10 | Touch the Touch Bar's app area and Control Strip | App area ignored. Note what the Control Strip does | Not tested |

### Permission

| # | Check | Expected | Status |
| --- | --- | --- | --- |
| 11 | Open without the permission | Setup | Passed |
| 12 | Turn the permission on while setup waits | The page moves on by itself | Not tested without an older entry |
| 12a | The same, with the entry of an earlier build in the list | macOS keeps refusing. The page explains how to replace the entry | Passed on macOS 15.8 |
| 13 | Run `tccutil reset Accessibility io.github.heartu2.CleanSlate` from another computer while cleaning | Ends within about a second and shows how to turn it back on | Not tested |
| 14 | Turn on Secure Keyboard Entry in Terminal, then start | Stops and explains | Not tested |

### Recovery

| # | Check | Expected | Status |
| --- | --- | --- | --- |
| 15 | Press the power button or Touch ID, or close the lid | Ends; no black screen after waking | Not tested |
| 16 | `killall -9 CleanSlate` from another computer | Screens and input return at once | Not tested |
| 17 | `killall -STOP CleanSlate` from another computer | Input returns. End it with `killall -9` | Not tested |
| 18 | Open CleanSlate again after each of these | Starts normally | Not tested |
| 19 | Restart with CleanSlate open | It doesn't open by itself at login | Not tested |

### Hardware and macOS

| # | Check | Status |
| --- | --- | --- |
| 20 | Apple silicon Mac | Partly, as above |
| 21 | Intel Mac | Not tested |
| 22 | MacBook with no Touch Bar | Not tested. Its screens were checked by simulating one |
| 23 | iMac, Mac mini, Mac Studio or Mac Pro | Not tested |
| 24 | Physical external displays, also mirrored | Not tested |
| 25 | macOS 13, 14, 26 and 27 | Not tested |
| 26 | The Xcode project in Xcode, and the CI workflow | CI passed: tests, build and packaging with `xcodebuild`. Not opened in the Xcode app |
| 27 | On macOS 26 or later: the Dock icon in each style, and the setup window following a change while it is open | Not tested |
| 28 | First open of a downloaded copy, with **Open Anyway** | Not tested |

When you complete one, change its status and note the Mac and macOS version.
