## Basic CPU: test-fires shots in the sim (it knows the wind), keeps the one that
## lands closest to the target, then adds aim error by difficulty.
class_name CpuAimer
extends RefCounted

## Error in degrees / power points at each difficulty (0 = perfect).
const ANGLE_ERROR := {"easy": 6.0, "normal": 2.5, "hard": 0.0}
const POWER_ERROR := {"easy": 8.0, "normal": 3.0, "hard": 0.0}


## Returns {"angle": float, "power": float, "predicted": Vector2} for the current tank.
static func choose_shot(m: MatchState, difficulty: String, rng: RandomNumberGenerator) -> Dictionary:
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
	var ae: float = ANGLE_ERROR.get(difficulty, 2.5)
	var pe: float = POWER_ERROR.get(difficulty, 3.0)
	return {
		"angle": clampf(best.angle + rng.randf_range(-ae, ae), m.rules.min_angle, m.rules.max_angle),
		"power": clampf(best.power + rng.randf_range(-pe, pe), m.rules.min_power, m.rules.max_power),
		"predicted": best.predicted,
	}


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
