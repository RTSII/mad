extends GdUnitTestSuite
## Initiative spike tests (combat.md §13).


func _alive(n: int) -> Array:
	var a: Array = []
	for i in n:
		a.append(true)
	return a


func _init_match(seed_value: int = 5) -> MatchState:
	var r := GameRules.new()
	r.turn_mode = GameRules.TurnMode.INITIATIVE
	var m := MatchState.new(r)
	m.setup(seed_value, [{"name": "P1"}, {"name": "CPU", "cpu": true}])
	return m


func _harmless(m: MatchState) -> void:
	# Tiny straight-up lob: lands by the shooter, outside nobody's blast but its own.
	m.current_tank().angle = 90.0
	m.current_tank().power = 5.0


# ---- clock ----

func test_clock_picks_lowest_readiness() -> void:
	var c := InitiativeClock.new(3)
	c.readiness = [120, 40, 90] as Array[int]
	assert_int(c.next_actor(_alive(3))).is_equal(1)


func test_clock_skips_dead_actors() -> void:
	var c := InitiativeClock.new(3)
	c.readiness = [120, 40, 90] as Array[int]
	assert_int(c.next_actor([true, false, true])).is_equal(2)


func test_tie_goes_to_whoever_waited_longest_then_slot_order() -> void:
	var c := InitiativeClock.new(3)
	assert_int(c.next_actor(_alive(3))).is_equal(0)   # all fresh: slot order
	c.commit(2, 50)
	c.commit(0, 50)
	c.readiness = [50, 50, 50] as Array[int]
	# 1 never acted (waited longest), then 2 (acted before 0).
	assert_int(c.next_actor(_alive(3))).is_equal(1)
	c.commit(1, 0)
	assert_int(c.next_actor(_alive(3))).is_equal(2)


func test_no_more_than_two_turns_in_a_row() -> void:
	var c := InitiativeClock.new(2, 2)
	c.readiness = [0, 1000] as Array[int]
	var a := c.next_actor(_alive(2))
	c.commit(a, 60)
	var b := c.next_actor(_alive(2))
	c.commit(b, 60)
	assert_int(a).is_equal(0)
	assert_int(b).is_equal(0)
	assert_int(c.streak_of(0)).is_equal(2)
	# Actor 0 is still far lower, but a third turn in a row is not allowed.
	assert_int(c.next_actor(_alive(2))).is_equal(1)
	c.commit(1, 60)
	assert_int(c.next_actor(_alive(2))).is_equal(0)


func test_costs_add() -> void:
	var c := InitiativeClock.new(2)
	c.commit(0, 60)
	c.commit(0, 140)
	assert_int(c.readiness[0]).is_equal(200)
	assert_int(c.preview(0, 100)).is_equal(300)
	assert_int(c.readiness[0]).is_equal(200)   # preview changes nothing


func test_same_seed_and_inputs_give_same_turn_order() -> void:
	var orders: Array = []
	for run in 2:
		var m := _init_match(11)
		var order: Array[int] = []
		var weights := [0, 2, 1, 0, 0, 2, 1, 1]
		for w in weights:
			order.append(m.current)
			_harmless(m)
			m.fire_current(w)
		orders.append(order)
	assert_array(orders[0]).is_equal(orders[1])


func test_light_shots_buy_extra_turns_in_initiative_mode() -> void:
	var m := _init_match()
	assert_int(m.current).is_equal(0)
	_harmless(m)
	m.fire_current(GameRules.Weight.LIGHT)       # P1 at 60 + 15 re-chamber = 75
	assert_int(m.current).is_equal(1)
	_harmless(m)
	m.fire_current(GameRules.Weight.HEAVY)       # CPU at 140 + 15 = 155
	assert_int(m.current).is_equal(0)
	_harmless(m)
	m.fire_current(GameRules.Weight.LIGHT)       # P1 at 135 (light is chambered now)
	assert_int(m.readiness_of(0)).is_equal(135)
	assert_int(m.current).is_equal(0)            # 135 < 155: light tempo buys P1 another turn
	_harmless(m)
	m.fire_current(GameRules.Weight.LIGHT)       # P1 at 195, and that was 2 in a row
	assert_int(m.current).is_equal(1)


