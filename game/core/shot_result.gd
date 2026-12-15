## Outcome of one simulated shot.
class_name ShotResult
extends RefCounted

enum Outcome { GROUND, TANK, OUT_OF_BOUNDS, TIMEOUT }

var outcome: Outcome = Outcome.TIMEOUT
var impact: Vector2 = Vector2.ZERO
var hit_tank_index: int = -1                     ## which tank was hit directly, or -1
var path: PackedVector2Array = PackedVector2Array()  ## every sim step, for drawing
var flight_time: float = 0.0


func exploded() -> bool:
	return outcome == Outcome.GROUND or outcome == Outcome.TANK
