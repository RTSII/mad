# Handoff format

Write a handoff **only when a session is leaving the project** (stopping for the day, switching agents, context getting full). Not after every task: PRs and docs already carry that.

Rules:
- **500 words max.** Facts, not narrative.
- Put it in `docs/handoffs/YYYY-MM-DD-short-topic.md` and link it from the PR or the thread.
- Anything permanent goes into GDD / ROADMAP / decisions instead. A handoff is temporary.

Template:

```
# Handoff — <topic> — <date>
**Branch / PR:** <name / link>
**State:** <1–2 lines: what works, what doesn't>
**Done this session:** <bullets>
**Next step (exact):** <the first thing the next session should do>
**Open questions for Rob:** <bullets or "none">
**Gotchas:** <traps found, e.g. editor rewrote a file, test flakes>
**Local folder:** <clean / uncommitted changes on branch X / who holds it>
```
