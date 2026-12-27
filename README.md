# Asteroid Survivor

Premium-style 2D arcade survival game built with **Godot 4.3**, targeting Android ARM64.

## Current milestone

The repository contains an asset-free playable foundation:
- Landscape 1280×720 game canvas.
- Mobile touch-and-drag movement.
- Automatic blaster fire.
- Asteroid spawning, collision, score and three hull points.
- Restart after game over.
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
- Optional detailed asteroid outlines and nebula glow.
- 30 or 60 FPS cap.
- Gameplay pauses while the settings overlay is open.

The current presets are an initial control surface, not yet benchmark-certified quality tiers. More controls (particle density, explosion quality, lighting and audio) will be added when those systems exist in the game.

## Art assets

The first sprite set is original project art stored as editable SVG files under `assets/sprites/`. It includes the player ship, three asteroid variants, projectile and a four-frame explosion strip. These assets are not copied from an external pack. External packs remain candidates in `docs/ASSET_AUDIT.md` until their archives are inspected.

## Open and run

1. Open this folder in Godot 4.3.
2. Import the project when prompted.
3. Run the main scene (F6) or project (F5).

## Automated validation

GitHub Actions runs a Godot 4.3 headless import and smoke test on pushes and pull requests targeting `development/stability-first-pass`. The smoke test checks scene loading, settings-menu wiring, profile application and invalid-settings clamping. A green workflow run is required before treating the code as CI-verified; Android device performance still requires a real Moto G71 test.

## Android target

The project is configured for the Compatibility renderer. Android export templates, SDK/JDK setup, package identity, signing and ARM64 export preset still need to be configured and verified on the development machine.

## Performance approach

The game uses built-in drawing and currently has no external textures, shaders, particles or audio. Graphics settings now affect selected rendering costs, giving us a first basis for profiling before adding the audited visual asset library. Measure on the Moto G71 before treating any preset as a guaranteed FPS target.
