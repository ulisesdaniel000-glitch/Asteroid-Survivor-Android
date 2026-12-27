# Asteroid Survivor

Premium-style 2D arcade survival game built with **Godot 4.3**, targeting Android ARM64.

## Current milestone

The repository starts with an asset-free playable foundation:
- Landscape 1280×720 game canvas.
- Mobile touch-and-drag movement.
- Automatic blaster fire.
- Asteroid spawning, collision, score and three hull points.
- Restart after game over.
- Godot Compatibility renderer for broad mobile GPU support.

## Open and run

1. Open this folder in Godot 4.3.
2. Import the project when prompted.
3. Run the main scene (F6) or project (F5).

## Android target

The project is configured for the Compatibility renderer. Android export templates, SDK/JDK setup, package identity, signing and ARM64 export preset still need to be configured and verified on the development machine.

## Performance approach

The initial milestone intentionally uses built-in drawing and no external textures, shaders, particles or audio. This gives us a small baseline before adding visual effects and measuring performance on the Moto G71.
