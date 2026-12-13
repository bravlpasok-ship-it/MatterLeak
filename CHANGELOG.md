# Changelog

## 0.5.1 — 2026-12-13

- Initial public GitHub release; existing v0.5.1 APK reused. Public documentation and sanitized source distribution added; application version and runtime implementation unchanged.

- Add Candy Kingdom, Nuclear Bunker, Rust Valley, Corrupted Memory, Liminal Space and Cat Paradise using supplied floor/atlas/metadata packages. Existing selector and equal-probability Random pool now include eight themes; no gameplay or rendering-system changes. Corrupted Memory remains static albedo artwork only.
- v0.5.0 manually tested and accepted by user without reported issues. Android versionCode 11; existing package/signing preserved.

## 0.5.0 — 2026-12-13

- Add data-driven Research Facility/Suburban Town themes and supplied pastel atlas/asphalt floor. Preserve existing mapping, MultiMeshes and gameplay; load only the active level’s textures.
- Persistent Environment Theme selector: fixed themes or Random, applied on the next map. Random avoids immediate repeats; pause-menu changes preserve progress. Android versionCode 10, unchanged package/signing.

## 0.4.2 — 2026-12-13

- Remove radius and movement-speed ceilings; retain cube-root volume growth, smooth interpolation and 4.0/0.3 movement scaling. Remove obsolete cap settings.
- Reserve map clearance using each level’s total-volume radius; camera far plane expands with larger zoom distances. Textures, scoring, consumption and progression preserved. Android versionCode 9, same package/signing.

## 0.4.1 — 2026-12-13

- Research Facility object atlas: shape-specific visual pools, spherical/cylindrical mapping, separate metal caps and repeated pillar surfaces. Shared materials and existing spatial MultiMeshes retain variants through falling/slot swaps; gameplay RNG and accepted floor remain unchanged.
- Android versionCode 8, existing package/signing retained.

## 0.4.0 — 2026-12-13

- Visual Stage 1: Research Facility concrete floor albedo, 512², mipmapped repeat sampling in world XZ, configurable texture and 5-unit period; replaces decorative grid. Lighting, rim/cavity/boundary concealment and gameplay preserved.
- Android code 7; package/signing continuity preserved. Theme management and texturing other geometry remain out of scope.

## 0.3.2 — 2026-12-13

- Extend existing visual boundary strips below the flat terrain to conceal the hole cavity at edges/corners; a shared shader removes inward submerged faces. Rim tops, movement bounds and consumption physics are unchanged; no extra draw calls or colliders. Android version code 6.

## 0.3.1 — 2026-12-13

- Movement defaults: base 4.0, radius exponent 0.3, absolute cap 15.0; all remain configurable.
- FPS follows the diagnostics toggle. Removed the progress bar/percentage, compacted the footer and clarified score labels.
- Movement instructions permanently hide after the first successful level; the completion flag is saved locally. Android version code 5.

## 0.3.0 — 2026-12-13

- Runtime random 120 × 120 maps with 360 balanced primitives, randomized types/sizes/colors and validated placement/growth progression.
- Unlimited sequential levels, level/run scores and completion actions: Continue, Start Over, Main Menu. Each level resets the hole and releases the previous world before loading.
- Android version code 4; existing mechanics, graphics presets and offline pipeline retained.

## 0.2.1 — 2026-12-13

- High: 4096 shadow atlas and Compatibility soft-high filtering; Low/Medium unchanged.
- Base speed 5.0, sublinear radius exponent 0.5, upper limit 10.0; all three configurable in GameConfig. Acceleration, braking and input smoothing unchanged.
- Android-only distribution retained, version code 3. Existing gameplay systems and offline behavior preserved.

## 0.2.0 — 2026-12-13

- Added a launch menu with Play, Settings and Exit; no gameplay world is loaded before Play.
- Added saved Low/Medium/High presets, 30/60 FPS cap, touch sensitivity and optional two-Hz diagnostics.
- Batched supported primitive visuals with three shared meshes and spatial MultiMeshes; retained normal rigid-body visuals while falling.
- Froze supported bodies until capture, removed unnecessary CCD/object contacts, reduced idle queries and HUD work, and kept physics at 60 Hz.
- Reduced speed from 8.5 to 5.5, added independent acceleration/deceleration and direction smoothing, and interpolated camera/hole rendering.
- Extended pause with settings, main-menu return, exit confirmation and Android Back routing; safely unload scenes after input dispatch.
- Preserved map generation, growth, score, size progression, opening shaders, package ID, minimum SDK and both ARM architectures.
- Updated Android version code to 2, APK/artifact naming to v0.2.0, and optional persistent CI debug-key configuration.
- Added regression/lifecycle/settings/rendering tests, raw desktop probes, performance rationale and a physical-device test procedure. Android performance targets remain unverified.


## 0.1.0 â€” 2026-12-13

- Initial original offline Android/desktop sandbox using Godot 4.5.1 stable and Compatibility rendering.
- Seeded 180-object map with six size tiers, five primitive types, non-overlapping spawn packing and an accessible starter cluster.
- Accelerated hole movement, bounds, keyboard/mouse/touch input, volume-based growth and smooth fixed-angle camera follow/zoom.
- Shader-cut terrain opening with a fixed shaded cavity; per-body support removal, visible gravity/rotation, stuck timeout and duplicate reward protection.
- Score, radius, collection/progress and FPS HUD; touchscreen pause/resume/restart and completion screen.
- Dependency-free integration tests, graphical input smoke test and binary APK validation.
- GitHub Actions debug APK pipeline with pinned matching templates, Java/SDK installation, temporary signing and permission/architecture checks.
- Documentation, configuration resource, manual Android checklist and original vector icon.
