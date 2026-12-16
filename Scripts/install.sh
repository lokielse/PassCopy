#!/bin/bash
# Install or update PassCopy from the latest GitHub release.
#
#   curl -fsSL https://raw.githubusercontent.com/lokielse/PassCopy/main/Scripts/install.sh | bash
#
# Files downloaded with curl aren't quarantined, so macOS doesn't show the
# "unidentified developer" warning for the unsigned app.
#
# Environment overrides (for testing):
#   PASSCOPY_DMG_URL      where to get the disk image (default: latest release)
#   PASSCOPY_INSTALL_DIR  where to install (default: /Applications)
#   PASSCOPY_NO_OPEN=1    don't launch the app afterwards
set -euo pipefail

DMG_URL="${PASSCOPY_DMG_URL:-https://github.com/lokielse/PassCopy/releases/latest/download/PassCopy.dmg}"
INSTALL_DIR="${PASSCOPY_INSTALL_DIR:-/Applications}"
APP="$INSTALL_DIR/PassCopy.app"

fail() { echo "Error: $*" >&2; exit 1; }

[ "$(uname -s)" = Darwin ] || fail "PassCopy runs on macOS only."
[ "$(uname -m)" = arm64 ] || fail "PassCopy needs an Apple Silicon Mac (M1 or later)."
major="$(sw_vers -productVersion | cut -d. -f1)"
[ "$major" -ge 14 ] || fail "PassCopy needs macOS 14 Sonoma or later (this Mac has $(sw_vers -productVersion))."

tmp="$(mktemp -d)"
mnt="$tmp/mnt"
cleanup() {
  status=$?
  hdiutil detach -quiet "$mnt" 2>/dev/null || true
  rm -rf "$tmp"
  exit "$status"
}
trap cleanup EXIT

echo "Downloading PassCopy..."
curl -fL --progress-bar "$DMG_URL" -o "$tmp/PassCopy.dmg"

mkdir -p "$mnt"
hdiutil attach -quiet -nobrowse -readonly -mountpoint "$mnt" "$tmp/PassCopy.dmg"
[ -d "$mnt/PassCopy.app" ] || fail "the disk image doesn't contain PassCopy.app."

if [ -z "${PASSCOPY_INSTALL_DIR:-}" ] && pgrep -xq PassCopy; then
  echo "Quitting the running PassCopy..."
  osascript -e 'quit app "PassCopy"' >/dev/null 2>&1 || true
  sleep 1
fi

# Admin users can write to /Applications; otherwise ask for a password.
sudo=""
if [ ! -w "$INSTALL_DIR" ] || { [ -e "$APP" ] && [ ! -w "$APP" ]; }; then
  echo "Administrator password needed to install into ${INSTALL_DIR}."
  sudo="sudo"
fi

echo "Installing to $APP..."
$sudo rm -rf "$APP"
$sudo ditto "$mnt/PassCopy.app" "$APP"
$sudo xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true

version="$(defaults read "$APP/Contents/Info" CFBundleShortVersionString 2>/dev/null || echo "?")"
echo "PassCopy $version installed."

if [ "${PASSCOPY_NO_OPEN:-}" != 1 ]; then
  open "$APP"
  echo "PassCopy is running in the menu bar. Press Cmd+Shift+P to open Quick Access."
fi
