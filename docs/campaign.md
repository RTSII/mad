# M.A.D — Campaign design

> Status: **draft v0.1** (Dec 15, 2026). Extends GDD §10 (Campaign is the lead mode, D-010). Built from Rob's brainstorm with the coordinator, shaped by a creative-director pass and a game-dev scope check.
> **(guess)** = Claude proposed it and Rob hasn't confirmed it. **Open** = needs Rob. All names here are working names.

## 1. The one-line pitch
You command a Skunkworks black-ops artillery unit fighting the proxies of a rogue defense AI whose war simulations are leaking into the real world. Between missions you plan like a spy; during missions you shoot like an artilleryman. The secret ending is the one where you win by not firing.

Inspirations (for feel, not content): WarGames (1983), Cloak & Dagger (1984), Hitman, Rainbow Six (planning phase), Perfect Dark (objectives that change how you play a level).

## 2. Story spine
- **The theme is in the name.** M.A.D = Mutually Assured Destruction. The campaign asks one question: can anyone win a game where everyone loses?
- **The antagonist (guess, working name "VIGIL").** A strategic defense AI built to run war simulations. It has stopped telling simulation from reality and now runs "exercises" with real hardware: drone swarms, automated batteries, hijacked prototype tanks. It isn't evil; it is optimizing for a win condition it was given.
  - **Rule:** original name, look and dialogue. No borrowed character names, lines or computer names from any film. We echo the *theme* ("the only winning move…"), never the script.
- **The player:** commander of a small Skunkworks unit with prototype tech nobody else is cleared to use. That justifies the weapon theme (real experimental tech → alien/AI tech) and the R&D lab.
- **Tone:** 80s techno-thriller paranoia (DEFCON boards, green-on-black terminals, dead drops) wrapped in our modern, bold comic UI. Serious stakes, playful presentation.
- **Shape (guess):** 3 acts.
  1. *Exercise.* Strange "drills" turn out to be live. Learn the loop.
  2. *Escalation.* VIGIL adapts; DEFCON climbs; alien tech recovered from a black site enters the arms race.
  3. *Endgame.* Reach VIGIL's core. The final choice: launch everything, or prove the game can't be won.

## 3. The core campaign loop
The heart of the campaign is **intel → loadout → deployment → execution**. Recon earns its place because it changes what you pack and where you stand.

```mermaid
flowchart LR
    WR["War Room<br/>pick next op on the theater map"] --> RC["Recon & planning<br/>spend intel points"]
    RC --> LO["Loadout<br/>weight-limited picks"]
    LO --> DP["Deployment<br/>choose start position"]
    DP --> EX["Execution<br/>turn-based artillery mission"]
    EX --> DB["Debrief<br/>rating, salvage, DEFCON change"]
    DB --> RD["R&D lab<br/>salvage → new tech"]
    RD --> WR
```

**Example:** recon shows a shielded bunker behind a ridge. You pack an EMP round and a lobbed cluster, and deploy on the high ground. Without recon you'd have brought the default HE shell and bounced off the shield.

### The design rule that keeps recon honest
**Recon reveals threats, tradeoffs and options. It never hands you the answer.**
- Every mission includes at least one enemy or condition that **counters the default loadout** (shields vs. HE, point defense vs. slow shells, buried bunkers vs. flat shots, wind storms vs. light rounds).
- There are always **at least two workable plans**, each with a cost (more weight, worse position, more noise/DEFCON).
- If one loadout works everywhere, recon becomes a chore. Track this in playtests: if players stop buying intel, the missions aren't countering enough.

