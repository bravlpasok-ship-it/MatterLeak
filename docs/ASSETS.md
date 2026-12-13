# Asset provenance

## Project license

The repository retains its existing MIT license, attributed to Matter Leak contributors. See [LICENSE](../LICENSE). No separate asset-specific third-party license files were supplied with the texture packages. This record documents what is known; it does not certify exclusive ownership, copyright clearance or rights in any unknown upstream source.

## Textures included in this release

| Assets | Recorded origin and processing |
|---|---|
| Research Facility floor | Derived during AI-assisted development from a supplied concrete preview. Image generation/editing removed its frame/dividers and produced a repeating square; Godot resized it to 512 × 512. |
| Research Facility object atlas | Supplied as a finalized 2048 × 1024 atlas and JSON metadata. Metadata describes cropped/resized original swatches and padding; the supplied files were integrated unchanged. Complete generation history is unavailable. |
| Suburban Town | Supplied floor, atlas and metadata package, integrated unchanged. Metadata describes flat periodic sphere/cylinder maps and edge-blended floor/gutters. |
| Candy Kingdom, Nuclear Bunker, Rust Valley, Corrupted Memory, Liminal Space, Cat Paradise | Six supplied three-file packages, integrated unchanged. Metadata describes cropped/repacked preview swatches, approximate spherical unprojection and flattened cylinder maps, edge-blended floors and extruded gutters. |

AI-generated and subsequently processed texture work forms part of the recorded development process. Exact models, prompts, upstream preview provenance and all intermediate files are not completely recorded in the public project. Supplied metadata notes are retained alongside each atlas, including limitations of approximate mappings and mip padding. They are not independent evidence of third-party rights clearance.

All released environment images are albedo textures. No normal maps, displacement maps, additional material layers or third-party runtime rendering libraries are used. Godot generates compressed GPU resources at import; those caches are not authored source assets.

## Other visual material

The simple project icon is included as SVG source. Geometry is generated from Godot primitives rather than imported model packs. Public documentation screenshots are captured from the actual v0.5.1 gameplay scene using the desktop Compatibility renderer; they are not promotional concept art or physical Android screenshots.

Game and visual inspirations do not imply affiliation or permission to reuse proprietary game assets. No proprietary Donut County, Hole.io or Half-Life asset pack was intentionally imported in this implementation. Complete independent provenance verification of every supplied preview is outside the available record.

Future asset contributions should include the source/provenance, applicable license and any required attribution, and distinguish AI-generated or processed work clearly.
