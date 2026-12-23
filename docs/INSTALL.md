# Install CleanSlate

## Requirements

- macOS 13 Ventura or later, on Apple silicon or Intel.
- Less than 2 MB of space.

## Why macOS asks you to approve CleanSlate

CleanSlate is ad hoc signed and not notarized. The signature lets macOS check that the app is intact, but
it doesn't prove who made it, so macOS asks you to approve it the first time you open it.

You approve it with a normal macOS control. You never need to turn off Gatekeeper, System Integrity
Protection or any other protection, and CleanSlate doesn't ask you to.

## Download from GitHub

1. Open the [Releases](../../../releases) page and choose the newest release.
2. Under **Assets**, download `CleanSlate-<version>.dmg` and `CleanSlate-<version>.sha256`.
3. To check the download, open Terminal, go to the folder that holds both files and run this with the
   version you downloaded:

   ```sh
   shasum -a 256 --ignore-missing -c CleanSlate-1.0.0.sha256
   ```

   It prints `CleanSlate-1.0.0.dmg: OK`. If it prints anything else, delete both files and download them
   again.

The ZIP holds the same app without the installer window.

## Install

1. Open the disk image. A window opens with CleanSlate, the Applications folder and a guide.

   ![The installer window](screenshots/installer.png)

2. Drag **CleanSlate** onto **Applications**.
3. Eject the disk image.

## Open CleanSlate the first time

### macOS 15 Sequoia or later

1. Open **CleanSlate** from the Applications folder. macOS says it could not verify CleanSlate. Choose
   **Done**.
2. Open **System Settings**, choose **Privacy & Security** and scroll to the **Security** section.
3. Next to the message about CleanSlate, choose **Open Anyway**.
4. Enter your password or use Touch ID. Choose **Open** if macOS asks again.

The **Open Anyway** button stays for about an hour after the blocked attempt. If it is missing, open
CleanSlate again and return to Privacy & Security.

### macOS 13 Ventura and macOS 14 Sonoma

Control-click CleanSlate in Applications, choose **Open**, then choose **Open** in the dialog. The steps
for Sequoia also work.

### If macOS says something else

- **"CleanSlate is damaged and can't be opened"** or a malware warning: don't override it. Move CleanSlate
  to the Trash, download it again and check the checksum.
- **No Open Anyway button**: open CleanSlate once more, then go straight to Privacy & Security.

Apple's own description of this approval is at
[support.apple.com/en-us/102445](https://support.apple.com/en-us/102445).

## Set up CleanSlate

The first time it opens, CleanSlate walks you through turning on one switch in System Settings.

1. Choose **Continue**, then **Open System Settings**. If macOS shows a message, choose **Open System
   Settings** there too.
2. Turn on **CleanSlate** in the list, and enter your password if asked.
3. Return to CleanSlate. The page updates by itself.

| macOS | The list is called |
| --- | --- |
| 13 to 26 | **Accessibility** |
| 27.0 to 27.2 | **Device Control and Data Access** |
| 27.3 or later | **System & App Protection Override** |

On macOS 27.3 or later, choose **Override System Protections**, not **Choose Apps**, and click **OK** for
each category. Every app that blocks input gets this warning.

If CleanSlate then asks for **Input Monitoring** as well, turn that on the same way. It asks only when
macOS refuses to work without it.

## Update CleanSlate

CleanSlate never checks for updates. To update by hand:

1. Open the new disk image, drag CleanSlate to Applications and choose **Replace**.
2. Approve the new copy with **Open Anyway**, as above.
3. In the permission list, select the old CleanSlate, remove it with the minus button, and turn the new one
   on. macOS ties the permission to one exact copy of an app that has no Developer ID.

Your settings stay as they are.

## Remove CleanSlate

1. Drag CleanSlate from Applications to the Trash.
2. Remove it from the permission list in **System Settings › Privacy & Security**.
3. To remove its settings as well, run `defaults delete io.github.heartu2.CleanSlate` in Terminal.
