# FurryLOVEEE

A procedural 3D Godot prototype for Android. No external art assets are required.

## Current prototype

- Third-person furry character in a low-poly city.
- Touch joystick and three action buttons: Наступить, Прыжок, Ударить.
- Old cars are scattered around the map and respawn five seconds after being stomped.
- Nearby buildings can be damaged; when no building is close, the attack hits the ground.
- Shop upgrades: rubber boots (faster movement and the line «Как приятно») and boxing gloves (special punch line «Ещё! Ещё!»).
- Coins and purchased upgrades are saved locally.
- Keyboard fallback for desktop testing: WASD / arrow keys, with the on-screen buttons still available.

## Open in Godot

1. Install Godot 4.4 or newer.
2. Clone this repository and open project.godot.
3. Press F5 to run the game.

## Android APK

The repository includes an Android export preset and a GitHub Actions workflow. Every push to main, or manual run from the Actions tab, attempts to export a debug APK.

When the workflow succeeds, open its run and download the FurryLOVEEE-android artifact. The APK is inside the downloaded ZIP.

For local export, install the Android build template and Android SDK in Godot, then export using the preset named Android.

## Notes

This is a playable prototype built from primitive 3D meshes. Character animation, detailed furry model, sound effects, destructible vehicle parts, and polished effects can be added in later iterations.
