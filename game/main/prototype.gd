## Grey-box prototype: P1 vs CPU on carvable terrain. Ugly on purpose.
## This script only DISPLAYS the rules in game/core + game/match (D-008):
## it reads MatchState, calls fire_current(), then animates what already happened.
extends Node3D

enum Phase { AIM, CPU_THINK, FLIGHT, OVER }

const DEPTH := 12.0            ## terrain slab thickness toward/away from camera (m)
const ANGLE_SPEED := 40.0      ## degrees per second while holding left/right
const POWER_SPEED := 30.0      ## power points per second while holding up/down
const FLIGHT_SPEED := 1.6      ## playback speed of shells (1 = real time)
const CPU_DIFFICULTY := "normal"

var match_state: MatchState
var phase: Phase = Phase.AIM
var rng := RandomNumberGenerator.new()

var _terrain_mesh: MeshInstance3D
var _tank_nodes: Array[Node3D] = []
var _shell: MeshInstance3D
var _flash: MeshInstance3D
var _trail: MeshInstance3D      ## last shot's path, left on screen to help adjust aim
var _hud: Label
var _banner: Label
var _shot: ShotResult
var _flight_t := 0.0
var _think_t := 0.0
var _cpu_choice := {}


func _ready() -> void:
	rng.randomize()
	_build_world()
	_new_round()


func _new_round() -> void:
	match_state = MatchState.new()
	match_state.setup(rng.randi(), [{"name": "P1"}, {"name": "CPU", "cpu": true}])
	for n in _tank_nodes:
		n.queue_free()
	_tank_nodes.clear()
	var colors := [Color(0.2, 0.55, 1.0), Color(1.0, 0.3, 0.25)]
	for i in match_state.tanks.size():
		_tank_nodes.append(_make_tank(colors[i % colors.size()]))
	_rebuild_terrain()
	_sync_tanks()
	_banner.text = ""
	_start_turn()


func _start_turn() -> void:
	if match_state.is_over():
		phase = Phase.OVER
		var w := match_state.tanks[match_state.winner]
		_banner.text = "%s WINS!\nPress R for a new map" % w.name
	elif match_state.current_tank().is_cpu:
		phase = Phase.CPU_THINK
		_think_t = 0.0
		_cpu_choice = CpuAimer.choose_shot(match_state, CPU_DIFFICULTY, rng)
	else:
		phase = Phase.AIM
	_update_hud()


func _process(delta: float) -> void:
	match phase:
		Phase.AIM:
			_process_aim(delta)
		Phase.CPU_THINK:
			_process_cpu(delta)
		Phase.FLIGHT:
			_process_flight(delta)
	if Input.is_action_just_pressed("ui_cancel"):
		get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			_new_round()
		elif event.keycode == KEY_F11:
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _process_aim(delta: float) -> void:
	var t := match_state.current_tank()
	var r := match_state.rules
	var turn := Input.get_axis("ui_right", "ui_left")   # left key raises angle (toward the left)
	var push := Input.get_axis("ui_down", "ui_up")
	var fine := 0.25 if Input.is_key_pressed(KEY_SHIFT) else 1.0
	t.angle = clampf(t.angle + turn * ANGLE_SPEED * fine * delta, r.min_angle, r.max_angle)
	t.power = clampf(t.power + push * POWER_SPEED * fine * delta, r.min_power, r.max_power)
	_sync_tanks()
	_update_hud()
	if Input.is_action_just_pressed("ui_accept"):
		_fire()


func _process_cpu(delta: float) -> void:
	_think_t += delta
	var t := match_state.current_tank()
	# Swing the barrel toward the chosen shot so the player can see it aim.
	var k := clampf(_think_t / 0.8, 0.0, 1.0)
	t.angle = lerpf(t.angle, _cpu_choice.angle, k)
	t.power = lerpf(t.power, _cpu_choice.power, k)
	_sync_tanks()
	_update_hud()
	if _think_t >= 1.0:
		t.angle = _cpu_choice.angle
		t.power = _cpu_choice.power
		_fire()


func _fire() -> void:
	# The rules resolve the whole shot now; we just replay it.
	_shot = match_state.fire_current()
	_flight_t = 0.0
	_shell.visible = true
	phase = Phase.FLIGHT


func _process_flight(delta: float) -> void:
	_flight_t += delta * FLIGHT_SPEED
	var step := match_state.rules.sim_step
	var i := mini(int(_flight_t / step), _shot.path.size() - 1)
	var p := _shot.path[i]
	_shell.position = Vector3(p.x, p.y, 0.0)
	_draw_trail(i)
	if i >= _shot.path.size() - 1:
		_shell.visible = false
		if _shot.exploded():
			_boom(_shot.impact)
		_rebuild_terrain()
		_sync_tanks()
		_start_turn()


func _draw_trail(up_to: int) -> void:
	var im := _trail.mesh as ImmediateMesh
	im.clear_surfaces()
	if up_to < 1:
		return
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for k in range(0, up_to + 1, 4):
		var q := _shot.path[k]
		im.surface_add_vertex(Vector3(q.x, q.y, DEPTH * 0.5 + 0.1))
	var last := _shot.path[up_to]
	im.surface_add_vertex(Vector3(last.x, last.y, DEPTH * 0.5 + 0.1))
	im.surface_end()


