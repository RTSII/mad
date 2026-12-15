# M.A.D — Game Design Document

> Status: **living draft v0.2** (Dec 15, 2026). Facts come from Rob unless marked **(guess)**, which means Claude proposed it and Rob hasn't confirmed it. Change this doc by PR; record big calls in `decisions.md`.

## 1. Pitch
A modern take on Scorched Earth / Tank Wars: turn-based artillery duels on carvable terrain, rendered in stylized 3D, where cutting-edge real military tech (Area 51 / Skunkworks) collides with alien and AI weapons. Every shot is a little cinematic, every hit gets a comic-book pop.

## 2. Design pillars (guess, for Rob to edit)
1. **Readable skill.** Angle, power and wind are predictable. A miss should always feel like *your* miss.
2. **Every shot is a show.** Chase cam, impact hit-stop, bold comic text. But the show never slows the game down: everything is skippable.
3. **Couch chaos.** Built for 2 to 4 people on one screen with controllers, plus a solid CPU for solo play.
4. **Plausible-then-alien.** Weapons start grounded in real experimental tech and escalate into alien/AI weirdness.

## 3. Platform and tech
- Engine: **Godot 4** (4.8 stable at time of writing), GDScript.
- V1: Windows desktop on the **Forward+** renderer (D-006). Browser export deferred (it needs the Compatibility renderer). iOS after V1 (Mobile renderer).
- **2.5D**: full 3D rendering; gameplay is locked to a 2D vertical plane (X = across, Y = up).

## 4. Core loop
- **Turn:** pick weapon → set angle and power (optional: move with limited fuel, guess) → fire → chase cam → impact → damage, terrain carve, gravity settle → next player.
- **Turn order is weight-based initiative, not round-robin** (D-012, Rob agreed): every action costs time on a Readiness timeline, heavy shots cost more, a turn timer keeps it brisk, and defenders react on the enemy's turn. Full combat flow, active defense, fortifying, enemy Threat Card and level events: **[`docs/combat.md`](combat.md)** (draft).
- **Round:** play turns until one tank (or team) is left.
- **Match:** N rounds (guess: 3 to 10, set in lobby). Shop between rounds.
- **Meta:** permanent XP and unlocks across matches (see §10).

## 5. Cameras
- **Side view (aiming):** default view; framed on the active tank with enough of the arc visible. (Guess: orthographic-feel via a long-lens perspective camera so 3D depth still reads.)
- **Chase cam:** rides just behind/above the shell in flight, cuts back to side view on impact. Skippable (instant resolve).
- **Recon flyover:** at round start, a fast sweep from the player tank across the terrain, ending on a framed shot of all enemies with comic labels (distance, HP, wind). On later turns, a short pan only if terrain changed a lot. Always skippable.
- **Pacing budget (guess):** target ≤ 8 s for a typical human turn's camera work and ≤ 2 s for a fast-forwarded CPU turn. With 4 players this is what keeps rounds from dragging.

## 6. Physics ("arcade-real")
- Predictable gravity, wind (changes per turn, guess) and momentum. No full rigid-body sim.
- Projectiles are simulated by our own fixed-step code, not Godot physics bodies, so the CPU can preview shots and results are reproducible. (guess, strongly recommended)
- Weapons may bend the rules (homing, gravity wells, phasing through terrain).
- Tanks fall when the ground under them is carved away; fall damage (guess, a Scorched Earth staple).

## 7. Terrain
- Custom-built, carvable, **no 3D terrain addons**.
- Gameplay truth is 2D (guess: a heightmap column array or 2D mask/SDF on the gameplay plane); the 3D look is generated from it (extruded mesh with depth, stylized backdrop behind). Recommended start: heightmap columns, which make dirt collapse and tank falling trivial; switch to a mask only if overhangs/tunnels prove essential (D-007).
- Biomes, material strata, generation, deploy pads, set pieces and weather: **[`docs/terrain.md`](terrain.md)** (draft). Proposed V1 biomes: Nevada test range (Act 1), arctic early-warning station (Act 2), VIGIL's simulation grid as a reskin (Act 3).

