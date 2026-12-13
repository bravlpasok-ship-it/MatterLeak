# Public release validation — v0.5.1

## Release binary

The initial public release reuses the previously exported v0.5.1 development/debug APK. Publication changes documentation, ignore rules and CI credential handling only; runtime source, scenes, configuration, textures and shaders remain unchanged. No new game build or version increment is required.

Verified metadata: version0.5.1, Android versionCode11, package `org.matterleak.prototype`, minimum API26/target35, OpenGL ES3.0, landscape, ARM64 and ARMv7. The APK requests zero Android permissions. APK signature and ZIP CRC checks pass; certificate SHA-256 matches the earlier official v0.5.0 build:

`a59fb457c411efe0de62f0e21617cbd267b844b76a0d3fbd634d009300660d12`

The certificate fingerprint is public verification information; the private key and signing credentials are excluded. Physical update-install and retained settings on a device have not been tested here.

## Existing executed validation

- v0.5.1:111 theme checks passed, zero failures. Six supplied packages validated for PNG dimensions/RGB,32-region metadata/UV consistency and shape/cap references. All eight themes loaded across fixed-theme maps and all presets; persistence/default/invalid-ID behavior, pause preference changes, falling appearance, slot swaps and transitions passed.
- An800-selection Random sample visited all themes with no immediate repeats. The unchanged code chooses uniformly among eligible theme IDs; the sample is not a proof of probability.
- Eighteen rendered showcases covered six new themes × three graphics presets; the selector and representative mappings were reviewed. Previous atlas/floor WeakRefs cleared through eight transitions, resource monitor counts stayed bounded and all theme texture cache entries cleared after unloading.
- Prior v0.5.0:38 theme checks,32 gameplay checks and58 rendered update checks passed. v0.5.0 was manually tested and accepted. The v0.5.1 update intentionally did not repeat full gameplay suites or profiling because it added data/assets only.
- Earlier uncapped-growth checks covered natural radius beyond7.5, a synthetic speed above15 units/s,50 seeded clearable maps, physical full-map clear/exact scoring and level transitions. No replacement growth/speed caps were added.

These are development checks, not a guarantee on every Android device. The initial publication performs security/source/archive/APK checks; hosted Actions results are reported by the workflow status rather than assumed in advance.

## Known limits and further testing

The six added themes still need physical Android appearance, seam/pole, update-install, offline/preferences, sustained FPS/thermal/battery and repeated-transition testing. No current per-device benchmark is claimed. The default graphics setting is Low/30FPS; selecting a cap does not establish that a device can sustain it.

Source artwork may show repetition/joins, baked shading or spherical pole artifacts; mip limits can shimmer at distance. Corrupted Memory's checker/glitch artwork is deliberate and static. Map generation is synchronous; pathological custom generation settings can recursively retry without a fixed retry budget. Chunk culling, approximate captured-body carrying and a stuck-consumption timeout remain intentional implementation tradeoffs.

Run portable checks using the commands in [README](../README.md). Two GPU-dependent assertions are explicitly skipped by headless Dummy and require a real Compatibility display. Physical Android checks and hosted CI runs must be distinguished from local headless/rendered results.

## Hosted runner compatibility follow-up

The first hosted run of the release commit failed before project validation: `android-actions/setup-android@v3` defaults to installing the retired Android SDK `tools` package. A publication-only follow-up on `main` explicitly requests `platform-tools`; the existing SDK35 installation step is retained. Runtime source/version and the published APK are unchanged.

The `v0.5.1` tag and uploaded source archive intentionally remain tied to the original release commit. If reusing that archive's workflow, apply the same `packages: platform-tools` input or take the workflow from `main`. Manual Godot export instructions are unaffected. The current Actions badge links to the latest hosted result; no earlier failed run is reported as a pass.
