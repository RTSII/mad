## Grey-box prototype: P1 vs CPU on carvable terrain. Ugly on purpose.
## This script only DISPLAYS the rules in game/core + game/match (D-008):
## it reads MatchState, calls fire_current(), then animates what already happened.
extends Node3D

enum Phase { AIM, CPU_THINK, FLIGHT, OVER }

const DEPTH := 12.0             ## terrain slab thickness toward/away from camera (m)
const FRONT_Z := DEPTH * 0.5 + 0.2
const FLIGHT_SPEED := 1.6       ## playback speed of shells (1 = real time)
const CPU_DIFFICULTY := "normal"
const CPU_THINK_TIME := 2.2     ## seconds the CPU "aims" before firing
const HOLD_DELAY := 0.3         ## tap = one step; hold longer than this = continuous
const ASSIST_ARC_FRACTION := 0.35  ## aim assist shows only the first part of the arc

const COL_TRAIL := Color(1.0, 0.95, 0.2)
const COL_OUTLINE := Color(0.05, 0.05, 0.08)
const COL_CORE := Color(1.0, 0.15, 0.1, 0.95)
const COL_SPLASH := Color(1.0, 0.75, 0.2, 0.45)
const COL_P1 := Color(0.2, 0.55, 1.0)
const COL_CPU := Color(1.0, 0.3, 0.25)

var match_state: MatchState
var settings := PlayerSettings.new()
var phase: Phase = Phase.AIM
var rng := RandomNumberGenerator.new()

var _terrain_mesh: MeshInstance3D
var _tank_nodes: Array[Node3D] = []
var _shell: MeshInstance3D
var _flash: MeshInstance3D
var _trail: MeshInstance3D
var _assist_arc: MeshInstance3D
var _zone: MeshInstance3D
var _streaks: Array[MeshInstance3D] = []
var _shot: ShotResult
var _flight_t := 0.0
var _think_t := 0.0
var _cpu_choice := {}
var _cpu_shots := {}            ## tank index -> shots fired this round
var _last_aim := {}             ## tank index -> "angle / power" of its previous shot
var _hold := {"angle": 0.0, "power": 0.0}
var _preview_key := ""

# HUD
var _hp_bars: Array[ProgressBar] = []
var _hp_labels: Array[Label] = []
var _wind_gauge: WindGauge
var _angle_label: Label
var _power_bar: ProgressBar
var _power_label: Label
var _last_label: Label
var _turn_label: Label
var _assist_label: Label
var _banner: Label


func _ready() -> void:
	rng.randomize()
	_build_world()
	_build_hud()
	_new_round()


func _new_round() -> void:
	match_state = MatchState.new()
	match_state.setup(rng.randi(), [{"name": "P1"}, {"name": "CPU", "cpu": true}])
	for n in _tank_nodes:
		n.queue_free()
	_tank_nodes.clear()
	var colors := [COL_P1, COL_CPU]
	for i in match_state.tanks.size():
		_tank_nodes.append(_make_tank(colors[i % colors.size()]))
	_cpu_shots.clear()
	_last_aim.clear()
	(_trail.mesh as ImmediateMesh).clear_surfaces()
	_rebuild_terrain()
	_sync_tanks()
	_banner.text = ""
	_start_turn()


func _start_turn() -> void:
	_preview_key = ""
	if match_state.is_over():
		phase = Phase.OVER
		var w := match_state.tanks[match_state.winner]
		_banner.text = "%s WINS!\nPress R for a new map" % w.name
		_clear_assist()
	elif match_state.current_tank().is_cpu:
		phase = Phase.CPU_THINK
		_think_t = 0.0
		var shots: int = _cpu_shots.get(match_state.current, 0)
		_cpu_choice = CpuAimer.choose_shot(match_state, CPU_DIFFICULTY, rng, shots)
		_clear_assist()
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
	_process_streaks(delta)
	if Input.is_action_just_pressed("ui_cancel"):
		get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R:
				_new_round()
			KEY_TAB:
				settings.aim_assist = not settings.aim_assist
				_preview_key = ""
				if not settings.aim_assist:
					_clear_assist()
				_update_hud()
			KEY_F11:
				var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


# ---------- aiming ----------

