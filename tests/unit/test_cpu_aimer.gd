extends GdUnitTestSuite


func _match_on_flat(wind: float) -> MatchState:
	var m := MatchState.new()
	m.setup(11, [{"name": "P1"}, {"name": "CPU", "cpu": true}])
	m.terrain.fill_flat(20.0)
	for t in m.tanks:
		t.settle(m.terrain)
	m.current = 1
	m.wind = wind
	return m


func test_hard_cpu_hits_on_flat_ground_with_wind() -> void:
	for wind in [-3.0, 0.0, 2.5]:
		var m := _match_on_flat(wind)
		var rng := RandomNumberGenerator.new()
		rng.seed = 1
		var choice := CpuAimer.choose_shot(m, "hard", rng)
		m.current_tank().angle = choice.angle
		m.current_tank().power = choice.power
		var shot := m.preview_current()
		assert_bool(shot.exploded()).is_true()
		# Lands within the blast radius of the player, so it deals damage.
		assert_float(shot.impact.distance_to(m.tanks[0].center())).is_less(m.rules.blast_radius)


func test_cpu_aims_toward_its_target() -> void:
	var m := _match_on_flat(0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var choice := CpuAimer.choose_shot(m, "normal", rng)
	# Target is to the left, so the barrel points left (angle > 90).
	assert_float(choice.angle).is_greater(90.0)


func test_easy_cpu_misses_more_than_hard() -> void:
	var total := {"easy": 0.0, "hard": 0.0}
	for diff in total.keys():
		var rng := RandomNumberGenerator.new()
		rng.seed = 2024
		for i in 10:
			var m := _match_on_flat(0.0)
			var c := CpuAimer.choose_shot(m, diff, rng)
			m.current_tank().angle = c.angle
			m.current_tank().power = c.power
			total[diff] += m.preview_current().impact.distance_to(m.tanks[0].center())
	assert_float(total.easy).is_greater(total.hard)


func test_same_seed_gives_same_cpu_shot() -> void:
	var a := CpuAimer.choose_shot(_match_on_flat(1.0), "normal", _seeded(9))
	var b := CpuAimer.choose_shot(_match_on_flat(1.0), "normal", _seeded(9))
	assert_float(a.angle).is_equal(b.angle)
	assert_float(a.power).is_equal(b.power)


func _seeded(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r
