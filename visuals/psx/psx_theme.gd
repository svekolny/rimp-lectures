extends Node3D

## PSX / ретро-хоррор: текстурки 64px, nearest-фильтр, тяжёлый туман,
## цветной свет и полноэкранный пост-эффект с дизерингом и 5-битным цветом.

const TEX := "res://visuals/psx/textures/"

var _mats: Dictionary = {}
var _bulb_material: StandardMaterial3D
var _bulb_mesh: SphereMesh
var _base_energy: Dictionary = {}
var _flicker_light: OmniLight3D
var _flicker_base: float = 0.0
var _flicker_time: float = 0.0


func _process(delta: float) -> void:
	if _flicker_light == null:
		return
	_flicker_time += delta
	var f := 0.82 + 0.18 * sin(_flicker_time * 11.0) * sin(_flicker_time * 3.3)
	_flicker_light.light_energy = _flicker_base * f


func apply_world(world: Node3D) -> void:
	_make_materials()
	_make_environment()
	_make_lights()
	_apply_to_tree(world)
	_tune_existing_lights(world)
	_make_postprocess()
	if not GameState.scare.is_connected(_on_scare):
		GameState.scare.connect(_on_scare)


func _make_materials() -> void:
	_mats["floor"] = _mat("wood_floor", 0.28, 0.95)
	_mats["stairs"] = _mat("wood_dark", 0.9, 1.0)
	_mats["dark_wood"] = _mat("wood_dark", 0.8, 0.95)
	_mats["door"] = _mat("wood_dark", 0.9, 0.9, Color(0.85, 0.75, 0.65))
	_mats["wallpaper"] = _mat("wallpaper", 0.25, 1.0)
	_mats["plaster"] = _mat("plaster", 0.22, 1.0)
	_mats["concrete"] = _mat("concrete", 0.2, 1.0)
	_mats["fabric"] = _mat("fabric_bed", 0.8, 1.0)
	_mats["linen"] = _mat("fabric_bed", 1.2, 1.0, Color(0.95, 0.92, 0.86))
	_mats["blanket"] = _mat("fabric_bed", 1.2, 1.0, Color(0.6, 0.25, 0.2))
	_mats["rug"] = _mat("fabric_rug", 1.0, 1.0, Color.WHITE, false)
	_mats["iron"] = _mat("iron", 1.0, 0.8, Color(0.8, 0.8, 0.8))
	_mats["brass"] = _mat("brass", 1.2, 0.7, Color(1.0, 0.9, 0.7))
	_mats["paper"] = _mat("plaster", 1.6, 1.0, Color(1.0, 0.97, 0.88))

	_bulb_material = StandardMaterial3D.new()
	_bulb_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bulb_material.albedo_color = Color(1.0, 0.95, 0.75)

	_bulb_mesh = SphereMesh.new()
	_bulb_mesh.radius = 0.05
	_bulb_mesh.height = 0.1
	_bulb_mesh.radial_segments = 6
	_bulb_mesh.rings = 3


func _mat(tex_name: String, uv_scale: float, roughness: float,
		tint: Color = Color.WHITE, metallic: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX + tex_name + ".png")
	m.albedo_color = tint
	m.roughness = roughness
	m.metallic = 0.0 if not metallic else 0.6
	m.metallic_specular = 0.2
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.texture_repeat = true
	return m


func _make_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.004, 0.006, 0.008)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.20, 0.24, 0.30)
	env.ambient_light_energy = 0.025
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED

	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.6
	env.tonemap_white = 4.0

	env.glow_enabled = false
	env.ssao_enabled = false
	env.ssil_enabled = false

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.02, 0.03, 0.025)
	env.fog_light_energy = 0.8
	env.fog_density = 0.045
	env.fog_sky_affect = 0.0

	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.05

	var we := WorldEnvironment.new()
	we.name = "PsxEnvironment"
	we.environment = env
	add_child(we)


