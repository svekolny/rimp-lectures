extends StaticBody3D

## Винная бутылка с цветной этикеткой. Потянуть — сообщить менеджеру цвет.

@export var color_id: String = "red"
@export var label_color: Color = Color(0.55, 0.10, 0.07)

var _label_material: StandardMaterial3D
var _busy: bool = false


func _ready() -> void:
	_label_material = StandardMaterial3D.new()
	_label_material.albedo_color = label_color
	_label_material.roughness = 0.65
	_label_material.emission_enabled = true
	_label_material.emission = label_color
	_label_material.emission_energy_multiplier = 1.1
	$Label.material_override = _label_material


func get_prompt() -> String:
	return "[E] Потянуть бутылку"


func interact() -> void:
	if _busy:
		return
	_busy = true
	var start := position
	var t := create_tween()
	t.tween_property(self, "position:z", start.z + 0.14, 0.12)
	t.tween_property(self, "position:z", start.z, 0.18)
	t.tween_callback(func(): _busy = false)

	var manager := get_tree().get_first_node_in_group("wine_manager")
	if manager != null:
		manager.pull(color_id)
