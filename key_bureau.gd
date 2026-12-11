extends StaticBody3D

## Сундук в фойе. Открывается после решения головоломки со свечами
## и выдаёт ключ от подвала.

var opened: bool = false

@onready var lid: Node3D = $Lid


func get_prompt() -> String:
	if opened:
		return "[E] Заглянуть в сундук"
	if GameState.get_flag("foyer_solved"):
		return "[E] Открыть сундук"
	return "[E] Сундук заперт"


func interact() -> void:
	if opened:
		GameState.notify("Пусто. Только пыль и запах железа")
		return

	if not GameState.get_flag("foyer_solved"):
		GameState.notify("Замок не поддаётся. В комнате должно что-то щёлкнуть")
		return

	open()


func open() -> void:
	if opened:
		return
	opened = true
	GameState.set_flag("bureau_open", true)
	GameState.play_sfx("door_open")
	GameState.add_key("basement_key", "Ключ от подвала")
	GameState.notify("В сундуке — тяжёлый ключ от подвала")
	GameState.set_objective("Открыть дверь в подвал")

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(lid, "rotation:x", deg_to_rad(-105.0), 0.55)
