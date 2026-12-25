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
const ASSIST_ARC_FRACTION := 0.35  ## "partial" aim assist shows only the first part of the arc
const TRACER_SPEED := 4.0       ## tracer runs the predicted path this many times faster than a real shell
const TRACER_SPACING := 4.0     ## metres between tracer dashes
const TRACER_DASH := 1.8        ## dash length (m)
const TRAIL_HOLD := 1.5         ## seconds the real shot's trail stays after impact
const TRAIL_FADE := 0.6         ## then fades out over this long

const COL_TRAIL := Color(1.0, 0.95, 0.2)
const SKY_TOP := Color("#4f80b8")
const SKY_HORIZON := Color("#cfe0ee")
const DIRT_SURFACE := Color("#7a6448")
const DIRT_DEEP := Color("#3a2e22")
const DIRT_LIP := Color("#a08a5c")
const DIRT_TOP_BACK := Color("#6e5c40")
const CAM_TILT := 12.0           ## degrees the camera looks down (shows the terrain top = depth)
const CAM_MIN_WIDTH := 90.0      ## never zoom closer than this many metres across
const CAM_MAX_WIDTH_FACTOR := 2.0  ## may zoom out past the map width so even a straight-up max-power lob fits
const PANEL_FRACTION := 0.2      ## bottom of the screen used by the aim panel
const TOP_FRACTION := 0.2        ## top of the screen used by HP bars, wind gauge + Readiness rail
const COL_OUTLINE := Color(0.05, 0.05, 0.08)
# Initiative spike (combat.md §13)
const SLOWMO_SCALE := 0.3       ## threat slow-mo speed
const SLOWMO_GAME_TIME := 0.3   ## seconds of shell flight shown in slow-mo (= 1 s real at 0.3x)
const METRICS_FILE := "user://initiative_metrics.csv"
# Aim-preview palettes (creative pass with Rob, Dec 15). #1 "Danger" is the default;
# F2 cycles palettes in debug builds only, for side-by-side review.
const PALETTES := [
	{"name": "Danger (red core, amber splash)",
		"core": Color("#ff2d1f"), "splash": Color("#ffa21f"), "rim": Color("#ffe3a3"),
		"tracer": Color("#ff3b30"), "lead": Color("#fff2b0")},
	{"name": "Radar (kelly green core, amber splash)",
		"core": Color("#1fa84a"), "splash": Color("#f2c200"), "rim": Color("#c8ffd0"),
		"tracer": Color("#2ecc71"), "lead": Color("#eaffea")},
]
var _palette_index := 0
var COL_CORE: Color      ## priority 1: where the hit really hurts
var COL_SPLASH: Color    ## priority 2: blast edge, less damage
var COL_RIM: Color       ## zone rims + sonar ping ring
var COL_TRACER: Color    ## aim-preview dashes
var COL_LEAD: Color      ## lead round that "lands" and pings the zone
const COL_P1 := Color(0.2, 0.55, 1.0)
const COL_CPU := Color("#9b59ff")   # violet in the grey-box, so red stays free for danger UI

var match_state: MatchState
var settings := PlayerSettings.new()
var phase: Phase = Phase.AIM
var rng := RandomNumberGenerator.new()

var _terrain_mesh: MeshInstance3D
var _cam: Camera3D
var _cam_focus := Vector2.ZERO
var _sky: MeshInstance3D
var _backdrop: Array[MeshInstance3D] = []
var _tank_nodes: Array[Node3D] = []
var _shell: MeshInstance3D
var _flash: MeshInstance3D
var _trail: MeshInstance3D
var _assist_arc: MeshInstance3D
var _assist_back: MeshInstance3D   ## dark outlines, drawn before _assist_arc
var _zone: MeshInstance3D
var _ring: MeshInstance3D      ## sonar pulse ring, redrawn every frame
var _streaks: Array[MeshInstance3D] = []
var _shot: ShotResult
var _flight_t := 0.0
var _think_t := 0.0
var _cpu_choice := {}
var _cpu_shots := {}            ## tank index -> shots fired this round
var _last_aim := {}             ## tank index -> "angle / power" of its previous shot
var _hold := {"angle": 0.0, "power": 0.0}
var _preview_key := ""
var _preview: ShotResult        ## current predicted shot (aim assist)
var _preview_len := PackedFloat32Array()  ## cumulative arc length along _preview.path
var _preview_shown := 0         ## how many path points the tracer may use
var _tracer_t := 0.0
var _zone_pulse := 0.0          ## 1 right after a tracer wave lands, decays to 0
var _trail_age := -1.0
var _trail_outline := COL_OUTLINE  ## outline takes the shooter's colour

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
# Initiative spike
var turn_mode: GameRules.TurnMode = GameRules.TurnMode.INITIATIVE
var _sel_weight: int = GameRules.Weight.STANDARD
var _turn_time := 0.0
var _play_time := 0.0           ## unpaused seconds (pause freezes the tree, so this stops too)
var _metrics := SpikeMetrics.new()
var _rail: ReadinessRail
var _ring2d: ReactionRing
var _pause: PauseOverlay
var _threat_labels: Array[Label] = []
var _popup: Label
var _weight_label: Label
var _timer_label: Label
var _flight_real := 0.0
var _flight_scale := 1.0
var _impact_real := -1.0
var _react := {}                ## {defender, human, press, grade}


