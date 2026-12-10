extends Node3D

## Grocery item on a shelf with height tier ("high" / "mid" / "low")
## and hidden tactile feel (real vs decoy) — ONLY ARMS can feel which one is real!

@export var item_id: String = "milk_real"
@export var category_id: String = "milk"
@export var display_name: String = "지구 우유"
@export var height_tier: String = "mid" # "high" (needs tiptoe), "mid", "low" (needs crouch)
@export var is_real: bool = true
@export var feel_hint: String = "차갑고 묵직함 — 진짜!"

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

	var body := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.35

	match shape:
		"milk":
			var box := BoxMesh.new()
			box.size = Vector3(0.28, 0.44, 0.28)
			body.mesh = box
			body.position.y = 0.22
			var cap := MeshInstance3D.new()
			var cap_mesh := CylinderMesh.new()
			cap_mesh.top_radius = 0.06
			cap_mesh.bottom_radius = 0.06
			cap_mesh.height = 0.08
			cap.mesh = cap_mesh
			cap.position.y = 0.46
			var cap_mat := StandardMaterial3D.new()
			cap_mat.albedo_color = Color(0.18, 0.55, 0.95)
			cap.material_override = cap_mat
			_mesh_root.add_child(cap)
		"pizza":
			var box := BoxMesh.new()
			box.size = Vector3(0.46, 0.12, 0.46)
			body.mesh = box
			body.position.y = 0.08
			var stripe := MeshInstance3D.new()
			var s_mesh := BoxMesh.new()
			s_mesh.size = Vector3(0.30, 0.02, 0.30)
			stripe.mesh = s_mesh
			stripe.position.y = 0.15
			var s_mat := StandardMaterial3D.new()
			s_mat.albedo_color = Color(0.95, 0.80, 0.22)
			stripe.material_override = s_mat
			_mesh_root.add_child(stripe)
		"energy":
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.12
			cyl.bottom_radius = 0.12
			cyl.height = 0.38
			body.mesh = cyl
			body.position.y = 0.19
			mat.emission_enabled = true
			mat.emission = Color(0.15, 0.95, 0.65)
			mat.emission_energy_multiplier = 0.55
		_:
			var box := BoxMesh.new()
			box.size = Vector3(0.30, 0.32, 0.22)
			body.mesh = box
			body.position.y = 0.16

	body.material_override = mat
	_mesh_root.add_child(body)

	# Identical neutral ring on both Real & Decoy so Head cannot tell them apart from afar!
	_beacon = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.22
	torus.outer_radius = 0.28
	_beacon.mesh = torus
	_beacon.position.y = 0.03
	var b_mat := StandardMaterial3D.new()
	b_mat.albedo_color = Color(1.0, 0.86, 0.28, 0.78)
	b_mat.emission_enabled = true
	b_mat.emission = Color(1.0, 0.82, 0.20)
	b_mat.emission_energy_multiplier = 1.0
	b_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beacon.material_override = b_mat
	add_child(_beacon)


func _process(delta: float) -> void:
	if collected:
		return
	_time += delta
	if _mesh_root != null:
		_mesh_root.rotation.y += delta * (2.6 if _highlighted else 0.7)
	if _beacon != null:
		var s: float = (1.30 if _highlighted else 1.0) + sin(_time * 4.5) * 0.07
		_beacon.scale = Vector3(s, s, s)


func set_highlighted(val: bool) -> void:
	_highlighted = val
	if _beacon != null and _beacon.material_override is StandardMaterial3D:
		var m := _beacon.material_override as StandardMaterial3D
		m.albedo_color = Color(0.45, 1.0, 0.72, 0.95) if val else Color(1.0, 0.86, 0.28, 0.78)


func mark_collected() -> void:
	collected = true
	visible = false
