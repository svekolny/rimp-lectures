extends CanvasLayer

signal monster_game_finished(success: bool)

## Интерфейс как пометки на полях: рукописный шрифт, без панелей, слотов
## и пиксельных плашек. Системных элементов минимум — только цель, подсказка
## у прицела, следы предметов и физические записки.

const FONT_HAND_PATH := "res://fonts/Caveat.ttf"
const FONT_NEUCHA_PATH := "res://fonts/Neucha.ttf"
const FONT_MARCK_PATH := "res://fonts/MarckScript-Regular.ttf"
const FONT_SERIF_PATH := "res://fonts/YesevaOne-Regular.ttf"
const UI := "res://ui/"
const SANITY_BAR := preload("res://sanity_bar.gd")

const COL_CREAM := Color(0.68, 0.63, 0.52)
const COL_DIM := Color(0.44, 0.40, 0.33)
const COL_RUST := Color(0.54, 0.23, 0.15)
const COL_INK := Color(0.17, 0.14, 0.11)
const COL_BRASS := Color(0.55, 0.45, 0.28)

var _hand_p: Font
var _hand_woman: Font
var _hand_master: Font
var _serif: Font

var _crosshair: TextureRect
var _objective: Label
var _items: Label
var _items_left: float = 0.0
var _prompt: Label
var _notify_label: Label
var _notification_left: float = 0.0

var _note_root: Control
var _note_page: Control
var _note_bg: TextureRect
var _note_title: Label
var _note_body: Label
var _note_hint: Label

var _code_root: Control
var _code_holder: Control
var _code_digits: Array = []
var _code_error: Label

var _ending: ColorRect
var _ending_title: Label
var _ending_sub: Label

var _confirm_root: Control
var _confirm_callback: Callable

var _game: Control = null
var _jumpscare: Control
var _jumpscare_flash: ColorRect
var _jumpscare_face: TextureRect
var _jumpscare_frames: Array = []
var _jumpscare_t: float = 0.0
var _jumpscare_i: int = 0
var _gameover: Control
var _alert_flash: ColorRect

var _rick_root: Control
var _rick_image: TextureRect
var _rick_audio: AudioStreamPlayer
var _rick_frames: Array = []
var _rick_t: float = 0.0
var _rick_i: int = 0
const RICK_FRAME_DT := 0.1

var _eyes_overlay: ColorRect
var _fade: ColorRect

var _sanity_root: VBoxContainer
var _sanity_bar: Control
var _sanity_label: Label
var _eyes_signal_flash: ColorRect
var _eyes_signal_label: Label

var _modal: String = ""
var _code: String = ""
var _intro_active: bool = false


func _ready() -> void:
	add_to_group("hud")
	_hand_p = _variation(FONT_HAND_PATH, 600)
	_hand_woman = load(FONT_NEUCHA_PATH)
	_hand_master = load(FONT_MARCK_PATH)
	_serif = load(FONT_SERIF_PATH)

	_build_ui()

	GameState.inventory_changed.connect(_update_items)
	GameState.notification_requested.connect(_show_notification)
	GameState.prompt_changed.connect(_set_prompt)
	GameState.code_lock_requested.connect(_open_code_lock)
	GameState.ending_requested.connect(show_ending)
	GameState.objective_changed.connect(_set_objective)
	GameState.sanity_changed.connect(_on_sanity_changed)
	GameState.sanity_depleted.connect(_on_sanity_depleted)

	_update_items()
	_set_prompt("")
	GameState.set_objective("Осмотреться. Дверь спальни заперта")
	_on_sanity_changed(GameState.sanity)

	get_tree().create_timer(1.2).timeout.connect(
		func(): GameState.notify("Ты не помнишь, как здесь оказался. Осмотрись")
	)


func _variation(path: String, weight: int) -> FontVariation:
	var v := FontVariation.new()
	v.base_font = load(path)
	v.variation_opentype = {"wght": weight}
	return v


