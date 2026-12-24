# Winter Desk

A tiny native macOS winter playground that decorates the **real desktop**, not the windows of other apps. Built with Swift, AppKit, SwiftUI and SpriteKit. No network, screen capture, Accessibility, global input capture, or modification of Finder files or wallpapers.

## Install / update

Requires macOS 13+ and Xcode Command Line Tools (`xcode-select --install` if needed). From the project folder:

```bash
bash install.sh
```

This builds the current source, verifies its ad-hoc signature, replaces only the previous Winter Desk bundle in Applications (or ~/Applications on a non-admin account) and starts it. To try it without installing: `bash build.sh`. To update a Git checkout: `bash update.sh` (fast-forward only, refuses tracked local changes). For a source ZIP, extract the new source into a separate folder and run `bash install.sh` again; saved decorations are unaffected. For local ZIP packaging: `bash release.sh` after building.

## Play

- Click the snowflake in the menu bar, or open Winter Desk again from Applications to recover the control panel.
- **Atmosphere:** normal desktop operation; clicks pass through the decoration layer. Snow intensity, glowing lights, optional winter landscape, screen-independent compositions, reduce motion.
- **Decorate:** choose an ornament and click the tree, drag a placed ornament, draw a light string or tinsel by dragging across branches, place stars, move the tree, erase decorations. Resize the selected monitor's tree. Undress tree removes ornaments and garlands; Reset restores the starter composition.
- **Play:** click to throw snowballs; snow marks disappear automatically. Select Snowman and click three times near the same location to build a snowman.
- **Finish / Esc:** immediately return to normal desktop input. Closing the panel or switching to another app also exits interaction.
- Toggle the main switch to hide everything, or Quit. Original wallpaper and real files remain unchanged.

## State and limits

Per-display decorations use normalized coordinates and local UserDefaults JSON. The app always starts in Atmosphere mode. Only its explicit interactive modes receive clicks within its own desktop windows; ordinary application windows remain above them. Snow and animation are bounded and set to 30 FPS; reduce motion disables falling flakes and twinkle. The optional backdrop is a separate lower-level window, not a wallpaper replacement.

This is an initial implementation, with a vector winter style rather than the photoreal concept. Exact desktop layering, Spaces, Stage Manager and multi-display behavior must be checked on macOS. No live macOS run has been performed from Windows.

## Tests

`bash test.sh`: test model roundtrip, ornament bounds/removal, snowman stages, independent displays and corrupt data. See TESTING.md for native acceptance.
