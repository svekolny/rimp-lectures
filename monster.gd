extends Node3D

## Монстр. Появляется вдалеке и идёт к игроку. Если успеть закрыть глаза (Q),
## исчезает на несколько секунд. Если дошёл — короткая мини-игра, а при провале
## скример и возврат на последнюю безопасную точку.

const ZONES := {
	"bedroom": [
		Vector3(-6.8, 4.5, -24.5), Vector3(-11.0, 4.5, -25.5),
		Vector3(-11.5, 4.5, -22.2), Vector3(-6.6, 4.5, -21.6),
	],
	"corridor": [
		Vector3(-6.0, 4.5, -18.0), Vector3(-6.0, 4.5, -11.0),
		Vector3(-6.0, 4.5, -4.0), Vector3(-2.2, 4.5, -6.0),
	],
	"hall": [
		Vector3(2.0, 0.5, -7.5), Vector3(6.5, 0.5, -5.0),
		Vector3(2.0, 0.5, 3.0), Vector3(7.0, 0.5, 6.0),
		Vector3(-1.5, 0.5, -7.0),
	],
	"basement": [
		Vector3(-7.0, -3.5, -5.5), Vector3(-8.0, -3.5, 0.0),
		Vector3(-11.0, -3.5, 3.0), Vector3(-5.5, -3.5, 4.5),
	],
	"torture": [
		Vector3(-12.0, -3.5, 8.6), Vector3(-16.0, -3.5, 9.6),
		Vector3(-8.0, -3.5, 9.5),
	],
}

const APPROACH_SPEED := 1.35
const CATCH_DISTANCE := 2.4
const EYE_MARGIN := 0.45

var player: Node3D
var hud: Node
var state: String = "idle"
var cooldown: float = 40.0
var time: float = 0.0
var body: Node3D
var first_spawn: bool = false
var _left_start_room: bool = false

var _model: Node3D
var _skel: Skeleton3D
var _bones: Dictionary = {}
var _rest_rot: Dictionary = {}
var _glow: OmniLight3D
var _spawn_3d: AudioStreamPlayer3D
var _breath_3d: AudioStreamPlayer3D
var _spawn_t: float = 0.0
var _eye_hold_t: float = 0.0
var _eye_hold_need: float = 0.0


func _ready() -> void:
	add_to_group("monster")
	player = get_parent().get_node_or_null("Player")
	_find_hud()
	_build_body()
	visible = false
	cooldown = 36.0 + randf() * 14.0


func _find_hud() -> void:
	if hud != null:
		return
	hud = get_tree().get_first_node_in_group("hud")
	if hud == null and get_tree().current_scene != null:
		hud = get_tree().current_scene.get_node_or_null("HUD")
	if hud != null and not hud.monster_game_finished.is_connected(_on_game_finished):
		hud.monster_game_finished.connect(_on_game_finished)


func _physics_process(delta: float) -> void:
	if player == null:
		player = get_parent().get_node_or_null("Player")
		if player == null:
			return
	_find_hud()

	if GameState.get_flag("ended"):
		return

	if state == "idle":
		if GameState.ui_blocked or GameState.eyes_closed:
			return
		# В первой комнате (спальне) бабайка не появляется.
		if _in_start_room():
			return
		if not _left_start_room:
			_left_start_room = true
			cooldown = 8.0 + randf() * 5.0
		cooldown -= delta
		if cooldown <= 0.0:
			_spawn()
	elif state == "approach":
		_approach(delta)


func _spawn() -> void:
	var point: Variant = _pick_point()
	if point == null:
		cooldown = 12.0
		return
	global_position = point
	time = 0.0
	_spawn_t = 0.0
	_eye_hold_t = 0.0
	_eye_hold_need = 0.0
	visible = true
	state = "approach"
	_face_player()
	_find_hud()
	GameState.play_spawn()
	GameState.play_sfx("monster_whisper")
	if _spawn_3d != null:
		_spawn_3d.play()
	if _breath_3d != null:
		_breath_3d.play()
	if hud != null and hud.has_method("monster_alert"):
		hud.monster_alert()
	if player != null and player.has_method("shake"):
		player.shake(0.06, 0.55)
	if not first_spawn:
		first_spawn = true
		GameState.notify("Ты слышишь её. Закрой глаза и держи их закрытыми, пока не станет тихо")


func _pick_point() -> Variant:
	var pts: Array = ZONES[_zone()]
	var candidates: Array = []
	for p in pts:
		var d := Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()
		if d >= 4.0 and d <= 14.0:
			candidates.append(p)
	if not candidates.is_empty():
		return candidates[randi() % candidates.size()]
	return pts[randi() % pts.size()]


func _zone() -> String:
	var p := player.global_position
	if p.y > 2.5:
		return "bedroom" if p.z < -19.2 else "corridor"
	if p.y > -2.0:
		return "hall"
	return "basement" if p.z < 6.8 else "torture"


