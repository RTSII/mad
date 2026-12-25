## Penalty-free pause (combat.md §2): freezes the whole tree and covers the
## battlefield so pausing can't buy free aiming time. Esc resumes after a short
## 3-2-1 lead-in; Q quits. Grey-box: no rewind-on-resume yet.
class_name PauseOverlay
extends Control

const LEAD_IN := 1.0

var _label: Label
var _counting := -1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.08, 0.96)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 48)
	add_child(_label)
	visible = false


func is_open() -> bool:
	return visible


func open() -> void:
	visible = true
	_counting = -1.0
	_label.text = "PAUSED\n\nEsc  resume\nQ  quit to desktop"
	get_tree().paused = true


func _process(delta: float) -> void:
	if _counting < 0.0:
		return
	_counting -= delta
	_label.text = str(ceili(_counting / LEAD_IN * 3.0))
	if _counting <= 0.0:
		_counting = -1.0
		visible = false
		get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE and _counting < 0.0:
		_counting = LEAD_IN
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_Q:
		get_tree().quit()
