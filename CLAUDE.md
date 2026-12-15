# CLAUDE.md — how to work in this repo

**M.A.D** is a Godot 4 (GDScript) 2.5D turn-based artillery game. Owner: Rob (self-taught hobbyist; explain pitfalls, ask before big tasks, no giant code dumps in plans).

## Before you start
1. Read `docs/GDD.md`, `docs/ROADMAP.md`, `docs/decisions.md`. They win over memory or chat summaries.
2. If a handoff in `docs/handoffs/` covers your topic, read the newest one.

## Workflow
- **One branch + one PR per task.** Branch names: `feat/…`, `fix/…`, `spike/…`, `docs/…`.
- **Never commit to `main` directly. Merge only after CI passes and Rob says OK.**
- **One writer at a time in the local folder** (`C:\Users\rtsii\Desktop\M.A.D` on Cube). Check `git status` first; don't touch someone else's uncommitted work.
- Lasting facts go in the docs (GDD / ROADMAP / decisions), not in chat.
- **Handoffs only when leaving the project**, 500-word cap, format in `docs/handoff.md`.

## Godot rules
- Godot version: **4.8 stable**. Don't upgrade without a decision entry.
- `.godot/` is a cache and is git-ignored. Never commit it.
- Edit `project.godot`, `.tscn` and `.tres` through the editor where possible; hand edits are fine but keep them minimal and re-open in the editor to check.
- Art sources live in `art_source/` (has `.gdignore`, so Godot won't import `.blend` / `.kra`). Exported game-ready assets go in `assets/`.
- Binary art/audio goes through Git LFS (see `.gitattributes`).
- Tests: GdUnit4 in `tests/`. Gameplay math (trajectory, damage, economy) must have unit tests.

## Layout
`game/` scenes + scripts by feature · `data/` .tres resources (weapons, tanks, shop) · `assets/` imported art/audio · `art_source/` editable source files · `addons/` third-party plugins · `tests/` · `docs/`
