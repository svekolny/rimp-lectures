extends Node3D

## Книжный шкаф, собираемый кодом: рама, полки, серые корешки
## и ровно одна цветная книга — подсказка к винной головоломке.

@export var shelf_width: float = 2.2
@export var shelf_height: float = 1.9
@export var shelf_depth: float = 0.34
@export var accent: Color = Color(0.55, 0.10, 0.07)
@export var seed_value: int = 1
@export var with_collision: bool = true

# Ряд (0 — нижний) и порядковый номер цветной книги в ряду.
# Число серых корешков до неё — это и есть подсказка к порядку вина.
@export var accent_row: int = 1
@export var accent_slot: int = 3

var _wood: StandardMaterial3D
var _grey: StandardMaterial3D
var _accent: StandardMaterial3D


func _ready() -> void:
	_wood = _make_mat(Color(0.16, 0.11, 0.075), 0.9)
	_grey = _make_mat(Color(0.33, 0.32, 0.29), 0.95)
	_accent = _make_mat(accent, 0.65)
	_accent.emission_enabled = true
	_accent.emission = accent
	_accent.emission_energy_multiplier = 1.1

	_build_frame()
	_build_books()
	if with_collision:
		_add_collision()


func _make_mat(color: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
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


func _build_frame() -> void:
	var w := shelf_width
	var h := shelf_height
	var d := shelf_depth
	# задняя стенка
	_box(Vector3(0.03, h, w), Vector3(-d * 0.5 + 0.015, h * 0.5, 0), _wood)
	# боковины
	_box(Vector3(d, h, 0.05), Vector3(0, h * 0.5, -w * 0.5), _wood)
	_box(Vector3(d, h, 0.05), Vector3(0, h * 0.5, w * 0.5), _wood)
	# полки
	for i in 4:
		var y := 0.03 + i * (h - 0.06) / 3.0
		_box(Vector3(d, 0.035, w), Vector3(0, y, 0), _wood)
	# верх
	_box(Vector3(d + 0.04, 0.05, w + 0.04), Vector3(0, h + 0.02, 0), _wood)


func _build_books() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + 13
	var w := shelf_width
	var h := shelf_height
	var compartment := clampi(accent_row, 0, 2)
	var accent_index := maxi(accent_slot, 0)

	for c in 3:
		var y0 := 0.05 + c * (h - 0.06) / 3.0
		var shelf_h := (h - 0.06) / 3.0 - 0.08
		# книги ставим от левого края (со стороны смотрящего): индекс 0 — слева
		var z := w * 0.5 - 0.12
		var index := 0
		while z > -w * 0.5 + 0.12:
			var bw := rng.randf_range(0.035, 0.085)
			var bh := rng.randf_range(shelf_h * 0.72, shelf_h * 0.98)
			z -= bw + 0.006
			var mat := _grey
			if c == compartment and index == accent_index:
				mat = _accent
			# лёгкий разброс оттенка серых корешков
			if mat == _grey:
				var shade := rng.randf_range(-0.035, 0.035)
				var gm := _make_mat(Color(0.33 + shade, 0.32 + shade, 0.29 + shade), 0.95)
				mat = gm
			_box(Vector3(0.21, bh, bw), Vector3(0.01, y0 + bh * 0.5, z + bw * 0.5), mat)
			index += 1


func _add_collision() -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(shelf_depth, shelf_height, shelf_width)
	shape.shape = box
	shape.position = Vector3(0, shelf_height * 0.5, 0)
	body.add_child(shape)
	add_child(body)
