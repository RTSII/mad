# M.A.D — Combat flow and active defense

> Status: **draft v0.1** (Dec 15, 2026). Extends GDD §4 (core loop) and §9 (weapons and defenses). Built from Rob's brainstorm with the coordinator, then a game-dev pass (systems, CPU, local multiplayer, scope) and a creative-director pass (feel, theme, defense ideas).
> **Agreed by Rob (Dec 15):** weight-based initiative instead of round-robin, a turn timer (Campaign too), **no spam fire and no button mashing**, active defense, rebuilding/refortifying defenses, strategic moves during fights, chambering, and a penalty-free pause in every mode (D-012).
> **(guess)** = Claude proposed it and Rob hasn't confirmed it. Every number here is a guess until the grey-box test (§13) says otherwise. **Open** = needs Rob. All names are working names.

## 1. The problem we're solving
Classic artillery is "aim, fire, then watch three other people aim and fire". With 4 players and cinematic cameras, you can wait a minute between your own turns (GDD §5 pacing risk). Pure real-time fire fixes the waiting but kills the thinking: careful aim becomes spam, the CPU becomes a reflex problem, and on one couch the fastest thumbs win.

**Our answer, in one line:** turns still exist, but *how often* you act depends on what you do, and *the enemy's turn is your defense phase*.

### Combat pillars (guess, creative pass)
1. **Every turn has two players.** The attacker aims; the defender answers. Nobody just watches.
2. **Tempo is a weapon.** Light, fast actions buy more turns; heavy hits cost them. Choosing *when* to act matters as much as *where* to aim.
3. **One press, well timed.** Every reaction and in-flight trigger is a single press graded on timing. Never mashing, never stick-wiggling contests.
4. **Every wall has a key.** Each defense has a clear counter, so fortifying buys time, not a stalemate.

## 2. Initiative: the Readiness timeline
Industry term: a **delay-based initiative system** (sometimes called a CTB, "conditional turn-based", or "delay" system). Gunbound and Final Fantasy X are the well-known comps.

### How it works
- Every combatant has a **Readiness** value: the time when it next gets to act (unit: "ticks", guess).
- The combatant with the **lowest** value acts next. After acting, the cost of everything it did is **added** to its value.
- Ties go to whoever has waited longest, then to slot order (guess). Fully deterministic, so tests and CPU previews work (D-008).
- Level events sit on the same timeline (§9), so you can *see* the storm or supply drop coming.

### Action costs (all guesses)
| Action | Cost (ticks) | Notes |
|---|---|---|
| Light shot (e.g. railgun slug, small HE) | 60 | Low damage, fast tempo |
| Standard shot (HE shell) | 100 | The baseline everything is balanced against |
| Heavy shot (bunker buster, cluster) | 140 | Big damage or area, slow |
| Super weapon (alien tech) | 180 | Rare, campaign-gated |
| Quick action (§5) | 15–40 | Adds to whatever you fire |
| Reaction on enemy turn (§3) | 15 | Defending isn't free: it pushes your next turn back |
| Pass / Brace | 50 | No shot; next incoming hit on you is reduced (guess: 25%) |
| Timer runs out | 60 | Counts as a pass without the Brace bonus |

### Rules that stop spam (game-dev pushback, important)
"Light shots give you extra turns" could turn into the spam Rob doesn't want. Three guard rails:
1. **Damage per tick stays roughly flat.** A light shot does about 60% of a standard shot's damage. Light wins on tempo and reaction, heavy wins on burst and terrain. Neither is "just better". This is the balance metric to track (DPT: damage per tick).
2. **Cost floor.** Nothing that hurts costs less than 60 ticks.
3. **Max two turns in a row** (guess). If the clock would give someone a third, the next actor goes first.

### Turn structure
On your turn: **up to one quick action, then one main action** (fire or Brace). Firing ends your turn. The timeline previews what your choice will cost before you commit.