func _label(text: String, font: Font, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.62))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# --------------------------------------------------------------------- UI
func _build_ui() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_crosshair = TextureRect.new()
	_crosshair.texture = load(UI + "dot.png")
	_crosshair.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crosshair.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.offset_left = -8
	_crosshair.offset_top = -8
	_crosshair.offset_right = 8
	_crosshair.offset_bottom = 8
	_crosshair.modulate.a = 0.38
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_crosshair)

	_objective = _label("", _hand_p, 26, Color(0.64, 0.58, 0.47, 0.8))
	_objective.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_objective.offset_left = 32
	_objective.offset_top = 20
	_objective.offset_right = 720
	_objective.offset_bottom = 120
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_objective)

	_make_sanity_bar(root)

	_items = _label("", _hand_p, 24, Color(0.56, 0.51, 0.42, 0.85))
	_items.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_items.offset_left = 32
	_items.offset_top = -104
	_items.offset_right = 660
	_items.offset_bottom = -40
	_items.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_items.visible = false
	root.add_child(_items)

	_prompt = _label("", _hand_p, 30, COL_CREAM)
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_left = -450
	_prompt.offset_top = -198
	_prompt.offset_right = 450
	_prompt.offset_bottom = -142
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt.visible = false
	root.add_child(_prompt)

	_notify_label = _label("", _hand_p, 26, Color(0.64, 0.58, 0.47, 0.9))
	_notify_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_notify_label.offset_left = -560
	_notify_label.offset_top = 18
	_notify_label.offset_right = -32
	_notify_label.offset_bottom = 110
	_notify_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_notify_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notify_label.modulate.a = 0.0
	root.add_child(_notify_label)

	_build_note(root)
	_build_lock(root)
	_build_ending(root)
	_build_confirm(root)
	_build_rickroll()
	_eyes_overlay = ColorRect.new()
	_eyes_overlay.color = Color(0.01, 0.01, 0.01, 1.0)
	_eyes_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_eyes_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eyes_overlay.modulate.a = 0.0
	_eyes_overlay.visible = false
	root.add_child(_eyes_overlay)

	_eyes_signal_flash = ColorRect.new()
	_eyes_signal_flash.color = Color(0.86, 0.80, 0.64, 0.0)
	_eyes_signal_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_eyes_signal_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eyes_overlay.add_child(_eyes_signal_flash)

	_eyes_signal_label = _label("тишина. она ушла", _hand_p, 46, Color(0.80, 0.74, 0.60, 1.0))
	_eyes_signal_label.set_anchors_preset(Control.PRESET_CENTER)
	_eyes_signal_label.offset_left = -520
	_eyes_signal_label.offset_top = -40
	_eyes_signal_label.offset_right = 520
	_eyes_signal_label.offset_bottom = 40
	_eyes_signal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_eyes_signal_label.modulate.a = 0.0
	_eyes_overlay.add_child(_eyes_signal_label)

	# Полоса рассудка должна оставаться видимой поверх затемнения от закрытых глаз.
	root.move_child(_sanity_root, _eyes_overlay.get_index() + 1)

	_build_intro(root)
	_build_jumpscare()
	_build_gameover()


func _make_sanity_bar(root: Control) -> void:
	_sanity_root = VBoxContainer.new()
	_sanity_root.name = "Sanity"
	_sanity_root.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_sanity_root.offset_left = -310
	_sanity_root.offset_top = -58
	_sanity_root.offset_right = -32
	_sanity_root.offset_bottom = -10
	_sanity_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sanity_root.add_theme_constant_override("separation", 1)
	root.add_child(_sanity_root)

	_sanity_bar = SANITY_BAR.new()
	_sanity_bar.custom_minimum_size = Vector2(250, 12)
	_sanity_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sanity_root.add_child(_sanity_bar)

	_sanity_label = _label("рассудок", _hand_p, 21, Color(0.56, 0.51, 0.42, 0.85))
	_sanity_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sanity_root.add_child(_sanity_label)


func _on_sanity_changed(value: float) -> void:
	if not is_instance_valid(_sanity_bar):
		return
	var v := clampf(value, 0.0, 1.0)
	_sanity_bar.call("set_value", v)
	if is_instance_valid(_sanity_label):
		_sanity_label.modulate.a = 1.0 if v > 0.2 else 0.62


func _on_sanity_depleted() -> void:
	GameState.set_flag("ended", true)
	show_game_over()


func eyes_signal() -> void:
	if not is_instance_valid(_eyes_signal_flash) or not is_instance_valid(_eyes_signal_label):
		return
	_eyes_signal_flash.color = Color(0.86, 0.80, 0.64, 0.0)
	_eyes_signal_label.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(_eyes_signal_flash, "color:a", 0.85, 0.06)
	t.parallel().tween_property(_eyes_signal_label, "modulate:a", 1.0, 0.12)
	t.tween_property(_eyes_signal_flash, "color:a", 0.0, 0.7)
	t.tween_interval(0.45)
	t.tween_property(_eyes_signal_label, "modulate:a", 0.0, 0.5)


