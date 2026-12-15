# Decisions log

Short records of calls that would be expensive to change. Newest at the bottom. Format: **ID — title** · date · status, then why, and what we gave up.

**D-001 — Godot 4 + GDScript** · 2026-12-14 · accepted
Free, open source, light, good 3D for stylized art, fast iteration. Gave up: Unreal/Unity asset stores and marketing reach. GDScript over C#: simpler, and C# can't export to web.

**D-002 — 2.5D: 3D render, 2D gameplay plane** · 2026-12-14 · accepted
Keeps artillery math simple and readable while allowing modern visuals and cinematic cameras.

**D-003 — Custom carvable terrain, no 3D terrain add-ons** · 2026-12-14 · accepted
Terrain is the heart of the game; add-ons are built for walkable landscapes, not destructible 2D-plane gameplay.

**D-004 — Own projectile simulation, not rigid-body physics** · 2026-12-14 · accepted (Rob: "arcade-real")
Predictable, previewable by the CPU, reproducible.

**D-005 — Workflow: GitHub repo is the source of truth** · 2026-12-15 · accepted
Branch + PR per task, merge only on Rob's OK after CI passes. Local folder `M.A.D` on Cube is a clone with one writer at a time.

**D-006 — Renderer** · open
Forward+ looks best on desktop. Web export only supports the Compatibility renderer (per Godot's stable docs; re-check at decision time), and iOS uses Mobile. Options: (a) desktop-first on Forward+, drop or delay web; (b) build on Compatibility from day one so web works. Needs Rob's call before the look test in Phase 1.

**D-007 — Terrain data model** · open
Heightmap columns (simple, fast, no overhangs) vs 2D mask/SDF (overhangs, tunnels, more work). Recommendation: start with heightmap; decide for good after the terrain spike.

**D-008 — Simulation separate from presentation** · proposed (mentor review)
Game rules in node-free GDScript; scenes only display state. Enables CPU shot previews, fast-forward, headless CPU-vs-CPU runs, and unit tests. Cost: a bit more structure up front than "put logic on the tank node".
