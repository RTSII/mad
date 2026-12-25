## Blast damage: full at the centre, linear falloff to 0 at the blast edge.
class_name Damage
extends RefCounted


static func blast_damage(rules: GameRules, distance: float, multiplier: float = 1.0) -> int:
	if distance >= rules.blast_radius:
		return 0
	var f := 1.0 - maxf(distance, 0.0) / rules.blast_radius
	return int(round(rules.blast_damage * f * multiplier))


## Radius of the "core" zone: where a hit still does at least half damage.
## Used by the landing-zone preview (strong colour inside, faint outside).
static func core_radius(rules: GameRules) -> float:
	return rules.blast_radius * 0.5