func _build_gameover() -> void:
	_gameover = Control.new()
	_gameover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gameover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gameover.visible = false
	add_child(_gameover)

	var black := ColorRect.new()
	black.color = Color(0.02, 0.005, 0.005, 1.0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gameover.add_child(black)

	var face := TextureRect.new()
	face.texture = load(UI + "monster_face.png")
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.modulate = Color(0.5, 0.35, 0.35, 0.16)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gameover.add_child(face)

	var title := _label("ОНА ЗАБРАЛА ТЕБЯ", _hand_p, 58, Color(0.72, 0.22, 0.16))
	title.set_anchors_preset(Control.PRESET_CENTER)
	title.offset_left = -600
	title.offset_top = -110
	title.offset_right = 600
	title.offset_bottom = -30
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gameover.add_child(title)

	var sub := _label("ты не выдержал", _hand_p, 32, Color(0.62, 0.55, 0.45))
	sub.set_anchors_preset(Control.PRESET_CENTER)
	sub.offset_left = -400
	sub.offset_top = -20
	sub.offset_right = 400
	sub.offset_bottom = 26
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gameover.add_child(sub)

	var hint := _label("R — начать заново", _hand_p, 26, Color(0.55, 0.48, 0.38))
	hint.set_anchors_preset(Control.PRESET_CENTER)
	hint.offset_left = -300
	hint.offset_top = 100
	hint.offset_right = 300
	hint.offset_bottom = 140
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gameover.add_child(hint)

	_alert_flash = ColorRect.new()
	_alert_flash.color = Color(0.5, 0.02, 0.02, 0.0)
	_alert_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_alert_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_alert_flash)


func monster_alert() -> void:
	if _alert_flash == null:
		return
	_alert_flash.color.a = 0.0
	var t := create_tween()
	t.tween_property(_alert_flash, "color:a", 0.4, 0.07)
	t.tween_property(_alert_flash, "color:a", 0.0, 1.1)


func show_game_over() -> void:
	_modal = "gameover"
	GameState.set_flag("ended", true)
	_gameover.visible = true
	GameState.block_ui(true)
	_set_modal_hud_visible(false)
	get_tree().paused = false