func _in_start_room() -> bool:
	if player == null:
		return false
	var p := player.global_position
	return p.y > 2.5 and p.z < -19.2


func _approach(delta: float) -> void:
	if player == null:
		return
	if GameState.ui_blocked:
		return

	var to := player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var dy := absf(player.global_position.y - global_position.y)

	if GameState.eyes_closed:
		if _eye_hold_need <= 0.0:
			_eye_hold_need = randf_range(3.0, 6.0)
			_eye_hold_t = 0.0
			GameState.notify("Держи глаза закрытыми, пока не станет тихо")
		_eye_hold_t += delta
		if _eye_hold_t >= _eye_hold_need:
			_eye_hold_need = 0.0
			_eye_hold_t = 0.0
			GameState.restore_sanity(GameState.SANITY_REFILL_EYES)
			_vanish("")
			_find_hud()
			if hud != null and hud.has_method("eyes_signal"):
				hud.eyes_signal()
			GameState.notify("Тихо. Она ушла. Открывай глаза")
		return
	_eye_hold_need = 0.0
	_eye_hold_t = 0.0

	if dy > 2.2 or dist > 22.0:
		_vanish("")
		return

	if dist <= CATCH_DISTANCE:
		_start_game()
		return

	time += delta
	var lunge := dist < 5.0
	var speed := 2.2 if lunge else APPROACH_SPEED
	global_position += to.normalized() * minf(speed * delta, dist)
	_face_player()
	_animate(delta, dist, lunge)


func _face_player() -> void:
	if player == null:
		return
	look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z), Vector3.UP)


func _vanish(message: String) -> void:
	visible = false
	state = "idle"
	cooldown = 9.0 + randf() * 6.0
	_eye_hold_t = 0.0
	_eye_hold_need = 0.0
	_stop_audio()
	GameState.play_sfx("monster_whisper")
	if not message.is_empty():
		GameState.notify(message)


func _stop_audio() -> void:
	if _breath_3d != null:
		_breath_3d.stop()


func _start_game() -> void:
	if state == "game":
		return
	state = "game"
	_stop_audio()
	if body != null:
		body.position.y = 0.0
		body.rotation.z = 0.0
	_find_hud()
	if hud != null:
		hud.show_monster_game()


func _on_game_finished(success: bool) -> void:
	if state != "game":
		return
	if success:
		_hide()
		cooldown = 20.0 + randf() * 8.0
		GameState.restore_sanity(GameState.SANITY_REFILL_OSU)
		GameState.notify("Ты выдержал. Оно ушло.")
		GameState.play_sfx("monster_whisper")
	else:
		state = "jumpscare"
		_find_hud()
		if hud != null:
			hud.show_jumpscare(true)
		await get_tree().create_timer(2.8).timeout
		get_tree().quit()


func _hide() -> void:
	visible = false
	state = "idle"
	_eye_hold_t = 0.0
	_eye_hold_need = 0.0
	_stop_audio()
	if body != null:
		body.position.y = 0.0
		body.rotation.z = 0.0


# ------------------------------------------------------------------ анимация
func _animate(delta: float, dist: float, lunge: bool) -> void:
	if body == null:
		return
	_spawn_t += delta
	var spawn_k := clampf(_spawn_t / 0.45, 0.0, 1.0)
	if _model != null:
		_model.scale = Vector3.ONE * 1.2 * lerpf(0.82, 1.0, spawn_k)
	if _glow != null:
		_glow.light_energy = lerpf(2.0, 0.75, spawn_k) + 0.12 * sin(time * 6.0)
	var phase := time * (4.4 if lunge else 3.3)
	body.position.y = -0.02 + sin(phase) * (0.06 if lunge else 0.045)
	body.rotation.z = sin(phase * 0.5) * 0.05
	body.rotation.x = -0.07 - (0.14 if lunge else 0.0) + sin(phase) * 0.02
	if _skel != null:
		var swing := sin(phase) * (0.4 if lunge else 0.24)
		_set_bone("mixamorig_LeftArm", Vector3(1, 0, 0), swing)
		_set_bone("mixamorig_RightArm", Vector3(1, 0, 0), -swing)
		_set_bone("mixamorig_Head", Vector3(0, 1, 0), sin(time * 1.7) * 0.14)
		_set_bone("mixamorig_Spine", Vector3(0, 0, 1), sin(phase * 0.5) * 0.035)


func _set_bone(bone_name: String, axis: Vector3, angle: float) -> void:
	if _skel == null:
		return
	var idx: int = int(_bones.get(bone_name, -1))
	if idx < 0:
		return
	var rest: Quaternion = _rest_rot.get(bone_name, Quaternion.IDENTITY)
	_skel.set_bone_pose_rotation(idx, rest * Quaternion(axis, angle))


func _find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root
	for c in root.get_children():
		var r := _find_skeleton(c)
		if r != null:
			return r
	return null


