# Continuous integration and Android builds

## Godot validation

The `Godot 4.3 validation` workflow performs two checks on pushes and pull requests targeting the development branch:

1. Import the project headlessly with the Godot editor to parse project resources and GDScript files.
2. Run `res://scenes/ci_smoke_test.tscn` as a normal project scene so the configured autoloads are initialized.

The smoke scene verifies:
- The main scene loads on the title screen.
- A dedicated `CanvasLayer` contains the full-screen HUD `Control`.
- The settings menu is layered above the HUD.
- Moving the world `Camera2D` does not change the HUD's screen-space position.
- Touch input starts an expedition.
- Releasing the joystick finger does not release an independently held brake finger.
- Movement accelerates the asteroid and respects its speed cap.
- Smaller fragments are absorbed and increase mass/radius.
- Larger fragments cause damage and start a cooldown.
- Reset restores the initial expedition state.
- Best-growth state survives a gameplay reset.
- Low and Custom graphics profiles behave as expected and invalid settings are clamped.

Run the same checks locally from the repository root:

```sh
godot --headless --editor --path . --quit
godot --headless --path . res://scenes/ci_smoke_test.tscn
```

## Android ARM64 debug export

The separate `Android ARM64 debug export` workflow:
1. Uses the pinned `barichello/godot-ci:4.3` image, which provides the matching Godot 4.3 editor/export templates, Android SDK and JDK 17.
2. Imports the project.
3. Exports the `Android ARM64` preset as a debug APK using the container's temporary debug keystore.
4. Checks that the APK is a valid ZIP and contains an ARM64 native library.
5. Uploads `Asteroid-Survivor-debug-arm64.apk` as the `Asteroid-Survivor-Android-ARM64-debug` workflow artifact for 14 days.

The Android preset intentionally enables only `arm64-v8a`, matching the target Moto G71. The package ID `com.ulisesdaniel.asteroidsurvivor` is provisional for internal testing. The debug keystore is ephemeral and is not a release signing key.

A successful headless validation is not proof of a successful Android build. The Android workflow must complete successfully and upload the APK. Even then, installation and performance must still be tested on the physical Moto G71. Release signing and Play Store publication are separate tasks.
