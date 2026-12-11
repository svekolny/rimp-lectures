extends Node3D

## Винная головоломка в подвале. Цветные книги на шкафах задают порядок:
## красный → синий → зелёный. Верная последовательность открывает
## секретную дверь в пыточную.

const BOTTLE := preload("res://wine_bottle.tscn")
const NOTE := preload("res://note.tscn")

@export var correct_order: Array = ["blue", "green", "red"]

var _step: int = 0


func _ready() -> void:
	add_to_group("wine_manager")
	_build_rack()
	_add_bottle("red", Color(0.55, 0.08, 0.06), 5.2)
	_add_bottle("blue", Color(0.10, 0.18, 0.45), 5.7)
	_add_bottle("green", Color(0.10, 0.30, 0.12), 6.2)
	_add_note()

	var light := OmniLight3D.new()
	light.position = Vector3(-4.8, -2.15, 5.7)
	light.light_color = Color(1.0, 0.72, 0.42)
	light.light_energy = 1.3
	light.omni_range = 3.8
	light.shadow_enabled = false
	add_child(light)


func _build_rack() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.15, 0.10, 0.07)
	wood.roughness = 0.9

	_add_box(Vector3(0.5, 0.06, 1.7), Vector3(-4.38, -3.9, 5.7), wood)
	_add_box(Vector3(0.08, 0.95, 0.08), Vector3(-4.42, -3.44, 4.9), wood)
	_add_box(Vector3(0.08, 0.95, 0.08), Vector3(-4.42, -3.44, 6.5), wood)
	_add_box(Vector3(0.04, 0.95, 1.7), Vector3(-4.15, -3.44, 5.7), wood)
	_add_box(Vector3(0.5, 0.06, 1.7), Vector3(-4.38, -3.0, 5.7), wood)


func _add_box(size: Vector3, pos: Vector3, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)


func _add_bottle(color_id: String, color: Color, z: float) -> void:
	var b := BOTTLE.instantiate()
	b.position = Vector3(-4.42, -3.88, z)
	b.set("color_id", color_id)
	b.set("label_color", color)
	add_child(b)


func _add_note() -> void:
	var n := NOTE.instantiate()
	n.position = Vector3(-4.2, -2.35, 4.55)
	n.rotation = Vector3(0, 0, 1.5708)
	n.set("note_title", "Записка на винной полке")
	n.set("note_text", "Хозяин считал книги, а не бутылки.\nЦветной корешок — только метка.\nВино получает тот, кто стоит ближе к началу ряда.")
	n.set("hand", "master")
	add_child(n)


func pull(color_id: String) -> void:
	if _step >= correct_order.size():
		return

	if color_id == str(correct_order[_step]):
		_step += 1
		if _step >= correct_order.size():
			_solve()
	else:
		_step = 0
		GameState.notify("Бутылка тяжело встаёт на место. Не тот порядок")


func _solve() -> void:
	GameState.set_flag("wine_solved", true)
	GameState.play_sfx("door_open")
	GameState.notify("Полка в стене отъехала в сторону")
	GameState.set_objective("Войти в открывшуюся дверь в стене")

	var door := get_tree().get_first_node_in_group("secret_door")
	if door != null:
		door.open_door()
