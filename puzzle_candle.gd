extends StaticBody3D

## Свеча-головоломка: зажигается по взаимодействию и сообщает менеджеру
## свой порядковый номер. Высота свечи — визуальная подсказка.

@export var order_index: int = 0
@export var candle_height: float = 0.8

var lit: bool = false

@onready var wax: CSGCylinder3D = $Wax
@onready var flame: MeshInstance3D = $Flame
@onready var glow: Sprite3D = $Glow
@onready var light: OmniLight3D = $Light
@onready var col: CollisionShape3D = $CollisionShape3D

var _flicker_time: float = 0.0


func _ready() -> void:
	add_to_group("foyer_candles")
	wax.height = candle_height
	wax.position.y = 0.4 + candle_height * 0.5
	flame.position.y = 0.4 + candle_height + 0.05
	glow.position.y = flame.position.y
	light.position.y = flame.position.y
	flame.visible = false
	glow.modulate.a = 0.0
	light.light_energy = 0.0

	var shape := col.shape as BoxShape3D
	if shape != null:
		shape = shape.duplicate()
		shape.size = Vector3(0.3, 0.42 + candle_height, 0.3)
		col.shape = shape
	col.position.y = (0.42 + candle_height) * 0.5


func _process(delta: float) -> void:
	if not lit:
		return
	_flicker_time += delta
	var f := 0.86 + 0.14 * sin(_flicker_time * 17.0) * sin(_flicker_time * 5.3)
	light.light_energy = 2.4 * f
	glow.modulate.a = 0.7 + 0.2 * f
	flame.scale = Vector3.ONE * (0.94 + 0.14 * f)


func get_prompt() -> String:
	if lit:
		return ""
	return "[E] Зажечь свечу"


func interact() -> void:
	if lit or GameState.ui_blocked or GameState.eyes_closed:
		return
	light_candle()


func light_candle() -> void:
	if lit:
		return
	lit = true
	flame.visible = true
	glow.modulate.a = 0.9
	light.light_energy = 2.4
	GameState.play_sfx("pickup")

	var manager := get_tree().get_first_node_in_group("candle_manager")
	if manager != null:
		manager.on_candle_lit(order_index, self)


func extinguish() -> void:
	lit = false
	flame.visible = false
	glow.modulate.a = 0.0
	light.light_energy = 0.0
