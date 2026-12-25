## Threat slow-mo ring (combat.md §3): a defender-coloured ring tightening on the
## impact point while the Bulwark window approaches. Screen-space, display only.
class_name ReactionRing
extends Control

var center := Vector2.ZERO
var radius := 0.0
var color := Color.WHITE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_ring(p_center: Vector2, p_radius: float, p_color: Color) -> void:
	center = p_center
	radius = p_radius
	color = p_color
	visible = true
	queue_redraw()


func _draw() -> void:
	if radius <= 0.0:
		return
	draw_arc(center, radius, 0.0, TAU, 64, Color(0, 0, 0, 0.7), 9.0)
	draw_arc(center, radius, 0.0, TAU, 64, color, 5.0)
	draw_string(ThemeDB.fallback_font, center + Vector2(-120, -radius - 14), "SPACE = BULWARK",
		HORIZONTAL_ALIGNMENT_CENTER, 240, 20, color)
