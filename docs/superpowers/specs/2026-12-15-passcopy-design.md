# PassCopy — Design

Date: 2026-12-15
Status: Draft for approval

## Intent

The user needs passwords constantly at work and doesn't want to pay for 1Password. Free alternatives they tried felt bad to use. What they actually use is tiny: store passwords, pop up a search box with a global hotkey, arrow to an entry, copy the password. PassCopy is that slice of 1Password and nothing else, with the same look and feel as 1Password Quick Access.

Typical use: in a corporate environment the username is almost always the same, so most entries are just a **name + password**. The flow that matters is `⌘⇧P` → type a few letters → `↑/↓` → `⌘⇧C` → paste.

## Goals

- Password CRUD (create, read, update, delete).
- Global hotkey `⌘⇧P` opens a Quick Access search panel from anywhere.
- Keyboard-only selection and copy with `⌘⇧C`.
- UI and feel close to 1Password (floating translucent panel, clean list rows), with most features stripped out.
- Encrypted vault protected by a master password; Touch ID unlocks it at most once per session.
- Export/import of the (encrypted) vault, so it can be backed up or moved to another Mac.
- Native, fast, small. macOS only.

## Non-goals (v1)

- Sync between machines (the user may manually move the exported vault file).
- Plaintext export of any kind. Plaintext CSV import (from 1Password, Chrome, etc.) is also out.
- Configurable auto-lock rules (planned for later; v1 uses a fixed rule).
- Browser extensions, autofill, TOTP, attachments, multiple vaults, sharing, password health/breach checks.
- Windows/Linux/iOS.
- Code signing, notarization, Apple Developer account.

## Anti-goals (failure even if it "works")

- Asking for Touch ID or the master password on every search or copy.
- Any plaintext password written to disk (vault, logs, caches, crash output, exports).
- Any network access. The app never talks to the internet.
- `Enter` copying something: the user explicitly wants copy to happen only on `⌘⇧C`, to avoid accidental copies.
- Feeling sluggish: the panel must appear effectively instantly on hotkey.

## Constraints

