# Viper District VR

A police tactical shooter for Meta Quest 2, 3, 3S and Pro. Built with Godot 4.5.1 and OpenXR.

Breach locked doors, shout suspects down, watch for the ones who fake it, cuff them or fight them, drive the cruisers, and chase a truck from the door of a police helicopter before you finish it on the ground.

## Install

1. Download the newest APK (link in [`update/version.json`](update/version.json), field `apk`).
2. Turn on developer mode for the headset in the Meta Horizon phone app.
3. Install the APK with SideQuest or `adb install -r ViperDistrictVR.apk`.

You only do this once. After that the game looks here for `update/version.json` every time it starts, downloads new builds in the background and switches them on at the next start. This repository has to stay **public** for that to work.

## Put out an update

1. Change what you want.
2. In `scripts/data.gd` raise `BUILD` by one and set `VERSION`. Leave `APK` alone.
3. `GODOT=/path/to/godot tools/release_update.sh 5 3.1 "What changed"`
4. Commit `update/` and push.

`base/full.pck` holds what is inside the APK people installed. It is too big for GitHub, so make it once with `tools/make_base.sh` from the commit that APK was built from (for 3.0 that is commit `d858744`).

A new APK is only needed when the engine, a permission, or the list of `class_name` scripts changes. Then set `APK`, `BUILD` in `scripts/boot.gd` and `version/code` to the new number.

If an update fails to start three times, the game drops it and goes back to the version before.

## What is where

| Folder | |
|---|---|
| `scripts/` | the game |
| `gen/` | built models, maps and animation |
| `tex/`, `snd/`, `img/`, `shaders/` | textures, sounds, menu pictures, shaders |
| `tools/` | tests and build scripts |
| `docs/STORE.md` | how to get it onto the Meta Horizon Store |
| `CREDITS.md` | whose work is in here, and under which licence |

To build an APK yourself: open the project in Godot 4.5.1, run Project > Install Android Build Template, add `apply from: "../../tools/quest_manifest.gradle"` at the end of `android/build/build.gradle`, and set your own signing key in the environment variables `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER` and `_PASSWORD`.

Export presets: `Quest` updates itself. `Store` has no updater, asks for no internet permission and has dismemberment switched off.