func _build_jumpscare() -> void:
	_jumpscare = Control.new()
	_jumpscare.set_anchors_preset(Control.PRESET_FULL_RECT)
	_jumpscare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jumpscare.visible = false
	add_child(_jumpscare)

	var black := ColorRect.new()
	black.color = Color(0.01, 0.0, 0.0, 1.0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jumpscare.add_child(black)

	var face := TextureRect.new()
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sheet: Texture2D = load(UI + "freddy_sheet.png")
	if sheet != null:
		var fw := 220
		var fh := 124
		var count := int(sheet.get_width() / fw)
		for i in count:
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(i * fw, 0, fw, fh)
			_jumpscare_frames.append(atlas)
	if not _jumpscare_frames.is_empty():
		face.texture = _jumpscare_frames[0]
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_jumpscare.add_child(face)
	_jumpscare_face = face

	_jumpscare_flash = ColorRect.new()
	_jumpscare_flash.color = Color(0.45, 0.0, 0.0, 0.0)
	_jumpscare_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_jumpscare_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jumpscare.add_child(_jumpscare_flash)


func show_jumpscare(hold: bool = false) -> void:
	if not _modal.is_empty():
		return
	_modal = "jumpscare"
	_jumpscare.visible = true
	_jumpscare.modulate.a = 1.0
	_jumpscare_flash.color.a = 0.75
	_jumpscare_i = 0
	_jumpscare_t = 0.0
	if not _jumpscare_frames.is_empty():
		_jumpscare_face.texture = _jumpscare_frames[0]
	_jumpscare_face.pivot_offset = get_viewport().get_visible_rect().size / 2.0
	_jumpscare_face.scale = Vector2(0.72, 0.72)
	GameState.block_ui(true)
	_set_modal_hud_visible(false)
	GameState.play_scare()
	var p := get_tree().get_first_node_in_group("player")
	if p != null and p.has_method("shake"):
		p.shake(0.09, 0.9)
	var t := create_tween()
	t.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(_jumpscare_face, "scale", Vector2(1.3, 1.3), 0.16)
	t.parallel().tween_property(_jumpscare_flash, "color:a", 0.0, 0.35)
	# тряска
	t.tween_property(_jumpscare, "position", Vector2(24, -16), 0.04)
	t.tween_property(_jumpscare, "position", Vector2(-22, 14), 0.04)
	t.tween_property(_jumpscare, "position", Vector2(16, 18), 0.04)
	t.tween_property(_jumpscare, "position", Vector2(-14, -12), 0.04)
	t.tween_property(_jumpscare, "position", Vector2(8, 10), 0.04)
	t.tween_property(_jumpscare, "position", Vector2.ZERO, 0.04)
	t.tween_interval(0.25)
	if not hold:
		t.tween_property(_jumpscare, "modulate:a", 0.0, 0.45)
	await t.finished
	if hold:
		# Скример остаётся на экране до закрытия игры
		_jumpscare_face.scale = Vector2(1.35, 1.35)
		return
	_jumpscare.visible = false
	_jumpscare.modulate.a = 1.0
	_jumpscare.position = Vector2.ZERO
	_jumpscare_face.scale = Vector2.ONE
	_modal = ""
	GameState.block_ui(false)
	_set_modal_hud_visible(true)


func show_monster_game() -> void:
	if not _modal.is_empty():
		return
	_modal = "monster"
	_set_modal_hud_visible(false)
	GameState.block_ui(true)
	_game = MonsterGame.new()
	add_child(_game)
	_game.finished.connect(_on_monster_game_finished)
	_game.start()


func _on_monster_game_finished(success: bool) -> void:
	if _game != null:
		_game.queue_free()
		_game = null
	_modal = ""
	GameState.block_ui(false)
	_set_modal_hud_visible(true)
	monster_game_finished.emit(success)


func _build_note(root: Control) -> void:
	_note_root = Control.new()
	_note_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_note_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_root.visible = false
	root.add_child(_note_root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.02, 0.48)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_root.add_child(dim)

	_note_page = Control.new()
	_note_page.set_anchors_preset(Control.PRESET_CENTER)
	_note_page.offset_left = -390
	_note_page.offset_top = -300
	_note_page.offset_right = 390
	_note_page.offset_bottom = 300
	_note_page.pivot_offset = Vector2(390, 300)
	_note_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_page.modulate = Color(0.56, 0.54, 0.50, 1.0)
	_note_root.add_child(_note_page)

	_note_bg = TextureRect.new()
	_note_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_note_bg.stretch_mode = TextureRect.STRETCH_SCALE
	_note_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_note_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_page.add_child(_note_bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 78)
	margin.add_theme_constant_override("margin_right", 78)
	margin.add_theme_constant_override("margin_top", 48)
	margin.add_theme_constant_override("margin_bottom", 30)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_page.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	margin.add_child(box)

	_note_title = _label("", _hand_p, 38, COL_INK)
	_note_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_note_title)

	_note_body = _label("", _hand_p, 29, COL_INK)
	_note_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_body.add_theme_constant_override("line_spacing", 5)
	_note_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_note_body)

	_note_hint = _label("E", _hand_p, 24, Color(0.72, 0.66, 0.54, 0.8))
	_note_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_note_hint.offset_left = -200
	_note_hint.offset_top = -58
	_note_hint.offset_right = 200
	_note_hint.offset_bottom = -26
	_note_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note_root.add_child(_note_hint)


func _build_lock(root: Control) -> void:
	_code_root = Control.new()
	_code_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_code_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_code_root.visible = false
	root.add_child(_code_root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.02, 0.58)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_code_root.add_child(dim)

	_code_holder = Control.new()
	_code_holder.set_anchors_preset(Control.PRESET_CENTER)
	_code_holder.offset_left = -320
	_code_holder.offset_top = -210
	_code_holder.offset_right = 320
	_code_holder.offset_bottom = 210
	_code_holder.pivot_offset = Vector2(320, 210)
	_code_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_code_root.add_child(_code_holder)

	var title := _label("замок", _hand_p, 32, Color(0.68, 0.62, 0.50, 0.9))
	title.set_anchors_preset(Control.PRESET_TOP_LEFT)
	title.offset_left = 0
	title.offset_top = 6
	title.offset_right = 640
	title.offset_bottom = 54
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_holder.add_child(title)

	for i in 3:
		var digit := _label("·", _serif, 92, COL_BRASS)
		digit.set_anchors_preset(Control.PRESET_TOP_LEFT)
		var cx := 170 + i * 150
		digit.offset_left = cx - 75
		digit.offset_top = 120
		digit.offset_right = cx + 75
		digit.offset_bottom = 280
		digit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		digit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		digit.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		digit.add_theme_constant_override("shadow_offset_x", 4)
		digit.add_theme_constant_override("shadow_offset_y", 4)
		_code_holder.add_child(digit)
		_code_digits.append(digit)

	_code_error = _label("", _hand_p, 26, Color(0.72, 0.30, 0.22, 0.95))
	_code_error.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_code_error.offset_left = 0
	_code_error.offset_top = 290
	_code_error.offset_right = 640
	_code_error.offset_bottom = 330
	_code_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_holder.add_child(_code_error)

	var hint := _label("три цифры · Enter · Esc", _hand_p, 24, Color(0.66, 0.60, 0.48, 0.85))
	hint.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hint.offset_left = 0
	hint.offset_top = 362
	hint.offset_right = 640
	hint.offset_bottom = 400
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_holder.add_child(hint)


