extends StaticBody3D

## Сундук в пыточной. Открывается, когда прочитаны все три записки в камерах.
## Внутри — ключ от входной двери.

var opened: bool = false

@onready var lid: Node3D = $Lid


func _all_notes_read() -> bool:
	return GameState.get_flag("cell_note_1") \
		and GameState.get_flag("cell_note_2") \
		and GameState.get_flag("cell_note_3")


func get_prompt() -> String:
	if opened:
		return "[E] Заглянуть в сундук"
	if _all_notes_read():
		return "[E] Открыть сундук"
	return "[E] Сундук заперт"


func interact() -> void:
	if opened:
		GameState.notify("Пусто. Только ржавчина на дне")
		return

	if not _all_notes_read():
		var left := 3
		for i in 3:
			if GameState.get_flag("cell_note_" + str(i + 1)):
				left -= 1
		GameState.notify("Крышка не поддаётся. Я ещё не всё вспомнил (" + str(left) + ")")
		return

	open()


func open() -> void:
	if opened:
		return
	opened = true
	GameState.set_flag("torture_chest_open", true)
	GameState.play_sfx("door_open")
	GameState.add_key("entrance_key", "Ключ от входной двери")
	GameState.notify("В сундуке — ключ от входной двери")
	GameState.set_objective("Вернуться к входной двери")

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(lid, "rotation:x", deg_to_rad(105.0), 0.55)