func _boom(at: Vector2) -> void:
	_flash.position = Vector3(at.x, at.y, 0.0)
	_flash.scale = Vector3.ONE * 0.2
	_flash.visible = true
	var tw := create_tween()
	var full := match_state.rules.blast_radius
	tw.tween_property(_flash, "scale", Vector3.ONE * full, 0.15)
	tw.tween_property(_flash, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(func(): _flash.visible = false)


# ---------- display helpers (all grey-box) ----------

func _build_world() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.7, 0.85)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.5, 0.5, 0.55)
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	add_child(sun)

	# Orthographic side view that always shows the full map width, at any aspect ratio.
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	var w := TerrainHeightmap.new().width()
	cam.size = w * 1.05
	cam.position = Vector3(w * 0.5, w * 0.25, 100.0)
	add_child(cam)

	_terrain_mesh = MeshInstance3D.new()
	var ground := StandardMaterial3D.new()
	ground.albedo_color = Color(0.45, 0.38, 0.28)
	_terrain_mesh.material_override = ground
	add_child(_terrain_mesh)

	_shell = _sphere(0.6, Color(0.1, 0.1, 0.1))
	_shell.visible = false
	add_child(_shell)
	_flash = _sphere(1.0, Color(1.0, 0.8, 0.2, 0.7))
	_flash.visible = false
	add_child(_flash)
	_trail = MeshInstance3D.new()
	_trail.mesh = ImmediateMesh.new()
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.albedo_color = Color(1, 1, 1, 0.8)
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trail.material_override = tm
	add_child(_trail)

	var ui := CanvasLayer.new()
	add_child(ui)
	_hud = Label.new()
	_hud.position = Vector2(16, 12)
	_hud.add_theme_font_size_override("font_size", 22)
	_hud.add_theme_color_override("font_outline_color", Color.BLACK)
	_hud.add_theme_constant_override("outline_size", 6)
	ui.add_child(_hud)
	_banner = Label.new()
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	_banner.add_theme_font_size_override("font_size", 56)
	_banner.add_theme_color_override("font_outline_color", Color.BLACK)
	_banner.add_theme_constant_override("outline_size", 12)
	ui.add_child(_banner)


func _rebuild_terrain() -> void:
	var t := match_state.terrain
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var zf := DEPTH * 0.5
	var zb := -DEPTH * 0.5
	for c in t.column_count() - 1:
		var x0 := c * t.column_spacing
		var x1 := (c + 1) * t.column_spacing
		var h0 := t.heights[c]
		var h1 := t.heights[c + 1]
		# Front face (toward the camera).
		st.set_normal(Vector3.BACK)
		_quad(st, Vector3(x0, 0, zf), Vector3(x1, 0, zf), Vector3(x1, h1, zf), Vector3(x0, h0, zf))
		# Top surface.
		st.set_normal(Vector3(h0 - h1, t.column_spacing, 0).normalized())
		_quad(st, Vector3(x0, h0, zf), Vector3(x1, h1, zf), Vector3(x1, h1, zb), Vector3(x0, h0, zb))
	_terrain_mesh.mesh = st.commit()


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	# Counter-clockwise seen from the front; Godot culls back faces.
	for v in [a, c, b, a, d, c]:
		st.add_vertex(v)


func _make_tank(color: Color) -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(3.0, 1.4, 3.0)
	body.mesh = box
	body.position.y = 0.7
	body.material_override = _mat(color)
	root.add_child(body)
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	pivot.position = Vector3(0, 1.0, 0)
	root.add_child(pivot)
	var barrel := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.2, 0.35, 0.35)
	barrel.mesh = bm
	barrel.position.x = 1.1
	barrel.material_override = _mat(color.darkened(0.4))
	pivot.add_child(barrel)
	add_child(root)
	return root


func _sync_tanks() -> void:
	for i in match_state.tanks.size():
		var s := match_state.tanks[i]
		var n := _tank_nodes[i]
		n.visible = s.is_alive()
		n.position = Vector3(s.x, s.y, 0.0)
		(n.get_node("Pivot") as Node3D).rotation_degrees.z = s.angle


func _update_hud() -> void:
	var m := match_state
	var lines: PackedStringArray = []
	for t in m.tanks:
		lines.append("%s  HP %d" % [t.name, t.hp])
	var arrow := "→" if m.wind > 0 else ("←" if m.wind < 0 else "·")
	lines.append("Wind %s %.1f" % [arrow, absf(m.wind)])
	var cur := m.current_tank()
	lines.append("%s's turn   Angle %.1f°   Power %.0f" % [cur.name, cur.angle, cur.power])
	lines.append("←/→ angle  ↑/↓ power  (Shift = fine)  Space fire  R new map  F11 fullscreen  Esc quit")
	_hud.text = "\n".join(lines)


func _sphere(radius: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	mi.mesh = sm
	mi.material_override = _mat(color)
	return mi


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m