- macOS only, **Apple Silicon (arm64) only**; no Intel/universal build. Minimum macOS 14 (Sonoma) *(builder's call; allows `@Observable` and modern SwiftUI)*.
- Swift + SwiftUI, with AppKit where SwiftUI falls short (floating panel, global hotkey, pasteboard).
- **Unsigned distribution.** The app will be built and handed to other Macs without an Apple Developer ID. Consequences the design must respect:
  - The data-protection keychain and keychain items gated by biometry access control (`kSecAccessControlBiometryCurrentSet`) require a real signing identity with keychain-access-groups entitlements. They are **not available**. Use the legacy (file-based) login keychain via `SecItem*` with a generic password item, and enforce Touch ID in-app with `LocalAuthentication` (`LAContext.evaluatePolicy`) before reading it.
  - Ad-hoc signed builds (`codesign -s -`) change identity on every rebuild, so macOS may ask "PassCopy wants to use your confidential information stored in…" after an update. The user enters their Mac login password and clicks "Always Allow". Document this in the README.
  - On another Mac, Gatekeeper blocks the first launch. The README must explain: **first move the app to `/Applications`**, then System Settings → Privacy & Security → "Open Anyway", or `xattr -dr com.apple.quarantine /Applications/PassCopy.app`. (Running from Downloads triggers App Translocation, which would register a random temporary path for launch at login.)
  - Global hotkey must not need Accessibility permission → use Carbon `RegisterEventHotKey` (works for unsigned apps, no permission prompt).
- No third-party dependencies unless clearly necessary. Apple frameworks cover everything here (CryptoKit, CommonCrypto, Security, LocalAuthentication, ServiceManagement, AppKit, SwiftUI).
- Build without opening Xcode: one command builds and assembles `PassCopy.app`. The user is not a developer.
- All repository content (code, comments, docs, commit messages) in English.

## Approaches considered

| Approach | Trade-off | Decision |
|---|---|---|
| **Swift native (SwiftUI + AppKit)** | First-class access to Keychain, Touch ID, global hotkeys, floating panels, pasteboard. Tiny binary, instant launch. macOS only, which is fine. | **Chosen** by the user. |
| Rust + Rune | Pre-release framework (no releases, git-pinned patched wgpu). No hotkey/clipboard/keychain support; all system integration would need separate crates. Too risky for a small tool. | Rejected. |
| Tauri (Rust + web UI) | Easy to imitate 1Password styling with CSS, but a webview runtime: more memory, less native feel. | Rejected. |

Storage: the user was open to either macOS Keychain or an encrypted file with a master password, and required export/import. Chosen: **both combined, the 1Password model.** An encrypted vault file is unlocked by the master password; a copy of the vault key lives in the Keychain behind Touch ID for fast unlock.

## User-facing design

### App shape

- Menu bar app only (`LSUIElement`). No Dock icon.
- Launch at login, on by default (`SMAppService.mainApp`), toggle in Settings.
- Menu bar menu: **Open Quick Access (⌘⇧P)**, **Open PassCopy** (management window), **Lock**, **Settings…**, **Quit**.

### First run

1. Welcome screen in the management window with two choices: **Create a new vault** or **Import existing vault** (restore from a `.passcopy` file, e.g. when moving to a new Mac). *(Builder's call.)*
   - Create: enter a master password twice, with a minimal length check (≥ 8 chars) and a warning that it cannot be recovered.
   - Import: pick the file and enter its master password; it becomes the vault.
2. Ask "Unlock with Touch ID?" (default yes, if biometry is available).
3. An empty vault is created. The user lands on the empty list with an "Add password" call to action.

### Unlocking and locking

- **Unlock** happens once per session, **lazily**: the first time the hotkey or the management window is used while locked. Never prompt at login/launch. *(Builder's call; avoids a Touch ID prompt at every boot.)*
  - If Touch ID is enabled: prompt Touch ID → on success read the vault key from the Keychain → decrypt the vault into memory.
  - Fallback (Touch ID disabled, failed, cancelled, or unavailable): master password field.
  - When locked, the Quick Access panel shows an inline unlock state (Touch ID prompt / password field) instead of results, then flows straight into search.
- **While unlocked**: search and copy require no further authentication.
- **Lock** (v1 fixed rule, no settings): on app quit, on screen lock (`com.apple.screenIsLocked` distributed notification), on system sleep (`NSWorkspace.willSleepNotification`), and via the manual **Lock** menu item. Locking drops the decrypted vault from memory and closes open windows' sensitive content.

### Quick Access panel (the core experience)

```
┌──────────────────────────────────────────────┐
│ 🔍  git                                       │
├──────────────────────────────────────────────┤
│ ▌[G] GitLab (corp)              jdoe          │  ← selected
│  [J] Jenkins                                  │
│  [G] Grafana prod               admin         │
├──────────────────────────────────────────────┤
│ ⌘⇧C Copy password   ⌘⇧U Copy username  esc   │
└──────────────────────────────────────────────┘
```

- Hotkey `⌘⇧P` toggles a floating, borderless, translucent (vibrancy) panel centered near the top-third of the active screen, over all apps and full-screen spaces. It takes key focus without fully activating the app, like 1Password/Spotlight.
- The search field is focused immediately with an empty query. The empty query shows all items, recently copied first, then alphabetical.
- Matching: case-insensitive fuzzy/substring match on title (weighted highest), then username and URL. Results update on every keystroke.
- Row: a letter avatar (first letter of the title, colored from a hash of the title), the title, and the username in secondary text if present.
- Keys:
  - `↑` / `↓`: move selection (wraps off; stays at the ends).
  - `⌘⇧C`: copy the selected item's password, show a brief "Copied" confirmation, close the panel.
  - `⌘⇧U`: copy the username (no-op if empty), close the panel.
  - `Enter`: **does nothing.**
  - `Esc`: close. Clicking outside the panel also closes it.
- Mouse: hover highlights, click selects; double-click does nothing (consistent with "copy only on ⌘⇧C").
- Known conflict: `⌘⇧P` is VS Code's Command Palette and Firefox's private window. A global hotkey takes precedence. The hotkey is defined in one place so it can become configurable later (not in v1 UI).

### Clipboard behavior

- Copy writes the value with `NSPasteboard.ContentsOptions.currentHostOnly`, so it is **not** sent to other devices via Universal Clipboard, and also writes the `org.nspasteboard.ConcealedType` and `org.nspasteboard.TransientType` markers so clipboard history managers skip it.
- After 30 seconds the clipboard is cleared, but only if it still contains what PassCopy put there (compare `NSPasteboard.changeCount`).

### Management window ("Open PassCopy")

```
┌─────────────────┬──────────────────────────────────┐
│ 🔍 Search       │  GitLab (corp)                   │
│                 │                                  │
│ GitLab (corp) ◀ │  username  jdoe          [copy]  │
│ Grafana prod    │  password  ••••••••  [👁] [copy] │
│ Jenkins         │  website   gitlab.corp.com       │
│                 │  notes     …                     │
│                 │                                  │
│ [+]             │              [Edit]  [Delete]    │
└─────────────────┴──────────────────────────────────┘
```

- Two-pane layout: a searchable list on the left and details on the right. Styled to resemble 1Password's item view.
- **Item fields:** `title` (required), `password` (required), `username` (optional), `website` (optional), `notes` (optional, multi-line). Plus internal `id` (UUID), `createdAt`, `updatedAt`, `lastUsedAt`.
- The add/edit form is optimized for the common case: Title and Password come first and the optional fields sit below. Saving needs only title and password.
- The password field has a show/hide toggle and a **Generate** button. The generator produces 20 characters by default, using letters, digits and symbols, with length and a symbols toggle adjustable inline.
- Delete asks for confirmation.
- Duplicate titles are allowed.
- Copy buttons follow the same clipboard rules as Quick Access.

### Settings (minimal)

- Launch at login (toggle).
- Unlock with Touch ID (toggle; enabling requires entering the master password).
- Change master password (current + new twice).
- Export vault… / Import vault… (see below).

### Export / import

- **Export** saves a copy of the encrypted vault file (`.passcopy`) wherever the user chooses. It is encrypted with the current master password. No plaintext is ever exported.
- **Import** has the user choose a `.passcopy` file and enter *that file's* master password. If it decrypts, show "This will replace your current N items with M items from the file" and ask for confirmation. Then replace the current vault. The imported vault's master password becomes the current master password, and if Touch ID is enabled the Keychain copy of the key is refreshed. *(Builder's call on semantics: replace, not merge. It's the simple, predictable behavior for backup/restore and moving machines.)*

## UI/UX quality bar (explicit user requirement)

The user's words: the UI/UX must be **refined and closely imitate 1Password**. This is a primary requirement, not polish to do later. Match the *feel and layout conventions* of 1Password 8 for Mac; do not copy its logo, icons, or other proprietary assets.

- **Quick Access panel:** borderless rounded panel (~12pt corner radius) with a system vibrancy material (`.hudWindow`/`.popover`-like) and a soft shadow, ~640pt wide. Large search field (~20pt font) with a leading magnifier and no visible text-field chrome. A hairline separator, then results. The selected row is a rounded, accent-tinted highlight inset from the edges, not a full-width system selection bar. A compact footer shows keyboard hints as small keycap-styled labels.
- **Motion:** the panel appears with a quick fade + slight scale (≈120–150 ms) and dismisses faster. Selection changes are instant and never animate lag behind the keyboard. A "Copied" confirmation shows briefly (checkmark + text) before the panel closes.
- **Typography and spacing:** SF Pro system font. Consistent 8pt spacing grid. Titles in primary weight, usernames in secondary color. No truncation glitches; long titles truncate in the middle or tail cleanly.
- **Item avatars:** rounded-square letter tiles with a deterministic pleasant color per title, to give the list the visual rhythm of 1Password's item icons.
- **Management window:** unified/transparent titlebar, a sidebar-style list with a search field on top, and a detail pane laid out as a card of labeled fields (label small and secondary above or left of value). Hover reveals per-field copy affordances. The password is shown in a monospaced font when revealed, with character coloring for digits/symbols like 1Password.
- **Empty and locked states** are designed, not blank: a friendly empty-vault illustration/text with an "Add password" button; a lock screen with an app glyph, a Touch ID button, and a password field.
- **Dark and light mode** both look right; follow the system appearance.
- **Keyboard-first everywhere:** every primary action has a shortcut. Focus never lands somewhere surprising. `⌘N` new item, `⌘E` edit, `⌘F` focus search in the management window.
- The plan must include a visual review step: screenshots of each screen in light and dark mode, compared against the bar above.

## Data and security design

- **Vault location:** `~/Library/Application Support/PassCopy/vault.passcopy`.
- **Vault file format** (versioned JSON envelope, all binary fields base64):
  - `version`
  - `kdf`: `{ algorithm: "PBKDF2-HMAC-SHA256", iterations: 600000, salt }`
  - `wrappedKey`: the random 256-bit **vault key**, sealed with AES-256-GCM under the key derived from the master password.
  - `payload`: the item list (JSON), sealed with AES-256-GCM under the vault key.
- PBKDF2 via CommonCrypto `CCKeyDerivationPBKDF`; AES-GCM via CryptoKit.
- Changing the master password re-wraps the vault key only (new salt); the payload does not need re-encryption.
- **Touch ID path:** the raw vault key is stored as a generic-password item in the login keychain (service `PassCopy`, account `vault-key`). The app reads it only after `LAContext.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics)` succeeds. Disabling Touch ID deletes the item. *(Limitation, accepted because the app is unsigned: Touch ID is enforced by the app, not by the Keychain itself.)*
- **Writes are atomic:** write to a temp file in the same directory, then replace. Every CRUD operation re-encrypts and saves immediately.
- **Memory:** the decrypted items live in memory only while unlocked; locking discards them. This is best effort, since Swift strings can't be reliably zeroed.
- No logging of item contents.

## Build and distribution

- Swift Package Manager project (no `.xcodeproj`) plus a `Makefile` (or script) that builds release, assembles `PassCopy.app` with `Info.plist` (`LSUIElement=YES`) and an icon, ad-hoc signs it, and optionally copies it to `/Applications`. *(Builder's call; keeps the repo plain-text and buildable from the terminal.)*
- Command Line Tools are the active developer directory, and Xcode.app is installed too. The build should work with either.
- `make dist` produces `PassCopy.dmg`: a drag-to-install disk image holding `PassCopy.app` and a link to `/Applications`, built with `hdiutil` (no third-party tools). Releases attach it automatically (see README).
- README: build steps, install steps, the Gatekeeper workaround, and the keychain "Always Allow" note.

## Testing expectations

- Unit tests (Swift Testing) for the parts that can break silently: vault crypto round-trip, wrong password rejection, master-password change, export/import round-trip, file-format versioning, search ranking, and clipboard auto-clear logic (with an injectable pasteboard/clock).
- UI behaviors (panel, hotkey, Touch ID) are verified manually against a checklist in the plan.

## Left to the builder

- Internal module/file structure, state management, and how SwiftUI and AppKit are bridged.
- Exact fuzzy-matching algorithm, as long as title matches rank first.
- Visual details (spacing, colors, avatar palette, app icon). Aim for "looks like 1Password Quick Access" without copying its assets.
- Exact first-run copy text.
