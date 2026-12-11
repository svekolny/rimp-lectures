extends StaticBody3D

## Дверь. Либо открывается ключом, либо (если задан code) кодовым замком.
## Входная дверь завершает игру.

@export var required_key_id: String = "basement_key"
@export var required_key_name: String = "Ключ от подвала"
@export var is_exit: bool = false

# Если не пусто — дверь открывается кодом, а не ключом
@export var code: String = ""

# Дверь, которую открывает головоломка снаружи (например, винная полка)
@export var puzzle_locked: bool = false


func _ready() -> void:
	GameState.code_submitted.connect(_on_code_submitted)


func get_prompt() -> String:
	if puzzle_locked:
		return "[E] Заперто. Что-то держит дверь изнутри"
	if not code.is_empty():
		return "[E] Кодовый замок"
	if GameState.has_key(required_key_id):
		return "[E] Открыть дверь"
	return "[E] Заперто. Нужен: " + required_key_name


func interact() -> void:
	if puzzle_locked:
		GameState.notify("Дверь не поддаётся. Слышен скрип дерева за ней")
		return

	if not code.is_empty():
		if GameState.code_owner == self:
			return
		GameState.request_code_lock(self)
		return

	if GameState.use_key(required_key_id):
		GameState.play_sfx("door_open")
		GameState.notify("Дверь открыта")

		if required_key_id == "basement_key":
			GameState.set_objective("Спуститься в подвал")
		elif is_exit:
			pass

		if is_exit:
			GameState.ending_requested.emit()

		queue_free()
	else:
		GameState.notify("Дверь заперта. Нужен " + required_key_name)
		if required_key_id == "basement_key":
			GameState.set_objective("Найти ключ от подвала. Подсказка — у камина в фойе")
		elif required_key_id == "entrance_key":
			GameState.set_objective("Нужен ключ от входной двери. Он в пыточной")


func _on_code_submitted(entered: String) -> void:
	if GameState.code_owner != self:
		return

	if entered == code:
		GameState.clear_code_owner()
		var hud := get_tree().get_first_node_in_group("hud")
		if hud != null:
			hud.close_code_lock()
		GameState.set_objective("Спуститься по лестнице в фойе")
		open_door()
	else:
		var hud := get_tree().get_first_node_in_group("hud")
		if hud != null:
			hud.show_code_error("Не подходит")


# Открыть принудительно — для головоломок
func open_door() -> void:
	puzzle_locked = false
	GameState.play_sfx("door_open")
	GameState.notify("Дверь открыта")
	if is_exit:
		GameState.ending_requested.emit()
	queue_free()