func _apply_palette(i: int) -> void:
	_palette_index = i % PALETTES.size()
	var p: Dictionary = PALETTES[_palette_index]
	COL_CORE = p.core
	COL_SPLASH = p.splash
	COL_RIM = p.rim
	COL_TRACER = p.tracer
	COL_LEAD = p.lead
	_preview_key = ""


func _ready() -> void:
	_apply_palette(0)
	rng.randomize()
	_build_world()
	_build_hud()
	_new_round()


func _new_round() -> void:
	var rules := GameRules.new()
	rules.turn_mode = turn_mode
	match_state = MatchState.new(rules)
	match_state.setup(rng.randi(), [{"name": "P1"}, {"name": "CPU", "cpu": true}])
	_metrics.start_round(_mode_name(), _play_time, 0)
	for n in _tank_nodes:
		n.queue_free()
	_tank_nodes.clear()
	var colors := [COL_P1, COL_CPU]
	for i in match_state.tanks.size():
		_tank_nodes.append(_make_tank(colors[i % colors.size()]))
	_cpu_shots.clear()
	_last_aim.clear()
	(_trail.mesh as ImmediateMesh).clear_surfaces()
	_trail_age = -1.0
	_rebuild_terrain()
	_sync_tanks()
	_banner.text = ""
	_start_turn()


func _start_turn() -> void:
	_preview_key = ""
	_ring2d.visible = false
	if match_state.is_over():
		phase = Phase.OVER
		var w := match_state.tanks[match_state.winner]
		_metrics.end_round(_play_time)
		_save_metrics()
		_banner.text = "%s WINS!\n%s\nR new map   M switch mode" % [w.name, _metrics.summary()]
		_clear_assist()
		_update_hud()
		return
	_metrics.turn_started(match_state.current, _play_time)
	_sel_weight = match_state.current_tank().chambered
	_turn_time = match_state.rules.turn_time_limit
	if match_state.current_tank().is_cpu:
		phase = Phase.CPU_THINK
		_think_t = 0.0
		var shots: int = _cpu_shots.get(match_state.current, 0)
		_cpu_choice = CpuAimer.choose_shot(match_state, CPU_DIFFICULTY, rng, shots)
		_sel_weight = CpuAimer.choose_weight(match_state, rng)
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
	_process_trail_fade(delta)
	_update_camera(delta)
	_process_tracer(delta)
	_play_time += delta
	_update_spike_ui()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R:
				_new_round()
			KEY_ESCAPE:
				_pause.open()
			KEY_M:
				turn_mode = GameRules.TurnMode.ROUND_ROBIN if turn_mode == GameRules.TurnMode.INITIATIVE \
					else GameRules.TurnMode.INITIATIVE
				_new_round()
			KEY_1, KEY_2, KEY_3:
				if phase == Phase.AIM:
					_sel_weight = event.keycode - KEY_1
					_update_hud()
			KEY_B:
				if phase == Phase.AIM and match_state.quick_berm():
					_rebuild_terrain()
					_sync_tanks()
					_preview_key = ""
					_show_popup(match_state.current, "FOAM BERM +%d" % match_state.rules.berm_cost, COL_P1)
					_update_hud()
			KEY_TAB:
				# Cycle: FULL -> PARTIAL -> OFF -> FULL
				if settings.aim_assist and settings.assist_full_arc:
					settings.assist_full_arc = false
				elif settings.aim_assist:
					settings.aim_assist = false
				else:
					settings.aim_assist = true
					settings.assist_full_arc = true
				_preview_key = ""
				if not settings.aim_assist:
					_clear_assist()
				_update_hud()
			KEY_F2:
				# Dev-only palette review; never reachable in release exports.
				if OS.is_debug_build():
					_apply_palette(_palette_index + 1)
					print("Palette: ", PALETTES[_palette_index].name)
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
	_turn_time -= delta
	if _turn_time <= 0.0:
		_timeout_pass()
		return
	_update_hud()
	if Input.is_action_just_pressed("ui_accept"):
		_fire()


