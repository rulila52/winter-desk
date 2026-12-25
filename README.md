# Winter Desk

A tiny native macOS winter playground that decorates the **real desktop**, not the windows of other apps. Built with Swift, AppKit, SwiftUI and SpriteKit. No network, screen capture, Accessibility, global input capture, or modification of Finder files or wallpapers.

## Install / update

Requires macOS 13+.

### Prebuilt release (no developer tools)

Download the ZIP for your Mac from [GitHub Releases](https://github.com/rulila52/winter-desk/releases): arm64 for Apple Silicon, x86_64 for Intel. Extract it and run:

```bash
bash install.sh
```

The archive contains WinterDesk.app, install.sh and uninstall.sh. The installer verifies the signature, replaces only the previous Winter Desk bundle in Applications (or ~/Applications), launches the app and preserves decorations. Run bash uninstall.sh to quit and remove the app; preferences remain. Disable Open at login before removing the app. No Accessibility or Screen Recording required. Bundles are ad-hoc signed, not notarized; macOS Gatekeeper may require explicit Open Anyway for this app.

### Source checkout

Requires Xcode Command Line Tools. Use bash install.sh to compile, install and start; bash build.sh compiles without launching; bash build.sh --launch runs the development build without installing; bash update.sh fast-forwards and installs (refuses tracked local changes). Releases use macOS SDK 26 or newer, preserving minimum macOS 13: check xcrun --sdk macosx --show-sdk-version and xcrun vtool -show-build build/WinterDesk.app/Contents/MacOS/WinterDesk. Run bash release.sh after building to create a local ZIP. GitHub Actions → Build macOS release → Run workflow builds both architectures; publish=false verifies packages without publishing; publish=true creates a new immutable tagged release after both pass.

## Play

- Click the snowflake in the menu bar, or open Winter Desk again from Applications to recover the control panel.
- **Atmosphere:** click-through desktop, snowfall, steady/twinkling/off lights, optional winter backdrop and a wandering reindeer. Above windows and the occasional Christmas greeting are off by default; their windows never accept clicks or focus. Preview the greeting immediately or let it appear for 3.5 seconds at random 4–9 minute intervals.
- **Decorate:** choose a tool, color, and display; click Start on desktop to hide the panel and transfer focus to the selected display. Ornaments and strokes stay within the actual branches; a star snaps to the top. Surprise me creates another festive composition, Undo restores the previous decorations. Move, resize, undress and reset the tree; toggle presents.
- **Play:** choose snowballs, snowman or gifts and Start on desktop. Snow marks melt; click three times near the same location to build a snowman; click presents to release stars.
- **Finish / Esc:** restore normal clicks immediately. Reopen the panel from the menu bar to change tools or stop. Switching to another app, closing the panel, changing displays, or disabling decorations also exits interaction. No interaction mode is persisted.
- Toggle the main switch to hide everything, or Quit. Original wallpaper and real files remain unchanged.
## State and limits

Show on chooses Main display or All displays. Fresh installs default to Main; prior saves retain All. Display UUIDs preserve independent compositions and the preferred display across reconnects; missing displays fall back to primary, mirroring uses one logical scene. No interaction resumes automatically. Per-display decorations use normalized coordinates and local UserDefaults JSON. The app always starts in Atmosphere mode. Only its explicit interactive modes receive clicks within its own desktop windows; ordinary application windows remain above them. Snow and animation are bounded and set to 30 FPS; reduce motion disables falling flakes and twinkle. The optional backdrop is a separate lower-level window, not a wallpaper replacement.

This is an initial implementation, with a vector winter style rather than the photoreal concept. Exact desktop layering, Spaces, Stage Manager and multi-display behavior must be checked on macOS. No live macOS run has been performed from Windows.

## Tests

`bash test.sh`: test model roundtrip, ornament bounds/removal, snowman stages, independent displays and corrupt data. See TESTING.md for native acceptance.
