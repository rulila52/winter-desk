# Winter Desk

- Native macOS 13+ project; AppKit, SwiftUI, SpriteKit, Foundation and native system frameworks only (CoreText for greeting lettering).
- Preserve real wallpaper and Finder files. Never request screen recording, Accessibility, global input hooks or filesystem access for visual effects.
- Atmosphere is click-through; editing/play opt-in; Escape, panel close, deactivation and quit must restore input.
- Save versioned local state, independent per display. Never persist active interaction mode.
- Maintain README, TESTING, CHANGELOG and Obsidian note. Use SemVer, increment CFBundleVersion; tag only a verified release.
- Test on actual macOS before claiming runtime support. `bash test.sh` and `bash build.sh --no-launch` before release.
