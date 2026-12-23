# Privacy

CleanSlate collects nothing, sends nothing and has no account.

## What it sees

The permission CleanSlate needs lets an app receive every key press, click and pointer movement. While
cleaning, CleanSlate uses it to drop them. For each event it reads only what it needs to decide:

| It reads | To |
| --- | --- |
| The type of event | Know whether it is a key, a modifier or something else |
| The key code, repeat flag and modifier keys of a key press | Recognise ⌘W, ⇧⌘W and ⌘⌥Esc |
| The subtype of a system event | Let the power button, sleep, restart and shut-down through |
| A marker number | Recognise the one harmless test event it sends itself |

Every other event is dropped on the spot. Key presses are not stored, counted, logged or shown. When
CleanSlate is not cleaning, it receives no input from other apps, and it quits after each session.

## What it stores

Three settings, in `~/Library/Preferences/io.github.heartu2.CleanSlate.plist`:

- `timeoutMinutes`: when to turn off automatically.
- `noTimeLimit`: whether you turned that off.
- `setupComplete`: whether the walkthrough is finished.

macOS itself stores the permission you gave, and may write a crash report if CleanSlate crashes. macOS
shares crash reports only if you allow that in System Settings.

## What it sends

Nothing. CleanSlate has no networking code, analytics, advertising or update check. The buttons that open
System Settings are the only links it opens, plus the project page on GitHub if the build includes one.

## Checking this yourself

The whole app is about 1,700 lines of Swift. The part that sees input is
[InputFilter.swift](CleanSlate/Input/InputFilter.swift) and
[InputBlocker.swift](CleanSlate/Input/InputBlocker.swift).
