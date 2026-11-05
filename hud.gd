extends CanvasLayer

@onready var inventory_label: Label = $inventoryLabel
@onready var notification_label: Label = $notificationLabel
@onready var notification_timer: Timer = $notificationTimer


func _ready() -> void:
	# Подписываемся на события инвентаря
	GameState.inventory_changed.connect(update_inventory)

	# Подписываемся на уведомления
	GameState.notification_requested.connect(
		show_notification
	)

	notification_timer.timeout.connect(
		hide_notification
	)

	# Начальное состояние интерфейса
	notification_label.hide()
	update_inventory()


# Обновление списка ключей
func update_inventory() -> void:
	var key_names := PackedStringArray()

	for key_name in GameState.keys.values():
		key_names.append(str(key_name))

	if key_names.is_empty():
		inventory_label.text = "Инвентарь: пусто"
	else:
		inventory_label.text = (
			"Инвентарь: " + ", ".join(key_names)
		)


# Показать уведомление
func show_notification(message: String) -> void:
	notification_label.text = message
	notification_label.show()

	# Перезапускаем таймер
	notification_timer.start(2.5)


# Скрыть уведомление
func hide_notification() -> void:
	notification_label.hide()
