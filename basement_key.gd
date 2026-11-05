extends StaticBody3D

# Уникальный идентификатор ключа
@export var key_id: String = "basement_key"

# Название, отображаемое в инвентаре
@export var key_name: String = "Ключ от подвала"


# Вызывается при взаимодействии игрока с ключом
func interact() -> void:
	if GameState.add_key(key_id, key_name):
		# Предмет успешно добавлен — удаляем его с уровня
		queue_free()
