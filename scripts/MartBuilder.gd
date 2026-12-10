extends Node3D

## Stylized cartoon 3D Neighborhood Grocery Mart ("지구인 동네마트"):
## - Textured pastel checkered linoleum floor + ceiling rafters + warm pendant OmniLight3D lamps
## - Framed wall posters (MART SALE & NO ALIENS!)
## - Multi-tiered gondola shelves (Low 0.38m / Mid 1.10m / High 1.78m) & illuminated dairy fridge
## - Sculpted banana peels & glossy water puddles for LEGS 1st-person floor navigation
## - Detailed checkout lane with barcode laser + card terminal + sliding glass exit doors

const ShopItemScript = preload("res://scripts/ShopItem.gd")
const GuardNPCScript = preload("res://scripts/GuardNPC.gd")

var shop_items: Array = []
var guards: Array = []
var floor_hazards: Array = []
var checkout_pos: Vector3 = Vector3(5.8, 0.0, 5.2)
var exit_pos: Vector3 = Vector3(0.0, 0.0, 10.6)
var exit_door_left: MeshInstance3D
var exit_door_right: MeshInstance3D
var checkout_beacon: MeshInstance3D
var exit_beacon: MeshInstance3D
var clerk_npc: Node3D = null
var _doors_open: bool = false


func build_mart() -> void:
	_clear_children()
	shop_items.clear()
	guards.clear()
	floor_hazards.clear()
	clerk_npc = null
	_doors_open = false

	_build_floor_walls_and_ceiling()
	_build_wall_posters()
	_build_shelves()
	_build_checkout_zone()
	_build_exit_doors()
	_spawn_floor_hazards()
	_spawn_items()
	_spawn_npcs()


func _clear_children() -> void:
	for c in get_children():
		c.queue_free()


func _add_static_box(pos: Vector3, size: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	add_child(body)
	return body


func _add_decor_box(pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.position = pos
	mesh_inst.material_override = mat
	add_child(mesh_inst)
	return mesh_inst


func _add_sign(pos: Vector3, text: String, color: Color, rot_y: float = 0.0, fsize: int = 48) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = fsize
	lbl.pixel_size = 0.0085
	lbl.modulate = color
	lbl.outline_size = 11
	lbl.position = pos
	lbl.rotation_degrees.y = rot_y
	add_child(lbl)


func _build_floor_walls_and_ceiling() -> void:
	# Textured checkered mart floor (11x12 tiled repeats across 22m x 24m)
	var floor_mat: StandardMaterial3D = VisualAssets.make_toon_mat(
		Color.WHITE,
		0.42,
		0.0,
		0.0,
		"res://assets/textures/mart_floor.png",
		Vector3(11.0, 12.0, 1.0)
	)
	_add_static_box(Vector3(0, -0.25, 0), Vector3(22.0, 0.5, 24.0), floor_mat)

	# Outdoor sunny sidewalk strip visible beyond front glass exit
	var sidewalk_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.76, 0.84, 0.72), 0.75, 0.0)
	_add_decor_box(Vector3(0, -0.26, 15.0), Vector3(26.0, 0.5, 6.0), sidewalk_mat)

	var wall_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.97, 0.94, 0.88), 0.65, 0.0)
	var wainscot_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.24, 0.68, 0.56), 0.48, 0.010)
	var beam_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.30, 0.36, 0.44), 0.55, 0.010)

	# Perimeter walls
	_add_static_box(Vector3(0, 2.3, -11.75), Vector3(22.0, 4.6, 0.5), wall_mat)
	_add_static_box(Vector3(-10.75, 2.3, 0), Vector3(0.5, 4.6, 24.0), wall_mat)
	_add_static_box(Vector3(10.75, 2.3, 0), Vector3(0.5, 4.6, 24.0), wall_mat)

	# Front wall with large storefront windows & automatic door frame
	_add_static_box(Vector3(-6.4, 1.1, 11.75), Vector3(8.8, 2.2, 0.5), wall_mat)
	_add_static_box(Vector3(6.4, 1.1, 11.75), Vector3(8.8, 2.2, 0.5), wall_mat)
	_add_decor_box(Vector3(0, 3.8, 11.75), Vector3(22.0, 1.6, 0.52), wainscot_mat)

	# Colored lower wall trim
	_add_decor_box(Vector3(0, 0.5, -11.46), Vector3(21.2, 1.0, 0.08), wainscot_mat)
	_add_decor_box(Vector3(-10.46, 0.5, 0), Vector3(0.08, 1.0, 23.2), wainscot_mat)
	_add_decor_box(Vector3(10.46, 0.5, 0), Vector3(0.08, 1.0, 23.2), wainscot_mat)

	# Overhead supermarket rafters + warm pendant lamps
	var lamp_shade_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.96, 0.72, 0.24), 0.35, 0.010)
	var bulb_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(1.0, 0.96, 0.80), 0.1, 0.0, 1.8)
	for rz in [-7.5, -1.0, 5.5]:
		_add_decor_box(Vector3(0, 4.45, rz), Vector3(21.4, 0.22, 0.28), beam_mat)
		for lx in [-5.8, 0.0, 5.8]:
			# Pendant cord & shade
			_add_decor_box(Vector3(lx, 4.05, rz), Vector3(0.05, 0.65, 0.05), beam_mat)
			var shade := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.14
			sm.bottom_radius = 0.42
			sm.height = 0.24
			shade.mesh = sm
			shade.position = Vector3(lx, 3.68, rz)
			shade.material_override = lamp_shade_mat
			add_child(shade)

			var bulb := MeshInstance3D.new()
			var bm := SphereMesh.new()
			bm.radius = 0.14
			bm.height = 0.22
			bulb.mesh = bm
			bulb.position = Vector3(lx, 3.55, rz)
			bulb.material_override = bulb_mat
			add_child(bulb)

			if lx == 0.0 or (rz == 5.5 and lx > 0.0):
				var omni := OmniLight3D.new()
				omni.position = Vector3(lx, 3.25, rz)
				omni.light_color = Color(1.0, 0.95, 0.84)
				omni.light_energy = 0.85
				omni.omni_range = 10.5
				add_child(omni)

	_add_sign(Vector3(0, 3.65, -11.35), "★ 지구인 동네마트 ★ (외계인 출입 절대 금지!)", Color(1.0, 0.93, 0.45), 0.0, 52)
	_add_sign(Vector3(0, 3.55, 11.35), "🚪 자동문 출구 (결제 후 개방)", Color(0.60, 1.0, 0.80), 180.0, 48)


