extends Node3D

## Stylized Sculpted GLB 3D Mart Product with 3-Way Mystery Attributes + Layer-4 Tactile VFX!
## - Uses smooth beveled GLB models (prop_carton.glb / prop_flatbox.glb / prop_can.glb) + warm cel shader
## - Visual meshes live on Layer 1 (invisible to LEGS)
## - Tactile Cold Frost Mist / Warm Rising Steam GPUParticles3D live on Layer 4 ONLY (TORSO exclusive!)

var item_id: String = "item_0"
var display_name: String = "지구 상품"
var is_overlord_target: bool = false
var trap_kind: String = "extra"

# Appearance (HEAD)
var color_key: String = "blue"
var color_label: String = "파란색"
var color_tint: Color = Color(0.24, 0.62, 0.96)
var shape_key: String = "carton"
var shape_label: String = "직육면체 팩"
var size_key: String = "large"
var size_label: String = "큰 크기"

# Tactile (TORSO)
var temp_key: String = "cold"
var temp_label: String = "차가움"
var texture_key: String = "stiff"
var texture_label: String = "빳빳함"
var weight_key: String = "heavy"
var weight_label: String = "묵직함"

# Zone / Height (LEGS)
var height_tier: String = "high"
var zone_key: String = "fridge"
var zone_label: String = "파란 냉장고 진동 구역"

var in_world: bool = true
var on_belt: bool = false
var home_pos: Vector3 = Vector3.ZERO
var home_tier: String = "mid"

var _mesh_root: Node3D
var _beacon: MeshInstance3D
var _tactile_vfx: GPUParticles3D
var _time: float = 0.0
var _highlighted: bool = false


func setup_from_dict(d: Dictionary) -> void:
	item_id = str(d.get("id", "item_0"))
	display_name = str(d.get("name", "지구 상품"))
	is_overlord_target = bool(d.get("is_target", false))
	trap_kind = str(d.get("trap_kind", "extra"))

	color_key = str(d.get("color_key", "blue"))
	color_label = str(d.get("color_label", "파란색"))
	color_tint = d.get("color_tint", Color(0.24, 0.62, 0.96))
	shape_key = str(d.get("shape_key", "carton"))
	shape_label = str(d.get("shape_label", "직육면체 팩"))
	size_key = str(d.get("size_key", "large"))
	size_label = str(d.get("size_label", "큰 크기"))

	temp_key = str(d.get("temp_key", "cold"))
	temp_label = "차가움" if temp_key == "cold" else "따뜻함"
	texture_key = str(d.get("texture_key", "stiff"))
	texture_label = "빳빳함" if texture_key == "stiff" else "매끄러움"
	weight_key = str(d.get("weight_key", "heavy"))
	weight_label = "묵직함" if weight_key == "heavy" else "가벼움"

	height_tier = str(d.get("height_tier", "mid"))
	zone_key = str(d.get("zone_key", "center"))
	zone_label = str(d.get("zone_label", "청록 중앙 진열대 진동 구역"))

	home_pos = global_position
	home_tier = height_tier
	in_world = true
	on_belt = false
	visible = true
	_build_visual()


func get_spec_dict() -> Dictionary:
	return {
		"id": item_id,
		"name": display_name,
		"is_target": is_overlord_target,
		"color_key": color_key,
		"color_label": color_label,
		"color_tint": color_tint,
		"shape_key": shape_key,
		"shape_label": shape_label,
		"size_key": size_key,
		"size_label": size_label,
		"temp_key": temp_key,
		"temp_label": temp_label,
		"texture_key": texture_key,
		"texture_label": texture_label,
		"weight_key": weight_key,
		"weight_label": weight_label,
		"height_tier": height_tier,
		"zone_key": zone_key,
		"zone_label": zone_label,
	}


static func get_size_scale(s_key: String) -> float:
	if s_key == "large":
		return 1.24
	if s_key == "small":
		return 0.68
	return 0.96


