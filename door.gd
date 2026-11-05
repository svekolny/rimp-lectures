extends StaticBody3D

# Идентификатор ключа, необходимого для открытия
@export var required_key_id: String = "basement_key"

# Название для уведомления
@export var required_key_name: String = "Ключ от подвала"


func interact() -> void:
	# Пробуем использовать подходящий ключ
	if GameState.use_key(required_key_id):
		GameState.notify("Дверь открыта")

		# Удаляем дверь вместе с физической коллизией
		queue_free()
	else:
		GameState.notify(
			"Дверь заперта. Нужен " + required_key_name
		)
