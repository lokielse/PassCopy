# Installing PassCopy

PassCopy is free and isn't signed with a paid Apple Developer ID. macOS therefore shows a warning the first time you open it. That's expected; this page shows how to get past it safely. You only need to do it once per install or update.

Requirements: an **Apple Silicon Mac** (M1 or later) with **macOS 14 Sonoma or later**.

- [Option 1: one-line install in Terminal (easiest)](#option-1-one-line-install-in-terminal-easiest)
- [Option 2: download the disk image](#option-2-download-the-disk-image)
  - [macOS 15 Sequoia and later](#macos-15-sequoia-and-later)
  - [macOS 14 Sonoma](#macos-14-sonoma)
- [Option 3: remove the warning with one Terminal command](#option-3-remove-the-warning-with-one-terminal-command)
- [Troubleshooting](#troubleshooting)
- [Uninstall](#uninstall)

## Option 1: one-line install in Terminal (easiest)

1. Open **Terminal** (press ⌘Space, type `Terminal`, press Return).
2. Paste this line and press Return:

   ```sh
   curl -fsSL https://raw.githubusercontent.com/lokielse/PassCopy/main/Scripts/install.sh | bash
   ```

The script downloads the latest release, copies `PassCopy.app` into `/Applications` and opens it. Files downloaded this way aren't marked as "from the internet", so **no warning appears**. Run the same line again any time to update; it quits the running copy first.

The script is short; you can [read it](../Scripts/install.sh) before running it.

## Option 2: download the disk image

1. **[Download PassCopy.dmg](https://github.com/lokielse/PassCopy/releases/latest/download/PassCopy.dmg)** and double-click it.
2. In the window that opens, **drag PassCopy onto the Applications folder**.
3. Eject the disk image (click ⏏ next to *PassCopy* in Finder's sidebar).
4. Open **Applications** and double-click **PassCopy**. macOS will block it the first time; continue with the steps for your macOS version below.

> Always run PassCopy from the Applications folder, not from the disk image or Downloads. Otherwise launch at login stops working after a restart.

Not sure which macOS you have? Choose  → **About This Mac**.

### macOS 15 Sequoia and later

1. Double-click PassCopy. macOS says **"PassCopy" Not Opened** — *Apple could not verify "PassCopy" is free of malware…*
   Click **Done**. (Don't click *Move to Trash*.)
2. Open  → **System Settings** → **Privacy & Security**.
3. Scroll down to the **Security** section. You'll see *"PassCopy" was blocked to protect your Mac.* Click **Open Anyway**.
4. Confirm with Touch ID or your Mac login password.
5. macOS asks once more; click **Open Anyway**.

PassCopy opens and its key icon appears in the menu bar. macOS remembers your choice, so you won't see this again for this version.

The **Open Anyway** button only appears for about an hour after you tried to open the app. If you don't see it, double-click PassCopy again, then go back to Privacy & Security.

### macOS 14 Sonoma

1. In **Applications**, **Control-click** (or right-click) PassCopy and choose **Open**.
2. In the dialog, click **Open**.

If you double-clicked first and only got a *Move to Trash* / *Cancel* dialog, click **Cancel** and use Control-click → **Open** as above, or use **Open Anyway** in **System Settings → Privacy & Security**.

## Option 3: remove the warning with one Terminal command

If you've already dragged PassCopy into Applications, this removes the "downloaded from the internet" mark so macOS opens it without asking:

```sh
xattr -dr com.apple.quarantine /Applications/PassCopy.app
```

Then open PassCopy normally.

## Troubleshooting

**"PassCopy is damaged and can't be opened. You should move it to the Trash."**
The download is fine; this is how some macOS versions describe an unsigned app. Run the command from [Option 3](#option-3-remove-the-warning-with-one-terminal-command), or reinstall with [Option 1](#option-1-one-line-install-in-terminal-easiest).

**"PassCopy can't be opened because it was built for a different architecture" / it doesn't start on an Intel Mac.**
PassCopy runs on Apple Silicon (M1 or later) only.

**After an update, Touch ID asks for my keychain password.**
You may see *"PassCopy wants to use your confidential information stored in 'PassCopy' in your keychain."* Enter your **Mac login password** (not your PassCopy master password) and click **Always Allow**. Each unsigned build looks like a new app to the keychain, so this happens once per update.

**⌘⇧P doesn't open PassCopy.**
Check that the key icon is in the menu bar (if not, open PassCopy from Applications). If it's there, another app may have claimed ⌘⇧P first: quit the other app (or change its shortcut), then quit and reopen PassCopy. You can always open Quick Access from the menu bar icon.

**PassCopy doesn't start after I restart my Mac.**
Make sure it runs from `/Applications` and that **Launch PassCopy at login** is on in PassCopy's Settings. You can also check  → System Settings → General → **Login Items**.

## Uninstall

1. Quit PassCopy (menu bar icon → **Quit PassCopy**).
2. Drag `/Applications/PassCopy.app` to the Trash.
3. To delete your passwords too, remove `~/Library/Application Support/PassCopy/` and, in **Keychain Access**, the `PassCopy` item. **Export your vault first** if you might need it again.
