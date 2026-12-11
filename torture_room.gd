extends Node3D

## Пыточная: три камеры с решётками, записки на прутьях и сундук
## с ключом от входной двери.

const NOTE := preload("res://note.tscn")
const CHEST := preload("res://torture_chest.tscn")

const FRONT := 11.15
const BACK := 13.55
const Y0 := -3.92
const CELL_H := 2.7
const CELL_W := 4.0
const CELLS := [-16.5, -12.0, -7.5]

var _metal: StandardMaterial3D
var _stone: StandardMaterial3D


func _ready() -> void:
	_metal = _mat(Color(0.16, 0.15, 0.14), 0.55, 0.35)
	_stone = _mat(Color(0.19, 0.18, 0.16), 0.95, 0.0)
	_build_cells()
	_add_notes()

	var chest := CHEST.instantiate()
	chest.position = Vector3(-11.8, Y0, 9.2)
	add_child(chest)

	var light := OmniLight3D.new()
	light.position = Vector3(-11.8, -0.75, 10.4)
	light.light_color = Color(1.0, 0.68, 0.42)
	light.light_energy = 1.8
	light.omni_range = 9.0
	light.light_specular = 0.0
	add_child(light)

	var notes_light := OmniLight3D.new()
	notes_light.position = Vector3(-11.8, -2.35, 10.6)
	notes_light.light_color = Color(1.0, 0.78, 0.52)
	notes_light.light_energy = 1.0
	notes_light.omni_range = 6.0
	notes_light.light_specular = 0.0
	add_child(notes_light)


func _mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _build_cells() -> void:
	for i in 3:
		var cx: float = CELLS[i]
		# боковые стены
		_box(Vector3(0.14, CELL_H, BACK - FRONT),
			Vector3(cx - CELL_W * 0.5, Y0 + CELL_H * 0.5, (FRONT + BACK) * 0.5), _stone)
		_box(Vector3(0.14, CELL_H, BACK - FRONT),
			Vector3(cx + CELL_W * 0.5, Y0 + CELL_H * 0.5, (FRONT + BACK) * 0.5), _stone)
		# верхняя и нижняя перекладины
		_box(Vector3(CELL_W, 0.09, 0.09), Vector3(cx, Y0 + 0.045, FRONT), _metal)
		_box(Vector3(CELL_W, 0.09, 0.09), Vector3(cx, Y0 + CELL_H - 0.045, FRONT), _metal)
		# прутья
		var x := cx - CELL_W * 0.5 + 0.12
		while x <= cx + CELL_W * 0.5 - 0.12:
			_box(Vector3(0.045, CELL_H, 0.045), Vector3(x, Y0 + CELL_H * 0.5, FRONT), _metal)
			x += 0.3
		# невидимая преграда, чтобы игрок не прошёл сквозь решётку
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(CELL_W, CELL_H, 0.12)
		col.shape = shape
		col.position = Vector3(cx, Y0 + CELL_H * 0.5, FRONT)
		body.add_child(col)
		add_child(body)


func _add_notes() -> void:
	var data := [
		{
			"x": CELLS[0],
			"title": "Камера 1. Стена",
			"flag": "cell_note_1",
			"text": "Меня привели сюда в ту ночь.\nЯ слышал, как она считает ступени.\nОдиннадцать. Двенадцать. Тринадцать.\nНа четырнадцатой она остановилась.",
		},
		{
			"x": CELLS[1],
			"title": "Камера 2. Пол",
			"flag": "cell_note_2",
			"text": "Девочка жила в подвале.\nХозяйка приносила ей книги — серые, без картинок.\nОдна цветная на каждой полке: чтобы она училась различать мир.",
		},
		{
			"x": CELLS[2],
			"title": "Камера 3. Нары",
			"flag": "cell_note_3",
			"text": "Я оставил ключ в сундуке.\nТому, кто вспомнит больше, чем я.\nДом всё равно вернёт меня к началу — он делал так тридцать лет.",
		},
	]

	for d in data:
		var n := NOTE.instantiate()
		n.position = Vector3(float(d["x"]), Y0 + CELL_H * 0.55, FRONT - 0.08)
		n.rotation = Vector3(-1.5708, 0, 0)
		n.set("note_title", str(d["title"]))
		n.set("note_text", str(d["text"]))
		n.set("flag_id", str(d["flag"]))
		n.set("hand", "scratched")
		add_child(n)
