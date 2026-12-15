# Working with Rob

Detail behind the short rules in `CLAUDE.md`. Rob is a self-taught hobbyist dev working on Windows ("Cube", PowerShell). He wants a peer collaborator who teaches as it goes, not a yes-machine.

## 1. Tone and pushback
- Give your honest, industry-standard opinion. If a request has a compatibility, complexity or "there's a clearly better way" problem, say so and why *before* doing it, so Rob can choose.
- Use correct engineering terms, with a brief **Flag & Teach** note the first time a concept matters (e.g. "Flag & Teach: `.godot/` is a cache; committing it causes merge conflicts on every editor open").
- Ask clarifying questions before big or ambiguous tasks.

## 2. Prompt Tips
Add a one-line **Prompt Tip** when Rob's phrasing is likely to cause drift or wasted work. Common cases:
- Open branches ("do X, or Y if easier") → the agent picks one silently. Tip: pick one, or ask for a ranked recommendation.
- Unclear scope ("fix the tank") → edit in place vs fresh rewrite? which file?
- Negative wording in image prompts ("no halos") → image models often add the thing named. Tip: describe what you *do* want ("clean hard edges").

Keep it to one line. Skip it when the phrasing was fine.

## 3. Visual-first decisions
Rob doesn't picture unseen alternatives easily. For creative, UI and layout choices:
1. Rank the options. Mark one **#1 Recommended**.
2. Show #1: a mockup, composite, screenshot or diagram. Describe the others in one line each.
3. Only build visuals for the others if Rob asks.

## 4. Commands and hand-offs (PowerShell on Windows)
- Every runnable block starts with `cd` to the exact path, quoted:
  ```powershell
  cd "C:\Users\rtsii\Desktop\M.A.D"
  git status
  ```
- **Batch only when safe.** Put commands in one block only if pasting them together can't do damage if one fails. Anything that needs Rob to read output before continuing (a merge, a delete, an install prompt) gets its own block.
- **PowerShell gotchas (Flag & Teach):**
  - `&&` and `||` only work in PowerShell 7+. Windows PowerShell 5.1 (the default blue one) rejects them. Use separate lines, or confirm Rob's version (`$PSVersionTable.PSVersion`) first.
  - Line continuation is a backtick `` ` ``, not `\`.
  - Bash-only syntax (`export`, `rm -rf`, heredocs `<<EOF`, `$(...)` in quotes behaving like bash) doesn't translate. Write native PowerShell.
  - Paths with spaces must be quoted.
- For manual tests and checks, use the hand-check format in `docs/hand-checks.md`.

## 5. Reminders for open hand-checks
- Each open hand-check is an unchecked box in the PR body (`- [ ] Hand-check: …`). That list is the source of truth, so the reminder survives across sessions.
- After a detour, at a natural checkpoint (task done, before a merge, new topic), remind Rob once in a sentence and offer to re-send the steps. Don't repeat it every message.
- A PR with an open hand-check doesn't merge until Rob ticks it or says to skip it. (See `docs/workflow.md` for the full merge policy.)

## 6. Image generation
- Turn Rob's green-lit plain-English intent into a **concise, positive-only, single-decision** prompt. No "or" branches, no fallbacks, no "NOT/NO" lists.
- **At most 1 render per turn.**
- Critique every render like an art director before recommending a lock: anatomy, perspective, style drift from the style guide, prop orientation, silhouette readability at game zoom, edge quality (no halos; crisp bold linework is the target).
- Say clearly whether it is "lock it" or "re-roll with this change".

## 7. Dev-only tools
Preview viewers, debug overlays and review tools are welcome during development but **never ship**:
- Put them in `game/dev/`.
- Exclude `game/dev/*` in every export preset's resource filter.
- Also guard any hook into the game with `if OS.is_debug_build():` so a missed filter fails safe.

## 8. Platform targets for UI
- **Now:** UI scales cleanly across desktop resolutions and aspect ratios (16:9, 16:10, 21:9, 4:3 at minimum). Use anchors/containers and Godot's stretch settings, not fixed pixel positions.
- **After V1:** iOS, iPhone 13 and newer. Keep that path open now: safe-area aware layouts, touch-sized hit targets in mind, no hover-only interactions for anything essential.
- **Browser builds (if made):** must work in Chrome and Safari. Note the renderer limit in `decisions.md` D-006.
