extends Node3D

## Builds the stylized low-poly neighborhood grocery mart with:
## - 3 grocery stations (High shelf = tiptoe, Mid shelf = normal, Low shelf = crouch), each with 1 Real + 1 Decoy item!
## - Floor hazards (Water Puddles & Banana Peels) that ONLY LEGS sees clearly!
## - Checkout counter + Automatic sliding exit doors + Patrolling Guards.

const ShopItemScript = preload("res://scripts/ShopItem.gd")
const GuardNPCScript = preload("res://scripts/GuardNPC.gd")

var shop_items: Array = []
var guards: Array = []
var floor_hazards: Array = [] # Array of { "pos": Vector3, "radius": float, "kind": String }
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
	floor_hazards.clear()
	_doors_open = false

	_build_floor_and_walls()
	_build_shelves()
	_build_checkout_zone()
	_build_exit_doors()
	_spawn_floor_hazards()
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
	lbl.font_size = 50
	lbl.pixel_size = 0.009
	lbl.modulate = color
	lbl.outline_size = 10
	lbl.position = pos
	lbl.rotation_degrees.y = rot_y
	add_child(lbl)


func _build_floor_and_walls() -> void:
	_add_static_box(Vector3(0, -0.25, 0), Vector3(22.0, 0.5, 24.0), Color(0.93, 0.91, 0.85), 0.72)

	for ix in range(-3, 4):
		for iz in range(-3, 4):
			if (ix + iz) % 2 == 0:
				_add_decor_box(Vector3(ix * 3.0, 0.008, iz * 3.0), Vector3(2.8, 0.015, 2.8), Color(0.87, 0.89, 0.84), 0.75)

	var wall_col := Color(0.96, 0.94, 0.89)
	var trim_col := Color(0.24, 0.68, 0.56)
	_add_static_box(Vector3(0, 2.2, -11.75), Vector3(22.0, 4.4, 0.5), wall_col, 0.7)
	_add_static_box(Vector3(-10.75, 2.2, 0), Vector3(0.5, 4.4, 24.0), wall_col, 0.7)
	_add_static_box(Vector3(10.75, 2.2, 0), Vector3(0.5, 4.4, 24.0), wall_col, 0.7)
	_add_static_box(Vector3(-6.4, 2.2, 11.75), Vector3(8.8, 4.4, 0.5), wall_col, 0.7)
	_add_static_box(Vector3(6.4, 2.2, 11.75), Vector3(8.8, 4.4, 0.5), wall_col, 0.7)
	_add_decor_box(Vector3(0, 3.7, 11.75), Vector3(4.4, 1.4, 0.52), trim_col, 0.5)

	_add_decor_box(Vector3(0, 0.45, -11.46), Vector3(21.2, 0.9, 0.08), trim_col, 0.5)
	_add_decor_box(Vector3(-10.46, 0.45, 0), Vector3(0.08, 0.9, 23.2), trim_col, 0.5)
	_add_decor_box(Vector3(10.46, 0.45, 0), Vector3(0.08, 0.9, 23.2), trim_col, 0.5)

	_add_sign(Vector3(0, 3.4, -11.35), "★ 지구인 동네마트 ★ (외계인 출입금지)", Color(1.0, 0.92, 0.42), 0.0)
	_add_sign(Vector3(0, 3.6, 11.35), "출구 (결제 후 자동문 개방)", Color(0.55, 1.0, 0.78), 180.0)


