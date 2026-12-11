extends Node

## Runtime loader for PNG textures and Stylized Toon + Cartoon Outline 3D materials.
## Loads PNGs directly from buffer + generates mipmaps so fresh `git pull` + `godot --path .`
## works immediately without needing a prior Godot Editor `--import` pass.

var _tex_cache: Dictionary = {}
var _outline_cache: Dictionary = {}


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


func get_outline_pass(width: float = 0.014, color: Color = Color(0.16, 0.13, 0.11)) -> StandardMaterial3D:
	var key: String = "%.4f_%s" % [width, color.to_html()]
	if _outline_cache.has(key):
		return _outline_cache[key]

	var out := StandardMaterial3D.new()
	out.cull_mode = BaseMaterial3D.CULL_FRONT
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out.albedo_color = color
	out.grow = true
	out.grow_amount = width
	_outline_cache[key] = out
	return out


func make_toon_mat(
	color: Color,
	roughness: float = 0.48,
	outline_width: float = 0.013,
	emission_strength: float = 0.0,
	tex_path: String = "",
	uv_scale: Vector3 = Vector3.ONE
) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.rim_enabled = true
	m.rim = 0.28
	m.rim_tint = 0.35

	if tex_path != "":
		var tex: Texture2D = get_texture(tex_path)
		if tex != null:
			m.albedo_texture = tex
			m.uv1_scale = uv_scale

	if emission_strength > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission_strength

	if outline_width > 0.0005:
		m.next_pass = get_outline_pass(outline_width)

	return m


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