func _make_lights() -> void:
	var root := Node3D.new()
	root.name = "PsxLights"
	add_child(root)

	var lights := [
		[Vector3(3.0, 5.6, 0.0), Color(1.0, 0.72, 0.45), 3.2, 22.0, true],
		[Vector3(-12.0, 3.3, 3.0), Color(1.0, 0.68, 0.4), 2.4, 13.0, true],
		[Vector3(-12.0, 3.3, 11.5), Color(1.0, 0.68, 0.4), 1.6, 10.0, true],
		[Vector3(-7.0, 6.4, 0.0), Color(1.0, 0.8, 0.55), 1.6, 9.0, false],
		[Vector3(-3.6, 2.5, -6.8), Color(1.0, 0.75, 0.45), 1.2, 5.0, true],
		[Vector3(-7.0, 6.4, -8.0), Color(0.8, 0.85, 1.0), 1.4, 9.0, false],
		[Vector3(-7.0, 6.4, 6.0), Color(0.8, 0.85, 1.0), 1.2, 9.0, false],
		[Vector3(-7.2, 4.95, -26.2), Color(1.0, 0.62, 0.35), 1.7, 7.0, true],
		[Vector3(-11.1, 6.0, -20.7), Color(1.0, 0.78, 0.5), 1.8, 6.0, false],
		[Vector3(-10.5, 7.3, -23.0), Color(0.75, 0.8, 1.0), 1.0, 9.0, false],
		[Vector3(-6.0, -0.35, -6.6), Color(0.85, 1.0, 0.7), 2.0, 9.0, true],
		[Vector3(-12.6, -0.8, 1.0), Color(0.85, 0.9, 1.0), 1.9, 7.0, false],
		[Vector3(-11.5, -0.35, 1.5), Color(0.85, 1.0, 0.7), 2.0, 11.0, true],
		[Vector3(-7.7, -2.25, 3.0), Color(1.0, 0.7, 0.4), 1.2, 4.0, false],
		[Vector3(-16.5, -0.35, 10.0), Color(1.0, 0.55, 0.35), 1.4, 8.0, true],
		[Vector3(-18.3, -2.1, 10.3), Color(1.0, 0.65, 0.35), 1.1, 3.2, false],
		[Vector3(13.8, 3.0, 0.0), Color(1.0, 0.7, 0.45), 1.1, 7.0, false],
		[Vector3(17.0, 2.4, 0.0), Color(0.55, 0.7, 1.0), 0.5, 6.0, false],
	]

	for data in lights:
		var l := OmniLight3D.new()
		l.position = data[0]
		l.light_color = data[1]
		l.light_energy = data[2] * 0.55
		l.omni_range = data[3]
		l.shadow_enabled = data[4]
		l.omni_attenuation = 1.0
		l.light_specular = 0.0
		root.add_child(l)
		_base_energy[l] = data[2]
		if data[0] == Vector3(-6.0, -0.35, -6.6):
			_flicker_light = l
			_flicker_base = data[2]

		var bulb := MeshInstance3D.new()
		bulb.mesh = _bulb_mesh
		bulb.material_override = _bulb_material
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bulb.position = data[0]
		root.add_child(bulb)


func _tune_existing_lights(world: Node3D) -> void:
	var sun := world.find_child("DirectionalLight3D", true, false)
	if sun is DirectionalLight3D:
		sun.light_energy = 0.08
		sun.light_color = Color(0.5, 0.6, 0.9)
		sun.shadow_enabled = false


# Мигание ламп на фразе «не включай свет на лестнице»
func _on_scare() -> void:
	for l in _base_energy.keys():
		if not is_instance_valid(l):
			continue
		var base: float = _base_energy[l]
		var t := create_tween()
		t.tween_property(l, "light_energy", 0.0, 0.06)
		t.tween_interval(0.12)
		t.tween_property(l, "light_energy", base, 0.08)
		t.tween_interval(0.06)
		t.tween_property(l, "light_energy", 0.0, 0.05)
		t.tween_property(l, "light_energy", base, 0.35)


