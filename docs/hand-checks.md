# Hand-checks

A hand-check is anything Rob does by hand on Cube: play-testing a build, checking a scene in the editor, running a command, installing a tool. Use this format every time so Rob knows exactly what to do and what to send back.

## Rules
- Numbered steps. Each step says what to **do**, what to **look for**, and what to **report back**.
- Every command block starts with `cd "<exact path>"` and is PowerShell (see `docs/working-with-rob.md` §4).
- One block per command unless they are safe to paste together.
- Track it as an unchecked box in the PR body: `- [ ] Hand-check: <name>`. Tick it when Rob reports back.
- Say up front roughly how long it takes.

## Template

```markdown
### Hand-check: <short name> (~<N> min)
**Why:** <one line: what this proves>

1. **Do:** <action>
   ```powershell
   cd "C:\Users\rtsii\Desktop\M.A.D"
   <command>
   ```
   **Look for:** <what a pass looks like>
   **If it fails:** <what to try or just report>
2. **Do:** …
   **Look for:** …

**Report back:**
- Pass/fail for each step
- <specific value, e.g. the FPS number, the version string>
- A screenshot of <specific screen>, if anything looks off
```

## Example

### Hand-check: project opens in Godot 4.8 (~3 min)
**Why:** confirms the skeleton imports cleanly on Cube.

1. **Do:** pull the branch.
   ```powershell
   cd "C:\Users\rtsii\Desktop\M.A.D"
   git pull
   ```
   **Look for:** "Already up to date" or a list of updated files, no errors.
2. **Do:** open Godot 4.8, Import, pick `C:\Users\rtsii\Desktop\M.A.D\project.godot`.
   **Look for:** the editor opens with no red errors in the Output panel.

**Report back:** pass/fail for each step, and a screenshot of the Output panel if it shows anything red.
