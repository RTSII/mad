## What one side may see about an enemy (combat.md §6). The view only ever holds
## fields allowed at the viewer's intel tier, so the UI (and the CPU) can't peek.
class_name ThreatCard
extends RefCounted

enum Tier { BASE, SCANNED, INTERCEPTED }

const FIELDS := {
	Tier.BASE: ["name", "hp", "chambered"],
	Tier.SCANNED: ["name", "hp", "chambered", "readiness"],
	Tier.INTERCEPTED: ["name", "hp", "chambered", "readiness", "angle", "power"],
}


static func view(tank: TankState, tier: Tier, readiness: int = 0) -> Dictionary:
	var all := {
		"name": tank.name,
		"hp": tank.hp,
		"chambered": GameRules.weight_name(tank.chambered),
		"readiness": readiness,
		"angle": tank.angle,
		"power": tank.power,
	}
	var out := {}
	for k in FIELDS[tier]:
		out[k] = all[k]
	return out
