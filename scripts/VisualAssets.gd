extends Node

## Runtime Asset, Shader & GLB Loader for Totally Earthling!
## - Loads PNG, JPG, SVG (2x scale), GLSL .gdshader, and sculpted Blender .glb models directly from bytes!
## - ZERO Godot Editor `--import` required after `git pull`.
## - Upgrades materials to our warm sunlit PEAK/BOMBANANA cel shader (`shaders/toon_cel.gdshader`)
##   and attaches screen-space Depth+Normal Sobel ink outline post-processing to cameras.

var _tex_cache: Dictionary = {}
var _shader_cache: Dictionary = {}
var _glb_cache: Dictionary = {}


func get_texture(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		return _tex_cache[res_path]

	if FileAccess.file_exists(res_path):
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(res_path)
		if bytes.size() > 0:
			var img := Image.new()
			var err: Error = ERR_FILE_UNRECOGNIZED
			if res_path.ends_with(".png"):
				err = img.load_png_from_buffer(bytes)
			elif res_path.ends_with(".jpg") or res_path.ends_with(".jpeg"):
				err = img.load_jpg_from_buffer(bytes)
			elif res_path.ends_with(".svg"):
				err = img.load_svg_from_buffer(bytes, 2.0)
			if err == OK and not img.is_empty():
				if not res_path.ends_with(".svg"):
					img.generate_mipmaps()
				var tex := ImageTexture.create_from_image(img)
				_tex_cache[res_path] = tex
				return tex

	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path) as Texture2D
		if loaded != null:
			_tex_cache[res_path] = loaded
			return loaded
	return null


func get_shader(res_path: String) -> Shader:
	if _shader_cache.has(res_path):
		return _shader_cache[res_path]

	if FileAccess.file_exists(res_path):
		var code: String = FileAccess.get_file_as_string(res_path)
		if code != "":
			var sh := Shader.new()
			sh.code = code
			_shader_cache[res_path] = sh
			return sh

	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path) as Shader
		if loaded != null:
			_shader_cache[res_path] = loaded
			return loaded
	return null


func instantiate_glb(res_path: String) -> Node3D:
	if _glb_cache.has(res_path):
		var proto: Node3D = _glb_cache[res_path]
		if is_instance_valid(proto):
			return proto.duplicate() as Node3D

	if not FileAccess.file_exists(res_path):
		return null

	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(res_path)
	if bytes.size() < 64:
		return null

	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err: Error = doc.append_from_buffer(bytes, "", state)
	if err != OK:
		return null

	var scene_root: Node = doc.generate_scene(state)
	if scene_root == null:
		return null

	var holder := Node3D.new()
	holder.add_child(scene_root)
	_glb_cache[res_path] = holder
	return holder.duplicate() as Node3D


func make_toon_mat(
	color: Color,
	roughness: float = 0.46,
	_outline_width: float = 0.0,
	emission_strength: float = 0.0,
	tex_path: String = "",
	uv_scale: Vector3 = Vector3.ONE
) -> Material:
	# Uses warm sunlit 2-band PEAK/BOMBANANA cel shader (screen-space Sobel handles crisp outlines!)
	var cel_sh: Shader = get_shader("res://shaders/toon_cel.gdshader")
	if cel_sh != null:
		var sm := ShaderMaterial.new()
		sm.shader = cel_sh
		sm.set_shader_parameter("albedo_color", color)
		sm.set_shader_parameter("roughness_val", roughness)
		sm.set_shader_parameter("uv_scale", Vector2(uv_scale.x, uv_scale.y))
		sm.set_shader_parameter("rim_strength", 0.36 if roughness < 0.6 else 0.16)
		if emission_strength > 0.0:
			sm.set_shader_parameter("emission_col", color)
			sm.set_shader_parameter("emission_str", emission_strength)
		if tex_path != "":
			var tex: Texture2D = get_texture(tex_path)
			if tex != null:
				sm.set_shader_parameter("albedo_tex", tex)
				sm.set_shader_parameter("use_tex", 1.0)
		return sm

	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	if tex_path != "":
		var tex: Texture2D = get_texture(tex_path)
		if tex != null:
			m.albedo_texture = tex
			m.uv1_scale = uv_scale
	if emission_strength > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission_strength
	return m


func stylize_glb_tree(node: Node, layer_mask: int = 1, tint_override: Color = Color(0, 0, 0, 0), tex_path: String = "", uv_scale: Vector2 = Vector2.ONE) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.layers = layer_mask
		var mesh: Mesh = mi.mesh
		if mesh != null:
			var scount: int = mesh.get_surface_count()
			for si in range(scount):
				var base_col: Color = Color.WHITE
				var rough: float = 0.45
				var orig_mat: Material = mi.get_active_material(si)
				if orig_mat is BaseMaterial3D:
					var bm := orig_mat as BaseMaterial3D
					base_col = bm.albedo_color
					rough = bm.roughness
				if tint_override.a > 0.5:
					base_col = base_col * tint_override
				var mat: Material = make_toon_mat(base_col, rough, 0.0, 0.0, tex_path, Vector3(uv_scale.x, uv_scale.y, 1.0))
				mi.set_surface_override_material(si, mat)
	for child in node.get_children():
		stylize_glb_tree(child, layer_mask, tint_override, tex_path, uv_scale)


func attach_outline_postprocess(cam: Camera3D) -> MeshInstance3D:
	var sh: Shader = get_shader("res://shaders/stylized_outline.gdshader")
	if sh == null:
		return null
	var quad_inst := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.0, 2.0)
	quad_inst.mesh = qm
	quad_inst.extra_cull_margin = 16384.0
	quad_inst.layers = 1
	quad_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.render_priority = -10
	quad_inst.material_override = sm
	cam.add_child(quad_inst)
	return quad_inst


func make_poster_mat(tex_path: String, unshaded: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.WHITE
	m.roughness = 0.42
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var tex: Texture2D = get_texture(tex_path)
	if tex != null:
		m.albedo_texture = tex
	return m


func make_sonar_mat(color: Color, alpha: float = 0.85, emission_energy: float = 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = emission_energy
	return m
