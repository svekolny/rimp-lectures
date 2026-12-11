extends StaticBody3D

## Записка: первое прочтение показывает полный текст и ставит флаг,
## повторное — короткую памятку. Сама записка остаётся на месте.

@export var note_title: String = "Записка на тумбочке"

# Флаг, который ставится при первом прочтении
@export var flag_id: String = "note_read"

# Чей почерк: protagonist / woman / master / scratched / plaque
@export var hand: String = "protagonist"

@export_multiline var note_text: String = """Третья ночь. Или тридцать лет — часы всё равно стоят на 3:14.
С той ночи, когда в доме погас свет, я не помню своего имени.
Помню её голос: «Не смотри на меня». И запах воска.
Дверь заперта изнутри. Я сам её запер — не помню зачем.
В комоде лежит обрывок. Он не мой."""


func get_prompt() -> String:
	if GameState.get_flag(flag_id):
		return "[E] Перечитать записку"
	return "[E] Прочитать записку"


func interact() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null:
		return

	var first_time := not GameState.get_flag(flag_id)
	hud.show_note(note_title, note_text, hand)
	GameState.set_flag(flag_id, true)

	if first_time:
		GameState.play_sfx("pickup")

	if flag_id.begins_with("cell_note"):
		var read := 0
		for i in 3:
			if GameState.get_flag("cell_note_" + str(i + 1)):
				read += 1
		if read < 3:
			GameState.set_objective("Записки в камерах: " + str(read) + "/3")
		else:
			GameState.set_objective("Открыть сундук в центре пыточной")
