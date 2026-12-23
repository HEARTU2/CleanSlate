# Permissions

## Accessibility

CleanSlate needs one permission. macOS has renamed it twice:

| macOS | Privacy & Security › |
| --- | --- |
| 13 to 26 | Accessibility |
| 27.0 to 27.2 | Device Control and Data Access |
| 27.3 or later | System & App Protection Override (**Override System Protections**) |

**Why.** To drop input before other apps get it, CleanSlate creates an *active* event tap with
`CGEvent.tapCreate(… options: .defaultTap …)`. macOS lets only approved apps do that. Without the permission
the call returns nothing, and CleanSlate shows its setup instead of a black screen.

**What it allows.** More than CleanSlate uses: an app with this permission can read and send input and
control other apps. macOS has no smaller permission for blocking input. [Privacy](../PRIVACY.md) lists what
CleanSlate reads.

**How it is checked.** `AXIsProcessTrusted()` when CleanSlate opens or becomes active, once a second while
the setup page waits, and once a second while cleaning. Taking the permission away during cleaning ends the
session and opens a page that explains how to turn it back on. Opening CleanSlate without it leads to the same page.

**How it is requested.** The first click uses `AXIsProcessTrustedWithOptions`, which adds CleanSlate to the
list and offers to open it. Later clicks open the page directly.

## Input Monitoring, only when macOS insists

An active tap should need nothing more. Reports about macOS 27 disagree:
[KeyPath](https://github.com/malpern/KeyPath/pull/1379) found that Input Monitoring isn't needed, while
[Deck](https://github.com/yuzeguitarist/Deck/issues/279) found a system that refused its keyboard tap
without it.

So CleanSlate asks macOS instead of guessing. If `CGPreflightListenEventAccess()` says no, it tries to create
a tap for key presses, throws it away at once, and asks for Input Monitoring only if macOS refused.

## macOS 27.3

macOS 27.3 splits the list in two. An app that blocks input belongs under **System & App Protection
Override**, and each category shows a warning that has to be accepted. **Choose Apps** gives a smaller
permission that doesn't cover blocking input. A permission given before the update is kept. This comes from
published descriptions by [TidBITS](https://talk.tidbits.com/t/macos-27-3-makes-app-permissions-scarier-and-more-confusing/34940)
and [Wojciech Kulik](https://wojciechkulik.pl/blog/macos-27-3-new-accessibility-permission-warning-is-beyond-ridiculous/);
CleanSlate has not been run on macOS 27.

## Why the switch can be on but not work

macOS remembers an app by its signature. CleanSlate has no Developer ID, so its signature is a fingerprint of
that exact build. After an update, or a new build of your own, the old entry no longer matches. Remove it with
the minus button and add CleanSlate again. A Developer ID signature would avoid this.

While developing, `tccutil reset Accessibility io.github.heartu2.CleanSlate` clears the entry.

## What CleanSlate doesn't ask for

Administrator access, Screen Recording, Full Disk Access, Automation, notifications, a login item or a system
extension.
