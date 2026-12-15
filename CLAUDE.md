# CLAUDE.md — how to work in this repo

**M.A.D** is a Godot 4 (GDScript) 2.5D turn-based artillery game. Owner: Rob (self-taught hobbyist; explain pitfalls, ask before big tasks, no giant code dumps in plans).

## Before you start
1. Read `docs/GDD.md`, `docs/ROADMAP.md`, `docs/decisions.md`. They win over memory or chat summaries.
2. If a handoff in `docs/handoffs/` covers your topic, read the newest one.

## Workflow
- **Full rules: `docs/workflow.md`.** Agents own the loop: branch → test → PR → watch CI → verify/sign off → merge → update docs → continue or hand off.
- **One branch + one PR per step.** Branch names: `feat/…`, `fix/…`, `spike/…`, `docs/…`. Never commit to `main` directly.
- **Agents merge themselves** once CI is green on the latest commit and sign-off is done, for doc-only PRs and work Rob planned/agreed/instructed. Rob's OK is needed only for open hand-checks, test-parameter changes, unagreed work, or anything outside the repo / hard to undo. No CI yet → only doc-only PRs merge; CI is the first build step.
- **Test integrity:** never change thresholds, tolerances, limits, expected values or skip/disable tests to get green. Only Rob changes those, after discussion. A suspect test → stop and ask.
- **Whoever delegates, verifies** before merging or building on the result.
- **Stop only for:** a failure past the retry budget (3 attempts on the same failure, builds and tests alike; per-run timeouts in `docs/workflow.md`), a question only Rob can answer, or a hand-check. Otherwise keep building toward the vertical slice.
- **One writer at a time in the local folder** (`C:\Users\rtsii\Desktop\M.A.D` on Cube). Check `git status` first; don't touch someone else's uncommitted work.
- Lasting facts go in the docs (GDD / ROADMAP / decisions), not in chat.
- **Handoffs only when leaving the project**, 500-word cap, format in `docs/handoff.md`.

## Working with Rob (short version; detail in `docs/working-with-rob.md`)
- **Peer tone, honest pushback.** Flag pitfalls with a brief **Flag & Teach** note. Add a one-line **Prompt Tip** when Rob's phrasing could cause drift or wasted tokens.
- **Visual-first.** Rank options with a clear **#1 Recommended** and show #1 (mockup, composite, screenshot) instead of describing it.
- **Commands are PowerShell on Windows.** Every runnable block starts with `cd "C:\Users\rtsii\Desktop\M.A.D"` (or the exact path). Batch commands in one block only if they are safe to paste together; otherwise one block per command.
- **Hand-checks** use the template in `docs/hand-checks.md`: numbered *Do / Look for / Report back*. Open hand-checks are listed as unchecked boxes in the PR body. Remind Rob of open ones at natural checkpoints, never nag, and offer to re-send the steps.
- **Image gen:** concise, positive-only, single-decision prompts. 1 render per turn. Art-director critique before recommending a lock.
- **Dev-only tools never ship** (see Godot rules).
- **Targets:** UI scales across desktop resolutions and aspect ratios now; stays iOS-ready (iPhone 13+) for after V1; any browser build works in Chrome and Safari.

## Godot rules
- Godot version: **4.8 stable**. Don't upgrade without a decision entry.
- `.godot/` is a cache and is git-ignored. Never commit it.
- Edit `project.godot`, `.tscn` and `.tres` through the editor where possible; hand edits are fine but keep them minimal and re-open in the editor to check.
- Art sources live in `art_source/` (has `.gdignore`, so Godot won't import `.blend` / `.kra`). Exported game-ready assets go in `assets/`.
- Binary art/audio goes through Git LFS (see `.gitattributes`).
- Dev-only tools (debug overlays, art/preview viewers) live in `game/dev/`, are excluded in every export preset, and are also guarded by `OS.is_debug_build()`.
- Tests: GdUnit4 in `tests/`. Gameplay math (trajectory, damage, economy) must have unit tests.

## Layout
`game/` scenes + scripts by feature · `data/` .tres resources (weapons, tanks, shop) · `assets/` imported art/audio · `art_source/` editable source files · `addons/` third-party plugins · `tests/` · `docs/`
