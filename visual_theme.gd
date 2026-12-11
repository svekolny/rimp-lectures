extends Node

## Подключает выбранное визуальное оформление к сцене.
## Смена стиля — одно поле в инспекторе: "realism" или "psx".

@export var theme_name: String = "realism"

var _theme: Node


func _ready() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var world := scene.get_node_or_null("World")
	if world == null:
		return

	var path := "res://visuals/%s/%s_theme.tscn" % [theme_name, theme_name]
	if not ResourceLoader.exists(path):
		push_warning("Не найдена тема оформления: " + path)
		return

	_theme = load(path).instantiate()
	_theme.apply_world(world)
	scene.add_child.call_deferred(_theme)