func _build_wall_posters() -> void:
	var frame_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.22, 0.26, 0.34), 0.5, 0.008)
	var sale_mat: StandardMaterial3D = VisualAssets.make_poster_mat("res://assets/textures/poster_sale.png")
	var alien_mat: StandardMaterial3D = VisualAssets.make_poster_mat("res://assets/textures/poster_no_aliens.png")

	var placements := [
		{"pos": Vector3(3.4, 2.25, -11.44), "rot": 0.0, "mat": alien_mat, "size": Vector2(1.65, 1.65)},
		{"pos": Vector3(7.2, 2.25, -11.44), "rot": 0.0, "mat": sale_mat, "size": Vector2(1.65, 1.65)},
		{"pos": Vector3(-10.44, 2.25, -3.5), "rot": 90.0, "mat": sale_mat, "size": Vector2(1.65, 1.65)},
		{"pos": Vector3(-10.44, 2.25, 4.5), "rot": 90.0, "mat": alien_mat, "size": Vector2(1.65, 1.65)},
		{"pos": Vector3(10.44, 2.25, -3.5), "rot": -90.0, "mat": sale_mat, "size": Vector2(1.65, 1.65)},
		{"pos": Vector3(10.44, 2.25, 5.2), "rot": -90.0, "mat": alien_mat, "size": Vector2(1.45, 1.45)},
	]

	for pl in placements:
		var sz: Vector2 = pl["size"]
		var holder := Node3D.new()
		holder.position = pl["pos"]
		holder.rotation_degrees.y = pl["rot"]
		add_child(holder)

		var frame := MeshInstance3D.new()
		var fb := BoxMesh.new()
		fb.size = Vector3(sz.x + 0.14, sz.y + 0.14, 0.05)
		frame.mesh = fb
		frame.material_override = frame_mat
		holder.add_child(frame)

		var poster := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = sz
		poster.mesh = qm
		poster.position.z = 0.032
		poster.material_override = pl["mat"]
		holder.add_child(poster)


