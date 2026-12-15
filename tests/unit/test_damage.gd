extends GdUnitTestSuite


func test_full_damage_at_centre() -> void:
	var r := GameRules.new()
	assert_int(Damage.blast_damage(r, 0.0)).is_equal(r.blast_damage)


func test_half_damage_at_half_radius() -> void:
	var r := GameRules.new()
	assert_int(Damage.blast_damage(r, r.blast_radius * 0.5)).is_equal(int(round(r.blast_damage * 0.5)))


func test_no_damage_at_or_beyond_edge() -> void:
	var r := GameRules.new()
	assert_int(Damage.blast_damage(r, r.blast_radius)).is_equal(0)
	assert_int(Damage.blast_damage(r, r.blast_radius + 10.0)).is_equal(0)