func _build_shelves() -> void:
	var shelf_positions := [
		Vector3(-5.8, 0, -4.2),
		Vector3(0.0, 0, -4.2),
		Vector3(5.8, 0, -4.2),
	]
	var shelf_colors := [
		Color(0.95, 0.52, 0.36),
		Color(0.32, 0.68, 0.92),
		Color(0.42, 0.78, 0.54),
	]
	var aisle_labels := ["과자 코너", "피자 코너 (중간 선반)", "에너지 드링크 (낮은 선반 ⬇)"]

	for i in range(shelf_positions.size()):
		var p: Vector3 = shelf_positions[i]
		_add_static_box(p + Vector3(0, 0.85, 0), Vector3(1.5, 1.7, 5.4), Color(0.92, 0.90, 0.86), 0.6)
		_add_decor_box(p + Vector3(0, 1.78, 0), Vector3(1.58, 0.16, 5.48), shelf_colors[i], 0.45)
		_add_sign(p + Vector3(0, 2.25, 0), aisle_labels[i], shelf_colors[i], 0.0)

		var base_col: Color = shelf_colors[i]
		for row_z in [-2.1, -0.7, 0.7, 2.1]:
			for side in [-0.52, 0.52]:
				var c: Color = base_col.lerp(Color(1.0, 0.92, 0.55), randf_range(0.0, 0.6))
				_add_decor_box(p + Vector3(side, 1.38, row_z), Vector3(0.28, 0.28, 0.38), c, 0.45)

	# Back Dairy Fridge (HIGH shelf — needs LEGS tiptoe!)
	_add_static_box(Vector3(-4.5, 1.25, -10.5), Vector3(6.4, 2.5, 1.4), Color(0.84, 0.93, 0.98), 0.35)
	_add_decor_box(Vector3(-4.5, 1.35, -9.76), Vector3(5.8, 1.6, 0.08), Color(0.68, 0.92, 1.0), 0.2, 0.25)
	_add_sign(Vector3(-4.5, 2.85, -9.7), "유제품 코너 (높은 선반 ⬆ 까치발!)", Color(0.62, 0.92, 1.0), 0.0)


func _build_checkout_zone() -> void:
	_add_static_box(Vector3(7.4, 0.55, 5.2), Vector3(1.5, 1.1, 4.4), Color(0.26, 0.34, 0.44), 0.5)
	_add_decor_box(Vector3(7.2, 1.13, 4.4), Vector3(0.9, 0.06, 2.4), Color(0.14, 0.16, 0.20), 0.8)
	_add_decor_box(Vector3(7.4, 1.32, 6.4), Vector3(0.62, 0.42, 0.55), Color(0.88, 0.90, 0.94), 0.35)
	_add_decor_box(Vector3(7.1, 1.44, 6.4), Vector3(0.08, 0.22, 0.35), Color(0.30, 0.95, 0.65), 0.2, 0.9)
	_add_sign(Vector3(7.2, 2.45, 5.2), "계산대 (양팔이 카드 제시!)", Color(1.0, 0.86, 0.35), -90.0)

	checkout_beacon = MeshInstance3D.new()
	var mat_box := BoxMesh.new()
	mat_box.size = Vector3(2.4, 0.04, 2.8)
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


func _spawn_floor_hazards() -> void:
	# Water puddles & banana peels placed in aisles — LEGS sees them clearly right on the floor!
	var hazards := [
		{"pos": Vector3(-3.0, 0.02, 4.2), "radius": 1.1, "kind": "puddle"},
		{"pos": Vector3(-3.2, 0.02, -5.2), "radius": 0.95, "kind": "banana"},
		{"pos": Vector3(2.8, 0.02, -1.6), "radius": 1.1, "kind": "puddle"},
		{"pos": Vector3(2.8, 0.02, -7.8), "radius": 0.95, "kind": "banana"},
		{"pos": Vector3(1.5, 0.02, 5.5), "radius": 1.0, "kind": "puddle"},
	]

	for h in hazards:
		floor_hazards.append(h)
		var pos: Vector3 = h["pos"]
		var kind: String = h["kind"]
		if kind == "puddle":
			var mesh_i := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = h["radius"]
			cyl.bottom_radius = h["radius"]
			cyl.height = 0.03
			mesh_i.mesh = cyl
			mesh_i.position = pos
			var pmat := _make_mat(Color(0.28, 0.72, 0.98), 0.12, 0.25)
			pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			pmat.albedo_color.a = 0.78
			mesh_i.material_override = pmat
			add_child(mesh_i)
		else:
			# Bright yellow slippery banana peel!
			var b := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.42, 0.10, 0.42)
			b.mesh = bm
			b.position = pos + Vector3(0, 0.05, 0)
			b.rotation_degrees.y = 35.0
			b.material_override = _make_mat(Color(0.98, 0.86, 0.14), 0.35, 0.25)
			add_child(b)


