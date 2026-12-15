# M.A.D — Vehicle roster

> Status: **draft v0.1** (Dec 15, 2026). Extends GDD §8 ("Tanks"). Built from Rob's brainstorm with the coordinator, shaped by a creative-director pass and a game-dev scope check. The ground they sit on: [`terrain.md`](terrain.md).
> **(guess)** = Claude proposed it and Rob hasn't confirmed it. **Open** = needs Rob. All vehicle names are working names.

## 1. The idea: same weapons, different platforms
Real militaries fire artillery from trucks, tracked guns, ships, silos and drones. M.A.D does the same: **every platform fires the same ammo** (GDD §9), and platforms differ in **one verb**: how they move, position, survive or see.

### Design rules
1. **One verb per vehicle.** Each platform changes *how you play a turn*, not just its numbers. "Drives far and fires" beats "+10% armor".
2. **Shared ammo, always.** Weapons are never locked to a vehicle. That keeps the shop, loadout and R&D tree one system instead of six. (A vehicle may carry more or less loadout weight, see `campaign.md` §5.)
3. **Edge, never a gate** (Rob's recon rule, applied to vehicles). Each biome favors some vehicles, but every mission is winnable in the starter.
4. **Readable at a glance.** In side view, a player must tell vehicles apart and read the aim angle from the silhouette alone. Long barrels and launch rails are our friends.
5. **Reveal with a story beat.** A new vehicle arrives with a mission that shows off its verb.

## 2. #1 Recommended starting vehicle: the **Warden** (compact tracked artillery carrier)
A low, angular tracked hull with a small turret and a **single long, slender cannon**, plus a folding sensor mast. Tank-adjacent on purpose.

**Why it's #1:**
- **Genre handshake.** Artillery fans expect a tracked gun first; the Warden honors that, and its sensor mast and lean shape say "Skunkworks prototype", not "WW2 tank".
- **Best aim readability.** A long barrel is the clearest possible angle indicator in side view.
- **Fits what's built.** The grey-box tank box (PR 5) maps straight onto it, so no sim changes.
- **Honest baseline.** No special verb yet; every later vehicle is felt as a *change* from it.

Runner-up: the launcher truck as starter. More novel, but a box launcher reads the aim angle worse, and "fast and fragile" is a poor teaching vehicle.

```
  side-view silhouette sketch (Warden)
                     ┃ mast
             ___▄▄▄▄▄┃▄______________________  ← long, thin barrel
        ____/  turret  \
   ____/▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔\____
  (o)(o)(o)(o)(o)(o)(o)(o)(o)    ← low tracked hull
```

### Concept-art prompt (one decision: the Warden's design)
> Side-view concept art of a compact tracked prototype artillery vehicle: low angular hull, small turret with a single long slender cannon, folded sensor mast, matte sand-grey paint with one bright orange accent stripe, bold ink outlines, flat cel shading, plain light background, full vehicle in frame.

(Not generated yet. One render, then an art-director critique before locking, per project rules.)

## 3. Roster and staged reveal (guess)
| Vehicle | Verb | Strong at | Weak at | Reveal | V1? |
|---|---|---|---|---|---|
| **Warden** (tracked artillery carrier) | Baseline | All-round, good slopes | Nothing special | Act 1, mission 1 | **Slice + V1** |
| **Mule** (launcher truck, HIMARS-style) | **Shoot and scoot**: long move range | Relocating off a carved pad, escaping undercuts | Low HP, poor on steep slopes | End of Act 1: a "convoy under fire" mission | **V1** |
| **Overwatch** (drone carrier) | **Spotter drones**: reveal fog and wind, one interceptor per round (the Wasp reaction, `combat.md` §3) | Night, whiteout, recon-heavy ops | Smaller loadout, lower damage per turn | Early Act 2, from the arctic station | **V1** |
| **Drift** (hover platform, alien tech) | **Hovers**: ignores craters and fall damage | Shattered terrain, unstable ground | Wind pushes it; light armor | Act 2, from the crashed alien craft | **V1** |
| **Bastion** (heavy tracked artillery) | **Heavy loadout + armor** | Boss and survive missions | Barely moves; big target | Act 2/3 | Post-V1 (or swap in for one above) |
| **Strider** (walker, alien/AI tech) | **Climbs** steep slopes to high pads | Canyon and grid maps | Expensive to build (see §5) | Act 3 | Post-V1 |
| **Silo / emplacement** | Can't move; huge defenses | Base-defense missions | Can't move | As a mission type and enemy, not a player pick | Mission content |

```mermaid
flowchart LR
    A1["Act 1 Exercise<br/>Warden → Mule"] --> A2["Act 2 Escalation<br/>Overwatch → Drift (alien)"]
    A2 --> A3["Act 3 Endgame<br/>Bastion / Strider (post-V1)"]
```

**The arc matches the weapon theme:** Act 1 is real experimental tech, Act 2 is the first recovered alien tech (Drift), Act 3 is AI/alien hybrids.

### VIGIL's side
VIGIL fields **hijacked copies of the same chassis** with its own glitch-red livery, plus automated batteries and silos. One model, two liveries: a cheap content multiplier, and the story ("it's using our own prototypes") writes itself.

## 4. Seating and suspension
How vehicles sit on terrain (pads themselves: `terrain.md` §7).
- **Sim (rules):** each vehicle samples the ground at 2–4 contact points under its footprint, then tilts its body to fit, clamped to a max tilt (guess: 25° for tracks, 18° for wheels). Past the limit, it slides or falls (fall damage, GDD §6).
- **Aim angle is world-space** (guess, recommended): 45° means 45° from level ground no matter how the hull tilts. The barrel shows it. This keeps aiming readable and the CPU's math simple.
- **Show (presentation only):** suspension springs, settle bounce on landing, track or wheel flex, hover bob. None of it touches the sim.
- **Hover exception:** Drift holds a fixed height over the highest contact point, so craters don't drop it.

## 5. Scope (game-dev check)
- **Slice: 1 vehicle (Warden).** Model, cel shading, outline, turret and barrel that rotate, settle on slopes. That's it.
- **V1: 4 vehicles** (Warden, Mule, Overwatch, Drift). Each new vehicle costs a model, rig, a verb implemented in the sim, its tests, CPU logic to use the verb, and balance passes. Budget it as a feature, not a reskin.
- **Cheapest to most expensive:** Drift (no wheels or tracks to animate) → Mule (wheels) → Warden/Bastion (tracks) → Overwatch (drones are a second actor with AI) → **Strider** (legs need IK, per-leg ground contact and much more animation). That's why Strider is post-V1.
- **Data-driven:** every vehicle is a `.tres` (HP, armor, move range, slope limit, loadout weight, verb ID), per GDD §14.
- **Cut first:** Overwatch's interceptor (keep spotting) → Drift → ship V1 with 2–3 vehicles.

> **↪ Handoff → Game Dev (Phase 3):** vehicle verbs should plug into the turn state machine as optional actions (move, deploy drone) so adding one doesn't rewrite turns. The CPU needs a per-verb "when to use it" rule from day one, or new vehicles will be dead weight in CPU hands.

## 6. Open questions for Rob
1. **Starter:** Warden (recommended), or start with something less tank-like?
2. **Movement** (GDD §16 Q2): Mule's verb and the ice/slope rules assume **limited fuel movement**. If vehicles stay fixed like classic Scorched Earth, Mule's verb becomes "redeploy to another pad once per mission" instead. Recommendation: limited movement.
3. **V1 four:** Warden, Mule, Overwatch, Drift? Or swap Bastion in for one?
4. **Names:** keep these working names, or name them yourself?
5. **Battle/Party Mode:** can players pick any unlocked vehicle, including mirror matches? Recommendation: yes.
