extends Node3D
class_name ShopItem

## Stylized low-poly grocery item on mart shelves.
## Target items display a subtle floating beacon ring so players can spot them easily.

@export var item_id: String = "milk"
@export var display_name: String = "지구 우유"
@export var is_target: bool = true

var collected: bool = false
var _mesh_root: Node3D
var _beacon: MeshInstance3D
var _label: Label3D
var _base_y: float = 0.0
var _time: float = 0.0
var _highlighted: bool = false


func setup(p_id: String, p_name: String, p_color: Color, p_shape: String, p_target: bool) -> void:
	item_id = p_id
	display_name = p_name
	is_target = p_target
	_build_visual(p_color, p_shape)


func _ready() -> void:
	_base_y = position.y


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
			# Carton cap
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
			box.size = Vector3(0.50, 0.12, 0.50)
			body.mesh = box
			body.position.y = 0.08
			var stripe := MeshInstance3D.new()
			var s_mesh := BoxMesh.new()
			s_mesh.size = Vector3(0.32, 0.02, 0.32)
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
			mat.emission_energy_multiplier = 0.6
		_:
			var box := BoxMesh.new()
			box.size = Vector3(0.32, 0.34, 0.22)
			body.mesh = box
			body.position.y = 0.17

	body.material_override = mat
	_mesh_root.add_child(body)

	if is_target:
		_beacon = MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.24
		torus.outer_radius = 0.31
		_beacon.mesh = torus
		_beacon.position.y = 0.04
		var b_mat := StandardMaterial3D.new()
		b_mat.albedo_color = Color(1.0, 0.86, 0.22, 0.85)
		b_mat.emission_enabled = true
		b_mat.emission = Color(1.0, 0.84, 0.18)
		b_mat.emission_energy_multiplier = 1.4
		b_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_beacon.material_override = b_mat
		add_child(_beacon)

		_label = Label3D.new()
		_label.text = display_name
		_label.font_size = 34
		_label.pixel_size = 0.0065
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.modulate = Color(1.0, 0.96, 0.65)
		_label.outline_size = 8
		_label.position = Vector3(0, 0.82, 0)
		add_child(_label)


func _process(delta: float) -> void:
	if collected:
		return
	_time += delta
	if is_target and _mesh_root != null:
		_mesh_root.rotation.y += delta * (2.4 if _highlighted else 0.9)
		_mesh_root.position.y = sin(_time * 3.2) * 0.05
	if _beacon != null:
		var s: float = (1.28 if _highlighted else 1.0) + sin(_time * 5.0) * 0.08
		_beacon.scale = Vector3(s, s, s)


func set_highlighted(val: bool) -> void:
	_highlighted = val
	if _label != null:
		_label.modulate = Color(0.45, 1.0, 0.72) if val else Color(1.0, 0.96, 0.65)


func mark_collected() -> void:
	collected = true
	visible = false
