## Readiness rail (combat.md §2 UI): chips slide toward NOW on the left.
## The ghost chip shows where the current actor would land with the selected choice.
## Grey-box: boxes and text only. Display only; reads numbers the scene hands it.
class_name ReadinessRail
extends Control

const SPAN := 240.0   ## ticks shown across the rail

var chips: Array = []          ## [{name, color, glyph, readiness, acting}]
var ghost: Dictionary = {}     ## {readiness, color, text} or empty
var mode_text := ""
var font: Font


func _ready() -> void:
	font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_state(p_chips: Array, p_ghost: Dictionary, p_mode: String) -> void:
	chips = p_chips
	ghost = p_ghost
	mode_text = p_mode
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var rail_y := h * 0.5
	draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(0, 0, w, h), Color(1, 1, 1, 0.25), false, 2.0)
	draw_line(Vector2(70, rail_y), Vector2(w - 16, rail_y), Color(1, 1, 1, 0.5), 3.0)
	draw_string(font, Vector2(10, rail_y + 7), "NOW", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#ffe3a3"))
	draw_string(font, Vector2(w - 260, 20), mode_text, HORIZONTAL_ALIGNMENT_RIGHT, 250, 15, Color(1, 1, 1, 0.75))
	if chips.is_empty():
		return
	var base := 1e9
	for c in chips:
		base = minf(base, c.readiness)
	var to_x := func(r: float) -> float:
		return 90.0 + clampf((r - base) / SPAN, 0.0, 1.0) * (w - 190.0)
	if not ghost.is_empty():
		_chip(to_x.call(ghost.readiness), rail_y, ghost.color, "", ghost.text, true, false)
	# Chips on the same tick sit side by side, next actor first (nearest NOW).
	var used: Array[float] = []
	for c in _in_turn_order():
		var x: float = to_x.call(c.readiness)
		while used.any(func(u: float) -> bool: return absf(u - x) < 80.0):
			x += 84.0
		used.append(x)
		var label := "%s +%d" % [c.name, int(c.readiness - base)]
		_chip(x, rail_y, c.color, c.glyph, label, false, c.acting)


func _in_turn_order() -> Array:
	var out := chips.duplicate()
	out.sort_custom(func(a, b) -> bool:
		if a.acting != b.acting:
			return a.acting
		return a.readiness < b.readiness)
	return out


func _chip(x: float, y: float, color: Color, glyph: String, text: String, is_ghost: bool, acting: bool) -> void:
	var r := Rect2(x - 15, y - 15, 30, 30)
	var fill := color
	if is_ghost:
		fill = Color(color, 0.30)
	draw_rect(r, fill)
	draw_rect(r, Color.WHITE if acting else Color(0, 0, 0, 0.8), false, 3.0 if acting else 2.0)
	if glyph != "":
		draw_string(font, Vector2(x - 8, y + 7), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	var ty := y - 21 if not is_ghost else y + 36
	draw_string(font, Vector2(x - 60, ty), text, HORIZONTAL_ALIGNMENT_CENTER, 120, 15,
		Color(1, 1, 1, 0.65 if is_ghost else 1.0))
