extends GdUnitTestSuite


func _two_tank_match(seed_value: int = 5) -> MatchState:
	var m := MatchState.new()
	m.setup(seed_value, [{"name": "P1"}, {"name": "CPU", "cpu": true}])
	return m


func test_setup_places_tanks_on_the_ground_facing_each_other() -> void:
	var m := _two_tank_match()
	assert_int(m.tanks.size()).is_equal(2)
	for t in m.tanks:
		assert_float(t.y).is_equal_approx(m.terrain.height_at(t.x), 0.0001)
		assert_int(t.hp).is_equal(m.rules.tank_max_hp)
	assert_float(m.tanks[0].x).is_less(m.tanks[1].x)
	assert_float(m.tanks[0].angle).is_less(90.0)
	assert_float(m.tanks[1].angle).is_greater(90.0)


func test_wind_stays_within_limits() -> void:
	var m := _two_tank_match()
	for i in 200:
		m.roll_wind()
		assert_float(absf(m.wind)).is_less_equal(m.rules.max_wind)


func test_turn_passes_to_the_other_tank_after_a_miss() -> void:
	var m := _two_tank_match()
	m.current_tank().angle = 90.0
	m.current_tank().power = 5.0   # tiny lob, lands near itself, nobody dies
	m.fire_current()
	assert_int(m.current).is_equal(1)
	assert_bool(m.is_over()).is_false()


func test_explosion_carves_terrain_and_damages_tank_in_radius() -> void:
	var m := _two_tank_match()
	var target := m.tanks[1]
	var ground_before := m.terrain.height_at(target.x)
	m.apply_explosion(Vector2(target.x, target.y))
	assert_float(m.terrain.height_at(target.x)).is_less(ground_before)
	assert_int(target.hp).is_less(m.rules.tank_max_hp)
	# Tank dropped into the new crater.
	assert_float(target.y).is_equal_approx(m.terrain.height_at(target.x), 0.0001)
	# Far tank untouched.
	assert_int(m.tanks[0].hp).is_equal(m.rules.tank_max_hp)


func test_killing_the_last_enemy_ends_the_round() -> void:
	var m := _two_tank_match()
	m.tanks[1].hp = 1
	m.apply_explosion(m.tanks[1].center())
	m._check_winner()
	assert_bool(m.is_over()).is_true()
	assert_int(m.winner).is_equal(0)


func test_dead_tank_turn_is_skipped() -> void:
	var m := MatchState.new()
	m.setup(3, [{"name": "A"}, {"name": "B"}, {"name": "C"}])
	m.tanks[1].hp = 0
	m._advance_turn()
	assert_int(m.current).is_equal(2)