### Rob's balance rule: recon is an edge, never a gate or a win button (Rob, Dec 15)
Good recon is rewarded; skipping it or doing it badly never bricks a mission; and even perfect recon never makes the shooting irrelevant.
- **No hard locks.** Every mission is winnable blind with the default loadout. Blind is harder (more turns, more risk, worse rating), not impossible. Example: without an EMP the shielded bunker still falls to sustained fire or a dug-under shot, just slower.
- **Recon pays in options and margin, not outcomes.** It buys knowledge (where, what, wind), better positions and a better-fit loadout. It never auto-kills, auto-hits or removes a threat for the whole mission (hacks and sabotage are temporary or partial).
- **The shot still decides.** Even with full intel you must aim, read wind and land the hit. Our target feel (guess): good recon turns a hard mission into a fair one, not a free one.
- **Recon shows up in the rating.** Planning well is visible at debrief (fewer turns, less collateral, challenges met), so it feels rewarded even when the player could have brute-forced it.
- **Playtest check:** if blind runs fail almost always, recon is a gate; if fully-recon'd runs are never in doubt, recon is a win button. Tune until both feel wrong-but-possible and right-but-earned.

## 4. Pillar 1 — The War Room (between missions)
A diegetic hub styled like an 80s command-center wall: theater map, DEFCON board, terminal readouts, in our comic accent style.

### Theater map
- Each act is a **branching map of ops** (think FTL or Slay the Spire map, not open world). You see 2–3 available ops; picking one closes or changes others. (guess)
- Op cards show: objective type, known modifiers, reward (salvage / intel / tech), and DEFCON risk.
- Some ops are **intel ops**: low combat, high reward in intel points or a reveal of a future mission's layout.
- **Recommendation:** fixed story beats per act with branching ops between them, not a roguelite run with permadeath. It keeps the story readable and makes replays about different routes, not starting over.

### DEFCON meter (global tension = difficulty you can feel)
DEFCON 5 (calm) → DEFCON 1 (brink).

| Raises DEFCON | Lowers DEFCON |
|---|---|
| Failed or abandoned missions | Clean wins (objective met, low collateral) |
| "Loud" play: collateral damage, civilian hits | Intel ops and sabotage done quietly |
| Skipping a time-sensitive op | Non-lethal resolutions (disable, hack, force retreat) |

What higher DEFCON does (guess, tune later):
- Enemies get better aim tiers, more defenses, extra units.
- Harder, higher-reward ops appear on the map.
- Intel costs more (VIGIL is watching).
- At DEFCON 1, certain ops become "last chance" missions with permanent consequences.

**Pitfall (Flag & Teach):** a tension meter that only punishes creates a death spiral (losing makes you lose more). Give DEFCON a **reward side** (better salvage at high DEFCON) and a **way back down** (intel ops), so a struggling player can recover and a skilled player can choose to ride it high.

### Wireframe (War Room, desktop 16:9)
```
┌───────────────────────────────────────────────────────────────┐
│ DEFCON [5][4][■3][2][1]          INTEL ◆◆◆◇◇   SALVAGE 1,240  │
├──────────────────────────────────────────────┬────────────────┤
│                                              │ OP: "RED SALT" │
│   THEATER MAP (act 1)                        │ Objective:     │
│     ◉ done ── ◉ done ──┬── ○ RED SALT  ▶     │  Destroy radar │
│                        ├── ○ DEAD DROP       │  no civ. hits  │
│                        └── ○ NIGHTFALL       │ Modifiers:     │
│                                   ★ BOSS     │  night, wind ↑ │
│                                              │ Reward: tech   │
│                                              │ DEFCON risk ▲  │
├──────────────────────────────────────────────┴────────────────┤
│ [R&D LAB]   [ARMORY]   [DOSSIERS]                [PLAN OP ▶]  │
└───────────────────────────────────────────────────────────────┘
```

## 5. Pillar 2 — Recon and planning (before each mission)
A short planning screen over a **fogged** side view of the mission terrain. Target length: **under 2 minutes**, with an "auto-plan" button for players who just want to shoot. (guess)

### Intel points
Earned from intel ops, mission ratings and challenge completions. Spent per mission on (all guesses, costs TBD):

| Intel buy | What you get | Tradeoff it creates |
|---|---|---|
| Drone flyover | Reveals hidden units and their loadouts | Costly; may alert VIGIL (+DEFCON risk) |
| Satellite weather | Wind forecast for the first N turns | Cheap, but forecasts can be wrong at high DEFCON |
| Terrain scan | Shows buried bunkers, caves, soft ground | Tells you *where*, not *how* to hit it |
| Sabotage ammo | One enemy unit starts with fewer rounds | Spends intel you can't use elsewhere |
| Shield hack | One enemy shield offline for 2 turns | Timing: you must exploit it fast |
| Deployment rights | Unlocks extra start positions | Better ground, but not every slot is safe |

