extends StaticBody3D

## Записка-пасхалка. Перед открытием спрашивает подтверждение,
## чтобы это не выглядело как обычная записка.

var used: bool = false


func get_prompt() -> String:
	if used:
		return ""
	return "[E] Поднять записку"


func interact() -> void:
	if used:
		return
	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null:
		return
	hud.show_rickroll_confirm(func():
		used = true
		hud.show_rickroll()
		queue_free())
