
extends CharacterBody3D

# Параметры перемещения
@export var walk_speed: float = 3.5
@export var run_speed: float = 6.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.002

# Гравитация из настроек проекта
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

# Камера игрока
@onready var camera: Camera3D = $Camera3D

# луч для взаимодействия игрока с окружением
@onready var interaction_ray: RayCast3D = \
	$Camera3D/interactionRay


func _ready() -> void:
	# Захватываем мышь при запуске игры
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	interaction_ray.add_exception(self)


func _unhandled_input(event: InputEvent) -> void:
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
		try_interact()


func _physics_process(delta: float) -> void:
	# Применяем гравитацию, если персонаж не на полу
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Прыжок
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	# Выбираем скорость ходьбы или бега
	var speed: float = walk_speed
	
	if Input.is_key_pressed(KEY_W):
		print(
			"W нажата. move_forward = ",
			Input.is_action_pressed("move_forward"),
			" | Позиция = ",
			global_position
		)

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

func try_interact() -> void:
	# Обновляем информацию о столкновении
	interaction_ray.force_raycast_update()
	
	if not interaction_ray.is_colliding():
		return
		
	# Получаем объект, в который попал луч
	var target: Object = interaction_ray.get_collider()
	
	# Проверяем поддержку взаимодействия
	if target != null and target.has_method("interact"):
		target.call("interact")
