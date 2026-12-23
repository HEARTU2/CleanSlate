# Troubleshooting CleanSlate

## Get your Mac back

If the screen is black and you want it back now, do any one of these:

1. Hold **⌘W** for 3 seconds. Keep both keys down; letting go starts over.
2. Press **⌘⌥Esc**. CleanSlate stops at once and macOS shows Force Quit.
3. Press the **power button**, or close the lid. CleanSlate stops when the Mac sleeps or locks.
4. Wait for the time limit, 10 minutes unless you changed it or turned it off.
5. From another computer, if Remote Login is on: `killall CleanSlate`.

Holding the power button until the Mac turns off also works, but loses unsaved work in other apps.

## Problems

| Symptom | What to do |
| --- | --- |
| macOS won't open CleanSlate the first time | It isn't notarized. Follow [Install CleanSlate](INSTALL.md#open-cleanslate-the-first-time): **Done**, then **Open Anyway** in **System Settings › Privacy & Security**. Stop if macOS says *damaged* or *malware*. |
| The switch is on, but CleanSlate still asks for it | macOS ties the permission to one exact copy, so it stops matching after an update or a new build. Select CleanSlate in the list, remove it with the minus button, then add it again. |
| **Permission needed again** | The permission was turned off, or this is a different copy of CleanSlate. Follow the steps on that page. It updates by itself. |
| CleanSlate isn't in the list | Click **Open System Settings** in CleanSlate again, or add it with the plus button from Applications. |
| macOS 27.3 shows an alarming warning | Every app that can block input gets it. Choose **Override System Protections**, not **Choose Apps**, and click each **OK**. |
| CleanSlate asks for **Input Monitoring** | Some macOS 27 systems need it as well. Turn it on, and choose **Quit & Reopen** if macOS offers it. |
| **Another app is protecting the keyboard** | A password field, or an app such as Terminal with **Secure Keyboard Entry**, hides key presses from CleanSlate. Close the password prompt, or turn that option off in the app's menu, then open CleanSlate again. |
| **Cleaning stopped** | macOS stopped CleanSlate from blocking input, so it gave control back. Open it again. If it repeats, remove CleanSlate from the permission list and add it again. |
| Part of the Touch Bar stays lit | That is macOS's Control Strip. Turn off **Show Control Strip** in **System Settings › Keyboard › Touch Bar Settings**. |
| The Mac still sleeps when I press the power button or Touch ID | Intended. They always work, so you can't be locked out. |
| ⌘W does nothing on my keyboard layout | CleanSlate uses the key that types **W** in your current layout. On AZERTY, for example, that is the key marked W, not the one in the US position. |
| I can't find the settings | While cleaning, hold **⇧⌘W** for 3 seconds. In setup, press **⌘,**. Without cleaning first, run `open -a CleanSlate --args --settings` in Terminal. |

Still stuck? Open an issue with your macOS version, Mac model and what you saw.
