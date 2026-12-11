extends StaticBody3D

## Комод в спальне. Внутри — обрывок записки про «её» и закрытые глаза.
## Никаких кассет.

var opened: bool = false

@onready var drawer_front: Node3D = $DrawerFront

const SCRAP := """Хозяйка говорила: девочка не выносит света.
Мы зажгли свечи в её комнате — и она замолчала.
С тех пор я боюсь тишины больше, чем крика.
Если ты нашёл это, значит, ты снова здесь."""


func get_prompt() -> String:
	if opened:
		return "[E] Заглянуть в комод"
	return "[E] Открыть комод"


func interact() -> void:
	if opened:
		GameState.notify("Пусто. Пахнет старой тканью")
		return

	opened = true
	GameState.set_flag("dresser_open", true)
	GameState.play_sfx("door_open")

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(drawer_front, "position:z",
		drawer_front.position.z - 0.42, 0.6)

	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null:
		hud.show_note("Обрывок в комоде", SCRAP, "woman")
