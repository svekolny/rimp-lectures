extends Node

## Глобальное состояние игры: инвентарь, флаги, интерфейс, звук.

signal inventory_changed
signal notification_requested(message: String)
signal prompt_changed(text: String)
signal subtitle_requested(text: String)
signal code_lock_requested
signal code_submitted(code: String)
signal ending_requested
signal scare
signal objective_changed(text: String)

# Текущая подсказка «куда идти»
var objective: String = ""

# Предметы: id -> отображаемое название
var keys: Dictionary = {}

# Флаги прогресса: note_read, dresser_open, tape_inserted, tape_played
var flags: Dictionary = {}

# Блокировка управления, пока открыт интерфейс (записка, кодовый замок)
var ui_blocked: bool = false

# Кто сейчас ждёт ввод кода (дверь, комод) — чтобы сигнал не перехватили все
var code_owner: Node = null

# Механика закрытых глаз
var eyes_closed: bool = false
signal eyes_changed(closed: bool)

var _ambient: AudioStreamPlayer
var _sfx: AudioStreamPlayer
var _scare_player: AudioStreamPlayer
var _spawn_player: AudioStreamPlayer


func _ready() -> void:
	_ambient = AudioStreamPlayer.new()
	_ambient.name = "Ambient"
	_ambient.volume_db = -15.0
	add_child(_ambient)

	_sfx = AudioStreamPlayer.new()
	_sfx.name = "Sfx"
	_sfx.volume_db = -3.0
	add_child(_sfx)

	_scare_player = AudioStreamPlayer.new()
	_scare_player.name = "Scare"
	_scare_player.volume_db = 6.0
	add_child(_scare_player)

	_spawn_player = AudioStreamPlayer.new()
	_spawn_player.name = "SpawnSting"
	_spawn_player.volume_db = -2.0
	add_child(_spawn_player)

	var amb := load("res://audio/ambient_drone.wav") as AudioStreamWAV
	if amb != null:
		amb.loop_mode = AudioStreamWAV.LOOP_FORWARD
		amb.loop_begin = 0
		amb.loop_end = int(amb.get_length() * amb.mix_rate)
		_ambient.stream = amb
		_ambient.play()


# ---------------------------------------------------------------- инвентарь
func add_key(id: String, display_name: String) -> bool:
	if keys.has(id):
		notify("Этот предмет уже есть в инвентаре")
		return false

	keys[id] = display_name
	inventory_changed.emit()
	notify("Подобран предмет: " + display_name)
	return true


func has_key(id: String) -> bool:
	return keys.has(id)


func use_key(id: String) -> bool:
	if not has_key(id):
		return false

	keys.erase(id)
	inventory_changed.emit()
	return true


func remove_item(id: String) -> bool:
	return use_key(id)


# ------------------------------------------------------------------- флаги
func set_flag(flag: String, value: bool = true) -> void:
	flags[flag] = value


func get_flag(flag: String) -> bool:
	return bool(flags.get(flag, false))


# ---------------------------------------------------------------- интерфейс
func notify(message: String) -> void:
	notification_requested.emit(message)


func set_prompt(text: String) -> void:
	prompt_changed.emit(text)


func show_subtitle(text: String) -> void:
	subtitle_requested.emit(text)


func block_ui(value: bool) -> void:
	ui_blocked = value
	if value:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func request_code_lock(owner: Node) -> void:
	code_owner = owner
	code_lock_requested.emit()


func clear_code_owner() -> void:
	code_owner = null


func set_eyes(closed: bool) -> void:
	if eyes_closed == closed:
		return
	eyes_closed = closed
	eyes_changed.emit(closed)


func set_objective(text: String) -> void:
	if objective == text:
		return
	objective = text
	objective_changed.emit(text)


# --------------------------------------------------------------------- звук
func play_sfx(sound_name: String) -> void:
	var stream := load("res://audio/%s.wav" % sound_name) as AudioStream
	if stream == null:
		return
	_sfx.stream = stream
	_sfx.play()


func play_scare() -> void:
	var stream := load("res://audio/scare_sting.wav") as AudioStream
	if stream == null:
		return
	_scare_player.stream = stream
	_scare_player.play()


func play_spawn() -> void:
	var stream := load("res://audio/monster_spawn.wav") as AudioStream
	if stream == null:
		return
	_spawn_player.stream = stream
	_spawn_player.play()


func reset() -> void:
	keys.clear()
	flags.clear()
	ui_blocked = false
	code_owner = null
	eyes_closed = false
	objective = ""
	_scare_player.stop()
	_spawn_player.stop()
	_sfx.stop()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
