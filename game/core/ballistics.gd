## Fixed-step shell flight with gravity and wind (D-004: own sim, not physics bodies).
## Deterministic: same inputs → same path. The CPU uses this to preview shots.
class_name Ballistics
extends RefCounted


## Angle in degrees: 0 = right, 90 = straight up, 180 = left. Power 0..100.
static func launch_velocity(rules: GameRules, angle_deg: float, power: float) -> Vector2:
	var speed := rules.max_launch_speed * clampf(power, 0.0, 100.0) / 100.0
	var a := deg_to_rad(angle_deg)
	return Vector2(cos(a), sin(a)) * speed


## Simulate a shell until it hits ground, hits a tank, leaves the map or times out.
## tank_positions: centre of each tank (Vector2). skip_tank: the shooter (-1 = none),
## ignored until the shell has cleared it, so a tank can't hit itself on launch.
static func simulate(rules: GameRules, terrain: TerrainHeightmap, origin: Vector2,
		angle_deg: float, power: float, wind: float,
		tank_positions: Array = [], skip_tank: int = -1) -> ShotResult:
	var result := ShotResult.new()
	var pos := origin
	var vel := launch_velocity(rules, angle_deg, power)
	var accel := Vector2(wind, -rules.gravity)
	var dt := rules.sim_step
	var t := 0.0
	var cleared_shooter := skip_tank < 0
	result.path.append(pos)
	while t < rules.max_flight_time:
		# Semi-implicit Euler: update velocity, then position. Stable and cheap.
		vel += accel * dt
		var next := pos + vel * dt
		t += dt
		result.path.append(next)
		# Direct hit on a tank?
		for i in tank_positions.size():
			var d: float = next.distance_to(tank_positions[i])
			if i == skip_tank and not cleared_shooter:
				if d > rules.tank_hit_radius * 1.5:
					cleared_shooter = true
				continue
			if d <= rules.tank_hit_radius:
				result.outcome = ShotResult.Outcome.TANK
				result.hit_tank_index = i
				result.impact = next
				result.flight_time = t
				return result
		# Left or right edge of the map: gone. (Above the top is fine, it comes back down.)
		if not terrain.is_inside_x(next.x):
			result.outcome = ShotResult.Outcome.OUT_OF_BOUNDS
			result.impact = next
			result.flight_time = t
			return result
		# Ground: find where the segment crossed the surface (bisection, a few steps).
		if terrain.is_solid(next):
			var a := pos
			var b := next
			for _k in 12:
				var m := (a + b) * 0.5
				if terrain.is_solid(m):
					b = m
				else:
					a = m
			result.outcome = ShotResult.Outcome.GROUND
			result.impact = b
			result.path[result.path.size() - 1] = b
			result.flight_time = t
			return result
		pos = next
	result.outcome = ShotResult.Outcome.TIMEOUT
	result.impact = pos
	result.flight_time = t
	return result
