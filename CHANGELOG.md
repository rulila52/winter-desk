# Changelog

## Unreleased

- Use a compact content-width menu-bar icon consistent with System Icons Bar and closer to MouseInvert; switching between snowflake and interaction brush keeps the icon canvas width unchanged.

## 0.3.3 - 25.12.2026

- Open the panel on the display where the menu-bar icon was clicked or the app was reopened; choose the corresponding enabled scene without silently changing display scope. Returning from interaction retains the selected scene.

## 0.3.2 - 25.12.2026

- Raise the optional winter backdrop below the decorations while actively editing or playing, with translucent styling matching Windows. Restore the normal desktop layer on exit; other displays stay passive.

## 0.3.1 - 25.12.2026

- Reduce flicker when leaving desktop editing or play by transferring focus to the control panel without hiding the desktop scene; retain a safe fallback if the focus transfer fails.

## 0.3.0 - 25.12.2026

- Added multicolor garlands, evenly spaced bulbs and stronger, softly phased twinkling; old decorations and reduced-motion behavior are preserved.
- Reindeer now walk above desktop decorations and face the center in reduced motion. Replaced the greeting banner with transparent festive lettering made of lights.
- Improved Start on desktop and Escape, stabilized the panel layout and preserved tools when switching modes. Reduced repeated scene rebuilding and reused effect artwork.

## 0.2.1 - 25.12.2026

- Added main/all display scope and stable display identities, preserving previous compositions and the preferred active display across reconnects.
- Reconcile monitor windows when arrangement, scale or availability changes; mirrored screens share one logical scene. End interaction safely before topology changes.
- Keep floating effects on the selected/enabled displays and constrain the tree to small/portrait display bounds. Expanded display-routing and migration tests.

## 0.2.0 - 25.12.2026

- Separated Atmosphere, Decorate and Play controls. Start on desktop hides the panel and focuses the selected display; Escape, finishing or switching apps restores normal input.
- Decorations now follow the actual tree branches, with a single treetop star and continuous garland strokes. Added Surprise me with Undo, steady/twinkling lights, presents with playful star bursts and an optional wandering reindeer, an above-window option and occasional Christmas greetings.
- Preserved old settings, backing up the pre-migration composition; expanded model tests.

## 0.1.1 · 25.12.2026

- Fix Swift compiler errors in winter horizon geometry and the control panel size modifiers. Added native macOS CI build checks.

## 0.1.0 · 24.12.2026 (prototype)

- Added a transparent winter desktop, animated snow, a customizable Christmas tree, ornaments, lights, tinsel and stars.
- Added safe interaction modes, snowballs, three-stage snowmen, per-display saving and reversible winter backdrop.
- Added one-command local install, Git update, build, model tests and local ZIP packaging. macOS validation is pending.
