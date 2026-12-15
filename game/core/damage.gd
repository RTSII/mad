## Blast damage: full at the centre, linear falloff to 0 at the blast edge.
class_name Damage
extends RefCounted


static func blast_damage(rules: GameRules, distance: float) -> int:
	if distance >= rules.blast_radius:
		return 0
	var f := 1.0 - maxf(distance, 0.0) / rules.blast_radius
	return int(round(rules.blast_damage * f))
