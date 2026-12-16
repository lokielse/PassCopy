# PassCopy

A tiny, native macOS password manager for one job: **find a password fast and copy it.**

- Press **⌘⇧P** anywhere → type a few letters → **↑/↓** → **⌘⇧C** → paste.
- Encrypted vault protected by a master password; **Touch ID** unlocks it once per session.
- Lives in the menu bar. No sync, no browser extension, no network access.

## Requirements

- Apple Silicon Mac (M1 or later), macOS 14 Sonoma or later
- Xcode installed (to build). SwiftUI's macros need Xcode's toolchain; the `Makefile` picks it up automatically from `/Applications/Xcode.app`.

## Build and run

```sh
make test     # run the unit tests
make run      # build, install to /Applications, and launch
make dist     # build/PassCopy.dmg for installing on another Mac
```

## Install on another Mac

PassCopy is not signed with an Apple Developer ID, so macOS blocks it the first time.

1. Download `PassCopy.dmg` from the [latest release](https://github.com/lokielse/PassCopy/releases/latest) (or use your own `build/PassCopy.dmg`) and open it.
2. **Drag `PassCopy.app` onto the `Applications` folder** in the window, then eject the disk image. Don't run it from the disk image or from Downloads: launch-at-login breaks after a restart.
3. Open it. When macOS says it can't verify the developer, go to **System Settings → Privacy & Security** and click **Open Anyway**.
   Or, in Terminal: `xattr -dr com.apple.quarantine /Applications/PassCopy.app`

**After updating the app**, the first Touch ID unlock may ask: *"PassCopy wants to use your confidential information stored in 'PassCopy' in your keychain."* Enter your **Mac login password** and click **Always Allow**. This happens because each unsigned build looks like a new app to the keychain.

## Shortcuts

| Where | Keys | Action |
|---|---|---|
| Anywhere | ⌘⇧P | Open / close Quick Access |
| Quick Access | ↑ / ↓ | Move selection |
| Quick Access | ⌘⇧C | Copy password and close |
| Quick Access | ⌘⇧U | Copy username and close |
| Quick Access | Esc | Close (Return does nothing on purpose) |
| Main window | ⌘N / ⌘E / ⌘F | New item / Edit item / Search |

Note: ⌘⇧P is also VS Code's Command Palette and Firefox's private window. While PassCopy runs, its global shortcut takes precedence.

## Clipboard

Copied values are cleared after **30 seconds**, unless you've copied something else in the meantime. They stay on this Mac: they're not sent through Universal Clipboard and are marked so clipboard-history apps skip them.

## Locking

PassCopy locks when you quit it, lock the screen, or the Mac goes to sleep. You can also choose **Lock** from the menu bar. Unlocking asks for Touch ID (or the master password) the next time you open Quick Access or the main window. It never prompts at login.

## Backup and moving to a new Mac

**Settings → Export Vault…** saves an encrypted `.passcopy` file, protected by your master password. On a new Mac, choose **Import existing vault** on the welcome screen, or use **Settings → Import Vault…**. Importing **replaces** all current items, and the imported vault's master password becomes your master password.

There is no plaintext export.

## Security model

- Vault file: `~/Library/Application Support/PassCopy/vault.passcopy` (mode 0600).
- A random 256-bit vault key encrypts the item list with AES-256-GCM. The vault key is itself sealed with a key derived from your master password (PBKDF2-HMAC-SHA256, 600,000 iterations, random salt).
- Touch ID: the vault key is stored in your login keychain (service `PassCopy`). Because the app is unsigned, the keychain cannot require Touch ID by itself, so **PassCopy checks Touch ID before reading the key**. Turning off Touch ID in Settings deletes the key from the keychain.
- Decrypted items exist only in memory while unlocked.
- The master password cannot be recovered. If you forget it, the vault is lost.

## Development

```sh
make test
swift build && "$(swift build --show-bin-path)/PassCopy" --snapshot /tmp/passcopy-snapshots
```

`--snapshot` renders every screen offscreen, in light and dark mode, to PNG files. It uses a throwaway vault and does not touch the keychain. `PASSCOPY_VAULT_PATH=/tmp/dev.passcopy` points a dev run at a separate vault.

Regenerate the app icon with `make icon`.

## Releases

CI (`.github/workflows/ci.yml`) runs `make test` and `make dist` on every pull request (or by hand from the Actions tab), on an Apple Silicon runner, and keeps the disk image as a build artifact.

Releases are automated with [release-please](https://github.com/googleapis/release-please), driven by [Conventional Commits](https://www.conventionalcommits.org/) on `main`:

- `fix: …` bumps the patch version, `feat: …` bumps the minor version, `feat!: …` (or a `BREAKING CHANGE:` footer) bumps the major version. Other types (`docs:`, `ci:`, `chore:`, `refactor:`, `test:`) don't trigger a release.
- With squash merges, the **pull request title** is the commit message, so write it in that form.
- release-please keeps a "chore(main): release x.y.z" pull request open with the next version, `CHANGELOG.md` and the version in `Resources/Info.plist`. Merging it tags the release, and the `Release` workflow builds `PassCopy.dmg` and attaches it to the GitHub release.
