# Smoke test: proves CI runs on the Godot version the project is pinned to (CLAUDE.md: 4.8).
extends GdUnitTestSuite


func test_engine_is_godot_4_8() -> void:
	var v := Engine.get_version_info()
	assert_int(v.major).is_equal(4)
	assert_int(v.minor).is_equal(8)
