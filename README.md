# Matter Leak

**A quiet place to consume everything.**

[![Release](https://img.shields.io/badge/release-v0.5.1-blue)](https://github.com/bravlpasok-ship-it/MatterLeak/releases/tag/v0.5.1)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![Godot 4.5.1](https://img.shields.io/badge/Godot-4.5.1-478cbf)](https://godotengine.org/)
[![Android 8.0+](https://img.shields.io/badge/Android-8.0%2B-3ddc84)](https://github.com/bravlpasok-ship-it/MatterLeak/releases)
[![Android build](https://github.com/bravlpasok-ship-it/MatterLeak/actions/workflows/android-build.yml/badge.svg)](https://github.com/bravlpasok-ship-it/MatterLeak/actions/workflows/android-build.yml)

**[Download the Android APK](https://github.com/bravlpasok-ship-it/MatterLeak/releases/latest)** · [Release history](CHANGELOG.md) · [Validation and limitations](docs/PUBLIC_VALIDATION.md)

Matter Leak is an independent, open-source, fully offline 3D physics-based Android game built with Godot. Move a mysterious hole across a procedurally generated environment. Objects whose entire footprint fits inside fall into the opening; consuming their volume makes the hole grow, allowing larger objects to follow until the level is empty.

There are no enemies, timers or losing conditions. Relax, explore, consume everything, and continue to a fresh random level.

## Current release

**v0.5.1 — Initial Public Release**, Android versionCode **11**. The downloadable APK is a signed **development/debug build**, not a Google Play release. Android is the supported distribution platform; desktop execution is for development and testing.

## Features

- Physics-based falling, rotation and consumption with volume-based smooth growth.
- Smooth touchscreen dragging and size-dependent movement speed, with no artificial hole-radius or movement-speed ceiling.
- Unlimited sequential procedural levels: new layouts, shape types, dimensions and texture variants on each map.
- Eight visual themes, plus Random selection that avoids immediately repeating the previous theme.
- Level and cumulative run scores; completion actions to continue, start over or return to the menu.
- Persistent graphics, touch sensitivity, theme preferences and one-time movement tutorial progress.
- Low, Medium and High graphics presets; selectable 30 or 60 FPS limits and optional FPS/performance diagnostics.
- Mobile-oriented MultiMesh batching, shared meshes/materials and texture atlases.
- Fully offline operation: no advertisements, accounts, analytics, telemetry or in-app purchases. The release APK requests no Android permissions, including no Internet permission.

Runs are not saved between application launches. Settings and completed movement instructions are saved locally.

## In-engine screenshots

These are genuine v0.5.1 gameplay-scene captures using the desktop Compatibility renderer for development, not Android-device screenshots, concept art or texture previews.

![Research Facility gameplay](docs/screenshots/research-facility.png)

![Cat Paradise gameplay](docs/screenshots/cat-paradise.png)

## Environment themes

| Theme | Appearance |
|---|---|
| Research Facility | Worn concrete, industrial panels, crates and hazard markings. |
| Suburban Town | Warm pastel storage boxes, coolers, beach balls and asphalt. |
| Candy Kingdom | Candy-colored surfaces, confectionery containers and patterned wraps. |
| Nuclear Bunker | Utility panels, military-colored containers and warning surfaces. |
| Rust Valley | Worn metal, peeling paint and rust-colored surfaces. |
| Corrupted Memory | Static pixel, checker and glitch-patterned textures. |
| Liminal Space | Wallpaper, cabinets, tiles and muted interior-like surfaces. |
| Cat Paradise | Pet-themed boxes, paw/fish patterns, yarn-like balls and wraps. |

Themes change albedo artwork while retaining the same geometry, gameplay and rendering pipeline. Corrupted Memory has no animated glitches or flashing effects. Only the active map's floor/atlas textures are loaded.

Select **Settings → Environment Theme** from the main or pause menu. Research Facility is the default. A preference change applies to the next generated map and does not discard the current level. **Random** chooses uniformly among eligible themes, excluding the previous theme when alternatives exist. It has no rarity weights, unlocks or progression restrictions.

## Download and install

1. Open [GitHub Releases](https://github.com/bravlpasok-ship-it/MatterLeak/releases/latest) and download `MatterLeak-v0.5.1-debug.apk`.
2. If Android asks, allow installation from the browser or file manager used to open the APK.
3. Open the APK, install it and launch Matter Leak.
4. Install future compatible official APKs over the existing application. Keep the application installed to retain preferences and tutorial progress.

The release includes `SHA256SUMS.txt` for the APK and source archive. Verify a download with `sha256sum <filename>` on Linux/macOS or `Get-FileHash <filename> -Algorithm SHA256` in PowerShell.

Update compatibility requires the same package identifier, signing certificate and an appropriate Android versionCode. Self-built APKs and temporary CI-signed artifacts usually have a different certificate and cannot automatically update the official APK. A successful signing comparison is not a substitute for a physical update-install test.

## Technical specifications

| Component | Configuration |
|---|---|
| Engine/language | Godot Engine **4.5.1 stable**, standard GDScript build; matching export templates |
| Renderer | Compatibility, OpenGL ES **3.0** on Android |
| Platform | Android **8.0+** (minimum API 26), target API 35 |
| Architectures | ARM64 (`arm64-v8a`) and ARMv7 (`armeabi-v7a`) |
| Orientation | Landscape |
| Package/version | `org.matterleak.prototype`, `0.5.1`, versionCode `11` |
| World | 120 × 120 world units, 360 procedural primitive bodies per map |
| Rendering | Three shared unit meshes, spatial MultiMeshes, one active object atlas and a repeated world-space floor texture |
| Physics | GodotPhysics3D at 60 Hz; supported objects use frozen queryable bodies, activated when captured |
| Storage | Offline local `user://settings.cfg`; no account or cloud save |

The Low preset uses reduced 3D resolution with no shadows or AA. Medium adds shadows; High uses native 3D resolution, higher-quality shadows and 2× MSAA. UI remains at native canvas resolution. FPS limits are settings, not guaranteed device performance.

Growth follows the cube root of initial radius cubed plus consumed volume times the growth factor. Movement scales sublinearly with radius. Acceleration, braking, direction smoothing, capture margins, growth and floor repetition parameters are exposed in `scripts/game_config.gd` / `resources/default_config.tres`.

## Controls

**Android:** drag on the gameplay area to move; release to decelerate. Buttons handle pause, restart and menus. Android Back navigates menus or pauses/resumes gameplay. Touch sensitivity is adjustable; UI interaction does not steer the hole.

**Desktop development:** WASD or arrow keys, or mouse dragging; **R** restarts through the existing confirmation flow, **Escape** acts as Back/pause. Desktop is not a supported release target.

## Build from source

### Open and run

Install the standard **Godot 4.5.1 stable** editor and its **4.5.1 matching export templates**. No .NET runtime or third-party Godot plugins are required.

```sh
git clone https://github.com/bravlpasok-ship-it/MatterLeak.git
cd MatterLeak
godot --editor --path .
```

Use F6/F5 as appropriate in the editor (F5 launches the configured main scene), or run `godot --path .`. The commands assume the pinned Godot executable is on PATH as `godot`; substitute its installed executable path if necessary. `scenes/main.tscn` is the entry point.

### Automated checks

Install Python 3.9+ and run:

```sh
python tools/run_checks.py --godot godot
```

The runner checks the engine version, imports the project, executes gameplay/update integration checks, launches a menu smoke check and audits runtime network API usage. Two MultiMesh checks are explicitly skipped by the headless Dummy renderer. For those and theme/atlas checks, use a real display with the Compatibility renderer:

```sh
godot --path . --fixed-fps 60 --script res://tests/update_tests.gd
godot --path . --script res://tests/theme_tests.gd
godot --path . --script res://tests/object_texture_tests.gd
```

Test reports and engine caches are generated locally and ignored by Git. Tests use separate local settings files. Historical `tests/profile_probe.gd` and `tests/visual_smoke.gd` are development tools with older layout assumptions; inspect them before reuse rather than treating them as current benchmark evidence.

### Android export

1. Install **JDK 17**, Android SDK command-line tools/platform-tools, **platforms;android-35** and **build-tools;35.0.0**. Accept the SDK licenses.
2. In Godot Editor Settings → Export → Android, configure the installed Java and Android SDK paths.
3. Install matching Godot export templates. The checked-in Android preset uses Gradle; install its Android build template through the editor or the command below.
4. Configure your own debug keystore through Godot's export settings or these environment variables: `GODOT_ANDROID_KEYSTORE_DEBUG_PATH`, `GODOT_ANDROID_KEYSTORE_DEBUG_USER`, `GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD`. Keep credentials and keys outside version control.
5. Create `build/` and export:

```sh
mkdir -p build
godot --headless --path . --install-android-build-template --export-debug Android build/MatterLeak-v0.5.1-debug.apk
python tools/verify_apk.py build/MatterLeak-v0.5.1-debug.apk --build-tools "$ANDROID_HOME/build-tools/35.0.0"
```

In PowerShell, use `New-Item -ItemType Directory -Force build` and `$env:ANDROID_HOME` for the corresponding environment reference. Set `JAVA_HOME` and `ANDROID_HOME` as appropriate for your SDK installation. The generated `android/`, `.godot/` and `build/` directories are intentionally not checked in. Do not add remote-debug or remote-filesystem export flags: they force network permission.

`verify_apk.py` checks the actual manifest, version, API levels, GLES requirement, landscape declaration, both ARM libraries and signature. Its optional `--previous-apk <path>` compares signing certificates for update compatibility. Your own signing key cannot reproduce the official certificate; the existing official key is kept private and is not included here.

### GitHub Actions

[Android build workflow](.github/workflows/android-build.yml) runs on pushes to `main` and manual dispatch. It installs the pinned Godot/templates, Java 17 and SDK 35, runs automated validation, exports a debug APK, verifies it and uploads an artifact.

Optional repository secrets for persistent signing:

- `ANDROID_DEBUG_KEYSTORE_BASE64`: base64-encoded keystore.
- `ANDROID_DEBUG_KEYSTORE_PASSWORD`: required when providing that keystore.
- `ANDROID_DEBUG_KEYSTORE_USER`: optional alias; the workflow uses the standard debug alias if omitted.

Without a persistent key, CI creates a temporary signing key with a generated password. That artifact is not guaranteed to update the official release or another CI run. Official signing secrets have not been bundled with the project; configuring a different key does not change the official release asset.

## Project layout and themes

- `scenes/`: application and gameplay entry scenes.
- `scripts/`: menus/settings, gameplay coordination, player/camera, consumption/growth, UI/diagnostics and world/theme rendering.
- `shaders/`: ground cutout, cavity, boundary concealment and object atlas sampling.
- `resources/themes/`: small JSON theme definitions; `resources/textures/<id>/`: atlas, metadata, floor and import settings.
- `tests/`: dependency-free gameplay, update and rendered theme/atlas checks.
- `tools/`: portable test runner and APK verifier.

To add a theme:

1. Supply a 512 × 512 floor and a 2048 × 1024 RGB albedo atlas/metadata in the existing 8 × 4 layout: 32 cells, 256 pixels each, 240-pixel content and eight-pixel extruded padding. Use metadata texel-center bounds; enable mipmaps and compatible VRAM compression.
2. Add `resources/themes/<id>.json` with stable ID/display name, floor/atlas/metadata resource paths and shape pools, or reference pools from the supplied metadata. Cylinder variants pair `side` and `cap`; alternatively define a shared `cylinder_cap`. Set `mirror_sphere_longitude` appropriately for the supplied spherical map.
3. Register the display name/configuration path in `EnvironmentThemes.REGISTERED`. Settings and Random include it automatically. Validate UVs, all presets, falling appearance, slot reassignment and resource cleanup; gameplay code needs no changes.

## Status and limitations

Matter Leak is actively developed and early-stage. v0.5.0 was manually tested and accepted; v0.5.1 adds six themes and passed targeted import, metadata, rendered theme and resource-lifecycle checks. Physical Android testing of the six new themes and update installation remains pending; there are no claimed sustained mobile FPS, thermal or battery benchmarks.

Known tradeoffs include synchronous map generation, chunk-level culling, approximate cavity/captured-body behavior and a stuck-object timeout. Source-texture repetition/seams, baked shading, spherical pole convergence and distant shimmer can be visible. Corrupted Memory's intentional checker artwork does not indicate a missing resource. Custom pathological generation configurations can retry recursively without a fixed retry budget; default maps are runtime-validated and sampled in regression tests.

## License and assets

The existing [MIT License](LICENSE) is preserved. See [asset provenance and limitations](docs/ASSETS.md) for AI-assisted textures and user-supplied processed packages. Complete upstream provenance and independent rights clearance have not been established; no additional third-party asset licenses were supplied. This repository does not claim exclusive ownership or independently verified clearance of all artwork.

Matter Leak is an independent project inspired by the general gameplay concepts of **Donut County** and **Hole.io**. It is not affiliated with their developers. Research Facility's visual direction references late-1990s industrial science games, including the original Half-Life; no affiliation is implied.
