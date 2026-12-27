# Asset audit — Asteroid Survivor

Last reviewed: 2026-12-27

This document tracks external asset candidates and the status of original project resources. A listing is not an approval to ship: archive contents, individual files and embedded license notices must be checked before integration.

## Existing repository-authored SVG files

The repository contains the following SVG files under `assets/sprites/`:
- `asteroid_01.svg`
- `asteroid_02.svg`
- `asteroid_03.svg`
- `explosion_strip.svg`
- `player_ship.svg`
- `projectile_blue.svg`

These files are present in the repository, but the current asteroid-survival runtime in `scripts/game.gd` does not reference them. Asteroids, fragments, stars and absorption effects are currently drawn procedurally using Godot drawing methods.

The ship and projectile files belong to the earlier visual prototype and are not part of the current asteroid-player gameplay. Do not describe these SVG files as integrated runtime assets until a scene or script actually loads and uses them.

## Candidate A — Pixel Space Shooter (Riclmbr)

- Official page: https://riclmbr.itch.io/pixel-space-shooter-153-animated-shmup-assets-pixel-art
- Advertised contents: 153 animated sprites across player ships, enemies, bosses, projectiles, effects, power-ups, asteroids/debris, planets/stars, backgrounds and HUD.
- Advertised formats: transparent PNG, horizontal animation strips, sprite sheets, x2/x4 versions, preview GIFs, `items.json` and README.
- Advertised archive size: 3.4 MB.
- Advertised license: CC0 1.0, including commercial use without attribution.
- Compatibility assessment: promising for a 2D Godot 4.3 project; PNG strips/sheets are straightforward to import, but frame sizes, animation FPS, filtering and memory use remain unverified.
- Decision: **CONDITIONAL CANDIDATE — NOT DOWNLOADED OR INTEGRATED**.
- Required before approval: obtain the archive legitimately; inspect every folder and README/license; verify actual file count, dimensions, alpha, frame layout, duplicate x2/x4 variants, and animation metadata; preview sprites at native scale; import a small representative sample into Godot 4.3; measure texture memory and draw performance on Android.

## Candidate B — Pixel Shmup (Kenney)

- Official page: https://kenney-assets.itch.io/pixel-shmup
- Advertised contents: 128+ pixel-art sprites for shoot-'em-up games, including aircraft/spaceships, UI elements, tilesheets and separate sprites.
- Advertised archive: `kenney_pixelshmup.zip`, 124 kB; the listing is name-your-own-price.
- Advertised license: CC0 1.0 Universal; the creator listing explicitly allows commercial use without attribution.
- Compatibility assessment: small archive and CC0 make it a low-risk candidate for a first import test. However, the listing describes a mixture of aircraft and space-shooter graphics; visual consistency with the asteroid-survival direction and the actual sheet layout still need inspection.
- Decision: **CONDITIONAL CANDIDATE — NOT DOWNLOADED OR INTEGRATED**.

## Candidate C — Sci-fi Sounds (Kenney)

- Official page: https://kenney.nl/assets/sci-fi-sounds
- Advertised contents: 70 audio files.
- Advertised formats: OGG/WAV according to the asset catalog; the official page confirms 70 files.
- Advertised license: Creative Commons CC0.
- Price: free; donations optional.
- Compatibility assessment: OGG is suitable for Godot audio import; actual sample rate, duration, loudness and file sizes have not been inspected.
- Decision: **LICENSE/PAGE VERIFIED — ARCHIVE NOT DOWNLOADED OR AUDITED; NOT INTEGRATED**.

## Integration rules

1. Never commit an entire pack by default. Select only assets used by the game.
2. Preserve the source archive and license/readme outside runtime asset folders when possible.
3. Keep pixel art crisp when the selected art direction calls for it; use appropriate filtering rather than a global assumption.
4. Prefer sprite sheets/strips with explicit frame metadata over loading many independent frame files.
5. Avoid oversized duplicates in Android builds unless a tested quality tier needs them.
6. Use OGG for long music/ambience and short compressed effects where appropriate.
7. Every integrated asset must have a source, license, dimensions/format record and in-game usage.
8. Test each asset group in isolation before adding the next group.

## Status summary

| Resource | Repository presence | Runtime usage | License/inspection |
|---|---|---|---|
| Existing SVG sprite files | Present | Not referenced by current gameplay | Repository-authored; runtime integration not applicable yet |
| Pixel Space Shooter | Not downloaded | None | Conditional candidate |
| Pixel Shmup | Not downloaded | None | Conditional candidate |
| Kenney Sci-fi Sounds | Not downloaded | None | Candidate page/license reviewed; archive pending |

No third-party asset-pack files have been added.