func _build_ending(root: Control) -> void:
	_ending = ColorRect.new()
	_ending.color = Color(0, 0, 0, 1)
	_ending.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ending.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ending.visible = false
	root.add_child(_ending)

	_ending_title = _label("", _hand_p, 60, COL_CREAM)
	_ending_title.set_anchors_preset(Control.PRESET_CENTER)
	_ending_title.offset_left = -500
	_ending_title.offset_top = -120
	_ending_title.offset_right = 500
	_ending_title.offset_bottom = -20
	_ending_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending.add_child(_ending_title)

	_ending_sub = _label("", _hand_p, 30, COL_RUST)
	_ending_sub.set_anchors_preset(Control.PRESET_CENTER)
	_ending_sub.offset_left = -500
	_ending_sub.offset_top = -10
	_ending_sub.offset_right = 500
	_ending_sub.offset_bottom = 40
	_ending_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending.add_child(_ending_sub)

	var hint := _label("R — выйти", _hand_p, 24, COL_DIM)
	hint.set_anchors_preset(Control.PRESET_CENTER)
	hint.offset_left = -300
	hint.offset_top = 110
	hint.offset_right = 300
	hint.offset_bottom = 145
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending.add_child(hint)


func _build_confirm(root: Control) -> void:
	_confirm_root = Control.new()
	_confirm_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm_root.visible = false
	root.add_child(_confirm_root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.02, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm_root.add_child(dim)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -520
	box.offset_top = -130
	box.offset_right = 520
	box.offset_bottom = 130
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	_confirm_root.add_child(box)

	var question := _label("Точно открыть записку?", _hand_p, 44, COL_CREAM)
	question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(question)

	var warning := _label("Она выглядит... неправильно.", _hand_p, 28, COL_RUST)
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(warning)

	var hint := _label("E — открыть        Esc — оставить", _hand_p, 24, COL_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(hint)


func _build_rickroll() -> void:
	_rick_root = Control.new()
	_rick_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rick_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rick_root.visible = false
	add_child(_rick_root)

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.01, 0.01, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rick_root.add_child(dim)

	_rick_image = TextureRect.new()
	_rick_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rick_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_rick_image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rick_image.set_anchors_preset(Control.PRESET_CENTER)
	_rick_image.offset_left = -300
	_rick_image.offset_top = -280
	_rick_image.offset_right = 300
	_rick_image.offset_bottom = 218
	_rick_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rick_root.add_child(_rick_image)

	var cap_box := VBoxContainer.new()
	cap_box.set_anchors_preset(Control.PRESET_CENTER)
	cap_box.offset_left = -420
	cap_box.offset_top = 226
	cap_box.offset_right = 420
	cap_box.offset_bottom = 330
	cap_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	cap_box.add_theme_constant_override("separation", 2)
	_rick_root.add_child(cap_box)

	var caption := _label("ты знал, на что шёл", _hand_p, 34, COL_CREAM)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap_box.add_child(caption)

	var hint := _label("E — закрыть", _hand_p, 24, COL_DIM)
	hint.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hint.offset_left = -300
	hint.offset_top = 20
	hint.offset_right = -30
	hint.offset_bottom = 56
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rick_root.add_child(hint)

	# настоящий гиф: спрайт-лист из кадров оригинального клипа
	var sheet: Texture2D = load(UI + "rick_sheet.png")
	if sheet != null:
		var frame_w := 306
		var frame_h := 254
		var count := int(sheet.get_width() / frame_w)
		for i in count:
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(i * frame_w, 0, frame_w, frame_h)
			_rick_frames.append(atlas)
	if not _rick_frames.is_empty():
		_rick_image.texture = _rick_frames[0]

	_rick_audio = AudioStreamPlayer.new()
	_rick_audio.volume_db = -18.0
	add_child(_rick_audio)
	var stream: AudioStream = load("res://audio/rickroll.mp3")
	if stream is AudioStreamMP3:
		stream.loop = true
	elif stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_rick_audio.stream = stream


func _build_intro(root: Control) -> void:
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade)

	var title := _label("дом не отпускает", _hand_p, 62, COL_CREAM)
	title.set_anchors_preset(Control.PRESET_CENTER)
	title.offset_left = -560
	title.offset_top = -110
	title.offset_right = 560
	title.offset_bottom = -20
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fade.add_child(title)

	var sub := _label("он помнит тебя", _hand_p, 34, COL_RUST)
	sub.set_anchors_preset(Control.PRESET_CENTER)
	sub.offset_left = -400
	sub.offset_top = -4
	sub.offset_right = 400
	sub.offset_bottom = 44
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fade.add_child(sub)

	var hint := _label("WASD — идти    Shift — бежать    E — действие    Q — закрыть глаза\nклик — начать",
		_hand_p, 24, Color(0.66, 0.60, 0.48, 0.9))
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_left = -560
	hint.offset_top = -120
	hint.offset_right = 560
	hint.offset_bottom = -66
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fade.add_child(hint)

	# Интро показывается сразу и ждёт клика.
	_fade.visible = true
	_intro_active = true


# ------------------------------------------------------------------ update
func _process(delta: float) -> void:
	if _modal == "jumpscare" and not _jumpscare_frames.is_empty():
		_jumpscare_t += delta
		if _jumpscare_t >= 0.08:
			_jumpscare_t = 0.0
			_jumpscare_i = (_jumpscare_i + 1) % _jumpscare_frames.size()
			_jumpscare_face.texture = _jumpscare_frames[_jumpscare_i]

	if _items_left > 0.0:
		_items_left -= delta
		_items.modulate.a = clamp(_items_left / 0.8, 0.0, 1.0)
		if _items_left <= 0.0:
			_items.visible = false

	if _notification_left > 0.0:
		_notification_left -= delta
		_notify_label.modulate.a = clamp(_notification_left / 0.6, 0.0, 1.0)
		if _notification_left <= 0.0:
			_notify_label.text = ""

	if _modal == "rickroll":
		_rick_t += delta
		if _rick_t >= RICK_FRAME_DT:
			_rick_t = 0.0
			_rick_i = (_rick_i + 1) % maxi(1, _rick_frames.size())
			_rick_image.texture = _rick_frames[_rick_i]

	if is_instance_valid(_eyes_overlay):
		var target := 1.0 if GameState.eyes_closed else 0.0
		_eyes_overlay.modulate.a = move_toward(_eyes_overlay.modulate.a, target, delta * 8.0)
		_eyes_overlay.visible = _eyes_overlay.modulate.a > 0.01


func _update_items() -> void:
	var names := PackedStringArray()
	for key_name in GameState.keys.values():
		names.append(str(key_name))
	if names.is_empty():
		_items.text = ""
		_items.visible = false
		return
	_items.text = "в карманах: " + ", ".join(names)
	_items.visible = true
	_items.modulate.a = 1.0
	_items_left = 9.0


func _set_objective(text: String) -> void:
	if is_instance_valid(_objective):
		_objective.text = ("· " + text) if not text.is_empty() else ""
		_objective.visible = not text.is_empty()


func _set_prompt(text: String) -> void:
	if text.begins_with("[E] "):
		text = text.substr(4)
	elif text.begins_with("[E]"):
		text = text.substr(3)
	_prompt.text = ("E — " + text) if not text.is_empty() else ""
	_prompt.visible = not text.is_empty() and _modal.is_empty()


func _show_notification(message: String) -> void:
	_notify_label.text = message
	_notify_label.modulate.a = 1.0
	_notification_left = 4.5


# ------------------------------------------------------------------- note
func _note_style(hand: String) -> Dictionary:
	match hand:
		"woman":
			return {"font": _hand_woman, "title": 34, "body": 27, "ink": Color(0.24, 0.17, 0.13),
				"bg": "note_cream", "rot": 0.0}
		"master":
			return {"font": _hand_master, "title": 36, "body": 28, "ink": Color(0.18, 0.17, 0.17),
				"bg": "note_cream", "rot": 0.0}
		"scratched":
			return {"font": _hand_woman, "title": 28, "body": 23, "ink": Color(0.20, 0.18, 0.16),
				"bg": "note_grey", "rot": 0.0}
		"plaque":
			return {"font": _serif, "title": 26, "body": 22, "ink": Color(0.20, 0.15, 0.10),
				"bg": "note_yellow", "rot": 0.0}
		_:
			return {"font": _hand_p, "title": 38, "body": 29, "ink": COL_INK,
				"bg": "note_light", "rot": 0.0}


func show_note(title: String, body: String, hand: String = "protagonist") -> void:
	if not _modal.is_empty():
		return
	var s := _note_style(hand)
	_modal = "note"
	_note_title.text = title
	_note_title.add_theme_font_override("font", s["font"])
	_note_title.add_theme_font_size_override("font_size", s["title"])
	_note_title.add_theme_color_override("font_color", s["ink"])
	_note_body.text = body
	_note_body.add_theme_font_override("font", s["font"])
	_note_body.add_theme_font_size_override("font_size", s["body"])
	_note_body.add_theme_color_override("font_color", s["ink"])
	# Бумага светлая, шрифт и так рукописный — тень только мешает читать.
	_note_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.14))
	_note_title.add_theme_constant_override("shadow_offset_x", 1)
	_note_title.add_theme_constant_override("shadow_offset_y", 1)
	_note_body.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.12))
	_note_body.add_theme_constant_override("shadow_offset_x", 1)
	_note_body.add_theme_constant_override("shadow_offset_y", 1)
	_note_bg.texture = load(UI + str(s["bg"]) + ".png")
	_note_page.rotation = deg_to_rad(float(s["rot"]))
	_note_root.visible = true
	GameState.block_ui(true)
	_set_modal_hud_visible(false)
	call_deferred("_fit_note")


