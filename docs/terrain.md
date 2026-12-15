# M.A.D — Terrain design

> Status: **draft v0.1** (Dec 15, 2026). Extends GDD §7 and `campaign.md`. Built from Rob's terrain brainstorm with the coordinator, shaped by a creative-director pass and a game-dev scope check. Vehicles that sit on this terrain: [`vehicles.md`](vehicles.md).
> **(guess)** = Claude proposed it and Rob hasn't confirmed it. **Open** = needs Rob. Names are working names.

## 1. What we do better than classic artillery terrain
Classic Scorched Earth terrain is random sine hills: every map plays the same, and you can spawn on a cliff edge. Ours has four upgrades:

| Classic | M.A.D |
|---|---|
| Random hills | **Authored silhouettes + seed**: each mission has a designed shape, the seed varies the details (§5) |
| One kind of dirt | **Material strata**: soft, hard and bedrock layers that crater differently (§3) |
| Empty ground | **Story set pieces**: bunkers, radar dishes, crash sites you can blast for salvage or intel (§6) |
| Spawn anywhere | **Deploy pads**: flat, validated start positions; later a tactical choice (§7) |
| Flat backdrop | **Living 3D backdrop** that shows the story's progress (§4) |

## 2. Biomes per act (guess)
Each act gets one biome with its own **physics personality**, so a new act changes how you shoot, not just the colors.

| Act | Biome | Physics personality | Story job |
|---|---|---|---|
| 1 *Exercise* | **Nevada test range** (desert + salt flats) | Soft sand craters deep; salt-flat crust is hard and shallow; heat shimmer on the horizon | "Routine drills" at a real test range: firing points, target hulks, concrete pads |
| 2 *Escalation* | **Arctic early-warning station** | Snow craters huge but collapses into the hole (fills craters back in); ice is hard and slick (only matters if vehicles move, see GDD §16 Q2) | The war spreads; radar domes, buried listening posts, the crashed alien craft that starts the alien-tech arms race |
| 3 *Endgame* | **VIGIL's simulation** (wireframe grid) | Earlier battlefields **rebuilt by VIGIL** as glowing grid; sections glitch and regenerate between turns, always telegraphed one turn ahead | You're fighting inside the AI's war game; callbacks to Act 1 and 2 maps make the theme literal |

**Why Act 3 is a reskin (game-dev call):** the grid look is a shader over the same terrain mesh, and the maps are remixes of Act 1–2 silhouettes. That gives V1 three distinct-feeling acts for the art cost of **two biomes**, which matches the ROADMAP cut list ("extra biomes beyond 2").

**Post-V1 biomes:** coastal missile site (water line swallows shells: splash, no crater; cliffs that crumble) and urban blackout zone (buildings as destructible cover). **Flag & Teach:** buildings have overhangs and interiors, and our heightmap can't (D-007). Urban cover would be **destructible props** standing on the terrain, not terrain itself. Fine, just plan for it.