```mermaid
flowchart LR
    T["Timeline picks lowest Readiness"] --> Q["Optional quick action<br/>move · decoy · drone · fortify"]
    Q --> M["Main action<br/>aim + fire, or Brace"]
    M --> F["Flight<br/>in-flight triggers (§4)"]
    F --> R["Defender reaction window (§3)"]
    R --> X["Resolve<br/>damage · carve · settle"]
    X --> C["Add action costs to Readiness"]
    C --> T
```

### Turn timer (Rob: on in Campaign and Battle Mode; lengths are guesses)
- **Battle/Party Mode:** 20 s per turn, on by default.
- **Campaign:** 30 s "relaxed" default, with an off switch in settings (accessibility).
- The timer runs during aiming only. It pauses during flight, cameras and reactions.
- Last 5 s: the timeline marker pulses and the ticking SFX speeds up. No sudden auto-fire; running out is a pass (above).

### Pause (Rob, Dec 15): any mode, no penalty
Campaign and Battle/Party Mode both have a real pause. It freezes everything: turn timer, shell flight, reaction windows, events. Resuming puts you back exactly where you were, with the same time left. Nobody loses a turn, a charge or a Perfect for pausing.

Guard rails so pause stays a life tool, not a tactic (game-dev, guess):
- **The pause screen covers the battlefield** (blurred, menu on top), so pausing doesn't buy free thinking time while staring at your aim.
- **Resume with a short lead-in.** If you paused mid-flight or during a reaction window, play resumes from about 1 s before the pause with a quick 3-2-1, so you aren't thrown cold into a timing press, and nobody gains a timing edge by pausing on the frame.
- **Hot-seat:** any player can pause; the pause menu shows who paused, and any player can resume (guess). Also auto-pauses when a controller disconnects or the window loses focus.

### UI: the Readiness rail (creative pass)
A comic-panel strip across the top of the screen. Each combatant is a portrait chip sliding along a rail toward the "NOW" end. The signature interaction is the **ghost chip**: while you pick a weapon or quick action, a translucent copy of your chip slides to where that choice would put you, so you see "heavy shell = the CPU goes twice before me" before you commit.

```
┌ NOW ───────────────────────────────────────────────────────────────▶ later ┐
│ [■ YOU]   [▲ CPU-1]     [⚡ STORM in 2]   [░ you if HEAVY]   [▲ CPU-2]      │
│  aiming     +40          VIGIL inject       ghost chip         +130          │
└──────────────────────────────────────────────────────────────────────────────┘
```
- Chips use team colour plus a **shape** (■ ▲ ●) so it reads for colour-blind players.
- Event chips use VIGIL's glitch-red with a warning glyph.
- Scales to any aspect ratio as a top-anchored container; on iPhone (post-V1) it collapses to the next 4 chips.

## 3. Active defense: reactions on the enemy's turn
When an incoming shell's predicted blast will reach you, you get a **reaction window**. Each vehicle has **1 reaction charge**, refilled at the start of its own turn. One press, graded on timing:

| Grade | Window (guess) | Feedback |
|---|---|---|
| **Perfect** | 0.15 s | Comic "DEFLECTED!" burst, hit-stop, bright ring |
| **Good** | 0.35 s around Perfect | "BLOCKED" text, smaller ring |
| **Miss** | anything else | Charge spent, no effect, "LATE!" |