func test_round_robin_mode_ignores_readiness() -> void:
	var m := MatchState.new()
	m.setup(5, [{"name": "P1"}, {"name": "CPU", "cpu": true}])
	_harmless(m)
	m.fire_current(GameRules.Weight.LIGHT)
	_harmless(m)
	m.fire_current(GameRules.Weight.HEAVY)
	assert_int(m.current).is_equal(0)
	_harmless(m)
	m.fire_current(GameRules.Weight.LIGHT)
	assert_int(m.current).is_equal(1)


# ---- costs ----

func test_rechamber_adds_15_ticks() -> void:
	var m := _init_match()
	assert_int(m.current_tank().chambered).is_equal(GameRules.Weight.STANDARD)
	assert_int(m.turn_cost(GameRules.Weight.STANDARD)).is_equal(100)
	assert_int(m.turn_cost(GameRules.Weight.HEAVY)).is_equal(140 + 15)
	_harmless(m)
	m.fire_current(GameRules.Weight.HEAVY)
	assert_int(m.readiness_of(0)).is_equal(155)
	assert_int(m.tanks[0].chambered).is_equal(GameRules.Weight.HEAVY)


func test_timer_expiry_applies_the_pass_cost() -> void:
	var m := _init_match()
	m.pass_turn()
	assert_int(m.readiness_of(0)).is_equal(m.rules.timeout_pass_cost)
	assert_int(m.current).is_equal(1)


func test_berm_cost_adds_to_the_shot() -> void:
	var m := _init_match()
	assert_bool(m.quick_berm()).is_true()
	assert_bool(m.quick_berm()).is_false()     # one quick action per turn
	assert_int(m.turn_cost(GameRules.Weight.STANDARD)).is_equal(130)
	_harmless(m)
	m.fire_current()
	assert_int(m.readiness_of(0)).is_equal(130)


func test_reaction_charge_refills_at_start_of_own_turn() -> void:
	var m := _init_match()
	assert_bool(m.use_reaction(1)).is_true()
	assert_bool(m.use_reaction(1)).is_false()
	_harmless(m)
	m.fire_current()
	assert_int(m.current).is_equal(1)
	assert_int(m.tanks[1].reaction_charges).is_equal(1)


func test_heavy_does_more_damage_and_reduction_cuts_it() -> void:
	var m := _init_match()
	var at := m.tanks[1].center()
	m.apply_explosion(at, m.rules.weight_damage[GameRules.Weight.HEAVY], {})
	var heavy_dmg := m.rules.tank_max_hp - m.tanks[1].hp
	assert_int(heavy_dmg).is_equal(75)              # 50 x 1.5
	var m2 := _init_match()
	m2.apply_explosion(m2.tanks[1].center(), 1.0, {1: m2.rules.good_reduction})
	assert_int(m2.rules.tank_max_hp - m2.tanks[1].hp).is_equal(30)   # 50 x 0.6


# ---- reaction grading at the window edges ----

func test_reaction_grades_at_window_edges() -> void:
	var r := GameRules.new()
	var p := r.perfect_window * 0.5   # 0.075
	var g := r.good_window * 0.5      # 0.175
	assert_int(Reaction.grade(0.0, r)).is_equal(Reaction.Grade.PERFECT)
	assert_int(Reaction.grade(p, r)).is_equal(Reaction.Grade.PERFECT)
	assert_int(Reaction.grade(-p, r)).is_equal(Reaction.Grade.PERFECT)
	assert_int(Reaction.grade(p + 0.001, r)).is_equal(Reaction.Grade.GOOD)
	assert_int(Reaction.grade(-g, r)).is_equal(Reaction.Grade.GOOD)
	assert_int(Reaction.grade(g + 0.001, r)).is_equal(Reaction.Grade.MISS)
	assert_int(Reaction.grade(-g - 0.001, r)).is_equal(Reaction.Grade.MISS)
	assert_float(Reaction.reduction(Reaction.Grade.PERFECT, r)).is_equal(0.75)
	assert_float(Reaction.reduction(Reaction.Grade.GOOD, r)).is_equal_approx(0.40, 0.0001)
	assert_float(Reaction.reduction(Reaction.Grade.MISS, r)).is_equal(0.0)