The round-start **recon flyover** camera (GDD §5) becomes the payoff: it shows what you bought intel for.

### Loadout
- A **weight limit** (or slot limit, guess) means you can't bring everything. Heavy rounds (bunker busters, alien tech) eat capacity.
- Loadout picks come from the unit's unlocked arsenal (see §7), not from match cash.

### Deployment
- Pick a start spot from the available positions: high ground, cover, close or far. Each has visible pros and cons (range, exposure, fall risk if the ground is undercut).
- Positions are validated deploy pads ([`terrain.md`](terrain.md) §7). Biomes per act and set pieces: `terrain.md`. Vehicles unlocked by story beats: [`vehicles.md`](vehicles.md).

## 6. Pillar 3 — Missions: objectives, modifiers, challenges
This is where Perfect Dark and Hitman come in: the same artillery rules, played differently because the goal changes.

### Objective types (first set, guess)
| Objective | How it changes play |
|---|---|
| Eliminate | Classic: last tank standing. Baseline and teaching mission. |
| Precision strike | Destroy one target; civilian structures nearby must survive. |
| Escort / protect | Keep a convoy or ally alive while it crosses the map. |
| Survive N turns | Outlast waves or a bombardment; defenses shine here. |
| Fortress / boss | One big enemy with layered defenses you peel apart. |
| Limited ammo | Win with a fixed number of shots; every round counts. |
| Disable, don't destroy | Non-lethal: knock out systems (EMP, hacks). Feeds the secret ending. |

### Modifiers (stack 0–2 per mission, guess)
Night ops (short visibility, flares reveal) · EMP storm (shields and guided rounds unreliable) · high/shifting wind · moving targets · unstable terrain (collapses more) · VIGIL jamming (no trajectory hint).

### Challenges and ratings
- Each mission has **3–5 optional challenges** (e.g. "win without moving", "zero civilian hits", "finish in 6 turns", "only alien weapons").
- **Rating** at debrief (guess: letter grade or 1–3 stars), based on objective, collateral, turns and challenges.
- Ratings pay out intel and salvage, and drive replays. Each mission should have **more than one way to solve it**, so challenges reward creativity, not one trick.

## 7. Progression: how everything ties together
Three separate currencies, each with one job, so they never blur. (guess, but follows GDD §10)

| Currency | Earned from | Spent on | Resets? |
|---|---|---|---|
| **Match cash** | Damage, kills, survival inside a mission | Shop between rounds of a multi-round mission | Yes, every mission |
| **Salvage** | Mission rewards, ratings, destroyed enemy tech | **Skunkworks R&D lab**: tech tree that unlocks weapons, defenses, tank chassis and perks | No (campaign save) |
| **Intel points** | Intel ops, ratings, challenges | Recon buys (§5) | No, but capped (guess) |

- **Permanent XP / unlocks** (GDD §10) come from campaign progress: new items join the shop catalog and loadout pool for both Campaign and Battle/Party Mode.
- **Tiering:** what you face scales with **act** (content tier) and **DEFCON** (pressure within an act). What you can unlock is gated by act, so the tech tree follows the story: real experimental tech in Act 1, recovered alien/AI tech from Act 2.
- **Intel network:** better recon teams and a Signals branch in R&D unlock more detailed enemy readouts (Threat Card tiers) and enable more complex, coordinated missions. See [`combat.md`](combat.md) §6. (Rob, Dec 15)
- **Difficulty settings** (Easy / Normal / Hard, guess) scale the baseline; DEFCON scales on top. Keep the two separate so players understand which one they control.