## Turn timer ran out: counts as a pass (no auto-fire).
func _timeout_pass() -> void:
	var who := match_state.current
	if not match_state.current_tank().is_cpu:
		_metrics.human_turn_done(GameRules.Weight.STANDARD, match_state.turn_used_quick)
	match_state.pass_turn()
	_show_popup(who, "TIME! PASS +%d" % match_state.rules.timeout_pass_cost, Color("#ffa21f"))
	_clear_assist()
	_start_turn()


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
	_trail_outline = COL_P1 if match_state.current == 0 else COL_CPU
	_trail_age = -1.0
	_trail.transparency = 0.0
	if not t.is_cpu:
		_metrics.human_turn_done(_sel_weight, match_state.turn_used_quick)
	# Step 1: simulate. Damage waits until the defender has had its reaction window.
	_shot = match_state.launch_current(_sel_weight)
	_flight_t = 0.0
	_flight_real = 0.0
	_impact_real = -1.0
	_react = {}
	for d in match_state.threatened_tanks():
		if match_state.tanks[d].reaction_charges <= 0:
			continue
		if match_state.tanks[d].is_cpu:
			match_state.use_reaction(d)
			_react = {"defender": d, "human": false, "press": -1.0,
				"grade": Reaction.cpu_roll(CPU_DIFFICULTY, rng)}
		else:
			_react = {"defender": d, "human": true, "press": -1.0, "grade": Reaction.Grade.NONE}
		break   # one defender per shot in the 1v1 spike
	_shell.visible = true
	phase = Phase.FLIGHT


func _process_flight(delta: float) -> void:
	var r := match_state.rules
	var total := (_shot.path.size() - 1) * r.sim_step
	var human_window: bool = _react.get("human", false) and _react.press < 0.0
	# Threat slow-mo: last moments before impact run at 0.3x for a human defender.
	_flight_scale = 1.0
	if human_window and total - _flight_t <= SLOWMO_GAME_TIME * FLIGHT_SPEED:
		_flight_scale = SLOWMO_SCALE
	_flight_real += delta
	if human_window and Input.is_action_just_pressed("ui_accept"):
		match_state.use_reaction(_react.defender)
		_react.press = _flight_real
	if _impact_real < 0.0:
		_flight_t = minf(_flight_t + delta * FLIGHT_SPEED * _flight_scale, total)
		var i := mini(int(_flight_t / r.sim_step), _shot.path.size() - 1)
		var p := _shot.path[i]
		_shell.position = Vector3(p.x, p.y, FRONT_Z)
		_draw_ribbon(_trail.mesh as ImmediateMesh, _shot.path, i, 0.9, true)
		if _react.get("human", false) and _shot.exploded():
			var k := clampf((total - _flight_t) / (SLOWMO_GAME_TIME * FLIGHT_SPEED * 2.0), 0.0, 1.0)
			var c := _cam.unproject_position(Vector3(_shot.impact.x, _shot.impact.y, FRONT_Z))
			_ring2d.show_ring(c, 30.0 + 170.0 * k, COL_P1)
		if i < _shot.path.size() - 1:
			return
		_impact_real = _flight_real
		_shell.visible = false
	# A human defender may still press a little after impact (late half of the Good window).
	if human_window and _flight_real < _impact_real + r.good_window * 0.5:
		return
	_resolve_shot()


## Step 2: grade the reaction, apply damage, then hand the turn on.
func _resolve_shot() -> void:
	var r := match_state.rules
	var reductions := {}
	if not _react.is_empty():
		var g: int = _react.grade
		if _react.human:
			g = Reaction.Grade.MISS if _react.press < 0.0 else Reaction.grade(_react.press - _impact_real, r)
			if _react.press >= 0.0:
				_metrics.reaction(g)
		if g == Reaction.Grade.MISS and _react.human and _react.press < 0.0:
			pass   # no press: no popup, charge kept
		else:
			reductions[_react.defender] = Reaction.reduction(g, r)
			var col := Color("#ffe3a3") if g == Reaction.Grade.PERFECT else (Color.WHITE if g == Reaction.Grade.GOOD else Color("#ff3b30"))
			_show_popup(_react.defender, Reaction.grade_name(g), col)
	_ring2d.visible = false
	match_state.resolve_pending(reductions)
	_trail_age = 0.0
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
	var key := "%.2f|%.2f|%d|%s" % [t.angle, t.power, match_state.current, settings.assist_full_arc]
	if key == _preview_key:
		return
	_preview_key = key
	_preview = match_state.preview_current()
	_preview_shown = _preview.path.size() - 1
	if not settings.assist_full_arc:
		_preview_shown = int(_preview.path.size() * ASSIST_ARC_FRACTION)
	_preview_len.resize(_preview.path.size())
	_preview_len[0] = 0.0
	for k in range(1, _preview.path.size()):
		_preview_len[k] = _preview_len[k - 1] + _preview.path[k].distance_to(_preview.path[k - 1])
	if _preview.exploded() and settings.assist_full_arc:
		_draw_zone(_preview.impact)
	else:
		(_zone.mesh as ImmediateMesh).clear_surfaces()
		(_ring.mesh as ImmediateMesh).clear_surfaces()


func _clear_assist() -> void:
	_preview = null
	(_assist_arc.mesh as ImmediateMesh).clear_surfaces()
	(_assist_back.mesh as ImmediateMesh).clear_surfaces()
	(_zone.mesh as ImmediateMesh).clear_surfaces()
	(_ring.mesh as ImmediateMesh).clear_surfaces()


