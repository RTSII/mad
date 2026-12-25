## Carvable 2D terrain stored as height columns (D-007: heightmap first).
## X runs left→right across the battlefield, Y is up. No overhangs: carving
## removes dirt inside the blast circle and whatever was above it drops down.
class_name TerrainHeightmap
extends RefCounted

var column_spacing: float = 0.5
var heights: PackedFloat32Array = PackedFloat32Array()


func _init(column_count: int = 401, spacing: float = 0.5) -> void:
	column_spacing = spacing
	heights.resize(column_count)
	heights.fill(0.0)


## Width of the battlefield in metres.
func width() -> float:
	return (heights.size() - 1) * column_spacing


func column_count() -> int:
	return heights.size()


## Fill every column with the same height (handy for tests).
func fill_flat(height: float) -> void:
	heights.fill(height)


## Rolling hills from a seed. Same seed → same terrain.
func generate(seed_value: int, base_height: float = 20.0, amplitude: float = 10.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var waves: Array = []
	for i in 4:
		waves.append({
			"freq": rng.randf_range(0.5, 3.0) * (i + 1) * TAU / width(),
			"phase": rng.randf_range(0.0, TAU),
			"amp": amplitude / float(i + 1),
		})
	for c in heights.size():
		var x := c * column_spacing
		var h := base_height
		for w in waves:
			h += w.amp * sin(x * w.freq + w.phase)
		heights[c] = maxf(h, 1.0)


## Ground height at any X (linear between columns). Outside the map → 0.
func height_at(x: float) -> float:
	if x < 0.0 or x > width():
		return 0.0
	var f := x / column_spacing
	var i := int(floor(f))
	if i >= heights.size() - 1:
		return heights[heights.size() - 1]
	return lerpf(heights[i], heights[i + 1], f - i)


func is_inside_x(x: float) -> bool:
	return x >= 0.0 and x <= width()


## True if the point is at or below the ground.
func is_solid(p: Vector2) -> bool:
	return is_inside_x(p.x) and p.y <= height_at(p.x)


## Remove dirt inside a circle. Dirt above the circle falls into the gap.
func carve_circle(center: Vector2, radius: float) -> void:
	if radius <= 0.0:
		return
	var first := maxi(0, int(ceil((center.x - radius) / column_spacing)))
	var last := mini(heights.size() - 1, int(floor((center.x + radius) / column_spacing)))
	for c in range(first, last + 1):
		var dx := c * column_spacing - center.x
		var half := sqrt(maxf(radius * radius - dx * dx, 0.0))
		var bottom := center.y - half
		var top := center.y + half
		var removed := clampf(minf(heights[c], top) - bottom, 0.0, INF)
		heights[c] = maxf(heights[c] - removed, 0.0)


## Add a smooth mound (foam berm). Raised-cosine profile: full height at the
## centre, zero at +/- half_width.
func add_mound(cx: float, half_width: float, height: float) -> void:
	if half_width <= 0.0:
		return
	var first := maxi(0, int(ceil((cx - half_width) / column_spacing)))
	var last := mini(heights.size() - 1, int(floor((cx + half_width) / column_spacing)))
	for c in range(first, last + 1):
		var dx := c * column_spacing - cx
		heights[c] += height * 0.5 * (1.0 + cos(PI * dx / half_width))