func _process_aim(delta: float) -> void:
	var t := match_state.current_tank()
	var r := match_state.rules
	var fine := Input.is_key_pressed(KEY_SHIFT)
	# Left key swings the barrel toward the left (angle up), right toward the right.
	var a_step := _held_step("angle", "ui_left", "ui_right", delta, 0.2 if fine else 1.0, 6.0 if fine else 30.0)
	var p_step := _held_step("power", "ui_up", "ui_down", delta, 0.2 if fine else 1.0, 6.0 if fine else 25.0)
	t.angle = clampf(snappedf(t.angle + a_step, 0.1), r.min_angle, r.max_angle)
	t.power = clampf(snappedf(t.power + p_step, 0.1), r.min_power, r.max_power)
	_sync_tanks()
	_update_assist()
	_update_hud()
	if Input.is_action_just_pressed("ui_accept"):
		_fire()


## Tap = exactly one step. Hold = continuous, ramping up to max_rate units/second.
func _held_step(key: String, plus: String, minus: String, delta: float, unit: float, max_rate: float) -> float:
	var dir := 0.0
	if Input.is_action_pressed(plus):
		dir += 1.0
	if Input.is_action_pressed(minus):
		dir -= 1.0
	if dir == 0.0:
		_hold[key] = 0.0
		return 0.0
	if Input.is_action_just_pressed(plus) or Input.is_action_just_pressed(minus):
		_hold[key] = 0.0
		return dir * unit
	_hold[key] += delta
	if _hold[key] < HOLD_DELAY:
		return 0.0
	var ramp := clampf((_hold[key] - HOLD_DELAY) / 1.0, 0.0, 1.0)
	return dir * lerpf(unit * 4.0, max_rate, ramp) * delta


func _process_cpu(delta: float) -> void:
	_think_t += delta
	var t := match_state.current_tank()
	# Swing the barrel slowly toward the chosen shot so the player sees it aim.
	var k := clampf(delta * 2.5, 0.0, 1.0)
	t.angle = lerpf(t.angle, _cpu_choice.angle, k)
	t.power = lerpf(t.power, _cpu_choice.power, k)
	_sync_tanks()
	_update_hud()
	if _think_t >= CPU_THINK_TIME:
		t.angle = _cpu_choice.angle
		t.power = _cpu_choice.power
		_cpu_shots[match_state.current] = _cpu_shots.get(match_state.current, 0) + 1
		_fire()


func _fire() -> void:
	var t := match_state.current_tank()
	_last_aim[match_state.current] = "%s / %.1f" % [_angle_text(t.angle), t.power]
	_clear_assist()
	# The rules resolve the whole shot now; we just replay it.
	_shot = match_state.fire_current()
	_flight_t = 0.0
	_shell.visible = true
	phase = Phase.FLIGHT


func _process_flight(delta: float) -> void:
	_flight_t += delta * FLIGHT_SPEED
	var i := mini(int(_flight_t / match_state.rules.sim_step), _shot.path.size() - 1)
	var p := _shot.path[i]
	_shell.position = Vector3(p.x, p.y, FRONT_Z)
	_draw_ribbon(_trail.mesh as ImmediateMesh, _shot.path, i, 0.9, true)
	if i >= _shot.path.size() - 1:
		_shell.visible = false
		if _shot.exploded():
			_boom(_shot.impact)
		_rebuild_terrain()
		_sync_tanks()
		_start_turn()


# ---------- aim assist: partial arc + landing zone ----------

func _update_assist() -> void:
	if not settings.aim_assist:
		return
	var t := match_state.current_tank()
	var key := "%.2f|%.2f|%d" % [t.angle, t.power, match_state.current]
	if key == _preview_key:
		return
	_preview_key = key
	var shot := match_state.preview_current()
	var shown := int(shot.path.size() * ASSIST_ARC_FRACTION)
	_draw_ribbon(_assist_arc.mesh as ImmediateMesh, shot.path, shown, 0.45, false)
	if shot.exploded():
		_draw_zone(shot.impact.x)
	else:
		(_zone.mesh as ImmediateMesh).clear_surfaces()


func _clear_assist() -> void:
	(_assist_arc.mesh as ImmediateMesh).clear_surfaces()
	(_zone.mesh as ImmediateMesh).clear_surfaces()


