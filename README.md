<div align="center">

<img src="docs/images/icon.png" width="128" height="128" alt="PassCopy app icon">

# PassCopy

**Find a password. Copy it. Done.**

A free, lightweight **macOS password manager** that lives in your menu bar.
Press **⌘⇧P** anywhere, type a few letters, press **⌘⇧C** — the password is on your clipboard.
A fast, offline alternative to 1Password's Quick Access, unlocked with **Touch ID**.

[![Download for macOS](https://img.shields.io/github/v/release/lokielse/PassCopy?label=Download&logo=apple&color=0a84ff)](https://github.com/lokielse/PassCopy/releases/latest/download/PassCopy.dmg)
![macOS 14+](https://img.shields.io/badge/macOS-14%2B-black?logo=apple)
![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-M1%20or%20later-black)
![Swift](https://img.shields.io/badge/Swift-6-orange?logo=swift&logoColor=white)
[![CI](https://github.com/lokielse/PassCopy/actions/workflows/ci.yml/badge.svg)](https://github.com/lokielse/PassCopy/actions/workflows/ci.yml)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/quick-access-dark.jpg">
  <img src="docs/images/quick-access-light.jpg" width="760" alt="PassCopy Quick Access: a Spotlight-style search panel listing saved passwords, with ⌘⇧C to copy the selected password">
</picture>

</div>

## Why PassCopy?

If your job means typing the same handful of passwords all day — the VPN, GitLab, the staging database, the admin console — you don't need a full password suite. You need to **get the right password onto the clipboard in two seconds without touching the mouse**.

1Password's Quick Access does exactly that, but it comes with a subscription, an account and a lot of features you may never use. The free alternatives we tried felt slow or clumsy. So PassCopy does that one job and does it well:

- **Keyboard first.** ⌘⇧P → type → ↑/↓ → ⌘⇧C. No window to find, no mouse.
- **Native and instant.** A small Swift/SwiftUI app (under 1 MB download). It opens as fast as Spotlight.
- **Private by design.** Your passwords never leave your Mac: no account, no cloud, no telemetry, **no network access at all**.
- **Free.** No subscription, no trial, no in-app purchases.

## Features

- 🔍 **Quick Access search** with a global shortcut (⌘⇧P), fuzzy matching and recent-first ordering
- 📋 **One-key copy**: ⌘⇧C copies the password, ⌘⇧U the username; the panel closes so you can paste right away
- ⏱️ **Clipboard auto-clear** after 30 seconds, kept off Universal Clipboard and hidden from clipboard-history apps
- 👆 **Touch ID unlock** once per session — never on every search or copy
- 🔐 **Encrypted local vault**: AES-256-GCM, key derived from your master password (PBKDF2-SHA256, 600,000 iterations)
- 🔒 **Auto-lock** when you lock the screen, the Mac sleeps, or you quit
- 🗂️ **Simple items**: a title and a password are all you need; username, website and notes are optional
- 🎲 **Password generator** with length and character options
- 💾 **Encrypted export and import** for backups and moving to a new Mac
- 🌗 **Light and dark mode**, menu bar only (no Dock icon), launches at login

## Is PassCopy right for you?

| ✅ Good fit if you… | ❌ Look elsewhere if you need… |
|---|---|
| Copy work passwords many times a day | Browser autofill or a browser extension |
| Use one Mac and want everything local | Sync across devices, iPhone or Windows apps |
| Like keyboard shortcuts and Spotlight-style search | Shared vaults for a team or family |
| Want something free and minimal | Passkeys, 2FA codes, credit cards or documents |

## Screenshots

<table>
  <tr>
    <td width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/search-dark.jpg"><img src="docs/images/search-light.jpg" alt="Searching passwords by typing a few letters"></picture></td>
    <td width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/lock-dark.jpg"><img src="docs/images/lock-light.jpg" alt="Locked vault, unlock with Touch ID or master password"></picture></td>
  </tr>
  <tr>
    <td align="center">Type a few letters to filter</td>
    <td align="center">Unlock once with Touch ID</td>
  </tr>
</table>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/vault-dark.jpg">
  <img src="docs/images/vault-light.jpg" width="760" alt="Main window to add, edit and delete passwords">
</picture>

## Install

Requires an **Apple Silicon Mac** (M1 or later) with **macOS 14 Sonoma or later**.

**Easiest — one line in Terminal** (no security warning, also used to update):

```sh
curl -fsSL https://raw.githubusercontent.com/lokielse/PassCopy/main/Scripts/install.sh | bash
```

**Or download the disk image:**

1. **[Download PassCopy.dmg](https://github.com/lokielse/PassCopy/releases/latest/download/PassCopy.dmg)**, open it and **drag PassCopy onto the Applications folder**.
2. Open PassCopy from Applications. Because the app isn't signed with a paid Apple Developer ID, macOS blocks it the first time:
   - **macOS 15 or later:** click **Done**, then go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**.
   - **macOS 14:** Control-click PassCopy in Applications, choose **Open**, then click **Open**.
   - **Or in Terminal:** `xattr -dr com.apple.quarantine /Applications/PassCopy.app`

📖 **[Step-by-step install guide and troubleshooting](docs/install.md)** — including the "damaged and can't be opened" message and the keychain prompt after updates.

## How to use

1. **Create your vault.** On first launch, choose a master password (at least 8 characters) and turn on Touch ID. Write the master password down somewhere safe — it can't be recovered.
2. **Add passwords.** Click the key icon in the menu bar → **Open PassCopy**, then **+** (or ⌘N). Only a title and a password are required.
3. **Use them anywhere.** In any app, press **⌘⇧P**, type part of the name, pick it with **↑/↓**, and press **⌘⇧C**. Paste with ⌘V. The clipboard is cleared 30 seconds later.

### Keyboard shortcuts

| Where | Keys | Action |
|---|---|---|
| Anywhere | ⌘⇧P | Open / close Quick Access |
| Quick Access | ↑ / ↓ | Move selection |
| Quick Access | ⌘⇧C | Copy password and close |
| Quick Access | ⌘⇧U | Copy username and close |
| Quick Access | Esc | Close (Return does nothing on purpose) |
| Main window | ⌘N / ⌘E / ⌘F | New item / Edit item / Search |

⌘⇧P is also VS Code's Command Palette and Firefox's private window shortcut. While PassCopy runs, its global shortcut takes precedence.

## FAQ

**Is PassCopy really free?**
Yes. There is no paid tier, account or subscription.

**Is it a 1Password replacement?**
For the "search and copy a password" workflow, yes — that's what it was built for. It deliberately leaves out browser autofill, sync, sharing and mobile apps. If you rely on those, keep 1Password.

**Where are my passwords stored? Does anything go to the cloud?**
In one encrypted file on your Mac: `~/Library/Application Support/PassCopy/vault.passcopy`. PassCopy makes no network connections.

**How do I back up or move to a new Mac?**
**Settings → Export Vault…** saves an encrypted `.passcopy` file protected by your master password. On the new Mac, choose **Import existing vault** on the welcome screen (or **Settings → Import Vault…**). Importing replaces all current items. There is no plaintext export.

**When does it lock?**
When you quit it, lock the screen, or the Mac goes to sleep — or any time via **Lock** in the menu bar. It asks for Touch ID (or the master password) the next time you open it, never at login.

**I forgot my master password.**
It can't be recovered or reset; that's what keeps the vault safe. You'll need to start a new vault.

**Why is the app unsigned?**
Signing and notarizing require a paid Apple Developer membership. The DMG is built by GitHub Actions straight from this repository's source; you can also build it yourself (see below).

## Security

- A random 256-bit vault key encrypts your items with **AES-256-GCM**. The vault key is sealed with a key derived from your master password (**PBKDF2-HMAC-SHA256, 600,000 iterations**, random salt).
- The vault file is readable only by your user (mode 0600). Decrypted items exist only in memory while unlocked.
- **Touch ID**: the vault key is kept in your login keychain (service `PassCopy`). Because the app is unsigned, the keychain can't enforce Touch ID by itself, so PassCopy checks Touch ID before reading the key. Turning Touch ID off in Settings deletes the key from the keychain.
- Copied passwords stay on this Mac (no Universal Clipboard), are marked as concealed so clipboard managers skip them, and are cleared after 30 seconds unless you've copied something else.

## Build from source

You need Xcode installed (SwiftUI's macros need its toolchain; the `Makefile` finds `/Applications/Xcode.app` automatically).

```sh
make test         # run the unit tests
make run          # build, install to /Applications and launch
make dist         # build/PassCopy.dmg
make screenshots  # regenerate the README images in docs/images
```

`PassCopy --snapshot <dir>` renders every screen offscreen, in light and dark mode, using a throwaway vault (no keychain). `PASSCOPY_VAULT_PATH=/tmp/dev.passcopy` points a dev run at a separate vault. Regenerate the app icon with `make icon`.

### CI and releases

CI (`.github/workflows/ci.yml`) runs `make test` and `make dist` on every pull request, on an Apple Silicon runner, and keeps the disk image as a build artifact.

Releases are automated with [release-please](https://github.com/googleapis/release-please), driven by [Conventional Commits](https://www.conventionalcommits.org/) on `main`:

- `fix: …` bumps the patch version, `feat: …` the minor version, `feat!: …` (or a `BREAKING CHANGE:` footer) the major version. `docs:`, `ci:`, `chore:`, `refactor:` and `test:` don't trigger a release.
- With squash merges, the **pull request title** becomes the commit message, so write it in that form.
- release-please keeps a "chore(main): release x.y.z" pull request open with the next version, `CHANGELOG.md` and the version in `Resources/Info.plist`. Merging it tags the release, and the `Release` workflow attaches `PassCopy.dmg` to it.

---

<sub>1Password is a trademark of AgileBits Inc. PassCopy is an independent project and is not affiliated with or endorsed by AgileBits.</sub>
