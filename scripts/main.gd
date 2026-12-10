extends Node2D

## Flying Razorback — game loop, states, parallax background, scrolling
## ground, obstacle spawning, collision checks, particles, high-score
## persistence, and all UI (built in code; no external assets).

enum State { READY, PLAYING, OVER }

const VIEW_W := 480.0
const VIEW_H := 720.0
const GROUND_Y := 640.0
const RB_X := 140.0
const RB_Y := 300.0
const OBSTACLE_GAP := 170.0
const OBSTACLE_INTERVAL := 230.0
const BASE_SPEED := 170.0

const COL_CARDINAL := Color("9D2235")
const COL_WHITE := Color.WHITE
const COL_CHARCOAL := Color("1C1C1E")
const COL_TURF := Color("2E6F40")
const COL_TURF_DARK := Color("286036")

var state: int = State.READY
var score := 0
var best := 0
var speed := BASE_SPEED

const RazorbackScript := preload("res://scripts/razorback.gd")
const ObstacleScript := preload("res://scripts/obstacle.gd")

var _world := Node2D.new()
var _rb: RazorbackScript
var _obstacles: Array[ObstacleScript] = []
var _t := 0.0
var _spawn_dist := 0.0
var _ground_scroll := 0.0
var _hill_scroll := 0.0
var _shake := 0.0
var _flash := 0.0
var _restart_ready_at := 0
var _parts: Array[Dictionary] = []

# UI
var _ui := CanvasLayer.new()
var _flash_rect: ColorRect
var _title: Label
var _prompt: Label
var _score_label: Label
var _over_panel: Panel
var _over_title: Label
var _over_score: Label
var _over_best: Label
var _over_rank: Label
var _over_hint: Label
var _restart_btn: Button
var _title_widgets: Array[Control] = []

# Procedural sky texture
var _sky_tex: GradientTexture2D

# Procedural audio (AudioStreamGenerator, no external files)
var _gen := AudioStreamGenerator.new()
var _sfx_player: AudioStreamPlayer
var _pb: AudioStreamGeneratorPlayback
var _tone_dur := 0.0
var _tone_total := 1.0
var _tone_f0 := 0.0
var _tone_f1 := 0.0
var _tone_amp := 0.0
var _phase := 0.0


func _ready() -> void:
	_build_sky()
	_build_world()
	_build_ui()
	_build_sfx()
	_load_best()
	_score_label.visible = false
	_show_over(false)
	_show_title(true)


# ---------------------------------------------------------------- setup

func _build_sky() -> void:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([Color("1B2A4A"), Color("5D4E7B"), Color("C9784E")])
	_sky_tex = GradientTexture2D.new()
	_sky_tex.gradient = grad
	_sky_tex.fill_from = Vector2(0.0, 0.0)
	_sky_tex.fill_to = Vector2(0.0, 1.0)
	_sky_tex.width = 2
	_sky_tex.height = int(VIEW_H)


func _build_world() -> void:
	_world.z_index = 5
	add_child(_world)
	_rb = RazorbackScript.new()
	_rb.position = Vector2(RB_X, RB_Y)
	_world.add_child(_rb)


