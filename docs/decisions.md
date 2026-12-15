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
Branch + PR per task. Merge policy superseded by D-009. Local folder `M.A.D` on Cube is a clone with one writer at a time.

**D-006 — Renderer: desktop-first on Forward+** · 2026-12-15 · accepted (Rob)
Forward+ gives the best look on Windows desktop, which is the V1 target. Web export only supports the Compatibility renderer (per Godot's stable docs), so a browser build is deferred; if it comes back, it needs its own look pass on Compatibility. iOS (after V1) uses Mobile. Forward+ is Godot's default, so `project.godot` has no rendering_method line (the editor strips default values on save); `config/features` still says "Forward Plus". Gave up: an early web build for easy sharing.

**D-007 — Terrain data model** · open
Heightmap columns (simple, fast, no overhangs) vs 2D mask/SDF (overhangs, tunnels, more work). Recommendation: start with heightmap; decide for good after the terrain spike.

**D-008 — Simulation separate from presentation** · proposed (mentor review)
Game rules in node-free GDScript; scenes only display state. Applied in the grey-box prototype (Dec 15). Enables CPU shot previews, fast-forward, headless CPU-vs-CPU runs, and unit tests. Cost: a bit more structure up front than "put logic on the tank node".

**D-009 — Agents own CI and merging; test integrity** · 2026-12-15 · accepted (Rob)
Agents watch CI and merge their own PRs when green and signed off, for doc-only and Rob-agreed work; Rob's OK only for hand-checks, test-parameter changes, unagreed work or irreversible steps. Agents never alter test thresholds/limits; only Rob does. Delegating agents verify before continuing. Stop only for retry budget exhaustion, questions for Rob, or hand-checks. Retry budget (confirmed by Rob): 3 attempts on the same failure for builds and tests; per-run timeouts 5 min per command, 10 min per local test run, 20 min per CI run, a timeout counts as a failed attempt; no overall clock. Details: `docs/workflow.md`. Gave up: Rob reviewing every merge.

**D-010 — Modes: Campaign first, plus Battle/Party Mode** · 2026-12-15 · accepted (Rob)
Two modes. **Campaign** is the lead mode and the main dev focus: it carries the unique story, theme and style, varied missions and gameplay, and the replay hooks that set M.A.D apart. **Battle Mode / Party Mode** is local multiplayer (hot-seat, Human/CPU/Off slots) and reuses the same rules and content. The vertical slice still proves the core shot loop first; campaign structure is built on top once that loop is fun. Gave up: "party mode + unlock ladder" as the default fallback; campaign is now the last thing cut, not the first.

**D-011 — Aim assist is a setting, on by default for now** · 2026-12-15 · accepted (Rob, via coordinator)
While aiming, aim assist streams animated tracer dashes from the barrel along the predicted path (live as angle/power change), with a lead round whose arrival pulses the predicted landing zone on the ground (core where damage ≥ 50%, faint outer splash out to the blast radius; colours in GDD §12). Modes in `PlayerSettings` (Tab cycles in the grey-box): FULL (whole path + zone, prototype default per Rob), PARTIAL (first ~35% of the arc, no zone), OFF. On by default during prototyping so playtests are about feel, not guesswork. Risk: a perfect landing preview trivializes aiming and wind. Before the slice, decide how it's limited (easy difficulty only, a consumable/upgrade, partial arc only, or blurred by wind). Gave up: nothing yet; this is a temporary default.

**D-012 — Turn order: weight-based initiative, no spam fire** · 2026-12-15 · accepted (Rob)
Turns come from a Readiness timeline: each action adds its time cost, the lowest value acts next, and a turn timer (guess: 20 s Battle, 30 s Campaign) keeps it brisk. Defenders get one timed reaction on the enemy's turn; quick actions (move, decoy, drone, fortify, repair) cost time too. Rob ruled out spam fire and button mashing: every reaction or in-flight input is a single timed press. Real-time Blitz is an optional Battle Mode extra, never the core. Numbers are guesses until the initiative grey-box test (`combat.md` §13); if initiative loses that test, round-robin plus reactions is the fallback. Gave up: classic round-robin simplicity and the easiest possible CPU and UI.
Update (Rob, Dec 15): the turn timer is on in Campaign as well (off switch for accessibility); **chambering** accepted (you load your next round at the end of your turn, enemies see its class, switching costs time); a **pause** in every mode freezes all timers with no penalty (`combat.md` §2).