## Tracer: dashes stream out of the barrel along the predicted path, like rapid
## fire on fast-forward. Each time a wave reaches the ground the landing zone pulses.
func _process_tracer(delta: float) -> void:
	if phase != Phase.AIM or _preview == null or not settings.aim_assist or _preview_shown < 2:
		return
	var total := _preview_len[_preview_shown]
	var real_speed := total / maxf(_preview.flight_time, 0.01)   # average shell speed (m/s)
	var speed := real_speed * TRACER_SPEED
	var cycle := total + 20.0   # head runs the path, short pause, repeats
	var prev_head := fmod(_tracer_t * speed, cycle)
	_tracer_t += delta
	var head := fmod(_tracer_t * speed, cycle)
	var offset := fmod(_tracer_t * speed, TRACER_SPACING)
	# The bright "lead round" reaching the ground makes the landing zone pulse.
	if prev_head < total and head >= total:
		_zone_pulse = 1.0
	_zone_pulse = maxf(_zone_pulse - delta * 2.5, 0.0)
	_zone.transparency = 0.3 - 0.3 * _zone_pulse   # brighter for a moment on each landing
	_draw_ring()
	var im := _assist_arc.mesh as ImmediateMesh
	var back := _assist_back.mesh as ImmediateMesh
	im.clear_surfaces()
	back.clear_surfaces()
	var d := offset
	while d < total:
		var d1 := minf(d + TRACER_DASH, total)
		# Dashes fade in near the barrel and fade out at the end of a partial arc.
		var a := clampf(d / 6.0, 0.25, 1.0)
		if not settings.assist_full_arc:
			a *= clampf((total - d) / (total * 0.4), 0.0, 1.0)
		var pts := _sub_path(d, d1)
		if pts.size() >= 2:
			_ribbon_strip(back, pts, 0.95, Color(COL_OUTLINE, 0.7 * a), FRONT_Z + 0.45)
			_ribbon_strip(im, pts, 0.5, Color(COL_TRACER, a), FRONT_Z + 0.5)
		d += TRACER_SPACING
	# Lead round: a bigger bright blob that runs the path once per cycle.
	if head < total:
		var hp := _sub_path(maxf(head - 3.0, 0.0), head)
		if hp.size() >= 2:
			_ribbon_strip(back, hp, 1.7, Color(COL_OUTLINE, 0.9), FRONT_Z + 0.55)
			_ribbon_strip(im, hp, 1.0, COL_LEAD, FRONT_Z + 0.6)


