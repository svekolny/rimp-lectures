extends Node3D

## Головоломка фойе: зажечь свечи от самой низкой к самой высокой.
## Успех открывает сундук с ключом от подвала.

@export var correct_order: Array = [0, 1, 2]

var _step: int = 0


func _ready() -> void:
	add_to_group("candle_manager")


func on_candle_lit(index: int, _candle: Node) -> void:
	if _step >= correct_order.size():
		return

	if index == int(correct_order[_step]):
		_step += 1
		if _step >= correct_order.size():
			GameState.set_flag("foyer_solved", true)
			GameState.notify("Где-то в стене щёлкнул замок")
			var bureau := get_node_or_null("../Bureau")
			if bureau != null:
				bureau.open()
	else:
		_step = 0
		for c in get_tree().get_nodes_in_group("foyer_candles"):
			c.extinguish()
		GameState.notify("Свечи гаснут. Не тот порядок")
