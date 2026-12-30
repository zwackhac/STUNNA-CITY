# STUNNA CITY

Native 3D driving/exploration prototype built with Godot 4.

## Current build
- Stylized Las Piñas city overview with all 20 barangay names.
- Broad connecting roads and major-road signboards.
- Android touch controls: left, right, forward, reverse, and boost.
- Collectible energy orbs and score HUD.
- Android ARMv7 (32-bit) export preset is included.

## Important map note
This is a **playable city overview**, not yet a geographically accurate street-by-street recreation of Las Piñas. Barangays are arranged in a 5-by-4 gameplay grid. Accurate boundaries, road geometry, landmarks, and street names still need to be integrated from a suitable open/licensed GIS dataset and checked in-game.

## Open in Godot
1. Install Godot 4.x with the Android export templates.
2. Import this repository folder as a Godot project.
3. Open `Main.tscn` and run the project.
4. For an Android 32-bit build, configure the Android SDK and export templates, then use the **Android 32-bit** preset.

The repository contains the project source and export preset; an APK has not yet been built or device-tested.