func test_cpu_reaction_rolls_follow_the_table() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var counts := {Reaction.Grade.PERFECT: 0, Reaction.Grade.GOOD: 0, Reaction.Grade.MISS: 0}
	for i in 4000:
		counts[Reaction.cpu_roll("normal", rng)] += 1
	assert_float(counts[Reaction.Grade.PERFECT] / 4000.0).is_between(0.07, 0.13)
	assert_float(counts[Reaction.Grade.GOOD] / 4000.0).is_between(0.31, 0.39)
	for i in 500:
		assert_int(Reaction.cpu_roll("easy", rng)).is_not_equal(Reaction.Grade.PERFECT)


# ---- foam berm ----

func test_berm_adds_exact_column_heights() -> void:
	var t := TerrainHeightmap.new(21, 1.0)
	t.fill_flat(10.0)
	t.add_mound(10.0, 3.0, 4.0)
	# Raised cosine: h * 0.5 * (1 + cos(pi * dx / hw)).
	assert_float(t.heights[10]).is_equal_approx(14.0, 0.0001)
	assert_float(t.heights[11]).is_equal_approx(10.0 + 2.0 * (1.0 + cos(PI / 3.0)), 0.0001)  # 13.0
	assert_float(t.heights[12]).is_equal_approx(10.0 + 2.0 * (1.0 + cos(PI * 2.0 / 3.0)), 0.0001)  # 11.0
	assert_float(t.heights[13]).is_equal_approx(10.0, 0.0001)
	assert_float(t.heights[7]).is_equal_approx(10.0, 0.0001)
	assert_float(t.heights[9]).is_equal_approx(13.0, 0.0001)
	assert_float(t.heights[0]).is_equal(10.0)
	assert_float(t.heights[20]).is_equal(10.0)


# ---- Threat Card ----

func test_base_threat_card_hides_higher_tier_fields() -> void:
	var tank := TankState.new()
	tank.name = "P1"
	tank.chambered = GameRules.Weight.HEAVY
	var base := ThreatCard.view(tank, ThreatCard.Tier.BASE, 77)
	assert_array(base.keys()).contains_exactly_in_any_order(["name", "hp", "chambered"])
	assert_str(base.chambered).is_equal("HEAVY")
	var scanned := ThreatCard.view(tank, ThreatCard.Tier.SCANNED, 77)
	assert_bool(scanned.has("angle")).is_false()
	assert_int(scanned.readiness).is_equal(77)
	assert_bool(ThreatCard.view(tank, ThreatCard.Tier.INTERCEPTED).has("power")).is_true()


# ---- metrics ----

func test_metrics_average_wait_and_shares() -> void:
	var s := SpikeMetrics.new()
	s.start_round("INITIATIVE", 0.0)
	s.turn_started(0, 0.0)
	s.turn_started(1, 5.0)
	s.turn_started(0, 10.0)
	s.turn_started(0, 30.0)
	s.human_turn_done(GameRules.Weight.STANDARD, false)
	s.human_turn_done(GameRules.Weight.LIGHT, false)
	s.human_turn_done(GameRules.Weight.STANDARD, true)
	s.human_turn_done(GameRules.Weight.STANDARD, false)
	s.reaction(Reaction.Grade.GOOD)
	s.reaction(Reaction.Grade.MISS)
	s.end_round(120.0)
	assert_float(s.avg_wait()).is_equal_approx(15.0, 0.0001)
	assert_float(s.non_standard_share()).is_equal_approx(0.5, 0.0001)
	assert_float(s.good_plus_rate()).is_equal_approx(0.5, 0.0001)
	assert_float(s.round_minutes()).is_equal_approx(2.0, 0.0001)
