## One round of play, rules only (D-008).
## Simple path: fire_current() applies everything at once (round-robin grey-box).
## Initiative spike path (combat.md §13): launch_current() -> scene animates the
## shell and collects reactions -> resolve_pending(reductions). Turn order comes
## from rules.turn_mode: ROUND_ROBIN or INITIATIVE (InitiativeClock).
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
var clock: InitiativeClock
var pending_shot: ShotResult = null   ## launched, not yet resolved
var pending_weight: int = GameRules.Weight.STANDARD
var turn_quick_cost: int = 0          ## quick actions taken this turn (added on commit)
var turn_used_quick: bool = false     ## one quick action per turn
var turn_rechambered: bool = false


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
	clock = InitiativeClock.new(n, rules.max_turns_in_a_row)
	winner = -1
	pending_shot = null
	current = 0
	if rules.turn_mode == GameRules.TurnMode.INITIATIVE:
		current = clock.next_actor(_alive_flags())
	roll_wind()
	_begin_turn()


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
## weight -1 = the chambered round (STANDARD by default, so damage is unchanged).
func fire_current(weight: int = -1) -> ShotResult:
	var shot := launch_current(weight)
	resolve_pending()
	return shot


# ---- Initiative spike -------------------------------------------------------

## Ticks this turn would cost if the current tank fired `weight` now
## (shell weight + re-chamber if it isn't the loaded round + quick actions taken).
func turn_cost(weight: int) -> int:
	var t := current_tank()
	var cost := rules.weight_cost[weight] + turn_quick_cost
	if weight != t.chambered:
		cost += rules.rechamber_cost
	return cost


## Swap the loaded round. Visible to enemies (Threat Card); costs +15 when fired.
func rechamber(weight: int) -> void:
	current_tank().chambered = weight


## Foam berm quick action: raised-cosine mound berm_offset in front of the tank.
## One quick action per turn. Returns false if not allowed.
func quick_berm() -> bool:
	if turn_used_quick or is_over() or pending_shot != null:
		return false
	terrain.add_mound(berm_x(current), rules.berm_half_width, rules.berm_height)
	turn_used_quick = true
	turn_quick_cost += rules.berm_cost
	for t in tanks:
		t.settle(terrain)
	return true


## Where the current tank's berm would go (in the direction it is aiming).
func berm_x(index: int) -> float:
	var t := tanks[index]
	var dir := 1.0 if cos(deg_to_rad(t.angle)) >= 0.0 else -1.0
	return clampf(t.x + dir * rules.berm_offset, 0.0, terrain.width())


## Step 1 of a shot: simulate with the chosen weight. No damage yet.
## Firing a round other than the chambered one re-chambers it (and costs +15).
func launch_current(weight: int = -1) -> ShotResult:
	var t := current_tank()
	if weight < 0:
		weight = t.chambered
	turn_rechambered = weight != t.chambered
	pending_weight = weight
	pending_shot = preview_current()
	return pending_shot


## Alive tanks (other than the shooter) that the pending shot's blast will reach.
func threatened_tanks() -> Array[int]:
	var out: Array[int] = []
	if pending_shot == null or not pending_shot.exploded():
		return out
	for i in tanks.size():
		if i != current and tanks[i].is_alive() \
				and tanks[i].center().distance_to(pending_shot.impact) < rules.blast_radius:
			out.append(i)
	return out


## Spend a reaction charge (the scene grades the press with Reaction.grade).
func use_reaction(index: int) -> bool:
	if tanks[index].reaction_charges <= 0:
		return false
	tanks[index].reaction_charges -= 1
	return true


## Step 2: apply crater + damage (reduced per defender), add the turn's cost to
## the clock, check for a winner, advance. reductions: {tank_index: 0..1}.
func resolve_pending(reductions: Dictionary = {}) -> void:
	if pending_shot == null:
		return
	var cost := turn_cost(pending_weight)
	tanks[current].chambered = pending_weight
	if pending_shot.exploded():
		apply_explosion(pending_shot.impact, rules.weight_damage[pending_weight], reductions)
	pending_shot = null
	_end_turn(cost)


## Pass (or the turn timer ran out): no shot, pay the pass cost plus any quick action.
func pass_turn(cost: int = -1) -> void:
	if is_over() or pending_shot != null:
		return
	if cost < 0:
		cost = rules.timeout_pass_cost
	_end_turn(cost + turn_quick_cost)


func apply_explosion(at: Vector2, multiplier: float = 1.0, reductions: Dictionary = {}) -> void:
	terrain.carve_circle(at, rules.blast_radius)
	for i in tanks.size():
		var t := tanks[i]
		if not t.is_alive():
			continue
		var dmg := Damage.blast_damage(rules, t.center().distance_to(at), multiplier)
		var red: float = reductions.get(i, 0.0)
		dmg = int(round(dmg * (1.0 - clampf(red, 0.0, 1.0))))
		t.hp = maxi(t.hp - dmg, 0)
	for t in tanks:
		t.settle(terrain)


## Readiness each tank would sit at after this turn (for the rail / ghost chip).
func readiness_of(index: int) -> int:
	return clock.readiness[index]


func _alive_flags() -> Array:
	var out: Array = []
	for t in tanks:
		out.append(t.is_alive())
	return out


func _begin_turn() -> void:
	turn_quick_cost = 0
	turn_used_quick = false
	turn_rechambered = false
	tanks[current].reaction_charges = 1   # refilled at the start of your own turn


func _end_turn(cost: int) -> void:
	clock.commit(current, cost)
	_check_winner()
	if not is_over():
		_advance_turn()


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
	if rules.turn_mode == GameRules.TurnMode.INITIATIVE:
		current = clock.next_actor(_alive_flags())
	else:
		var n := tanks.size()
		for step in range(1, n + 1):
			var i := (current + step) % n
			if tanks[i].is_alive():
				current = i
				break
	roll_wind()
	_begin_turn()
	turn_started.emit(current)
