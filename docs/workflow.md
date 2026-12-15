# Workflow — how work moves from idea to `main`

Rob's rules (Dec 15, 2026). Agents own the loop end to end: build, test, merge, document, keep going. Rob is pulled in only for the stop conditions below.

## 1. The loop (every build step)
1. **Branch.** New branch off the latest `main` for each step: `feat/…`, `fix/…`, `spike/…`, `docs/…` (a session-assigned `claude/…` name is fine too).
2. **Build + test locally** where possible. Gameplay math gets unit tests (GdUnit4, `tests/`).
3. **Open a PR.** Body says what changed, what tests prove it, and any open hand-checks as `- [ ] Hand-check: …`.
4. **Watch CI** until it is green on the PR's latest commit. Fix failures within the retry budget (§5).
5. **Verify + sign off** (§4).
6. **Merge** when the merge policy (§2) allows it. Squash merge, then delete the branch.
7. **Update docs** in the same PR or right after: GDD / ROADMAP checkboxes / decisions.md.
8. **Continue** to the next ROADMAP step, or, if the session is leaving, write a handoff (`docs/handoff.md`, 500-word cap).

## 2. Merge policy
The agent merges itself, without waiting for Rob, when CI is green and sign-off is done, for:
- **Doc-only PRs.**
- **PRs doing work Rob planned, agreed to or instructed** (ROADMAP items, accepted decisions, his direct asks).

Rob's explicit OK is still needed before merging when the PR:
- has an **open hand-check**;
- **changes test parameters** (§3);
- starts **work Rob hasn't agreed to** (new direction, an `open` decision in decisions.md, a scope change);
- does anything **outside the repo or hard to undo** (publishing a build, paid services, deleting data).

**No CI yet:** until the CI workflow exists, only doc-only PRs merge. Setting up CI (GdUnit4 headless on every PR) is the first build step in ROADMAP Phase 0; that PR merges once its own workflow run passes.

## 3. Test integrity
- Tests must actually prove pass/fail for the thing being built: assert real outcomes (landing spot, damage numbers, cash totals), not just "it ran".
- **Agents never change test parameters to get green:** thresholds, tolerances, limits, timeouts, expected values, frame budgets, or skipping / disabling / marking a test pending. Only Rob changes those, after discussing it with the agent.
- If a test looks wrong (bad expected value, flaky by design), **stop and ask Rob** with the evidence. Don't "fix" it.
- Adding new tests is always fine.
- Rob keeps testing templates; when he adds them to the repo they become the standard for new tests.

## 4. Verification and sign-off
- **Whoever delegates, verifies.** An orchestrating agent checks each worker's result before it merges or before building on it: read the diff, confirm CI is green on the head commit, confirm the tests run actually cover the claim, and check no test parameters changed.
- Sign-off is a line in the PR body or a PR comment: `Verified by <session/role>: <CI run link>, <what was checked>`.
- A session working alone signs off its own PR with the same line, evidence included.

## 5. Stop conditions (when to pause and ask Rob)
Keep building toward the vertical slice / MVP as far as can be built and tested. Stop only for:
1. **A failing test or build past the retry budget** (confirmed by Rob, Dec 15):
   - **3 attempts** on the same failure, for builds and tests alike. Then stop and report: what fails, what was tried, the log link, a recommendation.
   - **Per-run timeouts:** single command 5 min · local test run 10 min · CI run 20 min. A run that hits its timeout counts as a failed attempt.
   - No overall clock: steady progress across different steps isn't capped, only repeated failure on one thing.
2. **A clarifying question or decision** only Rob can answer (open items in decisions.md, GDD §16).
3. **A hand-check** (format in `docs/hand-checks.md`).

While stopped on one item, keep going on any other work that doesn't depend on it.

## 6. Flag & Teach
- **Branch protection:** on a private repo, GitHub's branch protection / rulesets need a paid plan (GitHub Pro or above). On the free plan, "CI must pass before merge" is a rule agents follow, not something GitHub enforces. Re-check pricing before relying on this.
- **"Green" means the latest commit.** A pass on an older commit doesn't count after a new push.
