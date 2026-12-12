class_name MonsterGame
extends Control

## Короткая мини-игра «в ритм»: монстр напевает, нужно наводить мышь на круги.
## Длится меньше 10 секунд. Успех — 5 попаданий из 8.

signal finished(success: bool)

const FONT_PATH := "res://fonts/Caveat.ttf"
const NOTE_COUNT := 10
# Кольцо появляется за WINDOW до удара; удар — ровно на 0.8 + i*BEAT,
# туда же ставится голос в monster_hum.wav.
const START_TIME := 0.08
const BEAT := 0.82
const WINDOW := 0.72
const RADIUS := 42.0
const DURATION := 9.6
const HITS_TO_WIN := 6

var _font: FontVariation
var _t: float = 0.0
var _notes: Array = []
var _hits: int = 0
var _done: bool = false
var _hum: AudioStreamPlayer
var _score: Label
var _viewport: Vector2 = Vector2(1600, 900)
var _mouse_shown: bool = false


func _ready() -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = FontVariation.new()
	_font.base_font = load(FONT_PATH)
	_font.variation_opentype = {"wght": 600}

	var vp := size
	var title := _make_label("она поёт", 38, Color(0.66, 0.16, 0.12, 0.95))
	title.position = Vector2(0, 34)
	title.size = Vector2(vp.x, 50)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	var hint := _make_label("кликай по кругу в такт", 25, Color(0.72, 0.65, 0.53, 0.85))
	hint.position = Vector2(0, 86)
	hint.size = Vector2(vp.x, 34)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)

	_score = _make_label("попадания: 0 / %d" % NOTE_COUNT, 26, Color(0.82, 0.75, 0.6, 0.9))
	_score.position = Vector2(0, vp.y - 90)
	_score.size = Vector2(vp.x, 34)
	_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_score)

	_hum = AudioStreamPlayer.new()
	_hum.volume_db = -6.0
	add_child(_hum)
	var stream := load("res://audio/monster_hum.wav") as AudioStream
	if stream != null:
		_hum.stream = stream


func start() -> void:
	_viewport = get_viewport_rect().size
	position = Vector2.ZERO
	size = _viewport
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_notes.clear()
	for i in NOTE_COUNT:
		var pos := Vector2(
			rng.randf_range(0.16, 0.84) * _viewport.x,
			rng.randf_range(0.30, 0.72) * _viewport.y)
		_notes.append({
			"pos": pos,
			"start": START_TIME + i * BEAT,
			"judged": false,
			"hit": false,
			"judged_at": 0.0,
		})
	_t = 0.0
	_hits = 0
	_done = false
	if _hum.stream != null:
		_hum.play()
	queue_redraw()


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	for n in _notes:
		if n["judged"]:
			continue
		if _t >= float(n["start"]) + WINDOW + 0.12:
			_judge(n, false)
	queue_redraw()
	if _t >= DURATION:
		_finish()


func _input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse := get_viewport().get_mouse_position()
		var best: Dictionary = {}
		var best_d := 1e9
		for n in _notes:
			if n["judged"]:
				continue
			var hit_time: float = float(n["start"]) + WINDOW
			if absf(_t - hit_time) > 0.16:
				continue
			var d: float = mouse.distance_to(n["pos"])
			if d <= RADIUS + 9.0 and d < best_d:
				best_d = d
				best = n
		if not best.is_empty():
			_judge(best, true)


func _judge(n: Dictionary, hit: bool) -> void:
	if n["judged"]:
		return
	n["judged"] = true
	n["judged_at"] = _t
	n["hit"] = hit
	if hit:
		_hits += 1
	_score.text = "попадания: %d / %d" % [_hits, NOTE_COUNT]


func _finish() -> void:
	if _done:
		return
	_done = true
	if _hum.stream != null:
		_hum.stop()
	finished.emit(_hits >= HITS_TO_WIN)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.006, 0.006, 0.94))
	for n in _notes:
		var pos: Vector2 = n["pos"]
		if n["judged"]:
			var age := _t - float(n["judged_at"])
			if age < 0.3:
				var col := Color(0.35, 0.75, 0.35, 0.55) if n["hit"] else Color(0.8, 0.16, 0.12, 0.5)
				draw_circle(pos, RADIUS * (1.0 + age * 1.6), col)
				draw_arc(pos, RADIUS * (1.0 + age * 1.6), 0, TAU, 36, col, 3.0)
			continue
		var t := (_t - float(n["start"])) / WINDOW
		if t < 0.0:
			continue
		t = clamp(t, 0.0, 1.0)
		var ring := lerpf(94.0, RADIUS, t)
		draw_circle(pos, RADIUS, Color(0.86, 0.80, 0.66, 0.10))
		draw_arc(pos, RADIUS, 0, TAU, 40, Color(0.86, 0.80, 0.66, 0.55), 2.0)
		draw_arc(pos, ring, 0, TAU, 40, Color(0.92, 0.84, 0.66, 0.85), 2.5)
		draw_circle(pos, 3.5, Color(0.92, 0.86, 0.7, 0.8))
	var m := get_viewport().get_mouse_position()
	draw_arc(m, 9.0, 0, TAU, 20, Color(0.92, 0.86, 0.7, 0.7), 1.4)
	draw_circle(m, 2.0, Color(0.95, 0.9, 0.75, 0.9))


func _make_label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
