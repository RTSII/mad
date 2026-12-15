extends GdUnitTestSuite


func _flat(height: float = 0.0) -> TerrainHeightmap:
	var t := TerrainHeightmap.new(2001, 0.5)   # 1000 m wide, room for long shots
	t.fill_flat(height)
	return t


func test_launch_velocity_matches_angle_and_power() -> void:
	var r := GameRules.new()
	var v := Ballistics.launch_velocity(r, 90.0, 100.0)
	assert_float(v.x).is_equal_approx(0.0, 0.0001)
	assert_float(v.y).is_equal_approx(r.max_launch_speed, 0.0001)
	var h := Ballistics.launch_velocity(r, 180.0, 50.0)
	assert_float(h.x).is_equal_approx(-r.max_launch_speed * 0.5, 0.0001)


func test_no_wind_range_matches_physics_formula() -> void:
	# Ground-level launch on flat ground: range = v² · sin(2θ) / g.
	var r := GameRules.new()
	var t := _flat()
	var origin := Vector2(100.0, 0.001)
	var shot := Ballistics.simulate(r, t, origin, 45.0, 80.0, 0.0)
	var v := r.max_launch_speed * 0.8
	var expected := v * v * sin(deg_to_rad(90.0)) / r.gravity
	assert_int(shot.outcome).is_equal(ShotResult.Outcome.GROUND)
	# Fixed-step integration error: within 1% of the analytic range.
	assert_float(shot.impact.x - origin.x).is_equal_approx(expected, expected * 0.01)


func test_same_inputs_give_identical_landing() -> void:
	var r := GameRules.new()
	var t := TerrainHeightmap.new()
	t.generate(7)
	var o := Vector2(40.0, t.height_at(40.0) + 2.0)
	var a := Ballistics.simulate(r, t, o, 55.0, 70.0, 1.7)
	var b := Ballistics.simulate(r, t, o, 55.0, 70.0, 1.7)
	assert_vector(a.impact).is_equal(b.impact)
	assert_int(a.path.size()).is_equal(b.path.size())


func test_tailwind_carries_further_headwind_shorter() -> void:
	var r := GameRules.new()
	var t := _flat()
	var o := Vector2(300.0, 0.001)
	var calm := Ballistics.simulate(r, t, o, 45.0, 60.0, 0.0).impact.x
	var tail := Ballistics.simulate(r, t, o, 45.0, 60.0, 2.0).impact.x
	var head := Ballistics.simulate(r, t, o, 45.0, 60.0, -2.0).impact.x
	assert_float(tail).is_greater(calm + 1.0)
	assert_float(head).is_less(calm - 1.0)


func test_shell_lands_on_the_surface() -> void:
	var r := GameRules.new()
	var t := TerrainHeightmap.new()
	t.generate(42)
	var o := Vector2(30.0, t.height_at(30.0) + 2.0)
	var shot := Ballistics.simulate(r, t, o, 60.0, 55.0, 0.0)
	assert_int(shot.outcome).is_equal(ShotResult.Outcome.GROUND)
	assert_float(shot.impact.y).is_equal_approx(t.height_at(shot.impact.x), 0.05)


func test_shot_off_the_edge_is_out_of_bounds() -> void:
	var r := GameRules.new()
	var t := TerrainHeightmap.new(101, 1.0)   # 100 m wide
	t.fill_flat(0.0)
	var shot := Ballistics.simulate(r, t, Vector2(90.0, 1.0), 30.0, 100.0, 0.0)
	assert_int(shot.outcome).is_equal(ShotResult.Outcome.OUT_OF_BOUNDS)
	assert_bool(shot.exploded()).is_false()


func test_shell_can_hit_a_tank_directly() -> void:
	var r := GameRules.new()
	var t := _flat()
	var o := Vector2(100.0, 0.001)
	# Find where a 45°/80 shot lands, put a tank on its path just before that.
	var free := Ballistics.simulate(r, t, o, 45.0, 80.0, 0.0)
	var target := free.path[free.path.size() - 20]
	var shot := Ballistics.simulate(r, t, o, 45.0, 80.0, 0.0, [target])
	assert_int(shot.outcome).is_equal(ShotResult.Outcome.TANK)
	assert_int(shot.hit_tank_index).is_equal(0)


func test_shooter_does_not_hit_itself_on_launch() -> void:
	var r := GameRules.new()
	var t := _flat()
	var shooter := Vector2(100.0, 1.0)
	var shot := Ballistics.simulate(r, t, shooter + Vector2(1.4, 1.4), 45.0, 60.0, 0.0, [shooter], 0)
	assert_int(shot.outcome).is_equal(ShotResult.Outcome.GROUND)
