#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
APP=build/WinterDesk.app
STAGE=$(mktemp -d "$PWD/build-stage.XXXXXX")
trap 'rm -rf "$STAGE"' EXIT
BUNDLE="$STAGE/WinterDesk.app"
mkdir -p "$BUNDLE/Contents/MacOS" "$BUNDLE/Contents/Resources" build
cp Info.plist "$BUNDLE/Contents/Info.plist"
cp AppIcon.icns "$BUNDLE/Contents/Resources/AppIcon.icns"
plutil -lint "$BUNDLE/Contents/Info.plist"
export CLANG_MODULE_CACHE_PATH="$PWD/build/.modulecache"
bash ./test.sh
ARCH=$(uname -m)
SDK=$(xcrun --sdk macosx --show-sdk-path)
echo "Building with SDK $(xcrun --sdk macosx --show-sdk-version), deployment target macOS 13"
xcrun --sdk macosx swiftc -sdk "$SDK" -swift-version 5 -parse-as-library -target "$ARCH-apple-macosx13.0" \
  WinterDeskModel.swift WinterArtwork.swift WinterScene.swift GreetingView.swift CompactStatusIcon.swift WinterDesk.swift -o "$BUNDLE/Contents/MacOS/WinterDesk"
codesign --force --sign - "$BUNDLE"
codesign --verify --strict "$BUNDLE"
# Building is separate from installation; never stop the installed app here.
if pgrep -f '/build/WinterDesk\.app/Contents/MacOS/WinterDesk$' >/dev/null; then
  echo "Quit the development build before replacing it." >&2; exit 1
fi
rm -rf "$APP"
mv "$BUNDLE" "$APP"
echo "Built $APP"
if [ "${1:-}" = "--launch" ]; then open "$APP"; fi
