# M.A.D — Roadmap

> No deadline; quality first. Each phase ends with a playable build and a short review before the next starts. Phases are scoped by **exit criteria**, not dates.

## Phase 0 — Foundations (now)
- [x] Repo skeleton, docs, .gitignore / .gitattributes (LFS-ready)
- [ ] Private GitHub repo, push `main`, branch protection on `main`
- [ ] Install Godot 4.8 stable, open project, commit the files the editor generates
- [ ] Install Git LFS on Cube
- [ ] Verify + install add-ons: GdUnit4 (tests), Phantom Camera (cameras); decide on a Godot MCP server
- [ ] CI: GitHub Actions running GdUnit4 headless on every PR (first build step; code PRs can't merge until this exists, see `docs/workflow.md`)
**Exit:** empty project opens, one passing test runs in CI.

## Phase 1 — Tech spikes (prove the risky parts first)
Throwaway-quality code, each in its own branch, to answer one question each:
1. **Carvable terrain:** 2D gameplay terrain → 3D mesh, carve a crater and rebuild the mesh within one frame budget.
2. **Projectile sim:** fixed-step trajectory with wind, deterministic (same inputs → same landing spot).
3. **Look test:** one tank + terrain chunk with toon shading and outlines at 60 fps on Cube.
4. **Cameras:** side view → chase cam → back, skippable.
5. **Grey-box fun test:** boxes and flat colors only, 2 tanks, 3 weapons, keyboard hot-seat. Is aiming and landing a hit fun with zero art?
**Exit:** the grey-box test is fun with two people in the room, and each spike answers its question; decisions logged in `decisions.md`.

## Phase 2 — Vertical slice
One map, one tank, ~5 weapons, P1 vs CPU (one difficulty), side cam + chase cam, damage/HP, win/lose, basic comic hit pop-ups.
**Exit:** a stranger can play a full round without help and wants a second one.

## Phase 3 — Core game
Match cash + shop between rounds, sell-back, recon flyover, defenses (shield + one interceptor), CPU difficulty tiers, CPU fast-forward, CPU-vs-CPU sim mode.

## Phase 4 — Local multiplayer
Lobby with Human/CPU/Off slots, 2 humans hot-seat on controllers, then up to 4. Controller assignment screen.

## Phase 5 — Progression and content
Permanent XP/unlocks, more tanks/weapons/defenses, more maps/biomes, campaign or party structure (pending decision).

## Phase 6 — Polish and V1 release
Audio, menus, settings, accessibility, performance pass, Windows build, (maybe) web build.

## Cut list (what goes first if things drag)
1. Browser build · 2. 6-player lobby (4 is plenty) · 3. Recon flyover on later turns · 4. Drones and decoys (keep shield + interceptor) · 5. Story campaign (fall back to party mode + unlock ladder) · 6. Extra biomes beyond 2.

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
