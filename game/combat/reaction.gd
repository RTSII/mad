## Bulwark timed reaction (combat.md §3). Pure functions: easy to test at the window edges.
class_name Reaction
extends RefCounted

enum Grade { NONE, MISS, GOOD, PERFECT }

## Grade a press by how far it was from impact (seconds, real time; negative = early).
static func grade(press_offset: float, rules: GameRules) -> Grade:
	var d := absf(press_offset)
	if d <= rules.perfect_window * 0.5:
		return Grade.PERFECT
	if d <= rules.good_window * 0.5:
		return Grade.GOOD
	return Grade.MISS


## Fraction of incoming blast damage removed.
static func reduction(g: Grade, rules: GameRules) -> float:
	match g:
		Grade.PERFECT:
			return rules.perfect_reduction
		Grade.GOOD:
			return rules.good_reduction
	return 0.0


## CPU defenders roll from a table instead of simulating reflexes (combat.md §7).
const CPU_TABLE := {
	"easy": {"perfect": 0.0, "good": 0.20},
	"normal": {"perfect": 0.10, "good": 0.35},
	"hard": {"perfect": 0.30, "good": 0.40},
}


static func cpu_roll(difficulty: String, rng: RandomNumberGenerator) -> Grade:
	var t: Dictionary = CPU_TABLE.get(difficulty, CPU_TABLE.normal)
	var r := rng.randf()
	if r < t.perfect:
		return Grade.PERFECT
	if r < t.perfect + t.good:
		return Grade.GOOD
	return Grade.MISS


static func grade_name(g: Grade) -> String:
	return ["", "LATE!", "BLOCKED", "DEFLECTED!"][g]