## 8. Vehicles (was "Tanks")
- Not just tanks: every platform fires the same ammo and differs by one verb. Roster, staged reveal and seating: **[`docs/vehicles.md`](vehicles.md)** (draft). Proposed starter: the Warden, a compact tracked artillery carrier.
- Stats: HP, armor, fuel (move), shield slot, inventory.
- Vertical slice: one vehicle (Warden, guess). V1: about 4 (guess), unlocked through campaign story beats.

## 9. Weapons and defenses
**Theme:** real experimental tech → alien/AI tech. **Not** steampunk, cyberpunk or Mad Max.

Vertical-slice set of ~5 (all guesses, to cover different skills):
| Weapon | Role |
|---|---|
| Standard HE shell | Baseline, teaches the arc |
| Cluster / MIRV | Splits at apex, area denial |
| Digger / bunker buster | Carves terrain, buries or drops tanks |
| Railgun slug | Fast, flat-ish, low wind effect, small blast |
| Graviton well (alien) | Pulls shells and tanks, bends the rules |

**Defenses** (detailed in [`combat.md`](combat.md) §3 and §5: timed reactions, point-defense, fortify and rebuild, with a counter for each; build after the core loop is fun; highest balance risk): energy shields, point-defense / iron-dome interceptor, drones (guess: one-shot interceptor or spotter), decoys, terrain builders. Defenses are what make this feel modern rather than a remake; they need careful counterplay so turns don't become "shoot, blocked, repeat".

## 10. Modes, players and progression
Two modes (D-010):
- **Campaign (lead mode, main dev focus).** Our own story, theme and style; missions with real variety (objectives, terrain, enemy loadouts, modifiers) so it stays fun and functional on every run; and reasons to replay (branching or randomized missions, difficulty tiers, unlocks). This is where M.A.D's identity is built. Structure (mission map, story beats, how runs vary) is designed after the grey-box loop is proven fun. **Campaign design draft: [`docs/campaign.md`](campaign.md)** (War Room + DEFCON, intel-point recon, objectives and modifiers, story spine).
- **Battle Mode / Party Mode.** Local multiplayer skirmishes using the same rules and content: lobby slots, hot-seat turns, CPU fill-ins.

- **Lobby:** slots, each Human / CPU / Off. 2 to 4 slots in V1 (guess; 6 was floated earlier). Initiative turn order (D-012, `combat.md` §2); optional real-time Blitz later (`combat.md` §10).
- **Priority:** P1 vs CPU first → 2 humans hot-seat → up to 4.
- **Input:** physical controllers per human (one pad each), keyboard/mouse for P1.
- **CPU:** difficulty tiers; fast-forward / skip for CPU turns; CPU-vs-CPU sim toggle for testing and balance.
- **Match cash:** resets every match. Earned by damage, kills, survival, plus a small comeback bonus (not winner-take-all). Spent in the shop between rounds; sell-back at ~50%.
- **Permanent progression:** XP and unlocks that carry over (tanks, perks, new items added to the shop catalog), tiered by campaign stage / difficulty / story.

## 11. Art direction
- Modern stylized 3D, cel/toon shading with crisp outline shaders. No pixel art, no halos, smooth 60 fps motion.
- Accent UI: bold comic style inspired by Jet Set Radio, fighting-game combo pop-ups, Borderlands and BioShock color. Vector/SVG UI.
- Tools: Blender, Inkscape/Affinity, Krita.

## 12. UI / feedback
- Hit pop-ups ("DIRECT HIT", "x3 COMBO", "OVERKILL"), damage numbers, big wind arrow (length and colour = strength) plus drifting sky streaks.
- Bold, outlined shell trail that stays on screen until the next shot. Readable aim panel: angle as elevation + direction, power bar, last shot's settings.
- **Aim assist (D-011):** animated tracer dashes flowing from the barrel along the predicted path, a lead round whose landing sends a sonar ping through the predicted landing zone. The zone is the blast circle drawn flat on the terrain face and clipped to the dirt (exactly what gets carved): strong core, faint splash, pale rims. Modes FULL / PARTIAL / OFF; FULL by default while prototyping, to be limited before the slice.
- The real shot's trail stays ~1.5 s after impact then fades, so old shots never clutter the next turn.
- Juice: hit-stop, screen shake (with an accessibility toggle), impact flashes.

