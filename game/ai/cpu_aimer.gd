## Basic CPU: test-fires shots in the sim (it knows the wind), keeps the one that
## lands closest to the target, then adds aim error by difficulty.
## Easy/normal "walk their shots in": the error shrinks with each shot taken,
## like a human gunner correcting, so the first CPU shot is rarely a hit.
class_name CpuAimer
extends RefCounted

## Error in degrees / power points at each difficulty (0 = perfect).
const ANGLE_ERROR := {"easy": 10.0, "normal": 6.0, "hard": 0.0}
const POWER_ERROR := {"easy": 14.0, "normal": 8.0, "hard": 0.0}
## Error multiplier after N shots: 1.0 on the first shot, shrinking to this floor.
const ERROR_FLOOR := {"easy": 0.6, "normal": 0.3, "hard": 0.0}
const ERROR_DECAY_PER_SHOT := 0.25


## Returns {"angle": float, "power": float, "predicted": Vector2} for the current tank.
## shots_taken: how many shots this CPU has already fired this round.
static func choose_shot(m: MatchState, difficulty: String, rng: RandomNumberGenerator,
		shots_taken: int = 0) -> Dictionary:
	var me := m.current_tank()
	var target := _nearest_enemy(m)
	if target == null:
		return {"angle": me.angle, "power": me.power, "predicted": me.center()}
	var goal := target.center()
	var facing_right := goal.x > me.x
	var best := {"angle": me.angle, "power": me.power, "predicted": me.center(), "dist": INF}
	# Coarse sweep, then refine around the best hit.
	best = _sweep(m, me, goal, facing_right, best, 15.0, 85.0, 5.0, m.rules.min_power, 100.0, 5.0)
	var a0: float = _to_local_angle(best.angle, facing_right)
	best = _sweep(m, me, goal, facing_right, best, a0 - 5.0, a0 + 5.0, 1.0,
		best.power - 5.0, best.power + 5.0, 1.0)
	a0 = _to_local_angle(best.angle, facing_right)
	best = _sweep(m, me, goal, facing_right, best, a0 - 1.0, a0 + 1.0, 0.25,
		best.power - 1.0, best.power + 1.0, 0.25)
	var scale := error_scale(difficulty, shots_taken)
	var ae: float = ANGLE_ERROR.get(difficulty, ANGLE_ERROR.normal) * scale
	var pe: float = POWER_ERROR.get(difficulty, POWER_ERROR.normal) * scale
	return {
		"angle": clampf(best.angle + rng.randf_range(-ae, ae), m.rules.min_angle, m.rules.max_angle),
		"power": clampf(best.power + rng.randf_range(-pe, pe), m.rules.min_power, m.rules.max_power),
		"predicted": best.predicted,
	}


static func error_scale(difficulty: String, shots_taken: int) -> float:
	var floor_v: float = ERROR_FLOOR.get(difficulty, ERROR_FLOOR.normal)
	return maxf(floor_v, 1.0 - ERROR_DECAY_PER_SHOT * maxi(shots_taken, 0))


static func _sweep(m: MatchState, me: TankState, goal: Vector2, facing_right: bool, best: Dictionary,
		a_from: float, a_to: float, a_step: float, p_from: float, p_to: float, p_step: float) -> Dictionary:
	var saved_angle := me.angle
	var saved_power := me.power
	var a := maxf(a_from, 1.0)
	while a <= minf(a_to, 89.0) + 0.0001:
		var p := maxf(p_from, m.rules.min_power)
		while p <= minf(p_to, m.rules.max_power) + 0.0001:
			me.angle = a if facing_right else 180.0 - a
			me.power = p
			var shot := m.preview_current()
			if shot.exploded():
				var d := shot.impact.distance_to(goal)
				if d < best.dist:
					best = {"angle": me.angle, "power": p, "predicted": shot.impact, "dist": d}
			p += p_step
		a += a_step
	me.angle = saved_angle
	me.power = saved_power
	return best


static func _to_local_angle(world_angle: float, facing_right: bool) -> float:
	return world_angle if facing_right else 180.0 - world_angle


static func _nearest_enemy(m: MatchState) -> TankState:
	var me := m.current_tank()
	var best: TankState = null
	for t in m.tanks:
		if t == me or not t.is_alive():
			continue
		if best == null or absf(t.x - me.x) < absf(best.x - me.x):
			best = t
	return best


## Initiative spike: CPU picks a shell weight. Mostly keeps its chambered round
## (no +15), goes light to finish a weak target, sometimes heavy for burst.
static func choose_weight(m: MatchState, rng: RandomNumberGenerator) -> int:
	var me := m.current_tank()
	var target := _nearest_enemy(m)
	if target != null and target.hp <= int(m.rules.blast_damage * m.rules.weight_damage[GameRules.Weight.LIGHT]):
		return GameRules.Weight.LIGHT
	var r := rng.randf()
	if r < 0.5:
		return me.chambered
	if r < 0.75:
		return GameRules.Weight.HEAVY
	return GameRules.Weight.LIGHT
