extends Node3D

## Stylized cartoon 3D grocery item with real product label textures, cel-shading, and ink outlines.
## Real and Decoy pairs look visually identical from afar so ONLY ARMS can feel which one is real!

@export var item_id: String = "milk_real"
@export var category_id: String = "milk"
@export var display_name: String = "지구 우유"
@export var height_tier: String = "mid" # "high" (tiptoe), "mid", "low" (crouch)
@export var is_real: bool = true
@export var feel_hint: String = "차갑고 신선함 — 진짜!"

var collected: bool = false
var _mesh_root: Node3D
var _beacon: MeshInstance3D
var _time: float = 0.0
var _highlighted: bool = false


func setup(
	p_id: String,
	p_cat: String,
	p_name: String,
	p_color: Color,
	p_shape: String,
	p_height_tier: String,
	p_is_real: bool,
	p_feel_hint: String
) -> void:
	item_id = p_id
	category_id = p_cat
	display_name = p_name
	height_tier = p_height_tier
	is_real = p_is_real
	feel_hint = p_feel_hint
	_build_visual(p_color, p_shape)


func _build_visual(color: Color, shape: String) -> void:
	if _mesh_root != null:
		_mesh_root.queue_free()

	_mesh_root = Node3D.new()
	add_child(_mesh_root)

	match shape:
		"milk":
			# Main milk carton body with cel-shading + ink outline
			var body := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.30, 0.38, 0.30)
			body.mesh = box
			body.position.y = 0.21
			body.material_override = VisualAssets.make_toon_mat(Color(0.94, 0.98, 1.0), 0.35, 0.012)
			_mesh_root.add_child(body)

			# Gabled carton roof
			var roof := MeshInstance3D.new()
			var prism := PrismMesh.new()
			prism.size = Vector3(0.30, 0.13, 0.30)
			roof.mesh = prism
			roof.position.y = 0.465
			roof.material_override = VisualAssets.make_toon_mat(Color(0.36, 0.72, 0.96), 0.35, 0.011)
			_mesh_root.add_child(roof)

			# Spout cap
			var cap := MeshInstance3D.new()
			var cap_m := CylinderMesh.new()
			cap_m.top_radius = 0.048
			cap_m.bottom_radius = 0.052
			cap_m.height = 0.05
			cap.mesh = cap_m
			cap.position = Vector3(0.0, 0.49, -0.07)
			cap.rotation_degrees.x = -26.0
			cap.material_override = VisualAssets.make_toon_mat(Color(0.14, 0.48, 0.92), 0.28, 0.008)
			_mesh_root.add_child(cap)

			# Front & back 100% EARTH MILK label decals
			var label_mat: StandardMaterial3D = VisualAssets.make_poster_mat("res://assets/textures/label_milk.png")
			for side_z in [-0.153, 0.153]:
				var lbl := MeshInstance3D.new()
				var qm := QuadMesh.new()
				qm.size = Vector2(0.26, 0.32)
				lbl.mesh = qm
				lbl.position = Vector3(0, 0.21, side_z)
				if side_z < 0.0:
					lbl.rotation_degrees.y = 180.0
				lbl.material_override = label_mat
				_mesh_root.add_child(lbl)

		"pizza":
			var body := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.50, 0.10, 0.50)
			body.mesh = box
			body.position.y = 0.07
			body.material_override = VisualAssets.make_toon_mat(Color(0.92, 0.34, 0.22), 0.42, 0.012)
			_mesh_root.add_child(body)

			# Top HOT PIZZA artwork decal
			var top_art := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(0.46, 0.46)
			top_art.mesh = qm
			top_art.position = Vector3(0, 0.123, 0)
			top_art.rotation_degrees.x = -90.0
			top_art.material_override = VisualAssets.make_poster_mat("res://assets/textures/label_pizza.png")
			_mesh_root.add_child(top_art)

		"energy":
			var body := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.12
			cyl.bottom_radius = 0.12
			cyl.height = 0.36
			body.mesh = cyl
			body.position.y = 0.20
			body.material_override = VisualAssets.make_toon_mat(
				Color.WHITE,
				0.24,
				0.011,
				0.18,
				"res://assets/textures/label_energy.png"
			)
			_mesh_root.add_child(body)

			# Metallic top & bottom rims
			var rim_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.84, 0.88, 0.92), 0.18, 0.006)
			for ry in [0.025, 0.375]:
				var rim := MeshInstance3D.new()
				var rm := CylinderMesh.new()
				rm.top_radius = 0.114
				rm.bottom_radius = 0.114
				rm.height = 0.024
				rim.mesh = rm
				rim.position.y = ry
				rim.material_override = rim_mat
				_mesh_root.add_child(rim)

		_:
			var body := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.30, 0.32, 0.22)
			body.mesh = box
			body.position.y = 0.17
			body.material_override = VisualAssets.make_toon_mat(color, 0.4, 0.011)
			_mesh_root.add_child(body)

	# Glowing shelf pickup ring
	_beacon = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.24
	torus.outer_radius = 0.30
	_beacon.mesh = torus
	_beacon.position.y = 0.025
	var b_mat := StandardMaterial3D.new()
	b_mat.albedo_color = Color(1.0, 0.86, 0.28, 0.80)
	b_mat.emission_enabled = true
	b_mat.emission = Color(1.0, 0.82, 0.20)
	b_mat.emission_energy_multiplier = 1.15
	b_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beacon.material_override = b_mat
	add_child(_beacon)


func _process(delta: float) -> void:
	if collected:
		return
	_time += delta
	if _mesh_root != null:
		_mesh_root.rotation.y += delta * (2.6 if _highlighted else 0.75)
		_mesh_root.position.y = sin(_time * 3.0) * 0.025
	if _beacon != null:
		var s: float = (1.32 if _highlighted else 1.0) + sin(_time * 4.5) * 0.07
		_beacon.scale = Vector3(s, s, s)


func set_highlighted(val: bool) -> void:
	_highlighted = val
	if _beacon != null and _beacon.material_override is StandardMaterial3D:
		var m := _beacon.material_override as StandardMaterial3D
		m.albedo_color = Color(0.38, 1.0, 0.68, 0.96) if val else Color(1.0, 0.86, 0.28, 0.80)


func mark_collected() -> void:
	collected = true
	visible = false