func _fit_note() -> void:
	# Бумага подстраивается под текст: короткие записки больше не висят
	# на огромном пустом листе.
	if _note_page == null or not _note_root.visible:
		return
	await get_tree().process_frame
	if _note_page == null or not _note_root.visible:
		return
	var title_font := _note_title.get_theme_font("font")
	var title_size := _note_title.get_theme_font_size("font_size")
	var body_font := _note_body.get_theme_font("font")
	var body_size := _note_body.get_theme_font_size("font_size")
	var body_spacing := _note_body.get_theme_constant("line_spacing")
	var title_lines := _note_title.get_line_count()
	var body_lines := _note_body.get_line_count()
	var title_h := float(title_lines) * title_font.get_height(title_size)
	var body_h := float(body_lines) * body_font.get_height(body_size) \
		+ float(max(0, body_lines - 1)) * float(body_spacing)
	var w := 780.0
	var h := clampf(48.0 + title_h + 16.0 + body_h + 30.0, 240.0, 600.0)
	_note_page.size = Vector2(w, h)
	_note_page.pivot_offset = Vector2(w * 0.5, h * 0.5)
	var vp := get_viewport().get_visible_rect().size
	_note_page.position = Vector2((vp.x - w) * 0.5, (vp.y - h) * 0.5)


