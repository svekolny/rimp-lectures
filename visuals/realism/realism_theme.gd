extends Node3D

## Мрачный реализм: процедурные PBR-материалы, тёплый локальный свет,
## пыльный воздух, мягкая виньетка. Никаких скачанных ассетов.

const TEX := "res://visuals/textures/"

var _mats: Dictionary = {}
var _bulb_material: StandardMaterial3D
var _env: WorldEnvironment
var _bulb_mesh: SphereMesh
var _base_energy: Dictionary = {}


func apply_world(world: Node3D) -> void:
	_make_materials()
	_make_environment()
	_make_lights()
	_apply_to_tree(world)
	_tune_existing_lights(world)
	_make_postprocess()
	if not GameState.scare.is_connected(_on_scare):
		GameState.scare.connect(_on_scare)


# ------------------------------------------------------------------ materials
func _make_materials() -> void:
	_mats["floor"] = _mat("wood_floor", 0.32, 0.78)
	_mats["stairs"] = _mat("wood_dark", 1.2, 0.8)
	_mats["dark_wood"] = _mat("wood_dark", 0.9, 0.72)
	_mats["door"] = _mat("wood_dark", 1.0, 0.65, Color(0.8, 0.72, 0.62))
	_mats["wallpaper"] = _mat("wallpaper", 0.3, 0.9)
	_mats["plaster"] = _mat("plaster", 0.25, 0.95)
	_mats["concrete"] = _mat("concrete", 0.22, 0.92)
	_mats["fabric"] = _mat("fabric_bed", 0.7, 1.0)
	_mats["linen"] = _mat("fabric_bed", 1.4, 0.9, Color(0.92, 0.9, 0.84))
	_mats["blanket"] = _mat("fabric_bed", 1.6, 0.95, Color(0.55, 0.22, 0.18))
	_mats["rug"] = _mat("fabric_rug", 1.0, 1.0, Color.WHITE, false)
	_mats["iron"] = _mat("iron", 1.2, 0.55, Color(0.8, 0.8, 0.82), true, 0.7)
	_mats["brass"] = _mat("brass", 1.6, 0.4, Color(0.95, 0.9, 0.8), true, 1.0)
	_mats["paper"] = _mat("plaster", 2.2, 0.9, Color(0.98, 0.95, 0.85))

	# нормаль для пола (создаётся из Image, чтобы не портить sRGB)
	var img := Image.load_from_file(ProjectSettings.globalize_path(TEX + "wood_floor_normal.png"))
	if img != null:
		img.generate_mipmaps()
		var nrm := ImageTexture.create_from_image(img)
		for key in ["floor", "stairs"]:
			var m: StandardMaterial3D = _mats[key]
			m.normal_enabled = true
			m.normal_texture = nrm
			m.normal_scale = 0.7

	_bulb_material = StandardMaterial3D.new()
	_bulb_material.albedo_color = Color(1, 0.9, 0.75)
	_bulb_material.emission_enabled = true
	_bulb_material.emission = Color(1, 0.85, 0.6)
	_bulb_material.emission_energy_multiplier = 6.0
	_bulb_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_bulb_mesh = SphereMesh.new()
	_bulb_mesh.radius = 0.045
	_bulb_mesh.height = 0.09
	_bulb_mesh.radial_segments = 8
	_bulb_mesh.rings = 4


func _mat(tex_name: String, uv_scale: float, roughness: float,
		tint: Color = Color.WHITE, metallic: bool = false,
		metallic_amount: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX + tex_name + ".png")
	m.albedo_color = tint
	m.roughness = roughness
	m.roughness_texture = load(TEX + tex_name + "_rough.png")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if metallic:
		m.metallic = metallic_amount
		m.metallic_specular = 0.5
	return m


# ---------------------------------------------------------------- environment
func _make_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.006, 0.008, 0.013)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.24, 0.28, 0.37)
	env.ambient_light_energy = 0.08
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.5
	env.tonemap_white = 6.0

	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.4
	env.ssao_power = 2.0
	env.ssao_light_affect = 0.25

	env.glow_enabled = true
	env.glow_intensity = 0.22
	env.glow_strength = 1.0
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 0.85
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.035, 0.04, 0.05)
	env.fog_light_energy = 0.5
	env.fog_density = 0.014
	env.fog_sky_affect = 0.0

	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.006
	env.volumetric_fog_albedo = Color(0.55, 0.56, 0.6)
	env.volumetric_fog_anisotropy = 0.35
	env.volumetric_fog_length = 32.0
	env.volumetric_fog_sky_affect = 0.0

	env.adjustment_enabled = true
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 0.82
	env.adjustment_brightness = 1.0

	_env = WorldEnvironment.new()
	_env.name = "RealismEnvironment"
	_env.environment = env
	add_child(_env)


