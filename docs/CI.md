# Continuous integration checks

The `Godot 4.3 validation` workflow performs two checks on the development branch:

1. Import the project headlessly with the Godot editor to parse project resources and GDScript files.
2. Run `res://scenes/ci_smoke_test.tscn` as a normal project scene so the configured autoloads are initialized.

The smoke scene verifies:
- The main scene loads and opens on the title screen.
- Touch input starts the game.
- Escape opens and closes the graphics menu.
- The SettingsManager autoload is available.
- The original SVG textures import at their expected dimensions.
- Nearest-neighbor filtering is active.
- Asteroid spawning assigns a texture.
- Explosion effects are created and expire.
- Best-score state survives a gameplay reset.
- Low preset settings and invalid-setting clamps behave as expected.

Run the same checks locally from the repository root:

```sh
godot --headless --editor --path . --quit
godot --headless --path . res://scenes/ci_smoke_test.tscn
```

A passing headless check does not replace a visual playtest or an Android ARM64 export and performance test on the target phone.