func _build_shelves() -> void:
	# 3 multi-tiered gondola grocery racks with actual Low / Mid / High shelf planks!
	var shelf_positions := [
		Vector3(-5.8, 0, -4.2),
		Vector3(0.0, 0, -4.2),
		Vector3(5.8, 0, -4.2),
	]
	var shelf_colors := [
		Color(0.95, 0.50, 0.34),
		Color(0.30, 0.68, 0.94),
		Color(0.36, 0.80, 0.52),
	]
	var aisle_labels := [
		"🍿 스낵 코너",
		"🍕 냉동 피자 (중간 선반)",
		"⚡ 에너지 드링크 (낮은 선반 ⬇ 쪼그리기!)",
	]

	var rack_spine_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.88, 0.86, 0.80), 0.55, 0.012)
	var plank_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.76, 0.63, 0.46), 0.55, 0.010)

	for i in range(shelf_positions.size()):
		var p: Vector3 = shelf_positions[i]
		var accent_mat: StandardMaterial3D = VisualAssets.make_toon_mat(shelf_colors[i], 0.42, 0.012)

		# Solid central spine collider + 3 actual protruding shelf tiers (0.36m, 1.08m, 1.66m)
		_add_static_box(p + Vector3(0, 0.92, 0), Vector3(0.46, 1.84, 5.4), rack_spine_mat)
		# Invisible full-aisle bumper collider so trenchcoat slides smoothly along rack
		var col_body := StaticBody3D.new()
		col_body.position = p + Vector3(0, 0.90, 0)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.52, 1.80, 5.4)
		cs.shape = bs
		col_body.add_child(cs)
		add_child(col_body)

		for tier_y in [0.36, 1.08, 1.66]:
			_add_decor_box(p + Vector3(0, tier_y, 0), Vector3(1.54, 0.08, 5.36), plank_mat)

		_add_decor_box(p + Vector3(0, 1.86, 0), Vector3(1.60, 0.16, 5.48), accent_mat)
		_add_sign(p + Vector3(0, 2.30, 0), aisle_labels[i], shelf_colors[i], 0.0, 46)

		# Colorful cartoon prop packages on non-target shelves
		var base_col: Color = shelf_colors[i]
		for row_z in [-2.2, -1.1, 0.0, 1.1, 2.2]:
			var c: Color = base_col.lerp(Color(1.0, 0.90, 0.50), absf(sin(row_z * 2.1)) * 0.65)
			var prop_mat: StandardMaterial3D = VisualAssets.make_toon_mat(c, 0.42, 0.009)
			_add_decor_box(p + Vector3(0.46 if i != 2 else -0.46, 1.24, row_z), Vector3(0.26, 0.26, 0.34), prop_mat)

	# Illuminated Back Dairy Refrigerator (HIGH shelf y=1.85m — needs LEGS tiptoe!)
	var fridge_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.84, 0.93, 0.98), 0.32, 0.014)
	var fridge_glow: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.72, 0.94, 1.0), 0.15, 0.0, 0.55)
	_add_static_box(Vector3(-4.5, 1.30, -10.55), Vector3(6.4, 2.6, 1.3), fridge_mat)
	_add_decor_box(Vector3(-4.5, 1.32, -9.87), Vector3(5.8, 1.85, 0.06), fridge_glow)
	# High dairy shelf plank sticking out at y = 1.80
	_add_decor_box(Vector3(-4.5, 1.80, -9.42), Vector3(5.8, 0.08, 0.85), plank_mat)
	_add_sign(Vector3(-4.5, 2.92, -9.7), "🥛 신선 유제품 (높은 선반 ⬆ 다리 까치발!)", Color(0.62, 0.94, 1.0), 0.0, 48)


func _build_checkout_zone() -> void:
	var counter_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.24, 0.34, 0.46), 0.46, 0.014)
	var belt_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.14, 0.16, 0.20), 0.72, 0.008)
	var reg_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.90, 0.92, 0.96), 0.32, 0.010)
	var screen_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.24, 0.96, 0.66), 0.15, 0.0, 1.1)
	var laser_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(1.0, 0.24, 0.28), 0.1, 0.0, 1.4)

	_add_static_box(Vector3(7.4, 0.56, 5.2), Vector3(1.5, 1.12, 4.6), counter_mat)
	_add_decor_box(Vector3(7.2, 1.15, 4.3), Vector3(0.92, 0.06, 2.5), belt_mat)
	_add_decor_box(Vector3(7.2, 1.185, 5.3), Vector3(0.62, 0.02, 0.36), laser_mat)
	_add_decor_box(Vector3(7.4, 1.36, 6.4), Vector3(0.62, 0.44, 0.56), reg_mat)
	_add_decor_box(Vector3(7.07, 1.48, 6.4), Vector3(0.08, 0.24, 0.38), screen_mat)
	_add_sign(Vector3(7.2, 2.50, 5.2), "💳 계산대 (머리가 요구 듣고 → 양팔이 카드 제시!)", Color(1.0, 0.88, 0.36), -90.0, 46)

	checkout_beacon = MeshInstance3D.new()
	var mat_box := BoxMesh.new()
	mat_box.size = Vector3(2.4, 0.04, 2.8)
	checkout_beacon.mesh = mat_box
	checkout_beacon.position = checkout_pos + Vector3(0, 0.03, 0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.84, 0.26, 0.48)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.82, 0.22)
	bmat.emission_energy_multiplier = 0.75
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	checkout_beacon.material_override = bmat
	add_child(checkout_beacon)