# --------------------------------------------------------------------- lights
func _make_lights() -> void:
	var root := Node3D.new()
	root.name = "RealismLights"
	add_child(root)

	# [позиция, цвет, энергия, радиус, тени, видимая лампочка]
	var lights := [
		[Vector3(3.0, 5.6, 0.0), Color(1.0, 0.82, 0.6), 4.4, 24.0, true, true],
		[Vector3(1.0, 2.3, -4.5), Color(1.0, 0.8, 0.58), 1.8, 9.0, false, false],
		[Vector3(-12.0, 3.3, 3.0), Color(1.0, 0.78, 0.52), 3.2, 13.0, true, true],
		[Vector3(-12.0, 3.3, 11.5), Color(1.0, 0.78, 0.52), 2.2, 10.0, false, true],
		[Vector3(-7.0, 6.4, 0.0), Color(1.0, 0.8, 0.58), 1.8, 9.0, false, false],
		[Vector3(-3.6, 2.5, -6.8), Color(1.0, 0.78, 0.5), 1.4, 5.0, true, true],
		[Vector3(-7.0, 6.4, -8.0), Color(1.0, 0.8, 0.6), 2.2, 9.0, true, true],
		[Vector3(-7.0, 6.4, 6.0), Color(1.0, 0.8, 0.6), 1.8, 9.0, false, true],
		[Vector3(-7.2, 4.95, -26.2), Color(1.0, 0.7, 0.42), 2.4, 7.0, true, false],
		[Vector3(-11.1, 6.0, -20.7), Color(1.0, 0.8, 0.55), 1.6, 6.0, false, false],
		[Vector3(-10.5, 7.3, -23.0), Color(0.8, 0.75, 0.9), 2.0, 10.0, false, false],
		[Vector3(-6.0, -0.35, -6.6), Color(1.0, 0.76, 0.48), 4.2, 10.0, true, true],
		[Vector3(-12.6, -1.1, 1.0), Color(0.85, 0.9, 1.0), 1.6, 7.0, false, false],
		[Vector3(-11.5, -0.35, 1.5), Color(1.0, 0.78, 0.5), 4.2, 14.0, false, true],
		[Vector3(-7.7, -2.25, 3.0), Color(1.0, 0.72, 0.4), 1.4, 4.0, false, false],
		[Vector3(-16.5, -0.35, 10.0), Color(1.0, 0.75, 0.45), 2.6, 9.0, true, true],
		[Vector3(13.8, 3.0, 0.0), Color(1.0, 0.8, 0.55), 1.5, 7.0, false, true],
		[Vector3(17.0, 2.4, 0.0), Color(0.55, 0.68, 1.0), 0.7, 6.0, false, false],
	]

	for data in lights:
		var l := OmniLight3D.new()
		l.position = data[0]
		l.light_color = data[1]
		l.light_energy = data[2]
		l.omni_range = data[3]
		l.shadow_enabled = data[4]
		l.shadow_bias = 0.25
		l.shadow_normal_bias = 4.0
		l.shadow_blur = 1.5
		l.omni_attenuation = 1.0
		l.light_specular = 0.4
		root.add_child(l)
		_base_energy[l] = data[2]

		if data[5]:
			var bulb := MeshInstance3D.new()
			bulb.mesh = _bulb_mesh
			bulb.material_override = _bulb_material
			bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bulb.position = data[0]
			root.add_child(bulb)


func _tune_existing_lights(world: Node3D) -> void:
	var sun := world.find_child("DirectionalLight3D", true, false)
	if sun is DirectionalLight3D:
		sun.light_energy = 0.18
		sun.light_color = Color(0.55, 0.65, 0.95)
		sun.shadow_enabled = true


# Короткое мигание света — момент, когда в кассете звучит «не включай свет»
func _on_scare() -> void:
	for l in _base_energy.keys():
		if not is_instance_valid(l):
			continue
		var base: float = _base_energy[l]
		var t := create_tween()
		t.tween_property(l, "light_energy", 0.0, 0.06)
		t.tween_interval(0.1)
		t.tween_property(l, "light_energy", base, 0.09)
		t.tween_interval(0.06)
		t.tween_property(l, "light_energy", 0.05, 0.05)
		t.tween_property(l, "light_energy", base, 0.3)


# ------------------------------------------------------------------ materials
func _apply_to_tree(world: Node3D) -> void:
	for node in world.find_children("*", "GeometryInstance3D", true, false):
		var path := String(node.get_path()).to_lower()
		if not (node is CSGShape3D or node is MeshInstance3D):
			continue
		if path.contains("monster") or path.contains("mixamorig"):
			continue
		if path.contains("lamp_shade") or path.contains("lampshade"):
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
	if p.contains("clockface"):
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


# ------------------------------------------------------------------ post
func _make_postprocess() -> void:
	var layer := CanvasLayer.new()
	layer.name = "RealismPost"
	layer.layer = 100
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := load("res://visuals/realism/vignette.gdshader")
	var mat := ShaderMaterial.new()
	mat.shader = shader
	rect.material = mat
	layer.add_child(rect)
