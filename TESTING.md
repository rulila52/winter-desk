# macOS acceptance (0.3.2)

- [ ] `bash test.sh`: Swift model tests pass on Mac.
- [ ] `bash build.sh --no-launch`: compile/sign and `open build/WinterDesk.app`; snowflake menu and control panel.
- [ ] Atmosphere: open, select and drag Finder icons; use other apps and Dock normally. Overlay must remain under ordinary windows. No permissions prompted.
- [ ] Decorate: Start on desktop hides panel, raises only selected scene to ordinary window level; first click works, bounds of branches reject empty space, one star snaps to top, draw strokes without floating pieces. Surprise/Undo, move/resize and reset; Esc restores desktop level and reopens the settings panel; panel close, app switch, display changes and master off restore clicks. Try previously selected tools after mode changes.
- [ ] Play: snowballs melt, three clicks build snowman, presents release stars. Clear effects and exit.
- [ ] Exit handoff (0.3.1): repeatedly enter/exit Decorate and Play via Escape and the menu bar snowflake/brush; the scene should remain visible while the panel takes keyboard focus. Test first mouse after exiting, an interrupted garland stroke, switching apps instead of opening the panel (no focus steal), display disconnection during interaction, and rapid re-entry. No panel or overlay should retain desktop input unexpectedly.
- [ ] Reindeer: optional desktop animation and click-through Above windows; verify typing and scrolling through it, deer stays in front of presents and reduced motion freezes walking facing display center, off/quit removes window. Preview greeting: transparent corners, no backdrop/banner, readable festive bulbs on light and dark wallpapers; verify 3.5s, random 4–9 minute intervals, no focus steal or click interception, disabled after master off/quit.
- [ ] Draw both monochrome and multicolor Lights garlands, check even spacing, alternating colors, stronger smooth twinkle, steady/off and Reduce motion; save, restart, verify old monochrome compositions survive.
- [ ] Settings: switch tools, palette, display and switches while scroll position stays stable; reopen with menu snowflake; test constrained screen heights.
- [ ] Optional backdrop: Finder icons remain visible; switching off and quit restore original wallpaper perfectly (because wallpaper is never changed).
- [ ] Backdrop handoff (0.3.2): enable optional backdrop, open an ordinary app on each display, start Decorate/Play on one selected display. Its backdrop is translucent above the ordinary app but behind the decorations; other displays and Atmosphere remain unchanged. Backdrop off must not raise a background. Esc, switching apps, closing and disconnecting a display immediately restore desktop layering and opacity; mouse input stays click-through outside interaction and menu bar/Dock remain usable. Repeat both modes and check the floating deer.
- [ ] Toggle main switch, reduce motion, snow intensity; confirm no more unnecessary animation when off.
- [ ] Restart: positions, ornaments, snowmen and each display's composition persist; startup always click-through.
- [ ] Retina, notch, Spaces, fullscreen, Mission Control, Stage Manager, displays left/right/above with different DPI, portrait, mirroring, main/all scope, change primary monitor, disconnect/reconnect selected monitor while editing, reconnect after restart, duplicate display models. Ensure no stranded overlays, no lost preferences, no accidental capture on other screen, deer and greetings obey selected scope. Reopen from Applications even if menu icon hidden.
- [ ] `bash install.sh`: install/update preserving user data, no permissions reset. `bash update.sh`: refuses tracked modifications and only fast-forwards. Quit removes overlays.
- [ ] Activity Monitor CPU/GPU/memory on Mac; long idle and sleep/wake.

Windows-side checks: scripts/plist/ICNS and source structure only; native build not run here. Verify this checklist on a real Mac.


## 24.12.2026 static verification

- PASS: Bash syntax for all five scripts (build, install, update, release, test).
- PASS: plist XML, ICNS container and PNG image sizes 128/256/512/1024; icon generator JS syntax.
- NOT RUN: Swift build and model tests (no Swift/macOS toolchain on Windows), codesign and interactive acceptance.

## Unreleased monitor selection acceptance

Use two displays including different scale and negative origins. Open menu-bar icon on each: panel fits that screen and selects its enabled scene. Main-only mode must not enable a new scene automatically. Close/reopen, return from play by Escape, and disconnect a display. Native Mac build and physical validation pending.

## Unreleased compact menu-bar icon acceptance

- [ ] Compare the icon in the same menu bar as MouseInvert and the other utility (light/dark mode, standard/Retina displays and Tahoe with/not without a notch). Verify native click target, accessibility, and no truncation. Exact SwiftUI MenuBarExtra spacing may vary by macOS.
- [ ] Native tests verify the 16-point shared canvas, templating and accessibility descriptions for the square chevron and snowflake.
- [ ] System Icons Bar: the separate Advanced 14-point separator still expands, rejects invalid placement, hides and restores items safely. Winter Desk: the snowflake should remain unchanged during interaction; the tooltip and accessibility label should report interaction state, without moving neighboring menu-bar items.