## Ground band under the predicted impact: faint outer splash, strong inner core.
func _draw_zone(cx: float) -> void:
	var im := _zone.mesh as ImmediateMesh
	im.clear_surfaces()
	var r := match_state.rules
	var core := Damage.core_radius(r)
	_zone_band(im, cx, r.blast_radius, COL_SPLASH, 1.2, 3.0, 0.0)
	_zone_band(im, cx, core, COL_CORE, 1.6, 3.6, 0.05)
	# Edge ticks so the left-to-right width reads at a glance.
	var terrain := match_state.terrain
	for edge in [-r.blast_radius, r.blast_radius]:
		var ex: float = clampf(cx + edge, 0.0, terrain.width())
		var ey := terrain.height_at(ex)
		_bar(im, ex, ey - 3.0, ey + 4.0, 0.35, Color(COL_SPLASH, 0.9), 0.1)
	# Beacon: a tall marker above the impact point so it reads from anywhere.
	var gy := terrain.height_at(cx)
	_bar(im, cx, gy, gy + 14.0, 0.6, COL_CORE, 0.15)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	im.surface_set_color(COL_CORE)
	for v in [Vector3(cx, gy + 14.0, FRONT_Z + 0.15), Vector3(cx - 2.0, gy + 17.0, FRONT_Z + 0.15), Vector3(cx + 2.0, gy + 17.0, FRONT_Z + 0.15)]:
		im.surface_add_vertex(v)
	im.surface_end()


func _bar(im: ImmediateMesh, x: float, y0: float, y1: float, width: float, color: Color, dz: float) -> void:
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	im.surface_set_color(color)
	var z := FRONT_Z + dz
	_tri_quad(im, Vector3(x - width * 0.5, y0, z), Vector3(x + width * 0.5, y0, z),
		Vector3(x + width * 0.5, y1, z), Vector3(x - width * 0.5, y1, z))
	im.surface_end()


## Band hugging the ground surface on the camera-facing side, from `below` under
## the surface to `above` over it, across the given radius.
func _zone_band(im: ImmediateMesh, cx: float, radius: float, color: Color, above: float, below: float, dz: float) -> void:
	var terrain := match_state.terrain
	var x0 := maxf(cx - radius, 0.0)
	var x1 := minf(cx + radius, terrain.width())
	if x1 <= x0:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	im.surface_set_color(color)
	var z := FRONT_Z + dz
	var steps := maxi(2, int((x1 - x0) / 0.5))
	for s in steps:
		var xa := lerpf(x0, x1, s / float(steps))
		var xb := lerpf(x0, x1, (s + 1) / float(steps))
		var ya := terrain.height_at(xa)
		var yb := terrain.height_at(xb)
		_tri_quad(im, Vector3(xa, ya - below, z), Vector3(xb, yb - below, z),
			Vector3(xb, yb + above, z), Vector3(xa, ya + above, z))
	im.surface_end()


# ---------- drawing helpers ----------

## Thick camera-facing line along a path. Optional dark outline for contrast.
func _draw_ribbon(im: ImmediateMesh, path: PackedVector2Array, up_to: int, width: float, outline: bool) -> void:
	im.clear_surfaces()
	if up_to < 2:
		return
	var pts: PackedVector2Array = []
	for k in range(0, up_to, 3):
		pts.append(path[k])
	pts.append(path[up_to])
	if pts.size() < 2:
		return
	if outline:
		_ribbon_strip(im, pts, width * 2.0, COL_OUTLINE, FRONT_Z + 0.4)
		_ribbon_strip(im, pts, width, COL_TRAIL, FRONT_Z + 0.5)
	else:
		_ribbon_strip(im, pts, width, Color(1, 1, 1, 0.9), FRONT_Z + 0.5)


func _ribbon_strip(im: ImmediateMesh, pts: PackedVector2Array, width: float, color: Color, z: float) -> void:
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	im.surface_set_color(color)
	for k in pts.size():
		var a := pts[maxi(k - 1, 0)]
		var b := pts[mini(k + 1, pts.size() - 1)]
		var dir := (b - a).normalized()
		var n := Vector2(-dir.y, dir.x) * width * 0.5
		im.surface_add_vertex(Vector3(pts[k].x + n.x, pts[k].y + n.y, z))
		im.surface_add_vertex(Vector3(pts[k].x - n.x, pts[k].y - n.y, z))
	im.surface_end()


