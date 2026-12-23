# Architecture

CleanSlate is one small app with no helper processes and no third-party code.

## Layout

| Folder | Contents |
| --- | --- |
| `App` | `AppDelegate`: decides between cleaning, setup and settings, and quits afterwards |
| `Core` | `Phase` (states, and what follows each ending), `CleaningSession` (one session), `EnvironmentGuard` (sleep, lock, permission), timers and the watchdog |
| `Input` | `InputBlocker` (the event tap), `InputFilter` (what to drop), `ExitShortcut` (the 3-second hold) |
| `Display` | `Blackout` (black windows), `DisplayPlan` (which displays changed), `ReminderView` |
| `Permissions` | Checks and requests, and the right page name for each macOS |
| `TouchBar` | The blank Touch Bar, and which Macs have one |
| `Views`, `Models` | The SwiftUI setup and settings windows, and the three stored settings |

Decisions live in plain value types (`Phase`, `ExitShortcut`, `InputFilter`, `DisplayPlan`), so tests need no
permission or display. `InputBlocker`, `Blackout` and `EnvironmentGuard` do the system work, behind small protocols
that tests replace.

SwiftUI is used only for setup and settings. A normal launch goes straight to AppKit.

## One session

```
ready ─▶ starting ─▶ cleaning
             │           │
             └─────┬─────┘
                   ▼
              recovering ─▶ terminated ─▶ quit, settings or permission help
```

`Phase.after(_:)` returns nothing for an event that makes no sense in a state, so a late callback can't restart
a finished session.

1. **Arm the way out.** The time limit if there is one, a 3-second start limit, the watchdog and the sleep and lock observers
   start before any input is touched.
2. **Block.** `InputBlocker` creates an active tap at `cghidEventTap` for every event type.
3. **Prove it.** It posts one marked pointer event. Only when the tap catches it are the displays covered. A tap can exist
   and still receive nothing, which would leave a black screen over a live keyboard.
4. **Clean.** Once a second, the session checks that the tap is on, the permission is still given, the screen isn't
   locked and no app uses Secure Keyboard Entry.
5. **End.** Every way out goes through `CleaningSession.end(_:)`, which works once and undoes everything.

## Decisions worth knowing

**The tap runs on the main thread.** It looks like a mistake, but a hang then can't leave input blocked: macOS disables a tap
whose app doesn't answer. The filter allocates nothing, so it stays fast. When macOS pauses a tap, CleanSlate resumes it at
most twice in 10 seconds and restarts any hold in progress, because key releases may have been missed.

**W stays blocked until it is let go.** The screens come back as soon as the 3 seconds are up, but W is still down. Its
repeats would reach the next app as ⌘W and close a window, so only that key stays blocked until released, for 30 seconds
at most.

**Extra keys don't cancel the hold.** A stuck key or Caps Lock must not prevent leaving. A key repeat doesn't start a hold,
since W may have been down since before cleaning began.

**Shift never interrupts the hold.** It is read once, when the 3 seconds are up: with Shift down, settings open. A stuck Shift key
therefore leads to settings, never to a Mac that can't be left.

**The time limit can be turned off.** ⌘W, ⌘⌥Esc, the power button, the health check and the
watchdog don't depend on it. It is on by default, and an invalid stored value means 10 minutes.

**Two misses before giving up.** One failed health check can be a pause macOS is about to report. Two in a row end the session.

**It becomes an accessory app while cleaning.** Windows of a regular app don't appear over another app's full-screen Space. It
starts as a regular app because setup windows otherwise open behind others.

**Covers sit at `CGShieldingWindowLevel()`**, above the menu bar, Dock and notifications. `DisplayPlan` compares displays with
covers whenever macOS reports a change, so each display has exactly one.

**Time is measured from boot**, so changing the clock can't shorten or extend a session.

## What each exit does

| Event | Screens return | Then |
| --- | --- | --- |
| ⌘W held for 3 seconds | At once | Waits for W to be released, quits |
| ⇧⌘W held for 3 seconds | At once | Waits for W to be released, opens settings |
| Time limit | At once | The same, if W is down |
| ⌘⌥Esc | At once | macOS shows Force Quit |
| Sleep, lock, user switch, log out | At once | Quits |
| Permission taken away | At once | Opens the permission page |
| Tap failed, or Secure Keyboard Entry | At once | Explains, then quits |
| Crash or `kill` | macOS removes the windows and the tap | |
| Main thread stuck for 10 seconds | The watchdog ends the process | |
