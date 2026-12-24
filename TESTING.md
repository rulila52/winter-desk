# macOS acceptance (0.1.0)

- [ ] `bash test.sh`: Swift model tests pass on Mac.
- [ ] `bash build.sh --no-launch`: compile/sign and `open build/WinterDesk.app`; snowflake menu and control panel.
- [ ] Atmosphere: open, select and drag Finder icons; use other apps and Dock normally. Overlay must remain under ordinary windows. No permissions prompted.
- [ ] Decorate: place/move/delete objects, draw lights/tinsel, toggle lights, move and resize tree. Undress/reset confirmations. Exit with Esc, closing panel and switching apps.
- [ ] Play: launch snowballs, verify traces melt and do not alter files. Click three times to build snowman. Clear effects and exit.
- [ ] Optional backdrop: Finder icons remain visible; switching off and quit restore original wallpaper perfectly (because wallpaper is never changed).
- [ ] Toggle main switch, reduce motion, snow intensity; confirm no more unnecessary animation when off.
- [ ] Restart: positions, ornaments, snowmen and each display's composition persist; startup always click-through.
- [ ] Retina, notch, Spaces, fullscreen, Mission Control, Stage Manager, multiple displays, disconnect/reconnect. Reopen from Applications even if menu icon hidden.
- [ ] `bash install.sh`: install/update preserving user data, no permissions reset. `bash update.sh`: refuses tracked modifications and only fast-forwards. Quit removes overlays.
- [ ] Activity Monitor CPU/GPU/memory on Mac; long idle and sleep/wake.

Windows-side checks: scripts/plist/ICNS and source structure only; native build not run here. Verify this checklist on a real Mac.


## 24.12.2026 static verification

- PASS: Bash syntax for all five scripts (build, install, update, release, test).
- PASS: plist XML, ICNS container and PNG image sizes 128/256/512/1024; icon generator JS syntax.
- NOT RUN: Swift build and model tests (no Swift/macOS toolchain on Windows), codesign and interactive acceptance.
