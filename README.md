# PocketVerse Simulator

A cozy, mobile-first 3D collection simulator built with **Godot 4**.

## Current playable prototype
- 3D island-style arena with trees, a small plaza and glowing collectible gems
- Character movement with on-screen touch controls (plus WASD/arrow keys for desktop testing)
- Collect gems to earn coins
- Buy upgrades to increase movement speed and gem value
- Automatic local save every 12 seconds and after purchases/collections
- Android landscape layout and ARM64 export preset

## Open and run
1. Install **Godot 4.3 or newer** on a desktop computer.
2. Download this repository as a ZIP and extract it.
3. Open Godot → **Import** → select `project.godot`.
4. Press **F6/F5** to run. On desktop use WASD or arrow keys.

## Android APK export
1. In Godot, open **Editor → Manage Export Templates** and install the matching version.
2. Install/configure Android SDK and JDK in **Editor → Editor Settings → Export → Android**.
3. Open **Project → Export**, select the Android preset and install any missing export dependencies.
4. Export to `build/PocketVerse.apk`.
5. Copy the APK to your Android phone, allow installation from the source you used, and install.

> The repository includes the Android export preset. A signed Play Store release needs a private release keystore; never commit that keystore or its passwords.

## Controls
- Hold the directional buttons at bottom-left to move.
- Walk into glowing blue gems to collect them.
- Tap **UPGRADE** to spend coins. Each upgrade raises speed and the value of future gems.

## Save data
Progress is stored locally in Godot's user data folder on the device. The current prototype saves coins, gems collected, speed level and gem value.

## Project structure
- `project.godot` — project settings
- `scenes/main.tscn` — main scene
- `scripts/game.gd` — world, player, HUD, pickups, upgrades and save system
- `export_presets.cfg` — Android export preset