func _spawn_items() -> void:
	# Each grocery category has 2 identical-looking items: 1 REAL + 1 DECOY!
	# Randomize which side holds the real one so ARMS must touch & feel every match!
	var flip_milk := randf() > 0.5
	var flip_pizza := randf() > 0.5
	var flip_energy := randf() > 0.5

	var defs := [
		# 1. HIGH SHELF (y = 1.85) — needs LEGS tiptoe!
		{
			"id": "milk_a",
			"cat": "milk",
			"name": "지구 우유",
			"pos": Vector3(-5.6, 1.85, -9.25),
			"color": Color(0.95, 0.98, 1.0),
			"shape": "milk",
			"tier": "high",
			"real": not flip_milk,
			"feel": "❄️ 차갑고 신선함! 진짜 우유!" if not flip_milk else "🔥 뜨겁고 이상한 냄새... 상한 가짜 우유!",
		},
		{
			"id": "milk_b",
			"cat": "milk",
			"name": "지구 우유",
			"pos": Vector3(-3.4, 1.85, -9.25),
			"color": Color(0.95, 0.98, 1.0),
			"shape": "milk",
			"tier": "high",
			"real": flip_milk,
			"feel": "❄️ 차갑고 신선함! 진짜 우유!" if flip_milk else "🔥 뜨겁고 이상한 냄새... 상한 가짜 우유!",
		},
		# 2. MID SHELF (y = 1.15) — normal stance
		{
			"id": "pizza_a",
			"cat": "pizza",
			"name": "냉동 피자",
			"pos": Vector3(-1.05, 1.15, -5.2),
			"color": Color(0.94, 0.34, 0.24),
			"shape": "pizza",
			"tier": "mid",
			"real": not flip_pizza,
			"feel": "🍕 묵직한 치즈 감촉! 진짜 피자!" if not flip_pizza else "🪨 속이 텅 빈 플라스틱 모형 피자!",
		},
		{
			"id": "pizza_b",
			"cat": "pizza",
			"name": "냉동 피자",
			"pos": Vector3(-1.05, 1.15, -3.0),
			"color": Color(0.94, 0.34, 0.24),
			"shape": "pizza",
			"tier": "mid",
			"real": flip_pizza,
			"feel": "🍕 묵직한 치즈 감촉! 진짜 피자!" if flip_pizza else "🪨 속이 텅 빈 플라스틱 모형 피자!",
		},
		# 3. LOW SHELF (y = 0.42) — needs LEGS crouch!
		{
			"id": "energy_a",
			"cat": "energy",
			"name": "초록 에너지 드링크",
			"pos": Vector3(4.75, 0.42, -5.4),
			"color": Color(0.20, 0.92, 0.58),
			"shape": "energy",
			"tier": "low",
			"real": not flip_energy,
			"feel": "⚡ 톡 쏘는 정상 탄산캔! 진짜!" if not flip_energy else "💥 부글부글 흔들림! 터지기 직전 함정 캔!",
		},
		{
			"id": "energy_b",
			"cat": "energy",
			"name": "초록 에너지 드링크",
			"pos": Vector3(4.75, 0.42, -3.2),
			"color": Color(0.20, 0.92, 0.58),
			"shape": "energy",
			"tier": "low",
			"real": flip_energy,
			"feel": "⚡ 톡 쏘는 정상 탄산캔! 진짜!" if flip_energy else "💥 부글부글 흔들림! 터지기 직전 함정 캔!",
		},
	]

	for d in defs:
		var item := ShopItemScript.new()
		item.position = d["pos"]
		add_child(item)
		item.setup(d["id"], d["cat"], d["name"], d["color"], d["shape"], d["tier"], d["real"], d["feel"])
		shop_items.append(item)


func _spawn_npcs() -> void:
	var clerk := GuardNPCScript.new()
	add_child(clerk)
	clerk.setup("계산대 점원", true, [Vector3(8.7, 0.0, 5.4)], Color(0.92, 0.30, 0.28))
	clerk.rotation_degrees.y = 90.0
	guards.append(clerk)

	var guard_a := GuardNPCScript.new()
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

	var guard_b := GuardNPCScript.new()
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
