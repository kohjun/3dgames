extends Node3D

## Stylized Toon 3D Mart Product with 3-Way Mystery Attributes:
## 1) Appearance (Color / Shape / Size) -> HEAD's Overlord Clue domain
## 2) Tactile Feel (Temp / Texture / Weight) -> TORSO's Overlord Clue domain
## 3) Shelf Height & Vibration Zone -> LEGS's Overlord Clue domain
## All visual meshes live on Visual Layer 1 so LEGS (cull_mask=2) cannot see them!

var item_id: String = "item_0"
var display_name: String = "지구 상품"
var is_overlord_target: bool = false
var trap_kind: String = "extra" # "target" | "trap_tactile" | "trap_appearance" | "trap_zone" | "extra"

# Appearance (HEAD)
var color_key: String = "blue"
var color_label: String = "파란색"
var color_tint: Color = Color(0.24, 0.62, 0.96)
var shape_key: String = "carton" # "carton" | "flatbox" | "can"
var shape_label: String = "직육면체 팩"
var size_key: String = "large" # "large" | "medium" | "small"
var size_label: String = "큰 크기"

# Tactile (TORSO)
var temp_key: String = "cold" # "cold" | "warm"
var temp_label: String = "차가움"
var texture_key: String = "stiff" # "stiff" | "smooth"
var texture_label: String = "빳빳함"
var weight_key: String = "heavy" # "heavy" | "light"
var weight_label: String = "묵직함"

# Zone / Height (LEGS)
var height_tier: String = "high" # "high" | "mid" | "low"
var zone_key: String = "fridge" # "fridge" | "center" | "drinks"
var zone_label: String = "냉장고 파란 진동 구역"

var in_world: bool = true
var on_belt: bool = false
var home_pos: Vector3 = Vector3.ZERO
var home_tier: String = "mid"

var _mesh_root: Node3D
var _beacon: MeshInstance3D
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
	zone_label = str(d.get("zone_label", "중앙 진열대 청록 진동 구역"))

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
	return 0.95


static func populate_product_meshes(parent: Node3D, p_color: Color, p_color_key: String, p_shape: String, p_size_key: String) -> void:
	var sc: float = get_size_scale(p_size_key)
	parent.scale = Vector3(sc, sc, sc)

	match p_shape:
		"carton":
			var body := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.28, 0.36, 0.28)
			body.mesh = box
			body.position.y = 0.19
			body.layers = 1
			var body_col: Color = Color(0.95, 0.97, 1.0).lerp(p_color, 0.55)
			body.material_override = VisualAssets.make_toon_mat(body_col, 0.34, 0.012)
			parent.add_child(body)

			var roof := MeshInstance3D.new()
			var prism := PrismMesh.new()
			prism.size = Vector3(0.28, 0.12, 0.28)
			roof.mesh = prism
			roof.position.y = 0.43
			roof.layers = 1
			roof.material_override = VisualAssets.make_toon_mat(p_color, 0.34, 0.011)
			parent.add_child(roof)

			var cap := MeshInstance3D.new()
			var cap_m := CylinderMesh.new()
			cap_m.top_radius = 0.044
			cap_m.bottom_radius = 0.048
			cap_m.height = 0.046
			cap.mesh = cap_m
			cap.position = Vector3(0.0, 0.455, -0.065)
			cap.rotation_degrees.x = -26.0
			cap.layers = 1
			cap.material_override = VisualAssets.make_toon_mat(p_color.darkened(0.22), 0.26, 0.008)
			parent.add_child(cap)

			if p_color_key == "blue":
				var label_mat: StandardMaterial3D = VisualAssets.make_poster_mat("res://assets/textures/label_milk.png")
				for side_z in [-0.143, 0.143]:
					var lbl := MeshInstance3D.new()
					var qm := QuadMesh.new()
					qm.size = Vector2(0.24, 0.29)
					lbl.mesh = qm
					lbl.position = Vector3(0.0, 0.19, side_z)
					if side_z < 0.0:
						lbl.rotation_degrees.y = 180.0
					lbl.layers = 1
					lbl.material_override = label_mat
					parent.add_child(lbl)
			else:
				# Vivid color band decal
				var band := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.292, 0.12, 0.292)
				band.mesh = bm
				band.position.y = 0.20
				band.layers = 1
				band.material_override = VisualAssets.make_toon_mat(Color(1.0, 0.96, 0.85), 0.38, 0.0)
				parent.add_child(band)

		"flatbox":
			var body := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.46, 0.11, 0.46)
			body.mesh = box
			body.position.y = 0.065
			body.layers = 1
			body.material_override = VisualAssets.make_toon_mat(p_color, 0.40, 0.012)
			parent.add_child(body)

			var top_art := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(0.41, 0.41)
			top_art.mesh = qm
			top_art.position = Vector3(0.0, 0.124, 0.0)
			top_art.rotation_degrees.x = -90.0
			top_art.layers = 1
			if p_color_key == "red":
				top_art.material_override = VisualAssets.make_poster_mat("res://assets/textures/label_pizza.png")
			else:
				top_art.material_override = VisualAssets.make_toon_mat(p_color.lightened(0.22), 0.38, 0.0)
			parent.add_child(top_art)

		"can":
			var body := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.125
			cyl.bottom_radius = 0.125
			cyl.height = 0.35
			body.mesh = cyl
			body.position.y = 0.19
			body.layers = 1
			if p_color_key == "green":
				body.material_override = VisualAssets.make_toon_mat(
					Color.WHITE,
					0.24,
					0.011,
					0.12,
					"res://assets/textures/label_energy.png"
				)
			else:
				body.material_override = VisualAssets.make_toon_mat(p_color, 0.24, 0.011, 0.08)
			parent.add_child(body)

			var rim_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.86, 0.90, 0.94), 0.18, 0.006)
			for ry in [0.025, 0.355]:
				var rim := MeshInstance3D.new()
				var rm := CylinderMesh.new()
				rm.top_radius = 0.12
				rm.bottom_radius = 0.12
				rm.height = 0.024
				rim.mesh = rm
				rim.position.y = ry
				rim.layers = 1
				rim.material_override = rim_mat
				parent.add_child(rim)