## Points of the predicted path between two arc-length distances.
func _sub_path(d0: float, d1: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := _preview_shown
	var k := _preview_len.bsearch(d0)
	k = clampi(k, 1, n)
	out.append(_point_at(d0, k))
	while k <= n and _preview_len[k] < d1:
		out.append(_preview.path[k])
		k += 1
	out.append(_point_at(d1, clampi(k, 1, n)))
	return out


func _point_at(d: float, k: int) -> Vector2:
	while k > 1 and _preview_len[k - 1] > d:
		k -= 1
	while k < _preview_shown and _preview_len[k] < d:
		k += 1
	var l0 := _preview_len[k - 1]
	var l1 := _preview_len[k]
	var f := 0.0 if l1 <= l0 else clampf((d - l0) / (l1 - l0), 0.0, 1.0)
	return _preview.path[k - 1].lerp(_preview.path[k], f)


## The real shot's trail stays briefly after impact, then fades so it never
## lingers as a barrel-to-barrel arc during the next turn.
func _process_trail_fade(delta: float) -> void:
	if _trail_age < 0.0:
		return
	_trail_age += delta
	var f := clampf((_trail_age - TRAIL_HOLD) / TRAIL_FADE, 0.0, 1.0)
	_trail.transparency = f
	if f >= 1.0:
		(_trail.mesh as ImmediateMesh).clear_surfaces()
		_trail_age = -1.0


## Sonar-style landing zone: the blast circle drawn flat on the front of the
## terrain, clipped to the dirt (never in the air). That is exactly the dirt the
## shot will carve. Faint splash disc, strong core disc, pale rims.
func _draw_zone(center: Vector2) -> void:
	var im := _zone.mesh as ImmediateMesh
	im.clear_surfaces()
	var r := match_state.rules
	var core := Damage.core_radius(r)
	_ground_disc(im, center, r.blast_radius, Color(COL_SPLASH, 0.45), 0.0)
	_ground_disc(im, center, core, Color(COL_CORE, 0.85), 0.02)
	_ground_arc(im, center, r.blast_radius, 0.35, COL_RIM, 0.04)
	_ground_arc(im, center, core, 0.35, COL_RIM, 0.05)


## Expanding ring from the core out to the splash edge after each lead round lands.
func _draw_ring() -> void:
	var im := _ring.mesh as ImmediateMesh
	im.clear_surfaces()
	if _preview == null or not _preview.exploded() or not settings.assist_full_arc or _zone_pulse <= 0.0:
		return
	var r := match_state.rules
	var k := 1.0 - _zone_pulse
	var radius := lerpf(Damage.core_radius(r), r.blast_radius * 1.1, k)
	_ground_arc(im, _preview.impact, radius, 0.5, Color(COL_RIM, _zone_pulse), 0.06)


## Filled circle on the camera-facing side, only where it is inside the ground.
func _ground_disc(im: ImmediateMesh, c: Vector2, radius: float, color: Color, dz: float) -> void:
	var terrain := match_state.terrain
	var x0 := maxf(c.x - radius, 0.0)
	var x1 := minf(c.x + radius, terrain.width())
	if x1 <= x0:
		return
	var z := FRONT_Z + dz
	var steps := maxi(4, int((x1 - x0) / 0.25))
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	im.surface_set_color(color)
	var drew := false
	for s in steps:
		var xa := lerpf(x0, x1, s / float(steps))
		var xb := lerpf(x0, x1, (s + 1) / float(steps))
		var sa := _disc_span(c, radius, xa)
		var sb := _disc_span(c, radius, xb)
		if sa.y <= sa.x and sb.y <= sb.x:
			continue
		sa.y = maxf(sa.y, sa.x)
		sb.y = maxf(sb.y, sb.x)
		_tri_quad(im, Vector3(xa, sa.x, z), Vector3(xb, sb.x, z), Vector3(xb, sb.y, z), Vector3(xa, sa.y, z))
		drew = true
	if not drew:   # an empty surface is an error; add a degenerate triangle
		for _i in 3:
			im.surface_add_vertex(Vector3(c.x, c.y, z))
	im.surface_end()


## Vertical span (bottom, top) of the circle at x, with the top cut at the ground.
func _disc_span(c: Vector2, radius: float, x: float) -> Vector2:
	var dx := x - c.x
	var h := sqrt(maxf(radius * radius - dx * dx, 0.0))
	var top := minf(c.y + h, match_state.terrain.height_at(x))
	return Vector2(c.y - h, top)


## Circle outline, drawn only where it is below the ground surface.
func _ground_arc(im: ImmediateMesh, c: Vector2, radius: float, width: float, color: Color, dz: float) -> void:
	var terrain := match_state.terrain
	var z := FRONT_Z + dz
	var segs := 72
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	im.surface_set_color(color)
	var drew := false
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var p0 := c + Vector2(cos(a0), sin(a0)) * radius
		var p1 := c + Vector2(cos(a1), sin(a1)) * radius
		if not (terrain.is_solid(p0) and terrain.is_solid(p1)):
			continue
		var n0 := Vector2(cos(a0), sin(a0)) * width * 0.5
		var n1 := Vector2(cos(a1), sin(a1)) * width * 0.5
		_tri_quad(im, Vector3(p0.x - n0.x, p0.y - n0.y, z), Vector3(p1.x - n1.x, p1.y - n1.y, z),
			Vector3(p1.x + n1.x, p1.y + n1.y, z), Vector3(p0.x + n0.x, p0.y + n0.y, z))
		drew = true
	if not drew:
		for _i in 3:
			im.surface_add_vertex(Vector3(c.x, c.y, z))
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
		_ribbon_strip(im, pts, width * 2.0, _trail_outline.darkened(0.3), FRONT_Z + 0.4)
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
	env.environment.background_color = SKY_HORIZON
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.5, 0.5, 0.55)
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	add_child(sun)

	# Orthographic camera tilted slightly down (2.5D): the terrain's top surface
	# shows as a lit strip, which reads as depth. Framing is dynamic (_update_camera).
	var w := TerrainHeightmap.new().width()
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.keep_aspect = Camera3D.KEEP_WIDTH
	_cam.rotation_degrees.x = -CAM_TILT
	_cam.size = w * 1.05
	_cam.far = 1000.0
	_cam_focus = Vector2(w * 0.5, 30.0)
	add_child(_cam)
	_build_sky()
	_build_backdrop(w)

	_terrain_mesh = MeshInstance3D.new()
	var ground := StandardMaterial3D.new()
	ground.vertex_color_use_as_albedo = true
	_terrain_mesh.material_override = ground
	add_child(_terrain_mesh)

	_shell = _sphere(0.9, Color(0.1, 0.1, 0.1))
	_shell.visible = false
	add_child(_shell)
	_flash = _sphere(1.0, Color(1.0, 0.8, 0.2, 0.7))
	_flash.visible = false
	add_child(_flash)
	_trail = _overlay_mesh(false)   # opaque so the depth test keeps yellow over its outline
	_assist_back = _overlay_mesh(true, 1)
	_assist_arc = _overlay_mesh(true, 2)
	_zone = _overlay_mesh()
	_ring = _overlay_mesh(true, 3)

	for i in 28:
		var s := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(3.0, 0.15, 0.1)
		s.mesh = b
		s.material_override = _unshaded(Color(1, 1, 1, 0.35))
		s.position = Vector3(rng.randf_range(0, w), rng.randf_range(45, 110), -DEPTH)
		add_child(s)
		_streaks.append(s)