func _tri_quad(im: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v in [a, b, c, a, c, d]:
		im.surface_add_vertex(v)


func _boom(at: Vector2) -> void:
	_flash.position = Vector3(at.x, at.y, FRONT_Z)
	_flash.scale = Vector3.ONE * 0.2
	_flash.visible = true
	var tw := create_tween()
	var full := match_state.rules.blast_radius
	tw.tween_property(_flash, "scale", Vector3.ONE * full, 0.15)
	tw.tween_property(_flash, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(func(): _flash.visible = false)


## Wind streaks drifting across the sky: speed and direction follow the wind.
func _process_streaks(delta: float) -> void:
	var w := TerrainHeightmap.new().width()
	var speed := match_state.wind * 9.0
	for s in _streaks:
		s.position.x += speed * delta
		if s.position.x > w + 10.0:
			s.position.x = -10.0
		elif s.position.x < -10.0:
			s.position.x = w + 10.0
		var mesh := s.mesh as BoxMesh
		mesh.size.x = 1.0 + absf(match_state.wind) * 1.5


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
	# Lowered so the ground sits above the bottom aim panel.
	cam.position = Vector3(w * 0.5, w * 0.17, 100.0)
	add_child(cam)

	_terrain_mesh = MeshInstance3D.new()
	var ground := StandardMaterial3D.new()
	ground.albedo_color = Color(0.45, 0.38, 0.28)
	_terrain_mesh.material_override = ground
	add_child(_terrain_mesh)

	_shell = _sphere(0.9, Color(0.1, 0.1, 0.1))
	_shell.visible = false
	add_child(_shell)
	_flash = _sphere(1.0, Color(1.0, 0.8, 0.2, 0.7))
	_flash.visible = false
	add_child(_flash)
	_trail = _overlay_mesh(false)   # opaque so the depth test keeps yellow over its outline
	_assist_arc = _overlay_mesh()
	_zone = _overlay_mesh()

	for i in 28:
		var s := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(3.0, 0.15, 0.1)
		s.mesh = b
		s.material_override = _unshaded(Color(1, 1, 1, 0.35))
		s.position = Vector3(rng.randf_range(0, w), rng.randf_range(45, 110), -DEPTH)
		add_child(s)
		_streaks.append(s)


func _overlay_mesh(transparent: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ImmediateMesh.new()
	var m := _unshaded(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	add_child(mi)
	return mi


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
		st.set_normal(Vector3.BACK)
		_quad(st, Vector3(x0, 0, zf), Vector3(x1, 0, zf), Vector3(x1, h1, zf), Vector3(x0, h0, zf))
		st.set_normal(Vector3(h0 - h1, t.column_spacing, 0).normalized())
		_quad(st, Vector3(x0, h0, zf), Vector3(x1, h1, zf), Vector3(x1, h1, zb), Vector3(x0, h0, zb))
	_terrain_mesh.mesh = st.commit()


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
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
	bm.size = Vector3(2.4, 0.45, 0.45)
	barrel.mesh = bm
	barrel.position.x = 1.2
	barrel.material_override = _mat(color.darkened(0.4))
	pivot.add_child(barrel)
	add_child(root)
	return root


func _sync_tanks() -> void:
	for i in match_state.tanks.size():
		var s := match_state.tanks[i]
		var n := _tank_nodes[i]
		n.visible = s.is_alive()
		n.position = Vector3(s.x, s.y, DEPTH * 0.5 + 0.5)   # in front of overlays so markers never hide tanks
		(n.get_node("Pivot") as Node3D).rotation_degrees.z = s.angle


# ---------- HUD ----------

func _build_hud() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)

	# HP: P1 top-left, CPU top-right.
	for i in 2:
		var box := VBoxContainer.new()
		box.custom_minimum_size = Vector2(300, 0)
		if i == 0:
			box.set_anchors_preset(Control.PRESET_TOP_LEFT)
			box.position = Vector2(20, 16)
		else:
			box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			box.position = Vector2(-320, 16)
		var lbl := _label(30, COL_P1 if i == 0 else COL_CPU)
		box.add_child(lbl)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(300, 22)
		bar.show_percentage = false
		bar.add_theme_stylebox_override("fill", _flat(COL_P1 if i == 0 else COL_CPU))
		bar.add_theme_stylebox_override("background", _flat(Color(0, 0, 0, 0.5)))
		box.add_child(bar)
		root.add_child(box)
		_hp_labels.append(lbl)
		_hp_bars.append(bar)

	# Wind gauge, top centre.
	_wind_gauge = WindGauge.new()
	_wind_gauge.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_wind_gauge.custom_minimum_size = Vector2(360, 90)
	_wind_gauge.size = Vector2(360, 90)
	_wind_gauge.position = Vector2(-180, 10)
	root.add_child(_wind_gauge)

	# Aim panel, bottom centre.
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _flat(Color(0, 0, 0, 0.6), 12))
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.position.y = -12
	root.add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 32)
	col.add_child(row)
	_turn_label = _label(26, Color.WHITE)
	row.add_child(_turn_label)
	_angle_label = _label(38, Color.WHITE)
	_angle_label.custom_minimum_size = Vector2(260, 0)
	row.add_child(_angle_label)
	var pbox := VBoxContainer.new()
	_power_label = _label(26, Color.WHITE)
	pbox.add_child(_power_label)
	_power_bar = ProgressBar.new()
	_power_bar.custom_minimum_size = Vector2(240, 18)
	_power_bar.show_percentage = false
	_power_bar.add_theme_stylebox_override("fill", _flat(COL_TRAIL))
	_power_bar.add_theme_stylebox_override("background", _flat(Color(1, 1, 1, 0.15)))
	pbox.add_child(_power_bar)
	row.add_child(pbox)
	var side := VBoxContainer.new()
	_last_label = _label(20, Color(0.85, 0.85, 0.85))
	side.add_child(_last_label)
	_assist_label = _label(18, Color(0.75, 0.75, 0.75))
	side.add_child(_assist_label)
	row.add_child(side)

	var help := _label(16, Color(1, 1, 1, 0.8))
	help.text = "←/→ angle   ↑/↓ power   tap = 1 step, hold = fast, Shift = fine   Space fire   Tab aim assist   R new map   F11 fullscreen   Esc quit"
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(help)

	_banner = _label(64, Color.WHITE)
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_child(_banner)


func _update_hud() -> void:
	var m := match_state
	for i in mini(m.tanks.size(), _hp_bars.size()):
		var t := m.tanks[i]
		_hp_labels[i].text = "%s   %d HP" % [t.name, t.hp]
		_hp_bars[i].max_value = m.rules.tank_max_hp
		_hp_bars[i].value = t.hp
	_wind_gauge.set_wind(m.wind, m.rules.max_wind)
	var cur := m.current_tank()
	_turn_label.text = "%s  %s" % [cur.name, "aiming…" if cur.is_cpu else "your turn"]
	_angle_label.text = "ANGLE %s" % _angle_text(cur.angle)
	_power_label.text = "POWER %.1f" % cur.power
	_power_bar.max_value = m.rules.max_power
	_power_bar.value = cur.power
	_last_label.text = "Last shot: %s" % _last_aim.get(m.current, "—")
	_assist_label.text = "Aim assist: %s (Tab)" % ("ON" if settings.aim_assist else "OFF")


## Show elevation 0–90° plus which way the barrel points; easier to read than 0–180.
func _angle_text(angle: float) -> String:
	if angle > 90.0:
		return "◀ %.1f°" % (180.0 - angle)
	return "%.1f° ▶" % angle


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", maxi(4, size / 5))
	return l


func _flat(color: Color, margin: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(6)
	s.set_content_margin_all(margin)
	return s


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


func _unshaded(color: Color) -> StandardMaterial3D:
	var m := _mat(color)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


## Big wind arrow: length and colour scale with strength, points the way the wind blows.
class WindGauge extends Control:
	var wind := 0.0
	var max_wind := 4.0

	func set_wind(w: float, mx: float) -> void:
		if w != wind or mx != max_wind:
			wind = w
			max_wind = mx
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		draw_style_box(_bg(), Rect2(Vector2.ZERO, size))
		var font := get_theme_default_font()
		var strength := clampf(absf(wind) / max_wind, 0.0, 1.0)
		var label := "WIND  %.1f" % absf(wind) if absf(wind) >= 0.05 else "WIND  CALM"
		draw_string_outline(font, Vector2(0, 30), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, 6, Color.BLACK)
		draw_string(font, Vector2(0, 30), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Color.WHITE)
		if strength <= 0.0:
			return
		var col := Color(0.4, 1.0, 0.5).lerp(Color(1.0, 0.25, 0.2), strength)
		var dir := signf(wind)
		var half := lerpf(30.0, size.x * 0.45, strength)
		var y := c.y + 18.0
		var tail := Vector2(c.x - dir * half, y)
		var tip := Vector2(c.x + dir * half, y)
		draw_line(tail, tip, Color.BLACK, 16.0)
		draw_line(tail, tip - Vector2(dir * 10.0, 0), col, 10.0)
		var head := PackedVector2Array([tip + Vector2(dir * 8.0, 0), tip - Vector2(dir * 22.0, -18.0), tip - Vector2(dir * 22.0, 18.0)])
		draw_colored_polygon(head, col)
		draw_polyline(head + PackedVector2Array([head[0]]), Color.BLACK, 3.0)

	func _bg() -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0, 0, 0, 0.55)
		s.set_corner_radius_all(10)
		return s
