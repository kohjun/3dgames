extends Node3D
class_name MartBuilder

## Builds a bright, stylized low-poly neighborhood grocery mart ("지구인 마트").
## Returns references to target ShopItems, GuardNPCs, checkout zone, and exit doors.

const ShopItemScript = preload("res://scripts/ShopItem.gd")
const GuardNPCScript = preload("res://scripts/GuardNPC.gd")

var shop_items: Array[ShopItem] = []
var guards: Array[GuardNPC] = []
var checkout_pos: Vector3 = Vector3(5.8, 0.0, 5.2)
var exit_pos: Vector3 = Vector3(0.0, 0.0, 10.6)
var exit_door_left: MeshInstance3D
var exit_door_right: MeshInstance3D
var checkout_beacon: MeshInstance3D
var exit_beacon: MeshInstance3D
var _doors_open: bool = false


func build_mart() -> void:
	_clear_children()
	shop_items.clear()
	guards.clear()
	_doors_open = false

	_build_floor_and_walls()
	_build_shelves()
	_build_checkout_zone()
	_build_exit_doors()
	_spawn_items()
	_spawn_npcs()


func _clear_children() -> void:
	for c in get_children():
		c.queue_free()


func _make_mat(color: Color, roughness: float = 0.55, emission_strength: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	if emission_strength > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission_strength
	return mat


func _add_static_box(pos: Vector3, size: Vector3, color: Color, roughness: float = 0.55, emit: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = _make_mat(color, roughness, emit)
	body.add_child(mesh_inst)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	add_child(body)
	return body


func _add_decor_box(pos: Vector3, size: Vector3, color: Color, roughness: float = 0.5, emit: float = 0.0) -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.position = pos
	mesh_inst.material_override = _make_mat(color, roughness, emit)
	add_child(mesh_inst)
	return mesh_inst


func _add_sign(pos: Vector3, text: String, color: Color, rot_y: float = 0.0) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = 52
	lbl.pixel_size = 0.009
	lbl.modulate = color
	lbl.outline_size = 10
	lbl.position = pos
	lbl.rotation_degrees.y = rot_y
	add_child(lbl)


func _build_floor_and_walls() -> void:
	# Main floor (22m x 24m)
	_add_static_box(Vector3(0, -0.25, 0), Vector3(22.0, 0.5, 24.0), Color(0.93, 0.91, 0.85), 0.72)

	# Soft pastel floor checker stripes for lively neighborhood mart feel
	for ix in range(-3, 4):
		for iz in range(-3, 4):
			if (ix + iz) % 2 == 0:
				_add_decor_box(Vector3(ix * 3.0, 0.008, iz * 3.0), Vector3(2.8, 0.015, 2.8), Color(0.87, 0.89, 0.84), 0.75)

	# Perimeter walls (Back, Left, Right, Front with wide exit opening)
	var wall_col := Color(0.96, 0.94, 0.89)
	var trim_col := Color(0.24, 0.68, 0.56)
	_add_static_box(Vector3(0, 2.2, -11.75), Vector3(22.0, 4.4, 0.5), wall_col, 0.7)
	_add_static_box(Vector3(-10.75, 2.2, 0), Vector3(0.5, 4.4, 24.0), wall_col, 0.7)
	_add_static_box(Vector3(10.75, 2.2, 0), Vector3(0.5, 4.4, 24.0), wall_col, 0.7)

	# Front wall left & right of automatic exit door (opening x in [-2.0, 2.0])
	_add_static_box(Vector3(-6.4, 2.2, 11.75), Vector3(8.8, 4.4, 0.5), wall_col, 0.7)
	_add_static_box(Vector3(6.4, 2.2, 11.75), Vector3(8.8, 4.4, 0.5), wall_col, 0.7)
	_add_decor_box(Vector3(0, 3.7, 11.75), Vector3(4.4, 1.4, 0.52), trim_col, 0.5)

	# Colored wall band trim
	_add_decor_box(Vector3(0, 0.45, -11.46), Vector3(21.2, 0.9, 0.08), trim_col, 0.5)
	_add_decor_box(Vector3(-10.46, 0.45, 0), Vector3(0.08, 0.9, 23.2), trim_col, 0.5)
	_add_decor_box(Vector3(10.46, 0.45, 0), Vector3(0.08, 0.9, 23.2), trim_col, 0.5)

	# Friendly mart store signs
	_add_sign(Vector3(0, 3.4, -11.35), "★ 지구인 동네마트 ★ (외계인 출입금지)", Color(1.0, 0.92, 0.42), 0.0)
	_add_sign(Vector3(0, 3.6, 11.35), "출구 (결제 후 통과)", Color(0.55, 1.0, 0.78), 180.0)


func _build_shelves() -> void:
	# 3 cheerful grocery aisles (wide walkways so wobbling trenchcoat can maneuver!)
	var shelf_positions := [
		Vector3(-5.8, 0, -4.2),
		Vector3(0.0, 0, -4.2),
		Vector3(5.8, 0, -4.2),
	]
	var shelf_colors := [
		Color(0.95, 0.52, 0.36), # Coral snacks
		Color(0.32, 0.68, 0.92), # Sky frozen
		Color(0.42, 0.78, 0.54), # Mint drinks
	]
	var aisle_labels := ["과자 · 스낵 코너", "냉동 피자 · 즉석식품", "음료 · 에너지 코너"]

	for i in range(shelf_positions.size()):
		var p: Vector3 = shelf_positions[i]
		# Shelf main solid block (height 1.75m so Head alien can peek over it!)
		_add_static_box(p + Vector3(0, 0.85, 0), Vector3(1.5, 1.7, 5.4), Color(0.92, 0.90, 0.86), 0.6)
		# Top accent header
		_add_decor_box(p + Vector3(0, 1.78, 0), Vector3(1.58, 0.16, 5.48), shelf_colors[i], 0.45)
		_add_sign(p + Vector3(0, 2.25, 0), aisle_labels[i], shelf_colors[i], 0.0)

		# Decorative colorful dummy boxes along shelves
		for row_z in [-2.0, -0.7, 0.7, 2.0]:
			for side in [-0.52, 0.52]:
				var c := shelf_colors[i].lerp(Color(1.0, 0.92, 0.55), randf_range(0.0, 0.6))
				_add_decor_box(p + Vector3(side, 1.08, row_z), Vector3(0.32, 0.32, 0.44), c, 0.45)

	# Back Dairy Fridge along z = -10.4
	_add_static_box(Vector3(-4.5, 1.25, -10.5), Vector3(6.4, 2.5, 1.4), Color(0.84, 0.93, 0.98), 0.35)
	_add_decor_box(Vector3(-4.5, 1.35, -9.76), Vector3(5.8, 1.6, 0.08), Color(0.68, 0.92, 1.0), 0.2, 0.25)
	_add_sign(Vector3(-4.5, 2.85, -9.7), "신선 유제품 코너", Color(0.62, 0.92, 1.0), 0.0)


func _build_checkout_zone() -> void:
	# Checkout counter on the front-right
	_add_static_box(Vector3(7.4, 0.55, 5.2), Vector3(1.5, 1.1, 4.4), Color(0.26, 0.34, 0.44), 0.5)
	# Conveyor belt
	_add_decor_box(Vector3(7.2, 1.13, 4.4), Vector3(0.9, 0.06, 2.4), Color(0.14, 0.16, 0.20), 0.8)
	# Cash register
	_add_decor_box(Vector3(7.4, 1.32, 6.4), Vector3(0.62, 0.42, 0.55), Color(0.88, 0.90, 0.94), 0.35)
	_add_decor_box(Vector3(7.1, 1.44, 6.4), Vector3(0.08, 0.22, 0.35), Color(0.30, 0.95, 0.65), 0.2, 0.9)
	_add_sign(Vector3(7.2, 2.45, 5.2), "계산대 [E 결제]", Color(1.0, 0.86, 0.35), -90.0)

	# Glowing floor checkout mat at checkout_pos
	checkout_beacon = MeshInstance3D.new()
	var mat_box := BoxMesh.new()
	mat_box.size = Vector3(2.2, 0.04, 2.6)
	checkout_beacon.mesh = mat_box
	checkout_beacon.position = checkout_pos + Vector3(0, 0.03, 0)
	var bmat := _make_mat(Color(1.0, 0.82, 0.25), 0.3, 0.6)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.albedo_color.a = 0.45
	checkout_beacon.material_override = bmat
	add_child(checkout_beacon)


func _build_exit_doors() -> void:
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.55, 0.86, 0.96, 0.55)
	glass_mat.roughness = 0.12
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	exit_door_left = MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(1.95, 2.9, 0.16)
	exit_door_left.mesh = dm
	exit_door_left.position = Vector3(-1.0, 1.45, 11.6)
	exit_door_left.material_override = glass_mat
	add_child(exit_door_left)

	exit_door_right = MeshInstance3D.new()
	exit_door_right.mesh = dm
	exit_door_right.position = Vector3(1.0, 1.45, 11.6)
	exit_door_right.material_override = glass_mat
	add_child(exit_door_right)

	exit_beacon = MeshInstance3D.new()
	var eb := BoxMesh.new()
	eb.size = Vector3(3.2, 0.04, 1.8)
	exit_beacon.mesh = eb
	exit_beacon.position = exit_pos + Vector3(0, 0.03, 0)
	var emat := _make_mat(Color(0.28, 0.95, 0.62), 0.3, 0.5)
	emat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	emat.albedo_color.a = 0.25
	exit_beacon.material_override = emat
	add_child(exit_beacon)


func set_exit_doors_open(open_now: bool) -> void:
	_doors_open = open_now
	if exit_beacon != null and exit_beacon.material_override is StandardMaterial3D:
		var m := exit_beacon.material_override as StandardMaterial3D
		m.albedo_color.a = 0.72 if open_now else 0.22
		m.emission_energy_multiplier = 1.4 if open_now else 0.3


func _process(delta: float) -> void:
	if exit_door_left != null and exit_door_right != null:
		var target_x: float = 2.65 if _doors_open else 1.0
		exit_door_left.position.x = lerpf(exit_door_left.position.x, -target_x, minf(1.0, delta * 5.0))
		exit_door_right.position.x = lerpf(exit_door_right.position.x, target_x, minf(1.0, delta * 5.0))


func _spawn_items() -> void:
	var defs := [
		{
			"id": "milk",
			"name": "지구 우유",
			"pos": Vector3(-4.5, 1.05, -9.2),
			"color": Color(0.95, 0.98, 1.0),
			"shape": "milk",
			"target": true,
		},
		{
			"id": "pizza",
			"name": "냉동 피자",
			"pos": Vector3(-1.05, 1.05, -4.0),
			"color": Color(0.94, 0.34, 0.24),
			"shape": "pizza",
			"target": true,
		},
		{
			"id": "energy",
			"name": "초록 에너지 드링크",
			"pos": Vector3(4.75, 1.05, -4.6),
			"color": Color(0.20, 0.92, 0.58),
			"shape": "energy",
			"target": true,
		},
	]

	for d in defs:
		var item := ShopItemScript.new() as ShopItem
		item.position = d["pos"]
		add_child(item)
		item.setup(d["id"], d["name"], d["color"], d["shape"], d["target"])
		shop_items.append(item)


func _spawn_npcs() -> void:
	# 1. Stationary Checkout Clerk
	var clerk := GuardNPCScript.new() as GuardNPC
	add_child(clerk)
	clerk.setup("계산대 점원", true, [Vector3(8.7, 0.0, 5.4)], Color(0.92, 0.30, 0.28))
	clerk.rotation_degrees.y = 90.0
	guards.append(clerk)

	# 2. Patrolling Security Guard A (Central Aisles)
	var guard_a := GuardNPCScript.new() as GuardNPC
	add_child(guard_a)
	guard_a.setup(
		"경비원 A",
		false,
		[
			Vector3(-2.9, 0.0, -8.0),
			Vector3(-2.9, 0.0, 1.6),
			Vector3(2.9, 0.0, 1.6),
			Vector3(2.9, 0.0, -8.0),
		],
		Color(0.20, 0.32, 0.62)
	)
	guards.append(guard_a)

	# 3. Patrolling Security Guard B (Front / Exit Corridor)
	var guard_b := GuardNPCScript.new() as GuardNPC
	add_child(guard_b)
	guard_b.setup(
		"경비원 B",
		false,
		[
			Vector3(-6.8, 0.0, 5.2),
			Vector3(2.8, 0.0, 5.2),
			Vector3(2.8, 0.0, 9.2),
			Vector3(-6.8, 0.0, 9.2),
		],
		Color(0.22, 0.42, 0.68)
	)
	guards.append(guard_b)