func _close_note() -> void:
	_note_root.visible = false
	_modal = ""
	GameState.block_ui(false)
	_set_modal_hud_visible(true)


# ------------------------------------------------------------------- code
func _open_code_lock() -> void:
	if not _modal.is_empty():
		return
	_modal = "code"
	_code = ""
	_code_error.text = ""
	_refresh_code()
	_code_root.visible = true
	GameState.block_ui(true)
	_set_modal_hud_visible(false)


func close_code_lock() -> void:
	_code_root.visible = false
	_modal = ""
	GameState.clear_code_owner()
	GameState.block_ui(false)
	_set_modal_hud_visible(true)


func show_code_error(message: String) -> void:
	_code_error.text = message
	_code = ""
	_refresh_code()
	var t := create_tween()
	t.tween_property(_code_holder, "rotation", deg_to_rad(0.6), 0.05)
	t.tween_property(_code_holder, "rotation", deg_to_rad(-0.6), 0.07)
	t.tween_property(_code_holder, "rotation", 0.0, 0.06)


func _refresh_code() -> void:
	for i in 3:
		if i < _code.length():
			_code_digits[i].text = _code[i]
		else:
			_code_digits[i].text = "·"


func preview_code(code: String) -> void:
	_code = code
	_refresh_code()


# ----------------------------------------------------------------- rickroll
func show_rickroll_confirm(callback: Callable) -> void:
	if not _modal.is_empty():
		return
	_confirm_callback = callback
	_modal = "confirm"
	_confirm_root.visible = true
	GameState.block_ui(true)
	_set_modal_hud_visible(false)