static func populate_product_meshes(parent: Node3D, p_color: Color, p_color_key: String, p_shape: String, p_size_key: String) -> void:
	var sc: float = get_size_scale(p_size_key)
	parent.scale = Vector3(sc, sc, sc)

	var glb_path: String = "res://assets/models/prop_carton.glb"
	if p_shape == "flatbox":
		glb_path = "res://assets/models/prop_flatbox.glb"
	elif p_shape == "can":
		glb_path = "res://assets/models/prop_can.glb"

	var glb_node: Node3D = VisualAssets.instantiate_glb(glb_path)
	if glb_node != null:
		parent.add_child(glb_node)
		# Tint smoothly with product color + apply warm sunlit PEAK cel shader!
		var tint: Color = Color.WHITE.lerp(p_color, 0.85)
		VisualAssets.stylize_glb_tree(glb_node, 1, tint)
		# Add crisp illustrated product label decals on matching hero variants
		if p_shape == "carton" and p_color_key == "blue":
			var lmat: StandardMaterial3D = VisualAssets.make_poster_mat("res://assets/textures/label_milk.png")
			for side_z in [-0.149, 0.149]:
				var lbl := MeshInstance3D.new()
				var qm := QuadMesh.new()
				qm.size = Vector2(0.22, 0.25)
				lbl.mesh = qm
				lbl.position = Vector3(0.0, 0.17, side_z)
				if side_z < 0.0:
					lbl.rotation_degrees.y = 180.0
				lbl.layers = 1
				lbl.material_override = lmat
				parent.add_child(lbl)
		elif p_shape == "flatbox" and p_color_key == "red":
			var pmat: StandardMaterial3D = VisualAssets.make_poster_mat("res://assets/textures/label_pizza.png")
			var top_art := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(0.38, 0.38)
			top_art.mesh = qm
			top_art.position = Vector3(0.0, 0.122, 0.0)
			top_art.rotation_degrees.x = -90.0
			top_art.layers = 1
			top_art.material_override = pmat
			parent.add_child(top_art)
		return

	# Safe primitive fallback if GLB unavailable
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.30, 0.34, 0.30)
	body.mesh = box
	body.position.y = 0.17
	body.layers = 1
	body.material_override = VisualAssets.make_toon_mat(p_color, 0.4)
	parent.add_child(body)


func _build_visual() -> void:
	if _mesh_root != null:
		_mesh_root.queue_free()
	if _beacon != null:
		_beacon.queue_free()
	if _tactile_vfx != null:
		_tactile_vfx.queue_free()

	_mesh_root = Node3D.new()
	add_child(_mesh_root)
	populate_product_meshes(_mesh_root, color_tint, color_key, shape_key, size_key)

	# Subtle glowing shelf coaster ring (highlights bright mint when TORSO is in reach!)
	_beacon = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.21
	torus.outer_radius = 0.25
	_beacon.mesh = torus
	_beacon.position.y = 0.018
	_beacon.layers = 1
	_beacon.material_override = VisualAssets.make_sonar_mat(Color(1.0, 0.86, 0.32), 0.55, 0.85)
	add_child(_beacon)

	# Layer-4 EXCLUSIVE Tactile Ambient VFX (Cold frost crystals / Warm steam puffs -> TORSO ONLY!)
	_tactile_vfx = VfxManager.attach_item_tactile_vfx(self, temp_key)


func _process(delta: float) -> void:
	if not in_world:
		return
	_time += delta
	if _mesh_root != null:
		if not on_belt:
			_mesh_root.rotation.y += delta * (2.6 if _highlighted else 0.55)
			_mesh_root.position.y = sin(_time * 2.8) * 0.020
		else:
			_mesh_root.position.y = 0.0
	if _beacon != null:
		_beacon.visible = not on_belt
		var s: float = (1.32 if _highlighted else 1.0) + sin(_time * 4.8) * 0.06
		_beacon.scale = Vector3(s, s, s)


func set_highlighted(val: bool) -> void:
	_highlighted = val
	if _beacon != null and _beacon.material_override is StandardMaterial3D:
		var m := _beacon.material_override as StandardMaterial3D
		m.albedo_color = Color(0.24, 0.98, 0.66, 0.95) if val else Color(1.0, 0.86, 0.32, 0.52)
		m.emission = Color(0.24, 0.98, 0.66) if val else Color(1.0, 0.84, 0.28)


func pick_up() -> void:
	in_world = false
	on_belt = false
	visible = false
	if _tactile_vfx != null:
		_tactile_vfx.emitting = false


func place_at(world_pos: Vector3, new_tier: String, placed_on_belt: bool = false) -> void:
	global_position = world_pos
	height_tier = new_tier
	in_world = true
	on_belt = placed_on_belt
	visible = true
	if _beacon != null:
		_beacon.visible = not placed_on_belt
	if _tactile_vfx != null:
		_tactile_vfx.emitting = not placed_on_belt
	# Juicy squash-and-stretch landing pop!
	if _mesh_root != null:
		var base_s: float = get_size_scale(size_key)
		_mesh_root.scale = Vector3(base_s * 1.28, base_s * 0.72, base_s * 1.28)
		var tw := create_tween()
		tw.set_trans(Tween.TRANS_BACK)
		tw.set_ease(Tween.EASE_OUT)
		tw.tween_property(_mesh_root, "scale", Vector3(base_s, base_s, base_s), 0.32)
