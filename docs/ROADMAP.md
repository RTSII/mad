# M.A.D — Roadmap

> No deadline; quality first. Each phase ends with a playable build and a short review before the next starts. Phases are scoped by **exit criteria**, not dates.

## Phase 0 — Foundations (now)
- [x] Repo skeleton, docs, .gitignore / .gitattributes (LFS-ready)
- [ ] Private GitHub repo, push `main`, branch protection on `main`
- [ ] Install Godot 4.8 stable, open project, commit the files the editor generates
- [ ] Install Git LFS on Cube
- [x] GdUnit4 6.2.3 vendored in `addons/gdUnit4` (tests)
- [ ] Verify + install Phantom Camera (cameras); decide on a Godot MCP server
- [x] CI: GitHub Actions (`.github/workflows/ci.yml`): headless import + GdUnit4 tests + Windows export check on every PR and on `main`
**Exit:** empty project opens, one passing test runs in CI.

## Phase 1 — Tech spikes (prove the risky parts first)
Throwaway-quality code, each in its own branch, to answer one question each:
1. **Carvable terrain:** 2D gameplay terrain → 3D mesh, carve a crater and rebuild the mesh within one frame budget.
2. **Projectile sim:** fixed-step trajectory with wind, deterministic (same inputs → same landing spot).
3. **Look test:** one tank + terrain chunk with toon shading and outlines at 60 fps on Cube.
4. **Cameras:** side view → chase cam → back, skippable.
5. **Grey-box fun test:** boxes and flat colors only, 2 tanks, 3 weapons, keyboard hot-seat. Is aiming and landing a hit fun with zero art?
6. **Initiative fun test** (after the grey-box PR merges): round-robin vs weight-based initiative toggle, turn timer, Readiness rail, one timed reaction (Bulwark), foam berm, chambering. Plan and pass criteria: `combat.md` §13.
Progress:
- [x] Grey-box v0 (P1 vs CPU): heightmap terrain with craters, angle/power aiming, gravity + wind shells (fixed-step, deterministic), blast damage, basic CPU that test-fires in the sim. Rules in `game/core`, `game/match`, `game/ai`, display in `game/main/prototype.gd`; unit tests in `tests/unit`. Covers spikes 2 and part of 1 and 5.
- [x] Grey-box v0.1 (Rob's first playtest): bold trail, aim assist landing zone (D-011), wind gauge + streaks, big aim HUD, tap/hold aiming, CPU walks its shots in, opens maximized.
- [x] Grey-box v0.2: animated tracer aim preview from the barrel + pulsing landing zone, FULL/PARTIAL/OFF assist, shot trail fades after impact.
- [x] Grey-box v0.3: sonar-style landing zone clipped to the dirt, target marker removed, "Skunkworks Sonar" aim palette.
- [x] Grey-box v0.4: "Danger" palette (red core, amber splash; radar-green runner-up on F2), CPU tank violet, dynamic camera framing, 2.5D tilt + parallax + sky gradient + UI shadows. Palette is provisional until Rob picks.
- [x] Initiative spike built (spike 6, stacked on the grey-box PR): Readiness clock with tie-break + 2-in-a-row cap, light/standard/heavy shells, chambering (+15 to swap), foam berm, 20 s timer (expiry = pass), penalty-free pause, Readiness rail with ghost chip, base-tier Threat Card over each tank, Bulwark with threat slow-mo, CPU weight choice + reaction rolls, M toggles round-robin/initiative, per-round metrics to `user://initiative_metrics.csv`. Playtest vs `combat.md` §13 pass criteria still open (Rob's hand-check).
- [ ] Grey-box v1: 3 weapons, keyboard hot-seat for 2 humans, fall damage, 3D terrain carve within frame budget.

**Exit:** the grey-box test is fun with two people in the room, and each spike answers its question; decisions logged in `decisions.md`.

## Phase 2 — Vertical slice
One map (Nevada test range, guess), one vehicle (Warden, guess; see `vehicles.md`), ~5 weapons, deploy pads + slope settle (`terrain.md` §7), P1 vs CPU (one difficulty), side cam + chase cam, damage/HP, win/lose, basic comic hit pop-ups.
Proves the core shot loop first. Campaign framing is kept light here: one mission wrapper (briefing text + objective + win/lose) so the slice already feels like the start of the campaign, not a disconnected demo.
**Exit:** a stranger can play a full round without help and wants a second one.

## Phase 3 — Core game
Match cash + shop between rounds, sell-back, recon flyover, defenses (shield + one interceptor; reactions, fortify and Threat Card tiers per `combat.md` §12), CPU difficulty tiers, CPU fast-forward, CPU-vs-CPU sim mode.

## Phase 4 — Campaign foundation (lead mode, D-010)
Campaign structure design pass (story outline, mission map, how runs vary; draft in `docs/campaign.md`), mission/objective system, first chapter of missions with distinct objectives and modifiers, permanent XP/unlocks tied to campaign progress.

## Phase 5 — Battle / Party Mode (local multiplayer)
Lobby with Human/CPU/Off slots, 2 humans hot-seat on controllers, then up to 4. Controller assignment screen. Reuses campaign content.

## Phase 6 — Content and replayability
More tanks/weapons/defenses, more maps/biomes, further campaign chapters, replay hooks (variants, difficulty tiers, challenges).

## Phase 7 — Polish and V1 release
Audio, menus, settings, accessibility, performance pass, Windows build. (Web build deferred, D-006.)

## Cut list (what goes first if things drag)
1. Browser build · 2. Blitz real-time mode (`combat.md` §10) · 3. 6-player lobby (4 is plenty) · 4. Recon flyover on later turns · 5. Drones and decoys (keep shield + interceptor) · 6. Extra biomes beyond 2 · 7. Party Mode beyond 2 players. Campaign is the lead mode (D-010): trim its chapter count before cutting it.

## Risk register
| Risk | Why it bites | Mitigation |
|---|---|---|
| Carvable 3D terrain | Hardest tech; can eat months | Spike first; heightmap before mask |
| Turn pacing with cameras | 4 players × slow cams = boring | Pacing budget in GDD §5; skip everything |
| Defenses cause stalemates | Shoot, blocked, repeat | Add after the loop is fun; counters per defense |
| Content before fun | Art for a loop that gets redesigned | Grey-box test gates all art beyond the look test |
| Scope (campaign + meta + 4P) | Solo dev, big feature list | Phase exits + cut list above |
| LFS storage quota | GitHub free LFS quota is small | Keep huge source files (e.g. multi-GB .blend) out or archived; check quota before big art pushes |
| Never testing with outsiders | Dev knows the controls too well | Stranger playtest is the slice exit |

## After V1
iOS (touch controls redesign), possibly online play.
