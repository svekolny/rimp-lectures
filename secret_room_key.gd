extends StaticBody3D

# Уникальный идентификатор ключа
@export var key_id: String = "secret_room_key"

# Название, отображаемое в инвентаре
@export var key_name: String = "Ключ от потайной комнаты"


func get_prompt() -> String:
	return "[E] Подобрать ключ"


# Вызывается при взаимодействии игрока с ключом
func interact() -> void:
	if GameState.add_key(key_id, key_name):
		GameState.play_sfx("pickup")
		# Предмет успешно добавлен — удаляем его с уровня
		queue_free()