func _apply_to_tree(world: Node3D) -> void:
	for node in world.find_children("*", "GeometryInstance3D", true, false):
		var path := String(node.get_path()).to_lower()
		if not (node is CSGShape3D or node is MeshInstance3D):
			continue
		if path.contains("monster") or path.contains("mixamorig"):
			continue
		if path.contains("lampshade"):
			continue
		if node is MeshInstance3D and (node.get_surface_override_material(0) != null \
				or node.material_override != null):
			continue
		if node is CSGShape3D and node.operation == CSGShape3D.OPERATION_SUBTRACTION:
			continue
		var mat: Material = _material_for(path)
		if mat == null:
			continue
		if node is CSGShape3D:
			node.material = mat
		else:
			node.material_override = mat


func _material_for(p: String) -> Material:
	if p.ends_with("/paper"):
		return _mats["paper"]
	if p.contains("firebox"):
		return _mats["iron"]
	if p.contains("chimney") or p.contains("hearth"):
		return _mats["concrete"]
	if p.contains("mantel"):
		return _mats["dark_wood"]
	if p.contains("portraitframe"):
		return _mats["dark_wood"]
	if p.contains("portraitcanvas"):
		return _mats["fabric"]
	if p.contains("commode"):
		return _mats["dark_wood"]
	if p.contains("chest"):
		return _mats["dark_wood"]
	if p.contains("bureau") or p.contains("lid"):
		return _mats["dark_wood"]
	if p.contains("wax"):
		return _mats["paper"]
	if p.contains("candlebase") or p.contains("candlestem"):
		return _mats["brass"]
	if p.contains("candle"):
		return _mats["paper"]
		return _mats["paper"]
	if p.contains("clockrim"):
		return _mats["brass"]
	if p.contains("clockhand"):
		return _mats["iron"]
	if p.contains("candle"):
		return _mats["paper"]
	if p.contains("chandelier"):
		return _mats["iron"]
	if p.contains("altar"):
		return _mats["dark_wood"]
	if p.contains("handle"):
		return _mats["brass"]
	if p.contains("wardrobe"):
		return _mats["dark_wood"]
	if p.contains("note"):
		return _mats["paper"]
	if p.contains("dresser"):
		return _mats["dark_wood"]
	if p.contains("tape"):
		return _mats["iron"]
	if p.contains("key"):
		return _mats["brass"]
	if p.contains("lampbase"):
		return _mats["iron"]
	if p.contains("mattress") or p.contains("pillow"):
		return _mats["linen"]
	if p.contains("blanket"):
		return _mats["blanket"]
	if p.contains("headboard") or p.contains("baseboard"):
		return _mats["dark_wood"]
	if p.contains("door"):
		return _mats["door"]
	if p.contains("bed"):
		return _mats["fabric"]
	if p.contains("rug"):
		return _mats["rug"]
	if p.contains("crate") or p.contains("shelf") or p.contains("nightstand") \
			or p.contains("drawer"):
		return _mats["dark_wood"]
	if p.contains("stair") or p.contains("step") or p.contains("ramp") \
			or p.contains("landing"):
		return _mats["stairs"]
	if p.contains("porch"):
		return _mats["concrete"]
	if p.contains("secretwall") or p.contains("basement"):
		return _mats["concrete"]
	if p.contains("wallpath") or p.contains("lobbywall") or p.contains("wingwall"):
		return _mats["wallpaper"]
	if p.contains("csgpolygon3d"):
		return _mats["concrete"]
	if p.contains("roof") or p.contains("ceil"):
		return _mats["plaster"]
	if p.contains("floor"):
		return _mats["floor"]
	return _mats["wallpaper"]


func _make_postprocess() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PsxPost"
	layer.layer = 100
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://visuals/psx/psx_post.gdshader")
	rect.material = mat
	layer.add_child(rect)