### Reaction types (first set, guess)
| Name | What it is | Timing input | Effect | Counter |
|---|---|---|---|---|
| **Bulwark** | Pulse shield, real-tech plasma window | Press as the shell hits | Perfect −75% damage, Good −40% | Clusters (many small hits), diggers that hit the ground under you |
| **Picket** | Point-defense battery on your hull | Press while the shell crosses your Picket ring | Perfect: shell pops mid-air, no damage. Good: pops close, half splash | Fast railgun slugs cross the ring too quickly; heavies need two hits |
| **Wasp** (Overwatch's verb, `vehicles.md`) | Interceptor drone launched from your carrier | Press to launch; drone flies to meet the shell | Pops the shell wherever they meet | Shot range: lob from far and the drone can't reach in time |

**Threat slow-mo (feel + accessibility).** When a human defender has a charge and the shell is about 1 s from impact, the game drops to about 0.3× speed for up to 1 s, with a defender-coloured ring tightening around the impact point. It makes timing readable without making it free.

**Accessibility:** an **Auto-react** option fires your reaction automatically at Good tier (never Perfect). Timing windows widen on easier difficulty.

**Naming rule:** original names only. No real system names (Iron Dome, Phalanx, Aegis) as item names; they're trademarks or real programs, and generic names age better.

## 4. In-flight control weapons
Some weapons give the shooter **one decision during flight**. All single press in the slice.

| Type | Example (guess) | Input | Why it's fun |
|---|---|---|---|
| **Trigger** | Airburst shell | Press to detonate in the air | Hits targets behind cover |
| **Split** | MIRV cluster | Press to split (default: auto at apex) | Choose where the spread lands |
| **Steer** (Phase 3) | Glide missile "Kestrel" | Hold left/right, limited fuel | Curves around ridges; slow, so Picket loves it |
| **Alien** | Graviton well | Press to drop the well | Bends other shells and pulls tanks |

The chase cam (GDD §5) is what makes these readable. A weapon with an in-flight input can't be skipped by its shooter until the input is spent.

## 5. Quick actions on your own turn
One per turn, before you fire. Each adds its cost to your Readiness.

| Action | Cost | What it does | Limit (guess) |
|---|---|---|---|
| **Reposition** | 10 per fuel chunk | Drive along the ground (GDD §16 Q2: needs limited movement) | Fuel per round; Mule pays half (`vehicles.md`) |
| **Decoy** | 25 | Inflatable decoy vehicle (real tech, Act 1); hologram decoy later (alien) | 1 active; CPU targets it on Easy/Normal, sees through it on Hard |
| **Recon drone** | 30 | Reveals fog, wind for the next 2 turns, hidden units | 1 per round |
| **Fortify: foam berm** | 30 | Rapid-set foam wall raised beside you (adds soft material to the heightmap) | 2 per round; soft strata, erodes fast |
| **Fortify: shield pylon** | 40 | Emplacement with HP; its dome blocks shells passing through | 1 active; destructible |
| **Repair** | 40 | Restore some HP, or rebuild a destroyed pylon at half HP | 1 per round |
| **Re-seat** | 20 | Refill the carved pad under you so you stop sliding | When undercut |

### Anti-stalemate rules ("every wall has a key")
- **Counters per defense:** diggers go under berms; heavies break pylons; airburst goes over walls; clusters overwhelm Bulwark; fast slugs beat Picket; long lobs beat Wasp.
- **Building costs tempo.** Fortifying pushes your next shot back, so a turtle hands the attacker extra turns.
- **Escalation (sudden death):** after N full timeline cycles (guess: 8), VIGIL fires an "ESCALATION" inject: fortify is disabled and damage rises 25% per cycle. Fits the DEFCON theme (`campaign.md` §4).

## 6. Reading the enemy: the Threat Card (Rob's idea, Dec 15)
A readout per enemy showing its setup, abilities, loaded weapon and a hint of what it's preparing next. It helps you plan and adjust; it never makes the answer obvious. Same balance rule as recon (`campaign.md` §3): **an edge, never a gate or a win button.** Comps: Into the Breach and Slay the Spire "intents", but fuzzier.

### Chambering: the mechanic that makes "next weapon" honest (agreed by Rob, Dec 15; the +15 cost is a guess)
A telegraph only means something if it's a commitment. So: **at the end of your turn you chamber your next round.** Enemies see its class. On your next turn you can fire it, or **re-chamber** something else for +15 ticks. Bluffing is allowed: chamber a heavy, then switch to a light shot and pay the tempo. The CPU follows the same rule (it re-chambers only when it judges the switch worth the cost, and harder CPUs bluff a little).

### What you see, by intel tier
| Tier | How you get it | What it shows |
|---|---|---|
| **Base** (always) | Line of sight | Vehicle, HP, visible defenses (pylon, berm), reaction charge lit or spent, place on the Readiness rail, **chambered round class** (Light / Standard / Heavy / Special icon) |
| **Scanned** | Recon drone quick action, Overwatch's verb, campaign intel buys | Exact chambered weapon, ammo left, quick-action uses left, fuel |
| **Intercepted** | Satellite pass event, campaign "signal hack" intel buy (guess) | Fuzzy intent: who they're **painting** as a target, and whether they plan to fortify, move or fire |
| **Never shown** | — | Exact angle and power, reaction timing, CPU dice rolls |

Scanned and Intercepted last until that enemy's next turn ends (guess), so intel is a window, not a permanent x-ray.

### UI (creative pass)
Cycle targets (LB/RB, or Q/E on keyboard) to flip through **dossier cards** in the 80s spy style from the War Room: unknown fields are black redaction bars stamped CLASSIFIED; scanning "burns off" the bars with a quick comic wipe. The chambered-class icon also floats above each enemy vehicle in the field, so the basics never need a menu.

```
┌─ THREAT CARD ── CPU-1 "Warden" ─────────┐
│ HP ████████░░  80        REACTION ● ready│
│ DEFENSES  shield pylon (60 HP)           │
│ CHAMBERED ▲ HEAVY  [████ CLASSIFIED ████]│  ← scan reveals: Bunker Buster ×2
│ INTENT    [████████ CLASSIFIED ████████] │  ← intercept reveals: painting YOU
│ NEXT ON RAIL  +40 after you              │
└──────────────────────────────────────────┘
```

### Intel capability grows through the campaign (Rob, Dec 15)
Playing well earns a bigger, better intel network, and that unlocks richer readouts and more complex fights. This plugs into existing campaign progression instead of adding a new currency:
- **Where it comes from:** a **Signals branch** in the Skunkworks R&D tree, bought with salvage (`campaign.md` §7), plus recon **specialists** earned through good ratings (`campaign.md` §9 lists specialists as post-core; this would be their first job). Guess: 3 steps per act.
- **What each step buys (guess):** a longer intel window (lasts an extra turn), cheaper scans, Scanned tier on one enemy at mission start, Intercepted intents that also show the *timing* ("in 2 turns"), and finally **linked intents**: seeing that two enemy units are coordinating.
- **More complex, coordinated missions:** later VIGIL forces run coordinated plans: a pincer barrage, a shield unit covering an artillery unit, a battery that fires when a jammer is up. At base tier you only see a warning ("COORDINATED ACTION"); with a strong intel network you see who is linked to whom and can break the chain (kill the jammer first). Recon earns more options, never a guaranteed answer.
- **VIGIL pushes back so it stays an edge:** as your intel grows, VIGIL gets counter-intel (jamming modifier, decoy units, encrypted rounds that show "?" as their class, spoofed intents in Act 3). Recon stays useful without turning the late game into an x-ray. Rob's recon rule still applies: blind must stay winnable.
- **Battle/Party Mode:** everyone starts at the same intel level set in the lobby (guess: Base + one free scan per round).

### Fairness
- The CPU reads enemies at the **same tiers** the player would have; it doesn't see your exact chambered weapon unless it scanned you. Keeps it honest, and makes your decoys and bluffs work on it.
- Hot-seat: everyone sees the same cards (one screen). Chambering is chosen on your own turn, so nothing is hidden from players who are watching, only from the game's mechanics. That's fine for couch play.

## 7. CPU behaviour
- **Utility scoring per action** (game-dev): each turn the CPU scores every legal option (each weapon weight, each quick action, Brace) using the sim to preview shots. Score = expected damage and threat removed, minus Readiness cost, plus situational bonuses (fortify when outgunned, repair when low).
- **Initiative-aware:** it chooses light shots when finishing a target or when acting first matters, heavies when it has time.
- **Reactions:** rolled from a per-difficulty table, not simulated reflexes (guess: Easy 20% Good, Normal 35% Good / 10% Perfect, Hard 40% Good / 30% Perfect). Fair and testable.
- **Per-verb rule from day one** (handoff from `vehicles.md` §5): every quick action and vehicle verb ships with its "when to use it" rule, or it's dead weight in CPU hands.

## 8. Local multiplayer (hot-seat) notes
- **Reactions need one pad per human.** The defender's prompt appears on their side of the screen, in their colour, with their pad's button glyph. If a cluster threatens two players, each gets their own prompt.
- **Shared-screen fairness:** reactions are graded on the sim tick, not on render frames, so a frame hitch doesn't steal a Perfect.
- **Skip rule:** a shot can be fast-forwarded only when no threatened human has a reaction charge, or once the reaction window has passed. CPU-vs-CPU exchanges skip freely.
- **Keyboard P1:** one reaction key (guess: Space) and one in-flight key (guess: F). No combos.

## 9. Level events (VIGIL "exercise injects")
Events are timeline entries, announced by VIGIL like a drill controller: **"EXERCISE INJECT: ORBITAL STRIKE IN 2."** It turns random hazards into story.

| Event | Effect (guess) | Biome fit (`terrain.md`) |
|---|---|---|
| Dead drop | Supply crate parachutes in; first to reach or shoot it gets a free item | all |
| Storm front | Wind doubles for one cycle | 1, 2 |
| Sinkhole | Marked ground collapses next cycle | 1, 2 |
| Satellite pass | Everything is revealed for one turn (fog, decoys) | all |
| Reinforcements | A VIGIL drone or battery arrives on a timer | campaign |
| Grid glitch | Marked strips regenerate (`terrain.md` §8) | 3 |
| Escalation | Sudden death, see §5 | all |

Mission authors (`campaign.md` §6) pick 0–2 events per mission; Battle Mode lets the lobby toggle them.

## 10. Blitz: optional real-time mode (later)
A Battle/Party Mode option, never the default and never in the campaign.
- Everyone aims and fires at once. Each action's tick cost becomes a **reload time** (guess: 100 ticks ≈ 4 s). Same weapon data, new clock.
- No chase cam (one shared side view), reactions are Auto-react only, no turn timer.
- **Why it's cheap later, if we build initiative right:** costs are data, the sim is already separate from the show (D-008). **Why it's still later:** readability with 4 simultaneous shells, CPU needs a real-time loop, and balance changes when nobody waits. Target: Phase 5 at the earliest, cut first if time is short.

## 11. Architecture notes (game-dev)
- **`InitiativeClock`** (node-free class, unit tested): holds Readiness per actor, picks next actor, applies costs, enforces the 2-in-a-row cap. Replaces round-robin `next_turn` in `match_state.gd` (after PR 5 merges, not before).
- **`ActionDef` Resources** (.tres): every weapon, quick action and reaction carries its tick cost and limits, per GDD §14's data-driven rule.
- **Inputs as timestamped sim events:** in-flight triggers and reactions are recorded as `(tick, action)` and fed to the fixed-step sim. Same inputs = same result, so CPU previews, tests and future replays all work.
- **Event actors** share the actor interface with vehicles, so the timeline and UI treat them the same.
- **Reaction resolver:** pure function of shell state, defender state and press tick → grade and effect. Easy to test exhaustively.

## 12. Scope: what goes where
| Phase | Combat content |
|---|---|
| **Grey-box spike** (Phase 1, §13) | InitiativeClock, 3 HE weights, turn timer, Readiness rail with ghost chip, Bulwark reaction, foam berm |
| **Vertical slice** (Phase 2) | Above, polished; Airburst as the in-flight weapon; CPU utility scoring; Brace; Threat Card base tier |
| **Core game** (Phase 3) | Threat Card Scanned/Intercepted tiers, Picket, shield pylon, repair, decoy, recon drone, reposition (if movement is agreed), 3–4 level events, escalation |
| **Campaign / Battle** (Phases 4–5) | Wasp with Overwatch, Kestrel steering, VIGIL injects per mission, lobby toggles |
| **Later / cut first** | Blitz real-time mode, hologram decoy, extra events |

**Cut order if things drag:** Blitz → Kestrel steering → Wasp → decoy → extra events. Never cut initiative or Bulwark: they're the identity.

## 13. Grey-box test plan: prove initiative is fun
Runs after the current grey-box PR (PR 5) merges, on a `spike/initiative` branch. Ugly on purpose.

**Status (Dec 25):** built on a branch stacked on PR 5; waiting on Rob's playtest. Code: `game/combat/` (clock, reaction grading, Threat Card, metrics), `game/match/match_state.gd` (launch → reactions → resolve), `game/ui/` (rail, pause, slow-mo ring). Spike simplifications, all guesses to revisit after the playtest:
- Chambering: the round you fired stays loaded and shows over your tank; pressing 1/2/3 for a different weight swaps it for +15.
- Brace is not in the spike; the only pass is the timer running out (+60).
- Pause resumes with a 1 s countdown but doesn't rewind 1 s yet.
- One defender per shot (1v1). A human who doesn't press keeps the charge; a press graded Miss spends it.
- Light can finish off a weak target: the CPU picks light when the target has ≤ 30 HP, otherwise keeps its loaded round half the time.

**Build:**
1. `GameRules.turn_mode` toggle: `ROUND_ROBIN` vs `INITIATIVE` (same map seeds, same CPU).
2. Light / Standard / Heavy versions of the existing HE shell (60 / 100 / 140 ticks; damage 60% / 100% / 150%).
3. 20 s turn timer with pause (Esc / Start; freezes everything, covers the screen), Readiness rail with ghost chip (boxes and text are fine).
4. Bulwark timed shield on the defender (Space), with threat slow-mo.
5. Foam berm quick action (heightmap add).
6. Chambering + a base-tier Threat Card (text only): chambered class shown above each tank, re-chamber costs +15.

**Unit tests (GdUnit4):** clock picks lowest Readiness; tie-break order; 2-in-a-row cap; costs add correctly; same seed and inputs give the same turn order; reaction grading at window edges; foam berm adds exactly the expected column heights; timer expiry applies the pass cost; re-chamber adds 15 ticks; the CPU's Threat Card view never includes fields above its intel tier.

**Playtest (hand-check for Rob):** 3 rounds P1 vs CPU in each mode, then 2-player hot-seat if a second person is around. Measure (the prototype logs these):
- Seconds between your own turns (target guess: initiative ≤ 70% of round-robin).
- Round length in minutes (target: not longer than round-robin).
- Share of turns where you used a non-standard choice (light, heavy, berm, Brace) (target: ≥ 30%).
- Bulwark Good+ rate (target: 40–70%; below means too hard, above means too easy).
- Rob's 1–5 ratings: "waiting felt boring", "I had real choices", "it felt spammy".

**Pass:** initiative beats round-robin on waiting and choices, without feeling spammy or making rounds longer. **Fail:** we tune costs once, retest, and if it still loses, round-robin plus reactions becomes the fallback (reactions alone still fix "watching").

## 14. Open questions for Rob
1. ~~Turn timer in Campaign?~~ Answered: yes, on in Campaign too, plus a penalty-free pause in every mode (Rob, Dec 15; §2).
2. **Movement** (GDD §16 Q2): Reposition assumes limited fuel movement. Recommendation: yes, limited.
3. **Reaction charges:** 1 per turn (recommended), or a pool you can save up and spend on a big turn?
4. **Escalation / sudden death:** in every mode (recommended), or Battle Mode only?
5. **Blitz:** worth keeping on the roadmap, or drop it to keep focus? Recommendation: keep it listed, build last.
6. ~~Chambering?~~ Answered: yes (Rob, Dec 15; §6).
7. **Intel progression:** grow the intel network through an R&D Signals branch plus recon specialists (recommended), or through specialists only?
8. **Names:** Readiness rail, Threat Card, chambering, Signals branch, Bulwark, Picket, Wasp, Kestrel, foam berm. Keep, or rename?