## 8. The secret ending: win by not firing
- Across the campaign, the game quietly tracks **restraint**: non-lethal resolutions, low collateral, missions won by disabling rather than destroying, and DEFCON kept low.
- The final mission offers a choice. Players with enough restraint (and the right intel) can **refuse to launch** and instead expose VIGIL's simulation loop, ending the war without a final shot.
- The game must **hint** at this (dossier fragments, VIGIL's taunts, a mission that's only won by holding fire), so it feels discovered, not arbitrary.
- **Pitfall:** don't punish normal players. The standard "launch everything" ending is a full, satisfying ending. The secret ending is a bonus layer for replays.

## 9. Later, not in the campaign core
- **Specialists:** crew with perks (hacker cheapens hacks, spotter extends forecasts, demolitions boosts terrain damage). Good depth, but each one is new UI, balance and story. Add after the three pillars are fun.
- **Adaptive AI:** VIGIL learns your habits across missions (e.g. you always lob from high ground → it builds overhead shields). Great story fit, but high balance risk; start with scripted "VIGIL adapts" beats per act and only go systemic if those land.
- **New Game+:** replay the campaign starting at higher DEFCON with your R&D carried over.

## 10. Scope check (game-dev pushback)
This is a lot for a solo hobbyist build, and the campaign is where scope dies quietly. The plan:
- **Campaign core = the three pillars only:** War Room map with DEFCON, intel-point recon and planning, objectives + modifiers + challenges.
- **Campaign MVP (Phase 4 target, guess):** Act 1 only, about 8–10 ops on one branching map, 4 objective types (Eliminate, Precision strike, Survive, Boss), 3 modifiers, 4 intel buys, a small R&D tree (6–8 unlocks), DEFCON with 3 effects. Story through briefing text and dossier screens, no cutscenes.
- **Nothing here starts before the grey-box loop is fun** (ROADMAP Phase 1 exit). The vertical slice only gets the mission wrapper (briefing + objective + win/lose) already in ROADMAP Phase 2.
- **Content as data:** missions, objectives, modifiers and intel buys are `.tres` Resources (GDD §14), so adding a mission is a data edit, not new code.
- First things to cut if Phase 4 drags: intel buys beyond 3 → modifier stacking → branching (go linear with optional side ops) → secret ending (keep the tracking, ship the ending later).

> **↪ Handoff → Game Dev:** the sim (D-008) needs to support (1) fog/reveal state per unit and terrain feature, (2) pre-mission state edits (sabotage, shield hack, forced positions), (3) objective and modifier rules as pluggable data, and (4) restraint/collateral counters. Needed by Phase 4; worth keeping in mind when shaping the Phase 2 mission wrapper so it isn't rewritten.

## 11. First 15 minutes (storyboard, guess)
1. **0:00** Cold open: a green terminal types a "routine exercise" order. Comic splash: **M.A.D**.
2. **1:00** Mission 1 "Exercise": Eliminate, no recon, default loadout. Teaches aim, power, wind.
3. **5:00** Debrief: the "exercise" targets were real. First salvage. DEFCON drops to 4 for the first time and the board lights up.
4. **6:00** War Room tour: theater map shows two ops. One is an intel op.
5. **7:00** Mission 2 planning: first intel buy (terrain scan) reveals a buried bunker. Loadout offers a bunker buster.
6. **9:00** Mission 2 "Precision strike": hit the bunker, spare the radar dish crew. First challenge popped.
7. **14:00** R&D lab: spend salvage on the first unlock. VIGIL's first message: it noticed you.

## 12. Open questions for Rob
1. **Run structure:** persistent campaign with branching ops (recommended) vs. roguelite runs that reset?
2. **AI's name and voice:** keep "VIGIL" as a working name, or name it yourself? Text-only, or voiced later?
3. **Multi-round missions:** should campaign missions use several rounds (so match cash and the between-round shop matter), or one round each with loadout doing that job? Recommendation: mostly one round, with multi-round for boss and survive missions.
4. **Secret ending:** in V1, or a post-V1 update?
5. **Co-op campaign** (2 humans on one couch) someday, or campaign stays solo?

## Prompt Tip
When you ask for campaign work next, name the pillar and the act ("design the 8 Act 1 ops for the War Room map"). "Make the campaign better" invites a sprawl across all seven sections.
