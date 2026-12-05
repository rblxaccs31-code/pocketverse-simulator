# PocketVerse RP

A third-person, mobile-first open-world roleplay prototype built with Godot 4.3.

## New direction
This project replaces the gem-collecting simulator with a city-life roleplay foundation.

### Playable systems in this build
- Third-person character movement and follow camera
- Large connected city grid with roads, sidewalks, buildings, storefronts, park and landmark
- Procedurally assembled human-shaped player and citizen characters with varied skin, hair and clothing materials
- 18 roaming NPC citizens with names and proximity-based conversations
- Day/night lighting cycle
- On-screen movement and Talk controls; WASD/arrow keys for desktop testing
- Local autosave for player name and cash
- Mobile-friendly GL Compatibility renderer

## Important art note
The people in this prototype are procedural placeholder characters built from 3D body meshes. They are not scanned or photorealistic human models. For a truly realistic look, the next art pass should import properly licensed rigged human GLB models, high-quality textures, facial rigs and animation clips. No third-party character asset is bundled yet.

## Open and test
1. Install Godot 4.3 stable.
2. Download this repository as ZIP and extract it.
3. Import `project.godot` in Godot.
4. Run the main scene. On desktop use WASD or arrow keys; on Android use the on-screen arrows.
5. Walk close to a citizen and press TALK.

## Android build
The Android export preset and GitHub Actions workflow are included. The current export job previously failed at the Android export stage due to preset configuration errors. The workflow now needs a verbose export validation pass against the exact Godot 4.3 template before an APK can be called successful.

For a store release, configure a private release keystore using GitHub Actions secrets. Never commit signing keys or passwords.

## Next development milestones
1. Replace procedural placeholder citizens/player with licensed rigged realistic human GLB models.
2. Add vehicles, driving and traffic.
3. Add homes, jobs, shops, inventory and money-making activities.
4. Add character creator and saveable outfits.
5. Add multiplayer only after the single-player world and networking authority are designed.