# ------------------------------------------------------------------ модель
func _build_body() -> void:
	body = Node3D.new()
	body.name = "Body"
	add_child(body)

	var packed: PackedScene = load("res://models/monster.glb")
	if packed != null:
		var m: Node3D = packed.instantiate()
		m.name = "Model"
		m.rotation.y = PI
		m.scale = Vector3.ONE * 1.2
		body.add_child(m)
		_model = m

		_skel = _find_skeleton(m)
		if _skel != null:
			for bone_name in ["mixamorig_LeftArm", "mixamorig_RightArm", "mixamorig_Head", "mixamorig_Spine"]:
				var idx := _skel.find_bone(bone_name)
				if idx >= 0:
					_bones[bone_name] = idx
					_rest_rot[bone_name] = _skel.get_bone_rest(idx).basis.get_rotation_quaternion()

		var base_tex: Texture2D = load("res://models/monster_base.png")
		var norm_tex: Texture2D = load("res://models/monster_normal.png")
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = base_tex
		mat.roughness = 0.62
		mat.metallic = 0.0
		if norm_tex != null:
			mat.normal_enabled = true
			mat.normal_texture = norm_tex
			mat.normal_scale = 1.15
		for n in m.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

		# Красный отсвет — чтобы фигуру было видно в темноте
		var glow := OmniLight3D.new()
		glow.position = Vector3(0, 1.9, -0.12)
		glow.light_color = Color(1.0, 0.16, 0.08)
		glow.light_energy = 0.75
		glow.omni_range = 3.5
		glow.shadow_enabled = false
		body.add_child(glow)
		_glow = glow

		# Звук: появление и дыхание — прямо от монстра (3D)
		_spawn_3d = AudioStreamPlayer3D.new()
		_spawn_3d.stream = load("res://audio/monster_spawn.wav")
		_spawn_3d.volume_db = -4.0
		_spawn_3d.unit_size = 4.0
		_spawn_3d.max_distance = 30.0
		body.add_child(_spawn_3d)

		_breath_3d = AudioStreamPlayer3D.new()
		var breath_stream := load("res://audio/monster_breath.wav") as AudioStreamWAV
		if breath_stream != null:
			breath_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			breath_stream.loop_begin = 0
			breath_stream.loop_end = int(breath_stream.get_length() * breath_stream.mix_rate)
		_breath_3d.stream = breath_stream
		_breath_3d.volume_db = -7.0
		_breath_3d.unit_size = 3.0
		_breath_3d.max_distance = 24.0
		body.add_child(_breath_3d)
		return

	_build_fallback()


func _build_fallback() -> void:
	body = Node3D.new()
	body.name = "Body"
	add_child(body)

	var robe := _mat(Color(0.015, 0.015, 0.02), 0.0, 1.0)
	var head := _mat(Color(0.70, 0.66, 0.54), 0.06, 0.85)
	var eye := _mat(Color(0.0, 0.0, 0.0), 4.0, 0.4, Color(1.0, 0.10, 0.04))

	var robe_mesh := CylinderMesh.new()
	robe_mesh.top_radius = 0.22
	robe_mesh.bottom_radius = 0.52
	robe_mesh.height = 1.6
	robe_mesh.radial_segments = 12
	robe_mesh.rings = 1
	_mesh(robe_mesh, Vector3(0, 0.8, 0), robe)

	var shoulders := BoxMesh.new()
	shoulders.size = Vector3(0.72, 0.22, 0.36)
	_mesh(shoulders, Vector3(0, 1.62, 0), robe)

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.2
	head_mesh.height = 0.4
	head_mesh.radial_segments = 12
	head_mesh.rings = 6
	_mesh(head_mesh, Vector3(0, 1.98, 0), head)

	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.036
	eye_mesh.height = 0.072
	eye_mesh.radial_segments = 8
	eye_mesh.rings = 4
	_mesh(eye_mesh, Vector3(-0.075, 2.02, -0.17), eye)
	_mesh(eye_mesh, Vector3(0.075, 2.02, -0.17), eye)

	var arm_mesh := BoxMesh.new()
	arm_mesh.size = Vector3(0.09, 0.95, 0.09)
	for side in [-1.0, 1.0]:
		var mi := _mesh(arm_mesh, Vector3(0.4 * side, 1.25, 0), robe)
		mi.rotation.z = 0.18 * side
	var hand_mesh := SphereMesh.new()
	hand_mesh.radius = 0.06
	hand_mesh.height = 0.12
	hand_mesh.radial_segments = 8
	hand_mesh.rings = 4
	_mesh(hand_mesh, Vector3(-0.48, 0.78, 0), head)
	_mesh(hand_mesh, Vector3(0.48, 0.78, 0), head)


func _mesh(mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi.set_surface_override_material(0, mat)
	body.add_child(mi)
	return mi


func _mat(color: Color, emission: float, roughness: float, emission_color: Color = Color(1, 1, 1)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = emission_color
		m.emission_energy_multiplier = emission
	return m
