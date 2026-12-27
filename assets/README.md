# Original pixel-art assets

These compact sprite assets were created specifically for Asteroid Survivor and are not copied from a third-party pack.

- `player_ship.svg`: player ship and engine flame.
- `asteroid_01.svg` through `asteroid_03.svg`: three asteroid variants.
- `projectile_blue.svg`: player projectile.
- `explosion_strip.svg`: four 32×32 animation frames in a 128×32 horizontal strip.

The SVGs use integer-aligned pixel shapes and crisp-edge rendering. Godot imports them as textures; the game sets nearest-neighbor filtering at runtime. Keep the source SVGs editable and avoid lossy compression.