func _resolve_confirm(do_it: bool) -> void:
	_confirm_root.visible = false
	_modal = ""
	GameState.block_ui(false)
	_set_modal_hud_visible(true)
	var cb := _confirm_callback
	_confirm_callback = Callable()
	if do_it and cb.is_valid():
		cb.call()


func show_rickroll() -> void:
	if not _modal.is_empty():
		return
	_modal = "rickroll"
	_rick_i = 0
	_rick_t = 0.0
	if not _rick_frames.is_empty():
		_rick_image.texture = _rick_frames[0]
	_rick_root.visible = true
	GameState.block_ui(true)
	_set_modal_hud_visible(false)
	if _rick_audio.stream != null:
		_rick_audio.play()


func _close_rickroll() -> void:
	_rick_audio.stop()
	_rick_root.visible = false
	_modal = ""
	GameState.block_ui(false)
	_set_modal_hud_visible(true)


# ------------------------------------------------------------------- other
func _set_modal_hud_visible(value: bool) -> void:
	_crosshair.visible = value
	_prompt.visible = value and not _prompt.text.is_empty()
	_objective.visible = value and not _objective.text.is_empty()
	_items.visible = value and _items_left > 0.0
	_notify_label.visible = value
	if is_instance_valid(_sanity_root):
		_sanity_root.visible = value


func show_ending() -> void:
	_modal = "ending"
	GameState.set_flag("ended", true)
	_ending.visible = true
	_ending_title.text = "ты выбрался"
	_ending_sub.text = "но дом всё ещё помнит тебя"
	GameState.block_ui(true)
	_set_modal_hud_visible(false)


func skip_intro() -> void:
	_intro_active = false
	if is_instance_valid(_fade):
		_fade.visible = false
		_fade.modulate.a = 0.0
	_set_modal_hud_visible(true)
	GameState.block_ui(false)


func set_prompt_text(text: String) -> void:
	_set_prompt(text)


func notify_text(text: String) -> void:
	_show_notification(text)


# ------------------------------------------------------------------- input
func _unhandled_input(event: InputEvent) -> void:
	if _intro_active:
		if event is InputEventMouseButton and event.pressed \
				and event.button_index == MOUSE_BUTTON_LEFT:
			_intro_active = false
			GameState.block_ui(false)
			_set_modal_hud_visible(true)
			var t := create_tween()
			t.tween_property(_fade, "modulate:a", 0.0, 1.0)
			t.tween_callback(func(): _fade.visible = false)
			get_viewport().set_input_as_handled()
		return
	if _modal == "note":
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			_close_note()
			get_viewport().set_input_as_handled()
	elif _modal == "code":
		if event is InputEventKey and event.pressed and not event.echo:
			var key: int = event.keycode
			if key >= KEY_0 and key <= KEY_9:
				if _code.length() < 3:
					_code += str(key - KEY_0)
					_refresh_code()
			elif key == KEY_BACKSPACE:
				if _code.length() > 0:
					_code = _code.substr(0, _code.length() - 1)
					_refresh_code()
			elif key == KEY_ENTER or key == KEY_KP_ENTER:
				if _code.length() == 3:
					GameState.code_submitted.emit(_code)
			elif key == KEY_ESCAPE:
				close_code_lock()
			get_viewport().set_input_as_handled()
	elif _modal == "rickroll":
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			_close_rickroll()
			get_viewport().set_input_as_handled()
	elif _modal == "confirm":
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
			_resolve_confirm(true)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_cancel"):
			_resolve_confirm(false)
			get_viewport().set_input_as_handled()
	elif _modal == "ending":
		if event is InputEventKey and event.pressed and event.keycode == KEY_R:
			GameState.reset()
			get_tree().reload_current_scene()
			get_viewport().set_input_as_handled()
	elif _modal == "gameover":
		if event is InputEventKey and event.pressed and event.keycode == KEY_R:
			GameState.reset()
			get_tree().reload_current_scene()
			get_viewport().set_input_as_handled()
