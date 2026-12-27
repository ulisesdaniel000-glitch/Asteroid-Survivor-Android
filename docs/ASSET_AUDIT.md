# Asset audit — Asteroid Survivor

Last reviewed: 2026-12-27

This document tracks external asset candidates. A listing is not an approval to ship: archive contents, individual files, technical properties and embedded license notices must be checked before integration.

## Original project sprite set

A first self-authored sprite set has now been added under `assets/sprites/`:
- Player ship.
- Three asteroid variants.
- Blue projectile.
- Four-frame explosion strip.

These are editable SVG assets created for this repository, not downloaded from the external candidates below. They are integrated into the game controller, with nearest-neighbor texture filtering. Godot 4.3 import/runtime validation remains pending through the new headless workflow.

## Candidate A — Pixel Space Shooter (Riclmbr)

- Official page: https://riclmbr.itch.io/pixel-space-shooter-153-animated-shmup-assets-pixel-art
- Advertised contents: 153 animated sprites across player ships, enemies, bosses, projectiles, effects, power-ups, asteroids/debris, planets/stars, backgrounds and HUD.
- Advertised formats: transparent PNG, horizontal animation strips, sprite sheets, x2/x4 versions, preview GIFs, `items.json` and README.
- Advertised archive size: 3.4 MB.
- Advertised license: CC0 1.0, including commercial use without attribution.
- Listing price observed during review: US$3.89 sale price (price can change).
- Compatibility assessment: promising for a 2D Godot 4.3 project; PNG strips/sheets are straightforward to import, but frame sizes, animation FPS, filtering and memory use remain unverified.
- Decision: **CONDITIONAL CANDIDATE — NOT DOWNLOADED OR INTEGRATED**.
- Required before approval: obtain the archive legitimately; inspect every folder and README/license; verify actual file count, dimensions, alpha, frame layout, duplicate x2/x4 variants, and animation metadata; preview sprites at native scale; import a small representative sample into Godot 4.3; measure texture memory and draw performance on Android.

## Candidate B — Pixel Shmup (Kenney)

- Official page: https://kenney-assets.itch.io/pixel-shmup
- Advertised contents: 128+ pixel-art sprites for shoot-'em-up games, including aircraft/spaceships, UI elements, tilesheets and separate sprites.
- Advertised archive: `kenney_pixelshmup.zip`, 124 kB; the listing is name-your-own-price.
- Advertised license: CC0 1.0 Universal; the creator listing explicitly allows commercial use without attribution.
- Compatibility assessment: small archive and CC0 make it a strong low-risk candidate for a first import test. However, the listing describes a mixture of aircraft and space-shooter graphics; visual consistency with the current game's intended art direction and the actual sheet layout still need inspection.
- Decision: **CONDITIONAL CANDIDATE — NOT DOWNLOADED OR INTEGRATED**.
- Required before approval: obtain the archive from the official page; inspect its included license/readme, PNG dimensions, sprite separation and transparency; preview at native scale; test filtering and import settings in Godot 4.3.

## Candidate C — Sci-fi Sounds (Kenney)

- Official page: https://kenney.nl/assets/sci-fi-sounds
- Advertised contents: 70 audio files.
- Advertised formats: OGG/WAV according to the asset catalog; the official page confirms 70 files.
- Advertised license: Creative Commons CC0.
- Price: free; donations optional.
- Compatibility assessment: OGG is suitable for Godot audio import; actual sample rate, duration, loudness and file sizes have not been inspected.
- Decision: **LICENSE/PAGE VERIFIED — ARCHIVE NOT DOWNLOADED OR AUDITED; NOT INTEGRATED**.
- Required before approval: download from the official page; inspect included license/readme; list and audition files; check sample rates, channels, peak/RMS levels and durations; convert only if a measured Android/runtime need exists.

## Integration rules

1. Never commit an entire pack by default. Select only assets used by the game.
2. Preserve the source archive and license/readme outside the runtime asset folders when possible.
3. Keep pixel art crisp: disable texture filtering for pixel sprites and use nearest-neighbor sampling where appropriate.
4. Prefer sprite sheets/strips with explicit frame metadata over loading many independent frame files.
5. Avoid oversized x2/x4 duplicates in Android builds unless a tested quality tier needs them.
6. Use OGG for long music/ambience and short compressed effects where appropriate; use WAV only where the effect requires it.
7. Every integrated asset must have a source, license, dimensions/format record and in-game usage.
8. Test each asset group in isolation before adding the next group.

## Status summary

| Pack | Listing/license evidence | Archive inspection | Godot import test | Android performance test | Status |
|---|---|---|---|---|---|
| Pixel Space Shooter | CC0 claim on creator listing | Pending | Pending | Pending | Conditional |
| Pixel Shmup | CC0 confirmed on creator listing | Pending | Pending | Pending | Conditional |
| Kenney Sci-fi Sounds | CC0 confirmed on official page | Pending | Pending | Pending | Pending |

No third-party asset-pack files have been added. The original project-authored SVG sprites are tracked separately under `assets/sprites/`.
