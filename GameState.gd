extends Node

# Сигнал изменения содержимого инвентаря
signal inventory_changed

# Сигнал для вывода уведомления игроку
signal notification_requested(message: String)

# Ключ: ID предмета
# Значение: отображаемое название
var keys: Dictionary = {}


# Добавить ключ в инвентарь
func add_key(id: String, display_name: String) -> bool:
	if keys.has(id):
		notify("Этот ключ уже есть в инвентаре")
		return false

	keys[id] = display_name

	inventory_changed.emit()
	notify("Подобран предмет: " + display_name)

	return true


# Проверить наличие ключа
func has_key(id: String) -> bool:
	return keys.has(id)


# Использовать ключ (удалить из инвентаря)
func use_key(id: String) -> bool:
	if not has_key(id):
		return false

	keys.erase(id)
	inventory_changed.emit()

	return true


# Отправить уведомление пользовательскому интерфейсу
func notify(message: String) -> void:
	notification_requested.emit(message)
