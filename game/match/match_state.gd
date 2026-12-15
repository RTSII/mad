## One round of play, rules only (D-008). Scenes call fire_current() and then
## animate the returned shot; the rules have already been applied by then.
class_name MatchState
extends RefCounted

signal turn_started(tank_index: int)

var rules: GameRules
var terrain: TerrainHeightmap
var tanks: Array[TankState] = []
var current: int = 0
var wind: float = 0.0
var winner: int = -1         ## -1 while playing; index of the last tank standing
var rng := RandomNumberGenerator.new()


func _init(p_rules: GameRules = null) -> void:
	rules = p_rules if p_rules != null else GameRules.new()


## Fresh round: seeded terrain, tanks spread across the map, first turn, first wind.
func setup(seed_value: int, tank_specs: Array) -> void:
	rng.seed = seed_value
	terrain = TerrainHeightmap.new()
	terrain.generate(seed_value)
	tanks.clear()
	var n := tank_specs.size()
	for i in n:
		var t := TankState.new()
		t.name = tank_specs[i].get("name", "Tank %d" % (i + 1))
		t.is_cpu = tank_specs[i].get("cpu", false)
		t.hp = rules.tank_max_hp
		t.x = terrain.width() * (i + 1) / float(n + 1)
		t.angle = 45.0 if t.x < terrain.width() * 0.5 else 135.0
		t.settle(terrain)
		tanks.append(t)
	current = 0
	winner = -1
	roll_wind()


func roll_wind() -> void:
	wind = snappedf(rng.randf_range(-rules.max_wind, rules.max_wind), 0.1)


func current_tank() -> TankState:
	return tanks[current]


func tank_centers() -> Array:
	var out: Array = []
	for t in tanks:
		# Dead tanks are wrecks: shells pass through them.
		out.append(t.center() if t.is_alive() else Vector2(-1e9, -1e9))
	return out


func is_over() -> bool:
	return winner >= 0


## Simulate the current tank's shot with its angle and power. No state changes.
func preview_current() -> ShotResult:
	var t := current_tank()
	return Ballistics.simulate(rules, terrain, t.muzzle(), t.angle, t.power, wind,
		tank_centers(), current)


## Fire, apply crater + damage + settling, check for a winner, advance the turn.
func fire_current() -> ShotResult:
	var shot := preview_current()
	if shot.exploded():
		apply_explosion(shot.impact)
	_check_winner()
	if not is_over():
		_advance_turn()
	return shot


func apply_explosion(at: Vector2) -> void:
	terrain.carve_circle(at, rules.blast_radius)
	for t in tanks:
		if not t.is_alive():
			continue
		var dmg := Damage.blast_damage(rules, t.center().distance_to(at))
		t.hp = maxi(t.hp - dmg, 0)
	for t in tanks:
		t.settle(terrain)


func _check_winner() -> void:
	var alive: Array[int] = []
	for i in tanks.size():
		if tanks[i].is_alive():
			alive.append(i)
	if alive.size() == 1:
		winner = alive[0]
	elif alive.is_empty():
		winner = current  # mutual destruction: shooter takes it (placeholder rule)


func _advance_turn() -> void:
	var n := tanks.size()
	for step in range(1, n + 1):
		var i := (current + step) % n
		if tanks[i].is_alive():
			current = i
			break
	roll_wind()
	turn_started.emit(current)
