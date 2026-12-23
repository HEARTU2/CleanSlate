# Security

## Reporting a problem

Report vulnerabilities privately with **Report a vulnerability** on the repository's **Security** tab. If
it isn't available, open an issue that asks for a private contact, without any details. Include the
CleanSlate version, your macOS version and Mac model, and steps to reproduce it.

Only the latest release gets fixes.

## What CleanSlate does about security

An app that can block all input has two ways to go wrong: it could lock you out, or it could misuse what it
sees. The design aims at both.

**It can't keep you out**

- Everything it changes belongs to its own process: an event tap, some windows, the pointer and a sleep
  assertion. When the process ends for any reason, macOS undoes all of it.
- The screen is covered only after a test event proves that blocking works. If that takes longer than
  3 seconds, CleanSlate gives up.
- The time limit is on by default. Someone can turn it off, and then ⌘W, ⌘⌥Esc and the power button remain. An impossible value in an
  edited settings file counts as 10 minutes.
- ⌘⌥Esc, the power button, sleep, restart and shut-down are never blocked.
- Input is handled on the main thread on purpose. If the app hangs, macOS switches the event tap off, and a
  watchdog on another thread ends the process after 10 seconds.
- Sleep, a locked screen, a user switch or a removed permission end the session.

**It can't be used against you**

- No key press is stored, logged or sent. See [Privacy](PRIVACY.md).
- No networking code, third-party code, updater, helper, login item or administrator request.
- No private frameworks, entitlements, scripting interface or URL scheme.
- It uses the hardened runtime. It isn't sandboxed, because Apple's sandbox isn't designed for apps that need this
  permission.
- If another app turns on Secure Keyboard Entry, usually for a password, CleanSlate stops within about a
  second and says why.

CleanSlate never asks you to turn off Gatekeeper, System Integrity Protection or any other protection.

## What hasn't been established

- CleanSlate is **ad hoc signed and not notarized**. The signature shows the app is intact, not who made it.
  Compare the checksum on the release page.
- There has been a source review during development, but **no independent audit**.
- Blocking input was verified by hand only with one Mac's built-in keyboard and trackpad. See [Testing](docs/TESTING.md).
- If another app holds the same permission, it can post events of its own or intercept them first.
  CleanSlate protects against accidental input, not against malware. Don't use it to lock a Mac.
