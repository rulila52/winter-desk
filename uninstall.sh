#!/bin/bash
set -euo pipefail

BUNDLE_ID="com.local.WinterDesk"
PATTERN='/WinterDesk\.app/Contents/MacOS/WinterDesk$'
destinations=()
for dest in /Applications/WinterDesk.app "$HOME/Applications/WinterDesk.app"; do
  if [ -L "$dest" ]; then echo "Refusing symbolic link: $dest" >&2; exit 1; fi
  if [ ! -e "$dest" ]; then continue; fi
  [ -d "$dest" ] || { echo "Unexpected item: $dest" >&2; exit 1; }
  id=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$dest/Contents/Info.plist")
  [ "$id" = "$BUNDLE_ID" ] || { echo "Destination belongs to another application: $dest" >&2; exit 1; }
  [ -w "$(dirname "$dest")" ] || { echo "Cannot remove $dest without ownership." >&2; exit 1; }
  destinations+=("$dest")
done
if [ "${#destinations[@]}" -eq 0 ]; then echo "Winter Desk is not installed."; exit 0; fi
# Stop only our own application copies and wait; never force-kill.
pkill -TERM -f "$PATTERN" 2>/dev/null || true
for i in 1 2 3 4 5; do
  pgrep -f "$PATTERN" >/dev/null || break
  sleep 0.3
done
if pgrep -f "$PATTERN" >/dev/null; then echo "Quit Winter Desk before uninstalling. Nothing removed." >&2; exit 1; fi
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
for dest in "${destinations[@]}"; do
  if ! "$LSREGISTER" -u "$dest"; then echo "Warning: could not unregister $dest." >&2; fi
  rm -rf -- "$dest"
  [ ! -e "$dest" ] || { echo "Could not remove $dest." >&2; exit 1; }
done
echo "Uninstalled Winter Desk. Decorations and preferences retained. Disable its Login Item in System Settings if present."
