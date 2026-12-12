extends Control

## Полоса рассудка: 24 «мазка» с лёгким дрожанием, без панелей и градиентов.

var value: float = 1.0
var _t: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


func set_value(v: float) -> void:
	value = clampf(v, 0.0, 1.0)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if value < 0.25:
		queue_redraw()


func _draw() -> void:
	var n := 24
	var gap := 2.0
	var seg := (size.x - gap * float(n - 1)) / float(n)
	var low := value < 0.25
	var pulse := 0.75 + 0.25 * sin(_t * 6.0)
	for i in n:
		var t := float(i) / float(n)
		var x := float(i) * (seg + gap)
		var col := Color(0.14, 0.12, 0.09, 0.8)
		if value > t:
			if low:
				col = Color(0.62, 0.18, 0.12, 0.95 * pulse)
			else:
				col = Color(0.66, 0.59, 0.45, 0.95)
		draw_rect(Rect2(x, 0.0, seg, size.y), col, true)
	draw_line(Vector2(0, size.y + 1), Vector2(size.x, size.y + 1),
		Color(0.42, 0.37, 0.29, 0.3), 1.0)
