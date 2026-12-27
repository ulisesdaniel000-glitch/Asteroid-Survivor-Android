# Asteroid Survivor

Premium-style 2D arcade survival game built with **Godot 4.3**, targeting Android ARM64.

## Current milestone

The repository contains a playable 2D arcade foundation with a first original sprite set:
- Landscape 1280×720 game canvas.
- Title screen with tap/click/keyboard start controls.
- Mobile touch-and-drag movement.
- Automatic blaster fire.
- Asteroid spawning, collision, score and three hull points.
- Restart after game over by tapping, clicking or pressing Enter/Space.
- Escape key opens/closes graphics settings.
- Locally persisted best score, displayed in the HUD and game-over screen.
- Original pixel-art player ship, three asteroid variants and blue projectile.
- Four-frame pixel-art explosion animation for asteroid destruction and player hits.
- Nearest-neighbor sprite filtering for crisp edges.
- Brief invulnerability feedback after a collision.
- Godot Compatibility renderer for broad mobile GPU support.

## Graphics settings

A first functional graphics settings layer is now included:
- Low, Medium, High and Ultra presets, plus Custom.
- Persistent local configuration at `user://settings.cfg`.
- Adjustable star-field density.
- Optional detailed asteroid outlines, nebula glow and animated explosion effects.
- 30 or 60 FPS cap.
- Animated explosions can be disabled on the Low preset or manually.
- Gameplay pauses while the settings overlay is open.

The current presets are an initial control surface, not yet benchmark-certified quality tiers. More controls (particle density, lighting and audio) will be added as those systems are implemented.

## Art assets

The first sprite set is original project art stored as editable SVG files under `assets/sprites/`. It includes the player ship, three asteroid variants, projectile and a four-frame explosion strip. These assets are not copied from an external pack. External packs remain candidates in `docs/ASSET_AUDIT.md` until their archives are inspected.

## Open and run

1. Open this folder in Godot 4.3.
2. Import the project when prompted.
3. Run the main scene (F6) or project (F5).

## Automated validation

A GitHub Actions workflow runs a Godot 4.3 headless import and smoke test on pushes and pull requests targeting `development/stability-first-pass`. The latest run for commit `4b9caf917660fbc070456d258c831c5f14fd796f` completed successfully: project resource import/script parsing and the smoke-test scene both passed. The smoke test checks scene loading, settings-menu wiring, imported sprite dimensions, asteroid/effect creation, best-score tracking, profile application and invalid-settings clamping.

This confirms headless project validation, **not** an Android APK export or a real-device performance test. Android device performance still requires a real Moto G71 test.

## Android export

An Android ARM64 export preset is included in `export_presets.cfg`:
- Preset: `Android ARM64`.
- ABI: `arm64-v8a` only, matching the Moto G71 target.
- Package ID: provisional internal-test ID `com.ulisesdaniel.asteroidsurvivor`; change it before publishing if a different permanent identity is desired.
- Debug signing only. The CI container supplies a disposable debug keystore; no release keystore or signing secret is stored in the repository.

The `Android ARM64 debug export` GitHub Actions workflow uses the Godot 4.3 CI image, its matching Android export templates, Android SDK and JDK 17. It exports and validates an APK, then uploads it as a workflow artifact. A successful headless smoke test is not an APK build: the Android workflow must independently finish successfully before the APK is considered compiled. Release signing and store publication remain separate tasks.

## Performance approach

The game combines compact original SVG sprites with lightweight built-in drawing. It does not yet use external asset packs, custom shaders, GPU particles or audio. Graphics settings affect selected rendering costs, giving us a first basis for profiling before expanding the visual and audio layers. Measure on the Moto G71 before treating any preset as a guaranteed FPS target.