func _build_ui() -> void:
	add_child(_ui)

	# Hit flash (under the scoreboard so the panel stays readable).
	_flash_rect = ColorRect.new()
	_flash_rect.color = COL_WHITE
	_flash_rect.size = Vector2(VIEW_W, VIEW_H)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.modulate.a = 0.0
	_ui.add_child(_flash_rect)

	_title = _make_label("FLYING RAZORBACK", 42, COL_WHITE)
	_title.position = Vector2(0.0, 150.0)
	_ui.add_child(_title)

	_prompt = _make_label("Press SPACE or CLICK to Flap", 20, COL_WHITE)
	_prompt.position = Vector2(0.0, 520.0)
	_ui.add_child(_prompt)
	_title_widgets.assign([_title, _prompt])

	_score_label = _make_label("0", 58, COL_WHITE)
	_score_label.position = Vector2(0.0, 24.0)
	_ui.add_child(_score_label)

	# Game over scoreboard card: panel plus a VBox so every widget is
	# centered inside the card automatically (no absolute-position drift).
	_over_panel = Panel.new()
	_over_panel.position = Vector2(90.0, 190.0)
	_over_panel.size = Vector2(300.0, 300.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_CARDINAL
	sb.border_color = COL_WHITE
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(16)
	_over_panel.add_theme_stylebox_override("panel", sb)
	_ui.add_child(_over_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(14.0, 14.0)
	box.size = Vector2(272.0, 272.0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	_over_panel.add_child(box)

	_over_title = _make_label("GAME OVER", 26, COL_WHITE)
	box.add_child(_over_title)

	_over_score = _make_label("SCORE 0", 24, COL_WHITE)
	box.add_child(_over_score)

	_over_best = _make_label("BEST 0", 18, Color(1.0, 0.92, 0.75))
	box.add_child(_over_best)

	_over_rank = _make_label("", 20, Color(1.0, 0.85, 0.4))
	box.add_child(_over_rank)

	_restart_btn = Button.new()
	_restart_btn.text = "RESTART"
	_restart_btn.custom_minimum_size = Vector2(0.0, 40.0)
	_restart_btn.focus_mode = Control.FOCUS_NONE
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = COL_WHITE
	bsb.set_corner_radius_all(10)
	bsb.set_content_margin_all(8.0)
	_restart_btn.add_theme_stylebox_override("normal", bsb)
	var hsb := bsb.duplicate()
	hsb.bg_color = Color(0.9, 0.9, 0.92)
	_restart_btn.add_theme_stylebox_override("hover", hsb)
	_restart_btn.add_theme_stylebox_override("pressed", hsb)
	_restart_btn.add_theme_color_override("font_color", COL_CARDINAL)
	_restart_btn.add_theme_font_size_override("font_size", 20)
	_restart_btn.pressed.connect(_restart)
	box.add_child(_restart_btn)

	_over_hint = _make_label("Press R or SPACE to Restart", 14, COL_WHITE)
	box.add_child(_over_hint)


func _make_label(txt: String, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", COL_CHARCOAL)
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(VIEW_W, float(font_size) + 18.0)
	return l


func _build_sfx() -> void:
	_gen.mix_rate = 22050
	_gen.buffer_length = 0.15
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.stream = _gen
	add_child(_sfx_player)
	_sfx_player.play()
	_pb = _sfx_player.get_stream_playback()


func _tone(f0: float, f1: float, dur: float, amp := 0.3) -> void:
	_tone_f0 = f0
	_tone_f1 = f1
	_tone_dur = dur
	_tone_total = dur
	_tone_amp = amp


func _fill_sfx() -> void:
	if _pb == null:
		return
	var n := _pb.get_frames_available()
	if n <= 0:
		return
	var buf := PackedVector2Array()
	buf.resize(n)
	for i in n:
		if _tone_dur > 0.0:
			var u := 1.0 - _tone_dur / _tone_total
			var freq := lerpf(_tone_f0, _tone_f1, u)
			_phase += freq / _gen.mix_rate
			if _phase > 1.0:
				_phase -= 1.0
			var s := sin(_phase * TAU) * _tone_amp * (_tone_dur / _tone_total)
			buf[i] = Vector2(s, s)
			_tone_dur -= 1.0 / _gen.mix_rate
	_pb.push_buffer(buf)


func _exit_tree() -> void:
	if _sfx_player != null:
		_sfx_player.stop()
		_sfx_player.stream = null
	_pb = null


func _load_best() -> void:
	var f := FileAccess.open("user://highscore.save", FileAccess.READ)
	if f != null:
		var raw := f.get_buffer(64).get_string_from_utf8().strip_edges()
		f.close()
		if raw.is_valid_int() and raw.length() <= 18:
			var v := raw.to_int()
			if v >= 0:
				best = v


func _save_best() -> void:
	var tmp := "user://highscore.save.tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_line(str(best))
	f.flush()
	var err := f.get_error()
	f.close()
	if err != OK:
		return
	var dir := DirAccess.open("user://")
	if dir != null:
		dir.rename("highscore.save.tmp", "highscore.save")


# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("flap"):
		if state == State.OVER:
			if Time.get_ticks_msec() >= _restart_ready_at:
				_restart()
			else:
				return
			get_viewport().set_input_as_handled()
			return
		_on_flap()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.keycode == KEY_R and event.pressed and not event.echo:
		if state == State.OVER and Time.get_ticks_msec() >= _restart_ready_at:
			_restart()
			get_viewport().set_input_as_handled()


func _on_flap() -> void:
	match state:
		State.READY:
			_start_game()
		State.PLAYING:
			_rb.flap()
			_tone(500.0, 900.0, 0.09, 0.25)
			_spawn_feathers(_rb.global_position + Vector2(-14.0, 6.0))


# ---------------------------------------------------------------- states

func _start_game() -> void:
	state = State.PLAYING
	_rb.active = true
	_rb.position = Vector2(RB_X, RB_Y)
	_rb.velocity = 0.0
	_rb.flap()
	_tone(500.0, 900.0, 0.09, 0.25)
	_spawn_feathers(_rb.position + Vector2(-14.0, 6.0))
	_score_label.text = "0"
	_score_label.visible = true
	_show_title(false)
	_spawn_dist = 0.0
	_spawn_obstacle()


func _die() -> void:
	state = State.OVER
	_rb.active = false
	_rb.velocity = 0.0
	for o in _obstacles:
		o.speed = 0.0
	_shake = 9.0
	_flash = 0.75
	_tone(200.0, 55.0, 0.4, 0.5)
	_spawn_dust(Vector2(_rb.global_position.x, GROUND_Y - 4.0))
	if score > best:
		best = score
		_save_best()
	_over_score.text = "SCORE %d" % score
	_over_best.text = "BEST %d" % best
	_over_rank.text = _rank_for(score)
	_show_over(true)
	_restart_ready_at = Time.get_ticks_msec() + 400


func _restart() -> void:
	for o in _obstacles:
		o.queue_free()
	_obstacles.clear()
	score = 0
	speed = BASE_SPEED
	_score_label.text = "0"
	_score_label.visible = false
	_rb.active = false
	_rb.velocity = 0.0
	_rb.rotation = 0.0
	_rb.wing_angle = -0.4
	_rb.position = Vector2(RB_X, RB_Y)
	state = State.READY
	_show_over(false)
	_show_title(true)


func _show_title(show_it: bool) -> void:
	for w in _title_widgets:
		w.visible = show_it


func _show_over(show_it: bool) -> void:
	_over_panel.visible = show_it


func _rank_for(s: int) -> String:
	if s >= 15:
		return "WOO PIG LEGEND!"
	if s >= 10:
		return "ALL-SEC"
	if s >= 5:
		return "VARSITY"
	return "ROOKIE"


# ---------------------------------------------------------------- gameplay

func _spawn_obstacle() -> void:
	var o := ObstacleScript.new()
	o.gap_h = OBSTACLE_GAP
	o.speed = speed
	o.gap_y = randf_range(160.0, GROUND_Y - 170.0)
	o.position = Vector2(VIEW_W + 60.0, 0.0)
	_world.add_child(o)
	_obstacles.append(o)


func _check_score() -> void:
	for o in _obstacles:
		if o.scored:
			continue
		var rb_left := _rb.global_position.x - _rb.HITBOX_RADIUS
		if rb_left > o.position.x + ObstacleScript.COLLIDER_HALF:
			o.scored = true
			score += 1
			_score_label.text = str(score)
			_tone(880.0, 1318.0, 0.1, 0.25)
	speed = BASE_SPEED + minf(float(score), 35.0) * 2.0
	for o in _obstacles:
		o.speed = speed


func _check_collisions() -> void:
	if _rb.circle_hits_rect(Rect2(-200.0, GROUND_Y, VIEW_W + 400.0, 200.0)):
		_die()
		return
	for o in _obstacles:
		for rect in o.get_colliders():
			if _rb.circle_hits_rect(rect):
				_die()
				return


func _cleanup_obstacles() -> void:
	for i in range(_obstacles.size() - 1, -1, -1):
		if not is_instance_valid(_obstacles[i]) or _obstacles[i].is_queued_for_deletion():
			_obstacles.remove_at(i)


# ---------------------------------------------------------------- particles

func _spawn_feathers(at: Vector2) -> void:
	for i in 7:
		var life := randf_range(0.35, 0.6)
		var col := COL_WHITE if i % 2 == 0 else Color(0.93, 0.88, 0.88)
		if i == 3:
			col = COL_CARDINAL
		_parts.append({
			"p": at + Vector2(randf_range(-6.0, 6.0), randf_range(-6.0, 6.0)),
			"v": Vector2(randf_range(-90.0, -20.0), randf_range(-110.0, 20.0)),
			"life": life,
			"max": life,
			"c": col,
			"s": randf_range(2.0, 4.5),
		})


func _spawn_dust(at: Vector2) -> void:
	for i in 12:
		var life := randf_range(0.4, 0.7)
		_parts.append({
			"p": at + Vector2(randf_range(-10.0, 10.0), randf_range(-4.0, 2.0)),
			"v": Vector2(randf_range(-120.0, 120.0), randf_range(-160.0, -30.0)),
			"life": life,
			"max": life,
			"c": Color(0.85, 0.8, 0.6),
			"s": randf_range(2.5, 5.0),
		})


func _update_parts(delta: float) -> void:
	for i in range(_parts.size() - 1, -1, -1):
		var p: Dictionary = _parts[i]
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			_parts.remove_at(i)
			continue
		p["v"] = Vector2(p["v"]) + Vector2(0.0, 500.0 * delta)
		p["p"] = Vector2(p["p"]) + Vector2(p["v"]) * delta


# ---------------------------------------------------------------- loop

func _physics_process(delta: float) -> void:
	_t += delta
	_fill_sfx()
	match state:
		State.READY:
			_ground_scroll += speed * delta * 0.4
			_hill_scroll += speed * delta * 0.4
			_rb.position.y = RB_Y + sin(_t * 2.4) * 8.0
			_rb.rotation = sin(_t * 2.4 + 1.2) * 0.06
		State.PLAYING:
			_ground_scroll += speed * delta
			_hill_scroll += speed * delta
			_spawn_dist += speed * delta
			if _spawn_dist >= OBSTACLE_INTERVAL:
				_spawn_dist -= OBSTACLE_INTERVAL
				_spawn_obstacle()
			_cleanup_obstacles()
			_check_collisions()
			if state == State.PLAYING:
				_check_score()
		State.OVER:
			pass
	_update_parts(delta)

	# Screen shake.
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - 30.0 * delta)
		_world.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	else:
		_world.position = Vector2.ZERO

	# Hit flash.
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - 2.5 * delta)
		_flash_rect.modulate.a = _flash
	else:
		_flash_rect.modulate.a = 0.0

	if state == State.READY:
		_prompt.modulate.a = 0.55 + 0.45 * sin(_t * 5.0)
	if state == State.OVER:
		_over_hint.modulate.a = 0.55 + 0.45 * sin(_t * 5.0)

	queue_redraw()


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	# Twilight Ozark sky.
	if _sky_tex != null:
		draw_texture_rect(_sky_tex, Rect2(0.0, 0.0, VIEW_W, VIEW_H), false)
	# Distant parallax hills.
	_draw_hills(0.25, 470.0, 26.0, Color("2A3550"))
	_draw_hills(0.45, 500.0, 20.0, Color("222C42"))
	_draw_stadium_lights()
	_draw_ground()
	# Feather/dust particles (world coordinates).
	for p in _parts:
		var a := clampf(float(p["life"]) / float(p["max"]), 0.0, 1.0)
		var col: Color = p["c"]
		col.a = a
		draw_circle(Vector2(p["p"]), float(p["s"]) * a + 0.5, col)


func _draw_hills(scroll_factor: float, base_y: float, amp: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var off := _hill_scroll * scroll_factor
	pts.append(Vector2(0.0, VIEW_H))
	for i in 25:
		var x := VIEW_W * float(i) / 24.0
		var y := base_y + sin((x + off) / 80.0) * amp + sin((x + off) / 29.0) * amp * 0.4
		pts.append(Vector2(x, y))
	pts.append(Vector2(VIEW_W, VIEW_H))
	draw_polygon(pts, PackedColorArray([col]))


func _draw_stadium_lights() -> void:
	var spacing := 240.0
	var off := fposmod(_hill_scroll * 0.55, spacing)
	var x := -off
	while x < VIEW_W + spacing:
		var top := 430.0
		draw_rect(Rect2(x - 2.0, top, 4.0, GROUND_Y - top), COL_CHARCOAL, true)
		draw_rect(Rect2(x - 18.0, top - 14.0, 36.0, 16.0), COL_CHARCOAL, true)
		for k in 6:
			var lx := x - 15.0 + float(k) * 6.0
			draw_circle(Vector2(lx, top - 6.0), 4.0, Color(1.0, 0.93, 0.7, 0.35))
			draw_circle(Vector2(lx, top - 6.0), 2.0, Color(1.0, 0.95, 0.8))
		x += spacing


func _draw_ground() -> void:
	draw_rect(Rect2(0.0, GROUND_Y, VIEW_W, VIEW_H - GROUND_Y), COL_TURF, true)
	# Scrolling mowing stripes + yard lines (parity tied to world index
	# so colors do not flicker while scrolling).
	var stripe_w := 80.0
	var first := int(floor(_ground_scroll / stripe_w))
	var x0 := float(first) * stripe_w - _ground_scroll
	var k := first
	while x0 < VIEW_W:
		if k % 2 == 0:
			draw_rect(Rect2(x0, GROUND_Y, stripe_w, VIEW_H - GROUND_Y), COL_TURF_DARK, true)
		draw_rect(Rect2(x0, GROUND_Y, 3.0, VIEW_H - GROUND_Y), Color(1.0, 1.0, 1.0, 0.85), true)
		x0 += stripe_w
		k += 1
	# Sideline borders.
	draw_rect(Rect2(0.0, GROUND_Y, VIEW_W, 4.0), COL_WHITE, true)
	draw_rect(Rect2(0.0, GROUND_Y + 4.0, VIEW_W, 3.0), COL_CHARCOAL, true)