func _overlay_mesh(transparent: bool = true, priority: int = 0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ImmediateMesh.new()
	var m := _unshaded(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.render_priority = priority   # higher draws later (on top) among transparent things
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
		# Front face: darker with depth below the surface (vertical gradient).
		st.set_normal(Vector3.BACK)
		# Drawn down to -40 m (visual only) so dirt fills the screen down to the aim panel.
		_quad_c(st, [Vector3(x0, -40, zf), Vector3(x1, -40, zf), Vector3(x1, h1, zf), Vector3(x0, h0, zf)],
			[DIRT_DEEP, DIRT_DEEP, _dirt_at(h1), _dirt_at(h0)])
		# Top surface: a sunlit lip at the front fading toward the back.
		st.set_normal(Vector3(h0 - h1, t.column_spacing, 0).normalized())
		_quad_c(st, [Vector3(x0, h0, zf), Vector3(x1, h1, zf), Vector3(x1, h1, zb), Vector3(x0, h0, zb)],
			[DIRT_LIP, DIRT_LIP, DIRT_TOP_BACK, DIRT_TOP_BACK])
	_terrain_mesh.mesh = st.commit()


func _quad_c(st: SurfaceTool, v: Array, c: Array) -> void:
	for i in [0, 2, 1, 0, 3, 2]:
		st.set_color(c[i])
		st.add_vertex(v[i])


func _dirt_at(h: float) -> Color:
	return DIRT_DEEP.lerp(DIRT_SURFACE, clampf(h / 35.0, 0.0, 1.0))


# ---------- camera + depth layers ----------

## Frame every live tank, plus the predicted shot while aiming or the shell in
## flight. Zooms in when tanks are close, out when the arc is tall. Smoothed.
func _update_camera(delta: float) -> void:
	if match_state == null:
		return
	var w := match_state.terrain.width()
	var pts: Array[Vector2] = []
	for t in match_state.tanks:
		if t.is_alive():
			pts.append(t.center())
	if phase == Phase.FLIGHT and _shot != null:
		pts.append(Vector2(_shell.position.x, _shell.position.y))
		pts.append(_shot.impact)
	elif _preview != null and settings.aim_assist:
		pts.append(_preview.impact)
		pts.append(_apex(_preview.path, _preview_shown))
	var lo := pts[0]
	var hi := pts[0]
	for p in pts:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var aspect := get_viewport().get_visible_rect().size.aspect()
	# Width: fit the points with margin, and tall enough for the arc above the aim panel.
	var want_w := maxf(hi.x - lo.x + 40.0, CAM_MIN_WIDTH)
	var usable_h := 1.0 - PANEL_FRACTION - TOP_FRACTION
	want_w = maxf(want_w, (maxf(hi.y, 30.0) + 8.0) / usable_h * aspect)
	want_w = minf(want_w, w * CAM_MAX_WIDTH_FACTOR)
	var view_h := want_w / aspect
	var cx := clampf((lo.x + hi.x) * 0.5, want_w * 0.5 - 2.0, w - want_w * 0.5 + 2.0)
	if want_w >= w:
		cx = w * 0.5
	# Ground line (y = 0) sits just above the bottom aim panel...
	var cy := view_h * (0.5 - PANEL_FRACTION)
	# ...unless a very high lob still doesn't fit at max zoom-out: then raise the view.
	cy = maxf(cy, hi.y + 8.0 - view_h * (0.5 - TOP_FRACTION))
	var k := clampf(delta * 2.5, 0.0, 1.0)
	_cam_focus = _cam_focus.lerp(Vector2(cx, cy), k)
	_cam.size = lerpf(_cam.size, want_w, k)
	var back := Vector3(0.0, sin(deg_to_rad(CAM_TILT)), cos(deg_to_rad(CAM_TILT)))
	_cam.position = Vector3(_cam_focus.x, _cam_focus.y, 0.0) + back * 300.0
	_sky.scale = Vector3(_cam.size * 1.2, _cam.size / aspect * 1.2, 1.0)
	# Parallax: far layers follow the camera, so they appear to move slower.
	for layer in _backdrop:
		var f: float = layer.get_meta("parallax")
		layer.position.x = (_cam_focus.x - w * 0.5) * (1.0 - f)
		layer.position.y = (_cam_focus.y - 30.0) * (1.0 - f)


func _apex(path: PackedVector2Array, up_to: int) -> Vector2:
	var best := path[0]
	for i in range(0, mini(up_to + 1, path.size()), 4):
		if path[i].y > best.y:
			best = path[i]
	return best


func _build_sky() -> void:
	_sky = MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v := [Vector3(-0.5, -0.5, 0), Vector3(0.5, -0.5, 0), Vector3(0.5, 0.5, 0), Vector3(-0.5, 0.5, 0)]
	var c := [SKY_HORIZON, SKY_HORIZON, SKY_TOP, SKY_TOP]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_color(c[i])
		st.add_vertex(v[i])
	_sky.mesh = st.commit()
	var m := _unshaded(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_sky.material_override = m
	_sky.position = Vector3(0, 0, -800.0)   # camera-local: always behind everything
	_cam.add_child(_sky)


## Two hazy silhouette ranges behind the battlefield (purely decorative).
func _build_backdrop(w: float) -> void:
	var layers := [
		{"z": -140.0, "color": Color("#b4c9dc"), "base": 16.0, "amp": 8.0, "parallax": 0.25, "seed": 11},
		{"z": -70.0, "color": Color("#94a0ae"), "base": 8.0, "amp": 6.0, "parallax": 0.55, "seed": 23},
	]
	for L in layers:
		var r := RandomNumberGenerator.new()
		r.seed = L.seed
		var f1 := r.randf_range(2.0, 4.0) * TAU / w
		var f2 := r.randf_range(5.0, 9.0) * TAU / w
		var ph := r.randf_range(0.0, TAU)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_color(L.color)
		var x := -w
		while x < w * 2.0:
			var x2 := x + 2.0
			var h1: float = L.base + L.amp * sin(x * f1 + ph) + L.amp * 0.4 * sin(x * f2)
			var h2: float = L.base + L.amp * sin(x2 * f1 + ph) + L.amp * 0.4 * sin(x2 * f2)
			for vv in [Vector3(x, -60, 0), Vector3(x2, h2, 0), Vector3(x2, -60, 0), Vector3(x, -60, 0), Vector3(x, h1, 0), Vector3(x2, h2, 0)]:
				st.add_vertex(vv)
			x = x2
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := _unshaded(Color.WHITE)
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
		mi.set_meta("parallax", L.parallax)
		mi.position.z = L.z
		add_child(mi)
		_backdrop.append(mi)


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
	bm.size = Vector3(2.0, 0.45, 0.45)   # tip = TankState.muzzle(), so shots leave the barrel end
	barrel.mesh = bm
	barrel.position.x = 1.0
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
	_timer_label = _label(38, Color.WHITE)
	_timer_label.custom_minimum_size = Vector2(80, 0)
	row.add_child(_timer_label)
	_weight_label = _label(22, Color("#ffe3a3"))
	_weight_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_weight_label)

	var help := _label(16, Color(1, 1, 1, 0.8))
	help.text = "←/→ angle   ↑/↓ power   Shift fine   1/2/3 shell weight   B foam berm   Space fire / Bulwark   Tab aim assist   M mode   R new map   Esc pause"
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(help)

	# Readiness rail under the wind gauge.
	_rail = ReadinessRail.new()
	_rail.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_rail.custom_minimum_size = Vector2(760, 80)
	_rail.size = Vector2(760, 80)
	_rail.position = Vector2(-380, 104)
	root.add_child(_rail)

	# Base-tier Threat Card over each tank (name + chambered round).
	for i in 2:
		var tl := _label(18, COL_P1 if i == 0 else COL_CPU)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.custom_minimum_size = Vector2(200, 0)
		root.add_child(tl)
		_threat_labels.append(tl)

	_popup = _label(40, Color.WHITE)
	_popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup.custom_minimum_size = Vector2(400, 0)
	_popup.visible = false
	root.add_child(_popup)

	_ring2d = ReactionRing.new()
	_ring2d.visible = false
	root.add_child(_ring2d)

	_banner = _label(64, Color.WHITE)
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_child(_banner)

	var pause_layer := CanvasLayer.new()
	pause_layer.layer = 10
	add_child(pause_layer)
	_pause = PauseOverlay.new()
	pause_layer.add_child(_pause)


func _update_hud() -> void:
	var m := match_state
	for i in mini(m.tanks.size(), _hp_bars.size()):
		var t := m.tanks[i]
		_hp_labels[i].text = "%s   %d HP" % [t.name, t.hp]
		_hp_bars[i].max_value = m.rules.tank_max_hp
		_hp_bars[i].value = t.hp
	_wind_gauge.set_wind(m.wind, m.rules.max_wind)
	var cur := m.current_tank()
	_turn_label.text = "%s\n%s" % [cur.name, "aiming…" if cur.is_cpu else "your turn"]
	_angle_label.text = "ANGLE %s" % _angle_text(cur.angle)
	_power_label.text = "POWER %.1f" % cur.power
	_power_bar.max_value = m.rules.max_power
	_power_bar.value = cur.power
	_last_label.text = "Last shot: %s" % _last_aim.get(m.current, "—")
	var mode := "OFF"
	if settings.aim_assist:
		mode = "FULL" if settings.assist_full_arc else "PARTIAL"
	_assist_label.text = "Aim assist: %s (Tab)" % mode
	var cost := m.turn_cost(_sel_weight)
	_weight_label.visible = phase == Phase.AIM   # the CPU's choice stays hidden until it fires
	var parts: Array[String] = []
	for w in 3:
		var tag := "%d %s" % [w + 1, GameRules.weight_name(w)]
		parts.append("[%s]" % tag if w == _sel_weight else tag)
	_weight_label.text = "%s     turn cost +%d%s%s" % ["   ".join(parts), cost,
		"  (re-chamber +%d)" % m.rules.rechamber_cost if _sel_weight != cur.chambered else "",
		"  (berm +%d)" % m.rules.berm_cost if m.turn_used_quick else ""]
	if phase == Phase.AIM:
		_timer_label.text = "%d s" % ceili(maxf(_turn_time, 0.0))
		_timer_label.add_theme_color_override("font_color", Color("#ff3b30") if _turn_time <= 5.0 else Color.WHITE)
	else:
		_timer_label.text = ""


func _mode_name() -> String:
	return "INITIATIVE" if turn_mode == GameRules.TurnMode.INITIATIVE else "ROUND-ROBIN"


## Per-frame spike UI: Readiness rail + ghost chip, Threat Card labels over tanks.
func _update_spike_ui() -> void:
	var m := match_state
	if m == null:
		return
	var colors := [COL_P1, COL_CPU]
	var glyphs := ["■", "▲"]
	var chips: Array = []
	for i in m.tanks.size():
		if not m.tanks[i].is_alive():
			continue
		chips.append({"name": m.tanks[i].name, "color": colors[i % 2], "glyph": glyphs[i % 2],
			"readiness": float(m.readiness_of(i)), "acting": i == m.current and not m.is_over()})
	var ghost := {}
	if phase == Phase.AIM:   # the CPU's choice stays hidden until it fires
		var cost := m.turn_cost(_sel_weight)
		ghost = {"readiness": float(m.clock.preview(m.current, cost)), "color": colors[m.current % 2],
			"text": "%s if %s" % [m.current_tank().name, GameRules.weight_name(_sel_weight)]}
	var mode_text := "%s  (M to switch)" % _mode_name()
	if turn_mode == GameRules.TurnMode.ROUND_ROBIN:
		mode_text = "ROUND-ROBIN: rail is info only  (M)"
	_rail.show_state(chips, ghost, mode_text)
	for i in mini(m.tanks.size(), _threat_labels.size()):
		var t := m.tanks[i]
		var tl := _threat_labels[i]
		tl.visible = t.is_alive()
		if not tl.visible:
			continue
		# What the other side is allowed to see (base tier): name, HP, chambered class.
		var card := ThreatCard.view(t, ThreatCard.Tier.BASE)
		tl.text = "%s\n%s loaded" % [card.name, card.chambered]
		var sp := _cam.unproject_position(Vector3(t.x, t.y + 4.5, FRONT_Z))
		tl.position = sp - Vector2(tl.size.x * 0.5, tl.size.y)


func _show_popup(index: int, text: String, color: Color) -> void:
	var t := match_state.tanks[index]
	_popup.text = text
	_popup.add_theme_color_override("font_color", color)
	_popup.position = _cam.unproject_position(Vector3(t.x, t.y + 12.0, FRONT_Z)) - Vector2(200, 40)
	_popup.modulate.a = 1.0
	_popup.visible = true
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_property(_popup, "modulate:a", 0.0, 0.5)


func _save_metrics() -> void:
	var exists := FileAccess.file_exists(METRICS_FILE)
	var f := FileAccess.open(METRICS_FILE, FileAccess.READ_WRITE if exists else FileAccess.WRITE)
	if f == null:
		push_warning("Could not write " + METRICS_FILE)
		return
	if exists:
		f.seek_end()
	else:
		f.store_line(SpikeMetrics.csv_header())
	f.store_line(_metrics.csv_row())
	f.close()
	print("Round metrics: ", _metrics.summary(), "  -> ", ProjectSettings.globalize_path(METRICS_FILE))


## Show elevation 0–90° plus which way the barrel points; easier to read than 0–180.
func _angle_text(angle: float) -> String:
	if angle > 90.0:
		return "◀ %.1f°" % (180.0 - angle)
	return "%.1f° ▶" % angle


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	l.add_theme_constant_override("shadow_offset_x", maxi(2, size / 12))
	l.add_theme_constant_override("shadow_offset_y", maxi(2, size / 10))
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
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 4)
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
		var col := Color("#e8f6ff").lerp(Color("#ffb000"), strength)   # calm white -> strong amber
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
		s.shadow_color = Color(0, 0, 0, 0.35)
		s.shadow_size = 6
		s.shadow_offset = Vector2(0, 4)
		return s