### Aim-preview palette "Danger" (Rob, Dec 15; replaces "Skunkworks Sonar")
Red means danger, so red is reserved for aim/impact UI. Final tanks won't be solid colours; in the grey-box the CPU tank is violet so red stays free.
| Element (priority) | #1 Danger | Runner-up: Radar |
|---|---|---|
| Core impact (1) | Red `#FF2D1F` | Kelly green `#1FA84A` |
| Splash zone (2) | Amber `#FFA21F`, faint | Amber-yellow `#F2C200`, faint |
| Rims + sonar ping | Warm cream `#FFE3A3` | Mint `#C8FFD0` |
| Tracer dashes | Red `#FF3B30` + ink outline | Green `#2ECC71` + ink outline |
| Lead round | Hot white-yellow `#FFF2B0` | Pale mint `#EAFFEA` |
| Real shot trail | Yellow, outline in shooter's team colour | same |
F2 cycles palettes in debug builds for review. Flag: red/green colour-blind pairs still need an accessibility palette option.

### Camera framing and depth (grey-box)
- Dynamic orthographic camera frames every live tank plus the predicted landing point and arc apex (or the shell in flight), never closer than 90 m across, smoothed. Ground line sits just above the aim panel.
- Camera tilted 12° down so the terrain's sunlit top lip shows; terrain front face darkens with depth; sky gradient; two hazy parallax hill layers; UI panels and text get drop shadows.
- This is grey-box depth only. Real depth (cel shading, outlines, lighting, atmospheric perspective, 3D props) comes with the Phase 1 look test.

## 13. Audio
TBD. Only licensed or self-made music/SFX; keep a `CREDITS.md` with the license of every bought or free asset from day one.

## 14. Technical shape (proposed, from mentor review)
- **Simulation and presentation are split.** The rules of the game (terrain grid, trajectories, damage, turn order, economy) live in plain GDScript classes with no scene nodes. The 3D scene, cameras and UI only *watch* that state and animate it. This one call makes four features cheap: CPU aiming (it test-fires shots in the sim), fast-forward/skip (run the sim, skip the show), CPU-vs-CPU balance runs (headless, thousands of rounds), and unit tests. See D-008.
- **Data-driven content.** Each weapon, tank, defense and shop item is a Godot `Resource` (.tres) with its numbers exposed, so balance changes are data edits, not code edits.
- **Turn state machine:** Lobby → RoundStart (recon) → Aim → Flight → Resolve (damage, carve, settle) → NextTurn / RoundEnd → Shop.
- **Input:** each human slot is bound to one device in the lobby (pad ID or keyboard). Actions are read per slot, never "any device".
- **CPU:** sample angle/power with the sim, pick the best hit, then add aim error by difficulty. Wind reading and weapon choice get smarter per tier.
- **Determinism:** reproducible on the same build and machine (enough for tests and CPU previews). Cross-machine determinism is *not* promised; it only matters if we add online play or replays.
- **Vector UI pitfall:** Godot rasterizes SVGs at import, so they are not truly vector at runtime. Import UI art at 2x or higher (or the target resolution) and test at 1080p and 4K.

## 15. Out of scope for V1

Online multiplayer, iOS, level editor, mod support.

## 16. Open questions for Rob
1. ~~Party game or campaign?~~ Answered: both, campaign leads (D-010).
2. Can tanks move (fuel), or are they fixed like classic Scorched Earth?
3. Max players in V1: 4, or keep 6 in mind?
4. ~~Is browser a real V1 target?~~ Answered: no, desktop-first on Forward+ (D-006).
5. Hobby, portfolio, or commercial (Steam) someday? Changes how strict we are about asset licenses and polish.
6. Roughly how many hours a week? (Only for sizing phases, not a deadline.)
7. Art: all made by you, bought packs for placeholders, or AI-assisted? (Licensing and style consistency.)