func _build_visual() -> void:
	if _mesh_root != null:
		_mesh_root.queue_free()
	if _beacon != null:
		_beacon.queue_free()

	_mesh_root = Node3D.new()
	add_child(_mesh_root)
	populate_product_meshes(_mesh_root, color_tint, color_key, shape_key, size_key)

	_beacon = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.22
	torus.outer_radius = 0.27
	_beacon.mesh = torus
	_beacon.position.y = 0.02
	_beacon.layers = 1
	var b_mat := StandardMaterial3D.new()
	b_mat.albedo_color = Color(1.0, 0.86, 0.30, 0.72)
	b_mat.emission_enabled = true
	b_mat.emission = Color(1.0, 0.82, 0.22)
	b_mat.emission_energy_multiplier = 0.95
	b_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beacon.material_override = b_mat
	add_child(_beacon)


func _process(delta: float) -> void:
	if not in_world:
		return
	_time += delta
	if _mesh_root != null:
		if not on_belt:
			_mesh_root.rotation.y += delta * (2.4 if _highlighted else 0.65)
			_mesh_root.position.y = sin(_time * 2.8) * 0.022
		else:
			_mesh_root.position.y = 0.0
	if _beacon != null:
		_beacon.visible = not on_belt
		var s: float = (1.30 if _highlighted else 1.0) + sin(_time * 4.5) * 0.07
		_beacon.scale = Vector3(s, s, s)


func set_highlighted(val: bool) -> void:
	_highlighted = val
	if _beacon != null and _beacon.material_override is StandardMaterial3D:
		var m := _beacon.material_override as StandardMaterial3D
		m.albedo_color = Color(0.28, 0.95, 0.65, 0.95) if val else Color(1.0, 0.86, 0.30, 0.72)


func pick_up() -> void:
	in_world = false
	on_belt = false
	visible = false


func place_at(world_pos: Vector3, new_tier: String, placed_on_belt: bool = false) -> void:
	global_position = world_pos
	height_tier = new_tier
	in_world = true
	on_belt = placed_on_belt
	visible = true
	if _beacon != null:
		_beacon.visible = not placed_on_belt