func _build_exit_doors() -> void:
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.55, 0.88, 0.98, 0.52)
	glass_mat.roughness = 0.10
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var dm := BoxMesh.new()
	dm.size = Vector3(1.95, 2.95, 0.14)

	exit_door_left = MeshInstance3D.new()
	exit_door_left.mesh = dm
	exit_door_left.position = Vector3(-1.0, 1.48, 11.6)
	exit_door_left.material_override = glass_mat
	add_child(exit_door_left)

	exit_door_right = MeshInstance3D.new()
	exit_door_right.mesh = dm
	exit_door_right.position = Vector3(1.0, 1.48, 11.6)
	exit_door_right.material_override = glass_mat
	add_child(exit_door_right)

	exit_beacon = MeshInstance3D.new()
	var eb := BoxMesh.new()
	eb.size = Vector3(3.2, 0.04, 1.8)
	exit_beacon.mesh = eb
	exit_beacon.position = exit_pos + Vector3(0, 0.03, 0)
	var emat := StandardMaterial3D.new()
	emat.albedo_color = Color(0.28, 0.96, 0.64, 0.25)
	emat.emission_enabled = true
	emat.emission = Color(0.28, 0.96, 0.64)
	emat.emission_energy_multiplier = 0.5
	emat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	exit_beacon.material_override = emat
	add_child(exit_beacon)


func set_exit_doors_open(open_now: bool) -> void:
	_doors_open = open_now
	if exit_beacon != null and exit_beacon.material_override is StandardMaterial3D:
		var m := exit_beacon.material_override as StandardMaterial3D
		m.albedo_color.a = 0.75 if open_now else 0.24
		m.emission_energy_multiplier = 1.4 if open_now else 0.4


func _process(delta: float) -> void:
	if exit_door_left != null and exit_door_right != null:
		var target_x: float = 2.65 if _doors_open else 1.0
		exit_door_left.position.x = lerpf(exit_door_left.position.x, -target_x, minf(1.0, delta * 5.0))
		exit_door_right.position.x = lerpf(exit_door_right.position.x, target_x, minf(1.0, delta * 5.0))


func _spawn_floor_hazards() -> void:
	var hazards := [
		{"pos": Vector3(-3.0, 0.02, 4.2), "radius": 1.12, "kind": "puddle"},
		{"pos": Vector3(-3.2, 0.02, -5.2), "radius": 0.95, "kind": "banana"},
		{"pos": Vector3(2.8, 0.02, -1.6), "radius": 1.12, "kind": "puddle"},
		{"pos": Vector3(2.8, 0.02, -7.8), "radius": 0.95, "kind": "banana"},
		{"pos": Vector3(1.5, 0.02, 5.5), "radius": 1.05, "kind": "puddle"},
	]

	var peel_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(1.0, 0.88, 0.14), 0.30, 0.012, 0.15)
	var stem_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(0.38, 0.26, 0.12), 0.55, 0.008)
	var cone_mat: StandardMaterial3D = VisualAssets.make_toon_mat(Color(1.0, 0.80, 0.12), 0.35, 0.010)

	for h in hazards:
		floor_hazards.append(h)
		var pos: Vector3 = h["pos"]
		var kind: String = h["kind"]
		if kind == "puddle":
			var puddle := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = h["radius"]
			cyl.bottom_radius = h["radius"]
			cyl.height = 0.026
			puddle.mesh = cyl
			puddle.position = pos
			var pmat := StandardMaterial3D.new()
			pmat.albedo_color = Color(0.24, 0.74, 1.0, 0.80)
			pmat.roughness = 0.06
			pmat.emission_enabled = true
			pmat.emission = Color(0.22, 0.68, 0.98)
			pmat.emission_energy_multiplier = 0.35
			pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			puddle.material_override = pmat
			add_child(puddle)

			# Mini yellow wet-floor caution cone beside puddle!
			var cone := MeshInstance3D.new()
			var c_m := CylinderMesh.new()
			c_m.top_radius = 0.04
			c_m.bottom_radius = 0.16
			c_m.height = 0.42
			cone.mesh = c_m
			cone.position = pos + Vector3(h["radius"] * 0.82, 0.21, 0.0)
			cone.material_override = cone_mat
			add_child(cone)
		else:
			# 3-petal splayed cartoon banana peel + dark stem!
			var root := Node3D.new()
			root.position = pos
			add_child(root)
			for k in range(3):
				var petal := MeshInstance3D.new()
				var pm := CapsuleMesh.new()
				pm.radius = 0.065
				pm.height = 0.38
				petal.mesh = pm
				var ang: float = k * (TAU / 3.0)
				petal.position = Vector3(cos(ang) * 0.16, 0.06, sin(ang) * 0.16)
				petal.rotation = Vector3(deg_to_rad(72.0), -ang, 0.0)
				petal.material_override = peel_mat
				root.add_child(petal)
			var stem := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.03
			sm.bottom_radius = 0.05
			sm.height = 0.12
			stem.mesh = sm
			stem.position.y = 0.14
			stem.material_override = stem_mat
			root.add_child(stem)


