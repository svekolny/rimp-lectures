extends CharacterBody3D

# Параметры перемещения
@export var walk_speed: float = 3.5
@export var run_speed: float = 6.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.002

# Ниже этой высоты персонаж считается выпавшим из уровня
@export var void_y: float = -9.0

# Гравитация из настроек проекта
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

# Последняя безопасная точка (обновляется на полу)
var last_safe_position: Vector3
var _checkpoint_timer: float = 0.0
var _last_prompt: String = ""
var _shake_time: float = 0.0
var _shake_duration: float = 0.0
var _shake_amp: float = 0.0
const CAMERA_Y := 0.65

# Камера игрока
@onready var camera: Camera3D = $Camera3D

# Луч для взаимодействия игрока с окружением
@onready var interaction_ray: RayCast3D = $Camera3D/interactionRay


func _ready() -> void:
	add_to_group("player")
	# Захватываем мышь при запуске игры
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	interaction_ray.add_exception(self)

	# Чтобы персонаж не «отклеивался» от ступенек и пола
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(50.0)
	floor_constant_speed = true
	floor_block_on_wall = true

	last_safe_position = global_position


func _process(delta: float) -> void:
	if _shake_time > 0.0:
		_shake_time -= delta
		var k := _shake_amp * clampf(_shake_time / maxf(_shake_duration, 0.01), 0.0, 1.0)
		camera.position = Vector3(
			randf_range(-k, k), CAMERA_Y + randf_range(-k, k), randf_range(-k, k))
	elif camera.position != Vector3(0, CAMERA_Y, 0):
		camera.position = Vector3(0, CAMERA_Y, 0)


func shake(amp: float, duration: float) -> void:
	_shake_amp = amp
	_shake_duration = duration
	_shake_time = duration


func _unhandled_input(event: InputEvent) -> void:
	if GameState.get_flag("ended"):
		return
	if GameState.ui_blocked:
		return
	if GameState.eyes_closed:
		return

	# Обработка движения мыши
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			# Поворот персонажа по горизонтали
			rotate_y(-event.relative.x * mouse_sensitivity)

			# Поворот камеры по вертикали
			camera.rotate_x(-event.relative.y * mouse_sensitivity)

			# Ограничение вертикального обзора
			camera.rotation.x = clamp(
				camera.rotation.x,
				deg_to_rad(-85.0),
				deg_to_rad(85.0)
			)

	# Освобождение мыши по Escape
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Повторный захват мыши по клику
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if event.is_action_pressed("interact"):
		if event.is_echo():
			return
		try_interact()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if GameState.get_flag("ended"):
		velocity = Vector3.ZERO
		GameState.set_prompt("")
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	# Механика закрытых глаз: экран темнеет, шаг остановлен
	if not GameState.ui_blocked:
		GameState.set_eyes(Input.is_action_pressed("close_eyes"))

	if GameState.eyes_closed:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		GameState.set_prompt("")
		check_void_fall(delta)
		return

	# Пока открыт интерфейс — персонаж стоит на месте
	if GameState.ui_blocked:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		GameState.set_prompt("")
		return

	# Прыжок
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	# Выбираем скорость ходьбы или бега
	var speed: float = walk_speed

	if Input.is_action_pressed("sprint"):
		speed = run_speed

	# Получаем направление ввода
	var input_dir: Vector2 = Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_backward"
	)

	# Переводим локальное направление в мировые координаты
	var direction: Vector3 = (
		transform.basis * Vector3(input_dir.x, 0, input_dir.y)
	).normalized()

	# Горизонтальное движение
	if direction != Vector3.ZERO:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = 0.0
		velocity.z = 0.0

	# Перемещение с обработкой столкновений
	move_and_slide()

	check_void_fall(delta)
	update_interaction_prompt()


# Страховка от выпадения за пределы уровня:
# если персонаж ушёл ниже пола подвала — возвращаем его
# в последнюю безопасную точку и сообщаем об этом.
func check_void_fall(delta: float) -> void:
	if global_position.y < void_y:
		respawn()
		return

	_checkpoint_timer += delta
	if _checkpoint_timer >= 0.6:
		_checkpoint_timer = 0.0
		if is_on_floor() and velocity.length() < 0.6:
			last_safe_position = global_position


func respawn() -> void:
	velocity = Vector3.ZERO
	global_position = last_safe_position + Vector3.UP * 0.1
	GameState.notify("Пол уходит из-под ног... Ты снова в безопасности")


# Подсказка «[E] ...» над прицелом, если смотрим на интерактивный объект
func update_interaction_prompt() -> void:
	interaction_ray.force_raycast_update()
	var text := ""

	if interaction_ray.is_colliding():
		var target: Object = interaction_ray.get_collider()
		if target != null and target.has_method("get_prompt"):
			text = str(target.call("get_prompt"))

	if text != _last_prompt:
		_last_prompt = text
		GameState.set_prompt(text)


func try_interact() -> void:
	if GameState.ui_blocked or GameState.eyes_closed:
		return

	# Обновляем информацию о столкновении
	interaction_ray.force_raycast_update()

	if not interaction_ray.is_colliding():
		return

	# Получаем объект, в который попал луч
	var target: Object = interaction_ray.get_collider()

	# Проверяем поддержку взаимодействия
	if target != null and target.has_method("interact"):
		target.call("interact")
