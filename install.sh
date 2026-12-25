#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if [ -d "$PWD/WinterDesk.app" ]; then
  SRC="$PWD/WinterDesk.app"
else
  bash ./build.sh --no-launch
  SRC="$PWD/build/WinterDesk.app"
fi
INSTALL_DIR=/Applications
if [ -e "$HOME/Applications/WinterDesk.app" ]; then
  if [ -e "$INSTALL_DIR/WinterDesk.app" ]; then echo "Two existing installations found; run uninstall.sh before reinstalling." >&2; exit 1; fi
  INSTALL_DIR="$HOME/Applications"
elif [ ! -w "$INSTALL_DIR" ]; then
  if [ -e "$INSTALL_DIR/WinterDesk.app" ]; then echo "Existing system-wide installation is not writable." >&2; exit 1; fi
  INSTALL_DIR="$HOME/Applications"; mkdir -p "$INSTALL_DIR"
fi
DEST="$INSTALL_DIR/WinterDesk.app"
[ -d "$SRC" ] || { echo "Run ./build.sh --no-launch first." >&2; exit 1; }
codesign --verify --strict "$SRC"
SRC_ID=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" "$SRC/Contents/Info.plist")
[ "$SRC_ID" = "com.local.WinterDesk" ] || { echo "Unexpected source bundle identifier." >&2; exit 1; }
if [ -L "$DEST" ]; then echo "Refusing symbolic link at $DEST." >&2; exit 1; fi
if [ -e "$DEST" ]; then
  ID=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$DEST/Contents/Info.plist")
  [ "$ID" = "com.local.WinterDesk" ] || { echo "Destination belongs to another application." >&2; exit 1; }
fi
pkill -TERM -f '/WinterDesk.app/Contents/MacOS/WinterDesk$' 2>/dev/null || true
for i in 1 2 3 4 5; do
  pgrep -f '/WinterDesk.app/Contents/MacOS/WinterDesk$' >/dev/null || break
  sleep 0.3
done
if pgrep -f '/WinterDesk.app/Contents/MacOS/WinterDesk$' >/dev/null; then
  echo "Quit Winter Desk first." >&2; exit 1
fi
STAGE=$(mktemp -d "$INSTALL_DIR/.winter-desk.XXXXXX")
# Preserve previous installation on an interrupted replacement.
trap 'if [ -d "$STAGE/previous.app" ] && [ ! -e "$DEST" ]; then mv "$STAGE/previous.app" "$DEST"; fi; rm -rf "$STAGE"' EXIT
ditto "$SRC" "$STAGE/WinterDesk.app"
codesign --verify --strict "$STAGE/WinterDesk.app"
if [ -d "$DEST" ]; then mv "$DEST" "$STAGE/previous.app"; fi
mv "$STAGE/WinterDesk.app" "$DEST"
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
if ! "$LSREGISTER" -f "$DEST"; then echo "Warning: could not refresh Launch Services." >&2; fi
open "$DEST"
echo "Installed $DEST. No Accessibility or Screen Recording permissions required."