func _spawn_items() -> void:
	var flip_milk := randf() > 0.5
	var flip_pizza := randf() > 0.5
	var flip_energy := randf() > 0.5

	var defs := [
		# 1. HIGH SHELF (y = 1.85 on dairy fridge shelf) — needs LEGS tiptoe!
		{
			"id": "milk_a",
			"cat": "milk",
			"name": "지구 우유",
			"pos": Vector3(-5.6, 1.85, -9.22),
			"color": Color(0.95, 0.98, 1.0),
			"shape": "milk",
			"tier": "high",
			"real": not flip_milk,
			"feel": "❄️ 차갑고 신선함! 진짜 우유!" if not flip_milk else "🔥 뜨겁고 시큼한 냄새... 상한 가짜 우유!",
		},
		{
			"id": "milk_b",
			"cat": "milk",
			"name": "지구 우유",
			"pos": Vector3(-3.4, 1.85, -9.22),
			"color": Color(0.95, 0.98, 1.0),
			"shape": "milk",
			"tier": "high",
			"real": flip_milk,
			"feel": "❄️ 차갑고 신선함! 진짜 우유!" if flip_milk else "🔥 뜨겁고 시큼한 냄새... 상한 가짜 우유!",
		},
		# 2. MID SHELF (y = 1.13 on central pizza rack) — normal stance
		{
			"id": "pizza_a",
			"cat": "pizza",
			"name": "냉동 피자",
			"pos": Vector3(-0.62, 1.13, -5.2),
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
			"pos": Vector3(-0.62, 1.13, -3.0),
			"color": Color(0.94, 0.34, 0.24),
			"shape": "pizza",
			"tier": "mid",
			"real": flip_pizza,
			"feel": "🍕 묵직한 치즈 감촉! 진짜 피자!" if flip_pizza else "🪨 속이 텅 빈 플라스틱 모형 피자!",
		},
		# 3. LOW SHELF (y = 0.41 on right drink rack) — needs LEGS crouch!
		{
			"id": "energy_a",
			"cat": "energy",
			"name": "초록 에너지 드링크",
			"pos": Vector3(5.15, 0.41, -5.4),
			"color": Color(0.20, 0.92, 0.58),
			"shape": "energy",
			"tier": "low",
			"real": not flip_energy,
			"feel": "⚡ 톡 쏘는 정상 탄산캔! 진짜!" if not flip_energy else "💥 부글부글 진동함! 폭발 직전 함정 캔!",
		},
		{
			"id": "energy_b",
			"cat": "energy",
			"name": "초록 에너지 드링크",
			"pos": Vector3(5.15, 0.41, -3.2),
			"color": Color(0.20, 0.92, 0.58),
			"shape": "energy",
			"tier": "low",
			"real": flip_energy,
			"feel": "⚡ 톡 쏘는 정상 탄산캔! 진짜!" if flip_energy else "💥 부글부글 진동함! 폭발 직전 함정 캔!",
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
	clerk_npc = clerk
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
		Color(0.18, 0.32, 0.62)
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
		Color(0.20, 0.40, 0.68)
	)
	guards.append(guard_b)
