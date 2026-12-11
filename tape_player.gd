extends StaticBody3D

## Магнитофон. Условие воспроизведения — кассета из комода.
## Первое нажатие вставляет кассету и запускает запись,
## повторное — ставит на паузу. В конце записи играет тишина.

@export var voice_path: String = "res://audio/tape_voice.wav"

var inserted: bool = false
var playing: bool = false
var _next_line: int = 0
var _scare_played: bool = false

# Время (сек) и текст реплик — подогнаны под сгенерированную дорожку
var lines: Array = [
	{"t": 0.3, "text": "Если ты это слышишь… значит, ты снова всё забыл."},
	{"t": 7.0, "text": "Я не знаю, сколько раз мы это проходили."},
	{"t": 12.6, "text": "Дом не выпустит тебя просто так. Входная дверь заперта снаружи."},
	{"t": 21.6, "text": "Ключ от неё — в тайной комнате. Она за подвалом, за дальней стеной."},
	{"t": 31.4, "text": "Ключ от подвала лежит в комоде. Код — триста четырнадцать."},
	{"t": 40.1, "text": "И пожалуйста… не включай свет на лестнице."},
	{"t": 46.0, "text": "Он видит, когда светло."},
]

@onready var voice: AudioStreamPlayer3D = $Voice
@onready var hiss: AudioStreamPlayer3D = $Hiss


func _ready() -> void:
	voice.stream = load(voice_path)
	var hiss_stream := load("res://audio/tape_hiss.wav") as AudioStreamWAV
	if hiss_stream != null:
		hiss_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		hiss_stream.loop_begin = 0
		hiss_stream.loop_end = int(hiss_stream.get_length() * hiss_stream.mix_rate)
		hiss.stream = hiss_stream
	hiss.volume_db = -16.0


func _process(_delta: float) -> void:
	if not playing:
		return

	var pos := voice.get_playback_position()
	while _next_line < lines.size() and pos >= float(lines[_next_line]["t"]):
		GameState.show_subtitle(str(lines[_next_line]["text"]))
		if _next_line == 5 and not _scare_played:
			_scare_played = true
			GameState.scare.emit()
		_next_line += 1

	if not voice.playing:
		_stop_playback()
		GameState.set_flag("tape_played", true)
		GameState.notify("Запись закончилась. Плёнка шуршит и молчит")


func get_prompt() -> String:
	if playing:
		return "[E] Остановить запись"
	if inserted:
		return "[E] Включить запись"
	if GameState.has_key("cassette"):
		return "[E] Вставить кассету"
	return "[E] Магнитофон (нет кассеты)"


func interact() -> void:
	if playing:
		_stop_playback()
		GameState.notify("Пауза")
		return

	if not inserted:
		if not GameState.has_key("cassette"):
			GameState.notify("В магнитофоне нет кассеты. Она была в комоде")
			return

		GameState.remove_item("cassette")
		inserted = true
		GameState.set_flag("tape_inserted", true)
		GameState.play_sfx("tape_click")
		GameState.notify("Кассета вставлена")

	_start_playback()


func _start_playback() -> void:
	playing = true
	_next_line = 0
	_scare_played = false
	voice.play()
	hiss.play()
	GameState.notify("Магнитофон зашуршал")


func _stop_playback() -> void:
	playing = false
	voice.stop()
	hiss.stop()