## 3. Material strata
The ground is layered, like a cutaway: topsoil (soft) over rock (hard) over bedrock (can't be dug through).

```
   soft sand  ░░░░░░░░░░░░░░░░░░░░░   craters deep, cheap to dig
   hard rock  ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓   craters shallow, diggers needed
   bedrock    █████████████████████   floor; nothing goes below
```

- **Gameplay:** crater radius scales by material (guess: soft ×1.4, hard ×0.6). Diggers and bunker busters matter more on hard ground; buried bunkers sit in rock.
- **Readability:** the cut face of the terrain shows the layers, so players can see what they're shooting into.
- **Tech (fits D-007 heightmap):** each column stores its surface height plus the depth of each layer boundary. No overhangs needed.
- **Snow collapse** = soft layer that slumps (angle-of-repose pass after a carve). Same pass gives Act 1 sand a little slump too.

## 4. Look: modern tech on simple, testable terrain (#1 Recommended)
Gameplay stays on the 2D heightmap (D-002, D-007), which is what's carved and unit-tested. The look is built from it:

1. **Extruded terrain mesh** with depth toward the camera: top surface, a cut front face showing strata, and a back edge. Built in **chunks** (guess: 32 columns each) so a crater only rebuilds the 1–3 chunks it touched.
2. **Cel shading + ink outlines.** Recommended: a screen-space edge-detection outline pass for terrain (it survives mesh rebuilds for free) and inverted-hull outlines on vehicles and props.
3. **Parallax 3D backdrop** in three depths: near set dressing (fences, pylons, rocks), mid landmarks (radar domes, hangars), far sky and mountains. Real 3D, so the chase cam gets genuine parallax.
4. **Forward+ extras** (D-006): volumetric fog for sandstorms and arctic haze, decals for scorch marks, GPU particles for debris and snow.
5. **The backdrop tells the story:** it reacts to campaign state. As DEFCON climbs, the sky shifts, distant contrails appear, VIGIL's server towers glow on the horizon. A wordless progress bar. (guess, cheap: swap backdrop variants per DEFCON band)

**Skip for now:** real-time global illumination (SDFGI). Expensive and not what a cel-shaded look needs; a good key light, rim light and fog do more.

## 5. Generation: authored silhouette + seed
1. **Silhouette template** (authored per mission, as a `.tres`): a few control points that set the shape, e.g. "two ridges and a valley", "plateau fortress", "canyon with a bridge".
2. **Seeded noise** on top for natural variety; the seed is stored so a mission replays identically.
3. **Strata** laid down by biome rules.
4. **Slots** placed from the template: set pieces and deploy pads.
5. **Validation pass** (rejects and reseeds, guess: up to 10 tries, then fall back to the authored shape with zero noise):
   - every deploy pad is flat and has its no-cliff buffer (§7);
   - **each pad can actually hit each enemy pad**: the CPU aimer test-fires in the sim (D-008) and must find at least one hitting shot;
   - Battle Mode only: opposing pads are within a height-difference cap so no one starts with a free high-ground win.

Campaign missions use authored templates; Battle/Party Mode can also use fully random templates with the same validation.

## 6. Story set pieces
Destructible props placed on terrain slots, each a data Resource with HP, a salvage or intel reward, and an objective tag (ties to `campaign.md` §6 objectives).

| Set piece | Biome | Gameplay |
|---|---|---|
| Radar dish | 1, 2 | Precision-strike target, or a collateral "must survive" |
| Buried bunker | 1, 2 | Sits in hard rock; needs digging or a bunker buster; revealed by terrain-scan intel |
| Target hulks / firing range | 1 | Tutorial targets; salvage |
| Crashed alien craft | 2 | Act 2 reveal; blast open for alien salvage that feeds R&D |
| Missile silo | 2, 3 | Boss/fortress objective; the M.A.D theme in a prop |
| Civilian structures | all | Collateral tracking for DEFCON and the restraint ending |

## 7. Seating vehicles: deploy pads
Rob's rule: nobody starts on a cliff, a slope or a lump. The fix is in the generator, not in luck.

```
             no-cliff buffer        pad        no-cliff buffer
          |<-------------->|<--------------->|<-------------->|
  ______/‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾[==== concrete ====]‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾\____
          gentle slopes only   flat, hard        gentle slopes only
```

- **Pad** = the vehicle's footprint plus a margin, flattened during generation, with a hard top layer so a single near-miss doesn't instantly undercut it. (guess)
- **No-cliff buffer** either side: slope limit (guess: under 20°) and no drop-off taller than about half a vehicle.
- **Diegetic look:** on the test range pads are concrete firing points; in the arctic, plowed and berm-lined; in the grid, glowing hex pads. They look *placed*, which is the point.
- **Pads are only protected at the start.** Once the shooting starts they carve like everything else; undercutting an enemy's pad is a real tactic (fall damage, GDD §6).
- **Later, a tactic:** in campaign Deployment (`campaign.md` §5) the player picks a pad: high ground, cover, close or far, each with visible pros and cons. "Deployment rights" intel unlocks extra pads.

## 8. Weather and time (mission modifiers)
These are the terrain-side faces of the campaign modifiers (`campaign.md` §6). Stack 0–2 per mission.

| Modifier | Effect | Biome fit |
|---|---|---|
| Sandstorm | Gusty wind that changes mid-flight (guess); fog cuts visibility | 1 |
| Night op | Short visibility; muzzle flash and flares light the terrain | all |
| Whiteout | Far terrain hidden until a flare or drone spots it | 2 |
| Grid glitch | Marked strips regenerate between turns | 3 |
| Unstable ground | Extra slump after every carve | 1, 2 |

## 9. Scope (game-dev check)
- **Vertical slice:** one biome (Nevada test range), one material (soft) plus bedrock floor, chunked mesh with cel shading and outlines, a simple two-layer backdrop, deploy pads with validation, vehicles settling on slopes. One authored silhouette plus seed.
- **Phase 3:** strata (soft/hard), slump pass, set pieces with HP.
- **Phase 4 (campaign):** silhouette templates per mission, DEFCON backdrop variants, modifiers.
- **Phase 6:** arctic biome, simulation-grid reskin.
- **Cut first:** DEFCON backdrop variants → slump pass → grid glitch (keep the static grid look).

> **↪ Handoff → Game Dev (Phase 2/3):** keep the terrain sim able to carry per-column layer depths without a rewrite; the grey-box `TerrainHeightmap` only stores heights today, which is fine for the slice. The validation pass reuses `cpu_aimer`, so keep it callable without scene nodes (D-008).

## 10. Open questions for Rob
1. **Biome lineup:** Nevada (Act 1), Arctic (Act 2), VIGIL grid (Act 3), with coastal and urban after V1. Good, or swap one in?
2. **Act 3 as a grid remix** of earlier maps (cheap, on-theme) or a fully new final biome (more art)? Recommendation: remix.
3. **Pad choice in Battle Mode:** random validated pads (recommended) or players pick in turn order?
4. **Movement** (GDD §16 Q2) changes how much ice and slopes matter; see `vehicles.md` §6.
