extends GdUnitTestSuite


func test_generate_is_deterministic_for_a_seed() -> void:
	var a := TerrainHeightmap.new()
	var b := TerrainHeightmap.new()
	a.generate(1234)
	b.generate(1234)
	assert_array(Array(a.heights)).is_equal(Array(b.heights))


func test_different_seeds_give_different_terrain() -> void:
	var a := TerrainHeightmap.new()
	var b := TerrainHeightmap.new()
	a.generate(1)
	b.generate(2)
	assert_bool(Array(a.heights) == Array(b.heights)).is_false()


func test_generated_heights_are_positive() -> void:
	var t := TerrainHeightmap.new()
	t.generate(99)
	for h in t.heights:
		assert_float(h).is_greater_equal(1.0)


func test_height_at_interpolates_between_columns() -> void:
	var t := TerrainHeightmap.new(3, 1.0)
	t.heights = PackedFloat32Array([0.0, 10.0, 20.0])
	assert_float(t.height_at(0.5)).is_equal_approx(5.0, 0.0001)
	assert_float(t.height_at(1.5)).is_equal_approx(15.0, 0.0001)
	assert_float(t.height_at(2.0)).is_equal_approx(20.0, 0.0001)


func test_carve_at_surface_digs_a_bowl_radius_deep_at_centre() -> void:
	var t := TerrainHeightmap.new(101, 1.0)
	t.fill_flat(20.0)
	t.carve_circle(Vector2(50.0, 20.0), 5.0)
	# Centre column loses exactly the radius (circle bottom is 5 m below the surface).
	assert_float(t.heights[50]).is_equal_approx(15.0, 0.0001)
	# 3 m off-centre: bottom of circle is 20 - sqrt(25 - 9) = 16.
	assert_float(t.heights[53]).is_equal_approx(16.0, 0.0001)
	assert_float(t.heights[47]).is_equal_approx(16.0, 0.0001)


func test_carve_leaves_columns_outside_radius_untouched() -> void:
	var t := TerrainHeightmap.new(101, 1.0)
	t.fill_flat(20.0)
	t.carve_circle(Vector2(50.0, 20.0), 5.0)
	assert_float(t.heights[44]).is_equal(20.0)
	assert_float(t.heights[56]).is_equal(20.0)
	assert_float(t.heights[0]).is_equal(20.0)


func test_buried_blast_drops_the_dirt_above_it() -> void:
	# Blast 10 m underground: removes a 2r-tall slice from the centre column, dirt above falls.
	var t := TerrainHeightmap.new(101, 1.0)
	t.fill_flat(30.0)
	t.carve_circle(Vector2(50.0, 20.0), 4.0)
	assert_float(t.heights[50]).is_equal_approx(22.0, 0.0001)


func test_carve_in_the_air_changes_nothing() -> void:
	var t := TerrainHeightmap.new(101, 1.0)
	t.fill_flat(10.0)
	t.carve_circle(Vector2(50.0, 30.0), 5.0)
	for h in t.heights:
		assert_float(h).is_equal(10.0)


func test_carve_never_goes_below_zero() -> void:
	var t := TerrainHeightmap.new(101, 1.0)
	t.fill_flat(2.0)
	t.carve_circle(Vector2(50.0, 0.0), 10.0)
	assert_float(t.heights[50]).is_equal(0.0)


func test_carve_at_map_edge_does_not_crash_and_clips() -> void:
	var t := TerrainHeightmap.new(11, 1.0)
	t.fill_flat(10.0)
	t.carve_circle(Vector2(0.0, 10.0), 3.0)
	assert_float(t.heights[0]).is_equal_approx(7.0, 0.0001)
	assert_float(t.heights[10]).is_equal(10.0)
